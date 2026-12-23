-- Daily shop (GDD 08): 4 fixed Gem slots, each once per UTC day. Hero slots go through Features/Summon:
-- rollOne(player, "shop") (false = refused) and addHero(profile, heroId, false, false) -> SummonResult entry.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Economy = require(Config:WaitForChild("Economy"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local Server = script.Parent.Parent
local RemoteGuard = require(Server:WaitForChild("Security"):WaitForChild("RemoteGuard"))
local PlayerData = require(Server:WaitForChild("Data"):WaitForChild("PlayerData"))
local LiveOps = require(Server:WaitForChild("LiveOps"))
local Lane = require(Server:WaitForChild("Lane"))

local SLOTS = Economy.daily_shop.slots
local HOUR_S = 3600
local DAY_S = 24 * HOUR_S
local EPIC = 2 -- index into Economy.odds

local DailyShop = {}

local function dayIndex(now)
	return math.floor((now - Economy.daily_shop.refresh_utc_hour * HOUR_S) / DAY_S)
end

-- FinalLuck of GDD 03, used to grey out the potion slot at the cap.
local function luck(data, ctx)
	local add = Economy.rebirth_luck * data.Rebirths + ctx.serverLuckAdd + ctx.eventLuckAdd
	for key, until_ in data.Potions do
		if until_ > ctx.now then
			add += Economy.potions[key].luck_add
		end
	end
	local mult = if data.Passes.lucky then Economy.passes.lucky.luck_mult else 1
	if data.Passes.vip and not ctx.restricted then
		mult *= Economy.passes.vip.luck_mult
	end
	return math.min(Economy.luck_cap, (1 + add) * mult)
end

local function featuredEpic(heroes, day)
	local epics = {}
	for id, hero in heroes do
		if hero.rarity == EPIC then
			table.insert(epics, id)
		end
	end
	table.sort(epics)
	return epics[day % #epics + 1]
end

local function canTakeHero(data, heroId)
	for _, hero in data.Heroes do
		if hero.heroId == heroId and not hero.shiny then
			return hero.stars < Economy.awaken_max
		end
	end
	return #data.Heroes < Economy.hero_storage_max
end

-- Gives the item of one slot. Returns false, having changed nothing, when it is refused.
local GRANTS = {
	trait_scroll = function(data)
		data.TraitScrolls += 1
		return true
	end,
	luck50_potion = function(data, ctx)
		local remaining = data.Potions.luck50 - ctx.now
		if remaining > Economy.potions_grey_above_s or luck(data, ctx) >= Economy.luck_cap then
			return false
		end
		data.Potions.luck50 = math.max(ctx.now, data.Potions.luck50) + Economy.potions.luck50.seconds
		return true
	end,
	summon_x1 = function(_, ctx)
		return ctx.rollOne ~= nil and ctx.rollOne() ~= false
	end,
	featured_epic = function(data, ctx, day)
		if not ctx.addHero or not ctx.heroes then
			return false
		end
		local heroId = featuredEpic(ctx.heroes, day)
		if not canTakeHero(data, heroId) then
			return false
		end
		return ctx.addHero(heroId) ~= false
	end,
}

-- All checks and the data change. The slot and Gems are taken before the grant so nothing can spend them twice.
local function purchase(data, slot, ctx)
	local row = SLOTS[slot]
	local day = dayIndex(ctx.now)
	local shop = data.DailyShop
	if shop.dayIndex ~= day then
		shop.dayIndex = day
		shop.bought = {}
	end
	-- String keys: a sparse number-keyed table does not survive DataStore or remote encoding.
	local key = tostring(slot)
	if shop.bought[key] or not (data.Gems >= row.gems) then
		return false
	end
	data.Gems -= row.gems
	shop.bought[key] = true
	local ok, granted = pcall(GRANTS[row.item], data, ctx, day)
	if not ok or not granted then
		data.Gems += row.gems
		shop.bought[key] = nil
		if not ok then
			warn(("DailyShop: %s failed: %s"):format(row.item, tostring(granted)))
		end
		return false
	end
	return true
end

local function optionalModule(parent, name)
	local module = parent:FindFirstChild(name)
	return if module then require(module) else nil
end

function DailyShop.buy(player, slot)
	if not LiveOps.isEnabled("daily_shop") then
		return false
	end
	local profile = PlayerData.get(player)
	if not profile or not profile:IsActive() then
		return false
	end

	local Summon = optionalModule(script.Parent, "Summon")
	local ctx = {
		now = workspace:GetServerTimeNow(),
		restricted = PlayerData.isRestricted(player),
		serverLuckAdd = LiveOps.serverLuckAdd(),
		eventLuckAdd = LiveOps.current().luckAdd,
		heroes = optionalModule(Config, "Heroes"),
	}
	if Summon and Summon.rollOne then
		ctx.rollOne = function()
			return Summon.rollOne(player, "shop")
		end
	end
	if Summon and Summon.addHero then
		ctx.addHero = function(heroId)
			local result = Summon.addHero(profile, heroId, false, false)
			if type(result) == "table" then
				Remotes.get("SummonResult"):FireClient(player, { results = { result } })
			end
			return result
		end
	end

	local data = profile.Data
	if not purchase(data, slot, ctx) then
		return false
	end
	PlayerData.pushState(player, {
		Gems = data.Gems,
		TraitScrolls = data.TraitScrolls,
		Potions = data.Potions,
		Heroes = data.Heroes,
		Squad = data.Squad,
		DailyShop = data.DailyShop,
	})
	Lane.refreshUpgrades(player) -- a new or upgraded squad hero changes damage
	return true
end

function DailyShop.start()
	local interval = 1 / Economy.limits.daily_shop_per_s
	local lastBuy = {}

	if not (script.Parent:FindFirstChild("Summon") and Config:FindFirstChild("Heroes")) then
		warn("DailyShop: Features/Summon or Config/Heroes is missing, so the hero slots will be refused")
	end

	Remotes.get("BuyDailyShop").OnServerEvent:Connect(RemoteGuard.wrap("BuyDailyShop", { { t = "table", fields = { slot = { t = "number", int = true, min = 1 } } } }, function(player, payload)
		local slot = if type(payload) == "table" then payload.slot else nil
		if type(slot) ~= "number" or SLOTS[slot] == nil then
			return
		end
		local now = workspace:GetServerTimeNow()
		if lastBuy[player] and now - lastBuy[player] < interval then
			return
		end
		lastBuy[player] = now
		DailyShop.buy(player, slot)
	end))

	Players.PlayerRemoving:Connect(function(player)
		lastBuy[player] = nil
	end)
end

function DailyShop.selfTest()
	LiveOps.selfTest() -- SelfTest.server only walks Features/, so event stacking is run from here

	local function fake()
		return {
			Gems = 10000,
			TraitScrolls = 0,
			Rebirths = 0,
			Potions = { luck50 = 0, luck100 = 0 },
			Passes = { lucky = false, vip = false },
			Heroes = {},
			DailyShop = { dayIndex = 0, bought = {} },
		}
	end
	local added = {}
	local ctx = {
		now = 100 * DAY_S,
		restricted = false,
		serverLuckAdd = 0,
		eventLuckAdd = 0,
		heroes = { b = { rarity = EPIC }, a = { rarity = EPIC }, c = { rarity = 1 } },
		addHero = function(heroId)
			table.insert(added, heroId)
		end,
		rollOne = function()
			return false
		end,
	}
	local scroll, potion, summon, epic = 1, 2, 3, 4

	local data = fake()
	assert(purchase(data, scroll, ctx), "DailyShop.selfTest: scroll")
	assert(data.TraitScrolls == 1 and data.Gems == 10000 - SLOTS[scroll].gems, "DailyShop.selfTest: scroll price")
	assert(not purchase(data, scroll, ctx), "DailyShop.selfTest: once per day")
	ctx.now += DAY_S
	assert(purchase(data, scroll, ctx) and data.TraitScrolls == 2, "DailyShop.selfTest: next day resets")

	assert(purchase(data, potion, ctx), "DailyShop.selfTest: potion")
	assert(data.Potions.luck50 == ctx.now + Economy.potions.luck50.seconds, "DailyShop.selfTest: potion end time")
	local long = fake()
	long.Potions.luck50 = ctx.now + Economy.potions_grey_above_s + 1
	assert(not purchase(long, potion, ctx) and long.Gems == 10000, "DailyShop.selfTest: potion time limit")
	local lucky = fake()
	lucky.Rebirths = 1000
	assert(not purchase(lucky, potion, ctx) and lucky.Gems == 10000, "DailyShop.selfTest: potion luck cap")

	local gems = data.Gems
	assert(not purchase(data, summon, ctx) and data.Gems == gems, "DailyShop.selfTest: refused roll is refunded")
	ctx.addHero = function(heroId)
		table.insert(added, heroId)
		return {}
	end
	assert(purchase(data, epic, ctx), "DailyShop.selfTest: featured epic")
	assert(added[1] == (if dayIndex(ctx.now) % 2 == 0 then "a" else "b"), "DailyShop.selfTest: rotation by id")
	local maxed = fake()
	maxed.Heroes = { { heroId = added[1], shiny = false, stars = Economy.awaken_max } }
	assert(not purchase(maxed, epic, ctx) and maxed.Gems == 10000, "DailyShop.selfTest: maxed copy refused")

	local broke = fake()
	broke.Gems = SLOTS[scroll].gems - 1
	assert(not purchase(broke, scroll, ctx), "DailyShop.selfTest: not enough Gems")
end

return DailyShop
