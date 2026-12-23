-- 3D summon cutscene for Legendary+ (Rare/Epic stay UI-only in SummonReveal). Built once far below the map; every part,
-- beam, light and emitter is pooled and parked, nothing is created per summon. Honest escalation: the rolled rarity only.
-- play(result, onDone, onCovered): [silence] -> white flash (onCovered at its peak) -> stage -> onDone, exactly once.
-- Stage lengths + SummonReveal's anticipation/tension + flash + silence add up to 2.6 / 3.8 / 5.0 s (Legendary/Mythic/Secret).
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Heroes = require(Shared:WaitForChild("Config"):WaitForChild("Heroes"))
local Strings = require(Shared:WaitForChild("Config"):WaitForChild("Strings"))

local Client = script.Parent.Parent
local Audio = require(Client:WaitForChild("Audio"))
local Camera = require(Client:WaitForChild("Camera"))
local Fx = require(Client:WaitForChild("Fx"))
local HeroRig = require(Client:WaitForChild("HeroRig"))
local Pools = require(Client:WaitForChild("Pools"))
local Theme = require(Client:WaitForChild("Theme"))
local HubMenu = require(script.Parent:WaitForChild("HubMenu"))

local V3 = Vector3.new
local LEGENDARY, MYTHIC, SECRET = 3, 4, 5
local POSE = Theme.summon.heroPose
local VFX = Theme.summonFx
local KAPPA = 0.5523 -- Bezier handle / radius for a quarter circle
-- Weapon-arm joint: description R15, R6, and HeroRig (joints are named after the part they move).
local ARM_JOINTS = { RightShoulder = true, ["Right Shoulder"] = true, RightUpperArm = true }

local S = {
	origin = V3(0, -500, 0), -- below the map; the hub/lane never reach it
	roomSize = 140,
	floorY = 0,
	sigilDiameter = 16,
	sigilThickness = 0.2,
	sigilLightRange = 30,
	sigilLightBrightness = 3,
	pedestalDiameter = 7,
	pedestalHeight = 1,
	rimOffset = V3(11, 9, 9),
	rimRange = 36,
	rimBrightness = 2,
	rimPartSize = 0.8,
	modelWaitS = 2,
	pillarHeight = 70,
	pillarWidth = 6,
	pillarRimScale = 1.5,
	pillarFadeInS = 0.25,
	pillarFadeOutS = 0.5,
	prismOffset = 3.5,
	prismHues = { 0.5, 0.85, 0.12 },
	prismSat = 0.7,
	mythicCore = "#5A0A12",
	mythicRim = "#FF3B3B",
	ringCount = 2,
	ringStartDiameter = 4,
	ringEndDiameter = 70,
	ringS = 0.7,
	ringDelayS = 0.14,
	orbiterCount = 3,
	orbitRadius = 5.5,
	orbitHeightRatio = 0.5, -- of hero height
	orbitRadPerS = 4,
	sparkRate = 40,
	sparkBurst = 60,
	glitterBurst = 90,
	glitterColor = "#FFF3B0",
	shardCount = 10,
	shardRadius = 9,
	shardSize = V3(0.8, 2.6, 0.8),
	shardBobAmp = 0.6,
	shardBobRadPerS = 2,
	shardSpinRadPerS = 1.5,
	shardGrowS = 0.5,
	rockCount = 10,
	rockSize = V3(1.4, 1.1, 1.3),
	rockSpeed = 22,
	rockUp = 18,
	rockGravity = 55,
	rockColor = "#2A2430",
	camDistRatio = 2.1, -- of hero height
	camHeightRatio = 0.55,
	camLookRatio = 0.55,
	camFov = 55,
	punchFov = 70, -- starts wide, punches in to camFov
	punchFromRatio = 3,
	punchDelayS = 0.15,
	punchS = 0.3,
	orbitDeg = { [SECRET] = 100 },
	flashS = 0.1,
	flashFadeS = 0.4,
	correctionFlashFrames = 2,
	bannerDelayS = 0.4,
	bannerFadeS = 0.3,
	bannerY = { 0.06, 0.15, 0.22, 0.28 }, -- title, hero name, odds, tags: all inside the top 40%
	titlePx = 48,
	secretTitlePx = 72,
	namePx = 32,
	oddsPx = 22,
	tagPx = 28,
	shinyColor = "#FFE680",
	newColor = "#7CFF9B",
	gui = "SummonStage",
	guiOrder = 4,
}

-- Per rarity: silence before the flash, stage length.
local TIER = {
	[LEGENDARY] = { silenceS = 0, stageS = 1.35 },
	[MYTHIC] = { silenceS = 0.25, stageS = 2.1 },
	[SECRET] = { silenceS = 0.5, stageS = 2.85 },
}

