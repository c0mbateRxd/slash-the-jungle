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

-- Index milestone luck: the highest threshold the unique-hero count reaches.
function SummonOdds.indexLuck(unique)
	local add = 0
	for _, row in Economy.summon.index_luck do
		if unique >= row[1] then
			add = row[2]
		end
	end
	return add
end

-- finalLuck mods as the client sees them, mirroring Summon.luckMods on the server, so shown odds equal rolled odds.
-- state is the ClientState table, petLuck the equipped pets' luck buff. Callers add bonus and elixir.
function SummonOdds.clientMods(state, now, petLuck)
	local potions, passes = state.Potions or {}, state.Passes or {}
	local paidOk = state.restricted == false
	local potionAdd = 0
	for _, key in { "luck100", "luck50" } do -- the stronger active potion only
		if (potions[key] or 0) > now then
			potionAdd = Economy.potions[key].luck_add
			break
		end
	end
	local serverAdd = 0
	if (state.paidLuckUntil or 0) > now then
		serverAdd += Economy.server_luck.luck_add
	end
	if (state.megaPodLuckUntil or 0) > now then
		serverAdd += Economy.megapod.reward_luck_add
	end
	local seen, unique = {}, 0
	for _, entry in state.Heroes or {} do
		if not seen[entry.heroId] then
			seen[entry.heroId] = true
			unique += 1
		end
	end
	return {
		rebirths = state.Rebirths,
		indexAdd = SummonOdds.indexLuck(unique),
		potionAdd = potionAdd + petLuck,
		serverAdd = serverAdd,
		eventAdd = state.eventLuckAdd,
		lucky = passes.lucky and paidOk,
		vip = passes.vip and paidOk,
	}
end

-- True on every Economy.summon.bonus_every-th summon; summonCount is the count BEFORE this roll.
function SummonOdds.isBonusRoll(summonCount)
	return (summonCount + 1) % Economy.summon.bonus_every == 0
end

-- FinalLuck = min(cap, ((1 + BaseLuck) * BonusRollMult + Elixir) * PassMult).
-- mods: rebirths, indexAdd, potionAdd, serverAdd, eventAdd (BaseLuck parts), bonus (this is a bonus roll),
-- elixir (flat luck added on this roll only), lucky, vip. Pass lucky/vip = false for restricted players.
function SummonOdds.finalLuck(mods)
	local base = Economy.rebirth_luck * (mods.rebirths or 0)
		+ (mods.indexAdd or 0)
		+ (mods.potionAdd or 0)
		+ (mods.serverAdd or 0)
		+ (mods.eventAdd or 0)
	local luck = (1 + base) * (if mods.bonus then Economy.summon.bonus_mult else 1) + (mods.elixir or 0)
	if mods.lucky then
		luck *= Economy.passes.lucky.luck_mult
	end
	if mods.vip then
		luck *= Economy.passes.vip.luck_mult
	end
	return math.min(luck, Economy.luck_cap)
end

