-- Client world dressing: -z parallax silhouette backdrops, depth markers, hub dressing, and boss gates (GDD 16 M2).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Economy = require(Config:WaitForChild("Economy"))
local Zones = require(Config:WaitForChild("Zones"))
local Format = require(Shared:WaitForChild("Format"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local STUDS_PER_M = Economy.units.studs_per_m
local HUB_START_X = -60
local HUB_END_X = 0
local MARKER_Z = -7
local BACKDROP_BOTTOM_Y = -12
local BACKDROP_EXTEND_STUDS = 160
local BACKDROP_SEED = 16022026
local LANDMARK_DEEP_MARSH_M = 150
local PART_BUDGET = 100

local World = {}

local builtFolder = nil

local function makePart(parent, name, size, cframe, color, material)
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
	part.Size = size
	part.CFrame = cframe
	part.Parent = parent
	return part
end

local function signLabel(meters)
	local base = Format.short(meters) .. "m"
	if meters == LANDMARK_DEEP_MARSH_M then
		return base .. "\nDeep Marsh"
	end
	return base
end

-- Each call (hub, zone 1, zone 2...) sits a little further back so overlapping neighbours never share a front face (z-fighting).
local backdropCallIndex = 0

local function buildBackdropLayers(parent, tag, startX, endX, colors, extendLeft, extendRight, blockCounts, rng)
	local zStagger = backdropCallIndex * Theme.world.backdropZStagger
	backdropCallIndex += 1
	local zList = Theme.world.backdropZ
	local topRanges = Theme.world.backdropTops
	local bgNear = Color3.fromHex(colors.bg1)
	local bgFar = Color3.fromHex(colors.bg2)
	local layerCount = #zList
	local count = 0

	for i, zPos in ipairs(zList) do
		local t = if layerCount > 1 then (i - 1) / (layerCount - 1) else 0
		local frac = i / layerCount
		local x0 = startX - extendLeft * frac
		local x1 = endX + extendRight * frac
		local span = x1 - x0
		local color = bgNear:Lerp(bgFar, t)
		local range = topRanges[i]
		local minTop, maxTop = range[1], range[2]
		local midTop = (minTop + maxTop) * 0.5
		local blockCount = blockCounts[i]

		local weights = table.create(blockCount)
		local totalW = 0
		for k = 1, blockCount do
			local w = rng:NextNumber(0.6, 1.4)
			weights[k] = w
			totalW += w
		end

		local cursorX = x0
		for k = 1, blockCount do
			local blockW = if k == blockCount then (x1 - cursorX) else span * (weights[k] / totalW)
			local topY = if k % 2 == 1 then rng:NextNumber(minTop, midTop) else rng:NextNumber(midTop, maxTop)
			local height = topY - BACKDROP_BOTTOM_Y
			local centerY = (topY + BACKDROP_BOTTOM_Y) * 0.5
			makePart(
				parent,
				("%s_Backdrop_%d_%d"):format(tag, i, k),
				Vector3.new(blockW, height, 1),
				CFrame.new(cursorX + blockW * 0.5, centerY, zPos - zStagger),
				color
			)
			cursorX += blockW
			count += 1
		end
	end
	return count
end

local function buildDepthSign(parent, meters, xPos, boardColor)
	local sign = makePart(
		parent,
		("Sign_%dm"):format(meters),
		Vector3.new(5, 3.5, 0.6),
		CFrame.new(xPos, 5, MARKER_Z),
		boardColor
	)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "DepthGui"
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(256, 160)
	gui.Parent = sign

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Theme.fonts.title
	label.Text = signLabel(meters)
	label.TextColor3 = Theme.colors.text
	label.TextScaled = true
	label.Parent = gui
	return 1
end

local function buildBossGate(parent, zoneIndex, gateX, frameColor, accentColor)
	local prefix = ("BossGate_%d"):format(zoneIndex)
	makePart(parent, prefix .. "_LeftPillar", Vector3.new(2.5, 22, 1.5), CFrame.new(gateX, 11, -7.5), frameColor)
	makePart(parent, prefix .. "_LeftCap", Vector3.new(3, 2, 2), CFrame.new(gateX, 23, -7.5), frameColor)
	makePart(parent, prefix .. "_Lintel", Vector3.new(2.5, 4, 10), CFrame.new(gateX, 24, -3.5), frameColor)
	makePart(
		parent,
		prefix .. "_Accent",
		Vector3.new(0.4, 1.2, 9),
		CFrame.new(gateX + 1.3, 22.5, -3.5),
		accentColor,
		Enum.Material.Neon
	)
	return 4
end

local function buildHubDressing(parent, mapFolder, rng)
	local hubCfg = Zones.hub
	local zone1Cfg = Zones[1]
	local count = 0

	if mapFolder then
		local backWall = mapFolder:FindFirstChild("HubBackWall")
		if backWall and backWall:IsA("BasePart") then
			backWall.Transparency = 0
			backWall.Material = Enum.Material.SmoothPlastic
			backWall.Color = Color3.fromHex(hubCfg.colors.skirt)
		end
	end

	count += buildBackdropLayers(
		parent,
		"Hub",
		HUB_START_X,
		HUB_END_X,
		hubCfg.colors,
		BACKDROP_EXTEND_STUDS,
		0,
		Theme.world.backdropBlocks.hub,
		rng
	)

	makePart(
		parent,
		"DojoMat",
		Vector3.new(12, 0.2, 8),
		CFrame.new(-32, 0.1, -3),
		Color3.fromHex(hubCfg.colors.vines)
	)
	count += 1

	-- Hub threshold archway at x = 0. Side camera sits at +z: no pillar at z > 0 (it would block the view).
	local archColor = Color3.fromHex(hubCfg.colors.vines)
	local thresholdColor = Color3.fromHex(if zone1Cfg then zone1Cfg.colors.accent else hubCfg.colors.accent)
	makePart(parent, "HubArch_Left", Vector3.new(1.5, 22, 1.5), CFrame.new(0, 11, -7.5), archColor)
	makePart(parent, "HubArch_Top", Vector3.new(1.5, 2, 10), CFrame.new(0, 23, -3.5), thresholdColor, Enum.Material.Neon)
	count += 2

	return count
end

function World.start()
	if builtFolder and builtFolder.Parent then
		return builtFolder
	end

	local mapFolder = Workspace:FindFirstChild("Map")
	local parentContainer = mapFolder or Workspace

	local folder = Instance.new("Folder")
	folder.Name = "WorldDressing"
	folder.Parent = parentContainer

	local rng = Random.new(BACKDROP_SEED)
	local partCount = buildHubDressing(folder, mapFolder, rng)
	local zoneCount = #Economy.zones

	for i, zoneEcon in ipairs(Economy.zones) do
		local zoneCfg = Zones[i]
		if zoneCfg then
			local startM = zoneEcon.depth[1]
			local endM = zoneEcon.depth[2]
			local startX = startM * STUDS_PER_M
			local endX = endM * STUDS_PER_M
			local extendRight = if i == zoneCount then BACKDROP_EXTEND_STUDS else 0

			partCount += buildBackdropLayers(
				folder,
				"Zone" .. i,
				startX,
				endX,
				zoneCfg.colors,
				0,
				extendRight,
				Theme.world.backdropBlocks.zone,
				rng
			)

			local postColor = Color3.fromHex(zoneCfg.colors.ground)
			for m = startM + 10, endM, 10 do
				if m % 50 ~= 0 then
					makePart(
						folder,
						("Post_%dm"):format(m),
						Vector3.new(0.6, 3.5, 0.6),
						CFrame.new(m * STUDS_PER_M, 1.75, MARKER_Z),
						postColor
					)
					partCount += 1
				end
			end

			local signColor = Color3.fromHex(zoneCfg.colors.skirt)
			for m = startM + 25, endM, 25 do
				partCount += buildDepthSign(folder, m, m * STUDS_PER_M, signColor)
			end

			local nextCfg = Zones[i + 1]
			local gateAccent = Color3.fromHex(if nextCfg then nextCfg.colors.accent else zoneCfg.colors.accent)
			partCount += buildBossGate(folder, i, endX, Color3.fromHex(zoneCfg.colors.skirt), gateAccent)
		end
	end

	assert(partCount <= PART_BUDGET, ("World dressing part budget exceeded: %d > %d"):format(partCount, PART_BUDGET))
	builtFolder = folder
	return folder
end

function World.selfTest()
	assert(#Theme.world.backdropZ >= 2 and #Theme.world.backdropZ <= 3, "World: expected 2-3 backdropZ layers")
	assert(#Theme.world.backdropTops == #Theme.world.backdropZ, "World: backdropTops length mismatch")
	assert(#Theme.world.backdropBlocks.hub == #Theme.world.backdropZ, "World: hub backdropBlocks length mismatch")
	assert(#Theme.world.backdropBlocks.zone == #Theme.world.backdropZ, "World: zone backdropBlocks length mismatch")
	assert(signLabel(25) == "25m", "World: expected 25m sign label")
	assert(signLabel(150) == "150m\nDeep Marsh", "World: expected 150m Deep Marsh landmark")
	assert(#Economy.zones >= 2, "World: expected at least 2 zones")
	assert(Economy.zones[1].depth[2] * STUDS_PER_M == 400, "World: zone 1 gate at 400 studs")
	assert(Economy.zones[2].depth[2] * STUDS_PER_M == 800, "World: zone 2 gate at 800 studs")
end

return World
