-- Per-hero basic-swing and Ultimate VFX in the lead hero's colours: Beam crescents for swings, pooled kit meshes (Assets.VFX) for Ultimates.
-- Visual only; SquadView calls HeroSwingVfx.play for Ultimates. Nothing is created or destroyed after start().
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Heroes = require(Shared:WaitForChild("Config"):WaitForChild("Heroes"))
local Client = script.Parent.Parent
local ClientState = require(Client:WaitForChild("ClientState"))
local CombatFx = require(script.Parent:WaitForChild("CombatFx"))
local LaneView = require(Client:WaitForChild("LaneView"))
local Pools = require(Client:WaitForChild("Pools"))
local Theme = require(Client:WaitForChild("Theme"))

local FX = Theme.fx.hero
local localPlayer = Players.LocalPlayer

local folder = nil
local pools = {} -- kit name -> pool of records { main, accent, emitter, base, axisVec, orient }
local active = {}
local colours = {} -- hex -> Color3

local function colour(hex)
	local c = colours[hex]
	if not c then
		c = Color3.fromHex(hex)
		colours[hex] = c
	end
	return c
end

-- Mesh-space size: longest side = studs, other sides scaled by thin; lengthStuds (optional) replaces the longest side.
local function sizeOf(base, axisVec, studs, thin, lengthStuds)
	local size = base * studs
	local long = size:Dot(axisVec)
	local k = if lengthStuds then lengthStuds / long else 1
	return size * (Vector3.one * thin + axisVec * (k - thin))
end

local function longestAxis(size)
	if size.X >= size.Y and size.X >= size.Z then
		return Vector3.xAxis, CFrame.new()
	elseif size.Y >= size.Z then
		return Vector3.yAxis, CFrame.Angles(0, 0, math.rad(90)) -- Y long: lay it along the lane
	end
	return Vector3.zAxis, CFrame.Angles(0, math.rad(90), 0)
end

