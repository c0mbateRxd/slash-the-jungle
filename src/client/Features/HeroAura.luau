-- Rarity-tiered elemental auras (Heroes.auraTier: motes / ring / layered) for the local hero, base-plot heroes and
-- nearby other players' heroes. Pooled rigs (one anchored Part with Body, Ground and Head attachments) are built once
-- and reassigned; nothing is created or destroyed after load. Visual only.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Heroes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Heroes"))
local Client = script.Parent.Parent
local ClientState = require(Client:WaitForChild("ClientState"))
local Pools = require(Client:WaitForChild("Pools"))
local Theme = require(Client:WaitForChild("Theme"))
local ZoneLighting = require(Client:WaitForChild("ZoneLighting"))

local A = Theme.aura
local localPlayer = Players.LocalPlayer

local folder = Instance.new("Folder")
folder.Name = "HeroAura"
folder.Parent = Workspace

local palettes = {} -- heroId -> { seq, beam }
local plotTargets = {} -- model -> { heroId, pos, dropY, topY }
local active = {} -- rigs in use
local byKey = {} -- target instance -> rig

local function paletteOf(heroId)
	local p = palettes[heroId]
	if not p then
		local v = Heroes[heroId].vfxPalette
		local dark, mid, core = Color3.fromHex(v.dark), Color3.fromHex(v.mid), Color3.fromHex(v.core)
		p = {
			seq = ColorSequence.new({
				ColorSequenceKeypoint.new(0, core),
				ColorSequenceKeypoint.new(0.5, mid),
				ColorSequenceKeypoint.new(1, dark),
			}),
			beam = ColorSequence.new(mid, core),
			mid = mid,
			core = core,
		}
		palettes[heroId] = p
	end
	return p
end

local function makeEmitter(spec, parent)
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false
	e.Rate = spec.rate
	e.Lifetime = spec.life
	e.Speed = spec.speed
	e.Size = spec.size
	e.Transparency = A.vAlpha
	e.LightEmission = A.lightEmission
	e.SpreadAngle = spec.spread
	e.Shape = spec.shape
	e.ShapeStyle = spec.shapeStyle
	e.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	e.EmissionDirection = Enum.NormalId.Top
	e.Orientation = spec.orientation
	e.LockedToPart = false
	e.Parent = parent
	return e
end

local function makeBeam(curve, a0, a1, parent)
	local b = Instance.new("Beam")
	b.Enabled = false
	b.Attachment0, b.Attachment1 = a0, a1
	b.CurveSize0, b.CurveSize1 = curve, -curve
	b.Width0, b.Width1 = A.beam.width, A.beam.width
	b.Segments = A.beam.segments
	b.FaceCamera = true
	b.LightEmission = A.lightEmission
	b.Transparency = A.beam.alpha
	b.Parent = parent
	return b
end

local function createRig()
	local part = Instance.new("Part")
	part.Name = "AuraRig"
	part.Size = A.rigSizeStuds
	part.Transparency = 1
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
	part.CFrame = Pools.PARK_CF
	part.Parent = folder

	local body = Instance.new("Attachment")
	body.Name = "Body"
	body.Parent = part
	local ground = Instance.new("Attachment")
	ground.Name = "Ground"
	ground.Parent = part
	local head = Instance.new("Attachment")
	head.Name = "Head"
	head.Parent = part

	local emitters = {
		body = makeEmitter(A.body, body),
		ring = makeEmitter(A.ring, ground),
		streak = makeEmitter(A.streak, ground),
	}
	local hl = Instance.new("Highlight")
	hl.Enabled = false
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.OutlineTransparency = A.highlight.outlineAlpha
	hl.Parent = part

	return {
		part = part,
		ground = ground,
		head = head,
		emitters = emitters,
		beams = { makeBeam(A.beam.curveStuds, ground, head, part), makeBeam(-A.beam.curveStuds, ground, head, part) },
		highlight = hl,
	}
end

local function park(rig)
	for _, e in rig.emitters do
		e.Enabled = false
	end
	for _, b in rig.beams do
		b.Enabled = false
	end
	rig.highlight.Enabled = false
	rig.highlight.Adornee = nil
	rig.part.CFrame = Pools.PARK_CF
	rig.root, rig.key, rig.tier, rig.heroId = nil, nil, nil, nil
end

local pool = Pools.new(A.poolSize, createRig, park)

local function release(rig)
	byKey[rig.key] = nil
	table.remove(active, table.find(active, rig))
	pool.release(rig)
end

local function assign(rig, c, tier)
	local spec, p = A.tiers[tier], paletteOf(c.heroId)
	rig.key, rig.tier, rig.heroId, rig.root, rig.dropY = c.key, tier, c.heroId, c.root, c.dropY
	rig.part.CFrame = CFrame.new(c.pos)
	rig.ground.CFrame = CFrame.new(0, -c.dropY, 0)
	rig.head.CFrame = CFrame.new(0, c.topY, 0)
	for _, name in spec.emitters do
		local e = rig.emitters[name]
		e.Color = p.seq
		e.Enabled = true
	end
	if spec.beams then
		for _, b in rig.beams do
			b.Color = p.beam
			b.Enabled = true
		end
	end
	if spec.highlight then
		rig.highlight.Adornee = c.key
		rig.highlight.FillColor, rig.highlight.OutlineColor = p.mid, p.core
		rig.highlight.Enabled = true
	end
	byKey[c.key] = rig
	table.insert(active, rig)
