-- Hub-only row of menu buttons under the top bar at the left, plus the window and widget helpers the hero panels share (GDD 06).
-- API for other panels: HubMenu.register(name, label, openFn).
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Economy = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Economy"))
local LAUNCH = Economy.launch

local Client = script.Parent.Parent
local ClientState = require(Client:WaitForChild("ClientState"))
local Theme = require(Client:WaitForChild("Theme"))
local Style = require(Client:WaitForChild("Style"))
local GamepadNav = require(script.Parent:WaitForChild("GamepadNav"))

local LAYOUT = {
	menuWidthPx = 104, -- six icon buttons fit left of the Upgrades panel at 705 px
	windowMaxWidthPx = 640,
	windowMaxHeightPx = 320,
	dotPx = 12,
	clearPollS = 0.25,
}
local ORDER = { Summon = 1, Squad = 2, Index = 3, Shop = 4, More = 5, Invite = 6 }
local ICONS = { Summon = "★", Squad = "⚔", Index = "▦", Shop = "◆", More = "≡", Invite = "✚" }

local HubMenu = {}

local gui, menu, openWindow
local entries = {}
local registered = 0
local plotsOpen = nil -- nil until the first gate pass, so the first pass never pops
local BASE_PLOTS_FOLDER = "BasePlots" -- made by BasePlotsView

local function countHeroes(state)
	local n = 0
	for _ in state.Heroes or {} do
		n += 1
	end
	return n
end

-- Progressive unlock (launch.unlock names the rule per entry). Existing accounts meet every rule already.
local RULES = {
	bank = function(state)
		return state.FirstBankDone == true
	end,
	ftue = function(state)
		return (state.FtueStep or 0) >= LAUNCH.ftue_done_step
	end,
	heroes = function(state)
		return countHeroes(state) >= LAUNCH.unlock_heroes or (state.ZoneCleared or 0) >= LAUNCH.unlock_zone
	end,
}

local function isUnlocked(name)
	local rule = LAUNCH.unlock[name]
	return rule == nil or RULES[rule](ClientState.get())
end

local function gateEntry(name, entry, quiet)
	local open = isUnlocked(name)
	if open ~= entry.button.Visible then
		entry.button.Visible = open
		if open and not quiet then
			Style.pop(entry.button)
		end
	end
end

-- Base plots are world parts made by BasePlotsView: hide their prompts, labels and slabs until unlocked.
local function gatePlots()
	local open = isUnlocked("BasePlots")
	local folder = Workspace:FindFirstChild(BASE_PLOTS_FOLDER)
	if open == plotsOpen or not folder then
		return
	end
	for _, item in folder:GetDescendants() do
		if item:IsA("ProximityPrompt") or item:IsA("BillboardGui") then
			item.Enabled = open
		elseif item:IsA("BasePart") then
			item.Transparency = if open then 0 else 1
		end
	end
	plotsOpen = open
end

local function gateAll()
	for name, entry in entries do
		gateEntry(name, entry, false)
	end
	gatePlots()
end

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

local function isPress(input)
	return input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1
end

