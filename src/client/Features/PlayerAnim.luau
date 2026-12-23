-- Player feel animation (GDD 17): run lean, jump stretch, landing squash, swing dip and follow-through.
-- Visual only: cosmetic offsets layered on joint Transforms; no physics, Humanoid or server state is written.
local Players = game:GetService("Players")
local TRIP_STATES = {
	Enum.HumanoidStateType.FallingDown,
	Enum.HumanoidStateType.Ragdoll,
	Enum.HumanoidStateType.PlatformStanding,
}
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Formulas = require(Shared:WaitForChild("Formulas"))
local Client = script.Parent.Parent -- Features/ sits inside Client
local ClientState = require(Client:WaitForChild("ClientState"))

local localPlayer = Players.LocalPlayer

local TOKENS = {
	leanMaxRad = math.rad(13), -- forward lean at full WalkSpeed
	leanRate = 10, -- 1/s, how fast the lean follows speed
	minWalkSpeed = 1, -- studs/s, keeps the lean ratio finite when WalkSpeed is 0
	gripRetryS = 0.25, -- between searches while the blade is missing
	jumpVelY = 12, -- studs/s upward that counts as a takeoff
	fallVelY = -14, -- studs/s downward that arms a landing
	landedVelY = -2, -- studs/s; the fall has stopped above this
	stretchS = 0.22,
	stretchStuds = 0.3,
	stretchRad = math.rad(7), -- backward arch
	squashS = 0.2,
	squashStuds = 0.5,
	squashRad = math.rad(12), -- forward crunch
	anticipationS = 0.11,
	anticipationMaxShare = 0.35, -- of the swing interval, so fast swings keep some rest
	anticipationRate = 25, -- 1/s, easing into and out of the wind-up
	anticipationStuds = 0.18,
	anticipationPitchRad = math.rad(8), -- lean back
	anticipationYawRad = math.rad(16), -- wind up, blade side back
	followS = 0.24,
	followPitchRad = math.rad(14),
	followYawRad = math.rad(24),
}

local records = {} -- player -> per-character record

-- 0 -> 1 -> 0 over one duration, 0 outside it.
local function pulse(t, duration)
	if t <= 0 or t >= duration then
		return 0
	end
	return math.sin(math.pi * t / duration)
end

-- Applies an offset given in Part0 axes on top of whatever the Animator wrote this frame.
local function layer(slot, offset)
	local joint = slot.joint
	local current = joint.Transform
	-- If nothing overwrote our last write, reuse its base so offsets never stack.
	if slot.written and current:FuzzyEq(slot.written) then
		current = slot.base
	end
	-- AnimationConstraint has no C0; its Attachment0 plays that role.
	local frame
	if joint.ClassName == "AnimationConstraint" then
		frame = joint.Attachment0 and joint.Attachment0.CFrame
	else
		frame = joint.C0
	end
	local rot = if frame then frame.Rotation else CFrame.identity -- rotated only on R6's RootJoint
	slot.base = current
	slot.written = rot:Inverse() * offset * rot * current
	joint.Transform = slot.written
end

local function updateAir(record, velY, now)
	if velY > TOKENS.jumpVelY and not record.rising then
		record.rising = true
		record.stretchAt = now
	elseif velY <= 0 then
		record.rising = false
	end
	if velY < TOKENS.fallVelY then
		record.falling = true
	elseif record.falling and velY > TOKENS.landedVelY then
		record.falling = false
		record.squashAt = now
	end
end

local function findGrip(record, now)
	local grip = record.grip
	if grip and grip.Part0 == record.hand then
		return grip
	end
	record.grip = nil
	if now < (record.gripRetryAt or 0) then
		return nil
	end
	record.gripRetryAt = now + TOKENS.gripRetryS
	local blades = Workspace:FindFirstChild("Blades")
	if blades and record.hand then
		for _, blade in blades:GetChildren() do
			local candidate = blade:FindFirstChild("Grip")
			if candidate and candidate.Part0 == record.hand then
				record.grip = candidate
				break
			end
		end
	end
	return record.grip
end

-- Returns dip (studs), pitch and yaw (radians) for the local swing.
local function swingPose(record, root, dt, now)
	local grip = findGrip(record, now)
	-- BladeVisual tilts the grip only while a swing runs, so leaving identity marks a swing start.
	local swinging = grip ~= nil and not grip.Transform:FuzzyEq(CFrame.identity)
	if swinging and not record.swinging then
		record.swingAt = now
	end
	record.swinging = swinging
	if not record.swingAt then
		return 0, 0, 0
	end

	local since = now - record.swingAt
	local follow = pulse(since, TOKENS.followS)

	local state = ClientState.get()
	local upgrades = state.Upgrades
	local interval = 1 / Formulas.swingsPerSec(if upgrades and upgrades.speed then upgrades.speed else 0)
	local windup = math.min(TOKENS.anticipationS, interval * TOKENS.anticipationMaxShare)
	local wanted = 0
	-- Same gate BladeVisual swings under, so no wind-up once the swings stop.
	if root.Position.X > 0 and (state.spore == nil or state.spore > 0) then
		wanted = if since > interval - windup and since < interval then 1 else 0
	end
	-- Eased, so the wind-up unwinds into the swing instead of snapping when it starts.
	record.dip += (wanted - record.dip) * (1 - math.exp(-TOKENS.anticipationRate * dt))
	local dip = record.dip

	return dip * TOKENS.anticipationStuds,
		dip * TOKENS.anticipationPitchRad - follow * TOKENS.followPitchRad,
		follow * TOKENS.followYawRad - dip * TOKENS.anticipationYawRad
