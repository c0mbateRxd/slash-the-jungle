-- Summon window: live odds and pity next to the buttons, and the reveal on SummonResult (GDD 03, 06).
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
local Remotes = require(Shared:WaitForChild("Remotes"))
local SummonOdds = require(Shared:WaitForChild("SummonOdds"))

local Client = script.Parent.Parent
local ClientState = require(Client:WaitForChild("ClientState"))
local Theme = require(Client:WaitForChild("Theme"))
local HubMenu = require(script.Parent:WaitForChild("HubMenu"))

local LAYOUT = {
	buttonColumnPx = 252,
	buttonWidthPx = 122,
	cardWidthPx = 116,
	cardHeightPx = 96,
	popFromScale = 0.6,
	popS = 0.25,
}
local COUNTS = { 1, 10 }
local CURRENCIES = {
	{ key = "gems", stateKey = "Gems", name = Strings.gems },
	{ key = "crystals", stateKey = "Crystals", name = Strings.crystals },
}
local WATCHED = { "Gems", "Crystals", "Pity", "Rebirths", "Passes", "Potions", "paidLuckUntil", "megaPodLuckUntil", "restricted" }

local SummonPanel = {}

local window, oddsList, status
local buttons = {}
local busy = false
local revealQueue = {}
local revealing = false

-- 4 significant digits, as GDD 03 asks: 0.6660 of a percent reads 0.6660.
function SummonPanel.percent(p)
	local value = p * 100
	if value <= 0 then
		return "0%"
	end
	local decimals = math.max(0, 3 - math.floor(math.log10(value)))
	return string.format("%." .. decimals .. "f%%", value)
end

local function currentLuck(state)
	local now = Workspace:GetServerTimeNow()
	local passes = state.Passes or {}
	local potions = state.Potions or {}
	local potionAdd = 0
	for key, row in Economy.potions do
		-- shortcut: assumes Potions[key] is the UTC end time; check it when potions ship (M4).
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
	-- shortcut: no event luck and no Blood Bloom Shiny rate; add both when LiveOps sends events (M5).
	return SummonOdds.finalLuck({
		rebirths = state.Rebirths,
		potionAdd = potionAdd,
		serverAdd = serverAdd,
		lucky = passes.lucky,
		vip = passes.vip and state.restricted == false,
	})
end

local function renderOdds(state)
	HubMenu.clear(oddsList)
	local order = 0
	local function line(text, color, font)
		order += 1
		HubMenu.label(oddsList, text, color, font).LayoutOrder = order
	end

	local luck = currentLuck(state)
	local pity = state.Pity or { leg = 0, myth = 0 }
	line(("%s in %d · %s in %d"):format(
		Strings.rarities[3],
		math.max(1, Economy.pity_legendary - pity.leg),
		Strings.rarities[4],
		math.max(1, Economy.pity_mythic - pity.myth)
	))
	line(("Luck ×%.2f. %s chance on any hero: %s"):format(luck, Strings.shiny, SummonPanel.percent(SummonOdds.shinyChance())))

	local odds, shares = SummonOdds.odds(luck), SummonOdds.heroShares(luck)
	local ids = {}
	for id in shares do
		table.insert(ids, id)
	end
	table.sort(ids)
	for rarity, chance in odds do
		local name = Economy.odds[rarity][1]
		line(("%s %s"):format(Strings.rarities[rarity], SummonPanel.percent(chance)), Theme.colors.rarity[name], Theme.fonts.title)
		for _, id in ids do
			if Heroes[id].rarity == rarity then
				line(("   %s %s"):format(Heroes[id].name, SummonPanel.percent(shares[id])), Theme.colors.mutedText)
			end
		end
	end
	line("Odds are rounded.", Theme.colors.mutedText)
end

local function refreshButtons(state)
	window.heading.Text = ("Summon · %s %s"):format(Format.short(state.Gems or 0), Strings.gems)
		.. (if state.restricted == false then (" · %s %s"):format(Format.short(state.Crystals or 0), Strings.crystals) else "")
	for _, entry in buttons do
		-- Fail closed: Crystals are hidden unless the server said the player is not restricted.
		entry.button.Visible = entry.currency.key ~= "crystals" or state.restricted == false
		local affordable = (state[entry.currency.stateKey] or 0) >= Economy.summon_cost * entry.count
		HubMenu.setEnabled(entry.button, affordable and not busy, Theme.colors.buy)
	end
end

local function refresh()
	if window.isOpen() then
		local state = ClientState.get()
		renderOdds(state)
		refreshButtons(state)
	end
end

local function summon(currency, count)
	busy = true
	status.Text = "Summoning..."
	refreshButtons(ClientState.get())
	task.spawn(function()
		local ok, result = pcall(function()
			return Remotes.get("Summon"):InvokeServer(currency, count)
		end)
		busy = false
		if ok and type(result) == "table" and result.ok then
			status.Text = ""
		else
			local reason = if ok and type(result) == "table" then result.err else nil
			status.Text = "Summon didn't go through. " .. (if reason then "(" .. tostring(reason) .. ")" else "Try again.")
		end
		refresh()
	end)
