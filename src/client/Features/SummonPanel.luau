-- Summon window: hourly banner, Bonus Roll tracker, Elixir / Auto-Summon / Auto-Convert toggles, the odds modal,
-- and the reveal on SummonResult (GDD 03, 06).
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Heroes = require(Shared:WaitForChild("Config"):WaitForChild("Heroes"))
local Strings = require(Shared:WaitForChild("Config"):WaitForChild("Strings"))
local Format = require(Shared:WaitForChild("Format"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SummonOdds = require(Shared:WaitForChild("SummonOdds"))

local Client = script.Parent.Parent
local ClientState = require(Client:WaitForChild("ClientState"))
local Theme = require(Client:WaitForChild("Theme"))
local Style = require(Client:WaitForChild("Style"))
local HubMenu = require(script.Parent:WaitForChild("HubMenu"))
local SummonReveal = require(script.Parent:WaitForChild("SummonReveal"))

local S = Strings.summon
local TH = Theme.summon
local COUNTS = { 1, 10 }
local CURRENCIES = {
	{ key = "gems", stateKey = "Gems", name = Strings.gems },
	{ key = "crystals", stateKey = "Crystals", name = Strings.crystals },
}
local WATCHED = {
	"Gems", "Crystals", "Pity", "Rebirths", "Passes", "Potions", "paidLuckUntil", "megaPodLuckUntil", "restricted",
	"SummonCount", "Elixirs", "AutoConvert", "Heroes",
}

-- Auto-Summon stops on this rarity and above; Auto-Convert has a toggle for every rarity below it.
local STOP_RARITY = #Economy.odds
local CONVERT_KEYS = {}
for i, row in Economy.odds do
	if row[1] == "Mythic" then
		STOP_RARITY = i
	end
end
for i, row in Economy.odds do
	if i < STOP_RARITY then
		table.insert(CONVERT_KEYS, { key = row[1]:lower(), rarity = i })
	end
end

local SummonPanel = {}

local window, list, details, detailsList, status
local featuredLabel, bannerLabels, bonusLabel, pityLabel, elixirButton, autoButton, convertButtons
local buttons = {}
local busy = false
local revealQueue = {}
local revealing = false
local elixirOn, autoOn = false, false
local lastBuy = { currency = "gems", count = 1 }
local before, gotResult -- owned heroes before the call, and whether its SummonResult arrived (Auto-Summon stop rules)
local glow, glowing
local lastSecond, lastHour = -1, -1

-- 4 significant digits, as GDD 03 asks: 0.6660 of a percent reads 0.6660.
function SummonPanel.percent(p)
	local value = p * 100
	if value <= 0 then
		return "0%"
	end
	local decimals = math.max(0, 3 - math.floor(math.log10(value)))
	return string.format("%." .. decimals .. "f%%", value)
end

local function uniqueHeroes(state)
	local seen, count = {}, 0
	for _, entry in state.Heroes or {} do
		if not seen[entry.heroId] then
			seen[entry.heroId] = true
			count += 1
		end
	end
	return count
end

local function ownedSet(state)
	local set = {}
	for _, entry in state.Heroes or {} do
		set[entry.heroId] = true
	end
	return set
end

-- Luck of the NEXT roll: the bonus and an Elixir switched on count.
local function currentLuck(state)
	local now = Workspace:GetServerTimeNow()
	local passes = state.Passes or {}
	local potions = state.Potions or {}
	local paidOk = state.restricted == false
	local potionAdd = 0
	for key, row in Economy.potions do
		-- Potions[key] is an end time on GetServerTimeNow (DailyShop writes max(now, end) + seconds).
		if type(row) == "table" and (potions[key] or 0) > now then
			potionAdd = math.max(potionAdd, row.luck_add)
		end
	end
	local serverAdd = 0
	if (state.paidLuckUntil or 0) > now then
		serverAdd += Economy.server_luck.luck_add
	end
	if (state.megaPodLuckUntil or 0) > now then
		serverAdd += Economy.megapod.reward_luck_add
	end
	-- shortcut: no event luck, pet luck or Blood Bloom Shiny rate; add them when LiveOps / Pets send them to the client.
	local luck = SummonOdds.finalLuck({
		rebirths = state.Rebirths,
		indexAdd = SummonOdds.indexLuck(uniqueHeroes(state)),
		potionAdd = potionAdd,
		serverAdd = serverAdd,
		bonus = SummonOdds.isBonusRoll(state.SummonCount or 0),
		elixir = if elixirOn and paidOk and (state.Elixirs or 0) >= 1 then Economy.summon.elixir_luck else 0,
		lucky = passes.lucky and paidOk,
		vip = passes.vip and paidOk,
	})
	return luck
end

local function currentBanner()
	return SummonOdds.banner(SummonOdds.bannerHour(Workspace:GetServerTimeNow()))
end

local function renderDetails(state)
	HubMenu.clear(detailsList)
	local order = 0
	local function line(text, color, font)
		order += 1
		local label = HubMenu.label(detailsList, text, color, font)
		label.AutoLocalize = false -- odds, luck and timers
		label.LayoutOrder = order
		return label
	end

	local luck = currentLuck(state)
	local bonusNext = SummonOdds.isBonusRoll(state.SummonCount or 0)
	local elixirNext = elixirOn and (state.Elixirs or 0) >= 1 and state.restricted == false
	line(S.luck:format(luck, (if bonusNext then S.luckBonus else "") .. (if elixirNext then S.luckElixir else "")), Style.colors.coins, Theme.fonts.title)
	local pity = state.Pity or { leg = 0, myth = 0 }
	line(S.pity:format(
		math.max(1, Economy.pity_legendary - pity.leg), Economy.pity_legendary,
		math.max(1, Economy.pity_mythic - pity.myth), Economy.pity_mythic
	))
	local bonusEvery = Economy.summon.bonus_every
	line(S.bonusPity:format(bonusEvery - (state.SummonCount or 0) % bonusEvery, bonusEvery))
	line(S.shiny:format(Strings.shiny, SummonOdds.formatOdds(SummonOdds.shinyChance())))
	local split = Economy.summon.banner
	line(S.bannerSplit:format(SummonOdds.formatOdds(split.center), SummonOdds.formatOdds(split.side)), Style.colors.mutedText)

	local banner = currentBanner()
	local odds, shares = SummonOdds.odds(luck), SummonOdds.heroShares(luck, banner)
	local ids = {}
	for id in shares do
		table.insert(ids, id)
	end
	table.sort(ids)
	for rarity, chance in odds do
		line(("%s %s"):format(Strings.rarities[rarity], SummonOdds.formatOdds(chance)), Theme.colors.rarity[Economy.odds[rarity][1]], Theme.fonts.title)
		for _, id in ids do
			if Heroes[id].rarity == rarity then
				local tag = if id == banner.center or id == banner.left or id == banner.right then "★ " else ""
				line(("   %s%s %s"):format(tag, Heroes[id].name, SummonOdds.formatOdds(shares[id])), Style.colors.mutedText)
			end
		end
	end
	line(S.disclaimer, Style.colors.mutedText).AutoLocalize = true -- static sentence stays translatable
end

local function paint(button, label, on)
	button.Text = ("%s\n%s"):format(label, if on then S.on else S.off)
	HubMenu.setEnabled(button, true, if on then Style.colors.primary else Style.colors.secondary)
end

local function setGlow(on)
	if on == glowing then
		return
	end
	glowing = on
	if on and not GuiService.ReducedMotionEnabled then
		glow:Play()
	else
		glow:Cancel()
		bonusLabel.TextColor3 = if on then TH.glowColor else Style.colors.text
	end
end

local function refreshButtons(state)
	window.heading.Text = ("Summon · %s %s"):format(Format.short(state.Gems or 0), Strings.gems)
		.. (if state.restricted == false then (" · %s %s"):format(Format.short(state.Crystals or 0), Strings.crystals) else "")
	for _, entry in buttons do
		-- Fail closed: Crystals are hidden unless the server said the player is not restricted.
		entry.button.Visible = entry.currency.key ~= "crystals" or state.restricted == false
		local affordable = (state[entry.currency.stateKey] or 0) >= Economy.summon_cost * entry.count
		HubMenu.setEnabled(entry.button, affordable and not busy and not autoOn, Style.colors.primary)
	end
end

local function refreshTrackers(state)
	local count = state.SummonCount or 0
	local bonusEvery = Economy.summon.bonus_every
	local bonusNow = SummonOdds.isBonusRoll(count)
	bonusLabel.Text = if bonusNow then S.bonusNow else S.bonusIn:format(bonusEvery - count % bonusEvery)
	setGlow(bonusNow)
	local pity = state.Pity or { leg = 0, myth = 0 }
	pityLabel.Text = S.pity:format(
		math.max(1, Economy.pity_legendary - pity.leg), Economy.pity_legendary,
		math.max(1, Economy.pity_mythic - pity.myth), Economy.pity_mythic
	)

	local elixirs = state.Elixirs or 0
	if elixirs < 1 then
		elixirOn = false
	end
	elixirButton.Visible = elixirs >= 1 and state.restricted == false
	paint(elixirButton, S.elixir:format(elixirs), elixirOn)
	paint(autoButton, S.autoSummon, autoOn)
	local convert = state.AutoConvert or {}
	for _, entry in convertButtons do
		paint(entry.button, Strings.rarities[entry.rarity], convert[entry.key] == true)
	end
end

local function refresh()
	if window.isOpen() then
		local state = ClientState.get()
		refreshButtons(state)
		refreshTrackers(state)
		if details.Visible then
			renderDetails(state)
		end
	end
end

local function clock()
	local now = Workspace:GetServerTimeNow()
	local hour = SummonOdds.bannerHour(now)
	local left = math.max(0, (hour + 1) * Economy.seconds_per_hour - math.floor(now))
	featuredLabel.Text = S.featured:format(("%02d:%02d"):format(left // 60, left % 60))
	if hour ~= lastHour then
		lastHour = hour
		local banner = SummonOdds.banner(hour)
		local color = Theme.colors.rarity[Economy.odds[banner.rarity][1]]
		for slot, id in { banner.left, banner.center, banner.right } do
			local label = bannerLabels[slot]
			label.Text = (if slot == 2 then "★ " else "") .. Heroes[id].name
			label.TextColor3 = if slot == 2 then Style.colors.coins else color
		end
		if details.Visible then
			renderDetails(ClientState.get())
		end
	end
end

local function stopAuto(message)
	if not autoOn then
		return
	end
	autoOn = false
	status.Text = message or ""
	refresh()
end

-- Yields. Returns true when the server took it (and, once it did, after its SummonResult arrived).
local function summon(currency, count)
	busy = true
	status.Text = S.busy
	refreshButtons(ClientState.get())
	local state = ClientState.get()
	before, gotResult = ownedSet(state), false
	local useElixir = elixirOn and (state.Elixirs or 0) >= 1
	local ok, result = pcall(function()
		return Remotes.get("Summon"):InvokeServer(currency, count, if useElixir then true else nil)
	end)
	busy = false
	local success = ok and type(result) == "table" and result.ok == true
	if success then
		status.Text = ""
		local waited = 0
		while not gotResult and waited < TH.resultWaitS do
			waited += task.wait()
		end
	else
		local reason = if ok and type(result) == "table" then result.err else nil
		status.Text = if reason then S.failedReason:format(tostring(reason)) else S.failed
	end
	before = nil
	refresh()
	return success
end

local function affordable(currency, count)
	for _, entry in CURRENCIES do
		if entry.key == currency then
			return (ClientState.get()[entry.stateKey] or 0) >= Economy.summon_cost * count
		end
	end
	return false
end

local function runAuto()
	task.spawn(function()
		while autoOn do
			if not affordable(lastBuy.currency, lastBuy.count) then
				stopAuto(S.autoFunds)
				return
			end
			if not summon(lastBuy.currency, lastBuy.count) then
				stopAuto(status.Text)
				return
			end
			while autoOn and revealing do
				task.wait(TH.autoPollS)
			end
			task.wait(TH.autoGapS)
		end
	end)
end

-- Uids of the `size` strongest heroes, strongest (the lead) first.
function SummonPanel.bestSquad(heroes, size)
	local sorted = table.clone(heroes)
	table.sort(sorted, function(a, b)
		local x, y = Formulas.heroBonus(a), Formulas.heroBonus(b)
		if x ~= y then
			return x > y
		end
		return a.uid < b.uid
	end)
	local uids = {}
	for i = 1, math.min(size, #sorted) do
		uids[i] = sorted[i].uid
	end
	return uids
end

local function equipBest()
	local state = ClientState.get()
	local extra = if state.Passes and state.Passes.extra_slot then Economy.passes.extra_slot.squad_add else 0
	Remotes.get("SetSquad"):FireServer(SummonPanel.bestSquad(state.Heroes or {}, Economy.squad_size + extra))
	status.Text = "Best squad equipped."
end

local function showNextReveal()
	local entry = table.remove(revealQueue, 1)
	if not entry then
		revealing = false
		return
	end
	revealing = true
	HubMenu.whenClear(function()
		local state = ClientState.get()
		local results = entry.results
		local skipAll = not entry.qa and ((state.Passes and state.Passes.skip_anim) or GuiService.ReducedMotionEnabled)
		local skipBelow = if entry.qa then 1 else (state.Settings and state.Settings.skipBelow) or Economy.skip_below_free_max
		local holdS = if autoOn and not entry.qa then Economy.summon.auto_hold_s else nil
		local pressed = SummonReveal.play(results, skipAll, skipBelow, holdS)
		if pressed == "stop" then
			stopAuto(S.autoStopped)
		elseif pressed == "equip" then
			equipBest()
		elseif pressed == "again" and not busy then
			task.spawn(summon, lastBuy.currency, lastBuy.count)
		end
		showNextReveal()
	end)
end

local function row(parent, order)
	local frame = Instance.new("Frame")
	frame.BackgroundTransparency = 1
	frame.LayoutOrder = order
	frame.Size = UDim2.new(1, 0, 0, Theme.sizes.minTouchPx)
	frame.Parent = parent
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, Theme.sizes.gapPx)
	layout.Parent = frame
	return frame
end

local function toggleButton(parent, order, onClick)
	local button = HubMenu.button(parent, "", Style.colors.secondary, TH.toggleWidthPx, Theme.sizes.minTouchPx)
	button.LayoutOrder = order
	button.Activated:Connect(onClick)
	return button
end

local function build()
	window = HubMenu.window("Summon")
	window.heading.AutoLocalize = false -- gem and crystal counts
	local right = TH.buttonColumnPx
	list = HubMenu.scroll(window.body, UDim2.new(1, -(right + Theme.sizes.gapPx), 1, 0))
	local order = 0
	local function nextOrder()
		order += 1
		return order
	end

	featuredLabel = HubMenu.label(list, "", Style.colors.mutedText, Theme.fonts.title)
	featuredLabel.AutoLocalize = false -- countdown
	featuredLabel.LayoutOrder = nextOrder()

	local banner = Instance.new("Frame")
	banner.BackgroundTransparency = 1
	banner.LayoutOrder = nextOrder()
	banner.Size = UDim2.new(1, 0, 0, TH.bannerLines * Theme.sizes.titleTextPx)
	banner.Parent = list
	local bannerLayout = Instance.new("UIListLayout")
	bannerLayout.FillDirection = Enum.FillDirection.Horizontal
	bannerLayout.SortOrder = Enum.SortOrder.LayoutOrder
	bannerLayout.Parent = banner
	bannerLabels = {}
	for slot = 1, 3 do
		local label = HubMenu.label(banner, "", Style.colors.text, Theme.fonts.title)
		label.AutoLocalize = false -- featured hero names
		label.AutomaticSize = Enum.AutomaticSize.None
		label.LayoutOrder = slot
		label.Size = UDim2.fromScale(1 / 3, 1)
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.TextYAlignment = Enum.TextYAlignment.Top
		bannerLabels[slot] = label
	end

	bonusLabel = HubMenu.label(list, "", Style.colors.text, Theme.fonts.title)
	bonusLabel.AutoLocalize = false -- bonus roll countdown
	bonusLabel.LayoutOrder = nextOrder()
	glow = TweenService:Create(
		bonusLabel,
		TweenInfo.new(TH.glowS, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ TextColor3 = TH.glowColor }
	)
	pityLabel = HubMenu.label(list, "", Style.colors.mutedText)
	pityLabel.AutoLocalize = false -- pity counts
	pityLabel.LayoutOrder = nextOrder()

	local toggles = row(list, nextOrder())
	elixirButton = toggleButton(toggles, 1, function()
		elixirOn = not elixirOn
		refresh()
	end)
	elixirButton.AutoLocalize = false -- shows the Elixir count
	autoButton = toggleButton(toggles, 2, function()
		if autoOn then
			stopAuto("")
		else
			autoOn = true
			status.Text = ""
			refresh()
			runAuto()
		end
	end)
	local detailsButton = HubMenu.button(toggles, S.details, Style.colors.secondary, TH.toggleWidthPx, Theme.sizes.minTouchPx)
	detailsButton.LayoutOrder = 3
	detailsButton.Activated:Connect(function()
		details.Visible = true
		renderDetails(ClientState.get())
	end)

	HubMenu.label(list, S.autoConvert, Style.colors.mutedText).LayoutOrder = nextOrder()
	local converts = row(list, nextOrder())
	convertButtons = {}
	for i, entry in CONVERT_KEYS do
		local button = toggleButton(converts, i, function()
			local on = not ((ClientState.get().AutoConvert or {})[entry.key] == true)
			Remotes.get("SetAutoConvert"):FireServer(entry.key, on)
		end)
		table.insert(convertButtons, { button = button, key = entry.key, rarity = entry.rarity })
	end

	local column = Instance.new("Frame")
	column.BackgroundTransparency = 1
	column.AnchorPoint = Vector2.new(1, 0)
	column.Position = UDim2.fromScale(1, 0)
	column.Size = UDim2.new(0, right, 1, 0)
	column.Parent = window.body

	local rowStep = Theme.sizes.minTouchPx + Theme.sizes.gapPx
	for r, currency in CURRENCIES do
		for col, count in COUNTS do
			local text = ("×%d\n%d %s"):format(count, Economy.summon_cost * count, currency.name)
			local button = HubMenu.button(column, text, Style.colors.primary, TH.buttonWidthPx, Theme.sizes.minTouchPx)
			button.AutoLocalize = false -- cost in currency
			button.Position = UDim2.fromOffset((col - 1) * (TH.buttonWidthPx + Theme.sizes.gapPx), (r - 1) * rowStep)
			button.Activated:Connect(function()
				if button.Active then
					lastBuy = { currency = currency.key, count = count }
					task.spawn(summon, currency.key, count)
				end
			end)
			table.insert(buttons, { button = button, currency = currency, count = count })
		end
	end

	status = HubMenu.label(column, "", Style.colors.coins)
	status.AutoLocalize = false -- result and error text
	status.Position = UDim2.fromOffset(0, #CURRENCIES * rowStep)

	-- Odds / Details modal over the whole body.
	details = Instance.new("Frame")
	details.BackgroundColor3 = Style.colors.panel
	details.BorderSizePixel = 0
	details.Active = true
	details.Size = UDim2.fromScale(1, 1)
	details.Visible = false
	details.Parent = window.body
	local back = HubMenu.button(details, S.close, Style.colors.secondary, TH.toggleWidthPx, Theme.sizes.minTouchPx)
	back.Activated:Connect(function()
		details.Visible = false
	end)
	local top = Theme.sizes.minTouchPx + Theme.sizes.gapPx
	detailsList = HubMenu.scroll(details, UDim2.new(1, 0, 1, -top), UDim2.fromOffset(0, top))
end

function SummonPanel.selfTest()
	assert(SummonPanel.percent(0.7444) == "74.44%", "SummonPanel: percent Rare")
	assert(SummonPanel.percent(0.000666) == "0.06660%", "SummonPanel: percent Secret")
	assert(SummonPanel.percent(0.01) == "1.000%", "SummonPanel: percent Shiny")
	assert(Economy.odds[STOP_RARITY][1] == "Mythic" and #CONVERT_KEYS == STOP_RARITY - 1, "SummonPanel: stop rarity")
	local squad = SummonPanel.bestSquad({
		{ uid = 1, rarity = 1 },
		{ uid = 2, rarity = 3 },
		{ uid = 3, rarity = 1, stars = 1 },
	}, 2)
	assert(#squad == 2 and squad[1] == 2 and squad[2] == 3, "SummonPanel: best squad")
end

function SummonPanel.start(_state)
	if RunService:IsStudio() then
		SummonPanel.selfTest()
	end
	build()
	HubMenu.register("Summon", "Summon", function()
		window.open()
		status.Text = ""
		details.Visible = false
		lastHour = -1
		clock()
		refresh()
	end)
	RunService.Heartbeat:Connect(function()
		if not window.isOpen() then
			if autoOn then
				stopAuto("")
			end
			return
		end
		if autoOn and not HubMenu.inHub() then
			stopAuto("")
		end
		local second = math.floor(Workspace:GetServerTimeNow())
		if second ~= lastSecond then
			lastSecond = second
			clock()
		end
	end)
	ClientState.Changed:Connect(function(_, patch)
		for _, key in WATCHED do
			if patch[key] ~= nil then
				refresh()
				return
			end
		end
	end)
	Remotes.get("SummonResult").OnClientEvent:Connect(function(payload)
		if type(payload) ~= "table" or type(payload.results) ~= "table" then
			return
		end
		if before and autoOn then
			for _, result in payload.results do
				if result.rarity >= STOP_RARITY or result.shiny or not before[result.heroId] then
					stopAuto(S.autoStopped)
					break
				end
			end
		end
		gotResult = true
		table.insert(revealQueue, { results = payload.results, qa = payload.qa == true })
		if not revealing then
			showNextReveal()
		end
	end)
end

return SummonPanel