local function findTemplate(prefix)
	local assets = ReplicatedStorage:WaitForChild("Assets", FX.assetWaitS)
	local vfx = assets and assets:WaitForChild("VFX", FX.assetWaitS)
	if vfx then
		for _, item in vfx:GetChildren() do
			if item.Name:sub(1, #prefix) == prefix then
				return if item:IsA("BasePart") then item else item:FindFirstChildWhichIsA("BasePart", true)
			end
		end
	end
	warn("[heroVfx] Assets.VFX." .. prefix .. "* missing; using a plain block")
	return nil
end

local function newVfxPart(template)
	local part = if template then template:Clone() else Instance.new("Part")
	part:ClearAllChildren()
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Transparency = 1
	part.CFrame = Pools.PARK_CF
	part.Parent = folder
	return part
end

local function createRecord(kit, template)
	local main = newVfxPart(template)
	local size = main.Size
	local axisVec, orient = longestAxis(size)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Rate = 0
	emitter.LightEmission = 1
	emitter.Lifetime = Theme.fx.particleLifetime
	emitter.Speed = Theme.fx.particleSpeed
	emitter.SpreadAngle = Theme.fx.particleSpread
	emitter.Acceleration = Theme.fx.particleAccel
	emitter.Size = Theme.fx.particleSize
	emitter.Parent = main
	return {
		main = main,
		accent = newVfxPart(template),
		emitter = emitter,
		base = size / math.max(size.X, size.Y, size.Z),
		axisVec = axisVec,
		orient = if kit.alignLongest then orient else kit.orient,
	}
end

local function park(rec)
	rec.main.Transparency = 1
	rec.accent.Transparency = 1
	rec.main.CFrame = Pools.PARK_CF
	rec.accent.CFrame = Pools.PARK_CF
end

local function lowGfx()
	local settings = ClientState.get().Settings
	return settings ~= nil and settings.lowGfx == true
end

-- Writes the record's pose and fade for progress t (0..1).
local function place(e, t)
	local rec = e.rec
	local ease = 1 - (1 - t) * (1 - t)
	local scale = FX.startScale + (1 - FX.startScale) * ease
	local fade = if t < e.hold then 0 else (t - e.hold) / (1 - e.hold)
	local length = if e.streak then math.max(FX.minStreakStuds, e.reach * t) else nil
	local size = sizeOf(rec.base, rec.axisVec, e.studs * scale, e.thin, length)
	local pos = if e.follow then e.follow.Position + e.offset else e.origin
	if e.reach then
		pos += Vector3.new(e.dir * (if e.streak then e.reach * t / 2 else e.reach * t), 0, 0)
	end
	local cf = CFrame.new(pos)
		* CFrame.Angles(0, if e.dir < 0 then math.pi else 0, e.roll)
		* CFrame.Angles(0, e.spin * t, 0)
		* rec.orient
	rec.main.Size = size
	rec.main.CFrame = cf
	rec.main.Transparency = FX.startTransparency + (1 - FX.startTransparency) * fade
	if not e.lowGfx then
		rec.accent.Size = size * FX.accentScale
		rec.accent.CFrame = cf
		rec.accent.Transparency = FX.accentTransparency + (1 - FX.accentTransparency) * fade
	end
end

local HeroSwingVfx = {}

-- spec: dir (+1/-1), origin (Vector3) or follow (BasePart) + offset, life, studs, primary/accent (hex),
-- optional: thin, roll, spin (rad over life), hold (0..1 full-strength share), reach (sweep studs), streak, emit, dark (hex).
function HeroSwingVfx.play(kitName, spec)
	local pool = pools[kitName]
	local rec = pool and pool.acquire()
	if not rec then
		return
	end
	local low = lowGfx()
	local e = {
		rec = rec,
		dir = spec.dir,
		origin = spec.origin,
		follow = spec.follow,
		offset = spec.offset or Vector3.zero,
		life = spec.life,
		age = 0,
		studs = spec.studs,
		thin = spec.thin or 1,
		roll = spec.roll or 0,
		spin = spec.spin or 0,
		hold = spec.hold or 0,
		reach = spec.reach,
		streak = spec.streak,
		lowGfx = low,
		pool = pool,
	}
	rec.main.Color = colour(spec.primary)
	-- A dark spec makes the under-layer plain (no glow) beneath the glowing main layer; without it both glow.
	rec.accent.Color = colour(spec.dark or spec.accent)
	rec.accent.Material = if spec.dark then Enum.Material.SmoothPlastic else Enum.Material.Neon
	place(e, 0)
	if spec.emit and not low then
		rec.emitter.Color = ColorSequence.new(colour(spec.accent))
		rec.emitter:Emit(spec.emit)
	end
	active[#active + 1] = e
end

-- Basic-swing crescent (docs/research/vfx/web-rbx-vfx.md 1.1): two curved Beams on one anchor part, built once in
-- start(). The outer blade runs core->mid colour and tapers to a point; a white core rides on top. Rotating the anchor
-- sweeps the crescent downward over the swing; transparency fades it out after holdFrac.
local ARC = FX.arc
local arcPool = nil
local arcActive = {}
local WHITE = ColorSequence.new(Color3.new(1, 1, 1))

local function arcBeam(a0, a1, width0, width1, zOffset, parent)
	local beam = Instance.new("Beam")
	beam.Attachment0 = a0
	beam.Attachment1 = a1
	beam.FaceCamera = true
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Segments = ARC.segments
	beam.Width0 = width0
	beam.Width1 = width1
	beam.ZOffset = zOffset
	beam.Enabled = false
	beam.Parent = parent
	return beam
end

local function createArc()
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.one
	local a0 = Instance.new("Attachment")
	a0.Parent = part
	local a1 = Instance.new("Attachment")
	a1.Parent = part
	local rec = {
		part = part,
		a0 = a0,
		a1 = a1,
		outer = arcBeam(a0, a1, ARC.widthStuds, ARC.tailWidthStuds, 0, part),
		core = arcBeam(a0, a1, ARC.coreWidthStuds, 0, ARC.coreZOffset, part),
	}
	part.Parent = folder
	return rec
end

local function parkArc(rec)
	rec.outer.Enabled = false
	rec.core.Enabled = false
	rec.part.CFrame = Pools.PARK_CF
end

local function placeArc(e, t)
	local ease = 1 - (1 - t) * (1 - t)
	local fade = if t < ARC.holdFrac then 0 else (t - ARC.holdFrac) / (1 - ARC.holdFrac)
	local x = if e.reach then e.dir * e.reach * ease else 0
	local angle = if e.thrust then 0 else e.dir * (e.roll + ARC.sweepRad * (0.5 - ease))
	e.rec.part.CFrame = CFrame.new(e.origin + Vector3.new(x, 0, 0)) * CFrame.Angles(0, 0, angle)
	local seq = NumberSequence.new(fade, 1)
	e.rec.outer.Transparency = seq
	e.rec.core.Transparency = seq
end

-- One crescent in the hero's palette; cross_slash draws two with opposite roll. thrust: a straight tapered line
-- along the lane instead (stab), head at the front.
local function arc(style, palette, dir, origin, roll, reach, thrust)
	local rec = arcPool and arcPool.acquire()
	if not rec then
		return
	end
	local k = style.studs / ARC.refStuds
	local bow = if thrust then 0 else ARC.bowStuds * k * dir
	local half = ARC.halfHeightStuds * k
	rec.a0.Position = if thrust then Vector3.new(dir * half, 0, 0) else Vector3.new(0, half, 0)
	rec.a1.Position = if thrust then Vector3.new(-dir * half, 0, 0) else Vector3.new(0, -half, 0)
	for _, beam in { rec.outer, rec.core } do
		beam.CurveSize0 = bow
		beam.CurveSize1 = -bow
	end
	rec.outer.Width0 = ARC.widthStuds * k
	rec.core.Width0 = ARC.coreWidthStuds * k
	rec.outer.Color = ColorSequence.new(colour(palette.core), colour(palette.mid))
	rec.core.Color = WHITE
	rec.outer.Enabled = true
	rec.core.Enabled = not lowGfx()
	local e = { rec = rec, dir = dir, origin = origin, roll = roll, reach = reach, thrust = thrust, age = 0 }
	placeArc(e, 0)
	arcActive[#arcActive + 1] = e
end

local function onSwing()
	local root = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
	local hero = Heroes[localPlayer:GetAttribute("LeadHeroId") or ""]
	local styleName = hero and hero.attackStyle
	local style = styleName and FX.styles[styleName]
	if not root or not style then
		return
	end
	local palette = hero.vfxPalette
	local dir = if root.CFrame.LookVector.X < 0 then -1 else 1
	local origin = root.Position + Vector3.new(dir * FX.forwardStuds, 0, 0)
	local mid = colour(palette.mid)
	if styleName == "slash" then
		arc(style, palette, dir, origin, style.rollRad)
	elseif styleName == "cross_slash" then
		arc(style, palette, dir, origin, style.rollRad)
		arc(style, palette, dir, origin, -style.rollRad)
	elseif styleName == "wave" then
		arc(style, palette, dir, origin, style.rollRad, style.reachStuds)
	elseif styleName == "stab" then
		arc(style, palette, dir, origin, 0, style.thrustStuds, true)
	elseif styleName == "smash" then
		CombatFx.crater(origin, mid)
		CombatFx.shockRing(origin, mid, style.ringRadiusStuds)
	elseif styleName == "kick" then
		local foot = origin - Vector3.new(0, style.footDropStuds, 0)
		CombatFx.shockRing(foot, mid, style.ringRadiusStuds)
		CombatFx.streak(foot, Vector3.new(dir, 0, 0), mid)
	end
end

function HeroSwingVfx.start()
	if folder then
		return
	end
	folder = Instance.new("Folder")
	folder.Name = "HeroVfx"
	folder.Parent = Workspace
	for name, kit in FX.kits do
		local template = findTemplate(kit.prefix)
		pools[name] = Pools.new(kit.poolSize, function()
			return createRecord(kit, template)
		end, park)
	end
	arcPool = Pools.new(ARC.poolSize, createArc, parkArc)
	LaneView.onSwing:Connect(onSwing)
	RunService.Heartbeat:Connect(function(dt)
		for i = #arcActive, 1, -1 do
			local e = arcActive[i]
			e.age += dt
			if e.age >= ARC.lifeS then
				arcActive[i] = arcActive[#arcActive]
				arcActive[#arcActive] = nil
				arcPool.release(e.rec)
			else
				placeArc(e, e.age / ARC.lifeS)
			end
		end
		for i = #active, 1, -1 do
			local e = active[i]
			e.age += dt
			if e.age >= e.life then
				active[i] = active[#active]
				active[#active] = nil
				e.pool.release(e.rec)
			else
				place(e, e.age / e.life)
			end
		end
	end)
end

function HeroSwingVfx.selfTest()
	local base = Vector3.new(0.25, 0.5, 1)
	local uniform = sizeOf(base, Vector3.zAxis, 4, 1)
	assert(uniform == Vector3.new(1, 2, 4), "HeroSwingVfx.selfTest: uniform size")
	local thin = sizeOf(base, Vector3.zAxis, 4, 0.5)
	assert(thin == Vector3.new(0.5, 1, 4), "HeroSwingVfx.selfTest: thin keeps the long side")
	local streak = sizeOf(base, Vector3.zAxis, 4, 0.5, 20)
	assert(streak.Z == 20 and streak.X == 0.5, "HeroSwingVfx.selfTest: streak length replaces the long side")
	assert(longestAxis(Vector3.new(1, 5, 2)) == Vector3.yAxis, "HeroSwingVfx.selfTest: longest axis")
	for id, hero in Heroes do
		local style = FX.styles[hero.attackStyle]
		assert(style and (not style.kit or FX.kits[style.kit]), "HeroSwingVfx.selfTest: " .. id .. " needs a valid attackStyle")
		local p = hero.vfxPalette
		assert(
			p.dark:match("^#%x%x%x%x%x%x$") and p.mid:match("^#%x%x%x%x%x%x$") and p.core:match("^#%x%x%x%x%x%x$"),
			"HeroSwingVfx.selfTest: " .. id .. " vfxPalette colours"
		)
		assert(hero.vfx.primary:match("^#%x%x%x%x%x%x$") and hero.vfx.accent:match("^#%x%x%x%x%x%x$"), "HeroSwingVfx.selfTest: " .. id .. " vfx colours")
	end
end

return HeroSwingVfx
