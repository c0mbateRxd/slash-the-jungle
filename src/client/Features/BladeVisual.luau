-- Player blade visual (GDD 17): the Assets.Weapons.Katana model held in the right hand, with a Trail and a swing tilt.
-- Visual only: no damage, HP, coins or server state is read or changed here.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Client = script.Parent.Parent -- Features/ sits inside Client
local ClientState = require(Client:WaitForChild("ClientState"))
local Audio = require(Client:WaitForChild("Audio"))
local LaneView = require(Client:WaitForChild("LaneView"))
local Pools = require(Client:WaitForChild("Pools"))
local Theme = require(Client:WaitForChild("Theme"))

local localPlayer = Players.LocalPlayer

local TOKENS = Theme.blade

local folder = nil
local pool = nil
local owners = {} -- player -> pooled blade record
local swingStartAt = nil -- os.clock() of the swing in progress, nil when idle
local template = nil -- the Katana asset; nil uses the fallback Part

local function bladeLengthStuds(width)
	return TOKENS.baseLengthStuds + TOKENS.lengthPerStepStuds * (width - 1)
end

-- progress runs 0..1 over one swing; the blade rises to full tilt at the middle and returns.
local function tiltAt(progress)
	return math.sin(math.pi * progress) * TOKENS.swingTiltRad
end

local function widthOf(state)
	local upgrades = state.Upgrades
	return Formulas.cutWidth(if upgrades and upgrades.blade then upgrades.blade else 0)
end

-- Model:ScaleTo is absolute, so start from the scale the template was saved at.
local function scaleFor(templateScale, templateLength, length)
	return templateScale * length / templateLength
end

-- Model space (tip +Z, edge +X) to hand space.
local function gripRotation()
	return CFrame.Angles(TOKENS.gripPitchRad, 0, 0)
		* CFrame.Angles(0, TOKENS.gripYawRad, 0)
		* CFrame.Angles(0, 0, TOKENS.gripRollRad)
end

-- The swing chops about the hand's X axis; returned in the joint's own frame for Motor6D.Transform.
local function swingTransform(tilt)
	local rot = gripRotation()
	return rot:Inverse() * CFrame.Angles(-tilt, 0, 0) * rot
end

local function placeGrip(blade)
	local attachment = blade.hand and blade.hand:FindFirstChild("RightGripAttachment")
	local palm = (if attachment then attachment.Position else Vector3.zero) + TOKENS.gripOffsetStuds
	blade.grip.C0 = CFrame.new(palm) * gripRotation()
end

local function applySize(blade, width)
	local len = bladeLengthStuds(width)
	local joined = blade.grip.Part0
	blade.grip.Part0 = nil -- resizing a joined assembly would drag the character with it
	if blade.templateLength then
		blade.model:ScaleTo(scaleFor(blade.templateScale, blade.templateLength, len))
	else
		blade.root.Size = Vector3.new(TOKENS.thicknessStuds, TOKENS.thicknessStuds, len)
	end
	-- ScaleTo also scales joints and attachments, so write them after it.
	local centre = blade.centre * (if blade.templateLength then len / blade.templateLength else 1)
	local pommel = centre - Vector3.new(0, 0, len / 2)
	local function along(frac)
		return pommel + Vector3.new(0, 0, len * frac)
	end
	blade.bottom.Position = along(TOKENS.guardLengthFrac)
	blade.tip.Position = along(1)
	blade.grip.C1 = CFrame.new(along(TOKENS.gripLengthFrac))
	placeGrip(blade)
	blade.grip.Part0 = joined
	blade.trail.Lifetime = TOKENS.trailBaseLifeS + TOKENS.trailLifePerStepS * (width - 1)
end

local function findTemplate()
	local assets = ReplicatedStorage:WaitForChild("Assets", TOKENS.assetWaitS)
	local weapons = assets and assets:WaitForChild("Weapons", TOKENS.assetWaitS)
	local katana = weapons and weapons:WaitForChild("Katana", TOKENS.assetWaitS)
	if katana and katana:IsA("Model") and katana.PrimaryPart then
		return katana
	end
	warn("[blade] Assets.Weapons.Katana missing; using the plain blade")
	return nil
end

local function fallbackModel()
	local model = Instance.new("Model")
	local part = Instance.new("Part")
	part.Name = "Blade"
	part.Material = Enum.Material.Neon
	part.Color = Theme.colors.gems
	part.Parent = model
	model.PrimaryPart = part
	return model
end

-- Runs only at pool warm-up, never per frame.
local function createBlade()
	local model = if template then template:Clone() else fallbackModel()
	model.Name = "Blade"
	local root = model.PrimaryPart
	if template then
		-- The asset is a side-by-side pair of the same sword; only one goes in the hand.
		for _, item in model:GetDescendants() do
			if item ~= root and item:IsA("MeshPart") and root:IsA("MeshPart") and item.MeshId == root.MeshId then
				item:Destroy()
			end
		end
	end
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = false
			item.Massless = true
			item.CanCollide = false
			item.CanTouch = false
			item.CanQuery = false
			item.CastShadow = false
		end
	end
	root.Anchored = true

	local bottom = Instance.new("Attachment")
	bottom.Parent = root
	local tip = Instance.new("Attachment")
	tip.Parent = root

	local trail = Instance.new("Trail")
	trail.Attachment0 = bottom
	trail.Attachment1 = tip
	trail.Color = ColorSequence.new(if template then TOKENS.trailColor else Theme.colors.gems)
	trail.LightEmission = 1
	trail.Enabled = false
	trail.Parent = root

	-- Motor6D is a rigid joint whose Transform is the runtime channel for the swing tilt.
	-- A direct child of the model named "Grip": PlayerAnim looks it up there.
	local grip = Instance.new("Motor6D")
	grip.Name = "Grip"
	grip.Part1 = root
	grip.Parent = model

	local blade = { model = model, root = root, grip = grip, trail = trail, bottom = bottom, tip = tip }
	blade.centre = Vector3.zero
	if template then
		local boxCFrame, boxSize = model:GetBoundingBox()
		blade.templateScale = model:GetScale()
		blade.templateLength = boxSize.Z
		blade.centre = root.CFrame:PointToObjectSpace(boxCFrame.Position)
	end
	applySize(blade, 1)
	model:PivotTo(Pools.PARK_CF)
	model.Parent = folder
	return blade
