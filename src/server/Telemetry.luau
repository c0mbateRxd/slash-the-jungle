-- Analytics events (GDD 10). Event names, allowed fields, field order and allowed values live here.
-- Custom fields are sent as strings in CustomField01-03 order; at most 3 per event.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AnalyticsService = game:GetService("AnalyticsService")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Economy = require(Config:WaitForChild("Economy"))

local FIELD_KEYS = {
	Enum.AnalyticsCustomFieldKeys.CustomField01.Name,
	Enum.AnalyticsCustomFieldKeys.CustomField02.Name,
	Enum.AnalyticsCustomFieldKeys.CustomField03.Name,
}

local STEP_NAMES = {
	"spawn",
	"first_cut",
	"spore_warning",
	"upgrade_affordable",
	"first_bank",
	"first_upgrade",
	"epic_granted",
	"second_summon",
}

local function set(list)
	local out = {}
	for _, value in list do
		out[value] = true
	end
	return out
end

local ZONES = {}
for zone = 1, #Economy.zones do
	ZONES[tostring(zone)] = true
end

local RARITIES = {}
for rarity = 1, #Economy.odds do
	RARITIES[tostring(rarity)] = true
end

local TRIGGERS = set({ "keep_loot", "lungs", "starter", "coins2x", "crystals" })

local BOOLEANS = set({ "true", "false" })

-- Field order = the order in the GDD 10 table; it is the CustomField01-03 order.
local EVENTS = {
	ftue_step = { fields = {} },
	api_fail = {
		fields = { "service" },
		values = { service = set({ "policy", "gamepass", "datastore" }) },
	},
	session_start = {
		fields = { "days_since_last", "friends_in_server" },
		values = {
			days_since_last = set({ "0", "1", "2-7", "8+" }),
			friends_in_server = set({ "0", "1", "2", "3+" }),
		},
	},
	delve_end = {
		fields = { "reason", "is_auto", "zone" },
		values = {
			reason = set({ "bank", "out_of_spore", "recall", "disconnect", "auto_force_off" }),
			is_auto = BOOLEANS,
			zone = ZONES,
		},
	},
	boss_kill = {
		fields = { "zone", "rebirths" },
		values = {
			zone = ZONES,
			rebirths = set({ "0", "1-2", "3-5", "6+" }),
		},
	},
	rebirth = { fields = {} },
	upgrade_buy = {
		fields = { "card" },
		values = { card = set({ "blade", "lungs", "speed" }) },
	},
	summon_roll = {
		fields = { "currency", "rarity", "shiny" },
		values = {
			currency = set({ "gems", "crystals", "free", "shop" }),
			rarity = RARITIES,
			shiny = BOOLEANS,
		},
	},
	receipt = {
		fields = { "product", "result" },
		values = {
			product = set({
				"starter",
				"crystals_300",
				"crystals_900",
				"crystals_2000",
				"crystals_4500",
				"crystals_10000",
				"luck50",
				"luck100",
				"server_luck",
				"keep_loot",
				"scrolls_10",
				"scrolls_50",
			}),
			result = set({ "granted", "cached", "timeout", "error" }),
		},
	},
	offer_view = {
		fields = { "trigger" },
		values = { trigger = TRIGGERS },
	},
	offer_buy = {
		fields = { "trigger" },
		values = { trigger = TRIGGERS },
	},
	dojo_claim = { fields = {} },
	cut_reject = {
		fields = { "reason" },
		values = { reason = set({ "beyond_reach", "no_token", "spore_zero", "boss_rule", "kick" }) },
	},
	megapod_join = {
		fields = { "completed" },
		values = { completed = set({ "yes", "no" }) },
	},
	schema_mismatch_kick = { fields = {} },
	profile_lock_fail = { fields = {} },
}

