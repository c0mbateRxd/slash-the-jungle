-- Client world dressing (GDD 16): grass ground, three -z depth layers, end cliffs, hub, depth markers, boss gates.
-- Built once; no per-frame work. The side camera sits at +z, so only flat ground art may pass z = 2.
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Economy = require(Config:WaitForChild("Economy"))
local Zones = require(Config:WaitForChild("Zones"))
local Strings = require(Config:WaitForChild("Strings"))
local Format = require(Shared:WaitForChild("Format"))
local Theme = require(script.Parent:WaitForChild("Theme"))
local ClientState = require(script.Parent:WaitForChild("ClientState"))
local ZoneLighting = require(script.Parent:WaitForChild("ZoneLighting"))

local STUDS_PER_M = Economy.units.studs_per_m
local LANDMARK_DEEP_MARSH_M = 150

-- Layout and sizes in studs. Ranges are { min, max }. Colours live in Zones.scenery.
local LOOK = {
	seed = 16022026,
	partBudget = 520, -- hub + configured zones (the stretch past them is counted apart)
	hubStartX = -60, -- the invisible HubBackWall stands just left of this
	laneEndX = 2000, -- LaneEndWall
	groundX = { -360, 2300 }, -- runs past the widest camera frustum on both ends
	blendStuds = 20, -- palette cross-fade at zone borders
	blendSteps = 4,
	floorNames = { "HubFloor", "LaneFloor", "Zone2Floor", "LaneFloorFar" },
	ground = { height = 8, halfDepth = 8 },
	lip = { z = 7.2, depth = 1.4, top = 0.04 },
	meadow = { z = -100, depth = 184, top = -0.06, shade = 0.12 }, -- reaches past the far backdrop
	chunkStuds = 40,
	flatKeepOut = { { -39, -25 }, { -9, 2 } }, -- Dojo mat, bank pad and threshold
	sparseFactor = 3, -- spacing multiplier past the last configured zone
	near = { step = 26, z = { -10.5, -9.5 }, bush = { 2.6, 4.6 }, fern = Vector3.new(0.5, 4, 0.25), fernLean = 0.5 },
	tree = {
		step = 34,
		z = { -24, -15 },
		height = { 7, 11 },
		girth = { 1.4, 2.2 },
		leaf = { 6, 8.5 },
	},
	hill = { step = 50, z = { -56, -46 }, diameter = { 34, 52 }, top = { 8, 17 } },
	peak = { step = 120, z = -82, side = { 34, 48 }, y = { -2, 4 }, fade = 0.15 },
	cliff = { steps = 6, stepStuds = 5, boulder = 10, baseHeight = 8, riseStuds = 4.5, z = -4 },
	-- Parallax backdrop layers (3 layers at fixed Z), behind the 3D trees, hills and peaks.
	backdrop = {
		z = { -96, -114, -132 },
		atmoLerp = Theme.world.depthBlend,
		satMul = { 0.9, 0.75, 0.6 }, -- saturation multiplier per layer
		top = Theme.world.backdropTops,
		blocks = { hub = Theme.world.backdropBlocks.hub, zone = Theme.world.backdropBlocks.zone },
		sparseBlocks = { 10, 8, 7 },
		materials = { Enum.Material.Grass, Enum.Material.Grass, Enum.Material.Rock },
		bottomY = -12,
		gap = 0.35, -- no two parts share a face, not even at zone borders
		zStagger = Theme.world.backdropZStagger,
		hedge = { height = 3.4, depth = 4.4, y = 0.3, front = 2.2 }, -- low row in front of each layer base
		maxAddedParts = 149,
	},
	prop = {
		rock = { step = 260, z = { -88, -60 }, size = { 2, 5 }, count = 3 }, -- 2-3 parts per rock
		fern = { step = 300, z = { -84, -55 }, size = { 1.5, 3 }, count = 2, lean = 0.55, blade = Vector2.new(0.45, 0.28) },
	},
	hub = {
		lampX = { -52, -26, -16, -2.5 }, -- one PointLight each (4 is the cap)
		lampZ = -7.8,
		lightColor = Color3.fromHex("#FFC877"),
		lightRange = 14,
		lightBrightness = 1.4,
		lantern = {
			postHeight = 6.2,
			postDiameter = 0.42,
			armLength = 1.5,
			armThickness = 0.26,
			armY = 5.95,
			lanternY = 5.3,
			width = 0.86,
			height = 1.05,
			depth = 0.8,
			bar = 0.12,
			coreInset = 0.04,
			coreDepthRatio = 0.55,
		},
		hutX = -9,
		hutZ = -13,
		portalX = -40,
		portalZ = -10,
		portalGlow = Color3.fromHex(Zones.hub.colors.accent),
		portalGlowTransparency = 0.2,
		portalGemSize = 1.9,
		portalGemY = 20.6,
		roof = Color3.fromHex("#D9503C"),
		door = Color3.fromHex("#3E2616"),
	},
	gate = {
		trim = { size = Vector3.new(2.9, 1.1, 0.3), y = 23.5, z = 1.68 },
		rope = { size = Vector3.new(3.1, 0.3, 0.18), y = 23.5, z = 1.88 },
		darken = 0.35,
	},
	motes = { -- tinted per zone (Zones.*.scenery.mote)
		rate = 40, -- per refStuds of width
		refStuds = 400,
		lifetime = NumberRange.new(4, 7),
		speed = NumberRange.new(0.3, 1.2),
		size = 0.3,
		transparency = 0,
		lightEmission = 1,
		height = 10,
		y = 6,
		z = -8,
		depth = 8,
		texture = "rbxasset://textures/particles/sparkles_main.dds",
	},
	mist = {
		color = Color3.fromHex("#B9B4E6"),
		rate = 14,
		lifetime = NumberRange.new(9, 13),
		speed = NumberRange.new(0.2, 0.8),
		size = 9,
		transparency = 0.82,
		lightEmission = 0.2,
		height = 1,
		y = 1.5,
		z = -15,
		depth = 10,
		texture = "rbxasset://textures/particles/smoke_main.dds",
	},
}

local World = {}

local builtFolder = nil
local partCount = 0
local skirtCount = 0
local decorCount = 0
local islandParts = {} -- { part, island, offset, rotation, key, index }
local treeTemplates, bushTemplates = {}, {}

-- Sourced meshes saved in the place (not Rojo); either list stays empty without them and the part art is used.
local function loadTemplates()
	table.clear(treeTemplates)
	table.clear(bushTemplates)
	local assets = ReplicatedStorage:WaitForChild("Assets", 5)
	local trees = assets and assets:WaitForChild("Trees", 5)
	if not trees then
		return
	end
	local children = trees:GetChildren()
	table.sort(children, function(a, b)
		return a.Name < b.Name
	end) -- keeps the seeded layout the same on every client
	for _, child in children do
		if child:IsA("Model") and child.Name:match("^Tree") then
			table.insert(treeTemplates, child)
		elseif child:IsA("MeshPart") and child.Name:match("^Bush") then
			table.insert(bushTemplates, child)
		end
	end
end

local function makePart(parent, name, size, cframe, color, material, shape)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Material = material or Enum.Material.SmoothPlastic
	part.Color = color
	if shape then
		part.Shape = shape
	end
	part.Size = size
	part.CFrame = cframe
	part.Parent = parent
	partCount += 1
	return part
end

local function ball(parent, name, diameter, position, color, material)
	return makePart(
		parent,
		name,
		Vector3.new(diameter, diameter, diameter),
		CFrame.new(position),
		color,
		material,
		Enum.PartType.Ball
	)
end

-- A part drawn as an ellipsoid filling its Size (Ball parts cannot be stretched).
local function dome(parent, name, size, position, color, material)
	local part = makePart(parent, name, size, CFrame.new(position), color, material)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	return part
end

-- Saved meshes (trees, bushes) arrive with their own flags: make them matte, shadowless and untouchable.
local function matte(part, material)
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Reflectance = 0
	local m = part.Material
	if m == Enum.Material.Plastic or m == Enum.Material.SmoothPlastic or m == Enum.Material.Neon then
		part.Material = material
	end
end

