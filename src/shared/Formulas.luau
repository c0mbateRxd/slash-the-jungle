-- Pure economy and combat formulas matching tools/econ_sim.py (GDD 02, 04).
local Economy = require(script.Parent.Config.Economy)

local Formulas = {}

local function approxEqual(a, b)
	if a == b then
		return true
	end
	local denom = math.max(math.abs(a), math.abs(b), 1)
	return math.abs(a - b) / denom <= 1e-9
end

function Formulas.round3(x)
	if x < 1000 then
		return math.ceil(x)
	end
	local p = 10 ^ (math.floor(math.log10(x)) - 2)
	return math.ceil(x / p) * p
end

-- 1-based column index i (d = i - 1).
function Formulas.columnHp(i)
	local d = i - 1
	return Economy.vine_hp0 * (Economy.vine_hp_growth ^ d)
end

function Formulas.columnCoins(i)
	local d = i - 1
	return Economy.coin0 * (Economy.coin_growth ^ d) * (1 + d / Economy.depth_bonus_div)
end

function Formulas.bossHp(zone)
	return Economy.boss_cols * Formulas.columnHp(zone * Economy.zone_length_m + 1)
end

function Formulas.zoneAt(i)
	return math.clamp(math.ceil(math.max(i, 1) / Economy.zone_length_m), 1, #Economy.zones)
end

function Formulas.sporeDrain(d, drainMult)
	local mult = drainMult
	if mult == nil then
		mult = Economy.zones[Formulas.zoneAt(d + 1)].drain_mult
	end
	return (1 + d / Economy.drain_div) * mult
end

function Formulas.sporeCap(lungs, sporeMult)
	return (Economy.spore_base_s + Economy.spore_per_lungs_s * lungs) * (sporeMult or 1)
end

function Formulas.bladeBase(L)
	return Economy.blade_dmg0 * (Economy.blade_dmg_growth ^ L)
end

function Formulas.tierMult(zonesCleared)
	local mult = 1
	for i = 1, math.min(zonesCleared, #Economy.zones) do
		mult *= Economy.zones[i].tier_mult
	end
	return mult
end

function Formulas.heroBonus(hero)
	local row = hero and hero.rarity and Economy.odds[hero.rarity]
	if not row then
		return 0
	end
	local shiny = if hero.shiny then Economy.shiny_mult else 1
	local stars = 1 + Economy.awaken_per_star * (hero.stars or 0)
	local traitMult = hero.traitMult
	if traitMult == nil then
		local traitRow = hero.trait and Economy.traits[hero.trait]
		traitMult = if traitRow then traitRow[3] else 1
	end
	return row[3] * shiny * stars * traitMult
end

function Formulas.swingDamage(s)
	local squadSum = 0
	if s.squad then
		for _, hero in s.squad do
			squadSum += Formulas.heroBonus(hero)
		end
	end
	return Formulas.bladeBase(s.bladeL or 0)
		* Formulas.tierMult(s.zonesCleared or 0)
		* (1 + squadSum)
		* (1 + Economy.rebirth_add * (s.rebirths or 0))
		* (s.fieldMult or 1)
		* (1 + (s.petDamage or 0))
end

function Formulas.swingsPerSec(speedL)
	return Economy.swing_base * (1 + Economy.swing_per_lvl * math.min(Economy.speed_max, speedL))
end

function Formulas.cutWidth(bladeL)
	return math.min(Economy.width_max, 1 + math.floor(bladeL / Economy.width_every))
end

function Formulas.cost(card, L)
	local cost0 = Economy[card .. "_cost0"]
	local growth = Economy[card .. "_cost_growth"]
	return Formulas.round3(cost0 * (growth ^ L))
end

function Formulas.buyMax(card, L, coins)
	local maxBuy = Economy.buy_max_cap
	if card == "speed" then
		maxBuy = math.min(maxBuy, math.max(0, Economy.speed_max - L))
	end
	local n = 0
	local total = 0
	for offset = 0, maxBuy - 1 do
		local price = Formulas.cost(card, L + offset)
		if total + price > coins then
			break
		end
		total += price
		n += 1
	end
	return n, total
end

function Formulas.rebirthCost(n)
	return Formulas.round3(Economy.rebirth_cost0 * (Economy.rebirth_cost_growth ^ n))
end

function Formulas.coinsPaid(i, mods)
	local coins = Formulas.columnCoins(i)
	if not mods then
		return coins
	end
	if mods.regrown then
		coins *= Economy.regrow_hp * Economy.regrow_coin
	end
	coins *= 1 + Economy.rebirth_add * (mods.rebirths or 0)
	if mods.coins2x then
		coins *= Economy.passes.coins2x.coin_mult
	end
	coins *= 1 + math.min(Economy.friends.coin_bonus_max, Economy.friends.coin_bonus_each * (mods.friends or 0))
	coins *= mods.yieldMult or 1
	if mods.autoDelve then
		coins *= Economy.auto_delve.coin_mult
	end
	if mods.restrictedVip then
		coins *= Economy.passes.vip.restricted_coin_mult
	end
	return coins
end

function Formulas.regrow(i)
	local hp = Economy.regrow_hp * Formulas.columnHp(i)
	local coins = Economy.regrow_hp * Economy.regrow_coin * Formulas.columnCoins(i)
	return hp, coins
end

function Formulas.dojoPerSec(idleHeroes, bestDepth)
	local factorSum = 0
	for _, hero in idleHeroes do
		local row = hero and hero.rarity and Economy.odds[hero.rarity]
		if row then
			factorSum += row[4]
		end
	end
	return factorSum * Economy.dojo_rate * Formulas.columnCoins(bestDepth + 1)
end

function Formulas.ultimateDamage(template, rarity, swingDmg)
	local tpl = Economy.ultimate.templates[template]
	if not tpl or not tpl.mult then
		return 0
	end
	local r = if type(rarity) == "table" then rarity.rarity else rarity
	local rarityMult = r and Economy.ultimate.rarity_mult[r]
	if not rarityMult then
		return 0
	end
	return tpl.mult * rarityMult * swingDmg
end

function Formulas.ultimateMove(heroId)
	local override = heroId and Economy.ultimate.overrides[heroId]
	if override and override.move_m then
		return override.move_m
	end
	return Economy.ultimate.templates.dash.move_m
end

-- Unified math core (docs/gdd/math-spec.md). Pure: constants from Economy.math; the only state is the prdC cache.
local M = Economy.math

-- rarity is a tier index 1..5 or a tier name from Economy.pets.tiers.
local function tierIndex(rarity)
	if type(rarity) == "number" then
		return rarity
	end
	return table.find(Economy.pets.tiers, rarity) or 1
end

-- Per-pet effective value for each bucket the archetype feeds, e.g. { dmg = 0.1 }.
function Formulas.petStat(archetype, rarity, stars, shiny)
	local row = M.pet_archetypes[archetype]
	local scale = if row.scale == "bounded" then M.pet_scale_bounded else M.pet_scale_unbounded
	local mult = scale[tierIndex(rarity)] * (1 + M.pet_star_add * (stars or 0)) * (if shiny then M.pet_shiny_mult else 1)
	local out = {}
	for bucket, base in row.base do
		out[bucket] = base * mult
	end
	return out
end

-- Linear up to T, then a log tail with 1/3 of the slope growth; value and slope are continuous at T.
function Formulas.petStackEffective(rawSum, T)
	if rawSum <= T then
		return rawSum
	end
	return (3 * T + T * math.log((3 * rawSum - 2 * T) / T)) / 3
end

-- pets = list of { archetype, rarity, stars, shiny }. bossMult is a multiplier (1 + bonus); the rest are additive fractions.
function Formulas.petBuffs(pets)
	local raw = {}
	for bucket in M.pet_stack_T do
		raw[bucket] = 0
	end
	for _, pet in pets do
		for bucket, v in Formulas.petStat(pet.archetype, pet.rarity, pet.stars, pet.shiny) do
			raw[bucket] += v
		end
	end
	local out = {}
	for bucket, sum in raw do
		out[bucket] = Formulas.petStackEffective(sum, M.pet_stack_T[bucket])
	end
	out.hazardResist = math.min(out.hazardResist, M.hazard_resist_max)
	out.bossMult += 1
	return out
end

function Formulas.armorMult(armor, pen)
	return M.armor_K / (M.armor_K + math.max(0, armor - (pen or 0)))
end

function Formulas.armoredDamage(dmg, armor, pen)
	return math.max(M.damage_floor, dmg * Formulas.armorMult(armor, pen))
end

function Formulas.critTier(c, hit)
	return math.floor(c) + (if hit then 1 else 0)
end

function Formulas.critMult(tier)
	return 1 + tier * (Economy.crit_mult - 1)
end

local prdCache = {}

-- Dota PRD constant C: hit chance min(1, n*C) after n-1 misses gives a long-run hit rate of f. Bisection.
function Formulas.prdC(f)
	if f <= 0 then
		return 0
	end
	if f >= 1 then
		return 1
	end
	local cached = prdCache[f]
	if cached then
		return cached
	end
	local function rate(c)
		local procBy, sumN = 0, 0
		for n = 1, math.ceil(1 / c) do
			local on = math.min(1, n * c) * (1 - procBy)
			procBy += on
			sumN += n * on
		end
		return 1 / sumN
	end
	local lo, hi = 0, f
	for _ = 1, M.prd_iterations do
		local mid = (lo + hi) / 2
		if rate(mid) < f then
			lo = mid
		else
			hi = mid
		end
	end
	local c = (lo + hi) / 2
	prdCache[f] = c
	return c
end

-- n = swings since the last hit, counting this one (>= 1).
function Formulas.prdChance(f, n)
	return math.min(1, n * Formulas.prdC(f))
end

-- Over fCap, the surplus rate becomes extra hits per capped swing: expected hits per swing = fRaw / fCap (linear).
function Formulas.multiStrike(fRaw, fCap, roll)
	if fRaw <= fCap then
		return fRaw, 0
	end
	local m = fRaw / fCap
	local base = math.floor(m)
	return fCap, base + (if roll < m - base then 1 else 0)
end

function Formulas.overkillCarry(leftover)
	return leftover * M.overkill_carry_frac
end

function Formulas.returnSporeCost(depth, drainMult, retreatSpeed)
	local speed = retreatSpeed or M.retreat_speed
	local total = 0
	for i = 1, math.ceil(depth) do
		total += Formulas.sporeDrain(i, drainMult) / speed
	end
	return total
end

function Formulas.comboMult(k)
	return 1 + M.combo_max * (k / (k + M.combo_half))
end

function Formulas.hazardLoss(flatS, pctCap, sporeCap, resists)
	local loss = flatS + pctCap * sporeCap
	for _, r in resists do
		loss *= 1 - math.clamp(r, 0, M.hazard_resist_max)
	end
	return loss
end

function Formulas.softCap(x, threshold, exp)
	if x <= threshold then
		return x
	end
	return threshold * (x / threshold) ^ exp
end

-- p = per-pull rate, pity = hard-pity pull count.
function Formulas.expectedPulls(p, pity)
	return (1 - (1 - p) ^ pity) / p
end

function Formulas.consolidatedRate(p, pity)
	return 1 / Formulas.expectedPulls(p, pity)
end

function Formulas.couponCollector(m)
	local h = 0
	for k = 1, m do
		h += 1 / k
	end
	return m * h
end

-- Closed-form guess, then reconciled against exact round3 prices so it always equals buyMax.
function Formulas.buyMaxFast(card, L, coins)
	local maxBuy = Economy.buy_max_cap
	if card == "speed" then
		maxBuy = math.min(maxBuy, math.max(0, Economy.speed_max - L))
	end
	local r = Economy[card .. "_cost_growth"]
	local guess = math.log(1 + coins * (r - 1) / (Economy[card .. "_cost0"] * r ^ L)) / math.log(r)
	if guess ~= guess or guess == math.huge then -- NaN or overflow: the exact loop is the fallback
		return Formulas.buyMax(card, L, coins)
	end
	local n = math.clamp(math.floor(guess), 0, maxBuy)
	local total = 0
	for i = 0, n - 1 do
		total += Formulas.cost(card, L + i)
	end
	while n > 0 and total > coins do
		n -= 1
		total -= Formulas.cost(card, L + n)
	end
	while n < maxBuy and total + Formulas.cost(card, L + n) <= coins do
		total += Formulas.cost(card, L + n)
		n += 1
	end
	return n, total
end

function Formulas.selfTest()
	local Parity = require(script.Parent.Config.Parity)

	for _, entry in Parity.hp do
		assert(approxEqual(Formulas.columnHp(entry.d + 1), entry.output), "hp parity mismatch at d=" .. tostring(entry.d))
	end
	for _, entry in Parity.coin do
		assert(approxEqual(Formulas.columnCoins(entry.d + 1), entry.output), "coin parity mismatch at d=" .. tostring(entry.d))
	end
	for _, entry in Parity.cost do
		assert(Formulas.cost(entry.card, entry.level) == entry.output, "cost parity mismatch: " .. entry.card)
	end
	for _, entry in Parity.round3 do
		assert(Formulas.round3(entry.input) == entry.output, "round3 parity mismatch at " .. tostring(entry.input))
	end
	for _, entry in Parity.zoneAt do
		assert(Formulas.zoneAt(entry.index) == entry.output, "zoneAt parity mismatch at " .. tostring(entry.index))
	end

	-- Boss damage per second must match the simulator's boss rule (docs/review/boss-parity.md).
	for _, e in Parity.bossDps do
		local dps = Formulas.swingDamage({ bladeL = e.blade })
			* (1 + Economy.crit_chance * (Economy.crit_mult - 1))
			* Formulas.swingsPerSec(e.speed)
			* Formulas.cutWidth(e.blade)
		assert(approxEqual(dps, e.output), "bossDps parity mismatch at blade=" .. tostring(e.blade))
	end

	-- Guardrail 2: columnCoins and Spore drain rise every metre from 0 to 200 m.
	for d = 1, 200 do
		assert(Formulas.columnCoins(d + 1) > Formulas.columnCoins(d), "columnCoins did not rise at d=" .. tostring(d))
		assert(Formulas.sporeDrain(d) > Formulas.sporeDrain(d - 1), "sporeDrain did not rise at d=" .. tostring(d))
	end

	-- Unified math core.
	local T, eps = 1.0, 1e-6
	assert(approxEqual(Formulas.petStackEffective(T, T), T), "stack value at T")
	assert(math.abs(Formulas.petStackEffective(T + eps, T) - T - eps) < 1e-9, "stack slope at T")
	local e2, e4 = Formulas.petStackEffective(2 * T, T), Formulas.petStackEffective(4 * T, T)
	assert(T < e2 and e2 < e4 and e2 < 2 * T and e4 < 4 * T, "stack monotonic and compressed at 2T, 4T")

	for _, fRaw in { 3, 5, 6.5, 11 } do
		local cap = 2
		local _, lo = Formulas.multiStrike(fRaw, cap, 1) -- roll 1 never beats the fraction
		local _, hi = Formulas.multiStrike(fRaw, cap, 0) -- roll 0 beats it whenever the fraction > 0
		local m = fRaw / cap
		local frac = m - math.floor(m)
		assert(approxEqual(lo + frac * (hi - lo), m), "multiStrike expectation at " .. tostring(fRaw))
	end

	for _, c in { 0.25, 1.4 } do
		local rng = Random.new(M.sample_seed)
		local f = c - math.floor(c)
		local n, sum = 1, 0
		for _ = 1, M.sample_swings do
			local hit = rng:NextNumber() < Formulas.prdChance(f, n)
			n = if hit then 1 else n + 1
			sum += Formulas.critMult(Formulas.critTier(c, hit))
		end
		local want = 1 + c * (Economy.crit_mult - 1)
		assert(math.abs(sum / M.sample_swings / want - 1) < 0.01, "PRD overcrit mean at c=" .. tostring(c))
	end

	assert(Formulas.hazardLoss(1, 0.1, 100, { 0.99, 0.99, 0.99 }) > 0, "hazardLoss stays positive")
	assert(Formulas.hazardLoss(1, 0.1, 100, { 5 }) > 0, "hazardLoss clamps resist")
	assert(Formulas.armorMult(1e9, 0) > 0 and Formulas.armoredDamage(0.001, 1e9, 0) >= M.damage_floor, "armor stays positive")

	for _, case in {
		{ "blade", 0, 1e3 },
		{ "blade", 5, 1e6 },
		{ "blade", 20, 1e9 },
		{ "blade", 40, 1e12 },
		{ "lungs", 3, 5e4 },
		{ "lungs", 30, 1e10 },
		{ "speed", 0, 1e9 },
		{ "speed", 15, 1e7 },
		{ "blade", 10, 0 },
		{ "lungs", 80, 1e30 },
	} do
		local a, at = Formulas.buyMax(case[1], case[2], case[3])
		local b, bt = Formulas.buyMaxFast(case[1], case[2], case[3])
		assert(a == b and at == bt, "buyMaxFast mismatch: " .. case[1] .. " L=" .. tostring(case[2]))
	end

	local prev = 0
	for depth = 1, 500 do
		local cost = Formulas.returnSporeCost(depth, nil, M.retreat_speed)
		assert(cost > prev, "returnSporeCost not increasing at " .. tostring(depth))
		prev = cost
	end

	for _, v in { Formulas.rebirthCost(50), Formulas.bossHp(5), Formulas.columnCoins(5 * Economy.zone_length_m + 1), Formulas.tierMult(5) } do
		assert(v == v and v > 0 and v < 1e300, "late-game value out of range")
	end
end

return Formulas
