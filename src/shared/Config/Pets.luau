-- The 4 following pets (owner design 2026-12-23): one buff kind each. Numbers live in Economy.json "pets".
-- Owned pets are { uid, petId, tier, pct, rerolls }; tier and pct are rolled (see Pets.tierOdds, server Pets.luau).
local Economy = require(script.Parent.Economy)

local P = Economy.pets

local Pets = {}

-- model = Model under ReplicatedStorage.Assets.Pets; kind = what the rolled pct boosts.
Pets.items = {
	fox = { id = "fox", name = "Foxy Ember", model = "Fox", kind = "amber", cost = P.cost.fox },
	cat = { id = "cat", name = "Lucky Neko", model = "Cat", kind = "luck", cost = P.cost.cat },
	panda = { id = "panda", name = "Pan-Pan Breath", model = "Panda", kind = "spore", cost = P.cost.panda },
	tiger = { id = "tiger", name = "Tora Fang", model = "Tiger", kind = "damage", cost = P.cost.tiger },
}
Pets.order = { "fox", "cat", "panda", "tiger" }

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
