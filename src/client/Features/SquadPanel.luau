-- Squad window: hero list, tap to equip, Dojo line, and the trait roll/confirm screen (GDD 03, 06).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Heroes = require(Shared:WaitForChild("Config"):WaitForChild("Heroes"))
local Strings = require(Shared:WaitForChild("Config"):WaitForChild("Strings"))
local Format = require(Shared:WaitForChild("Format"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local Client = script.Parent.Parent
local ClientState = require(Client:WaitForChild("ClientState"))
local Theme = require(Client:WaitForChild("Theme"))
local Style = require(Client:WaitForChild("Style"))
local HubMenu = require(script.Parent:WaitForChild("HubMenu"))
local SummonPanel = require(script.Parent:WaitForChild("SummonPanel"))
local IndexPanel = require(script.Parent:WaitForChild("IndexPanel"))

local LAYOUT = {
	sideButtonPx = 76,
	rowPx = 76, -- hero row: preview square on the left, three lines of text
	thumbPx = 76,
	traitColumnPx = 252,
	retryS = 2, -- a trait button comes back if the server has not changed anything by then
}
local SECONDS_PER_HOUR = 3600 -- unit conversion, not a tuning value
local WATCHED = { "Heroes", "Squad", "PendingTrait", "TraitScrolls", "Pity", "Passes", "BestDepth" }

local SquadPanel = {}

local window
local views = IndexPanel.newViews()
local traitUid = nil -- nil = hero list, else the trait screen for that hero

-- Owned heroes this client knows, strongest first then lowest uid (the Dojo's order, GDD 03).
local function ownedHeroes(state)
	local list = {}
	for _, entry in state.Heroes or {} do
		local hero = Heroes[entry.heroId]
		if hero then
			local row = table.clone(entry)
			row.rarity = hero.rarity
			row.name = hero.name
			row.bonus = Formulas.heroBonus(row)
			table.insert(list, row)
		end
	end
	table.sort(list, function(a, b)
		if a.bonus ~= b.bonus then
			return a.bonus > b.bonus
		end
		return a.uid < b.uid
	end)
	return list
end

-- The squad after tapping `uid`: removed if in it, appended if there is room, else it replaces the weakest.
function SquadPanel.toggle(squad, uid, size, bonusOf)
	local uids = table.clone(squad)
	local at = table.find(uids, uid)
	if at then
		table.remove(uids, at)
	elseif #uids < size then
		table.insert(uids, uid)
	else
		local weakest = 1
		for i = 2, #uids do
			if (bonusOf[uids[i]] or 0) < (bonusOf[uids[weakest]] or 0) then
				weakest = i
			end
		end
		uids[weakest] = uid
	end
	return uids
end

local function squadSize(state)
	local passes = state.Passes
	return Economy.squad_size + (if passes and passes.extra_slot then Economy.passes.extra_slot.squad_add else 0)
end

local function traitName(trait)
	return Strings.traits[trait] or "no trait"
end

local function describe(row)
	local parts = { row.name, Strings.rarities[row.rarity] }
	if row.shiny then
		table.insert(parts, Strings.shiny)
	end
	if (row.stars or 0) > 0 then
		table.insert(parts, "★" .. row.stars)
	end
	return table.concat(parts, " · ")
end

local render

local function renderList(state, owned)
	local squad = state.Squad or {}
	local size = squadSize(state)

	local inSquad, bonusOf, idle = {}, {}, {}
	for _, uid in squad do
		inSquad[uid] = true
	end
	for _, row in owned do
		bonusOf[row.uid] = row.bonus
		if not inSquad[row.uid] and #idle < Economy.dojo_slots then
			table.insert(idle, row)
		end
	end
	window.heading.Text = ("Squad %d/%d"):format(#squad, size)

	local list = HubMenu.scroll(window.body, UDim2.fromScale(1, 1))
	local perHour = Formulas.dojoPerSec(idle, state.BestDepth or 0) * SECONDS_PER_HOUR
	local dojo = HubMenu.label(
		list,
		("%s: %d heroes · %s %s an hour"):format(Strings.dojo, #idle, Format.short(perHour), Strings.coins),
		Style.colors.coins
	)
	dojo.AutoLocalize = false -- hero count and coins per hour
	dojo.LayoutOrder = 0
	if #owned == 0 then
		local empty = HubMenu.label(list, "No heroes yet. Summon one from the menu.", Style.colors.mutedText)
		empty.LayoutOrder = 1
		return
	end

	-- Squad members first (lead on top), then the rest strongest first.
	local ordered = table.clone(owned)
	local position = {}
	for i, row in owned do
		position[row.uid] = #squad + i
	end
	for i, uid in squad do
		position[uid] = i
	end
	table.sort(ordered, function(a, b)
		return position[a.uid] < position[b.uid]
	end)

	local side = LAYOUT.sideButtonPx
	local gap = Theme.sizes.gapPx
	local best = nil
	for order, row in ordered do
		local slot = table.find(squad, row.uid)
		local tag = if slot == 1 then "Lead" elseif slot then "In squad" else "Tap to add"
		if not slot and not best then
			best = row.uid
			tag = "Best spare, tap to add"
		end

		local frame = Instance.new("Frame")
		frame.BackgroundTransparency = 1
		frame.Size = UDim2.new(1, 0, 0, LAYOUT.rowPx)
		frame.LayoutOrder = order
		frame.Parent = list

		local thumb = Instance.new("Frame")
		thumb.Size = UDim2.fromOffset(LAYOUT.thumbPx, LAYOUT.rowPx)
		thumb.Parent = frame
		Style.card(thumb, nil, Theme.colors.rarity[Economy.odds[row.rarity][1]] or Style.colors.text)
		IndexPanel.heroView(thumb, row.heroId, false, views)

		local equip = HubMenu.button(
			frame,
			("%s\n%s\n%s · +%d%% · %s"):format(
				describe(row),
				Strings.ultimates[row.heroId] or "Ultimate",
				tag,
				math.floor(row.bonus * 100 + 0.5),
				traitName(row.trait)
			),
			if slot then Style.colors.primary else Style.colors.card,
			0,
			LAYOUT.rowPx
		)
		equip.Position = UDim2.fromOffset(LAYOUT.thumbPx + gap, 0)
		equip.Size = UDim2.new(1, -(2 * (side + gap) + LAYOUT.thumbPx + gap), 1, 0)
		equip.AutoLocalize = false -- hero name, bonus and trait
		equip.Font = Theme.fonts.body
		equip.Activated:Connect(function()
			Remotes.get("SetSquad"):FireServer(SquadPanel.toggle(squad, row.uid, size, bonusOf))
		end)

		local lead = HubMenu.button(frame, "Make lead", Style.colors.secondary, side, LAYOUT.rowPx)
		lead.Position = UDim2.new(1, -(2 * side + gap), 0, 0)
		lead.Visible = slot ~= nil and slot > 1
		lead.Activated:Connect(function()
			local uids = table.clone(squad)
			table.remove(uids, slot)
			table.insert(uids, 1, row.uid)
			Remotes.get("SetSquad"):FireServer(uids)
		end)

		local trait = HubMenu.button(frame, "Trait", Style.colors.secondary, side, LAYOUT.rowPx)
		trait.Position = UDim2.new(1, -side, 0, 0)
		trait.Activated:Connect(function()
			traitUid = row.uid
			render()
		end)
	end
end

local function renderTrait(state, row)
	window.heading.Text = describe(row)
	local right = LAYOUT.traitColumnPx
	local gap = Theme.sizes.gapPx

	-- Every trait tier and the pity counter stay visible before any roll (paid random item rules).
	local odds = HubMenu.scroll(window.body, UDim2.new(1, -(right + gap), 1, 0))
	local pity = state.Pity or { trait = 0 }
	HubMenu.label(
		odds,
		("%s guaranteed in %d rolls"):format(
			Strings.traits[#Economy.traits],
			math.max(1, Economy.trait_pity - pity.trait)
		)
	).AutoLocalize = false -- roll counts
	for i, traitRow in Economy.traits do
		local line = HubMenu.label(
			odds,
			("%s ×%.2f: %s"):format(Strings.traits[i], traitRow[3], SummonPanel.percent(traitRow[2]))
		)
		line.AutoLocalize = false -- odds
		line.LayoutOrder = i
	end

	local column = HubMenu.scroll(window.body, UDim2.new(0, right, 1, 0), UDim2.new(1, -right, 0, 0))
	local width = right - 3 * Theme.sizes.strokePx - Theme.sizes.scrollBarPx
	local order = 0
	local function add(object)
		order += 1
		object.LayoutOrder = order
		return object
	end
	local function button(text, color)
		return add(HubMenu.button(column, text, color, width, Theme.sizes.minTouchPx))
	end

	local scrolls = state.TraitScrolls or 0
	add(HubMenu.label(column, ("Now: %s. %s: %d"):format(traitName(row.trait), Strings.trait_scroll, scrolls))).AutoLocalize = false

	local pending = state.PendingTrait
	if pending and pending.uid == row.uid then
		add(HubMenu.label(column, Strings.trait_rolled:format(traitName(pending.trait)), Style.colors.coins, Theme.fonts.title)).AutoLocalize = false
		for _, choice in { { Strings.trait_use:format(traitName(pending.trait)), true }, { Strings.trait_keep:format(traitName(row.trait)), false } } do
			local confirm = button(choice[1], if choice[2] then Style.colors.primary else Style.colors.secondary)
			confirm.AutoLocalize = false -- trait names
			confirm.Activated:Connect(function()
				HubMenu.setEnabled(confirm, false, Style.colors.primary)
				Remotes.get("ConfirmTrait"):FireServer(choice[2])
				task.delay(LAYOUT.retryS, render) -- a refusal sends no reply
			end)
		end
	else
		local roll = button("Roll (1 scroll)", Style.colors.primary)
		-- A pending roll on another hero blocks a new one (GDD 03).
		HubMenu.setEnabled(roll, scrolls > 0 and not pending, Style.colors.primary)
		roll.Activated:Connect(function()
			if roll.Active then
				HubMenu.setEnabled(roll, false, Style.colors.primary)
				Remotes.get("RollTrait"):FireServer(row.uid)
				task.delay(LAYOUT.retryS, render) -- a refusal sends no reply
			end
		end)
		if pending then
			local resolve = button("Finish the waiting roll", Style.colors.secondary)
			resolve.Activated:Connect(function()
				traitUid = pending.uid
				render()
			end)
		end
	end

	button("Back", Style.colors.secondary).Activated:Connect(function()
		traitUid = nil
		render()
	end)
end

function render()
	if not window.isOpen() then
		return
	end
	-- Keep the list where the player scrolled it.
	local previous = window.body:FindFirstChildOfClass("ScrollingFrame")
	local scrolled = if previous and traitUid == nil then previous.CanvasPosition else Vector2.zero
	IndexPanel.releaseViews(views)
	HubMenu.clear(window.body)

	local state = ClientState.get()
	local owned = ownedHeroes(state)
	for _, row in owned do
		if row.uid == traitUid then
			renderTrait(state, row)
			return
		end
	end
	traitUid = nil
	renderList(state, owned)
	local list = window.body:FindFirstChildOfClass("ScrollingFrame")
	if list then
		list.CanvasPosition = scrolled
	end
end

local function open(uid)
	traitUid = uid
	window.open()
	IndexPanel.releaseViews(views)
	HubMenu.clear(window.body)
	render()
end

function SquadPanel.selfTest()
	local bonus = { [1] = 3, [2] = 1, [3] = 2, [4] = 9 }
	local function same(a, b)
		return table.concat(a, ",") == table.concat(b, ",")
	end
	assert(same(SquadPanel.toggle({ 1 }, 2, 3, bonus), { 1, 2 }), "SquadPanel: add")
	assert(same(SquadPanel.toggle({ 1, 2 }, 1, 3, bonus), { 2 }), "SquadPanel: remove")
	assert(same(SquadPanel.toggle({ 1, 2, 3 }, 4, 3, bonus), { 1, 4, 3 }), "SquadPanel: replace weakest")
end

function SquadPanel.start(state)
	if RunService:IsStudio() then
		SquadPanel.selfTest()
	end
	window = HubMenu.window("Squad")
	window.heading.AutoLocalize = false -- "Squad N/M" or a hero name
	HubMenu.register("Squad", "Squad", function()
		open(nil)
	end)
	ClientState.Changed:Connect(function(_, patch)
		for _, key in WATCHED do
			if patch[key] ~= nil then
				render()
				return
			end
		end
	end)
	-- A roll saved before a disconnect opens its confirm screen at join (GDD 06).
	local pending = state.PendingTrait
	if pending then
		HubMenu.whenClear(function()
			open(pending.uid)
		end)
	end
end

return SquadPanel
