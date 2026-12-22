-- M2 HUD: top bar (Amber, Bag, Spore), Recall touch button, and hub Upgrades side panel (GDD 06).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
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
local Audio = require(Client:WaitForChild("Audio"))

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
local bagLabel = nil
local sporeFill = nil
local sporeLabel = nil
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

local function addCorner(parent, scale, offset)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(scale or 0, offset or 0)
	corner.Parent = parent
	return corner
end

local function addStroke(parent)
	local stroke = Instance.new("UIStroke")
	stroke.Color = Theme.colors.stroke
	stroke.Thickness = Theme.sizes.strokePx
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
	return stroke
end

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

local function makeButton(parent, name, text, bgColor, width, height)
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.AutoButtonColor = true
	btn.Size = UDim2.fromOffset(math.max(Theme.sizes.minTouchPx, width), math.max(Theme.sizes.minTouchPx, height))
	btn.BackgroundColor3 = bgColor
	btn.Font = Theme.fonts.title
	btn.TextSize = Theme.sizes.bodyTextPx
	btn.TextColor3 = Theme.colors.text
	btn.Text = text
	btn.Parent = parent
	addCorner(btn, Theme.sizes.cornerScale, 0)
	addStroke(btn)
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
	return Formulas.sporeCap(lungs, sporeMult)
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
	rebirthView.button.BackgroundColor3 = if not affordable
		then Theme.colors.disabled
		elseif rebirthArmed then Theme.colors.close
		else Theme.colors.buy
	rebirthView.button.Active = affordable
	rebirthView.button.AutoButtonColor = affordable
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
	bagLabel.Text = ("Bag: %s"):format(Format.short(bag))

	sporeFill.Size = UDim2.fromScale(frac, 1)
	local statusTag = "OK"
	local fillColor = Theme.colors.sporeSafe
	if frac < Economy.recall.red_spore_frac then
		statusTag = "RED"
		fillColor = Theme.colors.sporeDanger
	elseif frac < 0.5 then
		statusTag = "LOW"
		fillColor = Theme.colors.sporeWarn
	end
	sporeFill.BackgroundColor3 = fillColor
	sporeLabel.Text = ("%s %s %s/%s"):format(
		statusTag,
		Strings.spore,
		Format.short(math.ceil(spore)),
		Format.short(math.ceil(cap))
	)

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
				view.buyOne.BackgroundColor3 = if entry.affordable then Theme.colors.buy else Theme.colors.disabled
				view.buyMax.BackgroundColor3 = if maxCount > 0 then Theme.colors.buy else Theme.colors.disabled
				view.buyOne.Active = entry.affordable
				view.buyMax.Active = maxCount > 0
				view.buyOne.AutoButtonColor = entry.affordable
				view.buyMax.AutoButtonColor = maxCount > 0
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
	frame.BackgroundColor3 = Theme.colors.card
	frame.Visible = false
	frame.Parent = parent
	addCorner(frame, 0, Theme.sizes.panelCornerPx)

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, Theme.sizes.paddingPx)
	pad.PaddingRight = UDim.new(0, Theme.sizes.paddingPx)
	pad.PaddingTop = UDim.new(0, Theme.sizes.paddingPx)
	pad.PaddingBottom = UDim.new(0, Theme.sizes.paddingPx)
	pad.Parent = frame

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

	local title = line("Title", 1, Strings.rebirth, Theme.fonts.title, Theme.colors.text)
	local gain = line("Gain", 2, "", Theme.fonts.body, Theme.colors.text)
	line(
		"Resets",
		3,
		("Resets %s, upgrades, zones, %s and best depth (%s pays less until you dig deep again). Keeps heroes, Gems, Crystals and passes."):format(
			Strings.coins,
			Strings.blade_tier,
			Strings.dojo
		),
		Theme.fonts.body,
		Theme.colors.mutedText
	)
	local price = line("Price", 4, "", Theme.fonts.body, Theme.colors.coins)

	local button = makeButton(frame, "Rebirth", Strings.rebirth, Theme.colors.disabled, 0, Theme.sizes.buyBtnHeightPx)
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
	topBar.BackgroundColor3 = Theme.colors.panel
	topBar.BackgroundTransparency = Theme.sizes.panelTransparency
	topBar.Parent = gui
	addCorner(topBar, 0, Theme.sizes.panelCornerPx)
	addStroke(topBar)

	local topPad = Instance.new("UIPadding")
	topPad.PaddingLeft = UDim.new(0, Theme.sizes.paddingPx)
	topPad.PaddingRight = UDim.new(0, Theme.sizes.paddingPx)
	topPad.PaddingTop = UDim.new(0, Theme.sizes.paddingPx)
	topPad.PaddingBottom = UDim.new(0, Theme.sizes.paddingPx)
	topPad.Parent = topBar

	local topLayout = Instance.new("UIListLayout")
	topLayout.FillDirection = Enum.FillDirection.Horizontal
	topLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	topLayout.Padding = UDim.new(0, Theme.sizes.gapPx * 2)
	topLayout.Parent = topBar

	amberLabel = makeLabel(topBar, "AmberLabel", Strings.coins .. ": 0", Theme.fonts.title, Theme.sizes.titleTextPx, Theme.colors.coins)
	bagLabel = makeLabel(topBar, "BagLabel", "Bag: 0", Theme.fonts.body, Theme.sizes.bodyTextPx, Theme.colors.text)

	local sporeTrack = Instance.new("Frame")
	sporeTrack.Name = "SporeTrack"
	sporeTrack.Size = UDim2.fromOffset(Theme.sizes.sporeBarWidthPx, Theme.sizes.sporeBarHeightPx)
	sporeTrack.BackgroundColor3 = Theme.colors.track
	sporeTrack.ClipsDescendants = true
	sporeTrack.Parent = topBar
	addCorner(sporeTrack, 0, Theme.sizes.panelCornerPx)
	addStroke(sporeTrack)

	sporeFill = Instance.new("Frame")
	sporeFill.Name = "SporeFill"
	sporeFill.Size = UDim2.fromScale(1, 1)
	sporeFill.BackgroundColor3 = Theme.colors.sporeSafe
	sporeFill.BorderSizePixel = 0
	sporeFill.Parent = sporeTrack

	sporeLabel = Instance.new("TextLabel")
	sporeLabel.Name = "SporeLabel"
	sporeLabel.BackgroundTransparency = 1
	sporeLabel.Size = UDim2.fromScale(1, 1)
	sporeLabel.Font = Theme.fonts.body
	sporeLabel.TextSize = Theme.sizes.bodyTextPx
	sporeLabel.TextColor3 = Theme.colors.text
	sporeLabel.Text = "OK Spore 25/25"
	sporeLabel.ZIndex = 2
	sporeLabel.Parent = sporeTrack

	-- Recall touch button (only visible when Spore < 30% in the lane)
	local feePct = math.floor(Economy.recall.tap_fee * 100)
	recallButton = makeButton(
		gui,
		"RecallButton",
		("%s\n-%d%%"):format(Strings.recall, feePct),
		Theme.colors.sporeDanger,
		Theme.sizes.recallSizePx,
		Theme.sizes.recallSizePx
	)
	recallButton.AnchorPoint = Vector2.new(1, 1)
	recallButton.Position = UDim2.new(1, Theme.sizes.recallOffsetX, 1, Theme.sizes.recallOffsetY)
	recallButton.Visible = false
	Input.bindTouchButton("Recall", recallButton)

	-- Hub-only Upgrades toggle button
	upgradesToggle = makeButton(
		gui,
		"UpgradesToggle",
		"Upgrades",
		Theme.colors.panel,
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
	upgradesPanel.BackgroundColor3 = Theme.colors.panel
	upgradesPanel.BackgroundTransparency = Theme.sizes.panelTransparency
	upgradesPanel.Visible = false
	upgradesPanel.Parent = gui
	addCorner(upgradesPanel, 0, Theme.sizes.panelCornerPx)
	addStroke(upgradesPanel)
	layoutUpgradesPanel()

	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutUpgradesPanel)
	topBar:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutUpgradesPanel)

	local panelPad = Instance.new("UIPadding")
	panelPad.PaddingLeft = UDim.new(0, Theme.sizes.paddingPx)
	panelPad.PaddingRight = UDim.new(0, Theme.sizes.paddingPx)
	panelPad.PaddingTop = UDim.new(0, Theme.sizes.paddingPx)
	panelPad.PaddingBottom = UDim.new(0, Theme.sizes.paddingPx)
	panelPad.Parent = upgradesPanel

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

	local headerTitle = makeLabel(header, "Title", "Upgrades", Theme.fonts.title, Theme.sizes.titleTextPx, Theme.colors.text)
	headerTitle.AnchorPoint = Vector2.new(0, 0.5)
	headerTitle.Position = UDim2.fromScale(0, 0.5)

	local closeBtn = makeButton(header, "CloseButton", "X", Theme.colors.close, Theme.sizes.closeSizePx, Theme.sizes.closeSizePx)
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
	cardsScroll.ScrollBarImageColor3 = Theme.colors.mutedText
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
		cardFrame.BackgroundColor3 = Theme.colors.card
		cardFrame.Parent = cardsScroll
		addCorner(cardFrame, 0, Theme.sizes.panelCornerPx)

		local cardPad = Instance.new("UIPadding")
		cardPad.PaddingLeft = UDim.new(0, Theme.sizes.paddingPx)
		cardPad.PaddingRight = UDim.new(0, Theme.sizes.paddingPx)
		cardPad.PaddingTop = UDim.new(0, Theme.sizes.paddingPx)
		cardPad.PaddingBottom = UDim.new(0, Theme.sizes.paddingPx)
		cardPad.Parent = cardFrame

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

		local titleLbl = makeLabel(infoCol, "Title", CARD_LABELS[card], Theme.fonts.title, Theme.sizes.bodyTextPx, Theme.colors.text)
		titleLbl.LayoutOrder = 1
		titleLbl.TextXAlignment = Enum.TextXAlignment.Left

		local priceLbl = makeLabel(infoCol, "Price", "0", Theme.fonts.body, Theme.sizes.bodyTextPx, Theme.colors.coins)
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

		local buyOne = makeButton(btnRow, "BuyOne", "Buy", Theme.colors.buy, Theme.sizes.buyOneWidthPx, Theme.sizes.buyBtnHeightPx)
		buyOne.LayoutOrder = 1
		local buyMax = makeButton(btnRow, "BuyMax", "Buy Max", Theme.colors.buy, Theme.sizes.buyBtnWidthPx, Theme.sizes.buyBtnHeightPx)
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