-- The hourly banner: three heroes of one rarity (Legendary and up), picked from the hour alone so every
-- server and the client agree. hour = floor(serverNow / 3600). Returns { rarity, center, left, right }.
function SummonOdds.banner(hour)
	local state = (hour * 2654435761 + 12345) % 2147483647 -- Park-Miller, same on every engine version
	local function nextInt(n)
		state = state * 48271 % 2147483647
		return 1 + state % n
	end
	local rarity = firstLucky + nextInt(#Economy.odds - firstLucky + 1) - 1
	local pool = table.clone(idsByRarity[rarity])
	local picked = {}
	for i = 1, 3 do
		picked[i] = table.remove(pool, nextInt(#pool))
	end
	return { rarity = rarity, center = picked[1], left = picked[2], right = picked[3] }
end

function SummonOdds.bannerHour(serverNow)
	return math.floor(serverNow / Economy.seconds_per_hour)
end

-- heroId -> share of its rarity bucket. Without a banner (or off its rarity) the bucket splits evenly.
local function bucketShares(rarity, banner)
	local ids, shares = idsByRarity[rarity], {}
	if banner and banner.rarity == rarity then
		local s = Economy.summon.banner
		local rest = (1 - s.center - 2 * s.side) / (#ids - 3)
		for _, id in ids do
			shares[id] = rest
		end
		shares[banner.center], shares[banner.left], shares[banner.right] = s.center, s.side, s.side
	else
		for _, id in ids do
			shares[id] = 1 / #ids
		end
	end
	return shares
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

-- heroId -> probability: the rarity share split by the banner (banner optional).
function SummonOdds.heroShares(luck, banner)
	local odds, shares = SummonOdds.odds(luck), {}
	for rarity in idsByRarity do
		for id, share in bucketShares(rarity, banner) do
			shares[id] = odds[rarity] * share
		end
	end
	return shares
end

-- A probability as a percent with at least 4 significant digits after the first non-zero digit.
function SummonOdds.formatOdds(p)
	local pct = p * 100
	if pct <= 0 then
		return "0%"
	end
	local decimals = math.max(0, 4 - math.floor(math.log10(pct)))
	return string.format("%." .. decimals .. "f%%", pct)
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

-- A heroId of that rarity: banner shares if the banner is of this rarity, else equally likely.
function SummonOdds.rollHero(rng, rarity, banner)
	local shares, r, acc = bucketShares(rarity, banner), rng:NextNumber(), 0
	local ids = idsByRarity[rarity]
	for _, id in ids do
		acc += shares[id]
		if r < acc then
			return id
		end
	end
	return ids[#ids]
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

	for _, luck in { 1, 5, 10, 25, 50 } do
		assert(near(sum(SummonOdds.odds(luck)), 1), "SummonOdds: odds do not sum to 1 at luck " .. luck)
		assert(near(sum(SummonOdds.heroShares(luck)), 1), "SummonOdds: hero shares do not sum to 1 at luck " .. luck)
	end
	for _, entry in require(script.Parent.Config.Parity).odds do
		for i, p in SummonOdds.odds(entry.luck) do
			assert(near(p, entry.output[i]), "SummonOdds: odds differ from econ_sim at luck " .. entry.luck)
		end
	end
	local parity = require(script.Parent.Config.Parity)
	for _, entry in parity.finalLuck do
		local a = entry.args
		local luck = SummonOdds.finalLuck({
			rebirths = a.rebirths, indexAdd = a.index_add, potionAdd = a.add,
			bonus = a.bonus, elixir = a.elixir, lucky = a.lucky, vip = a.vip,
		})
		assert(near(luck, entry.output), "SummonOdds: finalLuck differs from econ_sim")
	end
	for _, entry in parity.bannerShares do
		local ids = idsByRarity[entry.rarity + 1] -- econ_sim indexes rarities from 0
		local bucket = SummonOdds.odds(entry.luck)[entry.rarity + 1]
		local s = Economy.summon.banner
		assert(near(bucket * s.center, entry.output[1]) and near(bucket * s.side, entry.output[2]), "SummonOdds: banner shares differ from econ_sim")
		assert(#entry.output == #ids and near(bucket * (1 - s.center - 2 * s.side) / (#ids - 3), entry.output[4]), "SummonOdds: banner rest differs from econ_sim")
	end
	for _, entry in parity.formatOdds do
		assert(SummonOdds.formatOdds(entry.input) == entry.output, "SummonOdds: formatOdds differs from econ_sim")
	end
	assert(near(sum(SummonOdds.traitOdds()), 1), "SummonOdds: trait odds do not sum to 1")
	assert(SummonOdds.finalLuck({ potionAdd = 0.5, serverAdd = 0.5, lucky = true, vip = true }) == 6, "SummonOdds: finalLuck")

	local mods = SummonOdds.clientMods({
		Potions = { luck50 = 2, luck100 = 2 },
		paidLuckUntil = 2,
		eventLuckAdd = 1,
		Passes = { lucky = true },
		restricted = false,
	}, 1, 0.25)
	assert(
		near(mods.potionAdd, Economy.potions.luck100.luck_add + 0.25)
			and mods.serverAdd == Economy.server_luck.luck_add
			and mods.eventAdd == 1
			and mods.lucky,
		"SummonOdds: clientMods"
	)
	assert(not SummonOdds.clientMods({ Passes = { lucky = true, vip = true } }, 1, 0).lucky, "SummonOdds: clientMods fails closed")

	-- Bonus roll: every 10th summon only. Elixir adds flat after the bonus multiplier, then passes multiply.
	for count = 0, 29 do
		assert(SummonOdds.isBonusRoll(count) == (count % 10 == 9), "SummonOdds: bonus roll at count " .. count)
	end
	assert(near(SummonOdds.finalLuck({ rebirths = 2, bonus = true }), 1.1 * 2), "SummonOdds: bonus mult")
	assert(near(SummonOdds.finalLuck({ bonus = true, elixir = 1 }), 2 * 1 + 1), "SummonOdds: elixir is not doubled by the bonus")
	assert(near(SummonOdds.finalLuck({ elixir = 1, lucky = true }), (1 + 1) * 2), "SummonOdds: passes multiply the elixir")
	assert(SummonOdds.indexLuck(9) == 0 and SummonOdds.indexLuck(10) == 0.05 and SummonOdds.indexLuck(30) == 0.15, "SummonOdds: index luck")

	-- Banner: deterministic, three different heroes of one rarity; shares sum to 1 at each luck.
	for hour = 480000, 480040 do
		local banner = SummonOdds.banner(hour)
		local again = SummonOdds.banner(hour)
		assert(banner.center == again.center and banner.left == again.left, "SummonOdds: banner not deterministic")
		assert(banner.center ~= banner.left and banner.center ~= banner.right and banner.left ~= banner.right, "SummonOdds: banner repeats a hero")
		assert(banner.rarity >= firstLucky and Heroes[banner.center].rarity == banner.rarity, "SummonOdds: banner rarity")
		for _, luck in { 1, 5, 10, 25 } do
			local shares = SummonOdds.heroShares(luck, banner)
			assert(near(sum(shares), 1), "SummonOdds: banner shares do not sum to 1 at luck " .. luck)
			local bucket = SummonOdds.odds(luck)[banner.rarity]
			assert(near(shares[banner.center], bucket * Economy.summon.banner.center), "SummonOdds: banner center share")
			assert(near(shares[banner.left], bucket * Economy.summon.banner.side), "SummonOdds: banner side share")
		end
	end
	assert(SummonOdds.formatOdds(0.0001) == "0.010000%" and SummonOdds.formatOdds(0.5) == "50.000%", "SummonOdds: formatOdds")
	assert(SummonOdds.formatOdds(0) == "0%", "SummonOdds: formatOdds zero")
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

	-- Seeded hero rolls against the displayed shares (banner Legendary-or-higher hour, luck 5).
	local banner = SummonOdds.banner(480000)
	local shares = SummonOdds.heroShares(5, banner)
	local heroCounts, total = {}, 0
	for _ = 1, rolls do
		local rarity = SummonOdds.roll(seeded, 5, { leg = 0, myth = 0, trait = 0 })
		local id = SummonOdds.rollHero(seeded, rarity, banner)
		heroCounts[id] = (heroCounts[id] or 0) + 1
		total += 1
	end
	for _, id in { banner.center, banner.left, banner.right } do
		assert(near((heroCounts[id] or 0) / total, shares[id], 0.01), "SummonOdds: seeded banner roll off for " .. id)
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
