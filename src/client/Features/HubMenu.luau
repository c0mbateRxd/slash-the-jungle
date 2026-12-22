-- Hub-only row of menu buttons under the top bar at the left, plus the window and widget helpers the hero panels share (GDD 06).
-- API for other panels: HubMenu.register(name, label, openFn).
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Client = script.Parent.Parent
local ClientState = require(Client:WaitForChild("ClientState"))
local Theme = require(Client:WaitForChild("Theme"))
local Style = require(Client:WaitForChild("Style"))

local LAYOUT = {
	menuWidthPx = 80, -- four buttons end left of the Upgrades panel at 705 px
	windowMaxWidthPx = 640,
	windowMaxHeightPx = 320,
	dotPx = 12,
	clearPollS = 0.25,
}
local ORDER = { Summon = 1, Squad = 2, Index = 3 } -- anything else goes below, in registration order

local HubMenu = {}

local gui, menu, openWindow
local entries = {}
local registered = 0

function HubMenu.label(parent, text, color, font)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.Size = UDim2.fromScale(1, 0)
	label.Font = font or Theme.fonts.body
	label.TextSize = Theme.sizes.bodyTextPx
	label.TextColor3 = color or Style.colors.text
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Text = text
	label.Parent = parent
	return label
end

function HubMenu.button(parent, text, color, width, height)
	local button = Instance.new("TextButton")
	button.Size = UDim2.fromOffset(width, math.max(Theme.sizes.minTouchPx, height or 0))
	Style.button(button, color)
	button.TextWrapped = true
	button.Text = text
	button.Parent = parent
	return button
end

HubMenu.setEnabled = Style.setEnabled

-- A vertical scrolling list.
function HubMenu.scroll(parent, size, position)
	local scroll = Instance.new("ScrollingFrame")
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.Size = size
	scroll.Position = position or UDim2.fromOffset(0, 0)
	scroll.CanvasSize = UDim2.fromOffset(0, 0)
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.ScrollBarThickness = Theme.sizes.scrollBarPx
	scroll.ScrollBarImageColor3 = Style.colors.mutedText
	scroll.Parent = parent
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, Theme.sizes.gapPx)
	layout.Parent = scroll
	-- Keeps button strokes and the scroll bar off the content.
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, Theme.sizes.strokePx)
	pad.PaddingRight = UDim.new(0, Theme.sizes.scrollBarPx + Theme.sizes.strokePx)
	pad.PaddingTop = UDim.new(0, Theme.sizes.strokePx)
	pad.Parent = scroll
	return scroll
end

function HubMenu.clear(parent)
	for _, child in parent:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

function HubMenu.screenGui(name, displayOrder)
	local screen = Instance.new("ScreenGui")
	screen.Name = name
	screen.ResetOnSpawn = false
	screen.DisplayOrder = displayOrder
	screen.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return screen
end

-- A centred panel that fits the screen, up to the max size.
function HubMenu.panel(parent)
	local margin = 2 * Theme.sizes.paddingPx
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.new(1, -margin, 1, -margin)
	frame.Active = true -- taps must not fall through to the Upgrades panel behind
	frame.Parent = parent
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(LAYOUT.windowMaxWidthPx, LAYOUT.windowMaxHeightPx)
	limit.Parent = frame
	Style.panel(frame, Theme.sizes.paddingPx)
	return frame
end

function HubMenu.inHub()
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root == nil or root.Position.X <= 0
end

-- Runs fn once the player is in the hub and the join card is closed.
function HubMenu.whenClear(fn)
	task.spawn(function()
		local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
		while not HubMenu.inHub() or playerGui:FindFirstChild("JoinCard") do
			task.wait(LAYOUT.clearPollS)
		end
		fn()
	end)
end

local function ensureGui()
	if gui then
		return
	end
	gui = HubMenu.screenGui("HubMenu", 1)
	menu = Instance.new("Frame")
	menu.BackgroundTransparency = 1
	-- Below the Hud top bar and inside the top 40% of a 338 px screen.
	menu.Position =
		UDim2.fromOffset(Theme.sizes.paddingPx, Theme.sizes.paddingPx + Theme.sizes.topBarHeightPx + Theme.sizes.gapPx)
	menu.AutomaticSize = Enum.AutomaticSize.XY
	menu.Size = UDim2.fromOffset(0, 0)
	menu.Visible = false
	menu.Parent = gui
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, Theme.sizes.gapPx)
	layout.Parent = menu
end

-- A titled window with a close button; only one is open at a time.
function HubMenu.window(title)
	ensureGui()
	local frame = HubMenu.panel(gui)
	frame.Visible = false

	local close = Theme.sizes.closeSizePx
	local heading = HubMenu.label(frame, title, Style.colors.text, Theme.fonts.title)
	heading.AutomaticSize = Enum.AutomaticSize.None
	heading.Size = UDim2.new(1, -(close + Theme.sizes.gapPx), 0, close)
	heading.TextSize = Theme.sizes.titleTextPx

	local closeButton = HubMenu.button(frame, "X", Style.colors.secondary, close, close)
	closeButton.AnchorPoint = Vector2.new(1, 0)
	closeButton.Position = UDim2.fromScale(1, 0)

	local body = Instance.new("Frame")
	body.BackgroundTransparency = 1
	body.Position = UDim2.fromOffset(0, close + Theme.sizes.gapPx)
	body.Size = UDim2.new(1, 0, 1, -(close + Theme.sizes.gapPx))
	body.Parent = frame

	local window = { body = body, heading = heading }
	function window.isOpen()
		return frame.Visible
	end
	function window.close()
		frame.Visible = false
	end
	function window.open()
		if openWindow and openWindow ~= window then
			openWindow.close()
		end
		openWindow = window
		frame.Visible = true
	end
	closeButton.Activated:Connect(window.close)
	return window
end

function HubMenu.register(name, label, openFn)
	ensureGui()
	if entries[name] then
		return
	end
	registered += 1
	local button = HubMenu.button(menu, label, Style.colors.secondary, LAYOUT.menuWidthPx, Theme.sizes.minTouchPx)
	button.LayoutOrder = ORDER[name] or 100 + registered

	local dot = Instance.new("Frame")
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(1, 0)
	dot.Size = UDim2.fromOffset(LAYOUT.dotPx, LAYOUT.dotPx)
	dot.BackgroundColor3 = Style.colors.sporeDanger
	dot.Visible = false
	dot.Parent = button
	Style.corner(dot, LAYOUT.dotPx // 2)

	entries[name] = { dot = dot }
	button.Activated:Connect(function()
		if HubMenu.inHub() then
			GuiService.SelectedObject = nil
			openFn()
		end
	end)
end

-- Red dot: only for something free to claim or look at (GDD 06).
function HubMenu.setDot(name, visible)
	if entries[name] then
		entries[name].dot.Visible = visible
	end
end

function HubMenu.start(_state)
	ensureGui()
	RunService.Heartbeat:Connect(function()
		local inHub = HubMenu.inHub()
		-- Menu buttons appear after the first bank (GDD 06 FTUE step 5).
		local windowOpen = openWindow ~= nil and openWindow.isOpen() -- a window would cover the buttons
			menu.Visible = inHub and not windowOpen and ClientState.get().FirstBankDone == true
		if not inHub and openWindow then
			openWindow.close()
		end
	end)
end

return HubMenu