end

local function addCard(parent, result, animate)
	local hero = Heroes[result.heroId]
	local row = Economy.odds[result.rarity]
	if not hero or not row then
		return
	end
	local lines = { hero.name, Strings.rarities[result.rarity] }
	if result.shiny then
		table.insert(lines, Strings.shiny)
	end
	if result.starUp then
		table.insert(lines, "+1 ★")
	elseif (result.overflowGems or 0) > 0 then
		table.insert(lines, ("+%d %s"):format(result.overflowGems, Strings.gems))
	end

	local card = Instance.new("TextLabel")
	card.BackgroundColor3 = Theme.colors.card
	card.Font = Theme.fonts.body
	card.TextSize = Theme.sizes.bodyTextPx
	card.TextColor3 = Theme.colors.text
	card.TextWrapped = true
	card.Text = table.concat(lines, "\n")
	card.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, Theme.sizes.panelCornerPx)
	corner.Parent = card
	local stroke = Instance.new("UIStroke")
	stroke.Color = Theme.colors.rarity[row[1]] or Theme.colors.text
	stroke.Thickness = Theme.sizes.strokePx
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = card

	if animate then
		local scale = Instance.new("UIScale")
		scale.Scale = LAYOUT.popFromScale
		scale.Parent = card
		TweenService:Create(scale, TweenInfo.new(LAYOUT.popS, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
end

local function showNextReveal()
	local results = table.remove(revealQueue, 1)
	if not results then
		revealing = false
		return
	end
	revealing = true
	HubMenu.whenClear(function()
		local state = ClientState.get()
		local skipAll = (state.Passes and state.Passes.skip_anim) or GuiService.ReducedMotionEnabled
		local skipBelow = (state.Settings and state.Settings.skipBelow) or Economy.skip_below_free_max

		local gui = HubMenu.screenGui("SummonReveal", 3)
		local frame = HubMenu.panel(gui)
		local height = Theme.sizes.buyBtnHeightPx
		local list = HubMenu.scroll(frame, UDim2.new(1, 0, 1, -(height + Theme.sizes.gapPx)))
		list.UIListLayout:Destroy()
		local grid = Instance.new("UIGridLayout")
		grid.CellSize = UDim2.fromOffset(LAYOUT.cardWidthPx, LAYOUT.cardHeightPx)
		grid.CellPadding = UDim2.fromOffset(Theme.sizes.gapPx, Theme.sizes.gapPx)
		grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
		grid.Parent = list
		for _, result in results do
			addCard(list, result, not skipAll and result.rarity >= skipBelow)
		end

		local ok = HubMenu.button(frame, "OK", Theme.colors.buy, LAYOUT.buttonColumnPx, height)
		ok.AnchorPoint = Vector2.new(0.5, 1)
		ok.Position = UDim2.fromScale(0.5, 1)
		ok.Activated:Connect(function()
			gui:Destroy()
			showNextReveal()
		end)
	end)
end

local function build()
	window = HubMenu.window("Summon")
	local right = LAYOUT.buttonColumnPx
	oddsList = HubMenu.scroll(window.body, UDim2.new(1, -(right + Theme.sizes.gapPx), 1, 0))

	local column = Instance.new("Frame")
	column.BackgroundTransparency = 1
	column.AnchorPoint = Vector2.new(1, 0)
	column.Position = UDim2.fromScale(1, 0)
	column.Size = UDim2.new(0, right, 1, 0)
	column.Parent = window.body

	local rowStep = Theme.sizes.minTouchPx + Theme.sizes.gapPx
	for row, currency in CURRENCIES do
		for col, count in COUNTS do
			local text = ("×%d\n%d %s"):format(count, Economy.summon_cost * count, currency.name)
			local button = HubMenu.button(column, text, Theme.colors.buy, LAYOUT.buttonWidthPx, Theme.sizes.minTouchPx)
			button.Position = UDim2.fromOffset((col - 1) * (LAYOUT.buttonWidthPx + Theme.sizes.gapPx), (row - 1) * rowStep)
			button.Activated:Connect(function()
				if button.Active then
					summon(currency.key, count)
				end
			end)
			table.insert(buttons, { button = button, currency = currency, count = count })
		end
	end

	status = HubMenu.label(column, "", Theme.colors.coins)
	status.Position = UDim2.fromOffset(0, #CURRENCIES * rowStep)
end

function SummonPanel.selfTest()
	assert(SummonPanel.percent(0.7444) == "74.44%", "SummonPanel: percent Rare")
	assert(SummonPanel.percent(0.000666) == "0.06660%", "SummonPanel: percent Secret")
	assert(SummonPanel.percent(0.01) == "1.000%", "SummonPanel: percent Shiny")
end

function SummonPanel.start(_state)
	if RunService:IsStudio() then
		SummonPanel.selfTest()
	end
	build()
	HubMenu.register("Summon", "Summon", function()
		window.open()
		status.Text = ""
		refresh()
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
		table.insert(revealQueue, payload.results)
		if not revealing then
			showNextReveal()
		end
	end)
end

return SummonPanel
