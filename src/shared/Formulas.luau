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

	-- Guardrail 2: columnCoins and Spore drain rise every metre from 0 to 200 m.
	for d = 1, 200 do
		assert(Formulas.columnCoins(d + 1) > Formulas.columnCoins(d), "columnCoins did not rise at d=" .. tostring(d))
		assert(Formulas.sporeDrain(d) > Formulas.sporeDrain(d - 1), "sporeDrain did not rise at d=" .. tostring(d))
	end
end

return Formulas
