-- Client input: Input Action System (GDD 06 control table, GDD 09 "Movement and camera", design item 21).
-- PlayContext binds Move (X only), Jump, Skill and Recall for keyboard and gamepad. Roblox's built-in
-- PlayerModule supplies the touch thumbstick (its MoveAction is read, name UNVERIFIED) and touch Jump.
-- Skill and Recall touch GuiButtons bind through Input.bindTouchButton(actionName, guiButton).
-- Slam (GDD 02) is a second Jump press in the air: key, gamepad A or the built-in touch Jump button.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Audio = require(script.Parent:WaitForChild("Audio"))
local ClientState = require(script.Parent:WaitForChild("ClientState"))
local Fx = require(script.Parent:WaitForChild("Fx"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local COYOTE_S = Theme.input.coyoteS
local BUFFER_S = Theme.input.bufferS
-- Padded so network jitter cannot make the server see two Slams closer than its cooldown.
local SLAM_COOLDOWN_S = Economy.slam_cooldown_s + Theme.input.slamCooldownPadS

local SNAP_THRESHOLD = 0.25 -- |x| above this snaps to +-1 (moves to Theme.luau in M2)
local INPUTS_FOLDER_NAME = "Inputs"
local CONTEXT_NAME = "PlayContext"
local CONTEXT_PRIORITY = 2000
local BUILTIN_WAIT_S = 2
local MOVE_RENDER_STEP = "ClientInputMove"

local Input = {}
Input.actions = {}

local started = false
local autoMode = false
local builtinMoveAction = nil

local function snapMoveX(x)
	if math.abs(x) > SNAP_THRESHOLD then
		return if x > 0 then 1 else -1
	end
	return 0
end

-- Keyboard/gamepad keys come from our Move action; the touch virtual thumbstick feeds the built-in MoveAction.
local function pickMoveX(ownX, touchX)
	if touchX ~= nil and math.abs(touchX) > math.abs(ownX) then
		return touchX
	end
	return ownX
end

-- Jump fires when a press is still buffered and the ground was touched within the coyote window.
local function jumpReady(now, pressedAt, groundedAt)
	return now - pressedAt <= BUFFER_S and now - groundedAt <= COYOTE_S
end

-- Slam fires when a press is still buffered, the hero is in the air and the cooldown is over.
local function slamReady(now, pressedAt, airborne, slammedAt)
	return airborne and now - pressedAt <= BUFFER_S and now - slammedAt >= SLAM_COOLDOWN_S
end

local jumpPressedAt = -math.huge
local groundedAt = -math.huge
local slammedAt = -math.huge
local slamRemote = nil

local function getHumanoid()
	local player = Players.LocalPlayer
	local character = player and player.Character
	if not character then
		return nil
	end
	return character:FindFirstChildOfClass("Humanoid")
end

local function ensureInputsFolder()
	local folder = ReplicatedStorage:FindFirstChild(INPUTS_FOLDER_NAME)
	if folder then
		return folder
	end
	folder = Instance.new("Folder")
	folder.Name = INPUTS_FOLDER_NAME
	folder.Parent = ReplicatedStorage
	return folder
end

local function ensureAction(context, name, actionType)
	local action = context:FindFirstChild(name)
	if action and not action:IsA("InputAction") then
		action:Destroy()
		action = nil
	end
	if not action then
		action = Instance.new("InputAction")
		action.Name = name
		action.Parent = context
	end
	action.Type = actionType
	for _, child in action:GetChildren() do
		if child:IsA("InputBinding") then
			child:Destroy()
		end
	end
	return action
end

local function addKeyBinding(action, name, keyCode)
	local binding = Instance.new("InputBinding")
	binding.Name = name
	binding.KeyCode = keyCode
	binding.Parent = action
	return binding
end

local function addHorizontalBinding(action, name, leftKey, rightKey)
	local binding = Instance.new("InputBinding")
	binding.Name = name
	binding.Left = leftKey
	binding.Right = rightKey
	binding.Parent = action
	return binding
end

local function buildActions(context)
	local moveAction = ensureAction(context, "Move", Enum.InputActionType.Direction2D)
	addHorizontalBinding(moveAction, "KeyboardAD", Enum.KeyCode.A, Enum.KeyCode.D)
	addHorizontalBinding(moveAction, "KeyboardArrows", Enum.KeyCode.Left, Enum.KeyCode.Right)
	addKeyBinding(moveAction, "GamepadStick", Enum.KeyCode.Thumbstick1)

	local jumpAction = ensureAction(context, "Jump", Enum.InputActionType.Bool)
	addKeyBinding(jumpAction, "KeyboardSpace", Enum.KeyCode.Space)
	addKeyBinding(jumpAction, "GamepadA", Enum.KeyCode.ButtonA)

	local skillAction = ensureAction(context, "Skill", Enum.InputActionType.Bool)
	addKeyBinding(skillAction, "KeyboardE", Enum.KeyCode.E)
	addKeyBinding(skillAction, "GamepadX", Enum.KeyCode.ButtonX)

	local recallAction = ensureAction(context, "Recall", Enum.InputActionType.Bool)
	addKeyBinding(recallAction, "KeyboardR", Enum.KeyCode.R)
	addKeyBinding(recallAction, "GamepadB", Enum.KeyCode.ButtonB)

	Input.actions.Move = moveAction
	Input.actions.Jump = jumpAction
	Input.actions.Skill = skillAction
	Input.actions.Recall = recallAction
end

-- Locates the built-in IAS movement action once (StarterPlayer.PlayerModule.InputContexts per the migration guide).
local function findBuiltinMoveAction()
	local starterPlayer = game:GetService("StarterPlayer")
	local playerModule = starterPlayer:FindFirstChild("PlayerModule")
	if not playerModule then
		playerModule = starterPlayer:WaitForChild("PlayerModule", BUILTIN_WAIT_S)
	end
	if not playerModule then
		warn("[Input] StarterPlayer.PlayerModule missing; touch thumbstick movement is unavailable")
		return nil
	end

	local contexts = playerModule:FindFirstChild("InputContexts")
	local characterContext = contexts and contexts:FindFirstChild("CharacterContext")
	local moveAction = characterContext and characterContext:FindFirstChild("MoveAction")
	if not moveAction then
		moveAction = playerModule:FindFirstChild("MoveAction", true)
	end
	if not (moveAction and moveAction:IsA("InputAction")) then
		warn("[Input] built-in IAS MoveAction not found under StarterPlayer.PlayerModule.InputContexts (name UNVERIFIED); touch thumbstick movement is unavailable")
		return nil
	end
	return moveAction
end

-- The server silently drops a Slam from the hub, a Mega-Pod or an empty Spore bar: show nothing then.
local function slam(humanoid, now)
	local root = humanoid.RootPart
	local state = ClientState.get()
	if not root or root.Position.X <= 0 or state.inMegaPod or (state.spore and state.spore <= 0) then
		return
	end
	slammedAt = now
	slamRemote:FireServer(root.Position.X / Economy.units.studs_per_m)
	Fx.burst(root.Position, Theme.colors.text, false) -- Fx.impact lands the slam on the last burst
	Fx.impact("slam")
	Audio.play("slam")
end

-- Not humanoid.Jump: PlayerModule's ControlModule rewrites it every frame from its own (sunk) JumpAction.
local function tryJump()
	local humanoid = getHumanoid()
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	local now = os.clock()
	if humanoid.FloorMaterial ~= Enum.Material.Air then
		groundedAt = now
	end
	if jumpReady(now, jumpPressedAt, groundedAt) then
		jumpPressedAt = -math.huge
		groundedAt = -math.huge -- one jump per ground contact: no coyote double jump
		humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
		return
	end
	local humState = humanoid:GetState()
	local airborne = humState == Enum.HumanoidStateType.Jumping or humState == Enum.HumanoidStateType.Freefall
	if slamReady(now, jumpPressedAt, airborne, slammedAt) then
		jumpPressedAt = -math.huge
		slam(humanoid, now)
	end
end

local function onJumpPressed()
	jumpPressedAt = os.clock()
	tryJump()
end

-- Touch Jump belongs to Roblox's TouchGui, not to our Jump action, so watch the button itself.
local function watchTouchJump()
	local function hook(instance)
		if instance.Name == "JumpButton" and instance:IsA("GuiButton") then
			instance.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.Touch then
					onJumpPressed()
				end
			end)
		end
	end
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	playerGui.DescendantAdded:Connect(hook)
	for _, instance in playerGui:GetDescendants() do
		hook(instance)
	end
end

local function onInputStep()
	tryJump()
	if autoMode then
		return
	end
	local humanoid = getHumanoid()
	if not humanoid or humanoid.Health <= 0 then
		return
	end

	local moveState = Input.actions.Move:GetState()
	local ownX = if typeof(moveState) == "Vector2" then moveState.X else 0
	local touchX = nil
	if builtinMoveAction then
		local builtinState = builtinMoveAction:GetState()
		if typeof(builtinState) == "Vector2" then
			touchX = builtinState.X
		end
	end
	local x = snapMoveX(pickMoveX(ownX, touchX))
	humanoid:Move(Vector3.new(x, 0, 0), false)
end

function Input.start()
	if started then
		return
	end
	started = true

	local folder = ensureInputsFolder()
	local context = folder:FindFirstChild(CONTEXT_NAME)
	if context and not context:IsA("InputContext") then
		context:Destroy()
		context = nil
	end
	if not context then
		context = Instance.new("InputContext")
		context.Name = CONTEXT_NAME
		context.Parent = folder
	end
	context.Enabled = true
	context.Priority = CONTEXT_PRIORITY
	context.Sink = true

	buildActions(context)
	builtinMoveAction = findBuiltinMoveAction()

	slamRemote = Remotes.get("Slam")
	Input.actions.Jump.Pressed:Connect(onJumpPressed)
	task.spawn(watchTouchJump)

	local ultimateRemote = Remotes.get("Ultimate")
	Input.actions.Skill.Pressed:Connect(function()
		ultimateRemote:FireServer()
	end)

	local recallRemote = Remotes.get("Recall")
	Input.actions.Recall.Pressed:Connect(function()
		recallRemote:FireServer({})
	end)

	RunService:BindToRenderStep(MOVE_RENDER_STEP, Enum.RenderPriority.Input.Value + 1, onInputStep)
end

-- Binds a touch GuiButton (Skill or Recall button from Hud) to one of the PlayContext actions.
function Input.bindTouchButton(actionName, guiButton)
	local action = Input.actions[actionName]
	assert(
		action ~= nil,
		("Input.bindTouchButton: call Input.start() first and use Move, Jump, Skill or Recall; got '%s'"):format(
			tostring(actionName)
		)
	)
	assert(
		typeof(guiButton) == "Instance" and guiButton:IsA("GuiButton"),
		"Input.bindTouchButton: guiButton must be a GuiButton"
	)
	local binding = action:FindFirstChild("Touch")
	if not (binding and binding:IsA("InputBinding")) then
		binding = Instance.new("InputBinding")
		binding.Name = "Touch"
		binding.Parent = action
	end
	binding.UIButton = guiButton
	return binding
end

-- Autopilot (M5) turns auto mode on while it drives Humanoid:Move; Move input is ignored then.
function Input.setAutoMode(on)
	assert(typeof(on) == "boolean", "Input.setAutoMode: on must be a boolean")
	autoMode = on
	if Input.actions.Move then
		Input.actions.Move.Enabled = not on
	end
	if builtinMoveAction then
		builtinMoveAction.Enabled = not on
	end
end

function Input.selfTest()
	assert(snapMoveX(0) == 0, "Input.selfTest: zero input")
	assert(snapMoveX(SNAP_THRESHOLD) == 0, "Input.selfTest: threshold is exclusive")
	assert(snapMoveX(SNAP_THRESHOLD + 0.01) == 1, "Input.selfTest: positive snap")
	assert(snapMoveX(-SNAP_THRESHOLD - 0.01) == -1, "Input.selfTest: negative snap")
	assert(snapMoveX(0.8) == 1 and snapMoveX(-1) == -1, "Input.selfTest: full deflection")
	assert(pickMoveX(0.1, 0.4) == 0.4, "Input.selfTest: larger thumbstick X wins")
	assert(pickMoveX(-0.6, 0.3) == -0.6, "Input.selfTest: larger key X wins")
	assert(pickMoveX(0.2, nil) == 0.2, "Input.selfTest: missing built-in MoveAction falls back to own state")
	assert(snapMoveX(pickMoveX(-0.2, -0.24)) == 0, "Input.selfTest: both under threshold gives no move")
	assert(snapMoveX(pickMoveX(-0.2, -0.26)) == -1, "Input.selfTest: built-in thumbstick snaps")
	assert(jumpReady(10, 10, 10), "Input.selfTest: grounded press jumps")
	assert(jumpReady(10.09, 10.09, 10), "Input.selfTest: press inside coyote window jumps")
	assert(not jumpReady(10.2, 10.2, 10), "Input.selfTest: press after coyote window is refused")
	assert(jumpReady(10.1, 10, 10.1), "Input.selfTest: early press fires on landing inside buffer")
	assert(not jumpReady(10.3, 10, 10.3), "Input.selfTest: press older than buffer is dropped")
	assert(not jumpReady(10, -math.huge, 10), "Input.selfTest: no press, no jump")
	assert(slamReady(10, 10, true, -math.huge), "Input.selfTest: press in the air slams")
	assert(not slamReady(10, 10, false, -math.huge), "Input.selfTest: no slam on the ground")
	assert(not slamReady(10.3, 10, true, -math.huge), "Input.selfTest: stale press does not slam")
	assert(not slamReady(10, 10, true, 10 - Economy.slam_cooldown_s), "Input.selfTest: slam waits out the padded cooldown")
	assert(slamReady(10, 10, true, 10 - SLAM_COOLDOWN_S - 1e-6), "Input.selfTest: slam again after the cooldown") -- 1e-6: 10 - (10 - 1.1) rounds below 1.1
end

return Input
