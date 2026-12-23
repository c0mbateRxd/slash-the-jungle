-- Pass and developer product catalog: Robux prices (fallback; UI shows live PriceInRobux), grants and
-- restricted-market variants (GDD 05, GDD 18). IDs are Creator Dashboard ids; 0 = not created yet.
-- `restricted` (ArePaidRandomItemsRestricted):
--   nil              -> same grant, stays visible
--   { grant = ... }  -> alternate grant, stays visible
--   { hidden = true } -> hidden from Shop, Summon and offers
local Economy = require(script.Parent.Economy)

local Products = {}

Products.passes = {
	vip = {
		id = 2129277152,
		price = 299,
		grant = {
			vip = true,
			luckMult = Economy.passes.vip.luck_mult,
			gemMult = Economy.passes.vip.gem_mult,
			dailyGems = Economy.passes.vip.daily_gems,
		},
		restricted = {
			grant = {
				vip = true,
				coinMult = Economy.passes.vip.restricted_coin_mult,
			},
		},
	},
	coins2x = { id = 2129133526, price = 399, grant = { coins2x = true } },
	lucky = { id = 2132701051, price = 449, grant = { lucky = true }, restricted = { hidden = true } },
	extra_slot = { id = 2130703125, price = 299, grant = { extra_slot = true } },
	deep_lungs = { id = 2129187495, price = 199, grant = { deep_lungs = true } },
	skip_anim = { id = 2132454801, price = 99, grant = { skip_anim = true } },
}

Products.products = {
	starter = {
		id = 3750359501,
		price = 49,
		grant = { heroId = Economy.starter_hero_id, crystals = 500 },
		restricted = { grant = { heroId = Economy.starter_hero_id } },
	},
	crystals_300 = { id = 3750359507, price = 79, grant = { crystals = 300 }, restricted = { hidden = true } },
	crystals_900 = { id = 3750359512, price = 199, grant = { crystals = 900 }, restricted = { hidden = true } },
	crystals_2000 = { id = 3750359586, price = 399, grant = { crystals = 2000 }, restricted = { hidden = true } },
	crystals_4500 = { id = 3750359594, price = 799, grant = { crystals = 4500 }, restricted = { hidden = true } },
	crystals_10000 = { id = 3750359606, price = 1599, grant = { crystals = 10000 }, restricted = { hidden = true } },
	luck50 = { id = 3750359719, price = 99, grant = { potion = "luck50" }, restricted = { hidden = true } },
	luck100 = { id = 3750359726, price = 199, grant = { potion = "luck100" }, restricted = { hidden = true } },
	server_luck = { id = 3750359734, price = 199, grant = { serverLuck = true }, restricted = { hidden = true } },
	keep_loot = { id = 3750359819, price = 29, grant = { keepLoot = true } },
	scrolls_10 = { id = 3750359826, price = 99, grant = { scrolls = 10 }, restricted = { hidden = true } },
	scrolls_50 = { id = 3750359830, price = 399, grant = { scrolls = 50 }, restricted = { hidden = true } },
}

return Products
