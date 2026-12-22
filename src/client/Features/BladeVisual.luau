-- Player blade visual (GDD 17): a neon Part held in the right hand, with a Trail and a swing tilt.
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
local Pools = require(Client:WaitForChild("Pools"))
local Theme = require(Client:WaitForChild("Theme"))

local localPlayer = Players.LocalPlayer

-- Visual-only sizes; shortcut: move these to Theme.lua with the other FX tokens, upgrade: Theme is outside this task's files.
local TOKENS = {
	baseLengthStuds = 3,
	lengthPerStepStuds = 0.5,
	thicknessStuds = 0.3,
	trailBaseLifeS = 0.15,
	trailLifePerStepS = 0.05,
	swingTiltRad = math.rad(75),
}

local folder = nil
local pool = nil
local owners = {} -- player -> pooled blade record
local lastSwingAt = 0
local swingStartAt = nil -- os.clock() of the swing in progress, nil when idle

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

local function applySize(blade, width)
	local len = bladeLengthStuds(width)
	blade.part.Size = Vector3.new(TOKENS.thicknessStuds, len, TOKENS.thicknessStuds)
	blade.bottom.Position = Vector3.new(0, -len / 2, 0)
	blade.tip.Position = Vector3.new(0, len / 2, 0)
	blade.grip.C0 = CFrame.new(0, len / 2, 0) -- blade base sits at the hand
	blade.trail.Lifetime = TOKENS.trailBaseLifeS + TOKENS.trailLifePerStepS * (width - 1)
end

-- Runs only at pool warm-up, never per frame.
local function createBlade()
	local part = Instance.new("Part")
	part.Name = "Blade"
	part.Material = Enum.Material.Neon
	part.Color = Theme.colors.gems
	part.Massless = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Anchored = true
	part.CFrame = Pools.PARK_CF
	part.Parent = folder

	local bottom = Instance.new("Attachment")
	bottom.Parent = part
	local tip = Instance.new("Attachment")
	tip.Parent = part

	local trail = Instance.new("Trail")
	trail.Attachment0 = bottom
	trail.Attachment1 = tip
	trail.Color = ColorSequence.new(Theme.colors.gems)
	trail.LightEmission = 1
	trail.Enabled = false
	trail.Parent = part

	-- Motor6D is a rigid joint whose Transform is the runtime channel for the swing tilt.
	local grip = Instance.new("Motor6D")
	grip.Name = "Grip"
	grip.Part1 = part
	grip.Parent = part

	local blade = { part = part, grip = grip, trail = trail, bottom = bottom, tip = tip }
	applySize(blade, 1)
	return blade
end

local function parkBlade(blade)
	blade.grip.Part0 = nil
	blade.grip.Transform = CFrame.new()
	blade.trail.Enabled = false
	blade.part.Anchored = true
	blade.part.CFrame = Pools.PARK_CF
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
	blade.grip.Part0 = hand
	blade.part.Anchored = false
	blade.trail.Enabled = isLocal
	owners[player] = blade
end

local function updateLocalSwing(blade, now)
	if swingStartAt and now - swingStartAt >= Theme.fx.swingDurationS then
		swingStartAt = nil
	end
	local tilt = if swingStartAt then tiltAt((now - swingStartAt) / Theme.fx.swingDurationS) else 0
	if tilt ~= blade.lastTilt then -- idle frames skip the joint write
		blade.lastTilt = tilt
		blade.grip.Transform = CFrame.Angles(0, 0, -tilt)
	end

	local state = ClientState.get()
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or root.Position.X <= 0 or (state.spore ~= nil and state.spore <= 0) then
		return
	end
	-- shortcut: swings whenever the player is in the lane, not only when a column is in reach (LaneView exposes no swing signal), upgrade: listen for LaneView's predicted swing.
	local speedL = if state.Upgrades and state.Upgrades.speed then state.Upgrades.speed else 0
	if now - lastSwingAt >= 1 / Formulas.swingsPerSec(speedL) then
		lastSwingAt = now
		swingStartAt = now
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
	pool = Pools.new(Economy.server.max_players, createBlade, parkBlade)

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
	assert(Formulas.cutWidth(0) == 1, "BladeVisual.selfTest: width 1 at level 0")
end

return BladeVisual
