-- Player feel animation (GDD 17): run lean, jump stretch, landing squash, swing dip, follow-through and
-- per-attackStyle limb swings.
-- Visual only: cosmetic offsets layered on joint Transforms; no physics, Humanoid or server state is written.
local Players = game:GetService("Players")
local TRIP_STATES = {
	Enum.HumanoidStateType.FallingDown,
	Enum.HumanoidStateType.Ragdoll,
	Enum.HumanoidStateType.PlatformStanding,
}
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Formulas = require(Shared:WaitForChild("Formulas"))
local Client = script.Parent.Parent -- Features/ sits inside Client
local ClientState = require(Client:WaitForChild("ClientState"))
local LaneView = require(Client:WaitForChild("LaneView"))
local Theme = require(Client:WaitForChild("Theme"))
local Heroes = require(Shared:WaitForChild("Config"):WaitForChild("Heroes"))

local SWING = Theme.limbSwing
local LIMB_JOINTS = { RightShoulder = true, LeftShoulder = true, RightHip = true, LeftHip = true }
local MIRRORED = { RightShoulder = "LeftShoulder", LeftShoulder = "RightShoulder", RightHip = "LeftHip", LeftHip = "RightHip" }

local localPlayer = Players.LocalPlayer

local TOKENS = {
	leanMaxRad = math.rad(13), -- forward lean at full WalkSpeed
	leanRate = 10, -- 1/s, how fast the lean follows speed
	minWalkSpeed = 1, -- studs/s, keeps the lean ratio finite when WalkSpeed is 0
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
local swingAt = nil -- os.clock() of the local hero's last swing
local swingCount = 0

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

local function smooth(p)
	return p * p * (3 - 2 * p)
end

-- One whole swing, t 0..1 -> weights of the wind-up pose and the strike pose. Rest (0, 0) at both ends.
local function curve(t)
	local a, s, f = SWING.anticipationEnd, SWING.strikeEnd, SWING.followEnd
	if t <= 0 or t >= 1 then
		return 0, 0
	elseif t < a then
		return smooth(t / a), 0
	elseif t < s then
		local p = ((t - a) / (s - a)) ^ 2 -- accelerates into the hit
		return 1 - p, p
	elseif t < f then
		return 0, 1 + SWING.overshoot * math.sin(math.pi * (t - s) / (f - s))
	end
	return 0, 1 - smooth((t - f) / (1 - f))
end

-- Maps time since the last swing onto the curve. The wind-up plays before the next expected swing, so the strike
-- starts on the swing itself. Second result: true while winding up for that next swing.
local function swingPhase(since, interval, windup, winding)
	local a = SWING.anticipationEnd
	if winding and since > interval - windup and since < interval then
		return a * (since - (interval - windup)) / windup, true
	end
	local active = math.min(SWING.activeS, interval - windup)
	return math.min(a + (1 - a) * since / active, 1), false
end

-- Limb offset in torso axes. side flips yaw and roll (facing -X, or the mirrored arm).
local function limbOffset(limb, wind, hit, side, amp)
	local function axis(i)
		return math.rad(limb.wind[i] * wind + limb.hit[i] * hit) * amp
	end
	return CFrame.Angles(0, axis(2) * side, 0) * CFrame.Angles(axis(1), 0, axis(3) * side)
end

local function swingLimbs(record, style, left, facing, dt, wind, hit)
	local ease = 1 - math.exp(-SWING.easeRate * dt)
	record.wind += (wind - record.wind) * ease
	record.hit += (hit - record.hit) * ease
	local amp = if GuiService.ReducedMotionEnabled then SWING.reducedScale else 1
	local offsets = {}
	for _, limb in SWING.styles[style] or {} do
		local name = if left then MIRRORED[limb.joint] else limb.joint
		offsets[name] = limbOffset(limb, record.wind, record.hit, if left then -facing else facing, amp)
	end
	for name, slot in record.limbs do
		layer(slot, offsets[name] or CFrame.identity)
	end
end

-- Poses the limbs for the local swing; returns the torso dip (studs), pitch and yaw (radians).
local function swingPose(record, root, dt, now)
	if not swingAt then
		return 0, 0, 0
	end

	local since = now - swingAt
	local follow = pulse(since, TOKENS.followS)

	local state = ClientState.get()
	local upgrades = state.Upgrades
	local interval = 1 / Formulas.swingsPerSec(if upgrades and upgrades.speed then upgrades.speed else 0)
	local windup = math.min(TOKENS.anticipationS, interval * TOKENS.anticipationMaxShare)
	-- Same gate BladeVisual swings under, so no wind-up once the swings stop.
	local winding = root.Position.X > 0 and (state.spore == nil or state.spore > 0)
	local t, isWindup = swingPhase(since, interval, windup, winding)
	-- Eased, so the wind-up unwinds into the swing instead of snapping when it starts.
	local wanted = if isWindup then 1 else 0
	record.dip += (wanted - record.dip) * (1 - math.exp(-TOKENS.anticipationRate * dt))
	local dip = record.dip

	local hero = Heroes[localPlayer:GetAttribute("LeadHeroId") or ""]
	if hero then
		local count = if isWindup then swingCount + 1 else swingCount
		local left = SWING.alternate[hero.attackStyle] == true and count % 2 == 0
		local facing = if root.CFrame.LookVector.X < 0 then -1 else 1
		swingLimbs(record, hero.attackStyle, left, facing, dt, curve(t))
	end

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
	local record = { lean = 0, dip = 0, wind = 0, hit = 0, limbs = {}, stretchAt = -math.huge, squashAt = -math.huge }

	-- Parts stream in after CharacterAdded, so collect them as they arrive. Joints are Motor6D or AnimationConstraint.
	local function consider(item)
		if item:IsA("Motor6D") or item:IsA("AnimationConstraint") then
			if item.Name == "Root" or item.Name == "RootJoint" then
				record.rootSlot = { joint = item }
			elseif item.Name == "Waist" then
				record.waistSlot = { joint = item }
			else
				local name = item.Name:gsub(" ", "") -- R6 "Right Shoulder", R15 "RightShoulder"
				if LIMB_JOINTS[name] then
					record.limbs[name] = { joint = item }
				end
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

	LaneView.onSwing:Connect(function()
		swingAt = os.clock()
		swingCount += 1
	end)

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
	for _, t in { 0, 1 } do
		local wind, hit = curve(t)
		assert(wind == 0 and hit == 0, "PlayerAnim.selfTest: swing starts and ends at rest")
	end
	for i = 0, 100 do
		local wind, hit = curve(i / 100)
		assert(wind >= 0 and wind <= 1 and hit >= 0 and hit <= 1 + SWING.overshoot, "PlayerAnim.selfTest: curve range")
		for _, limbs in SWING.styles do
			for _, limb in limbs do
				for axis = 1, 3 do
					local deg = math.abs(limb.wind[axis] * wind + limb.hit[axis] * hit)
					assert(deg <= SWING.maxDeg, "PlayerAnim.selfTest: swing angle limit")
				end
			end
		end
	end
	local t, windingUp = swingPhase(0.5, 0.5, 0.1, true)
	assert(t == 1 and not windingUp, "PlayerAnim.selfTest: rest once the swing is over")
	t, windingUp = swingPhase(0.45, 0.5, 0.1, true)
	assert(windingUp and t > 0 and t < SWING.anticipationEnd, "PlayerAnim.selfTest: wind-up before the next swing")
	assert(math.abs(swingPhase(0, 0.5, 0.1, true) - SWING.anticipationEnd) < 1e-9, "PlayerAnim.selfTest: strike on the swing")
	for id, hero in Heroes do
		assert(SWING.styles[hero.attackStyle], "PlayerAnim.selfTest: no limb swing for " .. id)
	end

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
