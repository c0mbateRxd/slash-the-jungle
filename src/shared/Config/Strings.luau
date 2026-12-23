-- Every player-facing name (GDD 14). Code keys never change; a rename happens only here.
return {
	-- Currencies and meters
	coins = "Amber",
	gems = "Gems",
	crystals = "Crystals",
	spore = "Spore",
	trait_scroll = "Trait Scroll",
	petals = "Petals",

	-- Systems, buttons and upgrades
	dojo = "Dojo",
	rebirth = "Rebirth",
	blade_tier = "Blade Tier",
	skill = "Skill",
	recall = "Recall",
	slam = "Slam",
	blade = "Blade",
	lungs = "Lungs",
	swing = "Swing",
	shiny = "Shiny",

	-- Rarities and traits, indexed like Economy.json `odds` / `traits`
	rarities = { "Rare", "Epic", "Legendary", "Mythic", "Secret", "Rootgod" },
	traits = { "Keen", "Sharp", "Fierce", "Titan", "Ancient", "Rootborn" },

	-- Hazards and events
	thorn_wave = "Thorn Wave",
	hanging_thorn = "Hanging Thorn",
	gem_pod = "Gem Pod",
	regrowth = "Regrowth",
	megapod = "Mega-Pod",
	blood_bloom = "Blood Bloom",

	-- Zones and bosses (indexed by zone id)
	zones = {
		[1] = { name = "Rootwild", boss = "Heartroot" },
		[2] = { name = "Thornmarsh", boss = "Heartroot Elder" },
	},

	-- Game passes and products
	vip = "VIP",
	coins2x = "2× Amber",
	lucky = "Lucky Summoner",
	extra_slot = "+1 Squad Slot",
	deep_lungs = "Deep Lungs",
	skip_anim = "Skip Summon Animation",
	starter = "Starter Pack",
	keep_loot = "Keep Loot",
	server_luck = "+100% Server Luck",
	luck50 = "Luck Potion +50%",
	luck100 = "Luck Potion +100%",

	-- Ultimates (indexed by hero id)
	ultimates = {
		kenta_windstep = "Flowing Ember Arc",
		mira_sparkfist = "Rubber Gatling Storm",
		yuki_frostbow = "Spiral Sphere",
		ryo_thunderstep = "Godspeed Flash",
		shin_mirrorkin = "Thousand Birds Field",
		hayate_tidecutter = "Three-Blade Tornado",
		kaida_emberfang = "Blazing Fist",
		juro_galeblade = "Divergent Rush",
		sora_stillhour = "Infinite Void",
		mirelle_starweaver = "Perfect Hypnosis",
		rootking_eon = "Meteor Fall",
		smash_kid = "Smash Rush",
		rod_hunter = "Rock Paper Strike",
		cherry_medic = "Cherry Quake",
		leaf_brawler = "Leaf Hurricane",
		dragon_slayer = "Dragon Roar",
		half_cold = "Glacier Burst",
		one_eye_ghoul = "Kagune Frenzy",
		grimoire_knight = "Anti-Magic Cleave",
		soul_reaper = "Moon Fang",
		titan_boy = "Titan Stomp",
		blast_rival = "Howitzer Blast",
		flame_pillar = "Purgatory Flame",
		avenger_shinobi = "Chidori Rush",
		one_punch = "Serious Punch",
		captain_blades = "Spinning Blades",
		saiyan_prince = "Final Blast",
		spiky_saiyan = "Spirit Wave",
		quake_emperor = "Sea Quake",
		time_vampire = "World Stop",
	},
}