-- Two-layer button: a darker lip frame under a lighter gradient face; the face shrinks and the lip hides while pressed.
-- The button itself is the touch target and API surface; Text/Font/TextColor3 mirror onto the face label.
local function makeButton(parent, text, color, width, height, icon)
	local button = Instance.new("TextButton")
	button.Size = UDim2.fromOffset(width, math.max(Theme.sizes.minTouchPx, height or 0))
	button.BackgroundTransparency = 1
	button.BorderSizePixel = 0
	button.AutoButtonColor = false
	button.Text = text
	button.TextTransparency = 1
	button.Font = Theme.fonts.title
	button.TextSize = Theme.sizes.titleTextPx
	button.TextColor3 = Theme.colors.text
	button.TextWrapped = true
	button.Parent = parent

	local lip = Instance.new("Frame")
	lip.Name = "Lip"
	lip.BorderSizePixel = 0
	lip.BackgroundColor3 = color:Lerp(Theme.colors.stroke, Theme.ui.lipDarken)
	lip.Position = UDim2.fromOffset(0, Theme.ui.buttonLipPx)
	lip.Size = UDim2.new(1, 0, 1, -Theme.ui.buttonLipPx)
	lip.Parent = button
	Style.corner(lip, Theme.ui.buttonCornerPx)
	Style.stroke(lip, Theme.colors.stroke, Theme.ui.buttonStrokePx)

	local face = Instance.new("Frame")
	face.Name = "Face"
	face.BorderSizePixel = 0
	face.BackgroundColor3 = color
	face.Size = UDim2.new(1, 0, 1, -Theme.ui.buttonLipPx)
	face.Parent = button
	Style.corner(face, Theme.ui.buttonCornerPx)
	Style.stroke(face, Theme.colors.stroke, Theme.ui.buttonStrokePx)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	local shade = Theme.ui.buttonShade
	gradient.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(shade, shade, shade))
	gradient.Parent = face
	local faceScale = Instance.new("UIScale")
	faceScale.Parent = face

	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Theme.fonts.title
	label.TextSize = Theme.sizes.titleTextPx
	label.TextColor3 = Theme.colors.text
	label.TextStrokeColor3 = Theme.colors.stroke
	label.TextStrokeTransparency = Theme.ui.textStrokeTransparency
	label.TextWrapped = true
	label.Text = text
	label.Parent = face

	if icon then
		local pad = Theme.ui.iconPadPx
		local slot = Theme.ui.iconSlotPx
		local glyph = Instance.new("TextLabel")
		glyph.Name = "Icon"
		glyph.BackgroundTransparency = 1
		glyph.AnchorPoint = Vector2.new(0, 0.5)
		glyph.Position = UDim2.new(0, pad, 0.5, 0)
		glyph.Size = UDim2.fromOffset(slot, slot)
		glyph.Font = Theme.fonts.title
		glyph.TextSize = Theme.sizes.titleTextPx
		glyph.TextColor3 = Theme.colors.text
		glyph.TextStrokeColor3 = Theme.colors.stroke
		glyph.TextStrokeTransparency = Theme.ui.textStrokeTransparency
		glyph.Text = icon
		glyph.Parent = face
		label.Position = UDim2.fromOffset(pad + slot + Theme.ui.iconGapPx, 0)
		label.Size = UDim2.new(1, -(pad + slot + Theme.ui.iconGapPx + pad), 1, 0)
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextWrapped = false
	end

	button:GetPropertyChangedSignal("Text"):Connect(function()
		label.Text = button.Text
	end)
	button:GetPropertyChangedSignal("Font"):Connect(function()
		label.Font = button.Font
	end)
	button:GetPropertyChangedSignal("TextColor3"):Connect(function()
		label.TextColor3 = button.TextColor3
	end)
	button:GetPropertyChangedSignal("AutoLocalize"):Connect(function()
		label.AutoLocalize = button.AutoLocalize
	end)

	local down = TweenService:Create(
		faceScale,
		TweenInfo.new(Theme.ui.pressS, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Scale = Theme.ui.pressScale }
	)
	local up = TweenService:Create(
		faceScale,
		TweenInfo.new(Theme.ui.releaseS, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Scale = 1 }
	)
	button.InputBegan:Connect(function(input)
		if button.Active and isPress(input) then
			lip.Visible = false
			down:Play()
		end
	end)
	button.InputEnded:Connect(function(input)
		if isPress(input) or input.UserInputType == Enum.UserInputType.MouseMovement then
			lip.Visible = true
			up:Play()
		end
	end)
	return button
end

function HubMenu.button(parent, text, color, width, height)
	return makeButton(parent, text, color, width, height)
end

-- Keeps the face and lip colours in step with the variant Style.setEnabled sets on the button.
function HubMenu.setEnabled(button, enabled, color)
	Style.setEnabled(button, enabled, color)
	local face = button:FindFirstChild("Face")
	if not face then
		return
	end
	local c = button.BackgroundColor3
	face.BackgroundColor3 = c
	local lip = button:FindFirstChild("Lip")
	if lip then
		lip.BackgroundColor3 = c:Lerp(Theme.colors.stroke, Theme.ui.lipDarken)
	end
end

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
	Style.card(frame)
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

local function roundButton(button)
	for _, child in button:GetChildren() do
		local corner = child:IsA("Frame") and child:FindFirstChildOfClass("UICorner")
		if corner then
			corner.CornerRadius = UDim.new(1, 0)
		end
	end
end

