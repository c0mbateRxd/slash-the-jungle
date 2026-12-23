-- Shop window: Starter Pack banner, game passes and developer products (GDD 05, 06, 18).
-- It only opens Roblox prompts; Receipts on the server grants.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Heroes = require(Shared:WaitForChild("Config"):WaitForChild("Heroes"))
local Products = require(Shared:WaitForChild("Config"):WaitForChild("Products"))
local Strings = require(Shared:WaitForChild("Config"):WaitForChild("Strings"))
local Format = require(Shared:WaitForChild("Format"))
local OfferRules = require(Shared:WaitForChild("OfferRules"))
local SummonOdds = require(Shared:WaitForChild("SummonOdds"))

local Client = script.Parent.Parent
local ClientState = require(Client:WaitForChild("ClientState"))
local Theme = require(Client:WaitForChild("Theme"))
local Style = require(Client:WaitForChild("Style"))
local HubMenu = require(script.Parent:WaitForChild("HubMenu"))
local SummonPanel = require(script.Parent:WaitForChild("SummonPanel"))

local LAYOUT = { buyWidthPx = 112, tickS = 1 }
local SECTIONS = {
	{ "Game passes", "passes", { "vip", "coins2x", "lucky", "extra_slot", "deep_lungs", "skip_anim" } },
	{ Strings.crystals, "products", { "crystals_300", "crystals_900", "crystals_2000", "crystals_4500", "crystals_10000" } },
	{ "Boosts", "products", { "luck50", "luck100", "server_luck" } },
	{ Strings.trait_scrolls, "products", { "scrolls_10", "scrolls_50" } },
}
-- Items whose card shows the top odds with and without them.
local LUCK_ITEMS = { vip = true, lucky = true, luck50 = true, luck100 = true, server_luck = true }
local WATCHED = { "Passes", "Potions", "paidLuckUntil", "megaPodLuckUntil", "restricted", "StarterPack", "Rebirths", "Crystals" }

local ShopPanel = {}

local window, list, countdown
local prices = {} -- key -> live PriceInRobux
local cardFrames = {} -- key -> card frame for effects
-- Last seen grant fields, so a purchase is told from a routine state push.
local seen = {}
local function remember(state)
	seen.Crystals = state.Crystals or 0
	seen.TraitScrolls = state.TraitScrolls or 0
	seen.Passes = table.clone(state.Passes or {})
	seen.Potions = table.clone(state.Potions or {})
	seen.paidLuckUntil = state.paidLuckUntil or 0
	seen.StarterPack = table.clone(state.StarterPack or { bought = false })
end

local function percent(mult)
	return math.floor((mult - 1) * 100 + 0.5)
end

local function describe(key, entry, restricted)
	local passes = Economy.passes
	if key == "vip" then
		if restricted then
			return ("+%d%% %s. In your region VIP gives this instead of luck and Gems."):format(
				percent(passes.vip.restricted_coin_mult),
				Strings.coins
			)
		end
		return ("Luck ×%s, +%d%% playtime %s, %d extra %s with your daily reward."):format(
			tostring(passes.vip.luck_mult),
			percent(passes.vip.gem_mult),
			Strings.gems,
			passes.vip.daily_gems,
			Strings.gems
		)
	elseif key == "coins2x" then
		return ("%s ×%d."):format(Strings.coins, passes.coins2x.coin_mult)
	elseif key == "lucky" then
		return ("Luck ×%d for rarer heroes."):format(passes.lucky.luck_mult)
	elseif key == "extra_slot" then
		return ("%d more hero follows you."):format(passes.extra_slot.squad_add)
	elseif key == "deep_lungs" then
		return ("+%d%% %s."):format(percent(passes.deep_lungs.spore_mult), Strings.spore)
	elseif key == "skip_anim" then
		return "Skips every summon reveal."
	elseif key == "server_luck" then
		return ("+%d%% luck for everyone in this server for %d min."):format(
			Economy.server_luck.luck_add * 100,
			Economy.server_luck.seconds / Economy.seconds_per_minute
		)
	elseif entry.grant.potion then
		local potion = Economy.potions[entry.grant.potion]
		return ("+%d%% luck for %d min."):format(potion.luck_add * 100, potion.seconds / Economy.seconds_per_minute)
	elseif entry.grant.crystals then
		return ("%s %s."):format(Format.full(entry.grant.crystals), Strings.crystals)
	end
	return ("%d %ss."):format(entry.grant.scrolls, Strings.trait_scroll)
