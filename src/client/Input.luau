-- Client input: Input Action System (GDD 06 control table, GDD 09 "Movement and camera", design item 21).
-- PlayContext binds Move (X only), Jump, Skill and Recall for keyboard and gamepad. Roblox's built-in
-- PlayerModule supplies the touch thumbstick (its MoveAction is read, name UNVERIFIED) and touch Jump.
-- Skill and Recall touch GuiButtons bind through Input.bindTouchButton(actionName, guiButton).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local COYOTE_S = Theme.input.coyoteS
local BUFFER_S = Theme.input.bufferS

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

local jumpPressedAt = -math.huge
local groundedAt = -math.huge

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

	Input.actions.Jump.Pressed:Connect(function()
		jumpPressedAt = os.clock()
		tryJump()
	end)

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
end

return Input
