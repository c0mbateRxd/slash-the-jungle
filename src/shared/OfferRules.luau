-- Pure offer, timer grey-out and restricted-market rules (GDD 06, GDD 18; design item 8b).
-- state is the client snapshot plus cardOpen and the session counters:
--   inLane, inMegaPod, cardOpen, restricted, Passes, StarterPack {shownUtc, bought},
--   Potions {luck50, luck100}, paidLuckUntil, LastLungsOfferUtc, PendingKeepLootBag/bag,
--   banksNoAfford, coins2xShown; optional nowUtc overrides os.time() for tests.
local Economy = require(script.Parent.Config.Economy)
local Products = require(script.Parent.Config.Products)

local OfferRules = {}

-- Decision-point offer keys only (GDD 10 offer_view triggers); keep_loot, lungs and starter
-- limits are enforced by the server as well. Unknown keys never show.
local OFFER_KEYS = {
	keep_loot = true,
	lungs = true,
	starter = true,
	coins2x = true,
	crystals = true,
}

local function nowOf(state)
	local now = state and state.nowUtc
	if type(now) == "number" then
		return now
	end
	return os.time()
end

function OfferRules.canShow(state, offerKey)
	if type(state) ~= "table" or not OFFER_KEYS[offerKey] then
		return false
	end
	if state.inLane == true or state.inMegaPod == true or state.cardOpen == true then
		return false
	end

	if offerKey == "keep_loot" then
		return (tonumber(state.PendingKeepLootBag) or 0) > 0 or (tonumber(state.bag) or 0) > 0
	end

	local passes = state.Passes or state.ownedPasses

	if offerKey == "lungs" then
		if passes and passes.deep_lungs then
			return false
		end
		local last = tonumber(state.LastLungsOfferUtc) or 0
		return last <= 0 or nowOf(state) - last >= Economy.offers.lungs_cooldown_s
	end

	if offerKey == "starter" then
		local starter = state.StarterPack
		if type(starter) ~= "table" or starter.bought == true then
			return false
		end
		local shownUtc = tonumber(starter.shownUtc) or 0
		if shownUtc == 0 then
			-- First card; Economy queues it and offer_view stamps shownUtc.
			return true
		end
		local now = nowOf(state)
		return now >= shownUtc and now - shownUtc < Economy.offers.starter_duration_s
	end

	if offerKey == "coins2x" then
		if (passes and passes.coins2x) or state.coins2xShown == true then
			return false
		end
		return (tonumber(state.banksNoAfford) or 0) >= Economy.offers.coins_card_banks
	end

	-- "crystals": strip on the Summon screen, hidden in restricted markets.
	return state.restricted ~= true
end

-- Luck potions and Server Luck are greyed out once more than 45 min remain (60 min cap).
function OfferRules.isGreyed(state, itemKey)
	if type(state) ~= "table" then
		return false
	end
	local endUtc
	if itemKey == "luck50" then
		endUtc = state.Potions and tonumber(state.Potions.luck50) or 0
	elseif itemKey == "luck100" then
		endUtc = state.Potions and tonumber(state.Potions.luck100) or 0
	elseif itemKey == "server_luck" then
		endUtc = tonumber(state.paidLuckUntil) or 0
	else
		return false
	end
	return endUtc - nowOf(state) > Economy.potions_grey_above_s
end

-- Paid random products hidden from restricted players (crystals, scroll packs, luck pass, potions, Server Luck).
function OfferRules.isHidden(state, itemKey)
	if type(state) ~= "table" or state.restricted ~= true then
		return false
	end
	local entry = Products.products[itemKey] or Products.passes[itemKey]
	return entry ~= nil and entry.restricted ~= nil and entry.restricted.hidden == true
end

