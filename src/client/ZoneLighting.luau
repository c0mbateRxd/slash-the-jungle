-- Client X-driven zone lighting with zero-hitch tweening (GDD 16 M2).
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Economy = require(Config:WaitForChild("Economy"))
local Zones = require(Config:WaitForChild("Zones"))
local Theme = require(script.Parent:WaitForChild("Theme"))
local ClientState = require(script.Parent:WaitForChild("ClientState"))
local UserInputService = game:GetService("UserInputService")

local STUDS_PER_M = Economy.units.studs_per_m
local worldTheme = Theme.world
local POLL_S = worldTheme.zonePollS
local TWEEN_S = worldTheme.zoneTweenS

local ZoneLighting = {}

local started = false
local currentZoneKey = nil
local activeTweens = {}
local effects = {}

local function ensureEffect(className, parent)
	parent = parent or Lighting
	local existing = parent:FindFirstChildOfClass(className)
	if existing then
		return existing
	end
	local created = Instance.new(className)
	created.Parent = parent
	return created
end

local function zoneKeyForX(x)
	if x <= 0 then
		return "hub"
	end
	local zoneCount = #Economy.zones
	for i = 1, zoneCount do
		if x <= Economy.zones[i].depth[2] * STUDS_PER_M and Zones[i] then
			if i == 2 and x >= Zones.deep.fromM * STUDS_PER_M then
				return "deep"
			end
			return i
		end
	end
	return if zoneCount == 2 then "deep" else zoneCount
end

local function cancelTweens()
	for _, tween in ipairs(activeTweens) do
		tween:Cancel()
	end
	table.clear(activeTweens)
end

local function zonePalette(zoneKey)
	local cfg = Zones[zoneKey]
	return cfg and cfg.lighting
end

-- Target properties per instance for one palette.
local function goalsFor(pal)
	return {
		[Lighting] = {
			Ambient = Color3.fromHex(pal.ambient),
			OutdoorAmbient = Color3.fromHex(pal.outdoorAmbient),
			ClockTime = pal.clockTime,
		},
		[effects.atmosphere] = {
			Color = Color3.fromHex(pal.atmoColor),
			Decay = Color3.fromHex(pal.atmoDecay),
			Density = pal.atmoDensity,
			Haze = pal.haze,
			Glare = pal.glare,
		},
		[effects.colorCorrection] = {
			TintColor = Color3.fromHex(pal.tintColor),
			Saturation = pal.saturation,
			Contrast = pal.contrast,
		},
		[effects.bloom] = { Intensity = pal.bloomIntensity },
		[effects.sunRays] = { Intensity = pal.sunRays },
		[effects.clouds] = { Color = Color3.fromHex(pal.cloudColor), Cover = pal.cloudCover },
	}
end

local function applyImmediate(zoneKey)
	local pal = zonePalette(zoneKey)
	if not pal then
		return
	end
	for instance, goals in goalsFor(pal) do
		for property, value in goals do
			instance[property] = value
		end
	end
end

