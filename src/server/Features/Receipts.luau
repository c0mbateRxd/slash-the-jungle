-- ProcessReceipt, pass purchases and the product grant table (design item 17, GDD 09 "Receipts").
-- Ownership of passes on join is checked by PlayerData; this module handles purchases made in the server.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Economy = require(Config:WaitForChild("Economy"))
local Products = require(Config:WaitForChild("Products"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local Server = script.Parent.Parent
local PlayerData = require(Server:WaitForChild("Data"):WaitForChild("PlayerData"))
local LiveOps = require(Server:WaitForChild("LiveOps"))
local Telemetry = require(Server:WaitForChild("Telemetry"))

local OFFER_KEYS = {
	keep_loot = "keep_loot",
	starter = "starter",
	coins2x = "coins2x",
	deep_lungs = "lungs",
	crystals_300 = "crystals",
	crystals_900 = "crystals",
	crystals_2000 = "crystals",
	crystals_4500 = "crystals",
	crystals_10000 = "crystals",
}

local function idMap(entries)
	local map = {}
	for key, entry in entries do
		-- 0 = not created in the Creator Dashboard yet.
		if entry.id > 0 then
			map[entry.id] = key
		end
	end
	return map
end

local productById = idMap(Products.products)
local passById = idMap(Products.passes)
local lastServerLuckAnnounce = 0

local Receipts = {}

local function warnFailure(player, reason)
	warn(("[receipts] user=%d job=%s place=%d reason=%s"):format(player.UserId, game.JobId, game.PlaceVersion, reason))
end

-- Sibling features are looked up when needed: they load after this module (name order).
local function feature(name)
	local module = script.Parent:FindFirstChild(name)
	return if module then require(module) else nil
end

local function recordOfferBuy(player, key)
	local offer = OFFER_KEYS[key]
	local meta = offer and feature("Meta")
	if meta and meta.recordOfferBuy then
		local ok, err = pcall(meta.recordOfferBuy, player, offer)
		if not ok then
			warnFailure(player, "recordOfferBuy: " .. tostring(err))
		end
	end
end

local function isSaved(profile, purchaseId)
	local saved = profile.LastSavedData
	return saved ~= nil and saved.PurchaseIdCache ~= nil and table.find(saved.PurchaseIdCache, purchaseId) ~= nil
end

-- The idempotency core. grant() must not yield; it returns false to leave the receipt unprocessed.
-- save() yields until the id is in LastSavedData and returns whether it got there.
local function process(profile, purchaseId, grant, save)
	if isSaved(profile, purchaseId) then
		return "cached"
	end
	local cache = profile.Data.PurchaseIdCache
	if not table.find(cache, purchaseId) then
		if grant() == false then
			return "error"
		end
		table.insert(cache, purchaseId)
		while #cache > Economy.purchase_cache_max do
			table.remove(cache, 1)
		end
	end
	return if save() then "granted" else "timeout"
end

-- Applies one grant table to profile.Data. Returns the changed keys (or false: nothing to pay, retry later)
-- and the granted hero's roll result.
local function applyGrant(profile, grant, now, addHero)
	local data = profile.Data
	local changed = {}
	local result = nil

	if grant.heroId then
		-- Starter Pack: once per account, even if the offer timer has expired.
		if data.StarterPack.bought then
			return changed
		end
		-- First, so an error here leaves nothing half granted.
		result = addHero(profile, grant.heroId, false, true)
		data.StarterPack.bought = true
		changed = { "Heroes", "Squad", "NextHeroUid", "SeenHeroes", "Gems", "StarterPack" }
	end
	if grant.crystals then
		data.Crystals += grant.crystals
		table.insert(changed, "Crystals")
	end
	if grant.scrolls then
		data.TraitScrolls += grant.scrolls
		table.insert(changed, "TraitScrolls")
	end
	if grant.potion then
		local key = grant.potion
		local ends = math.max(now, data.Potions[key]) + Economy.potions[key].seconds
		data.Potions[key] = math.min(ends, now + Economy.potions.max_remaining_s)
		table.insert(changed, "Potions")
	end
	if grant.keepLoot then
		local bag = if data.PendingKeepLootBag > 0 then data.PendingKeepLootBag else data.LastKeepLootBag
		if not (bag > 0) then
			return false
		end
		data.Coins += bag
		data.PendingKeepLootBag = 0
		data.LastKeepLootBag = 0
		changed = { "Coins", "PendingKeepLootBag", "LastKeepLootBag" }
	end

	return changed, result
end

local function announceServerLuck(player)
	local now = workspace:GetServerTimeNow()
	if now - lastServerLuckAnnounce < 1 / Economy.limits.announce_per_s then
		return
	end
	lastServerLuckAnnounce = now
	Remotes.get("Announce"):FireAllClients({ kind = "server_luck", playerName = player.DisplayName })
end

-- The grant this player may receive; nil = a paid random item a restricted player must be refused.
local function grantFor(entry, isRestricted)
	if isRestricted and entry.restricted then
		return entry.restricted.grant
	end
	return entry.grant
end

local function grantProduct(player, profile, key)
	local grant = grantFor(Products.products[key], PlayerData.isRestricted(player))
	if not grant then
		-- Unprocessed receipts are never granted; this also covers a failed PolicyService check until rejoin.
		warnFailure(player, key .. ": refused, restricted player")
		return false
	end

	if grant.heroId and profile.Data.StarterPack.bought then
		warnFailure(player, "starter bought twice, nothing granted")
	end

	local changed, result = applyGrant(profile, grant, workspace:GetServerTimeNow(), function(...)
		local summon = feature("Summon")
		assert(summon and summon.addHero, "Summon.addHero is missing")
		return summon.addHero(...)
	end)
	if changed == false then
		warnFailure(player, key .. ": no bag to pay")
		return false
	end

	if grant.serverLuck then
		LiveOps.grantServerLuck(Economy.server_luck.seconds)
		announceServerLuck(player)
	end

	local patch = {}
	for _, name in changed do
		patch[name] = profile.Data[name]
	end
	PlayerData.pushState(player, patch)
	if type(result) == "table" then
		Remotes.get("SummonResult"):FireClient(player, { results = { result } })
	end
	recordOfferBuy(player, key)
	return true
end

local function handleReceipt(player, key, purchaseId)
	-- A pending receipt can arrive at join, before the profile has loaded.
	local deadline = os.clock() + Economy.receipt_wait_s
	while not PlayerData.get(player) and player.Parent == Players and os.clock() < deadline do
		task.wait()
	end
	local profile = PlayerData.get(player)
	if not profile or not profile:IsActive() then
		return "timeout"
	end

	return process(profile, purchaseId, function()
		return grantProduct(player, profile, key)
	end, function()
		return PlayerData.saveAndWait(player, purchaseId)
	end)
end

local function processReceipt(info)
	local notYet = Enum.ProductPurchaseDecision.NotProcessedYet
	local player = Players:GetPlayerByUserId(info.PlayerId)
	if not player then
		return notYet
	end
	local key = productById[info.ProductId]
	if not key then
		warnFailure(player, ("unknown product %d"):format(info.ProductId))
		return notYet
	end

	local ok, result = pcall(handleReceipt, player, key, info.PurchaseId)
	if not ok then
		warnFailure(player, ("%s failed: %s"):format(key, tostring(result)))
		task.spawn(error, ("receipt failed user=%d product=%s err=%s"):format(player.UserId, key, tostring(result)))
		result = "error"
	end
	Telemetry.log(player, "receipt", info.CurrencySpent, { product = key, result = result })

	if result == "granted" or result == "cached" then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return notYet
end

local function onPassPrompt(player, passId, wasPurchased)
	local key = passById[passId]
	if not key or wasPurchased ~= true then
		return
	end
	-- Exploiters can fake this event, so ownership is confirmed with Roblox.
	local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, passId)
	if not ok then
		warnFailure(player, ("UserOwnsGamePassAsync(%s): %s"):format(key, tostring(owns)))
		Telemetry.log(player, "api_fail", 1, { service = "gamepass" })
		return
	end
	-- If the profile is not loaded yet, PlayerData's join check picks the pass up.
	local profile = PlayerData.get(player)
	if owns ~= true or not profile or not profile:IsActive() or profile.Data.Passes[key] then
		return
	end
	profile.Data.Passes[key] = true
	PlayerData.pushState(player, { Passes = profile.Data.Passes })
	recordOfferBuy(player, key)
end

function Receipts.start()
	MarketplaceService.ProcessReceipt = processReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(onPassPrompt)
end

function Receipts.selfTest()
	local profile = { Data = { PurchaseIdCache = {} }, LastSavedData = { PurchaseIdCache = {} } }
	local grants = 0
	local function grant()
		grants += 1
	end
	local function failedSave()
		return false
	end
	local function goodSave()
		profile.LastSavedData.PurchaseIdCache = table.clone(profile.Data.PurchaseIdCache)
		return true
	end

	-- The same purchase retried 3 times grants once.
	assert(process(profile, "a", grant, failedSave) == "timeout", "Receipts.selfTest: unsaved id must not be granted")
	assert(process(profile, "a", grant, failedSave) == "timeout", "Receipts.selfTest: memory-only id must not finish")
	assert(process(profile, "a", grant, goodSave) == "granted", "Receipts.selfTest: saved id must finish")
	assert(process(profile, "a", grant, goodSave) == "cached", "Receipts.selfTest: saved id must be cached")
	assert(grants == 1, "Receipts.selfTest: retries granted more than once")

	local function refuse()
		return false
	end
	assert(process(profile, "no", refuse, goodSave) == "error", "Receipts.selfTest: refused grant")
	assert(not table.find(profile.Data.PurchaseIdCache, "no"), "Receipts.selfTest: refused id was cached")

	for i = 1, Economy.purchase_cache_max do
		process(profile, tostring(i), grant, goodSave)
	end
	assert(#profile.Data.PurchaseIdCache == Economy.purchase_cache_max, "Receipts.selfTest: cache not capped")
	assert(not table.find(profile.Data.PurchaseIdCache, "a"), "Receipts.selfTest: oldest id not dropped")

	local data = {
		StarterPack = { bought = false },
		Crystals = 0,
		Coins = 10,
		PendingKeepLootBag = 0,
		LastKeepLootBag = 5,
		Potions = { luck50 = 0 },
	}
	local fake = { Data = data }
	local heroes = 0
	local function addHero()
		heroes += 1
	end
	for key, entry in Products.products do
		if entry.grant.crystals and not entry.grant.heroId or entry.grant.scrolls then
			assert(grantFor(entry, true) == nil, "Receipts.selfTest: restricted must be refused " .. key)
		end
		assert(grantFor(entry, false) == entry.grant, "Receipts.selfTest: unrestricted grant " .. key)
	end
	assert(grantFor(Products.products.starter, true).heroId, "Receipts.selfTest: restricted starter is hero only")

	local starter = Products.products.starter.grant
	applyGrant(fake, starter, 0, addHero)
	applyGrant(fake, starter, 0, addHero)
	assert(heroes == 1 and data.Crystals == starter.crystals, "Receipts.selfTest: starter must grant once")

	local keep = Products.products.keep_loot.grant
	assert(applyGrant(fake, keep, 0, addHero), "Receipts.selfTest: keep loot refused")
	assert(data.Coins == 15 and data.LastKeepLootBag == 0, "Receipts.selfTest: keep loot must pay the last bag")
	assert(applyGrant(fake, keep, 0, addHero) == false, "Receipts.selfTest: empty bag must not be granted")
	data.PendingKeepLootBag, data.LastKeepLootBag = 3, 7
	applyGrant(fake, keep, 0, addHero)
	assert(data.Coins == 18, "Receipts.selfTest: pending bag comes first")

	for _ = 1, 10 do
		applyGrant(fake, Products.products.luck50.grant, 100, addHero)
	end
	assert(data.Potions.luck50 == 100 + Economy.potions.max_remaining_s, "Receipts.selfTest: potion time not capped")
end

return Receipts