function OfferRules.selfTest()
	local now = 1000000
	local base = {
		nowUtc = now,
		inLane = false,
		cardOpen = false,
		inMegaPod = false,
		Passes = { deep_lungs = false, coins2x = false },
		StarterPack = { shownUtc = 0, bought = false },
		Potions = { luck50 = 0, luck100 = 0 },
		paidLuckUntil = 0,
		LastLungsOfferUtc = 0,
		PendingKeepLootBag = 0,
		banksNoAfford = 0,
		coins2xShown = false,
		restricted = false,
	}

	-- No card shows in the lane, in the Mega-Pod or over another open card.
	local allow = {
		keep_loot = { PendingKeepLootBag = 100 },
		lungs = {},
		starter = { StarterPack = { shownUtc = now - 60, bought = false } },
		coins2x = { banksNoAfford = Economy.offers.coins_card_banks },
		crystals = {},
	}
	for key, extra in allow do
		local state = table.clone(base)
		for k, v in extra do
			state[k] = v
		end
		assert(OfferRules.canShow(state, key), "OfferRules.selfTest: " .. key .. " should show in the hub")
		for _, gate in { "inLane", "inMegaPod", "cardOpen" } do
			local blocked = table.clone(state)
			blocked[gate] = true
			assert(not OfferRules.canShow(blocked, key), "OfferRules.selfTest: " .. key .. " showed while " .. gate)
		end
	end
	assert(not OfferRules.canShow(base, "not_an_offer"), "OfferRules.selfTest: unknown key shown")
	assert(not OfferRules.canShow(nil, "starter"), "OfferRules.selfTest: nil state shown")

	-- Starter Pack: real 24 h window from shownUtc.
	local sp = table.clone(base)
	sp.StarterPack = { shownUtc = now - Economy.offers.starter_duration_s + 1, bought = false }
	assert(OfferRules.canShow(sp, "starter"), "OfferRules.selfTest: starter blocked inside 24 h")
	sp.StarterPack = { shownUtc = now - Economy.offers.starter_duration_s, bought = false }
	assert(not OfferRules.canShow(sp, "starter"), "OfferRules.selfTest: starter shown at expiry")
	sp.StarterPack = { shownUtc = now - Economy.offers.starter_duration_s - 1, bought = false }
	assert(not OfferRules.canShow(sp, "starter"), "OfferRules.selfTest: starter shown after expiry")
	sp.StarterPack = { shownUtc = now + 1, bought = false }
	assert(not OfferRules.canShow(sp, "starter"), "OfferRules.selfTest: starter shown before shownUtc")
	sp.StarterPack = { shownUtc = 0, bought = false }
	assert(OfferRules.canShow(sp, "starter"), "OfferRules.selfTest: starter first show blocked")
	sp.StarterPack = { shownUtc = now - 60, bought = true }
	assert(not OfferRules.canShow(sp, "starter"), "OfferRules.selfTest: bought starter shown")

	-- Deep Lungs: not owned, once per cooldown.
	local lungs = table.clone(base)
	lungs.LastLungsOfferUtc = now - Economy.offers.lungs_cooldown_s + 1
	assert(not OfferRules.canShow(lungs, "lungs"), "OfferRules.selfTest: lungs shown inside cooldown")
	lungs.LastLungsOfferUtc = now - Economy.offers.lungs_cooldown_s
	assert(OfferRules.canShow(lungs, "lungs"), "OfferRules.selfTest: lungs blocked after cooldown")
	lungs.LastLungsOfferUtc = 0
	lungs.Passes = { deep_lungs = true, coins2x = false }
	assert(not OfferRules.canShow(lungs, "lungs"), "OfferRules.selfTest: lungs shown to owner")

	-- 2x Amber: 3 banks without an affordable upgrade, once per session, not owned.
	local c2 = table.clone(base)
	c2.banksNoAfford = Economy.offers.coins_card_banks - 1
	assert(not OfferRules.canShow(c2, "coins2x"), "OfferRules.selfTest: coins2x shown before enough banks")
	c2.banksNoAfford = Economy.offers.coins_card_banks
	assert(OfferRules.canShow(c2, "coins2x"), "OfferRules.selfTest: coins2x blocked after enough banks")
	c2.coins2xShown = true
	assert(not OfferRules.canShow(c2, "coins2x"), "OfferRules.selfTest: coins2x shown twice")
	c2.coins2xShown = false
	c2.Passes = { deep_lungs = false, coins2x = true }
	assert(not OfferRules.canShow(c2, "coins2x"), "OfferRules.selfTest: coins2x shown to owner")

	-- Keep Loot: only with a non-empty bag.
	assert(not OfferRules.canShow(base, "keep_loot"), "OfferRules.selfTest: keep_loot shown with empty bag")
	local kl = table.clone(base)
	kl.PendingKeepLootBag = 1
	assert(OfferRules.canShow(kl, "keep_loot"), "OfferRules.selfTest: keep_loot blocked with pending bag")
	kl.PendingKeepLootBag = 0
	kl.bag = 1
	assert(OfferRules.canShow(kl, "keep_loot"), "OfferRules.selfTest: keep_loot blocked with bag")

	-- Crystals strip hidden for restricted players.
	local restricted = table.clone(base)
	restricted.restricted = true
	assert(not OfferRules.canShow(restricted, "crystals"), "OfferRules.selfTest: crystals shown restricted")

	-- Potion grey-out: strictly more than 45 min (potions_grey_above_s) left.
	local grey = table.clone(base)
	grey.Potions = {
		luck50 = now + Economy.potions_grey_above_s,
		luck100 = now + Economy.potions_grey_above_s + 1,
	}
	grey.paidLuckUntil = now + Economy.potions_grey_above_s + 1
	assert(not OfferRules.isGreyed(grey, "luck50"), "OfferRules.selfTest: luck50 greyed at 45 min left")
	assert(OfferRules.isGreyed(grey, "luck100"), "OfferRules.selfTest: luck100 not greyed above 45 min left")
	assert(OfferRules.isGreyed(grey, "server_luck"), "OfferRules.selfTest: server_luck not greyed above 45 min left")
	grey.paidLuckUntil = now + Economy.potions_grey_above_s
	assert(not OfferRules.isGreyed(grey, "server_luck"), "OfferRules.selfTest: server_luck greyed at 45 min left")
	grey.Potions = { luck50 = 0, luck100 = now - 1 }
	assert(
		not OfferRules.isGreyed(grey, "luck50") and not OfferRules.isGreyed(grey, "luck100"),
		"OfferRules.selfTest: expired potion greyed"
	)
	assert(not OfferRules.isGreyed(grey, "vip"), "OfferRules.selfTest: non-timed item greyed")

	-- Catalog and restricted-market variants (GDD 18).
	local hiddenCount = 0
	local function checkCatalog(entries)
		for key, entry in entries do
			assert(
				type(entry.id) == "number" and type(entry.price) == "number" and entry.price > 0 and type(entry.grant) == "table",
				"OfferRules.selfTest: bad catalog entry " .. key
			)
			local isHidden = OfferRules.isHidden({ restricted = true }, key)
			if entry.restricted and entry.restricted.hidden then
				hiddenCount += 1
				assert(isHidden, "OfferRules.selfTest: restricted did not hide " .. key)
			else
				assert(not isHidden, "OfferRules.selfTest: restricted hid " .. key)
			end
			assert(not OfferRules.isHidden(base, key), "OfferRules.selfTest: unrestricted hid " .. key)
		end
	end
	checkCatalog(Products.passes)
	checkCatalog(Products.products)
	assert(hiddenCount == 11, "OfferRules.selfTest: expected 11 restricted-hidden products, got " .. tostring(hiddenCount))

	local starter = Products.products.starter
	assert(starter.grant.heroId == Economy.starter_hero_id and starter.grant.crystals == 500, "OfferRules.selfTest: starter grant")
	local starterRestricted = starter.restricted and starter.restricted.grant
	assert(
		starterRestricted ~= nil
			and starterRestricted.heroId == Economy.starter_hero_id
			and starterRestricted.crystals == nil,
		"OfferRules.selfTest: restricted starter must grant hero only"
	)
	local vip = Products.passes.vip
	assert(
		vip.grant.luckMult == Economy.passes.vip.luck_mult
			and vip.grant.gemMult == Economy.passes.vip.gem_mult
			and vip.grant.dailyGems == Economy.passes.vip.daily_gems,
		"OfferRules.selfTest: vip grant"
	)
	local vipRestricted = vip.restricted and vip.restricted.grant
	assert(
		vipRestricted ~= nil
			and vipRestricted.coinMult == Economy.passes.vip.restricted_coin_mult
			and vipRestricted.luckMult == nil
			and vipRestricted.gemMult == nil
			and vipRestricted.dailyGems == nil,
		"OfferRules.selfTest: restricted vip must trade luck and Gems for coins"
	)
end

return OfferRules
