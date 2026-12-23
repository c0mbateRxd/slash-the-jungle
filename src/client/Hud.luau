-- M2 HUD: top bar (Amber, Bag, Spore), Recall touch button, and hub Upgrades side panel (GDD 06).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Strings = require(Shared:WaitForChild("Config"):WaitForChild("Strings"))
local Format = require(Shared:WaitForChild("Format"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local Client = script.Parent
local ClientState = require(Client:WaitForChild("ClientState"))
local Input = require(Client:WaitForChild("Input"))
local Theme = require(Client:WaitForChild("Theme"))
local Style = require(Client:WaitForChild("Style"))
local Audio = require(Client:WaitForChild("Audio"))
local PetsView = require(Client:WaitForChild("Features"):WaitForChild("PetsView"))

local CARD_KEYS = { "blade", "lungs", "speed" }
local CARD_TIE_ORDER = { blade = 1, lungs = 2, speed = 3 }
local CARD_LABELS = {
	blade = Strings.blade,
	lungs = Strings.lungs,
	speed = Strings.swing,
}
local MAX_AUTO_COLLAPSES = 2
-- Keyed like Economy.json rebirth_cosmetics.
local COSMETIC_LABELS = {
	blade_glow_colour = "Blade glow colour",
	hub_banner = "Hub banner with your name",
	cut_trail = "Cutting trail",
	title_tag = "Chat title tag",
	vine_skin = "Vine skin",
}

local Hud = {}

local started = false
local gui = nil
local uiScale = nil
local topBar = nil
local amberLabel = nil
local gemLabel = nil
local bagLabel = nil
local sporeFill = nil
local sporeLabel = nil
local returnTick, returnCaption = nil, nil
local returnDepth, returnCost = 0, 0
local petSporeCap = 0
local comboLabel = nil
local comboTween = nil
local recallButton = nil
local upgradesToggle = nil
local upgradesPanel = nil
local cardViews = {}
local rebirthView = nil
local rebirthArmed = false

local upgradesOpen = false
local pendingAutoOpen = false
local collapseCount = 0
local lastCoins = 0
local lastBag = 0
local lastInLane = false

local function makeLabel(parent, name, text, font, textSize, color)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.AutomaticSize = Enum.AutomaticSize.XY
	label.Size = UDim2.fromOffset(0, 0)
	label.Font = font
	label.TextSize = math.max(Theme.sizes.minTextPx, textSize)
	label.TextColor3 = color
	label.Text = text
	label.Parent = parent
	return label
end

local function makeButton(parent, name, text, color, width, height)
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.Size = UDim2.fromOffset(math.max(Theme.sizes.minTouchPx, width), math.max(Theme.sizes.minTouchPx, height))
	btn.Text = text
	Style.button(btn, color)
	btn.Parent = parent
	return btn
end

local function isPlayerInLane()
	local player = Players.LocalPlayer
	local character = player and player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return false
	end
	return root.Position.X > 0
end

local function getSporeCap(state)
	local upgrades = state.Upgrades
	local lungs = if upgrades and type(upgrades.lungs) == "number" then upgrades.lungs else 0
	local passes = state.Passes
	local sporeMult = if passes and passes.deep_lungs then Economy.passes.deep_lungs.spore_mult else 1
	return Formulas.sporeCap(lungs, sporeMult * (1 + petSporeCap))
end

-- Share of the Spore bar the walk home costs from depthM; 1 means the bar cannot cover it.
local function returnFrac(depthM, cap)
	local metres = math.ceil(depthM)
	if metres ~= returnDepth then -- the sum is O(depth): redo it only on a new metre
		returnDepth = metres
		returnCost = Formulas.returnSporeCost(metres, nil, Economy.walk_mps)
	end
	return if cap > 0 then math.clamp(returnCost / cap, 0, 1) else 0
end

local function showCombo(combo)
	if comboTween then
		comboTween:Cancel()
		comboTween = nil
	end
	comboLabel.Visible = combo >= Theme.combo.minShow
	if not comboLabel.Visible then
		return
	end
	comboLabel.Text = ("x%d COMBO"):format(combo)
	comboLabel.TextTransparency = 0
	comboLabel.TextStrokeTransparency = 0
	-- Every push with a combo is a kill, so the window restarts here.
	local fadeS = Theme.combo.fadeS
	local info = TweenInfo.new(fadeS, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, Economy.math.combo_decay_s - fadeS)
	comboTween = TweenService:Create(comboLabel, info, { TextTransparency = 1, TextStrokeTransparency = 1 })
	comboTween:Play()
end

-- Returns sorted upgrade card descriptors: cheapest affordable on top (ties: Blade, Lungs, Speed), maxed Speed at bottom.
function Hud.sortCards(state)
	local coins = if type(state.Coins) == "number" then state.Coins else 0
	local upgrades = if type(state.Upgrades) == "table" then state.Upgrades else {}
	local entries = table.create(#CARD_KEYS)

	for i, card in CARD_KEYS do
		local level = if type(upgrades[card]) == "number" then upgrades[card] else 0
		local isMaxed = card == "speed" and level >= Economy.speed_max
		local price = if isMaxed then math.huge else Formulas.cost(card, level)
		local affordable = (not isMaxed) and (coins >= price)
		entries[i] = {
			card = card,
			level = level,
			price = price,
			affordable = affordable,
			isMaxed = isMaxed,
		}
	end

	table.sort(entries, function(a, b)
		if a.isMaxed ~= b.isMaxed then
			return not a.isMaxed
		end
		if a.affordable ~= b.affordable then
			return a.affordable
		end
		if a.price ~= b.price then
			return a.price < b.price
		end
		return CARD_TIE_ORDER[a.card] < CARD_TIE_ORDER[b.card]
	end)

	return entries
end

local function layoutUpgradesPanel()
	if not gui or not topBar or not upgradesPanel then
		return
	end
	local scale = if uiScale and uiScale.Scale > 0 then uiScale.Scale else 1
	local rawGuiHeight = if gui.AbsoluteSize.Y > 0 then gui.AbsoluteSize.Y else Theme.sizes.refHeightPx
	local guiHeight = rawGuiHeight / scale
	local topBarHeight = if topBar.AbsoluteSize.Y > 0
		then topBar.AbsoluteSize.Y / scale
		else Theme.sizes.topBarHeightPx
	local panelTop = Theme.sizes.paddingPx + topBarHeight + Theme.sizes.paddingPx
	local panelHeight = math.max(Theme.sizes.minTouchPx * 2, guiHeight - panelTop - Theme.sizes.paddingPx)

	comboLabel.Position = UDim2.new(0.5, 0, 0, panelTop)
	upgradesPanel.Position = UDim2.new(1, Theme.sizes.upgradesOffsetX, 0, panelTop)
	upgradesPanel.Size = UDim2.fromOffset(Theme.sizes.upgradesWidthPx, panelHeight)
end

local function updateViewportScale()
	if not uiScale then
		return
	end
	local camera = Workspace.CurrentCamera
	local vp = if camera then camera.ViewportSize else Vector2.zero
	if vp.X <= 0 or vp.Y <= 0 then
		uiScale.Scale = 1
	else
		local scale = math.min(1, vp.X / Theme.sizes.refWidthPx, vp.Y / Theme.sizes.refHeightPx)
		uiScale.Scale = math.max(0.6, scale)
	end
	layoutUpgradesPanel()
end

local function refreshRebirthCard(state, coins)
	local zonesCleared = if type(state.ZoneCleared) == "number" then state.ZoneCleared else 0
	local rebirths = if type(state.Rebirths) == "number" then state.Rebirths else 0
	local price = Formulas.rebirthCost(rebirths)
	local affordable = coins >= price
	local unlocked = zonesCleared >= #Economy.zones
	rebirthView.frame.Visible = upgradesPanel.Visible and unlocked
	rebirthArmed = rebirthArmed and affordable and rebirthView.frame.Visible

	local cosmetic = Economy.rebirth_cosmetics[rebirths + 1]
	rebirthView.title.Text = ("%s %d"):format(Strings.rebirth, rebirths + 1)
	rebirthView.gain.Text = ("Gain: +%s× damage and %s, +%d%% luck. Unlocks: %s"):format(
		tostring(Economy.rebirth_add),
		Strings.coins,
		math.floor(Economy.rebirth_luck * 100 + 0.5),
		if cosmetic then COSMETIC_LABELS[cosmetic] else "New trail colour"
	)
	rebirthView.price.Text = ("Cost: %s %s"):format(Format.short(price), Strings.coins)
	rebirthView.button.Text = if rebirthArmed then "Tap again to reset" else Strings.rebirth
	Style.setEnabled(rebirthView.button, affordable, if rebirthArmed then Style.colors.danger else Style.colors.primary)
end

local function refreshUi(inLane)
	if not gui then
		return
	end
	local state = ClientState.get()
	local coins = if type(state.Coins) == "number" then state.Coins else 0
	local bag = if type(state.bag) == "number" then state.bag else 0
	local cap = getSporeCap(state)
	local spore = if type(state.spore) == "number" then state.spore else cap
	local frac = if cap > 0 then math.clamp(spore / cap, 0, 1) else 0

	amberLabel.Text = ("%s: %s"):format(Strings.coins, Format.short(coins))
	gemLabel.Text = ("%s: %s"):format(Strings.gems, Format.short(if type(state.Gems) == "number" then state.Gems else 0))
	bagLabel.Text = ("Bag: %s"):format(Format.short(bag))

	sporeFill.Size = UDim2.fromScale(frac, 1)
	local statusTag = "OK"
	if frac < Economy.recall.red_spore_frac then
		statusTag = "RED"
	elseif frac < 0.5 then
		statusTag = "LOW"
	end
	sporeFill.BackgroundColor3 = Style.sporeColor(frac, Economy.recall.red_spore_frac)
	sporeLabel.Text = ("%s %s %s/%s"):format(
		statusTag,
		Strings.spore,
		Format.short(math.ceil(spore)),
		Format.short(math.ceil(cap))
	)

	local root = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	returnTick.Visible = inLane and root ~= nil
	returnCaption.Visible = returnTick.Visible
	if returnTick.Visible then
		local tickFrac = returnFrac(root.Position.X / Economy.units.studs_per_m, cap)
		returnTick.Position = UDim2.fromScale(tickFrac, 0)
		-- Anchor follows the tick so the caption never sticks out past either end of the bar.
		returnCaption.AnchorPoint = Vector2.new(tickFrac, 0)
		returnCaption.Position = UDim2.fromScale(tickFrac, 1)
	end

	recallButton.Visible = inLane and cap > 0 and spore < cap * Economy.recall.red_spore_frac

	if inLane then
		upgradesOpen = false
	elseif pendingAutoOpen then
		pendingAutoOpen = false
		if collapseCount < MAX_AUTO_COLLAPSES and state.autoDelve ~= "on" then
			upgradesOpen = true
		end
	end

	upgradesToggle.Visible = (not inLane) and (not upgradesOpen)
	upgradesPanel.Visible = (not inLane) and upgradesOpen
	refreshRebirthCard(state, coins)

	if upgradesPanel.Visible then
		local sorted = Hud.sortCards(state)
		for order, entry in sorted do
			local view = cardViews[entry.card]
			view.frame.LayoutOrder = order
			view.title.Text = ("%s  Lv.%d"):format(CARD_LABELS[entry.card], entry.level)
			if entry.isMaxed then
				view.price.Text = "MAX"
				view.buyOne.Visible = false
				view.buyMax.Visible = false
			else
				view.price.Text = Format.short(entry.price)
				view.buyOne.Visible = true
				view.buyMax.Visible = true
				view.buyOne.Text = "Buy"
				local maxCount = Formulas.buyMax(entry.card, entry.level, coins)
				view.buyMax.Text = if maxCount > 1 then ("Max ×%d"):format(maxCount) else "Buy Max"
				Style.setEnabled(view.buyOne, entry.affordable, Style.colors.primary)
				Style.setEnabled(view.buyMax, maxCount > 0, Style.colors.primary)
			end
		end
	end
end

local function buildRebirthCard(parent)
	local frame = Instance.new("Frame")
	frame.Name = "RebirthCard"
	frame.LayoutOrder = #CARD_KEYS + 1
	frame.AutomaticSize = Enum.AutomaticSize.Y
	frame.Size = UDim2.fromScale(1, 0)
	frame.Visible = false
	frame.Parent = parent
	Style.card(frame, Theme.sizes.paddingPx)

	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, Theme.sizes.cardTextGapPx)
	layout.Parent = frame

	local function line(name, order, text, font, color)
		local label = makeLabel(frame, name, text, font, Theme.sizes.bodyTextPx, color)
		label.LayoutOrder = order
		label.AutomaticSize = Enum.AutomaticSize.Y
		label.Size = UDim2.fromScale(1, 0)
		label.TextWrapped = true
		label.TextXAlignment = Enum.TextXAlignment.Left
		return label
	end

	local title = line("Title", 1, Strings.rebirth, Theme.fonts.title, Style.colors.text)
	title.AutoLocalize = false -- "Rebirth N"
	local gain = line("Gain", 2, "", Theme.fonts.body, Style.colors.text)
	gain.AutoLocalize = false
	line(
		"Resets",
		3,
		Strings.rebirth_resets:format(Strings.coins, Strings.blade_tier, Strings.dojo),
		Theme.fonts.body,
		Style.colors.mutedText
	)
	local price = line("Price", 4, "", Theme.fonts.body, Style.colors.coins)
	price.AutoLocalize = false

	local button = makeButton(frame, "Rebirth", Strings.rebirth, Style.colors.disabled, 0, Theme.sizes.buyBtnHeightPx)
	button.LayoutOrder = 5
	button.Size = UDim2.new(1, 0, 0, Theme.sizes.buyBtnHeightPx)

	local rebirthRemote = Remotes.get("Rebirth")
	button.Activated:Connect(function()
		if not button.Active or isPlayerInLane() then
			return
		end
		-- A Rebirth wipes the run, so the first tap only arms the button.
		if rebirthArmed then
			rebirthArmed = false
			Audio.play("buy")
			rebirthRemote:FireServer()
		else
			rebirthArmed = true
		end
		refreshUi(false)
	end)

	rebirthView = {
		frame = frame,
		title = title,
		gain = gain,
		price = price,
		button = button,
	}
end

local function buildUi()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	gui = Instance.new("ScreenGui")
	gui.Name = "Hud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Parent = playerGui

	uiScale = Instance.new("UIScale")
	uiScale.Parent = gui

	-- Top bar (kept compact in the top 40% of the viewport)
	topBar = Instance.new("Frame")
	topBar.Name = "TopBar"
	topBar.AnchorPoint = Vector2.new(0.5, 0)
	topBar.Position = UDim2.new(0.5, 0, 0, Theme.sizes.paddingPx)
	topBar.AutomaticSize = Enum.AutomaticSize.XY
	topBar.Size = UDim2.fromOffset(0, Theme.sizes.topBarHeightPx)
	topBar.Parent = gui
	Style.panel(topBar, Theme.sizes.paddingPx)

	local topLayout = Instance.new("UIListLayout")
	topLayout.FillDirection = Enum.FillDirection.Horizontal
	topLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	topLayout.SortOrder = Enum.SortOrder.LayoutOrder
	topLayout.Padding = UDim.new(0, Style.space.m)
	topLayout.Parent = topBar

	-- Amber bead: marks the coin count.
	local bead = Instance.new("Frame")
	bead.Name = "AmberBead"
	bead.LayoutOrder = 1
	bead.Size = UDim2.fromOffset(Style.space.m, Style.space.m)
	bead.Rotation = 45
	bead.BackgroundColor3 = Style.colors.coins
	bead.BorderSizePixel = 0
	bead.Parent = topBar
	Style.corner(bead, Style.space.xs)

	amberLabel = makeLabel(topBar, "AmberLabel", Strings.coins .. ": 0", Theme.fonts.title, Theme.sizes.titleTextPx, Style.colors.coins)
	amberLabel.AutoLocalize = false -- currency count
	amberLabel.LayoutOrder = 2

	-- Gem diamond: marks the gem count.
	local gemBead = Instance.new("Frame")
	gemBead.Name = "GemBead"
	gemBead.LayoutOrder = 3
	gemBead.Size = bead.Size
	gemBead.Rotation = bead.Rotation
	gemBead.BackgroundColor3 = Theme.colors.gems
	gemBead.BorderSizePixel = 0
	gemBead.Parent = topBar
	Style.corner(gemBead, Style.space.xs)
	gemLabel = makeLabel(topBar, "GemLabel", Strings.gems .. ": 0", Theme.fonts.title, Theme.sizes.titleTextPx, Theme.colors.gems)
	gemLabel.AutoLocalize = false -- currency count
	gemLabel.LayoutOrder = 4

	bagLabel = makeLabel(topBar, "BagLabel", "Bag: 0", Theme.fonts.body, Theme.sizes.bodyTextPx, Style.colors.text)
	bagLabel.AutoLocalize = false -- bag count
	bagLabel.LayoutOrder = 5

	local sporeTrack = Instance.new("Frame")
	sporeTrack.Name = "SporeTrack"
	sporeTrack.Size = UDim2.fromOffset(Theme.sizes.sporeBarWidthPx, Theme.sizes.sporeBarHeightPx)
	sporeTrack.LayoutOrder = 6
	sporeTrack.BackgroundColor3 = Style.colors.track
	sporeTrack.Parent = topBar
	Style.corner(sporeTrack)
	Style.stroke(sporeTrack)

	sporeFill = Instance.new("Frame")
	sporeFill.Name = "SporeFill"
	sporeFill.Size = UDim2.fromScale(1, 1)
	sporeFill.BackgroundColor3 = Style.colors.sporeSafe
	sporeFill.BorderSizePixel = 0
	sporeFill.Parent = sporeTrack
	Style.corner(sporeFill)

	sporeLabel = Instance.new("TextLabel")
	sporeLabel.Name = "SporeLabel"
	sporeLabel.BackgroundTransparency = 1
	sporeLabel.Size = UDim2.fromScale(1, 1)
	Style.text(sporeLabel, "title")
	sporeLabel.TextSize = Theme.sizes.bodyTextPx
	sporeLabel.TextStrokeColor3 = Style.colors.stroke
	sporeLabel.TextStrokeTransparency = 0 -- the fill behind it changes colour
	sporeLabel.Text = "OK Spore 25/25"
	sporeLabel.AutoLocalize = false -- Spore numbers
	sporeLabel.ZIndex = 2
	sporeLabel.Parent = sporeTrack

	returnTick = Instance.new("Frame")
	returnTick.Name = "ReturnTick"
	returnTick.AnchorPoint = Vector2.new(0.5, 0)
	returnTick.Size = UDim2.new(0, Theme.sizes.returnTickPx, 1, 0)
	returnTick.BackgroundColor3 = Theme.colors.text
	returnTick.BorderSizePixel = 0
	returnTick.Visible = false
	returnTick.Parent = sporeTrack

	returnCaption = makeLabel(sporeTrack, "ReturnCaption", "Return", Theme.fonts.body, Theme.sizes.minTextPx, Theme.colors.text)
	returnCaption.Visible = false

	comboLabel = makeLabel(gui, "ComboBadge", "", Theme.fonts.title, Theme.combo.textPx, Theme.colors.coins)
	comboLabel.AutoLocalize = false -- combo count
	comboLabel.AnchorPoint = Vector2.new(0.5, 0)
	comboLabel.TextStrokeColor3 = Theme.colors.stroke
	comboLabel.Visible = false

	-- Recall touch button (only visible when Spore < 30% in the lane)
	local feePct = math.floor(Economy.recall.tap_fee * 100)
	recallButton = makeButton(
		gui,
		"RecallButton",
		("%s\n-%d%%"):format(Strings.recall, feePct),
		Style.colors.danger,
		Theme.sizes.recallSizePx,
		Theme.sizes.recallSizePx
	)
	recallButton.AutoLocalize = false -- shows the tap fee percent
	recallButton.AnchorPoint = Vector2.new(1, 1)
	recallButton.Position = UDim2.new(1, Theme.sizes.recallOffsetX, 1, Theme.sizes.recallOffsetY)
	recallButton.Visible = false
	Input.bindTouchButton("Recall", recallButton)

	-- Hub-only Upgrades toggle button
	upgradesToggle = makeButton(
		gui,
		"UpgradesToggle",
		"Upgrades",
		Style.colors.secondary,
		Theme.sizes.upgradesToggleWidthPx,
		Theme.sizes.minTouchPx
	)
	upgradesToggle.AnchorPoint = Vector2.new(1, 0)
	upgradesToggle.Position = UDim2.new(1, Theme.sizes.upgradesOffsetX, 0, Theme.sizes.paddingPx)
	upgradesToggle.Activated:Connect(function()
		if isPlayerInLane() then
			return
		end
		upgradesOpen = not upgradesOpen
		if not upgradesOpen then
			collapseCount += 1
		end
		refreshUi(false)
	end)

	-- Hub-only Upgrades side panel (right edge below topBar, fitted to remaining viewport height)
	upgradesPanel = Instance.new("Frame")
	upgradesPanel.Name = "UpgradesPanel"
	upgradesPanel.AnchorPoint = Vector2.new(1, 0)
	upgradesPanel.Visible = false
	upgradesPanel.Parent = gui
	Style.panel(upgradesPanel, Theme.sizes.paddingPx)
	layoutUpgradesPanel()

	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutUpgradesPanel)
	topBar:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutUpgradesPanel)

	local panelLayout = Instance.new("UIListLayout")
	panelLayout.FillDirection = Enum.FillDirection.Vertical
	panelLayout.SortOrder = Enum.SortOrder.LayoutOrder
	panelLayout.Padding = UDim.new(0, Theme.sizes.gapPx)
	panelLayout.Parent = upgradesPanel

	local header = Instance.new("Frame")
	header.Name = "Header"
	header.LayoutOrder = 0
	header.BackgroundTransparency = 1
	header.Size = UDim2.new(1, 0, 0, Theme.sizes.closeSizePx)
	header.Parent = upgradesPanel

	local headerTitle = makeLabel(header, "Title", "Upgrades", Theme.fonts.title, Theme.sizes.titleTextPx, Style.colors.text)
	headerTitle.AnchorPoint = Vector2.new(0, 0.5)
	headerTitle.Position = UDim2.fromScale(0, 0.5)

	local closeBtn = makeButton(header, "CloseButton", "X", Style.colors.secondary, Theme.sizes.closeSizePx, Theme.sizes.closeSizePx)
	closeBtn.AnchorPoint = Vector2.new(1, 0.5)
	closeBtn.Position = UDim2.fromScale(1, 0.5)
	closeBtn.Activated:Connect(function()
		upgradesOpen = false
		collapseCount += 1
		refreshUi(isPlayerInLane())
	end)

	local cardsScroll = Instance.new("ScrollingFrame")
	cardsScroll.Name = "CardsScroll"
	cardsScroll.LayoutOrder = 1
	cardsScroll.BackgroundTransparency = 1
	cardsScroll.BorderSizePixel = 0
	cardsScroll.Size = UDim2.new(1, 0, 1, -(Theme.sizes.closeSizePx + Theme.sizes.gapPx))
	cardsScroll.CanvasSize = UDim2.fromOffset(0, 0)
	cardsScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	cardsScroll.ScrollingDirection = Enum.ScrollingDirection.Y
	cardsScroll.ScrollBarThickness = Theme.sizes.scrollBarPx
	cardsScroll.ScrollBarImageColor3 = Style.colors.mutedText
	cardsScroll.ClipsDescendants = true
	cardsScroll.Parent = upgradesPanel

	local scrollPad = Instance.new("UIPadding")
	scrollPad.PaddingRight = UDim.new(0, Theme.sizes.scrollBarPx + 2)
	scrollPad.Parent = cardsScroll

	local cardsLayout = Instance.new("UIListLayout")
	cardsLayout.FillDirection = Enum.FillDirection.Vertical
	cardsLayout.SortOrder = Enum.SortOrder.LayoutOrder
	cardsLayout.Padding = UDim.new(0, Theme.sizes.gapPx)
	cardsLayout.Parent = cardsScroll

	local btnRowWidth = Theme.sizes.buyOneWidthPx + Theme.sizes.gapPx + Theme.sizes.buyBtnWidthPx
	local buyRemote = Remotes.get("BuyUpgrade")
	for _, card in CARD_KEYS do
		local cardFrame = Instance.new("Frame")
		cardFrame.Name = "Card_" .. card
		cardFrame.AutomaticSize = Enum.AutomaticSize.Y
		cardFrame.Size = UDim2.fromScale(1, 0)
		cardFrame.Parent = cardsScroll
		Style.card(cardFrame, Theme.sizes.paddingPx)

		local cardLayout = Instance.new("UIListLayout")
		cardLayout.FillDirection = Enum.FillDirection.Horizontal
		cardLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		cardLayout.SortOrder = Enum.SortOrder.LayoutOrder
		cardLayout.Padding = UDim.new(0, Theme.sizes.gapPx)
		cardLayout.Parent = cardFrame

		local infoCol = Instance.new("Frame")
		infoCol.Name = "InfoCol"
		infoCol.LayoutOrder = 1
		infoCol.BackgroundTransparency = 1
		infoCol.AutomaticSize = Enum.AutomaticSize.Y
		infoCol.Size = UDim2.new(1, -(btnRowWidth + Theme.sizes.gapPx), 0, 0)
		infoCol.Parent = cardFrame

		local infoLayout = Instance.new("UIListLayout")
		infoLayout.FillDirection = Enum.FillDirection.Vertical
		infoLayout.SortOrder = Enum.SortOrder.LayoutOrder
		infoLayout.Padding = UDim.new(0, Theme.sizes.cardTextGapPx)
		infoLayout.Parent = infoCol

		local titleLbl = makeLabel(infoCol, "Title", CARD_LABELS[card], Theme.fonts.title, Theme.sizes.bodyTextPx, Style.colors.text)
		titleLbl.AutoLocalize = false -- "Name  Lv.N"
		titleLbl.LayoutOrder = 1
		titleLbl.TextXAlignment = Enum.TextXAlignment.Left

		local priceLbl = makeLabel(infoCol, "Price", "0", Theme.fonts.body, Theme.sizes.bodyTextPx, Style.colors.coins)
		priceLbl.AutoLocalize = false -- price in Amber
		priceLbl.LayoutOrder = 2
		priceLbl.TextXAlignment = Enum.TextXAlignment.Left

		local btnRow = Instance.new("Frame")
		btnRow.Name = "ButtonRow"
		btnRow.LayoutOrder = 2
		btnRow.BackgroundTransparency = 1
		btnRow.Size = UDim2.fromOffset(btnRowWidth, Theme.sizes.buyBtnHeightPx)
		btnRow.Parent = cardFrame

		local btnLayout = Instance.new("UIListLayout")
		btnLayout.FillDirection = Enum.FillDirection.Horizontal
		btnLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
		btnLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		btnLayout.SortOrder = Enum.SortOrder.LayoutOrder
		btnLayout.Padding = UDim.new(0, Theme.sizes.gapPx)
		btnLayout.Parent = btnRow

		local buyOne = makeButton(btnRow, "BuyOne", "Buy", Style.colors.primary, Theme.sizes.buyOneWidthPx, Theme.sizes.buyBtnHeightPx)
		buyOne.LayoutOrder = 1
		local buyMax = makeButton(btnRow, "BuyMax", "Buy Max", Style.colors.primary, Theme.sizes.buyBtnWidthPx, Theme.sizes.buyBtnHeightPx)
		buyMax.AutoLocalize = false -- becomes "Max ×N"
		buyMax.LayoutOrder = 2

		buyOne.Activated:Connect(function()
			if buyOne.Active then
				Audio.play("buy")
			end
			buyRemote:FireServer(card, "one")
		end)
		buyMax.Activated:Connect(function()
			if buyMax.Active then
				Audio.play("buy")
			end
			buyRemote:FireServer(card, "max")
		end)

		cardViews[card] = {
			frame = cardFrame,
			title = titleLbl,
			price = priceLbl,
			buyOne = buyOne,
			buyMax = buyMax,
		}
	end

	buildRebirthCard(cardsScroll)