local SummonStage = {}

local built = false
local stage, gui, flashFrame, labels, catcher
local sigil, pedestal, rimLights, holders, beams, orbiters, shards, rocks, burstEmitter, glitterEmitter
local sigilRings, shockRings, roomLights, burstPart, shimmerEmitter, vignette
local bloom, correction
local heroClones = {}
local armRaisers = {} -- model -> function(radians) that lifts its weapon arm
local run = nil -- the active play, nil when idle

local function color(hex)
	return Color3.fromHex(hex)
end

local function easeOut(p)
	return 1 - (1 - p) * (1 - p)
end

local function part(name, size, shape, hex, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Shape = shape or Enum.PartType.Block
	p.Size = size
	p.Color = color(hex or "#FFFFFF")
	p.Material = material or Enum.Material.SmoothPlastic
	p.CFrame = Pools.PARK_CF
	p.Parent = stage
	return p
end

local FLAT = CFrame.Angles(0, 0, math.rad(90)) -- a Cylinder's axis is X; this lays it flat

local function emitter(parent, rate, speed, lifetime, spread)
	local e = Instance.new("ParticleEmitter")
	e.Rate = rate
	e.Enabled = false
	e.Speed = NumberRange.new(speed * 0.5, speed)
	e.Lifetime = NumberRange.new(lifetime * 0.6, lifetime)
	e.SpreadAngle = Vector2.new(spread, spread)
	e.LightEmission = 1
	e.Texture = VFX.sparkleTexture
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	e.Parent = parent
	return e
end

local function beam(holder, attach0, attach1)
	local b = Instance.new("Beam")
	b.Attachment0, b.Attachment1 = attach0, attach1
	b.FaceCamera = true
	b.Segments = 1
	b.LightEmission = 1
	b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 0.7) })
	b.Width0, b.Width1 = 0, 0
	b.Enabled = false
	b.Parent = holder
	return b
end

-- A flat circle of four curved Beams; shapeRing resizes it without creating anything.
local function beamRing(name)
	local ring = { part = part(name, V3(0.2, 0.2, 0.2)), attachments = {}, beams = {} }
	ring.part.Transparency = 1
	for i = 1, 4 do
		local a = Instance.new("Attachment")
		a.Parent = ring.part
		ring.attachments[i] = a
	end
	for i = 1, 4 do
		local b = beam(ring.part, ring.attachments[i], ring.attachments[i % 4 + 1])
		b.Segments = VFX.ringSegments
		ring.beams[i] = b
	end
	return ring
end

local function shapeRing(ring, center, radius, width)
	ring.part.CFrame = CFrame.new(center)
	for i = 1, 4 do
		local a = (i - 1) * math.pi / 2
		local out, tangent = V3(math.cos(a), 0, math.sin(a)), V3(-math.sin(a), 0, math.cos(a))
		ring.attachments[i].CFrame = CFrame.fromMatrix(out * radius, tangent, Vector3.yAxis)
		local b = ring.beams[i]
		b.CurveSize0, b.CurveSize1 = KAPPA * radius, KAPPA * radius
		b.Width0, b.Width1 = width, width
		b.Enabled = width > 0
	end
end

local function colorRing(ring, seq)
	for _, b in ring.beams do
		b.Color = seq
	end
end

local function parkRing(ring)
	Pools.parkPart(ring.part)
	for _, b in ring.beams do
		b.Enabled = false
	end
end

-- Rarity-coloured edge glow (also used by SummonReveal). Returns set(color, rarity).
function SummonStage.vignette(parent, z)
	local edges = {}
	local depth = VFX.vignetteDepth
	for i, spec in
		{
			{ Vector2.new(0.5, 0), UDim2.fromScale(1, depth), 90 },
			{ Vector2.new(0.5, 1), UDim2.fromScale(1, depth), -90 },
			{ Vector2.new(0, 0.5), UDim2.fromScale(depth, 1), 0 },
			{ Vector2.new(1, 0.5), UDim2.fromScale(depth, 1), 180 },
		}
	do
		local f = Instance.new("Frame")
		f.AnchorPoint, f.Position = spec[1], UDim2.fromScale(spec[1].X, spec[1].Y)
		f.Size = spec[2]
		f.BorderSizePixel = 0
		f.BackgroundTransparency = 1
		f.ZIndex = z
		local g = Instance.new("UIGradient")
		g.Rotation = spec[3]
		g.Transparency = NumberSequence.new(0, 1)
		g.Parent = f
		f.Parent = parent
		edges[i] = f
	end
	return function(edgeColor, rarity)
		for _, f in edges do
			f.Visible = rarity ~= nil
			if rarity then
				f.BackgroundColor3 = edgeColor
				f.BackgroundTransparency = VFX.vignetteTransparency[rarity]
			end
		end
	end
