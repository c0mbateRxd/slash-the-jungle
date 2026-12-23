-- Sound asset IDs (Roblox, ProSoundEffects and APM official uploads only; 0 = placeholder skipped at runtime) and mixing constants (GDD 07).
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
		ids = { 15675055424 },
		bus = "SFX",
		volume = 0.75,
		combo = true,
	},
	bank = {
		ids = { 15675043410 },
		bus = "SFX",
		volume = 0.85,
	},
	buy = {
		ids = { 15675059323 },
		bus = "UI",
		volume = 0.8,
	},
	buy_width = {
		ids = { 15675046931 },
		bus = "UI",
		volume = 0.85,
	},
	ambient_jungle = {
		ids = { 9112801967 }, -- PSE Jungle Ambience 2 (day, loop); Music bus so Legendary+ reveals duck it
		bus = "Music",
		volume = 0.35,
		loop = true,
	},
	spore_low = {
		ids = { 15675085146 },
		bus = "SFX",
		volume = 0.5,
		loop = true,
	},
	spore_red = {
		ids = { 9113083860 },
		bus = "SFX",
		volume = 0.75,
		loop = true,
	},
	thorn_warn = {
		ids = { 15675062723 },
		bus = "SFX",
		volume = 0.8,
	},
	slam = {
		ids = { 9126009571 },
		bus = "SFX",
		volume = 0.9,
	},
	boss_hit = {
		ids = { 9113551983 }, -- PSE Boom Thump Rattling Impacts 4, quieter than boss_weak
		bus = "SFX",
		volume = 0.5,
	},
	boss_weak = {
		ids = { 9113551983 },
		bus = "SFX",
		volume = 0.85,
	},
	boss_kill = {
		ids = { 9125404320 },
		bus = "SFX",
		volume = 1.0,
		duckMusic = true,
	},
	summon_charge = {
		ids = { 15675024286 },
		bus = "SFX",
		volume = 0.75,
	},
	summon_rare = {
		ids = { 9116394545 },
		bus = "SFX",
		volume = 0.8,
		duckMusic = true,
	},
	summon_epic = {
		ids = { 9116394876 },
		bus = "SFX",
		volume = 0.85,
		duckMusic = true,
	},
	summon_legendary = {
		ids = { 9116395089 },
		bus = "SFX",
		volume = 0.95,
		duckMusic = true,
	},
	summon_mythic = {
		ids = { 9116395085 },
		bus = "SFX",
		volume = 1.0,
		duckMusic = true,
	},
	summon_secret = {
		ids = { 9038652624 },
		bus = "SFX",
		volume = 1.0,
		duckMusic = true,
	},
	shiny = {
		ids = { 9116395089 },
		bus = "SFX",
		volume = 0.85,
	},
	announce = {
		ids = { 15675016548 },
		bus = "SFX",
		volume = 0.85,
		minInterval = Sounds.ANNOUNCE_COOLDOWN_S,
	},
	megapod_start = {
		ids = { 9113552058 },
		bus = "SFX",
		volume = 0.9,
	},
	purchase = {
		ids = { 9038514384 },
		bus = "UI",
		volume = 0.9,
	},
	ui_tap = {
		ids = { 15675032796, 15675059323 }, -- Roblox_UI_Small_Click, Roblox_UI_Bright_Click
		bus = "UI",
		volume = 0.6,
		pitchVar = Sounds.VARIATION_PITCH,
	},
}

return Sounds