end

-- Luck without and with this item, everything else as it is now.
local function luckPair(state, key)
	local now = Workspace:GetServerTimeNow()
	local passes = state.Passes or {}
	local potions = state.Potions or {}
	local function luck(with)
		local function on(name, active)
			if name == key then
				return with
			end
			return active
		end
		local potionAdd, serverAdd = 0, 0
		for _, name in { "luck50", "luck100" } do
			if on(name, (potions[name] or 0) > now) then
				potionAdd += Economy.potions[name].luck_add
			end
		end
		if on("server_luck", (state.paidLuckUntil or 0) > now) then
			serverAdd += Economy.server_luck.luck_add
		end
		if (state.megaPodLuckUntil or 0) > now then
			serverAdd += Economy.megapod.reward_luck_add
		end
		-- shortcut: no event luck; add it when LiveOps sends events to the client (M5).
		return SummonOdds.finalLuck({
			rebirths = state.Rebirths,
			potionAdd = potionAdd,
			serverAdd = serverAdd,
			lucky = on("lucky", passes.lucky),
			vip = state.restricted == false and on("vip", passes.vip),
		})
	end
	return luck(false), luck(true)
end

local function oddsText(state, key)
	local without, with = luckPair(state, key)
	local a, b = SummonOdds.odds(without), SummonOdds.odds(with)
	local parts = {}
	for rarity = 3, #Economy.odds do -- Legendary and up: the ones luck moves
		table.insert(
			parts,
			("%s %s → %s"):format(Strings.rarities[rarity], SummonPanel.percent(a[rarity]), SummonPanel.percent(b[rarity]))
		)
	end
	return Strings.summon_odds:format(table.concat(parts, ", "))
end

