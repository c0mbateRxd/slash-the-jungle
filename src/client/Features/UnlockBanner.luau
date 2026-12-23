-- Unlock banner: slides down from the top on a new zone, Blade Tier or hero (GDD 06, 12).
-- One Frame built once and reused; overlapping unlocks queue.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Formulas = require(Shared:WaitForChild("Formulas"))
local Heroes = require(Shared:WaitForChild("Config"):WaitForChild("Heroes"))
local Strings = require(Shared:WaitForChild("Config"):WaitForChild("Strings"))

local Client = script.Parent.Parent
local ClientState = require(Client:WaitForChild("ClientState"))
local Theme = require(Client:WaitForChild("Theme"))
local Style = require(Client:WaitForChild("Style"))
local HubMenu = require(script.Parent:WaitForChild("HubMenu"))

local LAYOUT = {
	heightPx = 52, -- >= minTouchPx 44; topPx + heightPx stays in the top 40% of a 338 px screen
	topPx = 8,
	widthScale = 0.5, -- a centred pill, not a full-width bar over the HUD
	maxWidthPx = 520,
	slideS = 0.25,
	holdS = 1.6,
	depthStep = 1, -- column index is depth + 1
	revealGui = "SummonReveal",
	revealGraceS = 0.4, -- the hero patch can land just before the reveal card opens
}

local UnlockBanner = {}
local HERO_PREFIX = Strings.new_hero:format("") -- matches the hero title to hold it back for the reveal

local queue = {}
local running = false
local banner, bannerLabel
local lastZone = 1
local lastTier = 1
local seenHeroes = {}

local function zoneAtDepth(depth)
	return Formulas.zoneAt(math.floor(math.max(0, depth or 0)) + LAYOUT.depthStep)
end

local function buildBanner()
	local gui = HubMenu.screenGui("UnlockBanner", 10)
	banner = Instance.new("Frame")
	banner.Name = "Banner"
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Position = UDim2.new(0.5, 0, 0, -LAYOUT.heightPx)
	banner.Size = UDim2.new(LAYOUT.widthScale, 0, 0, LAYOUT.heightPx)
	local cap = Instance.new("UISizeConstraint")
	cap.MaxSize = Vector2.new(LAYOUT.maxWidthPx, math.huge)
	cap.Parent = banner
	banner.Visible = false
	banner.ZIndex = 10
	banner.Parent = gui
	Style.card(banner, Theme.sizes.paddingPx)

	bannerLabel = Instance.new("TextLabel")
	bannerLabel.Name = "Label"
	bannerLabel.AutoLocalize = false -- zone, tier and hero names
	bannerLabel.BackgroundTransparency = 1
	bannerLabel.Size = UDim2.fromScale(1, 1)
	bannerLabel.Font = Theme.fonts.title
	bannerLabel.TextSize = Theme.sizes.titleTextPx
	bannerLabel.TextColor3 = Style.colors.text
	bannerLabel.TextXAlignment = Enum.TextXAlignment.Center
	bannerLabel.TextYAlignment = Enum.TextYAlignment.Center
	bannerLabel.ZIndex = banner.ZIndex + 1 -- at the default ZIndex 1 the label drew under its own frame (blank banner)
	bannerLabel.Parent = banner
end

-- The reveal card already says NEW, so a hero banner is dropped while it is up.
local function revealShowing()
	local gui = Players.LocalPlayer.PlayerGui:FindFirstChild(LAYOUT.revealGui)
	return gui ~= nil and gui.Enabled
end

local function present(text)
	if text:sub(1, #HERO_PREFIX) == HERO_PREFIX then
		task.wait(LAYOUT.revealGraceS)
		if revealShowing() then
			return
		end
	end
	bannerLabel.Text = text
	local hidden = UDim2.new(0.5, 0, 0, -LAYOUT.heightPx)
	local shown = UDim2.new(0.5, 0, 0, LAYOUT.topPx)
	banner.Position = hidden
	banner.Visible = true
	local down = TweenService:Create(
		banner,
		TweenInfo.new(LAYOUT.slideS, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Position = shown }
	)
	down:Play()
	down.Completed:Wait()
	task.wait(LAYOUT.holdS)
	local up = TweenService:Create(
		banner,
		TweenInfo.new(LAYOUT.slideS, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ Position = hidden }
	)
	up:Play()
	up.Completed:Wait()
	banner.Visible = false
end

local function enqueue(text)
	table.insert(queue, text)
	if running then
		return
	end
	running = true
	task.spawn(function()
		while #queue > 0 do
			present(table.remove(queue, 1))
		end
		running = false
	end)
end

local function checkDepth(state)
	local zone = zoneAtDepth(state.BestDepth)
	if zone > lastZone then
		local entry = Strings.zones[zone]
		enqueue(Strings.new_zone:format(entry and entry.name or tostring(zone)))
	end
	lastZone = zone
end

local function checkTier(state)
	local tier = (state.ZoneCleared or 0) + 1
	if tier > lastTier then
		enqueue(Strings.blade_tier_unlock:format(tostring(tier)))
	end
	lastTier = tier
end

local function checkHeroes(state)
	for _, entry in state.Heroes or {} do
		if not seenHeroes[entry.uid] then
			seenHeroes[entry.uid] = true
			local hero = Heroes[entry.heroId]
			enqueue(Strings.new_hero:format(hero and hero.name or tostring(entry.heroId)))
		end
	end
end

function UnlockBanner.start(state)
	state = state or ClientState.get()
	if RunService:IsStudio() then
		UnlockBanner.selfTest()
	end
	buildBanner()
	lastZone = zoneAtDepth(state.BestDepth)
	lastTier = (state.ZoneCleared or 0) + 1
	for _, entry in state.Heroes or {} do
		seenHeroes[entry.uid] = true
	end
	ClientState.Changed:Connect(function(newState, patch)
		if patch.BestDepth ~= nil then
			checkDepth(newState)
		end
		if patch.ZoneCleared ~= nil then
			checkTier(newState)
		end
		if patch.Heroes ~= nil then
			checkHeroes(newState)
		end
	end)
end

function UnlockBanner.selfTest()
	assert(zoneAtDepth(0) == 1 and zoneAtDepth(99) == 1, "UnlockBanner: hub and zone 1 are zone 1")
	assert(zoneAtDepth(100) == 2 and zoneAtDepth(200) == 2, "UnlockBanner: depth 100 enters zone 2")
	assert(LAYOUT.heightPx >= Theme.sizes.minTouchPx, "UnlockBanner: banner height >= touch target")
	assert(Theme.sizes.titleTextPx >= Theme.sizes.minTextPx, "UnlockBanner: banner font >= 16 px")
end

return UnlockBanner