for event, spec in EVENTS do
	assert(#spec.fields <= 3, ("Telemetry: %s has more than 3 fields"):format(event))
end

local sessionIds = setmetatable({}, { __mode = "k" })

local Telemetry = {}

-- PlayerData.start hands each player's session id here for warn() lines.
function Telemetry.setSessionId(player, id)
	sessionIds[player] = id
end

local function warnFailure(player, reason)
	warn(
		("[telemetry] session=%s job=%s place=%d reason=%s"):format(
			tostring(sessionIds[player]),
			game.JobId,
			game.PlaceVersion,
			reason
		)
	)
end

-- Validates event, value and fields; returns the custom field dictionary and the ftue step name (if any).
local function buildPayload(event, value, fields)
	local spec = EVENTS[event]
	assert(spec ~= nil, ("Telemetry: unknown event '%s'"):format(tostring(event)))
	assert(typeof(value) == "number", ("Telemetry: %s value must be a number"):format(event))

	local stepName = nil
	if event == "ftue_step" then
		assert(
			value == math.floor(value) and value >= 1 and value <= #STEP_NAMES,
			("Telemetry: ftue_step value %s is not a step 1-%d"):format(tostring(value), #STEP_NAMES)
		)
		stepName = STEP_NAMES[value]
	end

	assert(typeof(fields) == "table" or fields == nil, ("Telemetry: %s fields must be a table"):format(event))
	fields = fields or {}

	for key in fields do
		local known = false
		for _, name in spec.fields do
			if name == key then
				known = true
				break
			end
		end
		assert(known, ("Telemetry: unknown field '%s' for %s"):format(tostring(key), event))
	end

	local customFields = {}
	for index, name in spec.fields do
		local raw = fields[name]
		assert(raw ~= nil, ("Telemetry: %s is missing field '%s'"):format(event, name))
		local kind = typeof(raw)
		assert(
			kind == "string" or kind == "number" or kind == "boolean",
			("Telemetry: %s.%s value must be a string"):format(event, name)
		)
		-- GDD tables use an en dash ("2–7"); callers may copy it or type a hyphen.
		local text = (tostring(raw):gsub("\u{2013}", "-"))
		assert(
			spec.values[name][text],
			("Telemetry: %s.%s value '%s' is not allowed"):format(event, name, text)
		)
		customFields[FIELD_KEYS[index]] = text
	end

	return customFields, stepName
end

-- Logs one event. Inputs are validated with assert; the AnalyticsService call is wrapped in pcall.
function Telemetry.log(player, event, value, fields)
	assert(
		typeof(player) == "Instance" and player:IsA("Player"),
		"Telemetry.log: player must be a Player"
	)
	local customFields, stepName = buildPayload(event, value, fields)

	local ok, err = pcall(function()
		if stepName then
			AnalyticsService:LogOnboardingFunnelStepEvent(player, value, stepName)
		else
			AnalyticsService:LogCustomEvent(player, event, value, customFields)
		end
	end)
	if not ok then
		warnFailure(player, ("%s failed: %s"):format(event, tostring(err)))
	end
end

-- Checks the event table and validators without calling AnalyticsService.
function Telemetry.selfTest()
	local count = 0
	for _ in EVENTS do
		count += 1
	end
	assert(count == 16, "Telemetry.selfTest: expected 16 events")

	-- Field order and string conversion; en dash is normalised.
	local fields = buildPayload("session_start", 1, { days_since_last = "2–7", friends_in_server = 2 })
	assert(
		fields.CustomField01 == "2-7" and fields.CustomField02 == "2" and fields.CustomField03 == nil,
		"Telemetry.selfTest: session_start fields"
	)
	fields = buildPayload("delve_end", 12.5, { zone = 2, is_auto = false, reason = "bank" })
	assert(
		fields.CustomField01 == "bank" and fields.CustomField02 == "false" and fields.CustomField03 == "2",
		"Telemetry.selfTest: delve_end fields"
	)

	local _, stepName = buildPayload("ftue_step", 5, nil)
	assert(stepName == "first_bank", "Telemetry.selfTest: ftue_step name")
	for _, name in STEP_NAMES do
		local custom, funnelName = buildPayload("ftue_step", table.find(STEP_NAMES, name), nil)
		assert(funnelName == name and next(custom) == nil, "Telemetry.selfTest: ftue_step has no custom fields")
	end

	-- Validators reject unknown events, fields, missing fields and bad values.
	assert(not pcall(buildPayload, "not_an_event", 1, {}), "unknown event must error")
	assert(
		not pcall(buildPayload, "api_fail", 1, { service = "policy", extra = "x" }),
		"unknown field must error"
	)
	assert(not pcall(buildPayload, "session_start", 1, { days_since_last = "0" }), "missing field must error")
	assert(not pcall(buildPayload, "api_fail", 1, { service = "nope" }), "bad value must error")
	assert(not pcall(buildPayload, "api_fail", "1", { service = "policy" }), "non-number value must error")
	assert(
		not pcall(buildPayload, "summon_roll", 1, { currency = "gems", rarity = 6, shiny = true }),
		"rarity out of range must error"
	)
	assert(not pcall(buildPayload, "ftue_step", 0, nil), "step 0 must error")
	assert(not pcall(buildPayload, "ftue_step", 9, nil), "step 9 must error")
	assert(not pcall(buildPayload, "ftue_step", 1.5, nil), "non-integer step must error")
	assert(not pcall(buildPayload, "api_fail", 1, { service = {} }), "table field must error")
end

return Telemetry
