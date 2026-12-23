-- Minimal loading screen: preloads the HUD image, zone 1 assets and the lead hero, gives up after load_timeout_s, then removes itself.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

-- Rojo also syncs this file under StarterPlayerScripts.Client (it lives in src/client); only the ReplicatedFirst copy runs.
if script.Parent ~= ReplicatedFirst then
	return
end

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Economy = require(Config:WaitForChild("Economy"))
local LAUNCH = Economy.launch
local Heroes = require(Config:WaitForChild("Heroes"))
local Zones = require(Config:WaitForChild("Zones"))

local function rgb(t)
	return Color3.fromRGB(t[1], t[2], t[3])
end

ReplicatedFirst:RemoveDefaultLoadingScreen()

local gui = Instance.new("ScreenGui")
gui.Name = "Loader"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = LAUNCH.load_display_order
local backdrop = Instance.new("Frame")
backdrop.Size = UDim2.fromScale(1, 1)
backdrop.BackgroundColor3 = rgb(LAUNCH.load_bg)
backdrop.BorderSizePixel = 0
backdrop.Parent = gui
local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(0.5, 0.5)
label.Position = UDim2.fromScale(0.5, 0.5)
label.Size = UDim2.fromOffset(0, 0)
label.AutomaticSize = Enum.AutomaticSize.XY
label.BackgroundTransparency = 1
label.Font = Enum.Font.FredokaOne
label.TextSize = LAUNCH.load_text_px
label.TextColor3 = rgb(LAUNCH.load_fg)
label.Text = LAUNCH.load_text
label.Parent = backdrop
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local finished = false
local function finish()
	if finished then
		return
	end
	finished = true
	local info = TweenInfo.new(LAUNCH.load_fade_s)
	local fade = TweenService:Create(backdrop, info, { BackgroundTransparency = 1 })
	TweenService:Create(label, info, { TextTransparency = 1 }):Play()
	fade.Completed:Once(function()
		gui:Destroy()
		script:Destroy()
	end)
	fade:Play()
end

-- WaitForChild down a path; nil if any step is missing when the loader's time is up.
local function waitPath(...)
	local node = ReplicatedStorage
	for _, name in { ... } do
		node = node and node:WaitForChild(name, LAUNCH.load_timeout_s)
	end
	return node
end

local function preload(items)
	pcall(ContentProvider.PreloadAsync, ContentProvider, items)
end

-- The server sets Rebirths when the profile loads and LeadHeroId on its next squad poll; a new player has no hero.
local function leadHeroId()
	local player = Players.LocalPlayer
	if player:GetAttribute("Rebirths") == nil then
		player:GetAttributeChangedSignal("Rebirths"):Wait()
	end
	local deadline = os.clock() + 2 * Economy.squad_visual_attack_s
	while not player:GetAttribute("LeadHeroId") and os.clock() < deadline do
		task.wait()
	end
	return player:GetAttribute("LeadHeroId")
end

task.delay(LAUNCH.load_timeout_s, finish)
task.spawn(function()
	-- The only HUD image is the darkness mask; the rest of the HUD is frames and text.
	local items = {}
	if Zones.darknessMaskId > 0 then
		table.insert(items, "rbxassetid://" .. Zones.darknessMaskId)
	end
	table.insert(items, waitPath("Assets", "Bosses", "Zone1"))
	table.insert(items, waitPath("Assets", "Pickups"))
	preload(items)

	local heroId = leadHeroId()
	local hero = heroId and Heroes[heroId]
	if hero then
		local lead = {}
		table.insert(lead, waitPath("Assets", "Heroes", heroId))
		table.insert(lead, waitPath("Assets", "Weapons", hero.weaponId))
		preload(lead)
	end
	finish()
end)
