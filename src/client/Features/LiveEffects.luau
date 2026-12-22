-- Flagged live-ops visuals (GDD 08): Blood Bloom red sky and the darkness overlay deep in the lane.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Economy = require(Config:WaitForChild("Economy"))
local Zones = require(Config:WaitForChild("Zones"))

local TOKENS = {
	bloomTint = Color3.fromHex("#FF7A70"),
	bloomSaturation = 0.15,
	maskHoleFrac = 0.25, -- cut-out diameter / image width of the darknessMaskId art
}

local LEGENDARY = 3 -- index into Economy.odds
local DARK_ZONE = 3 -- darkness starts where this zone does (200 m)
local DARK_FROM_STUDS = (DARK_ZONE - 1) * Economy.zone_length_m * Economy.units.studs_per_m

local LiveEffects = {}

local function isEnabled(state, feature)
	return table.find(state.enabledFeatures or {}, feature) ~= nil
end

local function isBloom(now)
	return now % Economy.blood_bloom.interval_s < Economy.blood_bloom.duration_s
end

local function lightRadius(state, heroes)
	local bright = 0
	for _, uid in state.Squad or {} do
		for _, owned in state.Heroes or {} do
			local row = owned.uid == uid and heroes[owned.heroId]
			if row and row.rarity >= LEGENDARY then
				bright += 1
			end
		end
	end
	return Economy.darkness.base_radius_studs + bright * Economy.darkness.per_legendary_plus_hero_studs
end

function LiveEffects.start(state)
	local heroesModule = Config:FindFirstChild("Heroes")
	local heroes = if heroesModule then require(heroesModule) else {}
	local player = Players.LocalPlayer

	local gui = Instance.new("ScreenGui")
	gui.Name = "Darkness"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.DisplayOrder = -1 -- under the HUD
	gui.Enabled = false

	local mask = Instance.new("ImageLabel")
	mask.AnchorPoint = Vector2.new(0.5, 0.5)
	mask.BackgroundTransparency = 1
	mask.Image = if Zones.darknessMaskId > 0 then "rbxassetid://" .. Zones.darknessMaskId else ""
	mask.Parent = gui
	gui.Parent = player:WaitForChild("PlayerGui")

	-- A second ColorCorrection stacks on ZoneLighting's, which keeps tweening its own.
	local bloomTint = Instance.new("ColorCorrectionEffect")
	bloomTint.Name = "BloodBloom"
	bloomTint.TintColor = TOKENS.bloomTint
	bloomTint.Saturation = TOKENS.bloomSaturation
	bloomTint.Enabled = false
	bloomTint.Parent = Lighting

	-- After the camera (Camera.Value + 1), so the hole does not lag behind it.
	RunService:BindToRenderStep("LiveEffects", Enum.RenderPriority.Camera.Value + 2, function()
		bloomTint.Enabled = isEnabled(state, "blood_bloom") and isBloom(workspace:GetServerTimeNow())

		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local camera = workspace.CurrentCamera
		gui.Enabled = root ~= nil
			and camera ~= nil
			and root.Position.X > DARK_FROM_STUDS
			and isEnabled(state, "darkness")
		if not gui.Enabled then
			return
		end
		local center = camera:WorldToViewportPoint(root.Position)
		local edge = camera:WorldToViewportPoint(root.Position + Vector3.new(lightRadius(state, heroes), 0, 0))
		local size = 2 * math.abs(edge.X - center.X) / TOKENS.maskHoleFrac
		mask.Position = UDim2.fromOffset(center.X, center.Y)
		mask.Size = UDim2.fromOffset(size, size)
	end)
end

return LiveEffects