end

-- The rarity's cue, pitched by tier, with a boom layered under the top tiers.
function SummonStage.cue(rarity)
	Audio.play(VFX.cues[rarity], VFX.pitchStep[rarity])
	if rarity >= VFX.boomFromRarity then
		Audio.play(VFX.boomCue)
	end
end

local function uiLabel(name, px, y)
	local l = Instance.new("TextLabel")
	l.Name = name
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = UDim2.fromScale(0.5, y)
	l.Size = UDim2.new(0.9, 0, 0, px + Theme.sizes.paddingPx)
	l.BackgroundTransparency = 1
	l.Font = Theme.fonts.title
	l.TextSize = px
	l.TextStrokeTransparency = 0
	l.TextTransparency = 1
	l.TextStrokeColor3 = Color3.new()
	l.Text = ""
	l.ZIndex = 2
	l.Parent = gui
	return l
end

local function build()
	if built then
		return
	end
	built = true
	stage = Instance.new("Folder")
	stage.Name = "SummonStage"
	stage.Parent = workspace

	-- Dark room (six inward-facing boxes; a sphere is invisible from inside) so the lane/hub never shows through.
	local R, T = S.roomSize, 2
	for i, spec in
		{
			{ V3(R, T, R), V3(0, -T / 2, 0) },
			{ V3(R, T, R), V3(0, R, 0) },
			{ V3(T, R, R), V3(-R / 2, R / 2, 0) },
			{ V3(T, R, R), V3(R / 2, R / 2, 0) },
			{ V3(R, R, T), V3(0, R / 2, -R / 2) },
			{ V3(R, R, T), V3(0, R / 2, R / 2) },
		}
	do
		local p = part("Wall" .. i, spec[1], nil, VFX.wallColor)
		p.CFrame = CFrame.new(S.origin + spec[2])
	end

	sigil = part("Sigil", V3(S.sigilThickness, S.sigilDiameter, S.sigilDiameter), Enum.PartType.Cylinder, "#FFFFFF", Enum.Material.Neon)
	local light = Instance.new("PointLight")
	light.Range, light.Brightness, light.Enabled = S.sigilLightRange, S.sigilLightBrightness, false
	light.Parent = sigil
	sigil.Transparency = 1 -- the visible sigil is the two beam rings
	sigilRings = { beamRing("SigilOuter"), beamRing("SigilInner") }
	for _, ring in sigilRings do
		for _, b in ring.beams do
			b.Transparency = NumberSequence.new(0, 0.85) -- comet tails, so the spin reads
		end
	end
	shockRings = {}
	for i = 1, S.ringCount do
		shockRings[i] = beamRing("Shock" .. i)
	end
	local anchor = part("RoomLights", V3(0.2, 0.2, 0.2))
	anchor.Transparency = 1
	anchor.CFrame = CFrame.new(S.origin)
	roomLights = {}
	local room = VFX.roomLight
	for _, x in { -room.x, room.x } do
		for _, z in { -room.z, room.z } do
			local a = Instance.new("Attachment")
			a.Position = V3(x, room.y, z)
			a.Parent = anchor
			local l = Instance.new("PointLight")
			l.Range, l.Brightness, l.Enabled = room.range, room.brightness, false
			l.Parent = a
			table.insert(roomLights, l)
		end
	end
	pedestal = part("Pedestal", V3(S.pedestalHeight, S.pedestalDiameter, S.pedestalDiameter), Enum.PartType.Cylinder, "#14101C")
	rimLights = {}
	for i = 1, 2 do
		local p = part("Rim" .. i, V3(S.rimPartSize, S.rimPartSize, S.rimPartSize), nil, "#FFFFFF", Enum.Material.Neon)
		local l = Instance.new("PointLight")
		l.Range, l.Brightness, l.Enabled = S.rimRange, S.rimBrightness, false
		l.Parent = p
		rimLights[i] = p
	end

	-- Pillars: core, rim, two extra for the Secret prism. Each holder carries both beam ends.
	holders, beams = {}, {}
	for i = 1, 4 do
		local h = part("Pillar" .. i, V3(1, S.pillarHeight, 1), nil, "#FFFFFF")
		h.Transparency = 1
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = V3(0, -S.pillarHeight / 2, 0), V3(0, S.pillarHeight / 2, 0)
		a0.Parent, a1.Parent = h, h
		holders[i] = h
		beams[i] = beam(h, a0, a1)
	end

	orbiters = {}
	for i = 1, S.orbiterCount do
		local p = part("Orbiter" .. i, V3(0.2, 0.2, 0.2), nil, "#FFFFFF")
		p.Transparency = 1
		orbiters[i] = { part = p, emitter = emitter(p, S.sparkRate, 6, 1, 180) }
	end
	burstPart = part("Burst", V3(0.2, 0.2, 0.2), nil, "#FFFFFF")
	burstPart.Transparency = 1
	burstEmitter = emitter(burstPart, 0, 30, 1.2, 180)
	glitterEmitter = emitter(burstPart, 0, 14, 1.8, 180)
	glitterEmitter.Color = ColorSequence.new(color(S.glitterColor))
	shimmerEmitter = emitter(burstPart, VFX.shimmerRate, 5, 1.4, 180)
	local rainbow = {}
	for i, hex in VFX.shimmerColors do
		rainbow[i] = ColorSequenceKeypoint.new((i - 1) / (#VFX.shimmerColors - 1), color(hex))
	end
	shimmerEmitter.Color = ColorSequence.new(rainbow)
	shards = {}
	for i = 1, S.shardCount do
		shards[i] = part("Shard" .. i, S.shardSize, nil, "#FFFFFF", Enum.Material.Neon)
	end
	rocks = {}
	for i = 1, S.rockCount do
		rocks[i] = { part = part("Rock" .. i, S.rockSize, nil, S.rockColor, Enum.Material.Slate) }
	end

	bloom = Instance.new("BloomEffect")
	bloom.Name = "SummonStageBloom"
	bloom.Enabled = false
	bloom.Parent = Lighting
	correction = Instance.new("ColorCorrectionEffect")
	correction.Name = "SummonStageFlash"
	correction.Enabled = false
	correction.Parent = Lighting

	gui = HubMenu.screenGui(S.gui, S.guiOrder)
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.Enabled = false
	flashFrame = Instance.new("Frame")
	flashFrame.Size = UDim2.fromScale(1, 1)
	flashFrame.BackgroundColor3 = Color3.new(1, 1, 1)
	flashFrame.BackgroundTransparency = 1
	flashFrame.BorderSizePixel = 0
	flashFrame.ZIndex = 3
	flashFrame.Parent = gui
	vignette = SummonStage.vignette(gui, 1)
	labels = {
		title = uiLabel("Title", S.titlePx, S.bannerY[1]),
		name = uiLabel("Name", S.namePx, S.bannerY[2]),
		odds = uiLabel("Odds", S.oddsPx, S.bannerY[3]),
		tags = uiLabel("Tags", S.tagPx, S.bannerY[4]),
		stars = uiLabel("Stars", VFX.starPx, VFX.stageStarsY),
	}
	labels.stars.TextColor3 = VFX.starColor
	labels.stars.AutoLocalize = false
	-- The title is a static rarity name and stays translatable; the rest is per-hero or per-roll.
	labels.name.AutoLocalize = false
	labels.odds.AutoLocalize = false
	labels.tags.AutoLocalize = false
	catcher = Instance.new("TextButton")
	catcher.BackgroundTransparency = 1
	catcher.Text = ""
	catcher.Size = UDim2.fromScale(1, 1)
	catcher.ZIndex = 4
	catcher.Parent = gui
	catcher.Activated:Connect(function()
		SummonStage.skip()
	end)
end

-- Only the root stays anchored, so joints and welds can move the arm.
local function prepModel(model)
	local root = model.PrimaryPart
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = root == nil or item == root
			item.CanCollide, item.CanTouch, item.CanQuery, item.CastShadow = false, false, false, false
		elseif item:IsA("Humanoid") then
			item.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		end
	end
	return model
end

-- PlayerAnim's joint layering, cut down: nothing else animates a statue, so the offset is the whole Transform.
local function jointRaiser(joint)
	local frame
	if joint.ClassName == "AnimationConstraint" then
		frame = joint.Attachment0 and joint.Attachment0.CFrame
	else
		frame = joint.C0
	end
	local rot = if frame then frame.Rotation else CFrame.identity
	return function(angle)
		joint.Transform = rot:Inverse() * CFrame.Angles(angle, 0, 0) * rot
	end
end

-- Template statues have no joints, only Welds to the root (HeroModels): swing the arm's welds about the shoulder.
-- shortcut: sleeve/weapon parts are picked by distance to the arm; name them in the template if one is left behind.
local function weldRaiser(model, arm)
	local reach = arm.Size / 2 + V3(POSE.followStuds, POSE.followStuds, POSE.followStuds)
	local welds = {}
	for _, item in model:GetDescendants() do
		if item:IsA("Weld") and item.Part0 == model.PrimaryPart and item.Part1 then
			local at = arm.CFrame:PointToObjectSpace(item.Part1.Position)
			if math.abs(at.X) <= reach.X and math.abs(at.Y) <= reach.Y and math.abs(at.Z) <= reach.Z then
				welds[item] = item.C0
			end
		end
	end
	local shoulder = arm.CFrame * V3(0, (arm.Size.Y - arm.Size.X) / 2, 0)
	local pivot = CFrame.new(model.PrimaryPart.CFrame:PointToObjectSpace(shoulder))
	return function(angle)
		local turn = pivot * CFrame.Angles(angle, 0, 0) * pivot:Inverse()
		for weld, rest in welds do
			weld.C0 = turn * rest
		end
	end
end

local function armRaiser(model)
	for _, item in model:GetDescendants() do
		if (item:IsA("Motor6D") or item:IsA("AnimationConstraint")) and ARM_JOINTS[item.Name] then
			return jointRaiser(item)
		end
	end
	local arm = model:FindFirstChild("Right Arm")
	if arm and model.PrimaryPart then
		return weldRaiser(model, arm)
	end
	return function() end
end

-- 0 at rest, 1 fully raised and held, with a small overshoot on the way.
local function raisePose(t)
	local p = math.clamp((t - POSE.delayS) / POSE.raiseS, 0, 1)
	return easeOut(p) + POSE.overshoot * math.sin(math.pi * p)
end

-- Cached per hero (built once, parked by Parent = nil), the server display model first, the part rig as fallback.
local function heroModel(heroId)
	local cached = heroClones[heroId]
	if cached then
		return cached
	end
	local models = ReplicatedStorage:WaitForChild("HeroModels", S.modelWaitS)
	local template = models and models:WaitForChild(heroId, S.modelWaitS)
	local model = if template then template:Clone() else HeroRig.build(heroId).model
	heroClones[heroId] = prepModel(model)
	armRaisers[model] = armRaiser(model) -- measured here, while the arm is still at rest
	return model
end

-- Everything back to its idle state. Safe to call twice; every exit path ends here.
local function cleanup(r)
	if r.conn then
		r.conn:Disconnect()
		r.conn = nil
	end
	for _, p in { sigil, pedestal, rimLights[1], rimLights[2] } do
		Pools.parkPart(p)
	end
	sigil.PointLight.Enabled = false
	for _, p in rimLights do
		p.PointLight.Enabled = false
	end
	for i, h in holders do
		Pools.parkPart(h)
		beams[i].Enabled = false
	end
	for _, o in orbiters do
		Pools.parkPart(o.part)
		o.emitter.Enabled = false
	end
	for _, p in shards do
		Pools.parkPart(p)
	end
	for _, rock in rocks do
		Pools.parkPart(rock.part)
	end
	for _, ring in sigilRings do
		parkRing(ring)
	end
	for _, ring in shockRings do
		parkRing(ring)
	end
	for _, l in roomLights do
		l.Enabled = false
	end
	shimmerEmitter.Enabled = false
	for _, e in { burstEmitter, glitterEmitter, shimmerEmitter } do
		e:Clear()
	end
	Pools.parkPart(burstPart)
	if r.model then
		r.model.Parent = nil
	end
	for _, l in labels do
		l.TextTransparency = 1
		l.TextStrokeTransparency = 1
	end
	flashFrame.BackgroundTransparency = 1
	gui.Enabled = false
	bloom.Enabled = false
	correction.Enabled = false
	Camera.cinematic()
	local camera = workspace.CurrentCamera
	if camera and r.saved then
		camera.CameraType, camera.FieldOfView, camera.CFrame = r.saved.type, r.saved.fov, r.saved.cframe
	end
	for _, g in r.hidden do
		if g.Parent then
			g.Enabled = true
		end
	end
	table.clear(r.hidden)
end

local function finish(r)
	if r.ended then
		return
	end
	r.ended = true
	if r.started then
		local ok, err = pcall(cleanup, r)
		if not ok then
			warn("[SummonStage] cleanup: " .. tostring(err))
		end
	end
	if run == r then
		run = nil
	end
	task.spawn(r.onDone)
end

local function thousands(n)
	return (tostring(n):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

local function rarityColors(rarity)
	local base = Theme.colors.rarity[Economy.odds[rarity][1]] or Color3.new(1, 1, 1)
	if rarity == SECRET then
		local seq = {}
		for i, hue in S.prismHues do
			seq[i] = ColorSequenceKeypoint.new((i - 1) / (#S.prismHues - 1), Color3.fromHSV(hue, S.prismSat, 1))
		end
		return Color3.new(1, 1, 1), ColorSequence.new(seq)
	end
	if rarity == MYTHIC then
		return color(S.mythicRim), ColorSequence.new(color(S.mythicCore))
	end
	return base, ColorSequence.new(base)
end

-- Poses the stage for this result; returns the static numbers the frame loop needs.
local function setup(r)
	local result, rarity = r.result, r.result.rarity
	local hero = Heroes[result.heroId]
	local O = S.origin
	local top = O + V3(0, S.floorY + S.pedestalHeight, 0)
	local rarityColor, coreSeq = rarityColors(rarity)
	local pal = hero.vfxPalette
	local accent = if pal then color(pal.core) else rarityColor
	local sparkSeq = ColorSequence.new(accent)

	sigil.CFrame = CFrame.new(O + V3(0, S.sigilThickness / 2, 0)) * FLAT
	sigil.Color = rarityColor
	sigil.PointLight.Color, sigil.PointLight.Enabled = rarityColor, true
	pedestal.CFrame = CFrame.new(O + V3(0, S.pedestalHeight / 2, 0)) * FLAT
	for i, p in rimLights do
		p.CFrame = CFrame.new(O + V3(if i == 1 then -S.rimOffset.X else S.rimOffset.X, S.rimOffset.Y, S.rimOffset.Z))
		p.Color = rarityColor
		p.PointLight.Color, p.PointLight.Enabled = rarityColor, true
	end

	local model = heroModel(result.heroId)
	model.Parent = stage
	local facing = CFrame.lookAt(top, top + V3(0, 0, -1)) -- faces -Z; the camera sits there
	model:PivotTo(facing)
	local box, size = model:GetBoundingBox()
	model:PivotTo(model:GetPivot() + V3(0, top.Y - (box.Y - size.Y / 2), 0))
	r.model, r.height, r.center = model, size.Y, top
	r.base = model:GetPivot()

	-- Pillars: [1] core, [2] bright rim (Mythic), [3][4] extra prism beams (Secret).
	local used = if rarity == SECRET then 4 elseif rarity == MYTHIC then 2 else 1
	r.pillars = {}
	for i = 1, used do
		local off = if i >= 3 then (if i == 3 then -S.prismOffset else S.prismOffset) else 0
		holders[i].CFrame = CFrame.new(O + V3(off, S.pillarHeight / 2, 0))
		local b = beams[i]
		b.Color = if i == 2 then ColorSequence.new(rarityColor) else coreSeq
		b.Enabled = true
		r.pillars[i] = b
	end

	for _, o in orbiters do
		o.emitter.Color = sparkSeq
		o.emitter.Enabled = true
	end
	burstEmitter.Color = sparkSeq
	burstPart.CFrame = CFrame.new(top + V3(0, size.Y / 2, 0))
	shimmerEmitter.Enabled = result.shiny == true
	r.ringUsed = if rarity >= MYTHIC then S.ringCount else 1 -- one shock ring below Mythic
	for _, ring in shockRings do
		colorRing(ring, ColorSequence.new(rarityColor))
	end
	local outer = S.sigilDiameter / 2
	for i, ring in sigilRings do
		colorRing(ring, if rarity == SECRET then coreSeq else ColorSequence.new(rarityColor))
		local radius = if i == 1 then outer else outer * VFX.sigil.innerRatio
		shapeRing(ring, O + V3(0, VFX.sigil.liftStuds, 0), radius, VFX.sigil.width)
	end
	for _, l in roomLights do
		l.Color, l.Enabled = rarityColor, true
	end
	vignette(rarityColor, rarity)
	labels.stars.Text = ""
	if rarity >= SECRET then
		for _, p in shards do
			p.Color = Color3.fromHSV(math.random(), S.prismSat, 1)
		end
	end
	if rarity >= MYTHIC then
		for i, rock in rocks do
			local a = (i / S.rockCount) * 2 * math.pi
			rock.dir = V3(math.cos(a), 0, math.sin(a))
			rock.spin = V3(math.sin(a * 3), math.cos(a * 2), math.sin(a))
		end
	end

	labels.title.Text = Strings.rarities[rarity]:upper()
	labels.title.TextSize = if rarity == SECRET then S.secretTitlePx else S.titlePx
	labels.title.TextColor3 = rarityColor
	labels.name.Text = hero.name
	labels.name.TextColor3 = Color3.new(1, 1, 1)
	labels.odds.Text = ("1 in %s"):format(thousands(math.round(1 / Economy.odds[rarity][2])))
	labels.odds.TextColor3 = Theme.colors.mutedText
	local tags = {}
	if result.shiny then
		table.insert(tags, "✦ " .. Strings.shiny:upper() .. " ✦")
	end
	if not result.starUp and (result.overflowGems or 0) == 0 then
		table.insert(tags, "NEW!")
	end
	labels.tags.Text = table.concat(tags, "  ")
	labels.tags.TextColor3 = color(if result.shiny then S.shinyColor else S.newColor)
	r.motion = not GuiService.ReducedMotionEnabled
end

-- One frame of the stage at stage-time t.
local function frame(r, t)
	local rarity, H, C = r.result.rarity, r.height, r.center
	local tier = TIER[rarity]

	local raise = POSE.raiseRad * raisePose(t)
	if r.motion then
		r.model:PivotTo(r.base + V3(0, POSE.bobStuds * (1 - math.cos(t * POSE.bobRadPerS)) / 2, 0))
	else
		raise *= POSE.reducedScale
	end
	armRaisers[r.model](raise)

	-- pillar width envelope
	local env = math.min(t / S.pillarFadeInS, 1) * math.min((tier.stageS - t) / S.pillarFadeOutS, 1)
	env = math.max(env, 0)
	for i, b in r.pillars do
		local w = S.pillarWidth * env * (if i == 2 then S.pillarRimScale else 1)
		b.Width0, b.Width1 = w, w
	end
	for i = 1, r.ringUsed do
		local p = math.clamp((t - (i - 1) * S.ringDelayS) / S.ringS, 0, 1)
		local d = S.ringStartDiameter + (S.ringEndDiameter - S.ringStartDiameter) * easeOut(p)
		shapeRing(shockRings[i], S.origin + V3(0, S.floorY + VFX.shock.liftStuds, 0), d / 2, VFX.shock.width * (1 - p))
	end
	if r.motion then
		for i, ring in sigilRings do
			local turn = t * VFX.sigil.radPerS * (if i == 1 then 1 else -1)
			ring.part.CFrame = CFrame.new(ring.part.Position) * CFrame.Angles(0, turn, 0)
		end
	end
	local stars = math.clamp(math.floor((t - S.bannerDelayS) / VFX.stageStarStepS) + 1, 0, rarity)
	labels.stars.Text = string.rep("★", stars)
	for i, o in orbiters do
		local a = t * S.orbitRadPerS + (i - 1) * 2 * math.pi / S.orbiterCount
		o.part.CFrame = CFrame.new(C + V3(math.cos(a) * S.orbitRadius, H * S.orbitHeightRatio, math.sin(a) * S.orbitRadius))
	end
	if rarity >= SECRET then
		local grow = math.min(t / S.shardGrowS, 1)
		for i, p in shards do
			local a = (i / S.shardCount) * 2 * math.pi + t * 0.3
			local bob = math.sin(t * S.shardBobRadPerS + i) * S.shardBobAmp
			p.Size = S.shardSize * grow
			p.CFrame = CFrame.new(C + V3(math.cos(a) * S.shardRadius, H * 0.6 + bob, math.sin(a) * S.shardRadius))
				* CFrame.Angles(t * S.shardSpinRadPerS, i, 0)
		end
	end
	if rarity >= MYTHIC then
		for _, rock in rocks do
			local pos = C + rock.dir * (S.rockSpeed * t) + V3(0, S.rockUp * t - 0.5 * S.rockGravity * t * t, 0)
			if pos.Y < C.Y then
				Pools.parkPart(rock.part)
			else
				rock.part.CFrame = CFrame.new(pos) * CFrame.Angles(rock.spin.X * t * 3, rock.spin.Y * t * 3, rock.spin.Z * t * 3)
			end
		end
	end

	-- camera: static framing, Mythic/Secret punch in, Secret orbits
	local dist = H * S.camDistRatio
	local fov = S.camFov
	local yaw = 0
	if r.motion then
		if rarity >= MYTHIC then
			local p = math.clamp((t - S.punchDelayS) / S.punchS, 0, 1)
			dist = H * (S.punchFromRatio + (S.camDistRatio - S.punchFromRatio) * easeOut(p))
			fov = S.camFov + (S.punchFov - S.camFov) * (1 - easeOut(p))
		end
		yaw = math.rad(S.orbitDeg[rarity] or 0) * (t / tier.stageS)
	end
	local look = C + V3(0, H * S.camLookRatio, 0)
	local pos = look + V3(math.sin(yaw) * dist, H * (S.camHeightRatio - S.camLookRatio), -math.cos(yaw) * dist)
	Camera.cinematic(CFrame.lookAt(pos, look), fov)

	-- flash fade-in of the stage and banner
	if r.motion then
		flashFrame.BackgroundTransparency = math.clamp(t / S.flashFadeS, 0, 1)
	end
	local a = 1 - math.clamp((t - S.bannerDelayS) / S.bannerFadeS, 0, 1)
	for _, l in labels do
		l.TextTransparency = a
		l.TextStrokeTransparency = a
	end
end

local function sequence(r)
	local tier = TIER[r.result.rarity]
	local t0 = os.clock()
	while not r.skipped and os.clock() - t0 < tier.silenceS do
		task.wait()
	end
	if r.skipped then
		return
	end
	local camera = workspace.CurrentCamera
	r.saved = { type = camera.CameraType, fov = camera.FieldOfView, cframe = camera.CFrame }
	r.started = true
	setup(r)
	-- white flash up, cut under it
	flashFrame.BackgroundTransparency = if r.motion then 0 else 1
	gui.Enabled = true
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	for _, g in playerGui:GetChildren() do
		if g:IsA("ScreenGui") and g ~= gui and g.Enabled and g.Name ~= "SummonReveal" then
			g.Enabled = false
			table.insert(r.hidden, g)
		end
	end
	bloom.Enabled = true
	if r.onCovered then
		r.onCovered()
	end
	frame(r, 0)
	t0 = os.clock()
	while not r.skipped and os.clock() - t0 < S.flashS do
		task.wait()
	end
	if r.skipped then
		return
	end
	SummonStage.cue(r.result.rarity)
	if r.result.rarity >= MYTHIC then
		Fx.impact("crit")
	end
	burstEmitter:Emit(S.sparkBurst)
	if r.result.shiny then
		glitterEmitter:Emit(S.glitterBurst)
	end
	t0 = os.clock()
	local flashes = if r.motion and r.result.rarity >= SECRET then S.correctionFlashFrames else 0
	repeat
		local t = os.clock() - t0
		frame(r, t)
		-- only once the white frame has faded: under it the colour flash cannot be seen
		if t >= S.flashFadeS then
			correction.Brightness = 1
			correction.Enabled = flashes > 0
			flashes -= 1
		end
		RunService.RenderStepped:Wait()
	until r.skipped or t >= tier.stageS
end

function SummonStage.play(result, onDone, onCovered)
	if not TIER[result.rarity] or not Heroes[result.heroId] then
		task.spawn(onDone)
		return
	end
	build()
	if run then
		finish(run) -- a new roll replaces the running ceremony
	end
	local r = { result = result, onDone = onDone, onCovered = onCovered, hidden = {}, ended = false, skipped = false }
	run = r
	task.spawn(function()
		local ok, err = pcall(sequence, r)
		if not ok then
			warn("[SummonStage] " .. tostring(err))
		end
		finish(r)
	end)
end

function SummonStage.skip()
	if run then
		run.skipped = true
	end
end

function SummonStage.selfTest()
	for rarity, tier in TIER do
		assert(Economy.odds[rarity] and tier.stageS > 0 and tier.silenceS >= 0, "SummonStage: tier row")
	end
	assert(TIER[SECRET].stageS > TIER[MYTHIC].stageS and TIER[MYTHIC].stageS > TIER[LEGENDARY].stageS, "SummonStage: stage grows with rarity")
	assert(raisePose(0) == 0 and math.abs(raisePose(POSE.delayS + POSE.raiseS) - 1) < 1e-9, "SummonStage: rest, then raised")
	assert(raisePose(POSE.delayS + POSE.raiseS / 2) <= 1 + POSE.overshoot, "SummonStage: raise limit")
	assert(S.flashFadeS < TIER[SECRET].stageS, "SummonStage: the Secret flash fires inside the stage")
	assert(VFX.stageStarsY < 0.4 and VFX.starPx >= Theme.sizes.minTextPx, "SummonStage: stars")
	for _, list in { VFX.cues, VFX.pitchStep, VFX.implodeS, VFX.vignetteTransparency } do
		assert(#list == #Economy.odds, "SummonStage: one VFX entry per rarity")
	end
	assert(thousands(10000) == "10,000" and thousands(182) == "182", "SummonStage: thousands")
	assert(S.bannerY[4] < 0.4, "SummonStage: banner stays in the top 40%")
	assert(S.oddsPx >= Theme.sizes.minTextPx, "SummonStage: text size")
end

function SummonStage.start(_state)
	if RunService:IsStudio() then
		SummonStage.selfTest()
	end
	task.defer(build)
	local player = Players.LocalPlayer
	player.CharacterRemoving:Connect(function()
		if run then
			finish(run)
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		if p == player and run then
			finish(run)
		end
	end)
end

return SummonStage
