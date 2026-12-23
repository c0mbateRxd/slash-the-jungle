-- Offer cards at decision points: Keep Loot on out of Spore, then the server's `offers` list (GDD 06).
-- One card at a time, hub only. A product with no id yet gets no card, so offer_view never starts the
-- Starter Pack's 24 h timer for something that cannot be bought.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Heroes = require(Shared:WaitForChild("Config"):WaitForChild("Heroes"))
local Products = require(Shared:WaitForChild("Config"):WaitForChild("Products"))
local Strings = require(Shared:WaitForChild("Config"):WaitForChild("Strings"))
local Format = require(Shared:WaitForChild("Format"))
local OfferRules = require(Shared:WaitForChild("OfferRules"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local Client = script.Parent.Parent
local ClientState = require(Client:WaitForChild("ClientState"))
local Theme = require(Client:WaitForChild("Theme"))
local Style = require(Client:WaitForChild("Style"))
local HubMenu = require(script.Parent:WaitForChild("HubMenu"))

local LAYOUT = { widthPx = 340, heightPx = 240, pollS = 0.25 }
local ITEMS = {
	keep_loot = { kind = "products", key = "keep_loot" },
	lungs = { kind = "passes", key = "deep_lungs" },
	starter = { kind = "products", key = "starter" },
}

local OfferCards = {}

local open -- { key, gui, text, buy, closers, prompting }
local pending = false -- a show is waiting in HubMenu.whenClear for a clear hub
local dismissed = {}
local holdStarter = false -- Keep Loot and the Starter Pack never share one return to the hub
local prices = {}

local function item(key)
	local ref = ITEMS[key]
	return ref and Products[ref.kind][ref.key], ref
end

-- Whether an open card still has something to sell.
local function stillValid(key, state)
	if key == "keep_loot" then
		return (state.PendingKeepLootBag or 0) > 0
	elseif key == "lungs" then
		return not (state.Passes and state.Passes.deep_lungs)
	end
	local starter = state.StarterPack
	if not starter or starter.bought then
		return false
	end
	return starter.shownUtc == 0
		or OfferRules.canShow({ StarterPack = starter, nowUtc = math.max(Workspace:GetServerTimeNow(), starter.shownUtc) }, "starter")
end

local function nextKey(state)
	local queue = { "keep_loot" }
	for _, key in state.offers or {} do
		table.insert(queue, key)
	end
	for _, key in queue do
		local entry = item(key)
		if
			entry
			and entry.id > 0
			and not dismissed[key]
			and not (key == "starter" and holdStarter)
			and stillValid(key, state)
		then
			return key
		end
	end
	return nil
end

local function price(key)
	return prices[key] or item(key).price
end

local function body(key, state)
	if key == "keep_loot" then
		return ("You ran out of %s. Keep your bag of %s %s for %d R$?\nGoing back into the jungle drops it."):format(
			Strings.spore,
			Format.short(state.PendingKeepLootBag or 0),
			Strings.coins,
			price(key)
		)
	elseif key == "lungs" then
		return ("Stuck at the same depth? %s gives +%d%% %s for good."):format(
			Strings.deep_lungs,
			math.floor((Economy.passes.deep_lungs.spore_mult - 1) * 100 + 0.5),
			Strings.spore
		)
	end
	local grant = Products.products.starter.grant
	local hero = Heroes[grant.heroId]
	local gets = if state.restricted == false
		then ("+ %d %s"):format(grant.crystals, Strings.crystals)
		else "(the hero only in your region)"
	local shownUtc = if state.StarterPack.shownUtc > 0 then state.StarterPack.shownUtc else Workspace:GetServerTimeNow()
	local left = math.max(0, math.ceil(shownUtc + Economy.offers.starter_duration_s - Workspace:GetServerTimeNow()))
	return ("%s, %s %s\nOnce per account. Ends in %d h %d min."):format(
		hero.name,
		Strings.rarities[hero.rarity],
		gets,
		left // 3600,
		left % 3600 // 60
	)
end

local function setPrompting(card, prompting)
	card.prompting = prompting
	HubMenu.setEnabled(card.buy, not prompting, Style.colors.primary)
	for _, button in card.closers do
		HubMenu.setEnabled(button, not prompting, Style.colors.secondary)
	end
end

local function close()
	if open then
		open.gui:Destroy()
		open = nil
	end
end

local function decline()
	if not open or open.prompting then
		return
	end
	dismissed[open.key] = true
	if open.key == "keep_loot" then
		Remotes.get("KeepLoot"):FireServer({ choice = "decline" })
	end
	close()
end

local function buy()
	local card = open
	if not card or card.prompting then
		return
	end
	local entry, ref = item(card.key)
	setPrompting(card, true)
	local ok = pcall(function()
		if ref.kind == "passes" then
			MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, entry.id)
		else
			MarketplaceService:PromptProductPurchase(Players.LocalPlayer, entry.id)
		end
	end)
	if not ok then
		setPrompting(card, false)
	end
end

local function promptFinished(id, purchased)
	if not open or not open.prompting or item(open.key).id ~= id then
		return
	end
	if purchased then
		-- Receipts grants; closing without declining leaves the pending bag for it.
		dismissed[open.key] = true
		close()
	else
		setPrompting(open, false)
	end
end

-- HubMenu windows are the visible direct Frame children of its ScreenGui without the menu's UIListLayout.
local function hubWindowOpen()
	local playerGui = Players.LocalPlayer:FindFirstChild("PlayerGui")
	local hubGui = playerGui and playerGui:FindFirstChild("HubMenu")
	if not hubGui then
		return false
	end
	for _, child in hubGui:GetChildren() do
		if child:IsA("Frame") and child.Visible and not child:FindFirstChildOfClass("UIListLayout") then
			return true
		end
	end
	return false
end

local function show(key, state)
	pending = true
	HubMenu.whenClear(function()
		pending = false
		if open or hubWindowOpen() then
			return
		end
		local gui = HubMenu.screenGui("OfferCard", 2)
		local panel = HubMenu.panel(gui)
		panel.UISizeConstraint.MaxSize = Vector2.new(LAYOUT.widthPx, LAYOUT.heightPx)
		Style.card(panel, Theme.sizes.paddingPx)
		Style.pop(panel)

		local size = Theme.sizes.closeSizePx
		local heading = HubMenu.label(panel, Strings[ITEMS[key].key], Style.colors.text, Theme.fonts.title)
		heading.AutomaticSize = Enum.AutomaticSize.None
		heading.Size = UDim2.new(1, -(size + Theme.sizes.gapPx), 0, size)

		local x = HubMenu.button(panel, "X", Style.colors.secondary, size, size)
		x.AnchorPoint = Vector2.new(1, 0)
		x.Position = UDim2.fromScale(1, 0)

		local text = HubMenu.label(panel, body(key, state))
		text.AutoLocalize = false -- amounts, timers, prices
		text.Position = UDim2.fromOffset(0, size + Theme.sizes.gapPx)

		local half = key == "keep_loot"
		local buyButton = HubMenu.button(panel, ("Buy · %d R$"):format(price(key)), Style.colors.primary, 0, size)
		buyButton.AutoLocalize = false -- shows the Robux price
		buyButton.AnchorPoint = Vector2.new(1, 1)
		buyButton.Position = UDim2.fromScale(1, 1)
		buyButton.Size = UDim2.new(if half then 0.5 else 1, if half then -Theme.sizes.gapPx // 2 else 0, 0, size)

		local closers = { x }
		if half then
			local no = HubMenu.button(panel, "Decline", Style.colors.secondary, 0, size)
			no.AnchorPoint = Vector2.new(0, 1)
			no.Position = UDim2.fromScale(0, 1)
			no.Size = UDim2.new(0.5, -Theme.sizes.gapPx // 2, 0, size)
			table.insert(closers, no)
		end

		open = { key = key, gui = gui, text = text, buy = buyButton, closers = closers, prompting = false }
		for _, button in closers do
			button.Activated:Connect(decline)
		end
		buyButton.Activated:Connect(buy)

		if key == "keep_loot" then
			holdStarter = true
		end
		Remotes.get("ClientEvent"):FireServer("offer_view", key)
	end)
end

local function step()
	local state = ClientState.get()
	if not HubMenu.inHub() then
		-- The server drops the pending bag and the offers list on lane entry.
		close()
		table.clear(dismissed)
		holdStarter = false
		return
	end
	if open then
		if open.prompting or stillValid(open.key, state) then
			open.text.Text = body(open.key, state)
		else
			close()
		end
		return
	end
	if pending or hubWindowOpen() then
		return
	end
	local playerGui = Players.LocalPlayer:FindFirstChild("PlayerGui")
	if not playerGui or playerGui:FindFirstChild("JoinCard") or playerGui:FindFirstChild("SummonReveal") then
		return
	end
	local key = nextKey(state)
	if key then
		show(key, state)
	end
end

function OfferCards.start(_state)
	for key in ITEMS do
		local entry, ref = item(key)
		if entry.id > 0 then
			task.spawn(function()
				local infoType = if ref.kind == "passes" then Enum.InfoType.GamePass else Enum.InfoType.Product
				local ok, info = pcall(function()
					return MarketplaceService:GetProductInfoAsync(entry.id, infoType)
				end)
				if ok and type(info.PriceInRobux) == "number" then
					prices[key] = info.PriceInRobux
					if open and open.key == key then
						open.buy.Text = ("Buy · %d R$"):format(info.PriceInRobux)
					end
				end
			end)
		end
	end
	MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, productId, purchased)
		if userId == Players.LocalPlayer.UserId then
			promptFinished(productId, purchased)
		end
	end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if player == Players.LocalPlayer then
			promptFinished(passId, purchased)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(LAYOUT.pollS)
			step()
		end
	end)
end

return OfferCards
