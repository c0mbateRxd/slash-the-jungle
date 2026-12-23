-- ProfileStore data template and schema version (GDD 09 "Data").
-- Every V1 key exists from the start with a non-nil default so Profile:Reconcile() works.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Economy = require(Config:WaitForChild("Economy"))

local SCHEMA_VERSION = 3

local DataSchema = {}

DataSchema.SCHEMA_VERSION = SCHEMA_VERSION
DataSchema.MIGRATIONS = {} -- 1 to 3 only add keys, which Reconcile fills

DataSchema.TEMPLATE = {
	-- Currencies
	Coins = 0,
	Gems = 0,
	Crystals = 0,
	TraitScrolls = 0,

	-- Progress
	Upgrades = {
		blade = 0,
		lungs = 0,
		speed = 0,
	},
	ZoneCleared = 0,
	MaxZoneEverCleared = 0,
	BestDepth = 0,
	Rebirths = 0,
	UltimateCharge = 0,
	AutoDelveUnlocked = false,
	FtueStep = 0,
	FirstBankDone = false,
	Hints = {
		jump = false,
		skill = false,
		boss = false,
	},
	FtueEpicGranted = false,
	FtueEpicRevealed = false,
	FirstJoinUtc = 0,

	-- Heroes
	Heroes = {},
	NextHeroUid = 1,
	Squad = {},
	PendingTrait = false,
	SeenHeroes = {},
	Pity = {
		leg = 0,
		myth = 0,
		trait = 0,
	},
	SummonCount = 0, -- every 10th summon is a bonus roll
	Elixirs = 0,
	LockedHeroes = {}, -- [tostring(uid)] = true (DataStore keys must be strings)
	AutoConvert = { rare = false, epic = false, legendary = false },
	IndexClaimed = {},

	-- Hub Base plots (hero uids, 0 = empty)
	BasePlots = {},
	BasePlotsUnlocked = Economy.base_plots.unlocked_start,
	BaseLastCollectUtc = 0,

	-- Pets (entries {uid, petId, tier, pct, rerolls}; EquippedPets = uids, at most Economy.pets.max_equipped equipped)
	Pets = {},
	EquippedPets = {},
	NextPetUid = 1,

	-- Daily
	LoginStreak = 0,
	LastLoginClaimUtc = 0,
	LoginDay7HeroClaimed = false,
	LastFreeSummonUtc = 0,
	PendingKeepLootBag = 0,
	LastKeepLootBag = 0,
	DailyShop = {
		dayIndex = 0,
		bought = {},
	},
	LastLungsOfferUtc = 0,

	-- Shop
	Passes = {
		vip = false,
		coins2x = false,
		lucky = false,
		extra_slot = false,
		deep_lungs = false,
		skip_anim = false,
	},
	StarterPack = {
		shownUtc = 0,
		bought = false,
	},
	Potions = {
		luck50 = 0,
		luck100 = 0,
	},
	RedeemedCodes = {},
	PurchaseIdCache = {},

	-- Other
	Settings = {
		musicVol = 0.5,
		sfxVol = 0.8,
		lowGfx = "auto",
		hideOtherHeroes = false,
		dmgNumbers = true,
		shake = "auto",
		skipBelow = Economy.skip_below_free_max,
		showAnnounce = true,
		notesSeen = 0,
	},
	GroupChestClaimed = false,
	PlaytimeClaimed = {}, -- { day = utc day, ["1"] = true, ... }; resets when the day changes
	LastOnline = 0,
	LastSessionBanked = 0,
	DojoCapLeft = 0,
	SchemaVersion = SCHEMA_VERSION,
}

local EXPECTED_KEYS = {
	"Coins",
	"Gems",
	"Crystals",
	"TraitScrolls",
	"Upgrades",
	"ZoneCleared",
	"MaxZoneEverCleared",
	"BestDepth",
	"Rebirths",
	"UltimateCharge",
	"AutoDelveUnlocked",
	"FtueStep",
	"FirstBankDone",
	"Hints",
	"FtueEpicGranted",
	"FtueEpicRevealed",
	"FirstJoinUtc",
	"Heroes",
	"NextHeroUid",
	"Squad",
	"PendingTrait",
	"SeenHeroes",
	"Pity",
	"SummonCount",
	"Elixirs",
	"LockedHeroes",
	"AutoConvert",
	"IndexClaimed",
	"LoginStreak",
	"LastLoginClaimUtc",
	"LoginDay7HeroClaimed",
	"LastFreeSummonUtc",
	"PendingKeepLootBag",
	"LastKeepLootBag",
	"DailyShop",
	"LastLungsOfferUtc",
	"BasePlots",
	"BasePlotsUnlocked",
	"BaseLastCollectUtc",
	"Passes",
	"StarterPack",
	"Potions",
	"RedeemedCodes",
	"PurchaseIdCache",
	"Settings",
	"LastOnline",
	"LastSessionBanked",
	"DojoCapLeft",
	"SchemaVersion",
	"Pets",
	"EquippedPets",
	"NextPetUid",
	"GroupChestClaimed",
	"PlaytimeClaimed",
}

function DataSchema.selfTest()
	assert(DataSchema.SCHEMA_VERSION == 3, "DataSchema.selfTest: SCHEMA_VERSION must be 3")
	for _, key in EXPECTED_KEYS do
		assert(DataSchema.TEMPLATE[key] ~= nil, ("DataSchema.selfTest: missing template key '%s'"):format(key))
	end
	for key, value in DataSchema.TEMPLATE do
		assert(value ~= nil, ("DataSchema.selfTest: nil template key '%s'"):format(key))
	end
	for passKey in Economy.passes do
		assert(
			DataSchema.TEMPLATE.Passes[passKey] == false,
			("DataSchema.selfTest: missing pass key '%s'"):format(passKey)
		)
	end
	assert(DataSchema.TEMPLATE.SchemaVersion == DataSchema.SCHEMA_VERSION, "DataSchema.selfTest: SchemaVersion mismatch")
end

return DataSchema
