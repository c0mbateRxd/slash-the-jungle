-- Join card: shows the Dojo payout once, when the server credits it (GDD 06 "One screen at join"). Never an offer.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared:WaitForChild("Format"))
local Strings = require(Shared:WaitForChild("Config"):WaitForChild("Strings"))

local Client = script.Parent.Parent
local ClientState = require(Client:WaitForChild("ClientState"))
local Theme = require(Client:WaitForChild("Theme"))
local Style = require(Client:WaitForChild("Style"))
local HubMenu = require(Client:WaitForChild("Features"):WaitForChild("HubMenu"))

-- Card-only layout; the shared tokens live in Theme.
local LAYOUT = {
	widthPx = 320,
	heightPx = 180,
	titleHeightPx = 32,
	bodyHeightPx = 64,
	bodyOffsetPx = 48,
	hoursDecimals = 1,
	lanePollS = 0.5,
}

local JoinCard = {}
local shown = false

local function addLabel(parent, text, size, color, font, y)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.new(1, -2 * Theme.sizes.paddingPx, 0, size)
	label.Position = UDim2.fromOffset(Theme.sizes.paddingPx, y)
	label.Font = font
	label.TextSize = Theme.sizes.bodyTextPx
	label.TextColor3 = color
	label.TextWrapped = true
	label.Text = text
	label.Parent = parent
	return label
end

local function show(info)
	local gui = Instance.new("ScreenGui")
	gui.Name = "JoinCard"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 2
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(LAYOUT.widthPx, LAYOUT.heightPx)
	panel.Parent = gui
	Style.panel(panel)

	local hours = string.format("%." .. LAYOUT.hoursDecimals .. "f", info.hours)
	addLabel(panel, Strings.dojo, LAYOUT.titleHeightPx, Style.colors.text, Theme.fonts.title, Theme.sizes.paddingPx)
	addLabel(
		panel,
		("While you were away (%s h): +%s %s"):format(hours, Format.short(info.coins), Strings.coins),
		LAYOUT.bodyHeightPx,
		Style.colors.coins,
		Theme.fonts.body,
		LAYOUT.bodyOffsetPx
	).AutoLocalize = false -- hours and coins

	local collect = Instance.new("TextButton")
	collect.AnchorPoint = Vector2.new(0.5, 1)
	collect.Position = UDim2.new(0.5, 0, 1, -Theme.sizes.paddingPx)
	collect.Size = UDim2.fromOffset(LAYOUT.widthPx - 4 * Theme.sizes.paddingPx, Theme.sizes.buyBtnHeightPx)
	collect.Text = "Collect"
	Style.button(collect, Style.colors.primary)
	collect.TextSize = Theme.sizes.titleTextPx
	collect.Parent = panel

	collect.Activated:Connect(function()
		gui:Destroy()
	end)
	-- The coins are already credited: an untapped card must not follow the player into the lane or block
	-- the Keep Loot card behind it (playtest 2026-12-23).
	task.spawn(function()
		while gui.Parent and HubMenu.inHub() do
			task.wait(LAYOUT.lanePollS)
		end
		gui:Destroy()
	end)
end

function JoinCard.start(_state)
	ClientState.Changed:Connect(function(_, patch)
		local info = patch.dojoJoin
		if shown or type(info) ~= "table" then
			return
		end
		shown = true
		show(info)
	end)
end

return JoinCard