end

local function parkBlade(blade)
	blade.grip.Part0 = nil
	blade.grip.Transform = CFrame.new()
	blade.hand = nil
	blade.lastTilt = nil
	blade.trail.Enabled = false
	blade.root.Anchored = true
	blade.model:PivotTo(Pools.PARK_CF)
end

local function detach(player)
	local blade = owners[player]
	if not blade then
		return
	end
	owners[player] = nil
	pool.release(blade)
end

local function attach(player, character)
	local humanoid = character:WaitForChild("Humanoid")
	local handName = if humanoid.RigType == Enum.HumanoidRigType.R15 then "RightHand" else "Right Arm"
	local hand = character:WaitForChild(handName)
	if player.Character ~= character then
		return -- the character was removed while we waited for its parts
	end

	local blade = pool.acquire()
	if not blade then
		return
	end
	local isLocal = player == localPlayer
	-- Other players' blades stay at base size with no trail: their levels are not sent to this client.
	applySize(blade, if isLocal then widthOf(ClientState.get()) else 1)
	blade.hand = hand
	placeGrip(blade)
	blade.grip.Part0 = hand
	blade.root.Anchored = false
	blade.trail.Enabled = false -- updateLocalSwing turns it on for the local swing only
	owners[player] = blade
end

local function updateLocalSwing(blade, now)
	if swingStartAt and now - swingStartAt >= Theme.fx.swingDurationS then
		swingStartAt = nil
	end
	local tilt = if swingStartAt then tiltAt((now - swingStartAt) / Theme.fx.swingDurationS) else 0
	if tilt ~= blade.lastTilt then -- idle frames skip the joint write
		blade.lastTilt = tilt
		blade.grip.Transform = swingTransform(tilt)
	end
	-- Trail only during a swing: always on, walking dragged a ribbon behind the hand (owner report 2026-12-23).
	local swinging = swingStartAt ~= nil
	if blade.trail.Enabled ~= swinging then
		blade.trail.Enabled = swinging
	end
end

local BladeVisual = {}

function BladeVisual.start()
	if folder then
		return
	end
	folder = Instance.new("Folder")
	folder.Name = "Blades"
	folder.Parent = Workspace
	template = findTemplate()
	pool = Pools.new(Economy.server.max_players, createBlade, parkBlade)
	-- Swing only when LaneView really swings at a column or boss, not on a timer.
	LaneView.onSwing:Connect(function()
		swingStartAt = os.clock()
		Audio.play("katana_swing")
	end)

	local function watch(player)
		player.CharacterAdded:Connect(function(character)
			detach(player)
			task.spawn(attach, player, character)
		end)
		player.CharacterRemoving:Connect(function()
			detach(player)
		end)
		if player.Character then
			task.spawn(attach, player, player.Character)
		end
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(detach)

	ClientState.Changed:Connect(function(_, patch)
		local blade = owners[localPlayer]
		if blade and patch.Upgrades then
			applySize(blade, widthOf(ClientState.get()))
		end
	end)

	RunService.Heartbeat:Connect(function()
		local blade = owners[localPlayer]
		if blade then
			updateLocalSwing(blade, os.clock())
		end
	end)
end

function BladeVisual.selfTest()
	assert(bladeLengthStuds(1) == TOKENS.baseLengthStuds, "BladeVisual.selfTest: base length")
	assert(bladeLengthStuds(6) > bladeLengthStuds(1), "BladeVisual.selfTest: length must grow with width")
	assert(math.abs(tiltAt(0)) < 1e-9 and math.abs(tiltAt(1)) < 1e-9, "BladeVisual.selfTest: tilt must start and end at 0")
	assert(math.abs(tiltAt(0.5) - TOKENS.swingTiltRad) < 1e-9, "BladeVisual.selfTest: peak tilt at mid-swing")
	assert(math.abs(scaleFor(0.1, 5, 10) - 0.2) < 1e-9, "BladeVisual.selfTest: scale follows length")
	local rot = gripRotation()
	local pointing = rot * Vector3.new(0, 0, 1)
	assert(pointing.Y > 0 and pointing.Z < 0, "BladeVisual.selfTest: blade points forward-up")
	assert((rot * Vector3.new(1, 0, 0)).Y < 0, "BladeVisual.selfTest: edge faces down")
	assert((rot * swingTransform(TOKENS.swingTiltRad) * Vector3.new(0, 0, 1)).Y < pointing.Y, "BladeVisual.selfTest: swing chops down")
	assert(Formulas.cutWidth(0) == 1, "BladeVisual.selfTest: width 1 at level 0")
end

return BladeVisual
