-- Sound asset IDs (Roblox Creator Store audio library only; 0 = placeholder skipped at runtime) and mixing constants (GDD 07).
local Sounds = {}

Sounds.VOICES_PER_SOUND = 4
Sounds.MIN_RETRIGGER_S = 0.03
Sounds.COMBO_MAX_STEPS = 12
Sounds.COMBO_RESET_S = 1.2
Sounds.VARIATION_PITCH = 0.05
Sounds.VARIATION_DB = 2
Sounds.ANNOUNCE_COOLDOWN_S = 10
Sounds.DUCK_DB = -10
Sounds.DUCK_DOWN_S = 0.1
Sounds.DUCK_UP_S = 1.0

Sounds.entries = {
	vine_cut = {
		ids = { 9114576499, 9114576507, 9114576499, 9114576507 }, -- Giant Leaves 7/8 (ProSoundEffects, Roblox licensed library)
		bus = "SFX",
		volume = 0.7,
		pitchVar = Sounds.VARIATION_PITCH,
		minInterval = Sounds.MIN_RETRIGGER_S,
	},
	coin_pickup = {
		ids = { 0 },
		bus = "SFX",
		volume = 0.75,
		combo = true,
	},
	bank = {
		ids = { 0 },
		bus = "SFX",
		volume = 0.85,
	},
	buy = {
		ids = { 0 },
		bus = "UI",
		volume = 0.8,
	},
	buy_width = {
		ids = { 0 },
		bus = "UI",
		volume = 0.85,
	},
	spore_low = {
		ids = { 0 },
		bus = "SFX",
		volume = 0.5,
		loop = true,
	},
	spore_red = {
		ids = { 0 },
		bus = "SFX",
		volume = 0.75,
		loop = true,
	},
	thorn_warn = {
		ids = { 0 },
		bus = "SFX",
		volume = 0.8,
	},
	slam = {
		ids = { 0 },
		bus = "SFX",
		volume = 0.9,
	},
	boss_weak = {
		ids = { 0 },
		bus = "SFX",
		volume = 0.85,
	},
	boss_kill = {
		ids = { 0 },
		bus = "SFX",
		volume = 1.0,
		duckMusic = true,
	},
	summon_charge = {
		ids = { 0 },
		bus = "SFX",
		volume = 0.75,
	},
	summon_rare = {
		ids = { 0 },
		bus = "SFX",
		volume = 0.8,
		duckMusic = true,
	},
	summon_epic = {
		ids = { 0 },
		bus = "SFX",
		volume = 0.85,
		duckMusic = true,
	},
	summon_legendary = {
		ids = { 0 },
		bus = "SFX",
		volume = 0.95,
		duckMusic = true,
	},
	summon_mythic = {
		ids = { 0 },
		bus = "SFX",
		volume = 1.0,
		duckMusic = true,
	},
	summon_secret = {
		ids = { 0 },
		bus = "SFX",
		volume = 1.0,
		duckMusic = true,
	},
	shiny = {
		ids = { 0 },
		bus = "SFX",
		volume = 0.85,
	},
	announce = {
		ids = { 0 },
		bus = "SFX",
		volume = 0.85,
		minInterval = Sounds.ANNOUNCE_COOLDOWN_S,
	},
	megapod_start = {
		ids = { 0 },
		bus = "SFX",
		volume = 0.9,
	},
	purchase = {
		ids = { 0 },
		bus = "UI",
		volume = 0.9,
	},
	ui_tap = {
		ids = { 0, 0 },
		bus = "UI",
		volume = 0.6,
		pitchVar = Sounds.VARIATION_PITCH,
	},
}

return Sounds
