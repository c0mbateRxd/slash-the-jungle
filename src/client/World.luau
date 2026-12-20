-- Client world dressing: ground skirts, -z parallax backdrops, depth markers, hub dressing, and boss gates (GDD 16 M2).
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
local SKIRT_HEIGHT = 48
local SKIRT_Z = 2
local SKIRT_DEPTH = 16
local BACKDROP_EXTEND_STUDS = 160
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

local function buildBackdropLayers(parent, tag, startX, endX, colors, extendLeft, extendRight)
	local zList = Theme.world.backdropZ
	local bgNear = Color3.fromHex(colors.bg1)
	local bgFar = Color3.fromHex(colors.bg2)
	local layerCount = #zList
	local count = 0

	for i, zPos in ipairs(zList) do
		local t = if layerCount > 1 then (i - 1) / (layerCount - 1) else 0
		local frac = i / layerCount
		local x0 = startX - extendLeft * frac
		local x1 = endX + extendRight * frac
		local width = x1 - x0
		local height = 50 + 30 * i
		local color = bgNear:Lerp(bgFar, t)
		makePart(
			parent,
			("%s_Backdrop_%d"):format(tag, i),
			Vector3.new(width, height, 1),
			CFrame.new((x0 + x1) * 0.5, 10, zPos),
			color
		)
		count += 1
	end
	return count
end

local function buildSkirt(parent, tag, startX, endX, skirtHex)
	local width = endX - startX
	makePart(
		parent,
		tag .. "_Skirt",
		Vector3.new(width, SKIRT_HEIGHT, SKIRT_DEPTH),
		CFrame.new((startX + endX) * 0.5, -SKIRT_HEIGHT * 0.5, SKIRT_Z),
		Color3.fromHex(skirtHex)
	)
	return 1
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
	makePart(parent, prefix .. "_RightPillar", Vector3.new(2.5, 22, 1.5), CFrame.new(gateX, 11, 7.5), frameColor)
	makePart(parent, prefix .. "_LeftCap", Vector3.new(3, 2, 2), CFrame.new(gateX, 23, -7.5), frameColor)
	makePart(parent, prefix .. "_RightCap", Vector3.new(3, 2, 2), CFrame.new(gateX, 23, 7.5), frameColor)
	makePart(parent, prefix .. "_Lintel", Vector3.new(2.5, 4, 17), CFrame.new(gateX, 24, 0), frameColor)
	makePart(
		parent,
		prefix .. "_Accent",
		Vector3.new(0.4, 1.2, 15),
		CFrame.new(gateX + 1.3, 22.5, 0),
		accentColor,
		Enum.Material.Neon
	)
	return 6
end

local function buildHubDressing(parent, mapFolder)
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

	count += buildSkirt(parent, "Hub", HUB_START_X, HUB_END_X, hubCfg.colors.skirt)
	count += buildBackdropLayers(parent, "Hub", HUB_START_X, HUB_END_X, hubCfg.colors, BACKDROP_EXTEND_STUDS, 0)

	makePart(
		parent,
		"DojoMat",
		Vector3.new(12, 0.2, 8),
		CFrame.new(-32, 0.1, -3),
		Color3.fromHex(hubCfg.colors.vines)
	)
	makePart(
		parent,
		"BankPad",
		Vector3.new(8, 0.2, 12),
		CFrame.new(-4, 0.1, 0),
		Color3.fromHex(hubCfg.colors.accent)
	)
	count += 2

	-- Hub threshold archway at x = 0.
	local archColor = Color3.fromHex(hubCfg.colors.vines)
	local thresholdColor = Color3.fromHex(if zone1Cfg then zone1Cfg.colors.accent else hubCfg.colors.accent)
	makePart(parent, "HubArch_Left", Vector3.new(1.5, 22, 1.5), CFrame.new(0, 11, -7.5), archColor)
	makePart(parent, "HubArch_Right", Vector3.new(1.5, 22, 1.5), CFrame.new(0, 11, 7.5), archColor)
	makePart(parent, "HubArch_Top", Vector3.new(1.5, 2, 17), CFrame.new(0, 23, 0), thresholdColor, Enum.Material.Neon)
	count += 3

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

	local partCount = buildHubDressing(folder, mapFolder)
	local zoneCount = #Economy.zones

	for i, zoneEcon in ipairs(Economy.zones) do
		local zoneCfg = Zones[i]
		if zoneCfg then
			local startM = zoneEcon.depth[1]
			local endM = zoneEcon.depth[2]
			local startX = startM * STUDS_PER_M
			local endX = endM * STUDS_PER_M
			local extendRight = if i == zoneCount then BACKDROP_EXTEND_STUDS else 0

			partCount += buildSkirt(folder, "Zone" .. i, startX, endX, zoneCfg.colors.skirt)
			partCount += buildBackdropLayers(folder, "Zone" .. i, startX, endX, zoneCfg.colors, 0, extendRight)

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
	assert(signLabel(25) == "25m", "World: expected 25m sign label")
	assert(signLabel(150) == "150m\nDeep Marsh", "World: expected 150m Deep Marsh landmark")
	assert(#Economy.zones >= 2, "World: expected at least 2 zones")
	assert(Economy.zones[1].depth[2] * STUDS_PER_M == 400, "World: zone 1 gate at 400 studs")
	assert(Economy.zones[2].depth[2] * STUDS_PER_M == 800, "World: zone 2 gate at 800 studs")
end

return World