end

function Hud.start()
	if started then
		return
	end
	started = true

	buildUi()
	updateViewportScale()

	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateViewportScale)
	end

	local initial = ClientState.get()
	petSporeCap = PetsView.buffs(initial).sporeCap
	lastCoins = if type(initial.Coins) == "number" then initial.Coins else 0
	lastBag = if type(initial.bag) == "number" then initial.bag else 0
	lastInLane = isPlayerInLane()

	ClientState.Changed:Connect(function(state, patch)
		local newCoins = if type(state.Coins) == "number" then state.Coins else 0
		local newBag = if type(state.bag) == "number" then state.bag else 0

		if newBag > lastBag then
			Audio.play("coin_pickup")
		elseif lastBag > 0 and newBag == 0 and (newCoins > lastCoins or (patch and patch.recall ~= nil)) then
			-- Banked: bag cleared to 0 while Coins increased (or Recall succeeded).
			pendingAutoOpen = true
			Audio.play("bank")
		end

		lastCoins = newCoins
		lastBag = newBag
		if patch.Pets or patch.EquippedPets then
			petSporeCap = PetsView.buffs(state).sporeCap
		end
		if patch.combo then
			showCombo(patch.combo)
		end
		refreshUi(isPlayerInLane())
	end)

	RunService.Heartbeat:Connect(function()
		local inLane = isPlayerInLane()
		if inLane ~= lastInLane then
			lastInLane = inLane
			refreshUi(inLane)
		end
	end)

	refreshUi(lastInLane)
