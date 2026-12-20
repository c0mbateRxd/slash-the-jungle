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
		lighting = {
			ambient = "#6E6558",
			outdoorAmbient = "#A69E8E",
			tintColor = "#FFF6E8",
			atmoColor = "#A8E6CF",
			atmoDecay = "#4E9A7E",
			atmoDensity = 0.25,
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
		lighting = {
			ambient = "#58735C",
			outdoorAmbient = "#8FB596",
			tintColor = "#F4FFF4",
			atmoColor = "#A8E6CF",
			atmoDecay = "#4E9A7E",
			atmoDensity = 0.28,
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
		lighting = {
			ambient = "#464B63",
			outdoorAmbient = "#6E7E94",
			tintColor = "#E6E8FF",
			atmoColor = "#7EA896",
			atmoDecay = "#3B544B",
			atmoDensity = 0.34,
		},
		assetIds = { boss = 0 },
	},
	darknessMaskId = 0,
}
