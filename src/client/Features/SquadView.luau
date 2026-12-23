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
local Pools = require(Client:WaitForChild("Pools"))
local Theme = require(Client:WaitForChild("Theme"))

local TOKENS = {
	buttonPx = 72,
	smallScreenPx = 500, -- Roblox's TouchGui uses a smaller Jump button up to this short side
	buttonPosSmall = UDim2.new(1, -110, 1, -20),
	buttonPosLarge = UDim2.new(1, -190, 1, -90),
	effectPoolSize = 12,
	sweepS = 0.35,
	slashSize = Vector3.new(0.6, 7, 4),
	slashTiltRad = math.rad(-25),
	projectileSize = Vector3.new(2.5, 2.5, 2.5),
	dashHeight = 1.5,
	dashDepth = 1,
	dashMinLength = 0.1,
	fieldSize = Vector3.new(10, 10, 10),
	fieldTransparency = 0.75,
}

local V = Vector3.new

local STUDS_PER_M = Economy.units.studs_per_m

local SquadView = {}

local localPlayer = Players.LocalPlayer
local state = nil
local folder = nil
local effectPool = nil
local effects = {}
local button, fill, label

local function newPart(model, name, size)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Massless = true
	p.Material = Enum.Material.SmoothPlastic
	p.Parent = model
	return p
end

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

local function createEffect()
	local part = newPart(folder, "UltimateEffect", V(1, 1, 1))
	part.Anchored = true
	part.Material = Enum.Material.Neon
	return { part = part }
end

local function cast(player)
	local hero = Heroes[player:GetAttribute("LeadHeroId") or ""]
	local root = rootOf(player)
	if not hero or not root or (player ~= localPlayer and (othersHidden() or root.Position.X > 0)) then
		return
	end
	local effect = effectPool.acquire()
	if not effect then
		return
	end
	local template = Economy.ultimate.templates[hero.template]
	effect.template = hero.template
	effect.player = player
	effect.origin = root.Position
	effect.age = 0
	effect.life = template.seconds or TOKENS.sweepS
	local reach = template.range_m or (template.move_m and Formulas.ultimateMove(hero.id)) or 0
	effect.reach = reach * STUDS_PER_M
	effect.part.Shape = if hero.template == "slash" or hero.template == "dash"
		then Enum.PartType.Block
		else Enum.PartType.Ball
	effect.part.Color = Color3.fromHex(hero.palette.accent)
	effects[#effects + 1] = effect
end

local function updateEffects(dt)
	for i = #effects, 1, -1 do
		local e = effects[i]
		e.age += dt
		local t = e.age / e.life
		if t >= 1 then
			effects[i] = effects[#effects]
			effects[#effects] = nil
			effectPool.release(e)
			continue
		end
		local part = e.part
		part.Transparency = t
		if e.template == "slash" then
			part.Size = TOKENS.slashSize
			part.CFrame = CFrame.new(e.origin + V(e.reach * t, 0, 0)) * CFrame.Angles(0, 0, TOKENS.slashTiltRad)
		elseif e.template == "projectile" then
			part.Size = TOKENS.projectileSize
			part.CFrame = CFrame.new(e.origin + V(e.reach * t, 0, 0))
		elseif e.template == "dash" then
			part.Size = V(math.max(TOKENS.dashMinLength, e.reach * t), TOKENS.dashHeight, TOKENS.dashDepth)
			part.CFrame = CFrame.new(e.origin + V(e.reach * t / 2, 0, 0))
		else
			local root = rootOf(e.player)
			part.Size = TOKENS.fieldSize
			part.Transparency = TOKENS.fieldTransparency
			part.CFrame = CFrame.new(if root then root.Position else e.origin)
		end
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
	effectPool = Pools.new(TOKENS.effectPoolSize, createEffect, function(e)
		e.part.CFrame = Pools.PARK_CF
	end)
	buildButton()

	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end

	RunService.Heartbeat:Connect(function(dt)
		updateEffects(dt)
		updateButton()
	end)
end

return SquadView