-- Hub and zone 1 keep the meshes' own painted textures; deeper palettes replace them.
local retints -- set below, needs blendAt

-- A texture hides Part.Color, so past zone 1 the SurfaceAppearance is tinted and a plain texture is dropped.
local function tint(part, color, x)
	part.Color = color
	if not retints(x) then
		return
	end
	local surface = part:FindFirstChildOfClass("SurfaceAppearance")
	if surface then
		surface.Color = color
	elseif part:IsA("MeshPart") then
		part.TextureID = ""
	end
end

-- A bush mesh as wide as the ball it replaces, on the same centre.
local function bush(parent, name, diameter, position, color, material, rng)
	if #bushTemplates == 0 then
		return ball(parent, name, diameter, position, color, material)
	end
	local part = bushTemplates[rng:NextInteger(1, #bushTemplates)]:Clone()
	part.Name = name
	matte(part, material)
	tint(part, color, position.X)
	part.Size *= diameter / math.max(part.Size.X, part.Size.Z)
	part.CFrame = CFrame.new(position) * CFrame.Angles(0, rng:NextNumber(0, 2 * math.pi), 0)
	part.Parent = parent
	partCount += 1
	return part
end

-- Upright cylinder (a Cylinder part's axis is X).
local function pole(parent, name, height, diameter, x, baseY, z, color, material)
	return makePart(
		parent,
		name,
		Vector3.new(height, diameter, diameter),
		CFrame.new(x, baseY + height * 0.5, z) * CFrame.Angles(0, 0, math.pi / 2),
		color,
		material,
		Enum.PartType.Cylinder
	)
end

local function between(rng, range)
	return rng:NextNumber(range[1], range[2])
end

local function zoneRange(i)
	local depth = Economy.zones[i].depth
	return depth[1] * STUDS_PER_M, depth[2] * STUDS_PER_M
end

local function configuredZones()
	local n = 0
	while Economy.zones[n + 1] and Zones[n + 1] do
		n += 1
	end
	return n
end

-- Where each palette starts, in x order: every zone, plus the Deep Marsh band inside its zone.
local function paletteStarts()
	local starts = {}
	for i = 1, configuredZones() do
		table.insert(starts, { x = (zoneRange(i)), key = i })
	end
	table.insert(starts, { x = LANDMARK_DEEP_MARSH_M * STUDS_PER_M, key = "deep" })
	table.sort(starts, function(a, b)
		return a.x < b.x
	end)
	return starts
end

-- Which two palettes meet at x, and how far towards the second one (0..1).
local function blendAt(x)
	local half = LOOK.blendStuds * 0.5
	local from = "hub"
	for _, start in paletteStarts() do
		if x < start.x - half then
			break
		elseif x < start.x + half then
			return from, start.key, (x - start.x + half) / LOOK.blendStuds
		end
		from = start.key
	end
	return from, from, 0
end

function retints(x)
	local a, b, t = blendAt(x)
	local key = if t > 0.5 then b else a
	return key ~= "hub" and key ~= 1
end

local function tone(key, x, index)
	local a, b, t = blendAt(x)
	local va, vb = Zones[a].scenery[key], Zones[b].scenery[key]
	if index then
		va, vb = va[(index - 1) % #va + 1], vb[(index - 1) % #vb + 1]
	end
	return Color3.fromHex(va):Lerp(Color3.fromHex(vb), t)
end

local function atmoAt(x)
	local a, b, t = blendAt(x)
	return Color3.fromHex(Zones[a].lighting.atmoColor):Lerp(Color3.fromHex(Zones[b].lighting.atmoColor), t)
end

local function hazed(color, x, amount)
	return color:Lerp(atmoAt(x), amount)
end

local function luminance(c)
	return 0.2126 * c.R + 0.7152 * c.G + 0.0722 * c.B
end

-- Backdrop layer colours: zone hill colour lerped towards atmoColor by depth, desaturated, never darker than the layer in front.
local function backdropPalette(x)
	local b = LOOK.backdrop
	local atmo = atmoAt(x)
	local out = {}
	local prev = 0
	for layer = 1, #b.z do
		local c = tone("hill", x):Lerp(atmo, b.atmoLerp[layer])
		local h, s, v = c:ToHSV()
		c = Color3.fromHSV(h, math.clamp(s * b.satMul[layer], 0, 1), v)
		local lum = luminance(c)
		if lum < prev and lum > 1e-4 then
			c = Color3.fromHSV(h, s * b.satMul[layer], math.clamp(v * prev / lum, 0, 1))
		end
		out[layer] = c
		prev = math.max(prev, luminance(c))
	end
	return out
end

-- Ground slab edges: one long piece per palette, short steps across each border.
local function groundCuts()
	local cuts = { LOOK.groundX[1] }
	local half = LOOK.blendStuds * 0.5
	for _, start in paletteStarts() do
		for step = 0, LOOK.blendSteps do
			table.insert(cuts, start.x - half + step * LOOK.blendStuds / LOOK.blendSteps)
		end
	end
	table.insert(cuts, LOOK.groundX[2])
	return cuts
end

-- The Map floors keep colliding but are hidden; grass, a dirt lip and a back meadow replace their look.
local function buildGround(parent, mapFolder)
	if mapFolder then
		for _, name in LOOK.floorNames do
			local floor = mapFolder:WaitForChild(name, 5)
			if floor then
				floor.Transparency = 1
			end
		end
	end
	local g, lip, meadow = LOOK.ground, LOOK.lip, LOOK.meadow
	local cuts = groundCuts()
	for i = 1, #cuts - 1 do
		local length = cuts[i + 1] - cuts[i]
		local x = cuts[i] + length * 0.5
		makePart(
			parent,
			"Grass_" .. i,
			Vector3.new(length, g.height, g.halfDepth * 2),
			CFrame.new(x, -g.height * 0.5, 0),
			tone("grass", x),
			Enum.Material.Grass
		)
		makePart(
			parent,
			"DirtLip_" .. i,
			Vector3.new(length, 0.2, lip.depth),
			CFrame.new(x, lip.top - 0.1, lip.z),
			tone("dirt", x),
			Enum.Material.Ground
		)
		makePart(
			parent,
			"Meadow_" .. i,
			Vector3.new(length, 1, meadow.depth),
			CFrame.new(x, meadow.top - 0.5, meadow.z),
			tone("grass", x):Lerp(Color3.new(0, 0, 0), meadow.shade),
			Enum.Material.LeafyGrass
		)
	end
end

local function inKeepOut(x, halfWidth)
	for _, range in LOOK.flatKeepOut do
		if x + halfWidth > range[1] and x - halfWidth < range[2] then
			return true
		end
	end
	return false
end

-- Flat dirt blob, pebble and two flowers, one Model per chunk. All stay under 1 stud tall.
local function buildFloorDetail(parent, startX, endX, rng)
	local x0 = startX
	while x0 < endX do
		local width = math.min(LOOK.chunkStuds, endX - x0)
		local chunk = Instance.new("Model")
		chunk.Name = ("Floor_%d"):format(x0)
		chunk.Parent = parent

		local d = between(rng, { 2.5, 4.5 })
		local x = x0 + between(rng, { 0.15, 0.85 }) * width
		if not inKeepOut(x, d * 0.5) then
			makePart(
				chunk,
				"DirtBlob",
				Vector3.new(0.2, d, d),
				CFrame.new(x, -0.02, 7.7 - d * 0.5) * CFrame.Angles(0, 0, math.pi / 2),
				tone("dirt", x),
				Enum.Material.Ground,
				Enum.PartType.Cylinder
			)
		end

		local px = x0 + between(rng, { 0.1, 0.9 }) * width
		if not inKeepOut(px, 1) then
			local pd = between(rng, { 0.6, 1.3 })
			ball(chunk, "Pebble", pd, Vector3.new(px, 0, between(rng, { -7, -3 })), tone("pebble", px), Enum.Material.Slate)
		end

		for i = 1, 2 do
			local fx = x0 + (i - 1 + between(rng, { 0.1, 0.9 })) * width * 0.5
			if not inKeepOut(fx, 0.5) then
				local z = if i == 1 then between(rng, { -7.5, -2.5 }) else between(rng, { 2.5, 6 })
				local color = tone("flowers", fx, rng:NextInteger(1, 3))
				dome(chunk, "Flower", Theme.world.flowerSize, Vector3.new(fx, 0.12, z), color, Enum.Material.Grass)
			end
		end
		x0 += width
	end
end

-- Alternating tuft and pebble around a base; hidden by Low Graphics.
local function buildSkirt(parent, x, z, radius, rng)
	local w = Theme.world
	local color = tone("grass", x):Lerp(Color3.new(0, 0, 0), w.skirtShade)
	for i = 1, w.skirtPerBase do
		local d = between(rng, w.skirtSize)
		local side = if i % 2 == 1 then 1 else -1
		local position = Vector3.new(x + side * radius, d * 0.15, z + between(rng, { 0.2, 0.8 }))
		local part = if side == 1
			then bush(parent, "Tuft", d, position, color, Enum.Material.Grass, rng)
			else ball(parent, "SkirtPebble", d * 0.7, position, color, Enum.Material.Slate)
		part.Color = color -- saved bush meshes keep their own colour otherwise
		CollectionService:AddTag(part, w.motion.lowGfxTag)
		skirtCount += 1
	end
end

local function buildTree(parent, x, baseY, z, rng, scale)
	local t = LOOK.tree
	local height = between(rng, t.height) * scale
	local leaf = between(rng, t.leaf) * scale
	local sink = Theme.world.sinkStuds
	local foot = baseY - sink
	if #treeTemplates > 0 then
		local tree = treeTemplates[rng:NextInteger(1, #treeTemplates)]:Clone()
		tree:ScaleTo(tree:GetScale() * (height + leaf) / tree:GetExtentsSize().Y) -- trunk + canopy of the part tree
		tree:PivotTo(CFrame.new(x, foot, z) * CFrame.Angles(0, rng:NextNumber(0, 2 * math.pi), 0))
		-- Some models are pivoted at their centre, so stand each one on its bounding box.
		local box, size = tree:GetBoundingBox()
		tree:PivotTo(tree:GetPivot() + Vector3.new(0, foot - (box.Y - size.Y * 0.5), 0))
		tree.Parent = parent
		local shade = rng:NextInteger(1, 3)
		for _, d in tree:GetDescendants() do
			if d:IsA("BasePart") then
				local isTrunk = d.Name:lower():find("trunk") ~= nil
				matte(d, if isTrunk then Enum.Material.Wood else Enum.Material.Grass)
				tint(d, if isTrunk then tone("trunk", x) else tone("leaves", x, shade), x)
				partCount += 1
			end
		end
		return
	end
	pole(parent, "Trunk", height + sink, between(rng, t.girth) * scale, x, foot, z, tone("trunk", x), Enum.Material.Wood)
	local first = rng:NextInteger(1, 3)
	local top = baseY + height
	ball(parent, "Canopy", leaf, Vector3.new(x, top + leaf * 0.2, z), tone("leaves", x, first), Enum.Material.LeafyGrass)
	ball(
		parent,
		"Canopy",
		leaf * 0.7,
		Vector3.new(x + leaf * 0.25, top + leaf * 0.65, z + 0.4),
		tone("leaves", x, first + 1),
		Enum.Material.LeafyGrass
	)
	if rng:NextNumber() < 0.4 then
		ball(
			parent,
			"Canopy",
			leaf * 0.6,
			Vector3.new(x - leaf * 0.4, top - leaf * 0.05, z + 0.8),
			tone("leaves", x, first + 2),
			Enum.Material.Grass
		)
	end
end

-- Calls fn(x, index) about every `step` studs with a little jitter.
local function along(startX, endX, step, rng, fn)
	local i = 0
	for x = startX + step * 0.5, endX, step do
		i += 1
		fn(x + between(rng, { -0.25, 0.25 }) * step, i)
	end
end

local function alongCount(startX, endX, step)
	local n = 0
	for _ = startX + step * 0.5, endX, step do
		n += 1
	end
	return n
end

-- One call builds the 3 layers across startX..endX: staggered round-top mounds plus a low hedge in front of each base.
local function buildBackdrop(parent, tag, startX, endX, blockCounts, callIndex, rng)
	local b = LOOK.backdrop
	local zStagger = callIndex * b.zStagger
	for layer = 1, #b.z do
		local z = b.z[layer] - zStagger
		local count = blockCounts[layer]
		local weights = {}
		local total = 0
		for k = 1, count do
			local w = rng:NextNumber(0.6, 1.4)
			weights[k] = w
			total += w
		end
		local usable = (endX - startX) - b.gap * count
		local cursor = startX + b.gap * 0.5
		local range = b.top[layer]
		local midTop = (range[1] + range[2]) * 0.5
		for k = 1, count do
			local width = usable * weights[k] / total
			local topY = if k % 2 == 1 then rng:NextNumber(range[1], midTop) else rng:NextNumber(midTop, range[2])
			local x = cursor + width * 0.5
			local d = Theme.world.backdropDome
			dome(
				parent,
				("%s_Backdrop_%d_%d"):format(tag, layer, k),
				Vector3.new(width * d.overlap, (topY - b.bottomY) * 2, d.depth),
				Vector3.new(x, b.bottomY, z), -- centred below ground: only the round top shows
				backdropPalette(x)[layer],
				b.materials[layer]
			)
			cursor += width + b.gap
		end
		local hedge = b.hedge
		makePart(
			parent,
			("%s_Horizon_%d"):format(tag, layer),
			Vector3.new(endX - startX - b.gap * 2, hedge.height, hedge.depth),
			CFrame.new((startX + endX) * 0.5, hedge.y, z + hedge.front),
			backdropPalette((startX + endX) * 0.5)[layer],
			b.materials[layer],
			Enum.PartType.Cylinder
		)
	end
end

local function buildRock(parent, x, z, size, rng)
	local rock = LOOK.prop.rock
	local shade = tone("dirt", x)
	local base = tone("rock", x)
	local sink = Theme.world.sinkStuds
	local y = math.min(size * 0.35, size * 0.5 - sink)
	ball(parent, "PropRock", size, Vector3.new(x, y, z), base, Enum.Material.Slate)
	for i = 2, rock.count do
		local d = size * between(rng, { 0.35, 0.65 })
		local side = if i % 2 == 0 then 1 else -1
		ball(
			parent,
			"PropRock",
			d,
			Vector3.new(x + side * size * 0.55, math.min(d * 0.3, d * 0.5 - sink), z + between(rng, { -0.6, 0.6 })),
			base:Lerp(shade, 0.15 * i),
			Enum.Material.Slate
		)
	end
end

local function buildFern(parent, x, z, size, rng)
	local p = LOOK.prop.fern
	for i = 1, p.count do
		local side = if i % 2 == 1 then 1 else -1
		local blade = p.blade
		local lean = p.lean * between(rng, { 0.75, 1.15 })
		makePart(
			parent,
			"PropFern",
			Vector3.new(blade.X, size, blade.Y),
			CFrame.new(
				x + side * size * 0.16,
				size * 0.5 * math.cos(lean) - Theme.world.sinkStuds,
				z + (i - 1) * blade.Y * 0.6
			) * CFrame.Angles(0, 0, -side * lean),
			tone("leaves", x, i),
			Enum.Material.Grass
		)
	end
end

local function buildProps(parent, rng, skirtRng)
	local p = LOOK.prop
	local _, lastEndX = zoneRange(configuredZones())
	along(LOOK.hubStartX, LOOK.laneEndX, p.rock.step, rng, function(x)
		local z, size = between(rng, p.rock.z), between(rng, p.rock.size)
		buildRock(parent, x, z, size, rng)
		if x < lastEndX then
			buildSkirt(parent, x, z, size, skirtRng)
		end
	end)
	along(LOOK.hubStartX, LOOK.laneEndX, p.fern.step, rng, function(x)
		buildFern(parent, x, between(rng, p.fern.z), between(rng, p.fern.size), rng)
	end)
end

local function buildBackdrops(parent, rng)
	local b = LOOK.backdrop
	local last = configuredZones()
	local call = 0
	buildBackdrop(parent, "Hub", LOOK.groundX[1], 0, b.blocks.hub, call, rng)
	call += 1
	for i = 1, last do
		local startX, endX = zoneRange(i)
		buildBackdrop(parent, ("Zone%d"):format(i), startX, endX, b.blocks.zone, call, rng)
		call += 1
	end
	buildBackdrop(parent, "Far", select(2, zoneRange(last)), LOOK.groundX[2], b.sparseBlocks, call, rng)
end

-- Near bushes and ferns, mid trees, far hills and peaks.
local function buildLayers(parent, startX, endX, factor, rng, skirtRng)
	local near, hill, peak = LOOK.near, LOOK.hill, LOOK.peak

	along(startX, endX, near.step * factor, rng, function(x, i)
		local z = between(rng, near.z)
		local d = between(rng, near.bush)
		bush(parent, "Bush", d, Vector3.new(x, d * 0.25, z), tone("leaves", x, i), Enum.Material.Grass, rng)
		if i % 2 == 0 then
			local d2 = d * 0.65
			local pos = Vector3.new(x + d * 0.55, d2 * 0.2, z + 0.5)
			bush(parent, "Bush", d2, pos, tone("leaves", x, i + 1), Enum.Material.LeafyGrass, rng)
		else
			local lean = if i % 4 == 1 then near.fernLean else -near.fernLean
			local y = near.fern.Y * 0.5 * math.cos(lean) - Theme.world.sinkStuds
			makePart(
				parent,
				"Fern",
				near.fern,
				CFrame.new(x - d * 0.55, y, z + 0.3) * CFrame.Angles(0, 0, lean),
				tone("leaves", x, i + 1),
				Enum.Material.Grass -- LeafyGrass renders brown on thin parts
			)
		end
	end)

	along(startX, endX, LOOK.tree.step * factor, rng, function(x)
		local z = between(rng, LOOK.tree.z)
		buildTree(parent, x, 0, z, rng, 1)
		if skirtRng then
			buildSkirt(parent, x, z, Theme.world.skirtRadius, skirtRng)
		end
	end)

	-- Wide ellipsoids sunk into the meadow read as rolling hills.
	along(startX, endX, hill.step * factor, rng, function(x)
		local d = between(rng, hill.diameter)
		local pos = Vector3.new(x, between(rng, hill.top) - d * 0.5, between(rng, hill.z))
		local size = Vector3.new(d * Theme.world.hillWidth, d, d)
		dome(parent, "Hill", size, pos, hazed(tone("hill", x), x, Theme.world.hillBlend), Enum.Material.Grass)
	end)

	-- Half-buried ellipsoids read as round-top mountains; alternate depths and shades so faces never coincide.
	along(startX, endX, peak.step * factor, rng, function(x, i)
		local side = between(rng, peak.side)
		local d = Theme.world.peakDome
		dome(
			parent,
			"Peak",
			Vector3.new(side * d.width, side * math.sqrt(2), d.depth), -- same summit height as the old diamond
			Vector3.new(x, between(rng, peak.y), peak.z - (i % 3) * 3),
			hazed(tone("peak", x):Lerp(tone("hill", x), (i % 2) * peak.fade), x, Theme.world.peakBlend),
			Enum.Material.Grass
		)
	end)
end

-- Rising boulder cliff past a lane end (dir = -1 left, +1 right) that curves back behind the layers.
-- Balls and tilted rocks only, so no flat wall faces the camera.
local function buildCliff(parent, edgeX, dir, rng)
	local c = LOOK.cliff
	for step = 1, c.steps do
		local x = edgeX + dir * (c.boulder * 0.6 + (step - 1) * c.stepStuds)
		local height = c.baseHeight + (step - 1) * c.riseStuds
		local rocks = math.ceil(height / (c.boulder * 0.75))
		for r = 1, rocks do
			local d = c.boulder * between(rng, { 0.9, 1.05 })
			local y = height * (r - 0.5) / rocks
			local pos = Vector3.new(x + between(rng, { -0.5, 0.5 }), y, c.z + between(rng, { -1.5, 0.5 }))
			ball(parent, "CliffRock", d, pos, tone("rock", x):Lerp(tone("dirt", x), (r % 2) * 0.25), Enum.Material.Rock)
		end
		local top = Vector3.new(x, height + 2, c.z - 0.5)
		bush(parent, "CliffBush", c.boulder * 0.6, top, tone("leaves", x, step), Enum.Material.LeafyGrass, rng)
		if step % 2 == 0 then
			buildTree(parent, x, height + 1, c.z - 4, rng, 0.8)
		end
	end
	-- The curve into the back plane: lower rocks stepping back and inward, then a big mound behind the cliff.
	for i = 1, 4 do
		local x = edgeX - dir * (i - 2) * 4
		local d = 14 - i * 1.5
		local size = Vector3.new(d, d * 0.8, d * 0.8)
		makePart(
			parent,
			"CurveRock",
			size,
			CFrame.new(x, d * 0.2, -10 - i * 6) * CFrame.Angles(0.5 * i, 0.7 * i, 0.6),
			hazed(tone("rock", x), x, Theme.world.hillBlend),
			Enum.Material.Slate
		)
		local pos = Vector3.new(x, d * 0.6, -11 - i * 6)
		local leaves = hazed(tone("leaves", x, i), x, Theme.world.hillBlend)
		bush(parent, "CurveBush", d * 0.55, pos, leaves, Enum.Material.Grass, rng)
	end
	local far = edgeX + dir * (c.steps * c.stepStuds + 24)
	local rock = hazed(tone("rock", far), far, Theme.world.hillBlend)
	local cap = hazed(tone("leaves", far, 1), far, Theme.world.hillBlend)
	ball(parent, "CliffMound", 66, Vector3.new(far, 6, -34), rock, Enum.Material.Rock)
	ball(parent, "CliffCap", 40, Vector3.new(far - dir * 4, 34, -38), cap, Enum.Material.LeafyGrass)
end

local function signLabel(meters)
	local base = Format.short(meters) .. "m"
	if meters == LANDMARK_DEEP_MARSH_M then
		return Strings.deep_marsh_sign:format(base)
	end
	return base
end

local function buildSign(parent, name, text, size, position, boardColor)
	local sign = makePart(parent, name, size, CFrame.new(position), boardColor, Enum.Material.WoodPlanks)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(256, 160)
	gui.Parent = sign

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Theme.fonts.title
	label.Text = text
	label.TextColor3 = Theme.colors.text
	label.TextScaled = true
	label.Parent = gui
	return label
end

local function buildBossGate(parent, zoneIndex, gateX, frameColor, accentColor)
	local prefix = ("BossGate_%d"):format(zoneIndex)
	local wood = Enum.Material.Wood
	local g = LOOK.gate
	local dark = frameColor:Lerp(Color3.new(0, 0, 0), g.darken)
	local sink = Theme.world.sinkStuds
	local pillar = CFrame.new(gateX, 11 - sink * 0.5, -7.5)
	makePart(parent, prefix .. "_LeftPillar", Vector3.new(2.5, 22 + sink, 1.5), pillar, frameColor, wood)
	ball(parent, prefix .. "_LeftCap", 4, Vector3.new(gateX, 23.5, -7.5), accentColor, Enum.Material.LeafyGrass)
	makePart(parent, prefix .. "_Lintel", Vector3.new(2.5, 3, 10), CFrame.new(gateX, 23.5, -3.5), frameColor, wood)
	makePart(parent, prefix .. "_Trim", g.trim.size, CFrame.new(gateX, g.trim.y, g.trim.z), dark, wood)
	makePart(parent, prefix .. "_Rope", g.rope.size, CFrame.new(gateX, g.rope.y, g.rope.z), dark, Enum.Material.Fabric)
end

-- Broken arch behind the lane where the Deep Marsh begins.
local function buildRuin(parent, x, rng, skirtRng)
	local r = Theme.world.ruin
	local sink = Theme.world.sinkStuds
	local stone = tone("rock", x)
	local slate = Enum.Material.Slate
	for side, height in { r.leftHeight, r.rightHeight } do
		local px = x + (side * 2 - 3) * r.halfSpan
		pole(parent, "RuinPillar", height + sink, r.diameter, px, -sink, r.z, stone, slate)
		buildSkirt(parent, px, r.z, r.diameter * 0.5 + r.skirtPad, skirtRng)
		bush(parent, "RuinMoss", r.moss, Vector3.new(px, height, r.z), tone("leaves", x, side), Enum.Material.Grass, rng)
	end
	-- The lintel still rests on the tall pillar; its other end has snapped off.
	local lintel = CFrame.new(x - r.halfSpan * 0.4, r.leftHeight + 0.4, r.z) * CFrame.Angles(0, 0, -r.lintelTilt)
	makePart(parent, "RuinLintel", Vector3.new(r.halfSpan * 1.6, r.diameter * 0.8, r.diameter), lintel, stone, slate)
	local fallen = CFrame.new(x + r.halfSpan * 0.3, r.diameter * 0.5 - sink, r.z + 0.5) * CFrame.Angles(0.3, 0.5, 0.25)
	makePart(parent, "RuinBlock", Vector3.new(r.diameter * 2, r.diameter, r.diameter), fallen, stone, slate)
end

-- Lantern box centred on (cx, cy, z): four frame bars and a warm core, which is returned.
local function buildLantern(parent, cx, cy, z)
	local h = LOOK.hub
	local l = h.lantern
	local dark = h.door
	local wood = Enum.Material.Wood
	local bar = l.bar
	local rail = Vector3.new(l.width, bar, l.depth)
	local stile = Vector3.new(bar, l.height - bar * 2, l.depth)
	local railY = (l.height - bar) * 0.5
	local sideX = (l.width - bar) * 0.5
	makePart(parent, "LanternFrame", rail, CFrame.new(cx, cy + railY, z), dark, wood)
	makePart(parent, "LanternFrame", rail, CFrame.new(cx, cy - railY, z), dark, wood)
	makePart(parent, "LanternFrame", stile, CFrame.new(cx - sideX, cy, z), dark, wood)
	makePart(parent, "LanternFrame", stile, CFrame.new(cx + sideX, cy, z), dark, wood)
	return makePart(
		parent,
		"LanternCore",
		Vector3.new(l.width - (bar + l.coreInset) * 2, l.height - (bar + l.coreInset) * 2, l.depth * l.coreDepthRatio),
		CFrame.new(cx, cy, z),
		h.lightColor,
		Enum.Material.SmoothPlastic
	)
end

local function buildCrate(parent, x, baseY, z, size)
	local c = Theme.world.hubDecor.crate
	local trunk = Color3.fromHex(Zones.hub.scenery.trunk)
	local body = CFrame.new(x, baseY + size * 0.5, z)
	local planks = Enum.Material.WoodPlanks
	makePart(parent, "Crate", Vector3.one * size, body, trunk:Lerp(Color3.new(1, 1, 1), 0.25), planks)
	local lid = Vector3.new(size + c.lid, c.lid, size + c.lid)
	makePart(parent, "CrateLid", lid, body + Vector3.new(0, size * 0.5, 0), trunk, Enum.Material.Wood)
	local brace = Vector3.new(size * 1.25, c.brace, c.brace)
	local front = body * CFrame.new(0, 0, size * 0.5) * CFrame.Angles(0, 0, math.pi / 4)
	makePart(parent, "CrateBrace", brace, front, trunk, Enum.Material.Wood)
end

local DECOR = {
	crate = function(parent, x, baseY, z)
		buildCrate(parent, x, baseY, z, Theme.world.hubDecor.crate.size)
	end,
	crateStack = function(parent, x, baseY, z)
		local c = Theme.world.hubDecor.crate
		buildCrate(parent, x, baseY, z, c.size)
		buildCrate(parent, x + c.size * 0.15, baseY + c.size + c.lid * 0.4, z, c.size * c.topScale)
	end,
	lantern = function(parent, x, baseY, z)
		buildLantern(parent, x, baseY + LOOK.hub.lantern.height * 0.5, z)
	end,
	pot = function(parent, x, baseY, z, rng)
		local p = Theme.world.hubDecor.pot
		local scenery = Zones.hub.scenery
		pole(parent, "FlowerPot", p.height, p.diameter, x, baseY, z, p.color, Enum.Material.Slate)
		local rimY = baseY + p.height - p.rim * 0.5
		pole(parent, "FlowerPotRim", p.rim, p.diameter + p.rim, x, rimY, z, p.color, Enum.Material.Brick)
		local y = baseY + p.height + p.leaves * 0.3
		local leaves = Color3.fromHex(scenery.leaves[rng:NextInteger(1, #scenery.leaves)])
		ball(parent, "PotLeaves", p.leaves, Vector3.new(x, y, z), leaves, Enum.Material.Grass)
		for i = 1, 3 do
			local pos = Vector3.new(x + (i - 2) * p.flower, y + p.leaves * (if i == 2 then 0.55 else 0.35), z + 0.35)
			local color = Color3.fromHex(scenery.flowers[i])
			dome(parent, "PotFlower", Vector3.new(p.flower, p.flower * 0.6, p.flower), pos, color, Enum.Material.Grass)
		end
	end,
	signpost = function(parent, x, baseY, z)
		local s = Theme.world.hubDecor.signpost
		local trunk = Color3.fromHex(Zones.hub.scenery.trunk)
		local light = trunk:Lerp(Color3.new(1, 1, 1), 0.3)
		pole(parent, "Signpost", s.height, s.diameter, x, baseY, z, trunk, Enum.Material.Wood)
		for i, armY in s.armY do
			local side = if i == 1 then 1 else -1
			local at = Vector3.new(x + side * s.board.X * 0.35, baseY + armY, z + s.diameter * 0.5)
			makePart(parent, "SignArm", s.board, CFrame.new(at), light, Enum.Material.WoodPlanks)
			local edge = s.board.Y / math.sqrt(2) -- a square on its corner makes the arrow point
			local tip = CFrame.new(at + Vector3.new(side * s.board.X * 0.5, 0, 0)) * CFrame.Angles(0, 0, math.pi / 4)
			local size = Vector3.new(edge, edge, s.board.Z * 0.9)
			makePart(parent, "SignTip", size, tip, light, Enum.Material.WoodPlanks)
		end
	end,
}

local function buildHubDecor(parent, rng)
	local w = Theme.world
	local a, decor = w.hubArch, w.hubDecor
	local trunk = Color3.fromHex(Zones.hub.scenery.trunk)
	local sink = w.sinkStuds
	local wood = Enum.Material.Wood
	for side = -1, 1, 2 do
		pole(parent, "ArchPost", a.postHeight + sink, a.postDiameter, side * a.halfSpan, -sink, a.z, trunk, wood)
		buildSkirt(parent, side * a.halfSpan, a.z, a.postDiameter, rng)
		local roofAt = CFrame.new(side * a.roof.X * 0.45, a.postHeight + a.beam.Y + a.roof.X * 0.15, a.z)
		local size = a.roof + Vector3.new(0, 0, side * 0.1) -- unequal depths: the ridge never z-fights
		local tilt = CFrame.Angles(0, 0, -side * a.roofPitch)
		makePart(parent, "ArchRoof", size, roofAt * tilt, LOOK.hub.roof, Enum.Material.WoodPlanks)
		buildLantern(parent, side * a.lanternX, a.postHeight - a.lanternDrop, a.z)
	end
	makePart(parent, "ArchBeam", a.beam, CFrame.new(0, a.postHeight, a.z), trunk, wood)

	for _, item in decor.items do
		DECOR[item[1]](parent, item[2], decor.baseY, item[3], rng)
	end
	for _, at in decor.skirts do
		buildSkirt(parent, at[1], at[2], decor.skirtRadius, rng)
	end
end

local function wrap(x, span)
	return (x + span * 0.5) % span - span * 0.5
end

-- Rounded rock underside, grass cap and one tree. startMotion places and tints them.
local function buildIslands(parent)
	table.clear(islandParts)
	for i, island in Theme.world.islands.list do
		local w = island.width
		local rock, cap, depth = w * 0.55, w * 0.17, w * 0.4
		local function add(offset, part, key, index)
			table.insert(islandParts, {
				part = part,
				island = i,
				offset = offset,
				rotation = part.CFrame.Rotation,
				key = key,
				index = index,
			})
		end
		local function lump(name, size, offset, material, key, index)
			add(offset, dome(parent, name, size, Vector3.zero, Color3.new(), material), key, index)
		end
		local under = Vector3.new(w * 0.85, rock, depth * 0.85)
		lump("IslandRock", under, Vector3.new(0, cap * 0.25 - rock * 0.5, 0), Enum.Material.Rock, "rock")
		local tip = Vector3.new(w * 0.4, rock * 0.8, depth * 0.5)
		lump("IslandTip", tip, Vector3.new(w * 0.08, -rock * 0.75, 0.5), Enum.Material.Rock, "rock")
		lump("IslandGrass", Vector3.new(w, cap, depth), Vector3.zero, Enum.Material.Grass, "grass")
		local height = w * 0.25
		local x = -w * 0.15
		local trunk = pole(parent, "IslandTrunk", height, w * 0.05, 0, 0, 0, Color3.new(), Enum.Material.Wood)
		add(Vector3.new(x, height * 0.5, 0), trunk, "trunk")
		local leaf = Vector3.new(w * 0.3, w * 0.24, w * 0.24)
		lump("IslandCanopy", leaf, Vector3.new(x, height + leaf.Y * 0.3, 0), Enum.Material.Grass, "leaves", 1)
		lump("IslandCanopy", leaf * 0.65, Vector3.new(x + leaf.X * 0.4, height, 0.6), Enum.Material.Grass, "leaves", 2)
	end
end

-- camX is the camera; `travel` is the camera distance the drift follows (0 keeps them still on screen).
local function placeIslands(camX, travel)
	local cfg = Theme.world.islands
	for _, e in islandParts do
		local island = cfg.list[e.island]
		local x = camX + wrap(island.x - travel * cfg.drift, cfg.span)
		e.part.CFrame = e.rotation + (Vector3.new(x, island.y, cfg.z) + e.offset)
	end
end

local function tintIslands(camX)
	for _, e in islandParts do
		e.part.Color = hazed(tone(e.key, camX, e.index), camX, Theme.world.islands.haze)
	end
end

local function buildHub(parent, skirtRng)
	local h = LOOK.hub
	local hubCfg = Zones.hub
	local trunk = Color3.fromHex(hubCfg.scenery.trunk)
	local wood = Enum.Material.Wood
	local sink = Theme.world.sinkStuds

	makePart(
		parent,
		"DojoMat",
		Vector3.new(12, 0.2, 8),
		CFrame.new(-32, 0.1, -3),
		Color3.fromHex(hubCfg.scenery.mat),
		Enum.Material.Fabric
	)

	for _, x in h.lampX do
		local l = h.lantern
		pole(parent, "LampPost", l.postHeight + sink, l.postDiameter, x, -sink, h.lampZ, trunk, wood)
		makePart(
			parent,
			"LampArm",
			Vector3.new(l.armLength, l.armThickness, l.armThickness),
			CFrame.new(x + l.armLength * 0.5, l.armY, h.lampZ),
			trunk,
			wood
		)
		local core = buildLantern(parent, x + l.armLength - l.width * 0.5, l.lanternY, h.lampZ)
		buildSkirt(parent, x, h.lampZ, Theme.world.grounding.lamp, skirtRng)
		local light = Instance.new("PointLight")
		light.Color = h.lightColor
		light.Range = h.lightRange
		light.Brightness = h.lightBrightness
		light.Parent = core
	end

	-- Bank hut behind the bank pad. Front faces of the pieces sit at different z.
	local x, z = h.hutX, h.hutZ
	local planks = Enum.Material.WoodPlanks
	local hut = Theme.world.hut
	local bodyColor = trunk:Lerp(Color3.new(1, 1, 1), 0.2)
	local body = CFrame.new(x, (hut.bodyHeight - sink) * 0.5, z)
	makePart(parent, "HutBody", Vector3.new(9, hut.bodyHeight + sink, 5), body, bodyColor, planks)
	buildSkirt(parent, x, z + 2.5, Theme.world.grounding.hut, skirtRng) -- at the front face
	for side = -1, 1, 2 do
		makePart(
			parent,
			"HutRoof",
			Vector3.new(6.8, 0.9, 6.4 + side * 0.2),
			CFrame.new(x + side * 2.6, hut.bodyHeight + hut.roofRise, z) * CFrame.Angles(0, 0, -side * 0.6),
			h.roof,
			planks
		)
	end
	local door = CFrame.new(x, (hut.doorHeight - sink) * 0.5, z + 2.55)
	makePart(parent, "HutDoor", Vector3.new(2.4, hut.doorHeight + sink, 0.3), door, h.door, wood)
	local signY = hut.bodyHeight - hut.signDrop
	buildSign(parent, "BankSign", "BANK", Vector3.new(5, 2, 0.4), Vector3.new(x, signY, z + 2.9), trunk)

	-- Mega-Pod portal arch behind the leaderboards.
	local px, pz = h.portalX, h.portalZ
	local stone = Color3.fromHex(hubCfg.scenery.rock)
	for side = -1, 1, 2 do
		pole(parent, "PortalPillar", 15 + sink, 2.6, px + side * 8.5, -sink, pz, stone, Enum.Material.Slate)
		buildSkirt(parent, px + side * 8.5, pz, Theme.world.grounding.portal, skirtRng)
		makePart(
			parent,
			"PortalArch",
			Vector3.new(10.5, 2.4, 2.2 + side * 0.2),
			CFrame.new(px + side * 4.3, 17.4, pz) * CFrame.Angles(0, 0, -side * 0.5),
			stone,
			Enum.Material.Slate
		)
	end
	local gem = ball(parent, "PortalGem", h.portalGemSize, Vector3.new(px, h.portalGemY, pz), h.portalGlow, Enum.Material.Glass)
	gem.Transparency = h.portalGlowTransparency
end

local function buildEmitter(parent, name, startX, endX, look, color, rate)
	color = color or look.color
	local box = makePart(
		parent,
		name,
		Vector3.new(endX - startX, look.height, look.depth),
		CFrame.new((startX + endX) * 0.5, look.y, look.z),
		color
	)
	box.Transparency = 1
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = look.texture
	emitter.Color = ColorSequence.new(color)
	emitter.Rate = rate or look.rate
	emitter.Lifetime = look.lifetime
	emitter.Speed = look.speed
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.LightEmission = look.lightEmission
	emitter.Size = NumberSequence.new(look.size)
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, look.transparency),
		NumberSequenceKeypoint.new(0.7, look.transparency),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Parent = box
end

-- ONE Heartbeat loop: backdrop parallax, mist cards, wind sway on <= swayCap foliage parts near the camera.
-- shortcut: template tree models do not sway (their pivots vary); only Canopy/Bush/Fern parts do.
local function startMotion(folder)
	local m = Theme.world.motion
	local layers = {}
	for i = 1, #m.parallaxRate do
		layers[i] = {}
	end
	local candidates = {}
	for _, d in folder:GetDescendants() do
		if d:IsA("BasePart") then
			if m.swayNames[d.Name] then
				table.insert(candidates, { part = d, base = d.CFrame, phase = d.Position.X * m.swayPhasePerStud })
			end
		end
	end
	for _, d in folder:GetChildren() do
		local layer = tonumber(d.Name:match("_Backdrop_(%d)_") or d.Name:match("_Horizon_(%d)"))
		if layer and d:IsA("BasePart") then
			table.insert(layers[layer], { part = d, base = d.CFrame, half = d.Size.X * 0.5 })
		end
	end

	local mist = {}
	local mp = m.mist
	local rng = Random.new(LOOK.seed + 2)
	for i = 1, mp.count do
		local part = makePart(folder, "MistCard", mp.size, CFrame.new(), mp.color, nil, Enum.PartType.Ball)
		part.Transparency = mp.transparency
		mist[i] = {
			part = part,
			x = between(rng, { -mp.spanStuds, mp.spanStuds }),
			y = between(rng, mp.y),
			z = between(rng, mp.z),
			speed = between(rng, mp.speed) * (if i % 2 == 0 then 1 else -1),
		}
	end

	local active, low, reduced = {}, false, false
	local emitters = {}
	for _, d in folder:GetDescendants() do
		if d:IsA("ParticleEmitter") then
			table.insert(emitters, d)
		end
	end
	local hidden = false
	local function setHidden(inst, on)
		local parts = if inst:IsA("BasePart") then { inst } else inst:GetDescendants()
		for _, p in parts do
			if p:IsA("BasePart") then
				p.LocalTransparencyModifier = if on then 1 else 0
			end
		end
	end
	for _, inst in CollectionService:GetTagged(m.lowGfxTag) do
		setHidden(inst, hidden)
	end
	CollectionService:GetInstanceAddedSignal(m.lowGfxTag):Connect(function(inst)
		setHidden(inst, hidden)
	end)

	local function refresh(camX)
		tintIslands(camX)
		local state = ClientState.get()
		low = ZoneLighting.isLow(state and state.Settings and state.Settings.lowGfx, UserInputService.PreferredInput)
		if low ~= hidden then
			hidden = low
			for _, inst in CollectionService:GetTagged(m.lowGfxTag) do
				setHidden(inst, hidden)
			end
		end
		for _, e in active do
			e.part.CFrame = e.base
		end
		table.clear(active)
		reduced = GuiService.ReducedMotionEnabled
		for _, emitter in emitters do
			emitter.Enabled = not reduced
		end
		if low or reduced then
			return
		end
		for _, e in candidates do
			e.dist = math.abs(e.base.X - camX)
			if e.dist < m.swayWindowStuds then
				table.insert(active, e)
			end
		end
		if #active > m.swayCap then
			table.sort(active, function(a, b)
				return a.dist < b.dist
			end)
			for i = #active, m.swayCap + 1, -1 do
				active[i] = nil
			end
		end
	end

	local t, sinceRefresh = 0, math.huge
	RunService.Heartbeat:Connect(function(dt)
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end
		local camX = camera.CFrame.Position.X
		t += dt
		sinceRefresh += dt
		if sinceRefresh >= m.swayRefreshS then
			sinceRefresh = 0
			refresh(camX)
		end

		placeIslands(camX, if reduced then 0 else camX)

		for layer, list in layers do
			local offset = if reduced then Vector3.zero else Vector3.new(camX * m.parallaxRate[layer], 0, 0)
			for _, e in list do
				if math.abs(e.base.X - camX) < m.parallaxWindowStuds + e.half then
					e.part.CFrame = e.base + offset
				end
			end
		end

		for _, c in mist do
			c.x += if reduced then 0 else c.speed * dt
			if c.x - camX > mp.spanStuds then
				c.x -= 2 * mp.spanStuds
			elseif c.x - camX < -mp.spanStuds then
				c.x += 2 * mp.spanStuds
			end
			c.part.CFrame = CFrame.new(c.x, c.y, c.z)
		end

		local w = t * m.swayHz * 2 * math.pi
		for _, e in active do
			local s = math.sin(w + e.phase)
			e.part.CFrame = e.base * CFrame.Angles(0, 0, s * m.swayTiltRad) + Vector3.new(s * m.swayAmpStuds, 0, 0)
		end
	end)
end

function World.start()
	if builtFolder and builtFolder.Parent then
		return builtFolder
	end

	local mapFolder = Workspace:WaitForChild("Map", 10)

	local folder = Instance.new("Folder")
	folder.Name = "WorldDressing"
	folder.Parent = mapFolder or Workspace

	if mapFolder then
		-- Still collides; the left cliff is what the player sees.
		local backWall = mapFolder:WaitForChild("HubBackWall", 5)
		if backWall then
			backWall.Transparency = 1
		end
	end

	partCount = 0
	skirtCount = 0
	loadTemplates()
	local rng = Random.new(LOOK.seed)
	local skirtRng = Random.new(LOOK.seed + 3) -- own rng: skirts must not shift the seeded layout
	local last = configuredZones()
	local _, lastEndX = zoneRange(last)

	buildGround(folder, mapFolder)
	buildHub(folder, skirtRng)
	buildCliff(folder, LOOK.hubStartX - 1, -1, rng)
	buildFloorDetail(folder, LOOK.hubStartX, 0, rng)
	buildLayers(folder, LOOK.hubStartX, 0, 1, rng, skirtRng)

	for i = 1, last do
		local zoneCfg = Zones[i]
		local startX, endX = zoneRange(i)
		local startM, endM = Economy.zones[i].depth[1], Economy.zones[i].depth[2]

		buildFloorDetail(folder, startX, endX, rng)
		buildLayers(folder, startX, endX, 1, rng, skirtRng)

		for m = startM + 10, endM, 10 do
			if m % 50 ~= 0 then
				local x = m * STUDS_PER_M
				local sink = Theme.world.sinkStuds
				pole(folder, ("Post_%dm"):format(m), 3.5 + sink, 0.7, x, -sink, -7, tone("trunk", x), Enum.Material.Wood)
			end
		end

		local signColor = Color3.fromHex(zoneCfg.colors.skirt)
		for m = startM + 25, endM, 25 do
			local position = Vector3.new(m * STUDS_PER_M, 5, -7)
			local size = Vector3.new(5, 3.5, 0.6)
			buildSign(folder, ("Sign_%dm"):format(m), signLabel(m), size, position, signColor).AutoLocalize = false
			if m < endM then -- the last sign hangs on the boss gate pillar
				local sink = Theme.world.sinkStuds
				local height = position.Y - size.Y * 0.5 + sink
				local trunk = tone("trunk", position.X)
				pole(folder, "SignPost", height, 0.7, position.X, -sink, -7.7, trunk, Enum.Material.Wood)
				buildSkirt(folder, position.X, -7.7, Theme.world.grounding.sign, skirtRng)
			end
		end

		local nextCfg = Zones[i + 1]
		local gateAccent = Color3.fromHex(if nextCfg then nextCfg.colors.accent else zoneCfg.colors.accent)
		buildBossGate(folder, i, endX, Color3.fromHex(zoneCfg.colors.skirt), gateAccent)
		buildSkirt(folder, endX, -7.5, Theme.world.grounding.gate, skirtRng)
	end
	buildRuin(folder, LANDMARK_DEEP_MARSH_M * STUDS_PER_M, rng, skirtRng)

	local starts = paletteStarts()
	table.insert(starts, 1, { x = LOOK.hubStartX, key = "hub" })
	for i, start in starts do
		local endX = if starts[i + 1] then starts[i + 1].x else lastEndX
		local motes = LOOK.motes
		local color = Color3.fromHex(Zones[start.key].scenery.mote)
		local rate = motes.rate * (endX - start.x) / motes.refStuds
		buildEmitter(folder, "Motes", start.x, endX, motes, color, rate)
	end
	if last >= 2 then
		local startX, endX = zoneRange(2)
		buildEmitter(folder, "Mist", startX, endX, LOOK.mist)
	end

	local mainCount = partCount - skirtCount -- skirts have their own budget (Theme.world.skirtBudget)

	-- Backdrops and props use their own rng so the existing scenery layout keeps its seed.
	local detailRng = Random.new(LOOK.seed + 1)
	local addedStart = partCount
	buildBackdrops(folder, detailRng)
	buildProps(folder, detailRng, skirtRng)
	local addedCount = partCount - addedStart

	-- The walkable floor runs on to LaneEndWall: sparse scenery there, closed by a second cliff.
	buildLayers(folder, lastEndX, LOOK.laneEndX, LOOK.sparseFactor, rng)
	buildCliff(folder, LOOK.laneEndX + 1, 1, rng)

	local decorStart, decorSkirts = partCount, skirtCount
	buildHubDecor(folder, Random.new(LOOK.seed + 4)) -- own rng, like the skirts
	buildIslands(folder)
	decorCount = partCount - decorStart - (skirtCount - decorSkirts)

	if mainCount > LOOK.partBudget then
		warn(("World dressing part budget exceeded: %d > %d"):format(mainCount, LOOK.partBudget))
	end
	if addedCount > LOOK.backdrop.maxAddedParts then
		warn(("World terrain detail budget exceeded: %d > %d"):format(addedCount, LOOK.backdrop.maxAddedParts))
	end
	if skirtCount > Theme.world.skirtBudget then
		warn(("World skirt budget exceeded: %d > %d"):format(skirtCount, Theme.world.skirtBudget))
	end
	if decorCount > Theme.world.hubDecor.budget then
		warn(("World hub decor budget exceeded: %d > %d"):format(decorCount, Theme.world.hubDecor.budget))
	end
	startMotion(folder)
	builtFolder = folder
	return folder
end

function World.selfTest()
	assert(signLabel(25) == "25m", "World: expected 25m sign label")
	assert(signLabel(150) == "150m\nDeep Marsh", "World: expected 150m Deep Marsh landmark")
	assert(#Economy.zones >= 2, "World: expected at least 2 zones")
	assert(Economy.zones[1].depth[2] * STUDS_PER_M == 400, "World: zone 1 gate at 400 studs")
	assert(Economy.zones[2].depth[2] * STUDS_PER_M == 800, "World: zone 2 gate at 800 studs")
	assert(#LOOK.hub.lampX <= 4, "World: at most 4 PointLights")
	assert(LOOK.hub.lantern.bar * 2 < LOOK.hub.lantern.width, "World: lantern frame bars must fit the lantern")
	assert(LOOK.hub.portalGlowTransparency == 0.2 and LOOK.hub.portalGemSize < 3, "World: portal uses a small translucent glass gem")

	local from, to, t = blendAt(0)
	assert(from == "hub" and to == 1 and t == 0.5, "World: hub and zone 1 blend half and half at x = 0")
	from, to, t = blendAt(200)
	assert(from == 1 and to == 1 and t == 0, "World: no blend mid-zone")
	from, to, t = blendAt(405)
	assert(from == 1 and to == 2 and t == 0.75, "World: zone 1 to 2 blend past the gate")

	local cuts = groundCuts()
	for i = 1, #cuts - 1 do
		assert(cuts[i] < cuts[i + 1], "World: ground cuts must increase")
	end

	local b = LOOK.backdrop
	assert(#b.z == 3 and #b.atmoLerp == 3 and #b.satMul == 3, "World: expected 3 backdrop layers")
	assert(b.atmoLerp[1] == 0.15 and b.atmoLerp[2] == 0.35 and b.atmoLerp[3] == 0.6, "World: backdrop atmo lerp per depth")
	assert(b.satMul[1] > b.satMul[2] and b.satMul[2] > b.satMul[3], "World: backdrop saturation falls with depth")
	assert(
		LOOK.meadow.z - LOOK.meadow.depth * 0.5 < b.z[3] - 4 * b.zStagger,
		"World: meadow must run past the far backdrop"
	)
	assert(
		LOOK.groundX[1] <= LOOK.hubStartX - 250 and LOOK.groundX[2] >= LOOK.laneEndX + 250,
		"World: ground must extend past the camera frustum on both ends"
	)

	for _, x in ipairs({ -200, -30, 0, 200, 405, 600, 900, 2000 }) do
		local pal = backdropPalette(x)
		local baseSat = select(2, tone("hill", x):ToHSV())
		for layer = 1, #b.z do
			local lum = luminance(pal[layer])
			if layer > 1 then
				assert(lum >= luminance(pal[layer - 1]) - 1e-4, "World: far backdrop must not be darker than the layer in front")
			end
			local _, s = pal[layer]:ToHSV()
			assert(s <= baseSat + 1e-4, "World: backdrop must not gain saturation")
		end
	end

	for _, prop in ipairs({ LOOK.prop.rock, LOOK.prop.fern }) do
		assert(prop.z[2] < -2, "World: props stay on the back plane")
		assert(prop.count >= 2 and prop.count <= 3, "World: each prop uses 2-3 parts")
	end

	local blocks = 0
	for _, n in ipairs(b.blocks.hub) do
		blocks += n
	end
	for _ = 1, configuredZones() do
		for _, n in ipairs(b.blocks.zone) do
			blocks += n
		end
	end
	for _, n in ipairs(b.sparseBlocks) do
		blocks += n
	end
	local hedges = #b.z * (configuredZones() + 2)
	local props = alongCount(LOOK.hubStartX, LOOK.laneEndX, LOOK.prop.rock.step) * LOOK.prop.rock.count
		+ alongCount(LOOK.hubStartX, LOOK.laneEndX, LOOK.prop.fern.step) * LOOK.prop.fern.count
	local _, lastEndX = zoneRange(configuredZones())
	local bases = alongCount(LOOK.hubStartX, lastEndX, LOOK.prop.rock.step)
	local rockSkirts = bases * Theme.world.skirtPerBase
	assert(blocks + hedges + props + rockSkirts <= b.maxAddedParts, "World: terrain detail adds under 150 parts")

	bases += alongCount(LOOK.hubStartX, 0, LOOK.tree.step)
	for i = 1, configuredZones() do
		local startX, endX = zoneRange(i)
		bases += alongCount(startX, endX, LOOK.tree.step)
	end
	-- lamps, hut, 2 portal pillars, 2 ruin pillars, then each zone's sign posts and gate
	bases += #LOOK.hub.lampX + 5
	bases += 2 + #Theme.world.hubDecor.skirts -- arch posts and prop clusters
	for i = 1, configuredZones() do
		local depth = Economy.zones[i].depth
		bases += math.floor((depth[2] - depth[1]) / 25)
	end
	assert(bases * Theme.world.skirtPerBase <= Theme.world.skirtBudget, "World: skirt parts stay within budget")

	local a, decor, sky = Theme.world.hubArch, Theme.world.hubDecor, Theme.world.islands
	assert(a.z <= -4, "World: the entrance arch stays in the back plane")
	for _, item in decor.items do
		assert(DECOR[item[1]], "World: unknown hub prop " .. item[1])
		assert(item[2] > LOOK.hubStartX - 2 and item[2] < 0 and item[3] <= -4, "World: hub props stay behind the lane")
	end
	assert(#sky.list >= 2 and #sky.list <= 3, "World: 2-3 floating islands")
	assert(sky.z < b.z[3] - 4 * b.zStagger - Theme.world.backdropDome.depth, "World: islands sit behind the backdrop")
	assert(wrap(10, 100) == 10 and wrap(60, 100) == -40 and wrap(-60, 100) == 40, "World: island wrap")
	assert(decorCount <= decor.budget, "World: hub decor stays within budget")

	from, to, t = blendAt(700)
	assert(from == "deep" and to == "deep" and t == 0, "World: Deep Marsh has its own palette past 150 m")
	assert(retints(500) and retints(700) and not retints(200), "World: meshes keep their textures only up to zone 1")
	for _, key in { "hub", 1, 2, "deep" } do
		assert(Zones[key].scenery.mote, "World: every zone tints its motes: " .. tostring(key))
	end

	local sink = Theme.world.sinkStuds
	assert(sink >= 0.5 and sink <= 1, "World: sink depth is 0.5 to 1 stud")
	for _, size in LOOK.prop.rock.size do
		local depth = size * 0.5 - math.min(size * 0.35, size * 0.5 - sink)
		assert(depth >= 0.5 and depth <= 1, "World: rocks sit 0.5 to 1 stud into the ground")
	end
	assert(Theme.world.hut.doorHeight >= 7, "World: doorways are at least 7 studs")
	assert(Theme.world.peakBlend <= Theme.world.depthBlend[1], "World: peaks must not fade more than the backdrop behind")

	-- Built world, when there is one: only the lamp cores and invisible or haze parts may be smooth.
	local map = Workspace:FindFirstChild("Map")
	local folder = builtFolder or (map and map:FindFirstChild("WorldDressing"))
	if folder then
		local smoothAllowed = { LanternCore = true, MistCard = true, Motes = true, Mist = true }
		for _, d in folder:GetDescendants() do
			if d:IsA("BasePart") and not smoothAllowed[d.Name] then
				local m = d.Material
				assert(
					m ~= Enum.Material.SmoothPlastic and m ~= Enum.Material.Plastic and m ~= Enum.Material.Neon,
					"World: organic part is not matte: " .. d:GetFullName()
				)
			end
		end
	end
end

return World
