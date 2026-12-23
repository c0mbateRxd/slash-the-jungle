-- Minimal loading screen: preloads the HUD images only, gives up after load_timeout_s, then removes itself.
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
local LAUNCH = require(Config:WaitForChild("Economy")).launch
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

task.delay(LAUNCH.load_timeout_s, finish)
task.spawn(function()
	-- The only HUD image is the darkness mask; the rest of the HUD is frames and text.
	local images = {}
	if Zones.darknessMaskId > 0 then
		images[1] = "rbxassetid://" .. Zones.darknessMaskId
	end
	pcall(ContentProvider.PreloadAsync, ContentProvider, images)
	finish()
end)
