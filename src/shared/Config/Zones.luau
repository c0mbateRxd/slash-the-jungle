-- Non-numeric zone config: names, hex colours (GDD 12) and asset id placeholders.
-- Zone numbers and depth rules live in Economy.json `zones`.
return {
	hub = {
		name = "Hub",
		colors = {
			ground = "#8B5A2B",
			vines = "#5E8C31",
			accent = "#FFC83D",
			bg1 = "#FF9A5A",
			bg2 = "#6B4C9A",
			skirt = "#5C3B24",
		},
		assetIds = {},
	},
	[1] = {
		name = "Rootwild",
		colors = {
			ground = "#3FA34D",
			vines = "#FF8A1F",
			accent = "#FFB020",
			bg1 = "#1F4D2B",
			bg2 = "#2E6B3A",
			skirt = "#5C3B24",
		},
		assetIds = { boss = 0 },
	},
	[2] = {
		name = "Thornmarsh",
		colors = {
			ground = "#3C2F5C",
			vines = "#1F7A7A",
			accent = "#E0349B",
			bg1 = "#4A6A8A",
			bg2 = "#7A93B0",
			skirt = "#2E2A23",
		},
		assetIds = { boss = 0 },
	},
	darknessMaskId = 0,
}