end

function Hud.selfTest()
	Style.selfTest()
	PetsView.selfTest()
	assert(returnFrac(1, 25) < returnFrac(50, 25) and returnFrac(1e3, 25) == 1, "Hud.selfTest: return tick grows with depth, capped")

	-- Cheapest affordable on top; ties broken Blade, Lungs, Speed.
	local sorted1 = Hud.sortCards({
		Coins = 1000,
		Upgrades = { blade = 0, lungs = 0, speed = 0 },
	})
	assert(
		sorted1[1].card == "blade" and sorted1[2].card == "lungs" and sorted1[3].card == "speed",
		"Hud.selfTest: tie-break order should be blade, lungs, speed"
	)

	-- Affordable cheaper card beats expensive; unaffordable goes below affordable.
	local sorted2 = Hud.sortCards({
		Coins = Formulas.cost("lungs", 0),
		Upgrades = { blade = 5, lungs = 0, speed = 1 },
	})
	assert(sorted2[1].card == "lungs" and sorted2[1].affordable, "Hud.selfTest: affordable lungs should be first")
	assert(sorted2[#sorted2].card == "blade" and not sorted2[#sorted2].affordable, "Hud.selfTest: unaffordable blade should be last")

	-- Maxed Speed sorts at the bottom even when other cards are unaffordable.
	local sorted3 = Hud.sortCards({
		Coins = 0,
		Upgrades = { blade = 2, lungs = 1, speed = Economy.speed_max },
	})
	assert(sorted3[3].card == "speed" and sorted3[3].isMaxed, "Hud.selfTest: maxed speed must sort at the bottom")
end

return Hud
