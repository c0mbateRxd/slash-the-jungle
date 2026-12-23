-- Full-screen "Updating" card while SoftShutdown moves players to a new server (server/SoftShutdown.luau).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

local Client = script.Parent.Parent
local Theme = require(Client:WaitForChild("Theme"))
local Style = require(Client:WaitForChild("Style"))

local TEXT = "Updating... you will be back in a moment"

local SoftShutdownView = {}

local gui

local function show()
	if gui then
		return
	end
	gui = Instance.new("ScreenGui")
	gui.Name = "SoftShutdown"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = Theme.softShutdown.displayOrder
	gui.ScreenInsets = Enum.ScreenInsets.None -- the backdrop covers notches too

	local backdrop = Instance.new("TextButton") -- a button, so taps do not reach the game
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = Theme.colors.track
	backdrop.BorderSizePixel = 0
	backdrop.AutoButtonColor = false
	backdrop.Text = ""
	backdrop.Parent = gui

	local card = Instance.new("TextLabel")
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.Size = Theme.softShutdown.cardSize
	card.BackgroundColor3 = Theme.colors.card
	card.BorderSizePixel = 0
	card.Font = Theme.fonts.title
	card.TextSize = Theme.sizes.titleTextPx
	card.TextColor3 = Theme.colors.text
	card.TextWrapped = true
	card.Text = TEXT
	card.Parent = backdrop
	Style.corner(card, Theme.sizes.panelCornerPx)

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

function SoftShutdownView.start(_state)
	Remotes.get("SoftShutdown").OnClientEvent:Connect(show)
end

return SoftShutdownView
