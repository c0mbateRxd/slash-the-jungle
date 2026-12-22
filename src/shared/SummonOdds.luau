-- Pure summon and trait odds (GDD 03), used by both the server roll and the odds the player sees.
-- rng is a Random (anything with :NextNumber() in [0, 1)). pity is profile.Data.Pity: the rolls return a new
-- table and leave the argument alone, so the caller stores it.
local Economy = require(script.Parent.Config.Economy)
local Heroes = require(script.Parent.Config.Heroes)

local SummonOdds = {}

local LEGENDARY, MYTHIC = 3, 4 -- indices into Economy.odds

local firstLucky
for i, row in Economy.odds do
	if row[1] == Economy.luck_affects_from then
		firstLucky = i
	end
end

local idsByRarity = {}
for i in Economy.odds do
	idsByRarity[i] = {}
end
for id, hero in Heroes do
	table.insert(idsByRarity[hero.rarity], id)
end
for _, ids in idsByRarity do
	table.sort(ids) -- same seed, same hero
end

-- mods: rebirths, potionAdd, serverAdd, eventAdd, lucky, vip. Pass vip = false for restricted players.
function SummonOdds.finalLuck(mods)
	local luck = 1
		+ Economy.rebirth_luck * (mods.rebirths or 0)
		+ (mods.potionAdd or 0)
		+ (mods.serverAdd or 0)
		+ (mods.eventAdd or 0)
	if mods.lucky then
		luck *= Economy.passes.lucky.luck_mult
	end
	if mods.vip then
		luck *= Economy.passes.vip.luck_mult
	end
	return math.min(luck, Economy.luck_cap)
end

-- Probability of each rarity, summing to 1.
function SummonOdds.odds(luck)
	luck = math.min(luck, Economy.luck_cap)
	local weights, sum = {}, 0
	for i, row in Economy.odds do
		weights[i] = row[2] * (if i >= firstLucky then luck else 1)
		sum += weights[i]
	end
	for i in weights do
		weights[i] /= sum
	end
	return weights
end

-- heroId -> probability: the rarity share split evenly between its heroes.
function SummonOdds.heroShares(luck)
	local odds, shares = SummonOdds.odds(luck), {}
	for rarity, ids in idsByRarity do
		for _, id in ids do
			shares[id] = odds[rarity] / #ids
		end
	end
	return shares
end