local function tweenToZone(zoneKey)
	local pal = zonePalette(zoneKey)
	if not pal then
		return
	end
	cancelTweens()
	local info = TweenInfo.new(TWEEN_S, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	for instance, goals in goalsFor(pal) do
		local tween = TweenService:Create(instance, info, goals)
		table.insert(activeTweens, tween)
		tween:Play()
	end
end

-- Low graphics (GDD 15 rule 6): no shadows, bloom or sun rays. "auto" means low on touch devices.
local lowApplied = nil
function ZoneLighting.isLow(lowGfx, preferredInput)
	if lowGfx == true or lowGfx == false then
		return lowGfx
	end
	return preferredInput == Enum.PreferredInput.Touch
end

local function applyQuality()
	local state = ClientState.get()
	local settings = state and state.Settings
	local low = ZoneLighting.isLow(settings and settings.lowGfx, UserInputService.PreferredInput)
	if low == lowApplied then
		return
	end
	lowApplied = low
	Lighting.GlobalShadows = not low and worldTheme.lighting.globalShadows
	effects.bloom.Enabled = not low
	effects.sunRays.Enabled = not low
end

function ZoneLighting.start()
	if started then
		return
	end
	started = true

	local lightCfg = worldTheme.lighting
	Lighting.GeographicLatitude = Zones.sunLatitude
	Lighting.Brightness = lightCfg.brightness
	Lighting.GlobalShadows = lightCfg.globalShadows
	Lighting.EnvironmentDiffuseScale = lightCfg.environmentDiffuseScale
	Lighting.EnvironmentSpecularScale = lightCfg.environmentSpecularScale

	effects.atmosphere = ensureEffect("Atmosphere")
	effects.atmosphere.StartDistance = worldTheme.atmoStartStuds
	effects.atmosphere.Offset = lightCfg.atmoOffset

	effects.colorCorrection = ensureEffect("ColorCorrectionEffect")
	effects.colorCorrection.Brightness = worldTheme.ccBase.brightness

	effects.bloom = ensureEffect("BloomEffect")
	effects.bloom.Threshold = worldTheme.bloom.threshold
	effects.bloom.Size = worldTheme.bloom.size

	effects.sunRays = ensureEffect("SunRaysEffect")
	effects.sunRays.Spread = worldTheme.sunRaysSpread
	for _, child in Lighting:GetChildren() do
		if child:IsA("DepthOfFieldEffect") then
			child.Enabled = false -- no blur during gameplay
		end
	end
	ensureEffect("Sky")
	effects.clouds = ensureEffect("Clouds", Workspace.Terrain)

	currentZoneKey = "hub"
	applyImmediate(currentZoneKey)
	applyQuality()

	task.spawn(function()
		while started do
			task.wait(POLL_S)
			applyQuality()
			local player = Players.LocalPlayer
			local character = player and player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root then
				local nextKey = zoneKeyForX(root.Position.X)
				if nextKey ~= currentZoneKey then
					currentZoneKey = nextKey
					tweenToZone(nextKey)
				end
			end
		end
	end)
end

function ZoneLighting.selfTest()
	assert(ZoneLighting.isLow("auto", Enum.PreferredInput.Touch), "ZoneLighting.selfTest: auto is low on touch")
	assert(not ZoneLighting.isLow("auto", Enum.PreferredInput.KeyboardAndMouse), "ZoneLighting.selfTest: auto is full on PC")
	assert(ZoneLighting.isLow(true, Enum.PreferredInput.KeyboardAndMouse), "ZoneLighting.selfTest: on means low")
	assert(POLL_S == 0.2 and TWEEN_S == 1.5, "ZoneLighting: expected 0.2s poll and 1.5s tween")
	assert(worldTheme.atmoStartStuds == 30, "ZoneLighting: expected atmoStartStuds 30")
	assert(zoneKeyForX(-20) == "hub", "ZoneLighting: negative X is hub")
	assert(zoneKeyForX(0) == "hub", "ZoneLighting: X = 0 is hub")
	assert(zoneKeyForX(1) == 1, "ZoneLighting: X > 0 is zone 1")
	assert(zoneKeyForX(400) == 1, "ZoneLighting: X = 400 is zone 1")
	assert(zoneKeyForX(401) == 2, "ZoneLighting: X = 401 is zone 2")
	assert(zoneKeyForX(599) == 2, "ZoneLighting: X = 599 is zone 2")
	assert(zoneKeyForX(601) == "deep", "ZoneLighting: X = 601 is Deep Marsh")
	assert(zoneKeyForX(9999) == "deep", "ZoneLighting: far X stays in Deep Marsh")

	for _, key in ipairs({ "hub", 1, 2, "deep" }) do
		local pal = zonePalette(key)
		assert(pal ~= nil, "ZoneLighting: missing lighting palette for " .. tostring(key))
		assert(pal.saturation >= 0 and pal.saturation <= 0.1, "ZoneLighting: saturation out of range")
		assert(pal.sunRays >= 0.08 and pal.sunRays <= 0.15, "ZoneLighting: sun rays out of range")
		assert(pal.clockTime >= 15.5 and pal.clockTime <= 16.5, "ZoneLighting: sun is not late afternoon")
		assert(
			type(pal.ambient) == "string"
				and type(pal.outdoorAmbient) == "string"
				and type(pal.tintColor) == "string"
				and type(pal.atmoColor) == "string"
				and type(pal.atmoDecay) == "string"
				and type(pal.atmoDensity) == "number",
			"ZoneLighting: invalid lighting fields for " .. tostring(key)
		)
		assert(pal.atmoDensity >= 0.25 and pal.atmoDensity <= 0.36, "ZoneLighting: density out of range")
	end
end

return ZoneLighting
