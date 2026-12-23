-- Owner-only QA panel. Hidden unless the server sets the player attribute IsAdmin; F8 or the corner button toggles it.
-- Built once; every button fires AdminCommand(command, arg). The server re-checks everything.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Heroes = require(Shared:WaitForChild("Config"):WaitForChild("Heroes"))
local Strings = require(Shared:WaitForChild("Config"):WaitForChild("Strings"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local Client = script.Parent.Parent
local Theme = require(Client:WaitForChild("Theme"))
local Style = require(Client:WaitForChild("Style"))

local LAYOUT = {
	toggleKey = Enum.KeyCode.F8,
	cellWidthPx = 150,
	panelWidthScale = 0.6,
	panelHeightScale = 0.4, -- top 40% of the screen
	toggleCornerPx = Theme.sizes.minTouchPx,
	displayOrder = 100,
}

local AdminPanel = {}

local function buttonList()
	local amount = Economy.launch.admin_grant_amount
	local list = {
		{ "Amber +", "grant_amber", amount },
		{ "Gems +", "grant_gems", amount },
		{ "Scrolls +", "grant_scrolls", amount },
		{ "Elixirs +", "grant_elixirs", amount },
		{ "Restricted on/off", "toggle_restricted" },
		{ "To hub", "teleport", "hub" },
		{ "Reset profile", "reset_profile" },
	}
	for rarity = 1, #Economy.odds do
		local name = Strings.rarities[rarity]
		table.insert(list, { Strings.admin_reveal:format(name), "reveal", rarity })
		table.insert(list, { Strings.admin_reveal_shiny:format(name), "reveal_shiny", rarity })
	end
	return list
end

-- One Equip button per hero id, sorted so the list does not move.
local function heroButtons()
	local ids = {}
	for id in Heroes do
		table.insert(ids, id)
	end
	table.sort(ids)
	local list = {}
	for _, id in ids do
		table.insert(list, { Strings.admin_equip:format(Heroes[id].name), "equip_hero", id })
	end
	return list
end

function AdminPanel.start()
	local player = Players.LocalPlayer
	local remote = Remotes.get("AdminCommand")

	local gui = Instance.new("ScreenGui")
	gui.Name = "AdminPanel"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = LAYOUT.displayOrder
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local panel = Instance.new("ScrollingFrame")
	panel.AnchorPoint = Vector2.new(0.5, 0)
	panel.Position = UDim2.fromScale(0.5, 0)
	panel.Size = UDim2.fromScale(LAYOUT.panelWidthScale, LAYOUT.panelHeightScale)
	panel.CanvasSize = UDim2.new()
	panel.AutomaticCanvasSize = Enum.AutomaticSize.Y
	panel.ScrollBarThickness = Theme.sizes.paddingPx
	panel.Visible = false
	Style.panel(panel, Theme.sizes.paddingPx)
	panel.Parent = gui

	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(LAYOUT.cellWidthPx, Theme.sizes.minTouchPx)
	grid.CellPadding = UDim2.fromOffset(Theme.sizes.gapPx, Theme.sizes.gapPx)
	grid.Parent = panel

	local entries = buttonList()
	for _, entry in heroButtons() do
		table.insert(entries, entry)
	end
	for _, entry in entries do
		local label, command, arg = entry[1], entry[2], entry[3]
		local button = Instance.new("TextButton")
		button.Text = label
		button.AutoLocalize = false -- QA panel: hero and rarity names
		button.TextSize = Theme.sizes.bodyTextPx
		Style.button(button, if command == "reset_profile" then Style.colors.danger else Style.colors.secondary)
		button.Parent = panel
		button.Activated:Connect(function()
			remote:FireServer(command, arg)
		end)
	end

	local toggle = Instance.new("TextButton")
	toggle.Text = "QA"
	toggle.AnchorPoint = Vector2.new(0, 1)
	toggle.Position = UDim2.new(0, Theme.sizes.paddingPx, 1, -Theme.sizes.paddingPx)
	toggle.Size = UDim2.fromOffset(LAYOUT.toggleCornerPx, LAYOUT.toggleCornerPx)
	Style.button(toggle, Style.colors.primary)
	toggle.Parent = gui

	local function setVisible()
		gui.Enabled = player:GetAttribute("IsAdmin") == true
	end
	local function flip()
		panel.Visible = not panel.Visible
	end
	player:GetAttributeChangedSignal("IsAdmin"):Connect(setVisible)
	setVisible()
	toggle.Activated:Connect(flip)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == LAYOUT.toggleKey and gui.Enabled then
			flip()
		end
	end)
end

return AdminPanel