-- shinyMult: 1 normally, Economy.blood_bloom.shiny_mult (or an event's) while active.
function SummonOdds.shinyChance(shinyMult)
	return math.min(1, Economy.shiny_chance * (shinyMult or 1))
end

local function pick(rng, chances)
	local r, acc = rng:NextNumber(), 0
	for i, chance in chances do
		acc += chance
		if r < acc then
			return i
		end
	end
	return #chances
end

-- One summon, for Gems and Crystals alike (they share pity). Returns rarity, newPity.
function SummonOdds.roll(rng, luck, pity)
	local rarity = pick(rng, SummonOdds.odds(luck))
	pity = table.clone(pity)
	pity.leg += 1
	pity.myth += 1
	if pity.myth >= Economy.pity_mythic then
		rarity = math.max(rarity, MYTHIC)
	elseif pity.leg >= Economy.pity_legendary then
		rarity = math.max(rarity, LEGENDARY)
	end
	if rarity >= LEGENDARY then
		pity.leg = 0
	end
	if rarity >= MYTHIC then
		pity.myth = 0
	end
	return rarity, pity
end

-- A heroId of that rarity, each equally likely.
function SummonOdds.rollHero(rng, rarity)
	local ids = idsByRarity[rarity]
	return ids[math.min(#ids, 1 + math.floor(rng:NextNumber() * #ids))]
end

function SummonOdds.rollShiny(rng, shinyMult)
	return rng:NextNumber() < SummonOdds.shinyChance(shinyMult)
end

-- Probability of each trait, indexed as Economy.traits.
function SummonOdds.traitOdds()
	local chances = {}
	for i, row in Economy.traits do
		chances[i] = row[2]
	end
	return chances
end

-- One Trait Scroll roll. Returns traitIndex (into Economy.traits), newPity; the last one (Rootborn) has pity.
function SummonOdds.traitRoll(rng, pity)
	local trait = pick(rng, SummonOdds.traitOdds())
	pity = table.clone(pity)
	pity.trait += 1
	if pity.trait >= Economy.trait_pity then
		trait = #Economy.traits
	end
	if trait == #Economy.traits then
		pity.trait = 0
	end
	return trait, pity
end

function SummonOdds.selfTest()
	local function near(a, b, tolerance)
		return math.abs(a - b) <= (tolerance or 1e-9)
	end
	local function sum(list)
		local total = 0
		for _, v in list do
			total += v
		end
		return total
	end

	for _, luck in { 1, 5, 10, 50 } do
		assert(near(sum(SummonOdds.odds(luck)), 1), "SummonOdds: odds do not sum to 1 at luck " .. luck)
		assert(near(sum(SummonOdds.heroShares(luck)), 1), "SummonOdds: hero shares do not sum to 1 at luck " .. luck)
	end
	for _, entry in require(script.Parent.Config.Parity).odds do
		for i, p in SummonOdds.odds(entry.luck) do
			assert(near(p, entry.output[i]), "SummonOdds: odds differ from econ_sim at luck " .. entry.luck)
		end
	end
	assert(near(sum(SummonOdds.traitOdds()), 1), "SummonOdds: trait odds do not sum to 1")
	assert(SummonOdds.finalLuck({ potionAdd = 0.5, serverAdd = 0.5, lucky = true, vip = true }) == 6, "SummonOdds: finalLuck")
	assert(SummonOdds.finalLuck({ potionAdd = 50 }) == Economy.luck_cap, "SummonOdds: luck cap")
	assert(near(SummonOdds.shinyChance(Economy.blood_bloom.shiny_mult), 0.03), "SummonOdds: Blood Bloom Shiny chance")

	for rarity, ids in idsByRarity do
		assert(#ids == Economy.roster[rarity], "SummonOdds: roster count differs at rarity " .. rarity)
	end
	for id, hero in Heroes do
		assert(hero.id == id, "SummonOdds: hero id differs from its key " .. id)
		assert(Economy.ultimate.templates[hero.template], "SummonOdds: unknown Ultimate template on " .. id)
	end
	for _, id in { Economy.ftue_epic_id, Economy.starter_hero_id, Economy.login.day7_first_week } do
		assert(Heroes[id], "SummonOdds: Economy.json names a missing hero " .. id)
	end
	for id in Economy.ultimate.overrides do
		assert(Heroes[id], "SummonOdds: ultimate override for a missing hero " .. id)
	end

	-- Own generator (Park-Miller) so the seeded result is the same on every engine version.
	local state = 12345
	local seeded = {
		NextNumber = function()
			state = state * 48271 % 2147483647
			return state / 2147483647
		end,
	}
	local rolls, counts = 10000, { 0, 0, 0, 0, 0 }
	for _ = 1, rolls do
		-- Fresh pity each time: this measures the base odds.
		local rarity = SummonOdds.roll(seeded, 1, { leg = 0, myth = 0, trait = 0 })
		counts[rarity] += 1
	end
	local base = SummonOdds.odds(1)
	for rarity = 1, 2 do
		assert(near(counts[rarity] / rolls, base[rarity], 0.01), "SummonOdds: seeded rolls off at rarity " .. rarity)
	end

	-- A generator stuck at 0 always rolls the commonest result, so only pity can change it.
	local zero = {
		NextNumber = function()
			return 0
		end,
	}
	local pity = { leg = 0, myth = 0, trait = 0 }
	for i = 1, Economy.pity_mythic do
		local rarity
		rarity, pity = SummonOdds.roll(zero, 1, pity)
		local expected = if i == Economy.pity_mythic then MYTHIC elseif i % Economy.pity_legendary == 0 then LEGENDARY else 1
		assert(rarity == expected, "SummonOdds: pity wrong at summon " .. i)
	end
	for i = 1, Economy.trait_pity do
		local expected = if i == Economy.trait_pity then #Economy.traits else 1
		local trait
		trait, pity = SummonOdds.traitRoll(zero, pity)
		assert(trait == expected, "SummonOdds: trait pity wrong at roll " .. i)
	end
end

return SummonOdds
