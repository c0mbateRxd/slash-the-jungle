-- Following buff pets (owner design 2026-12-23). BuyPet(petId) spends Gems and rolls a tier and pct,
-- RerollPet(uid) spends Amber (price grows per reroll), EquipPet(uid, on) keeps at most pets.max_equipped out.
-- Remote arguments are positional like Summon.luau. The server also sets Player attribute "EquippedPets"
-- (comma string of pet ids) so every client can draw the pets.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Economy = require(Config:WaitForChild("Economy"))
local PetConfig = require(Config:WaitForChild("Pets"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local PlayerData = require(script.Parent.Parent:WaitForChild("Data"):WaitForChild("PlayerData"))

local RemoteGuard = require(script.Parent.Parent:WaitForChild("Security"):WaitForChild("RemoteGuard"))

local PCT_STEP = 10 -- pct is kept to one decimal

local Pets = {}

local rng = Random.new()
local lastCall = {} -- [player] = { [remote name] = time }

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

local function findByUid(owned, uid)
	for _, entry in owned do
		if entry.uid == uid then
			return entry
		end
	end
	return nil
end

-- Formulas.petBuffs of the equipped pets (each owned uid counted once): dmg, amber, sporeCap, luck, swingSpeed,
-- critChance, hazardResist (fractions), bossMult (a multiplier) and armorPen. Pets are optional: none = no change.
-- The rolled pct no longer scales the buff: rarity (tier), stars and shiny do.
function Pets.buffs(profile)
	local list, seen = {}, {}
	local owned, equipped = profile.Data.Pets, profile.Data.EquippedPets
	if owned and equipped then
		for _, uid in equipped do
			local entry = not seen[uid] and findByUid(owned, uid)
			local item = entry and PetConfig.items[entry.petId]
			if item then
				seen[uid] = true
				table.insert(list, { archetype = item.archetype, rarity = entry.tier, stars = entry.stars, shiny = entry.shiny })
			end
		end
	end
	return Formulas.petBuffs(list)
end

-- One tier and pct roll; rng needs :NextNumber() in [0, 1).
local function rollTierPct(random, luck)
	local r, acc, tier = random:NextNumber(), 0, #Economy.pets.tiers
	for i, chance in PetConfig.tierOdds(luck) do
		acc += chance
		if r < acc then
			tier = i
			break
		end
	end
	local range = Economy.pets.roll.ranges[tier]
	local pct = range[1] + random:NextNumber() * (range[2] - range[1])
	return tier, math.floor(pct * PCT_STEP + 0.5) / PCT_STEP
end

local function rerollCost(entry)
	return Formulas.round3(Economy.pets.reroll_amber * Economy.pets.reroll_growth ^ entry.rerolls)
end

local function setAttribute(player, data)
	local ids = {}
	for i, uid in data.EquippedPets do
		local entry = findByUid(data.Pets, uid)
		ids[i] = entry and entry.petId or nil
	end
	player:SetAttribute("EquippedPets", table.concat(ids, ","))
end

local function luckOf(player, profile)
	-- Lazy: Summon requires this module for its luck hook.
	return require(script.Parent:WaitForChild("Summon")).luck(player, profile)
end

function Pets.buy(player, petId)
	local item = if type(petId) == "string" and #petId <= Economy.limits.code_max_len then PetConfig.items[petId] else nil
	local profile = item and activeProfile(player)
	if not profile then
		return false
	end
	local data = profile.Data
	if #data.Pets >= Economy.pets.max_owned or not (data.Gems >= item.cost) then
		return false
	end
	data.Gems -= item.cost
	local tier, pct = rollTierPct(rng, luckOf(player, profile))
	table.insert(data.Pets, { uid = data.NextPetUid, petId = petId, tier = tier, pct = pct, rerolls = 0 })
	data.NextPetUid += 1
	-- lazy: Lane requires Pets and Badges requires Lane
	task.spawn(require(script.Parent.Parent:WaitForChild("Badges")).award, player, "first_pet")
	PlayerData.pushState(player, { Gems = data.Gems, Pets = data.Pets, NextPetUid = data.NextPetUid })
	return true
end

function Pets.reroll(player, uid)
	local profile = if type(uid) == "number" then activeProfile(player) else nil
	local entry = profile and findByUid(profile.Data.Pets, uid)
	if not entry then
		return false
	end
	local data = profile.Data
	local cost = rerollCost(entry)
	if not (data.Coins >= cost) then
		return false
	end
	data.Coins -= cost
	entry.tier, entry.pct = rollTierPct(rng, luckOf(player, profile))
	entry.rerolls += 1
	PlayerData.pushState(player, { Coins = data.Coins, Pets = data.Pets })
	return true
end

function Pets.equip(player, uid, on)
	local profile = if type(uid) == "number" and type(on) == "boolean" then activeProfile(player) else nil
	if not profile or not findByUid(profile.Data.Pets, uid) then
		return false
	end
	local data = profile.Data
	local slot = table.find(data.EquippedPets, uid)
	if on and not slot then
		if #data.EquippedPets >= Economy.pets.max_equipped then
			return false
		end
		table.insert(data.EquippedPets, uid)
	elseif not on and slot then
		table.remove(data.EquippedPets, slot)
	end
	setAttribute(player, data)
	PlayerData.pushState(player, { EquippedPets = data.EquippedPets })
	return true
end

-- Drops equipped uids that are not owned and trims to the cap (a hand-edited or old profile).
local function onLoaded(player)
	local profile = activeProfile(player)
	if not profile then
		return
	end
	local data = profile.Data
	local kept = {}
	for _, uid in data.EquippedPets do
		if findByUid(data.Pets, uid) and #kept < Economy.pets.max_equipped and not table.find(kept, uid) then
			table.insert(kept, uid)
		end
	end
	data.EquippedPets = kept
	setAttribute(player, data)
end

function Pets.selfTest()
	local odds = PetConfig.tierOdds(1)
	local sum, boosted = 0, PetConfig.tierOdds(Economy.luck_cap)
	for i, chance in odds do
		sum += chance
		assert(chance > 0, "Pets.selfTest: tier odds")
		local range = Economy.pets.roll.ranges[i]
		assert(range[1] < range[2], "Pets.selfTest: tier range")
	end
	assert(math.abs(sum - 1) < 1e-9, "Pets.selfTest: odds must sum to 1")
	assert(boosted[#boosted] > odds[#odds] and boosted[1] < odds[1], "Pets.selfTest: luck must shift odds up")

	local function fixed(value)
	return {
		NextNumber = function()
			return value
		end,
	}
end
	local low = fixed(0)
	local high = fixed(0.999999)
	local tier, pct = rollTierPct(low, 1)
	assert(tier == 1 and pct == Economy.pets.roll.ranges[1][1], "Pets.selfTest: lowest roll")
	tier, pct = rollTierPct(high, 1)
	assert(tier == #Economy.pets.tiers and pct <= Economy.pets.roll.ranges[tier][2], "Pets.selfTest: highest roll")

	for _, id in PetConfig.order do
		local item = PetConfig.items[id]
		assert(item.cost > 0 and item.model and Economy.pets.cost[id], "Pets.selfTest: config " .. id)
	end

	local profile = { Data = { Pets = {
		{ uid = 1, petId = "fox", tier = 1, pct = 10, rerolls = 0 },
		{ uid = 2, petId = "fox", tier = 1, pct = 5, rerolls = 0 },
		{ uid = 3, petId = "tiger", tier = 1, pct = 20, rerolls = 0 },
	}, EquippedPets = { 1, 2, 2, 9 } } }
	local b = Pets.buffs(profile)
	local want = Formulas.petBuffs({ { archetype = "greed", rarity = 1 }, { archetype = "greed", rarity = 1 } })
	assert(b.amber == want.amber and b.amber > 0, "Pets.selfTest: buffs sum, duplicate and unowned uids ignored")
	assert(b.dmg == 0 and b.luck == 0 and b.sporeCap == 0 and b.bossMult == 1, "Pets.selfTest: other buckets stay empty")
	profile.Data.EquippedPets = { 3 }
	assert(Pets.buffs(profile).dmg > 0, "Pets.selfTest: ferocity feeds dmg")
	assert(Pets.buffs({ Data = {} }).amber == 0, "Pets.selfTest: no pets = no change")
	assert(rerollCost({ rerolls = 1 }) > rerollCost({ rerolls = 0 }), "Pets.selfTest: reroll cost must grow")
end

function Pets.start()
	local limits = Economy.pets
	local function on(name, perSecond, schema, handler)
		Remotes.get(name).OnServerEvent:Connect(RemoteGuard.wrap(name, schema, function(player, a, b)
			if allow(player, name, perSecond) then
				handler(player, a, b)
			end
		end))
	end
	local uid = { t = "number", int = true, min = 0 }
	on("BuyPet", limits.buy_per_s, { { t = "string", max = Economy.limits.code_max_len } }, Pets.buy)
	on("RerollPet", limits.reroll_per_s, { uid }, Pets.reroll)
	on("EquipPet", limits.equip_per_s, { uid, { t = "boolean" } }, Pets.equip)
	PlayerData.onLoaded:Connect(onLoaded)
	Players.PlayerRemoving:Connect(function(player)
		lastCall[player] = nil
	end)
end

return Pets
