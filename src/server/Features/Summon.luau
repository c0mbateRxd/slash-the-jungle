-- Summons, hero grants, traits, squad and the FTUE Epic (design item 16, GDD 03).
-- Remote arguments are positional, like BuyUpgrade: Summon(currency, count), RollTrait(uid),
-- ConfirmTrait(accept), SetSquad(uids), MarkHeroSeen(heroIds), Claim("free_summon").
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Economy = require(Config:WaitForChild("Economy"))
local Heroes = require(Config:WaitForChild("Heroes"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SummonOdds = require(Shared:WaitForChild("SummonOdds"))

local Server = script.Parent.Parent
local RemoteGuard = require(Server:WaitForChild("Security"):WaitForChild("RemoteGuard"))
local PlayerData = require(Server:WaitForChild("Data"):WaitForChild("PlayerData"))
local Telemetry = require(Server:WaitForChild("Telemetry"))
local Lane = require(Server:WaitForChild("Lane"))
local LiveOps = require(Server:WaitForChild("LiveOps"))
local Badges = require(Server:WaitForChild("Badges"))
local Pets = require(script.Parent:WaitForChild("Pets"))

-- Step ids from GDD 06 (names in Telemetry); steps 1-6 belong to Ftue.luau.
local FTUE_STEP = { first_upgrade = 6, epic_granted = 7, second_summon = 8 }
-- shortcut: a hero id here, not in Economy.json (not in this task's files); move it there with the other *_id keys.
local STARTER_HERO_ID = "kenta_windstep"
local SECONDS_PER_HOUR = 60 * 60

local VALID_CURRENCIES = { gems = "Gems", crystals = "Crystals" }
local VALID_COUNTS = { [1] = true, [10] = true }

local Summon = {}

local rng = Random.new()
local lastCall = {} -- [player] = { [remote name] = time }
local lastAnnounce = -math.huge
local summonedAfterBank = {} -- [player] = true; step 8 waits here until the steps before it are done

local function allow(player, key, perSecond)
	local calls = lastCall[player]
	if not calls then
		calls = {}
		lastCall[player] = calls
	end
	local now = workspace:GetServerTimeNow()
	if calls[key] and now - calls[key] < 1 / perSecond then
		return false
	end
	calls[key] = now
	return true
end

local function activeProfile(player)
	local profile = PlayerData.get(player)
	if profile and profile:IsActive() then
		return profile
	end
	return nil
end

local function squadSize(data)
	return Economy.squad_size + (if data.Passes.extra_slot then Economy.passes.extra_slot.squad_add else 0)
end

local function findByUid(data, uid)
	for _, entry in data.Heroes do
		if entry.uid == uid then
			return entry
		end
	end
	return nil
end

local function pushHeroes(player, data)
	PlayerData.pushState(player, {
		Gems = data.Gems,
		Crystals = data.Crystals,
		Heroes = data.Heroes,
		NextHeroUid = data.NextHeroUid,
		Squad = data.Squad,
		Pity = data.Pity,
		SummonCount = data.SummonCount,
		Elixirs = data.Elixirs,
		LockedHeroes = data.LockedHeroes,
		AutoConvert = data.AutoConvert,
	})
end

-- The one path every hero grant goes through. Returns the SummonResult row and the entry's uid
-- (nil when a full storage turned a new hero into Gems). The caller pushes State.
function Summon.addHero(profile, heroId, shiny, replaceWeakest)
	local data = profile.Data
	local rarity = Heroes[heroId].rarity
	local result = { heroId = heroId, shiny = shiny, rarity = rarity, starUp = false, overflowGems = 0 }
	-- Gems are whole numbers and are not round3'd: rounding up would refund part of a summon at high balances.
	local function overflow()
		result.overflowGems = Economy.dupe_overflow_gems[rarity]
		data.Gems += result.overflowGems
	end

	for _, entry in data.Heroes do
		if entry.heroId == heroId and entry.shiny == shiny then
			if entry.stars < Economy.awaken_max then
				entry.stars += 1
				result.starUp = true
			else
				overflow()
			end
			return result, entry.uid
		end
	end

	if #data.Heroes >= Economy.hero_storage_max then
		overflow()
		return result, nil
	end

	local entry = { uid = data.NextHeroUid, heroId = heroId, rarity = rarity, shiny = shiny, stars = 0, trait = false }
	data.NextHeroUid += 1
	table.insert(data.Heroes, entry)

	if #data.Squad < squadSize(data) then
		table.insert(data.Squad, entry.uid)
	elseif replaceWeakest then
		local weakest, weakestBonus = nil, math.huge
		for slot, uid in data.Squad do
			local bonus = Formulas.heroBonus(findByUid(data, uid))
			if bonus < weakestBonus then
				weakest, weakestBonus = slot, bonus
			end
		end
		if weakest and Formulas.heroBonus(entry) > weakestBonus then
			data.Squad[weakest] = entry.uid
		end
	end
	return result, entry.uid
end

local function uniqueHeroes(data)
	local seen, count = {}, 0
	for _, entry in data.Heroes do
		if not seen[entry.heroId] then
			seen[entry.heroId] = true
			count += 1
		end
	end
	return count
end

-- bonus: this roll is the 10th; elixir: flat luck for this roll only. Paid luck (passes) is off when restricted.
local function luckMods(player, profile, bonus, elixir)
	local data = profile.Data
	local paidOk = not PlayerData.isRestricted(player)
	local now = workspace:GetServerTimeNow()
	local potionAdd = 0
	if data.Potions.luck100 > now then
		potionAdd = Economy.potions.luck100.luck_add
	elseif data.Potions.luck50 > now then
		potionAdd = Economy.potions.luck50.luck_add
	end
	return {
		rebirths = data.Rebirths,
		indexAdd = SummonOdds.indexLuck(uniqueHeroes(data)),
		bonus = bonus,
		elixir = elixir,
		potionAdd = potionAdd + Pets.buffs(profile).luck,
		serverAdd = LiveOps.serverLuckAdd(),
		eventAdd = LiveOps.current().luckAdd,
		lucky = data.Passes.lucky and paidOk,
		vip = data.Passes.vip and paidOk,
	}
end

-- Final luck for rolls outside summons (pets use it on their tier odds).
function Summon.luck(player, profile)
	return SummonOdds.finalLuck(luckMods(player, profile))
end

-- Every Mythic and Secret pull, Shiny or not.
local function isAnnounceable(rarity)
	return rarity >= Economy.launch.announce_min_rarity
end

-- Ftue.luau accepts only FtueStep + 1, so writing 7 or 8 early would reject the client's later
-- reports. They wait for step 6. Returns the steps applied, in order.
local function advanceFtue(data, summoned)
	local steps = {}
	if data.FtueStep == FTUE_STEP.first_upgrade and data.FtueEpicGranted then
		data.FtueStep = FTUE_STEP.epic_granted
		table.insert(steps, data.FtueStep)
	end
	if data.FtueStep == FTUE_STEP.epic_granted and summoned then
		data.FtueStep = FTUE_STEP.second_summon
		table.insert(steps, data.FtueStep)
	end
	return steps
end

local function syncFtue(player)
	local profile = activeProfile(player)
	if not profile then
		return
	end
	local steps = advanceFtue(profile.Data, summonedAfterBank[player])
	for _, step in steps do
		Telemetry.log(player, "ftue_step", step)
	end
	if #steps > 0 then
		PlayerData.pushState(player, { FtueStep = profile.Data.FtueStep })
	end
end

local function announce(player, result)
	local now = workspace:GetServerTimeNow()
	if not isAnnounceable(result.rarity) or now - lastAnnounce < 1 / Economy.limits.announce_per_s then
		return
	end
	lastAnnounce = now
	Remotes.get("Announce"):FireAllClients({
		kind = "pull",
		playerName = player.DisplayName,
		heroId = result.heroId,
		shiny = result.shiny,
	})
end

-- True when the player's Auto-Convert filter turns this roll into Gems: a plain duplicate of an unlocked, fully
-- starred hero at Rare/Epic/Legendary (a duplicate that can still star up goes to stars). Never Shiny, Mythic, Secret (no filter key), a new hero, or a locked one.
local function autoConverts(data, heroId, shiny)
	if shiny or not data.AutoConvert[Economy.odds[Heroes[heroId].rarity][1]:lower()] then
		return false
	end
	for _, entry in data.Heroes do
		if entry.heroId == heroId and entry.shiny == shiny then
			return entry.stars >= Economy.awaken_max and not data.LockedHeroes[tostring(entry.uid)]
		end
	end
	return false
end

-- Takes one Elixir if asked for and allowed; returns its luck add (0 if none). Restricted players cannot use them.
local function spendElixir(data, wanted, restricted)
	if not wanted or restricted or not (data.Elixirs >= 1) then
		return 0
	end
	data.Elixirs -= 1
	return Economy.summon.elixir_luck
end

local function roll(player, profile, source, elixir)
	local data = profile.Data
	local bonus = SummonOdds.isBonusRoll(data.SummonCount)
	data.SummonCount += 1
	local luck = SummonOdds.finalLuck(luckMods(player, profile, bonus, elixir))
	local rarity, pity = SummonOdds.roll(rng, luck, data.Pity)
	data.Pity = pity
	local shiny = SummonOdds.rollShiny(rng, LiveOps.current().shinyMult)
	local banner = SummonOdds.banner(SummonOdds.bannerHour(workspace:GetServerTimeNow()))
	local heroId = SummonOdds.rollHero(rng, rarity, banner)
	local result
	if autoConverts(data, heroId, shiny) then
		local gems = Economy.dupe_overflow_gems[rarity]
		data.Gems += gems
		result = { heroId = heroId, shiny = shiny, rarity = rarity, starUp = false, overflowGems = gems }
	else
		result = Summon.addHero(profile, heroId, shiny, false)
	end

	Telemetry.log(player, "summon_roll", 1, { currency = source, rarity = rarity, shiny = shiny })
	-- GDD 06 step 8: any summon or free summon after the first bank (the Epic is a grant, not a roll).
	if data.FirstBankDone then
		summonedAfterBank[player] = true
		syncFtue(player)
	end
	announce(player, result)
	local rarityName = Economy.odds[rarity][1]
	if rarityName == "Mythic" or rarityName == "Secret" then
		task.spawn(Badges.award, player, "first_" .. rarityName:lower())
	end
	return result
end

local function sendResults(player, data, results)
	pushHeroes(player, data)
	Remotes.get("SummonResult"):FireClient(player, { results = results })
end

-- One unpaid roll for a caller that already charged for it (daily shop: source "shop").
function Summon.rollOne(player, source)
	local profile = activeProfile(player)
	if not profile then
		return false -- refused: DailyShop treats anything but false as granted
	end
	local result = roll(player, profile, source)
	sendResults(player, profile.Data, { result })
	return result
end

function Summon.summon(player, currency, count, useElixir)
	local field = if type(currency) == "string" then VALID_CURRENCIES[currency] else nil
	if not field or type(count) ~= "number" or not VALID_COUNTS[count] then
		return { ok = false, err = "invalid" }
	end
	local profile = activeProfile(player)
	if not profile then
		return { ok = false, err = "invalid" }
	end
	if currency == "crystals" and PlayerData.isRestricted(player) then
		return { ok = false, err = "restricted" }
	end
	local data = profile.Data
	local price = Economy.summon_cost * count
	if not (data[field] >= price) then
		return { ok = false, err = "funds" }
	end
	if useElixir == true and (PlayerData.isRestricted(player) or not (data.Elixirs >= 1)) then
		return { ok = false, err = "elixir" }
	end

	-- No yield from the checks above to the grants below.
	data[field] -= price
	local elixir = spendElixir(data, useElixir == true, false) -- one Elixir lifts the first roll of the batch only
	local results = {}
	for i = 1, count do
		results[i] = roll(player, profile, currency, if i == 1 then elixir else 0)
	end
	sendResults(player, data, results)
	return { ok = true }
end

local function freeSummonReady(lastUtc, now)
	return now - lastUtc >= Economy.free_summon_h * SECONDS_PER_HOUR
end

function Summon.claimFree(player)
	local profile = activeProfile(player)
	if not profile then
		return false
	end
	local now = math.floor(workspace:GetServerTimeNow())
	if not freeSummonReady(profile.Data.LastFreeSummonUtc, now) then
		return false
	end
	profile.Data.LastFreeSummonUtc = now
	PlayerData.pushState(player, { LastFreeSummonUtc = now })
	Summon.rollOne(player, "free")
	return true
end

-- Hero Lock: a locked hero is never touched by Auto-Convert. Keyed by tostring(uid).
function Summon.setLocked(player, uid, locked)
	local profile = activeProfile(player)
	if not profile or type(uid) ~= "number" or type(locked) ~= "boolean" or not findByUid(profile.Data, uid) then
		return false
	end
	profile.Data.LockedHeroes[tostring(uid)] = if locked then true else nil
	PlayerData.pushState(player, { LockedHeroes = profile.Data.LockedHeroes })
	return true
end

-- rarityKey: "rare", "epic" or "legendary" (the keys DataSchema defines); anything else is refused.
function Summon.setAutoConvert(player, rarityKey, on)
	local profile = activeProfile(player)
	if
		not profile
		or type(rarityKey) ~= "string"
		or type(on) ~= "boolean"
		or type(profile.Data.AutoConvert[rarityKey]) ~= "boolean"
	then
		return false
	end
	profile.Data.AutoConvert[rarityKey] = on
	PlayerData.pushState(player, { AutoConvert = profile.Data.AutoConvert })
	return true
end

-- Spends a scroll; the result waits in PendingTrait (saved) until the player confirms or discards it.
function Summon.rollTrait(player, uid)
	local profile = activeProfile(player)
	if not profile or type(uid) ~= "number" then
		return false
	end
	local data = profile.Data
	if data.PendingTrait or not (data.TraitScrolls >= 1) or not findByUid(data, uid) then
		return false
	end
	local trait, pity = SummonOdds.traitRoll(rng, data.Pity)
	data.TraitScrolls -= 1
	data.Pity = pity
	data.PendingTrait = { uid = uid, trait = trait }
	PlayerData.pushState(player, { TraitScrolls = data.TraitScrolls, Pity = pity, PendingTrait = data.PendingTrait })
	return true
end

function Summon.confirmTrait(player, accept)
	local profile = activeProfile(player)
	if not profile or type(accept) ~= "boolean" or not profile.Data.PendingTrait then
		return false
	end
	local data = profile.Data
	local entry = findByUid(data, data.PendingTrait.uid)
	if accept and entry then
		entry.trait = data.PendingTrait.trait
	end
	data.PendingTrait = false
	PlayerData.pushState(player, { Heroes = data.Heroes, PendingTrait = false })
	return true
end

-- A copy of uids if it is a plain array of different owned uids that fits the squad, else nil.
local function validSquad(data, uids)
	if type(uids) ~= "table" then
		return nil
	end
	local size, keys = squadSize(data), 0
	for _ in uids do
		keys += 1
		if keys > size then
			return nil
		end
	end
	local squad, seen = {}, {}
	for i = 1, keys do
		local uid = uids[i]
		if type(uid) ~= "number" or seen[uid] or not findByUid(data, uid) then
			return nil
		end
		seen[uid] = true
		squad[i] = uid
	end
	return squad
end

function Summon.setSquad(player, uids)
	local profile = activeProfile(player)
	local squad = profile and validSquad(profile.Data, uids)
	if not squad then
		return false
	end
	profile.Data.Squad = squad
	PlayerData.pushState(player, { Squad = squad })
	return true
end

function Summon.markHeroSeen(player, heroIds)
	local profile = activeProfile(player)
	if not profile or type(heroIds) ~= "table" then
		return
	end
	local seen = profile.Data.SeenHeroes
	for i = 1, Economy.limits.mark_seen_max do
		local id = heroIds[i]
		if type(id) == "string" and Heroes[id] then
			seen[id] = true
		end
	end
	PlayerData.pushState(player, { SeenHeroes = seen })
end

-- Grants a hero and makes it squad lead.
local function grantAsLead(profile, heroId)
	local data = profile.Data
	local _, uid = Summon.addHero(profile, heroId, false, false)
	if not uid then
		return
	end
	local slot = table.find(data.Squad, uid)
	if slot then
		table.remove(data.Squad, slot)
	end
	table.insert(data.Squad, 1, uid)
	while #data.Squad > squadSize(data) do
		table.remove(data.Squad)
	end
end

-- Grants the scripted Epic as squad lead.
local function grantFtueEpic(profile)
	profile.Data.FtueEpicGranted = true
	grantAsLead(profile, Economy.ftue_epic_id)
end

-- A profile with no heroes gets one Rare as lead, so the player always has a hero to morph into.
function Summon.grantStarter(player)
	local profile = activeProfile(player)
	if not profile or #profile.Data.Heroes > 0 then
		return
	end
	grantAsLead(profile, STARTER_HERO_ID)
	pushHeroes(player, profile.Data)
end

-- The Epic's reveal waits for the first bank, and plays in the hub only.
local function revealFtueEpic(player)
	local profile = activeProfile(player)
	if not profile then
		return
	end
	local data = profile.Data
	if not data.FtueEpicGranted or data.FtueEpicRevealed or not data.FirstBankDone then
		return
	end
	data.FtueEpicRevealed = true
	PlayerData.pushState(player, { FtueEpicRevealed = true })
	Remotes.get("SummonResult"):FireClient(player, {
		results = {
			{
				heroId = Economy.ftue_epic_id,
				shiny = false,
				rarity = Heroes[Economy.ftue_epic_id].rarity,
				starUp = false,
				overflowGems = 0,
			},
		},
	})
end

local function onLoaded(player)
	local profile = activeProfile(player)
	if not profile then
		return
	end
	Summon.grantStarter(player)
	syncFtue(player)
	-- Bootstrap connected first, so InitState is already on its way.
	revealFtueEpic(player)
	if profile.Data.FtueEpicGranted then
		return
	end
	task.delay(Economy.ftue_epic_s, function()
		if activeProfile(player) ~= profile or profile.Data.FtueEpicGranted then
			return
		end
		local data = profile.Data
		grantFtueEpic(profile)
		syncFtue(player)
		PlayerData.pushState(player, { FtueEpicGranted = true })
		pushHeroes(player, data)
		if Lane.getServerX(player) <= 0 then
			revealFtueEpic(player)
		end
	end)
end

function Summon.selfTest()
	SummonOdds.selfTest()

	local data = { Gems = 0, Heroes = {}, NextHeroUid = 1, Squad = {}, Passes = { extra_slot = false } }
	local profile = { Data = data }
	for _, id in { "kenta_windstep", "mira_sparkfist", "yuki_frostbow" } do
		Summon.addHero(profile, id, false, false)
	end
	assert(#data.Squad == 3, "Summon.selfTest: new heroes must fill free squad slots")

	local result, uid = Summon.addHero(profile, "kenta_windstep", false, false)
	assert(result.starUp and uid == 1 and #data.Heroes == 3, "Summon.selfTest: duplicate must add a star")
	findByUid(data, 1).stars = Economy.awaken_max
	result = Summon.addHero(profile, "kenta_windstep", false, false)
	assert(data.Gems == Economy.dupe_overflow_gems[1] and result.overflowGems == data.Gems, "Summon.selfTest: overflow")

	Summon.addHero(profile, "ryo_thunderstep", false, false)
	assert(#data.Squad == 3 and not table.find(data.Squad, 4), "Summon.selfTest: full squad must not change")
	Summon.addHero(profile, "rootking_eon", false, true)
	assert(table.find(data.Squad, 5), "Summon.selfTest: stronger hero must replace the weakest")

	grantFtueEpic(profile)
	assert(data.Squad[1] == 4 and #data.Squad == 3, "Summon.selfTest: FTUE Epic must lead a trimmed squad")

	assert(validSquad(data, { 2, 1 }), "Summon.selfTest: valid squad rejected")
	for _, bad in { { 1, 1 }, { 99 }, { 1, 2, 3, 4 }, { "1" }, { [2] = 1 }, "1" } do
		assert(validSquad(data, bad) == nil, "Summon.selfTest: bad squad accepted")
	end

	local full = { Data = { Gems = 0, Heroes = {}, NextHeroUid = 1, Squad = {}, Passes = { extra_slot = false } } }
	for i = 1, Economy.hero_storage_max do
		full.Data.Heroes[i] = { uid = i, heroId = "unknown", shiny = false, stars = 0 }
	end
	local _, fullUid = Summon.addHero(full, "kenta_windstep", false, false)
	assert(fullUid == nil and full.Data.Gems > 0 and #full.Data.Heroes == Economy.hero_storage_max, "Summon.selfTest: storage cap")

	assert(isAnnounceable(4) and isAnnounceable(5), "Summon.selfTest: Mythic and Secret are announced")
	assert(not isAnnounceable(3), "Summon.selfTest: Legendary is not announced")
	local wait4h = Economy.free_summon_h * SECONDS_PER_HOUR
	assert(freeSummonReady(0, wait4h) and not freeSummonReady(1, wait4h), "Summon.selfTest: free summon timer")

	-- Elixir: one per batch, never for a restricted player, nothing without stock.
	local stock = { Elixirs = 2 }
	assert(spendElixir(stock, true, false) == Economy.summon.elixir_luck and stock.Elixirs == 1, "Summon.selfTest: elixir spent once")
	assert(spendElixir(stock, false, false) == 0 and stock.Elixirs == 1, "Summon.selfTest: elixir not asked for")
	assert(spendElixir(stock, true, true) == 0 and stock.Elixirs == 1, "Summon.selfTest: restricted elixir")
	assert(spendElixir({ Elixirs = 0 }, true, false) == 0, "Summon.selfTest: no elixir in stock")

	-- Auto-Convert: duplicates of unlocked non-Shiny Rare/Epic/Legendary only.
	local conv = {
		AutoConvert = { rare = true, epic = true, legendary = true },
		LockedHeroes = { ["2"] = true },
		Heroes = {
			{ uid = 1, heroId = "kenta_windstep", shiny = false, stars = Economy.awaken_max },
			{ uid = 2, heroId = "mira_sparkfist", shiny = false, stars = Economy.awaken_max },
		},
	}
	assert(autoConverts(conv, "kenta_windstep", false), "Summon.selfTest: duplicate must convert")
	assert(not autoConverts(conv, "kenta_windstep", true), "Summon.selfTest: Shiny must not convert")
	assert(not autoConverts(conv, "mira_sparkfist", false), "Summon.selfTest: locked hero must not convert")
	assert(not autoConverts(conv, "yuki_frostbow", false), "Summon.selfTest: new hero must not convert")
	assert(not autoConverts(conv, "rootking_eon", false), "Summon.selfTest: unfiltered rarity must not convert")
	conv.Heroes[1].stars = Economy.awaken_max - 1
	assert(not autoConverts(conv, "kenta_windstep", false), "Summon.selfTest: duplicate that can star up must not convert")
	conv.Heroes[1].stars = Economy.awaken_max
	conv.AutoConvert.rare = false
	assert(not autoConverts(conv, "kenta_windstep", false), "Summon.selfTest: filter off")

	local ftue = { FtueStep = 4, FtueEpicGranted = true }
	assert(#advanceFtue(ftue, true) == 0 and ftue.FtueStep == 4, "Summon.selfTest: FTUE must not skip client steps")
	ftue.FtueStep = FTUE_STEP.first_upgrade
	assert(#advanceFtue(ftue, true) == 2 and ftue.FtueStep == FTUE_STEP.second_summon, "Summon.selfTest: FTUE catch-up")
	assert(#advanceFtue(ftue, true) == 0, "Summon.selfTest: FTUE steps log once")
end

function Summon.start()
	local limits = Economy.limits

	Remotes.get("Summon").OnServerInvoke = RemoteGuard.wrap(
		"Summon",
		{ { t = "string" }, { t = "number", int = true, min = 1, max = 10 }, { t = "boolean", optional = true } },
		function(player, currency, count, useElixir)
			if not allow(player, "summon", limits.summon_per_s) then
				return { ok = false, err = "rate_limit" }
			end
			return Summon.summon(player, currency, count, useElixir)
		end,
		{ ok = false, err = "invalid" }
	)

	local function on(name, perSecond, schema, handler)
		Remotes.get(name).OnServerEvent:Connect(RemoteGuard.wrap(name, schema, function(player, ...)
			if allow(player, name, perSecond) then
				handler(player, ...)
			end
		end))
	end
	local uid = { t = "number", int = true, min = 0 }
	on("RollTrait", limits.trait_roll_per_s, { uid }, Summon.rollTrait)
	on("ConfirmTrait", limits.trait_roll_per_s, { { t = "boolean" } }, Summon.confirmTrait)
	on("SetSquad", limits.default_remote_per_s, { { t = "table" } }, Summon.setSquad)
	on("LockHero", limits.default_remote_per_s, { uid, { t = "boolean" } }, Summon.setLocked)
	on("SetAutoConvert", limits.default_remote_per_s, { { t = "string", max = limits.code_max_len }, { t = "boolean" } }, Summon.setAutoConvert)
	on("MarkHeroSeen", limits.mark_seen_per_s, { { t = "table", maxKeys = limits.mark_seen_max } }, Summon.markHeroSeen)

	-- Claim is shared with the login reward, so filter before spending the rate limit.
	local text = { t = "string", max = limits.code_max_len }
	Remotes.get("Claim").OnServerEvent:Connect(RemoteGuard.wrap("Claim/Summon", { { anyOf = { text, { t = "table" } } } }, function(player, what)
		if what == "free_summon" and allow(player, "free_summon", limits.default_remote_per_s) then
			Summon.claimFree(player)
		end
	end))

	-- Step 6 comes from the client; defer so Ftue.luau has applied it first.
	Remotes.get("ClientEvent").OnServerEvent:Connect(RemoteGuard.wrap("ClientEvent/Summon", { text, { anyOf = { { t = "number" }, text }, optional = true } }, function(player, kind, value)
		if kind == "ftue_step" and value == FTUE_STEP.first_upgrade then
			task.defer(syncFtue, player)
		end
	end))
	PlayerData.onLoaded:Connect(onLoaded)
	Lane.onHubReturn:Connect(revealFtueEpic)
	Players.PlayerRemoving:Connect(function(player)
		lastCall[player] = nil
		summonedAfterBank[player] = nil
	end)
end

return Summon
