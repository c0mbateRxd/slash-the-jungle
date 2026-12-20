-- Client X-driven zone lighting with zero-hitch tweening (GDD 16 M2).
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Economy = require(Config:WaitForChild("Economy"))
local Zones = require(Config:WaitForChild("Zones"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local STUDS_PER_M = Economy.units.studs_per_m
local worldTheme = Theme.world
local POLL_S = worldTheme.zonePollS
local TWEEN_S = worldTheme.zoneTweenS

local ZoneLighting = {}

local started = false
local currentZoneKey = nil
local activeTweens = {}
local atmosphere = nil
local colorCorrection = nil

local function ensureEffect(className)
	local existing = Lighting:FindFirstChildOfClass(className)
	if existing then
		return existing
	end
	local created = Instance.new(className)
	created.Parent = Lighting
	return created
end

local function zoneKeyForX(x)
	if x <= 0 then
		return "hub"
	end
	local zoneCount = #Economy.zones
	for i = 1, zoneCount do
		if x <= Economy.zones[i].depth[2] * STUDS_PER_M and Zones[i] then
			return i
		end
	end
	return zoneCount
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

local function applyImmediate(zoneKey)
	local pal = zonePalette(zoneKey)
	if not pal then
		return
	end
	Lighting.Ambient = Color3.fromHex(pal.ambient)
	Lighting.OutdoorAmbient = Color3.fromHex(pal.outdoorAmbient)
	colorCorrection.TintColor = Color3.fromHex(pal.tintColor)
	atmosphere.Color = Color3.fromHex(pal.atmoColor)
	atmosphere.Decay = Color3.fromHex(pal.atmoDecay)
	atmosphere.Density = pal.atmoDensity
end

local function tweenToZone(zoneKey)
	local pal = zonePalette(zoneKey)
	if not pal then
		return
	end
	cancelTweens()
	local info = TweenInfo.new(TWEEN_S, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local t1 = TweenService:Create(Lighting, info, {
		Ambient = Color3.fromHex(pal.ambient),
		OutdoorAmbient = Color3.fromHex(pal.outdoorAmbient),
	})
	local t2 = TweenService:Create(colorCorrection, info, {
		TintColor = Color3.fromHex(pal.tintColor),
	})
	local t3 = TweenService:Create(atmosphere, info, {
		Color = Color3.fromHex(pal.atmoColor),
		Decay = Color3.fromHex(pal.atmoDecay),
		Density = pal.atmoDensity,
	})
	table.insert(activeTweens, t1)
	table.insert(activeTweens, t2)
	table.insert(activeTweens, t3)
	t1:Play()
	t2:Play()
	t3:Play()
end

function ZoneLighting.start()
	if started then
		return
	end
	started = true

	local lightCfg = worldTheme.lighting
	Lighting.ClockTime = lightCfg.clockTime
	Lighting.Brightness = lightCfg.brightness
	Lighting.GlobalShadows = lightCfg.globalShadows
	Lighting.EnvironmentDiffuseScale = lightCfg.environmentDiffuseScale
	Lighting.EnvironmentSpecularScale = lightCfg.environmentSpecularScale

	atmosphere = ensureEffect("Atmosphere")
	atmosphere.StartDistance = worldTheme.atmoStartStuds
	atmosphere.Offset = lightCfg.atmoOffset
	atmosphere.Haze = lightCfg.atmoHaze

	colorCorrection = ensureEffect("ColorCorrectionEffect")
	colorCorrection.Saturation = worldTheme.ccBase.saturation
	colorCorrection.Contrast = worldTheme.ccBase.contrast
	colorCorrection.Brightness = worldTheme.ccBase.brightness

	local bloom = ensureEffect("BloomEffect")
	bloom.Threshold = worldTheme.bloom.threshold
	bloom.Intensity = worldTheme.bloom.intensity
	bloom.Size = worldTheme.bloom.size

	currentZoneKey = "hub"
	applyImmediate(currentZoneKey)

	task.spawn(function()
		while started do
			task.wait(POLL_S)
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
	assert(POLL_S == 0.2 and TWEEN_S == 0.6, "ZoneLighting: expected 0.2s poll and 0.6s tween")
	assert(worldTheme.atmoStartStuds == 30, "ZoneLighting: expected atmoStartStuds 30")
	assert(zoneKeyForX(-20) == "hub", "ZoneLighting: negative X is hub")
	assert(zoneKeyForX(0) == "hub", "ZoneLighting: X = 0 is hub")
	assert(zoneKeyForX(1) == 1, "ZoneLighting: X > 0 is zone 1")
	assert(zoneKeyForX(400) == 1, "ZoneLighting: X = 400 is zone 1")
	assert(zoneKeyForX(401) == 2, "ZoneLighting: X = 401 is zone 2")
	assert(zoneKeyForX(800) == 2, "ZoneLighting: X = 800 is zone 2")
	assert(zoneKeyForX(9999) == #Economy.zones, "ZoneLighting: far X clamps to last zone")

	for _, key in ipairs({ "hub", 1, 2 }) do
		local pal = zonePalette(key)
		assert(pal ~= nil, "ZoneLighting: missing lighting palette for " .. tostring(key))
		assert(
			type(pal.ambient) == "string"
				and type(pal.outdoorAmbient) == "string"
				and type(pal.tintColor) == "string"
				and type(pal.atmoColor) == "string"
				and type(pal.atmoDecay) == "string"
				and type(pal.atmoDensity) == "number",
			"ZoneLighting: invalid lighting fields for " .. tostring(key)
		)
	end
end

return ZoneLighting