-- Menu buttons appear after the first bank (GDD 06 FTUE step 5); a window would cover them.
local function refreshMenu()
	local windowOpen = openWindow ~= nil and openWindow.isOpen()
	menu.Visible = HubMenu.inHub() and not windowOpen and ClientState.get().FirstBankDone == true
end

-- A titled window with a coloured title bar and a round close button; only one is open at a time.
function HubMenu.window(title)
	ensureGui()
	local frame = HubMenu.panel(gui)
	frame.Visible = false

	local close = Theme.sizes.closeSizePx
	local titleBar = Instance.new("Frame")
	titleBar.Name = "TitleBar"
	titleBar.Size = UDim2.new(1, 0, 0, close)
	titleBar.BackgroundColor3 = Theme.colors.buy
	titleBar.BorderSizePixel = 0
	titleBar.Parent = frame
	Style.corner(titleBar, Theme.ui.buttonCornerPx)
	Style.stroke(titleBar, Theme.colors.stroke, Theme.ui.panelStrokePx)

	local heading = HubMenu.label(titleBar, title, Theme.colors.text, Theme.fonts.title)
	heading.AutomaticSize = Enum.AutomaticSize.None
	heading.Position = UDim2.fromOffset(Theme.ui.titlePadPx, 0)
	heading.Size = UDim2.new(1, -(close + Theme.sizes.gapPx + Theme.ui.titlePadPx), 0, close)
	heading.TextSize = Theme.sizes.titleTextPx
	heading.TextStrokeColor3 = Theme.colors.stroke
	heading.TextStrokeTransparency = Theme.ui.textStrokeTransparency
	heading.TextYAlignment = Enum.TextYAlignment.Center

	local closeButton = HubMenu.button(titleBar, "X", Theme.colors.close, close, close)
	closeButton.AnchorPoint = Vector2.new(1, 0)
	closeButton.Position = UDim2.fromScale(1, 0)
	roundButton(closeButton)
	closeButton.Name = "Close" -- GamepadNav tells panels apart by this
	-- Show the menu at once on close, so a gamepad's selection can return to it.
	frame:GetPropertyChangedSignal("Visible"):Connect(function()
		if not frame.Visible then
			refreshMenu()
		end
	end)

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
		Style.pop(frame)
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
	local button =
		makeButton(menu, label, Style.colors.secondary, LAYOUT.menuWidthPx, Theme.sizes.minTouchPx, ICONS[name])
	button.LayoutOrder = ORDER[name] or 100 + registered

	local dot = Instance.new("Frame")
	dot.Name = "Dot"
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(1, 0)
	dot.Size = UDim2.fromOffset(LAYOUT.dotPx, LAYOUT.dotPx)
	dot.BackgroundColor3 = Theme.colors.sporeDanger
	dot.BorderSizePixel = 0
	dot.Visible = false
	dot.Parent = button
	Style.corner(dot, LAYOUT.dotPx // 2)
	Style.stroke(dot, Theme.colors.text, Theme.ui.dotStrokePx)
	local dotScale = Instance.new("UIScale")
	dotScale.Parent = dot
	local pulse = TweenService:Create(
		dotScale,
		TweenInfo.new(Theme.ui.dotPulseS, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Scale = Theme.ui.dotPulseScale }
	)

	entries[name] = { button = button, dot = dot, dotScale = dotScale, pulse = pulse }
	gateEntry(name, entries[name], true)
	button.Activated:Connect(function()
		if HubMenu.inHub() then
			GamepadNav.opener = button
			openFn()
		end
	end)
end

function HubMenu.setLabel(name, text)
	local entry = entries[name]
	if entry then
		entry.button.Text = text
	end
end

-- Red dot: only for something free to claim or look at (GDD 06).
function HubMenu.setDot(name, visible)
	local entry = entries[name]
	if not entry then
		return
	end
	entry.dot.Visible = visible
	if visible and not GuiService.ReducedMotionEnabled then
		entry.pulse:Play()
	else
		entry.pulse:Cancel()
		entry.dotScale.Scale = 1
	end
end

function HubMenu.start(_state)
	ensureGui()
	gatePlots()
	ClientState.Changed:Connect(gateAll)
	RunService.Heartbeat:Connect(function()
		refreshMenu()
		if not HubMenu.inHub() and openWindow then
			openWindow.close()
		end
	end)
end

return HubMenu
