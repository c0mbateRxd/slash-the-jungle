-- The 6 following pets (owner design 2026-12-23): one buff kind each. Numbers live in Economy.json "pets".
-- Owned pets are { uid, petId, tier, pct, rerolls }; tier and pct are rolled (see Pets.tierOdds, server Pets.luau).
local Economy = require(script.Parent.Economy)

local P = Economy.pets

local Pets = {}

-- model = Model under ReplicatedStorage.Assets.Pets; kind = what the rolled pct boosts; archetype = Formulas.petStat row.
Pets.items = {
	fox = { id = "fox", name = "Foxy Ember", model = "Fox", kind = "amber", archetype = "greed", cost = P.cost.fox },
	cat = { id = "cat", name = "Lucky Neko", model = "Cat", kind = "luck", archetype = "fortune", cost = P.cost.cat },
	panda = { id = "panda", name = "Pan-Pan Breath", model = "Panda", kind = "spore", archetype = "endurance", cost = P.cost.panda },
	tiger = { id = "tiger", name = "Tora Fang", model = "Tiger", kind = "damage", archetype = "ferocity", cost = P.cost.tiger },
	penguin = { id = "penguin", name = "Grim Pengu", model = "Penguin", kind = "damage", archetype = "slayer", cost = P.cost.penguin },
	bunny = { id = "bunny", name = "Zippy Bunny", model = "Rabbit", kind = "swing", archetype = "haste", cost = P.cost.bunny },
}
Pets.order = { "fox", "cat", "panda", "tiger", "penguin", "bunny" }

-- Probability of each tier, summing to 1. Luck multiplies the weights of tiers from luck_from_tier up,
-- the same way SummonOdds.odds does for rarities (cap shared with summons).
function Pets.tierOdds(luck)
	luck = math.min(luck, Economy.luck_cap)
	local weights, sum = {}, 0
	for i, w in P.roll.weights do
		weights[i] = w * (if i >= P.luck_from_tier then luck else 1)
		sum += weights[i]
	end
	for i in weights do
		weights[i] /= sum
	end
	return weights
end

return Pets