end

local function step(player, record, dt, now)
	local root, humanoid, joint = record.root, record.humanoid, record.rootSlot
	if not (root and humanoid and joint) or humanoid.Health <= 0 then
		return
	end
	local animator = record.animator
	if animator and animator.EvaluationThrottled then
		return
	end

	local velocity = root.AssemblyLinearVelocity
	updateAir(record, velocity.Y, now)

	local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	local target = math.clamp(speed / math.max(humanoid.WalkSpeed, TOKENS.minWalkSpeed), 0, 1) * TOKENS.leanMaxRad
	record.lean += (target - record.lean) * (1 - math.exp(-TOKENS.leanRate * dt))

	local stretch = pulse(now - record.stretchAt, TOKENS.stretchS)
	local squash = pulse(now - record.squashAt, TOKENS.squashS)
	local y = stretch * TOKENS.stretchStuds - squash * TOKENS.squashStuds
	-- Negative X rotation tips the torso forward (characters face -Z).
	local pitch = stretch * TOKENS.stretchRad - squash * TOKENS.squashRad - record.lean
	local swingPitch, swingYaw = 0, 0

	if player == localPlayer then
		local dip
		dip, swingPitch, swingYaw = swingPose(record, root, dt, now)
		y -= dip
	end

	local waist = record.waistSlot
	if not waist then -- R6 has no waist: the swing goes through the root joint
		pitch += swingPitch
	end
	layer(joint, CFrame.new(0, y, 0) * CFrame.Angles(pitch, if waist then 0 else swingYaw, 0))
	if waist then
		layer(waist, CFrame.Angles(swingPitch, swingYaw, 0))
	end
end

local function release(player)
	local record = records[player]
	if record then
		records[player] = nil
		record.added:Disconnect()
	end
end

local function track(player, character)
	release(player)
	local record = { lean = 0, dip = 0, stretchAt = -math.huge, squashAt = -math.huge }

	-- Parts stream in after CharacterAdded, so collect them as they arrive. Joints are Motor6D or AnimationConstraint.
	local function consider(item)
		if item:IsA("Motor6D") or item:IsA("AnimationConstraint") then
			if item.Name == "Root" or item.Name == "RootJoint" then
				record.rootSlot = { joint = item }
			elseif item.Name == "Waist" then
				record.waistSlot = { joint = item }
			end
		elseif item:IsA("Humanoid") then
			record.humanoid = item
			-- Humanoid state is client-owned: the server's SetStateEnabled never reached it, so the hero tripped
			-- into FallingDown and stayed flat near the boss (playtest 2026-12-23).
			if player == Players.LocalPlayer then
				for _, state in TRIP_STATES do
					item:SetStateEnabled(state, false)
				end
			end
		elseif item:IsA("Animator") then
			record.animator = item
		elseif item.Name == "HumanoidRootPart" then
			record.root = item
		elseif item.Name == "RightHand" or item.Name == "Right Arm" then
			record.hand = item
		end
	end

	record.added = character.DescendantAdded:Connect(consider)
	for _, item in character:GetDescendants() do
		consider(item)
	end
	records[player] = record
end

local PlayerAnim = {}
local started = false

function PlayerAnim.start()
	if started then
		return
	end
	started = true

	local function watch(player)
		player.CharacterAdded:Connect(function(character)
			track(player, character)
		end)
		player.CharacterRemoving:Connect(function()
			release(player)
		end)
		if player.Character then
			track(player, player.Character)
		end
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(release)

	-- PreSimulation runs after the Animator has written this frame's Transforms.
	RunService.PreSimulation:Connect(function(dt)
		local now = os.clock()
		for player, record in records do
			step(player, record, dt, now)
		end
	end)
end

function PlayerAnim.selfTest()
	assert(pulse(0, 1) == 0 and pulse(1, 1) == 0 and pulse(-1, 1) == 0, "PlayerAnim.selfTest: pulse is 0 outside")
	assert(math.abs(pulse(0.5, 1) - 1) < 1e-9, "PlayerAnim.selfTest: pulse peaks at the middle")

	local record = { stretchAt = 0, squashAt = 0 }
	updateAir(record, TOKENS.jumpVelY + 1, 1)
	updateAir(record, TOKENS.jumpVelY + 1, 2)
	assert(record.stretchAt == 1, "PlayerAnim.selfTest: one stretch per takeoff")
	updateAir(record, TOKENS.fallVelY - 1, 3)
	updateAir(record, 0, 4)
	updateAir(record, 0, 5)
	assert(record.squashAt == 4, "PlayerAnim.selfTest: one squash per landing")

	local joint = { Transform = CFrame.identity, C0 = CFrame.Angles(math.pi / 2, 0, 0) }
	local slot = { joint = joint }
	layer(slot, CFrame.new(0, 1, 0))
	layer(slot, CFrame.new(0, 1, 0))
	local moved = joint.C0.Rotation * joint.Transform.Position
	assert((moved - Vector3.new(0, 1, 0)).Magnitude < 1e-3, "PlayerAnim.selfTest: offsets must not stack")

	local constraint = { ClassName = "AnimationConstraint", Transform = CFrame.identity, Attachment0 = { CFrame = joint.C0 } }
	layer({ joint = constraint }, CFrame.new(0, 1, 0))
	assert(constraint.Transform:FuzzyEq(joint.Transform), "PlayerAnim.selfTest: constraint joints use Attachment0")
end

return PlayerAnim