local function clock(seconds)
	seconds = math.max(0, math.floor(seconds))
	return ("%d:%02d:%02d"):format(seconds // 3600, seconds % 3600 // 60, seconds % 60)
end

local function priceText(key, entry)
	if entry.id == 0 then
		return "Soon"
	end
	return ("%d R$"):format(prices[key] or entry.price)
end

local function fetchPrices()
	for _, group in { { Products.passes, Enum.InfoType.GamePass }, { Products.products, Enum.InfoType.Product } } do
		for key, entry in group[1] do
			if entry.id > 0 and not prices[key] then
				task.spawn(function()
					local ok, info = pcall(function()
						return MarketplaceService:GetProductInfoAsync(entry.id, group[2])
					end)
					if ok and type(info.PriceInRobux) == "number" then
						prices[key] = info.PriceInRobux
						ShopPanel.refresh()
					end
				end)
			end
		end
	end
end

local function prompt(kind, id)
	local player = Players.LocalPlayer
	if kind == "passes" then
		MarketplaceService:PromptGamePassPurchase(player, id)
	else
		MarketplaceService:PromptProductPurchase(player, id)
	end
end

-- A row with text on the left and one button on the right. Returns the text label and the card frame.
local function card(order, text, buttonText, enabled, onBuy, key)
	local frame = Instance.new("Frame")
	frame.Name = key and ("Card_" .. key) or ("Card_" .. order)
	frame.AutomaticSize = Enum.AutomaticSize.Y
	frame.Size = UDim2.fromScale(1, 0)
	frame.LayoutOrder = order
	frame.Parent = list
	Style.card(frame, Theme.sizes.paddingPx)

	local label = HubMenu.label(frame, text)
	label.AutoLocalize = false -- prices, amounts and timers
	label.Size = UDim2.new(1, -(LAYOUT.buyWidthPx + Theme.sizes.gapPx), 0, Theme.sizes.minTouchPx)

	local button = HubMenu.button(frame, buttonText, Style.colors.primary, LAYOUT.buyWidthPx)
	button.AutoLocalize = false -- shows the price
	button.AnchorPoint = Vector2.new(1, 0)
	button.Position = UDim2.fromScale(1, 0)
	local pill = button:FindFirstChildOfClass("UICorner")
	if pill then
		pill.CornerRadius = UDim.new(1, 0)
	end
	HubMenu.setEnabled(button, enabled, Style.colors.primary)
	button.Activated:Connect(function()
		if button.Active then
			onBuy()
		end
	end)
	if key then
		cardFrames[key] = frame
	end
	return label, frame
end

local function starterLeft(state)
	local starter = state.StarterPack
	if not starter or starter.shownUtc <= 0 then
		return nil
	end
	-- shownUtc is server-stamped; a client clock a few ms behind must not hide a fresh offer.
	local now = math.max(Workspace:GetServerTimeNow(), starter.shownUtc)
	if not OfferRules.canShow({ StarterPack = starter, nowUtc = now }, "starter") then
		return nil
	end
	return starter.shownUtc + Economy.offers.starter_duration_s - now
end

function ShopPanel.refresh()
	if not window.isOpen() then
		return
	end
	local state = ClientState.get()
	-- Fail closed: paid random items show only once the server has said the player is not restricted.
	local restricted = state.restricted ~= false
	local position = list.CanvasPosition
	HubMenu.clear(list)
	table.clear(cardFrames)
	countdown = nil

	local order = 0
	local function nextOrder()
		order += 1
		return order
	end

	if starterLeft(state) then
		local entry = Products.products.starter
		local hero = Heroes[entry.grant.heroId]
		local gets = if restricted
			then "the hero only in your region"
			else ("+ %d %s"):format(entry.grant.crystals, Strings.crystals)
		local head = ("%s (once): %s, %s %s"):format(
			Strings.starter,
			hero.name,
			Strings.rarities[hero.rarity],
			gets
		)
		local function text()
			return ("%s\nEnds in %s"):format(head, clock(starterLeft(state) or 0))
		end
		local label = card(nextOrder(), text(), priceText("starter", entry), entry.id > 0, function()
			prompt("products", entry.id)
		end, "starter")
		label.TextColor3 = Style.colors.coins
		countdown = { label = label, text = text }
	end

	for _, section in SECTIONS do
		local title, kind, keys = section[1], section[2], section[3]
		local headed = false
		for _, key in keys do
			local entry = Products[kind][key]
			if OfferRules.isHidden({ restricted = restricted }, key) then
				continue
			end
			if not headed then
				headed = true
				HubMenu.label(list, title, Style.colors.text, Theme.fonts.title).LayoutOrder = nextOrder()
			end

			-- Currency packs have no name of their own: the grant line is the name.
			local lines = { Strings[key] }
			table.insert(lines, describe(key, entry, restricted))
			if LUCK_ITEMS[key] and not restricted then
				table.insert(lines, oddsText(state, key))
			end

			local buttonText, enabled = priceText(key, entry), entry.id > 0
			if kind == "passes" and state.Passes and state.Passes[key] then
				buttonText, enabled = "Owned", false
			elseif kind == "products" and (entry.grant.potion or entry.grant.serverLuck) then
				local view = {
					nowUtc = Workspace:GetServerTimeNow(),
					Potions = state.Potions,
					paidLuckUntil = state.paidLuckUntil,
				}
				local without = luckPair(state, key)
				if OfferRules.isGreyed(view, key) then
					enabled = false
					table.insert(lines, ("Over %d min left already."):format(Economy.potions_grey_above_s / Economy.seconds_per_minute))
				elseif without >= Economy.luck_cap then
					enabled = false
					table.insert(lines, "Your luck is already at the cap.")
				end
			end
			card(nextOrder(), table.concat(lines, "\n"), buttonText, enabled, function()
				prompt(kind, entry.id)
			end, key)
		end
	end

	HubMenu.label(list, "Robux purchases are final.", Style.colors.mutedText).LayoutOrder = nextOrder()
	list.CanvasPosition = position
end

function ShopPanel.selfTest()
	assert(clock(86400) == "24:00:00", "ShopPanel: clock day")
	assert(clock(3661.9) == "1:01:01", "ShopPanel: clock")
	assert(clock(-5) == "0:00:00", "ShopPanel: clock floor")
end

-- Product key whose grant carries exactly this amount of the given resource.
local function productFor(amountKey, amount)
	for key, entry in Products.products do
		if entry.id > 0 and entry.grant[amountKey] == amount then
			return key
		end
	end
	return nil
end

-- Newly granted products in a patch -> { productKey = amount to float }.
local function grantsFrom(state, patch)
	local grants = {}
	local function add(key, amount)
		if key and cardFrames[key] then
			grants[key] = (grants[key] or 0) + (amount or 1)
		end
	end

	if type(patch.StarterPack) == "table" and patch.StarterPack.bought and not seen.StarterPack.bought then
		add("starter", 1)
	end
	if patch.Passes ~= nil then
		local passes = state.Passes or {}
		for key, owned in passes do
			if owned and not seen.Passes[key] then
				add(key, 1)
			end
		end
		seen.Passes = table.clone(passes)
	end
	if patch.Potions ~= nil then
		local potions = state.Potions or {}
		for key, endsAt in potions do
			if endsAt > (seen.Potions[key] or 0) then
				add(key, 1)
			end
		end
		seen.Potions = table.clone(potions)
	end
	if patch.paidLuckUntil ~= nil then
		local now = state.paidLuckUntil or 0
		if now > seen.paidLuckUntil then
			add("server_luck", 1)
		end
		seen.paidLuckUntil = now
	end
	if patch.Crystals ~= nil then
		local delta = (state.Crystals or 0) - seen.Crystals
		seen.Crystals = state.Crystals or 0
		if delta > 0 and not grants.starter then
			add(productFor("crystals", delta), delta)
		end
	end
	if patch.TraitScrolls ~= nil then
		local delta = (state.TraitScrolls or 0) - seen.TraitScrolls
		seen.TraitScrolls = state.TraitScrolls or 0
		if delta > 0 then
			add(productFor("scrolls", delta), delta)
		end
	end
	return grants
end

function ShopPanel.start(state)
	remember(state or ClientState.get())
	if RunService:IsStudio() then
		ShopPanel.selfTest()
	end
	window = HubMenu.window("Shop")
	list = HubMenu.scroll(window.body, UDim2.fromScale(1, 1))
	HubMenu.register("Shop", "Shop", function()
		window.open()
		fetchPrices()
		ShopPanel.refresh()
	end)
	ClientState.Changed:Connect(function(newState, patch)
		local grants = grantsFrom(newState, patch)
		for _, key in WATCHED do
			if patch[key] ~= nil then
				ShopPanel.refresh()
				break
			end
		end
		if window.isOpen() then
			for key, amount in grants do
				local frame = cardFrames[key]
				if frame then
					Style.pop(frame)
					Style.shimmer(frame)
					Style.floatLabel(frame, "+" .. tostring(amount), Style.colors.coins)
				end
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(LAYOUT.tickS)
			if countdown and window.isOpen() then
				if starterLeft(ClientState.get()) then
					countdown.label.Text = countdown.text()
				else
					ShopPanel.refresh()
				end
			end
		end
	end)
end

return ShopPanel
