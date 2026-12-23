-- Combat hit-feel: hit-stop, impact frame, crater rocks, ground shock ring, velocity streaks and body sparks (all pooled).
-- Visual only. Everything is built in start(); nothing is created or destroyed per hit. Calls are no-ops until start().
-- Dark base layer (LightEmission 0) under a bright additive layer (LightEmission 1) so it reads in daylight.
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local ClientState = require(Client:WaitForChild("ClientState"))
local MathUtil = require(Client:WaitForChild("MathUtil"))
local Pools = require(Client:WaitForChild("Pools"))
local Theme = require(Client:WaitForChild("Theme"))
local ZoneLighting = require(Client:WaitForChild("ZoneLighting"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Formulas = require(Shared:WaitForChild("Formulas"))

local C = Theme.fx.combat
local rng = Random.new()

local CombatFx = {}

local folder = nil
local craterPool, ringPool = nil, nil
local sparkPool, streakPool = nil, nil
local active = {} -- craters and rings being animated: { kind, age, life, ... }
local colorCache = {} -- Color3 -> ColorSequence
local raycast = RaycastParams.new()
raycast.FilterType = Enum.RaycastFilterType.Exclude
local grading = nil -- ColorCorrectionEffect
local impactStep = 0
local holdTracks = nil -- { [AnimationTrack] = speed } while a hit-stop runs
local holdToken = 0
local stopUntil = 0 -- os.clock() when the current hit-stop ends
local lastImpactAt = -math.huge

local function settings()
	return ClientState.get().Settings or {}
end

-- "auto" resolves by device, the same way World and ZoneLighting do.
function CombatFx.lowGfx()
	return ZoneLighting.isLow(settings().lowGfx, UserInputService.PreferredInput)
end

-- True during a hit-stop: VFX updaters hold their timers while it is.
function CombatFx.frozen()
	return os.clock() < stopUntil
end

local function sparkCount(tier)
	return C.sparkCrit + C.sparkCritStep * (math.clamp(tier, 1, 3) - 1)
end

-- Same rule as Fx.impact: the shake setting and the OS reduced-motion flag both turn flashes and holds off.
local function motionAllowed()
	return settings().shake ~= false and not GuiService.ReducedMotionEnabled
end

local function sequence(color)
	local s = colorCache[color]
	if not s then
		s = ColorSequence.new(color)
		colorCache[color] = s
	end
	return s
end

local function newPart(name, size, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Size = size
	p.Transparency = 1
	if shape then
		p.Shape = shape
	end
	p.CFrame = Pools.PARK_CF
	p.Parent = folder
	return p
end

-- Y of the floor under pos, ignoring characters; falls back to pos.Y.
local function groundY(pos)
	local ignore = { folder }
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	local squad = Workspace:FindFirstChild("Squad")
	if squad then
		table.insert(ignore, squad)
	end
	raycast.FilterDescendantsInstances = ignore
	local hit = Workspace:Raycast(pos + Vector3.new(0, C.groundRayUpStuds, 0), Vector3.new(0, -C.groundRayLenStuds, 0), raycast)
	return (if hit then hit.Position.Y else pos.Y) + C.groundLiftStuds
end

local function parkRocks(crater)
	for _, rock in crater.rocks do
		rock.Transparency = 1
		rock.CFrame = Pools.PARK_CF
	end
end

local function parkRing(ring)
	ring.main.Transparency = 1
	ring.dark.Transparency = 1
	ring.main.CFrame = Pools.PARK_CF
	ring.dark.CFrame = Pools.PARK_CF
end

local function createCrater()
	local rocks = table.create(C.craterRocks)
	for i = 1, C.craterRocks do
		local rock = newPart("CraterRock", C.craterRockStuds)
		rock.Material = Enum.Material.Slate
		rock.Color = C.craterRockColor
		rocks[i] = rock
	end
	return { rocks = rocks }
end

-- The ring mesh comes from the kit (Assets.VFX.M1_04*); a plain thin cylinder stands in if it is missing.
local function findRingTemplate()
	local assets = ReplicatedStorage:WaitForChild("Assets", Theme.fx.hero.assetWaitS)
	local vfx = assets and assets:WaitForChild("VFX", Theme.fx.hero.assetWaitS)
	if vfx then
		for _, item in vfx:GetChildren() do
			if item.Name:sub(1, #C.ringKit) == C.ringKit then
				return if item:IsA("BasePart") then item else item:FindFirstChildWhichIsA("BasePart", true)
			end
		end
	end
	warn("[combatFx] Assets.VFX." .. C.ringKit .. "* missing; using a plain disc")
	return nil
end

-- Turns the mesh's thinnest axis to world Y so the ring lies flat; returns the unit-longest base size and that rotation.
local function ringShape(template)
	local size = if template then template.Size else Vector3.new(1, 1, 0.1)
	local base = size / math.max(size.X, size.Y, size.Z)
	if base.Z <= base.X and base.Z <= base.Y then
		return base, CFrame.Angles(math.rad(90), 0, 0), Vector3.zAxis
	elseif base.X <= base.Y then
		return base, CFrame.Angles(0, 0, math.rad(90)), Vector3.xAxis
	end
	return base, CFrame.new(), Vector3.yAxis
end

local function buildRings()
	local template = findRingTemplate()
	local base, orient, thin = ringShape(template)
	local function create()
		local function layer()
			local p = if template then template:Clone() else Instance.new("Part")
			p:ClearAllChildren()
			p.Anchored = true
			p.CanCollide = false
			p.CanTouch = false
			p.CanQuery = false
			p.CastShadow = false
			p.Transparency = 1
			p.CFrame = Pools.PARK_CF
			p.Parent = folder
			return p
		end
		local main, dark = layer(), layer()
		main.Material = Enum.Material.Neon
		dark.Material = Enum.Material.SmoothPlastic
		dark.Color = C.ringDarkColor
		return { main = main, dark = dark, base = base, orient = orient, thin = thin }
	end
	ringPool = Pools.new(C.ringPoolSize, create, parkRing)
end

local function createSparks()
	local part = newPart("Sparks", Theme.fx.anchorSize)
	local function emitter(lightEmission)
		local e = Instance.new("ParticleEmitter")
		e.Rate = 0
		e.Enabled = false
		e.LightEmission = lightEmission
		e.Lifetime = C.sparkLife
		e.Speed = C.sparkSpeed
		e.SpreadAngle = Theme.fx.particleSpread
		e.Acceleration = Theme.fx.particleAccel
		e.Size = C.sparkSize
		e.Rotation = C.sparkRotation
		e.ZOffset = C.sparkZOffset
		e.Parent = part
		return e
	end
	local dark = emitter(0)
	dark.Color = sequence(C.sparkDarkColor)
	return { part = part, bright = emitter(1), dark = dark }
end

local function createStreak()
	local part = newPart("Streak", Theme.fx.anchorSize)
	local function emitter(lightEmission)
		local e = Instance.new("ParticleEmitter")
		e.Rate = 0
		e.Enabled = false
		e.LightEmission = lightEmission
		e.Orientation = Enum.ParticleOrientation.VelocityParallel
		e.EmissionDirection = Enum.NormalId.Front -- the part is aimed with lookAt, so Front is the swing direction
		e.SpreadAngle = Vector2.new(C.streakSpread, C.streakSpread)
		e.Lifetime = C.streakLife
		e.Speed = C.streakSpeed
		e.Size = C.streakSize
		e.Parent = part
		return e
	end
	local dark = emitter(0)
	dark.Color = sequence(C.streakDarkColor)
	return { part = part, emitter = emitter(1), dark = dark }
end

-- Pooled records come back after their burst has had time to play out.
local function releaseLater(pool, rec, seconds)
	task.delay(seconds, pool.release, rec)
end

local function update(dt)
	if CombatFx.frozen() then
		dt = 0
	end
	for i = #active, 1, -1 do
		local a = active[i]
		a.age += dt
		local t = math.min(1, a.age / a.life)
		if a.kind == "crater" then
			-- Up and out for the first half, back down for the second.
			local rise = math.sin(t * math.pi)
			for j, rock in a.crater.rocks do
				local angle = (j - 1) / #a.crater.rocks * 2 * math.pi
				local out = C.craterRadiusStuds * (0.5 + 0.5 * math.min(1, t * 2))
				rock.CFrame = CFrame.new(a.pos + Vector3.new(math.cos(angle) * out, rise * C.craterRiseStuds, math.sin(angle) * out))
					* CFrame.Angles(angle, rise, 0)
				rock.Transparency = if t < 1 then 0 else 1
			end
		else
			local size = a.diameter * (C.ringStartFrac + (1 - C.ringStartFrac) * (1 - (1 - t) * (1 - t)))
			local mesh = a.ring.base * size
			mesh = mesh * (Vector3.one - a.ring.thin) + a.ring.thin * C.ringThickStuds
			local cf = CFrame.new(a.pos) * a.ring.orient
			a.ring.main.Size = mesh
			a.ring.dark.Size = mesh * C.ringDarkGrow
			a.ring.main.CFrame = cf
			a.ring.dark.CFrame = cf
			a.ring.main.Transparency = t
			a.ring.dark.Transparency = if a.low then 1 else t
		end
		if t >= 1 then
			if a.kind == "crater" then
				craterPool.release(a.crater)
			else
				ringPool.release(a.ring)
			end
			table.remove(active, i)
		end
	end
end

-- Freezes the local hero's playing animations for seconds, then restores each one's own speed.
function CombatFx.hitstop(seconds)
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	local now = os.clock()
	if not motionAllowed() or now + seconds <= stopUntil then
		return -- a longer stop already covers this one
	end
	stopUntil = now + seconds
	if not animator then
		return
	end
	holdToken += 1
	local token = holdToken
	if not holdTracks then
		holdTracks = {}
		for _, track in animator:GetPlayingAnimationTracks() do
			holdTracks[track] = track.Speed
			track:AdjustSpeed(0)
		end
	end
	task.delay(seconds, function()
		if token ~= holdToken then
			return -- a newer hit-stop owns the restore
		end
		for track, speed in holdTracks do
			track:AdjustSpeed(speed)
		end
		holdTracks = nil
	end)
end

-- Black then white full-screen silhouette for a couple of frames; always restores the effect.
function CombatFx.impactFrame()
	if not grading or impactStep > 0 or CombatFx.lowGfx() or not motionAllowed() then
		return
	end
	if os.clock() - lastImpactAt < C.impactCooldownS then
		return
	end
	lastImpactAt = os.clock()
	impactStep = 1
	grading.Enabled = true
end

local function stepImpact()
	if impactStep == 0 then
		return
	end
	local frame = C.impactFrames[impactStep]
	if frame then
		grading.Contrast, grading.Saturation, grading.Brightness = frame.contrast, frame.saturation, frame.brightness
		impactStep += 1
	else
		grading.Enabled = false
		grading.Contrast, grading.Saturation, grading.Brightness = 0, 0, 0
		impactStep = 0
	end
end

function CombatFx.crater(pos, color)
	local crater = craterPool and not CombatFx.lowGfx() and craterPool.acquire()
	if not crater then
		return
	end
	for _, rock in crater.rocks do
		rock.Color = C.craterRockColor:Lerp(color, 0.15)
	end
	table.insert(active, { kind = "crater", crater = crater, age = 0, life = C.craterS, pos = Vector3.new(pos.X, groundY(pos), pos.Z) })
end

function CombatFx.shockRing(pos, color, radius)
	local ring = ringPool and ringPool.acquire()
	if not ring then
		return
	end
	local low = CombatFx.lowGfx()
	ring.main.Color = color
	table.insert(active, {
		kind = "ring",
		ring = ring,
		age = 0,
		life = C.ringS,
		low = low,
		diameter = radius * 2,
		pos = Vector3.new(pos.X, groundY(pos), pos.Z),
	})
end

-- Stretched streaks along dir for stab and kick hits.
function CombatFx.streak(from, dir, color)
	local rec = streakPool and streakPool.acquire()
	if not rec then
		return
	end
	rec.part.CFrame = CFrame.lookAt(from, from + dir)
	rec.emitter.Color = sequence(color)
	rec.emitter:Emit(C.streakCount)
	if not CombatFx.lowGfx() then
		rec.dark:Emit(C.streakCount)
	end
	releaseLater(streakPool, rec, C.streakLife.Max)
end

-- Body-hit sparks: a dark layer under a bright additive one (the dark layer is skipped on Low Graphics).
function CombatFx.sparks(pos, color, count)
	local rec = sparkPool and sparkPool.acquire()
	if not rec then
		return
	end
	rec.part.CFrame = CFrame.new(pos)
	rec.bright.Color = sequence(color)
	rec.bright.Drag = rng:NextNumber(C.sparkDrag.Min, C.sparkDrag.Max)
	rec.bright:Emit(count)
	if not CombatFx.lowGfx() then
		rec.dark.Drag = rng:NextNumber(C.sparkDrag.Min, C.sparkDrag.Max)
		rec.dark:Emit(count)
	end
	releaseLater(sparkPool, rec, C.sparkLife.Max)
end

-- Composite hits, called from Fx and SquadView. Only crits, slams and weak-point hits stop time.
function CombatFx.crit(pos, color, tier)
	CombatFx.sparks(pos, color, sparkCount(tier))
	CombatFx.hitstop(MathUtil.logHitstop(Formulas.critMult(tier)))
end

function CombatFx.echo(pos, color)
	CombatFx.sparks(pos, color, C.sparkEcho)
end

-- Overkill carried into the next column: a short streak across the gap.
function CombatFx.cleave(from, to, color)
	CombatFx.streak(from, to - from, color)
	CombatFx.echo(to, color)
end

function CombatFx.bossHit(pos, color)
	CombatFx.sparks(pos, color, C.sparkBoss)
end

function CombatFx.weakHit(pos, color)
	CombatFx.sparks(pos, color, sparkCount(3))
	CombatFx.hitstop(MathUtil.logHitstop(Economy.boss_weakpoint_mult))
end

function CombatFx.slam(pos, color)
	CombatFx.hitstop(MathUtil.logHitstop(Economy.slam_mult))
	CombatFx.impactFrame()
	CombatFx.crater(pos, color)
	CombatFx.shockRing(pos, color, C.ringSlamRadiusStuds)
end

function CombatFx.ultimate(pos, color)
	CombatFx.impactFrame()
	CombatFx.crater(pos, color)
	CombatFx.shockRing(pos, color, C.ringUltRadiusStuds)
end

function CombatFx.start()
	if folder then
		return
	end
	folder = Instance.new("Folder")
	folder.Name = "CombatFx"
	folder.Parent = Workspace
	craterPool = Pools.new(C.craterPoolSize, createCrater, parkRocks)
	sparkPool = Pools.new(C.sparkPoolSize, createSparks)
	streakPool = Pools.new(C.streakPoolSize, createStreak)
	grading = Instance.new("ColorCorrectionEffect")
	grading.Name = "ImpactFrame"
	grading.Enabled = false
	grading.Parent = Lighting
	task.spawn(buildRings) -- waits for Assets.VFX, so it must not block start
	RunService.Heartbeat:Connect(update)
	RunService.RenderStepped:Connect(stepImpact)
end

function CombatFx.selfTest()
	assert(C.sparkDrag.Min >= 5 and C.sparkDrag.Max <= 10, "CombatFx.selfTest: spark drag 5-10")
	assert(C.sparkRotation.Min == 0 and C.sparkRotation.Max == 360, "CombatFx.selfTest: spark rotation 0-360")
	assert(C.sparkZOffset >= 1 and C.sparkZOffset <= 2, "CombatFx.selfTest: spark ZOffset 1-2")
	assert(sparkCount(1) < sparkCount(2) and sparkCount(2) < sparkCount(3), "CombatFx.selfTest: sparks grow with tier")
	assert(sparkCount(9) == sparkCount(3) and C.sparkEcho < sparkCount(1), "CombatFx.selfTest: spark cap and echo size")
	local t1, t2 = MathUtil.logHitstop(Formulas.critMult(1)), MathUtil.logHitstop(Formulas.critMult(2))
	assert(t1 < t2, "CombatFx.selfTest: hit-stop grows with crit tier")
	assert(#C.impactFrames >= 1 and #C.impactFrames <= 3, "CombatFx.selfTest: impact frame is 1-3 frames")
	assert(C.craterRocks == 8, "CombatFx.selfTest: eight crater rocks")
	assert((C.sparkPoolSize + C.streakPoolSize) * 2 <= Theme.fx.maxEmitters, "CombatFx.selfTest: emitter budget")
	local base, _, thin = ringShape(nil)
	assert(base.Z < base.X and thin == Vector3.zAxis, "CombatFx.selfTest: flat ring turns its thin axis up")
end

return CombatFx