end

-- Pure: candidates arrive best-first (local hero, then nearest). Returns { { cand, tier } } within the caps.
local function choose(cands, low, rigCap)
	local out, emitters, highlights = {}, 0, 0
	for _, c in cands do
		local tier = Heroes[c.heroId] and Heroes[c.heroId].auraTier
		if low then
			tier = if c.isSelf then "motes" else nil
		end
		local spec = tier and A.tiers[tier]
		if spec and #out < rigCap and emitters + #spec.emitters <= A.emitterCap then
			if spec.highlight and highlights >= A.highlightCap then
				tier, spec = "ring", A.tiers.ring -- no Highlight left: keep the rest of the look
			end
			emitters += #spec.emitters
			highlights += if spec.highlight then 1 else 0
			table.insert(out, { cand = c, tier = tier })
		end
	end
	return out
end

local function candidates()
	local settings = ClientState.get().Settings or {}
	local camPos = Workspace.CurrentCamera.CFrame.Position
	local mine, rest = {}, {}
	for _, player in Players:GetPlayers() do
		local char, heroId = player.Character, player:GetAttribute("LeadHeroId")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and heroId then
			local isSelf = player == localPlayer
			local dist = (root.Position - camPos).Magnitude
			if isSelf or (dist <= A.otherRangeStuds and settings.hideOtherHeroes ~= true) then
				local c = {
					key = char, root = root, heroId = heroId, pos = root.Position,
					dropY = A.charDropStuds, topY = A.beamTopStuds, isSelf = isSelf, dist = dist,
				}
				table.insert(if isSelf then mine else rest, c)
			end
		end
	end
	for model, t in plotTargets do
		if model.Parent then
			table.insert(rest, {
				key = model, heroId = t.heroId, pos = t.pos, dropY = t.dropY, topY = t.topY, isSelf = false,
				dist = (t.pos - camPos).Magnitude,
			})
		end
	end
	table.sort(rest, function(a, b)
		return a.dist < b.dist
	end)
	table.move(rest, 1, #rest, #mine + 1, mine)
	return mine
end

local function refresh()
	local settings = ClientState.get().Settings or {}
	local low = ZoneLighting.isLow(settings.lowGfx, UserInputService.PreferredInput)
	local plan, wanted = choose(candidates(), low, A.poolSize), {}
	for _, item in plan do
		wanted[item.cand.key] = item
	end
	for i = #active, 1, -1 do
		local rig = active[i]
		local item = wanted[rig.key]
		if not item or item.tier ~= rig.tier or item.cand.heroId ~= rig.heroId then
			release(rig)
		end
	end
	for _, item in plan do
		if not byKey[item.cand.key] then
			local rig = pool.acquire()
			if rig then
				assign(rig, item.cand, item.tier)
			end
		end
	end
end

local HeroAura = {}

-- BasePlotsView: call after the model is placed; removePlot before it is destroyed.
function HeroAura.addPlot(model, heroId)
	local cf, size = model:GetBoundingBox()
	plotTargets[model] = { heroId = heroId, pos = cf.Position, dropY = size.Y * 0.5, topY = size.Y * 0.5 }
end

function HeroAura.removePlot(model)
	plotTargets[model] = nil
	local rig = byKey[model]
	if rig then
		release(rig)
	end
end

function HeroAura.start(_state)
	local elapsed = A.refreshS
	RunService.RenderStepped:Connect(function(dt)
		elapsed += dt
		if elapsed >= A.refreshS then
			elapsed = 0
			refresh()
		end
		local t = os.clock()
		for _, rig in active do
			if rig.root and rig.root.Parent then
				rig.part.CFrame = CFrame.new(rig.root.Position)
			end
			if rig.tier == "layered" then
				rig.ground.CFrame = CFrame.new(0, -rig.dropY, 0) * CFrame.Angles(0, t * A.beam.spinRadPerS, 0)
				local pulse = 0.5 + 0.5 * math.sin(t * A.highlight.pulseHz * math.pi * 2)
				rig.highlight.FillTransparency = A.highlight.fillAlphaMax
					- (A.highlight.fillAlphaMax - A.highlight.fillAlphaMin) * pulse
			end
		end
	end)
end

function HeroAura.selfTest()
	local layered
	for id, def in Heroes do
		if def.auraTier == "layered" then
			layered = id
			break
		end
	end
	local cands = {}
	for i = 1, 20 do
		cands[i] = { key = i, heroId = layered, isSelf = i == 1 }
	end
	local plan = choose(cands, false, 20)
	local emitters, highlights = 0, 0
	for _, item in plan do
		emitters += #A.tiers[item.tier].emitters
		highlights += if A.tiers[item.tier].highlight then 1 else 0
	end
	assert(emitters <= A.emitterCap, "HeroAura.selfTest: emitter cap")
	assert(highlights <= A.highlightCap, "HeroAura.selfTest: highlight cap")
	assert(plan[1].cand.isSelf, "HeroAura.selfTest: local hero first")
	local low = choose(cands, true, 20)
	assert(#low == 1 and low[1].tier == "motes", "HeroAura.selfTest: low graphics keeps own motes only")
end

return HeroAura
