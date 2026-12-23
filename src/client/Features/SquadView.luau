-- The Ultimate button and Ultimate effects (GDD 12, 17); the lead hero is the player's own character (HeroMorph).
-- Visual only: every number that matters stays on the server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Economy = require(Config:WaitForChild("Economy"))
local Heroes = require(Config:WaitForChild("Heroes"))
local Strings = require(Config:WaitForChild("Strings"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Client = script.Parent.Parent
local HeroRig = require(Client:WaitForChild("HeroRig"))
local Input = require(Client:WaitForChild("Input"))
local CombatFx = require(Client:WaitForChild("Features"):WaitForChild("CombatFx"))
local HeroSwingVfx = require(Client:WaitForChild("Features"):WaitForChild("HeroSwingVfx"))
local Theme = require(Client:WaitForChild("Theme"))

local FX = Theme.fx.hero

local TOKENS = {
	buttonPx = 72,
	smallScreenPx = 500, -- Roblox's TouchGui uses a smaller Jump button up to this short side
	buttonPosSmall = UDim2.new(1, -110, 1, -20),
	buttonPosLarge = UDim2.new(1, -190, 1, -90),
}

local STUDS_PER_M = Economy.units.studs_per_m

local SquadView = {}

local localPlayer = Players.LocalPlayer
local state = nil
local folder = nil
local button, fill, label

local function othersHidden()
	local settings = state.Settings
	return settings ~= nil and (settings.hideOtherHeroes == true or settings.lowGfx == true)
end

local function heroIdByUid(uid)
	for _, owned in state.Heroes or {} do
		if owned.uid == uid then
			return owned.heroId
		end
	end
	return nil
end

local function rootOf(player)
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

local function cast(player)
	local hero = Heroes[player:GetAttribute("LeadHeroId") or ""]
	local root = rootOf(player)
	if not hero or not root or (player ~= localPlayer and (othersHidden() or root.Position.X > 0)) then
		return
	end
	local template = Economy.ultimate.templates[hero.template]
	local life = template.seconds or FX.ultSweepS
	local reach = (template.range_m or (template.move_m and Formulas.ultimateMove(hero.id)) or 0) * STUDS_PER_M
	if player == localPlayer then
		CombatFx.ultimate(root.Position, Color3.fromHex(hero.vfx.primary))
	end
	local function play(kit, spec)
		spec.dir = 1 -- the Ultimate runs toward +X, away from the hub
		spec.origin = root.Position
		spec.life = life
		spec.primary = hero.vfx.primary
		spec.accent = hero.vfx.accent
		HeroSwingVfx.play(kit, spec)
	end
	if hero.template == "dash" then
		play("cone", { studs = FX.ultStreakThickStuds, reach = reach, streak = true })
	elseif hero.template == "field" then
		play("dome", { follow = root, hold = FX.ultFieldHoldFrac, studs = FX.ultFieldDomeStuds })
		play("helix", { follow = root, hold = FX.ultFieldHoldFrac, studs = FX.ultFieldHelixStuds, spin = FX.spinRadPerS * life })
	else -- slash and projectile
		play("cross", { studs = FX.ultSlashStuds, reach = reach })
		play("crescent", { studs = FX.ultWaveStuds, reach = reach })
	end
end

local function buildButton()
	local gui = Instance.new("ScreenGui")
	gui.Name = "UltimateHud"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets

	button = Instance.new("TextButton")
	button.Name = "Ultimate"
	button.AnchorPoint = Vector2.new(1, 1)
	button.Size = UDim2.fromOffset(TOKENS.buttonPx, TOKENS.buttonPx)
	button.BackgroundColor3 = Theme.colors.panel
	button.AutoButtonColor = false
	button.Text = ""
	button.Visible = false
	button.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = button
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = Theme.sizes.strokePx
	stroke.Color = Theme.colors.stroke
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = button

	fill = Instance.new("Frame")
	fill.BackgroundColor3 = Theme.colors.buy
	fill.AnchorPoint = Vector2.new(0, 1)
	fill.Position = UDim2.fromScale(0, 1)
	fill.Parent = button
	corner:Clone().Parent = fill

	label = Instance.new("TextLabel")
	label.AutoLocalize = false -- charge percent
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.ZIndex = 2
	label.Font = Theme.fonts.title
	label.TextSize = Theme.sizes.bodyTextPx
	label.TextColor3 = Theme.colors.text
	label.TextStrokeTransparency = 0
	label.TextWrapped = true
	label.Parent = button

	gui.Parent = localPlayer:WaitForChild("PlayerGui")
	Input.bindTouchButton("Skill", button) -- Input fires the Ultimate remote on Skill
end

local lastButtonCharge, lastButtonUid = nil, nil
local function updateButton()
	local uid = state.Squad and state.Squad[1]
	local root = rootOf(localPlayer)
	button.Visible = uid ~= nil and root ~= nil and root.Position.X > 0
	if not button.Visible then
		return
	end
	local camera = Workspace.CurrentCamera
	local small = camera and math.min(camera.ViewportSize.X, camera.ViewportSize.Y) <= TOKENS.smallScreenPx
	button.Position = if small then TOKENS.buttonPosSmall else TOKENS.buttonPosLarge
	local charge = math.clamp(state.UltimateCharge or 0, 0, 1)
	if charge == lastButtonCharge and uid == lastButtonUid then
		return -- charge only changes on kills; skip the per-frame writes
	end
	lastButtonCharge, lastButtonUid = charge, uid
	-- The fill is a rounded Frame; below a few percent it would draw as a sliver outside the circle.
	fill.Size = UDim2.fromScale(1, charge)
	fill.Visible = charge > 0.1
	label.Text = if charge >= 1
		then Strings.ultimates[heroIdByUid(uid)] or "Ultimate"
		else ("%d%%"):format(math.floor(charge * 100))
end

local function watch(player)
	player:GetAttributeChangedSignal("UltimateCastAt"):Connect(function()
		cast(player)
	end)
end

function SquadView.start(clientState)
	state = clientState
	folder = Instance.new("Folder")
	folder.Name = "Squad"
	if RunService:IsStudio() then
		task.spawn(HeroRig.selfTest) -- still the fallback hero model; a failure logs an error only
	end
	folder.Parent = Workspace
	buildButton()

	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end

	RunService.Heartbeat:Connect(function()
		updateButton()
	end)
end

return SquadView
