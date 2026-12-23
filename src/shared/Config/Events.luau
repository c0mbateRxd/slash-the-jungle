-- LiveOps defaults until a LiveOps/Schedule read succeeds (GDD 08).
local Economy = require(script.Parent.Economy)

return {
	yieldMult = 1,
	luckAdd = 0,
	shinyMult = 1,
	megapodIntervalS = Economy.megapod.interval_s,
	enabledFeatures = {},
	codes = {
		{ code = "SLASH", gems = 100, expiresUtc = 0 },
	},
	notes = { version = 0, text = "" },
	groupId = 0, -- Roblox group for the one-time chest; 0 = disabled
}
