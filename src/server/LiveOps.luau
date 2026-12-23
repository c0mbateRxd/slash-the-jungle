-- Live ops (GDD 08): polls DataStore LiveOps/Schedule, combines the active events with the
-- Events.luau defaults, and owns the two server-luck timers. Starts polling when first required.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Economy = require(Config:WaitForChild("Economy"))
local Events = require(Config:WaitForChild("Events"))
local PlayerData = require(script.Parent:WaitForChild("Data"):WaitForChild("PlayerData"))

local STORE_NAME = "LiveOps"
local KEY = "Schedule"
-- An event may override exactly the numeric defaults of Events.luau.
local PARAM_KEYS = {}
for key, value in Events do
	if type(value) == "number" then
		PARAM_KEYS[key] = true
	end
end

local LiveOps = {}

-- UTC end times of the active server-luck boosts (sent in State).
LiveOps.paidLuckUntil = 0
LiveOps.megaPodLuckUntil = 0

local changedEvent = Instance.new("BindableEvent")
LiveOps.onScheduleChanged = changedEvent.Event

local function defaults()
	return {
		events = {},
		codes = Events.codes,
		notes = Events.notes,
		enabledFeatures = Events.enabledFeatures,
	}
end

local schedule = defaults() -- last good read
local failedPolls = 0
local timerGeneration = 0

local function isFinite(n)
	return type(n) == "number" and n == n and math.abs(n) < math.huge
end

local function validParams(params)
	for key, value in params do
		if not PARAM_KEYS[key] or not isFinite(value) or value < 0 then
			return false
		end
	end
	return true
end

-- Cleans a raw schedule table. Bad entries are reported and dropped; the rest is kept.
local function parse(raw, placeVersion, report)
	local out = defaults()
	for _, entry in if type(raw.events) == "table" then raw.events else {} do
		local ok = type(entry) == "table"
			and type(entry.eventId) == "string"
			and isFinite(entry.startUtc)
			and isFinite(entry.endUtc)
			and entry.endUtc > entry.startUtc
			and (entry.params == nil or (type(entry.params) == "table" and validParams(entry.params)))
			and (entry.minPlaceVersion == nil or isFinite(entry.minPlaceVersion))
		if not ok then
			report("LiveOps: dropped bad event " .. tostring(type(entry) == "table" and entry.eventId or entry))
		elseif placeVersion >= (entry.minPlaceVersion or 0) then
			table.insert(out.events, entry)
		end
	end

	if type(raw.codes) == "table" then
		out.codes = {}
		for _, entry in raw.codes do
			if
				type(entry) == "table"
				and type(entry.code) == "string"
				and isFinite(entry.gems)
				and entry.gems > 0
				and (entry.expiresUtc == nil or isFinite(entry.expiresUtc))
			then
				table.insert(out.codes, entry)
			else
				report("LiveOps: dropped bad code entry")
			end
		end
	end

	local notes = raw.notes
	if type(notes) == "table" and isFinite(notes.version) and type(notes.text) == "string" then
		out.notes = notes
	end

	if type(raw.enabledFeatures) == "table" then
		out.enabledFeatures = {}
		for _, feature in raw.enabledFeatures do
			if type(feature) == "string" then
				table.insert(out.enabledFeatures, feature)
			end
		end
	end
	return out
end

local function compute(from, now)
	local result = {
		yieldMult = Events.yieldMult,
		luckAdd = Events.luckAdd,
		shinyMult = Events.shinyMult,
		megapodIntervalS = Events.megapodIntervalS,
		codes = from.codes,
		notes = from.notes,
		enabledFeatures = from.enabledFeatures,
	}
	local shortest = nil
	for _, event in from.events do
		if now >= event.startUtc and now < event.endUtc then
			local params = event.params or {}
			result.yieldMult *= params.yieldMult or 1
			result.luckAdd += params.luckAdd or 0
			result.shinyMult *= params.shinyMult or 1
			if params.megapodIntervalS then
				shortest = math.min(shortest or math.huge, params.megapodIntervalS)
			end
		end
	end
	if shortest then
		local clamp = Economy.megapod.interval_clamp_s
		result.megapodIntervalS = math.clamp(shortest, clamp[1], clamp[2])
	end
	local bloom = Economy.blood_bloom
	if table.find(from.enabledFeatures, "blood_bloom") and now % bloom.interval_s < bloom.duration_s then
		result.shinyMult = math.max(result.shinyMult, bloom.shiny_mult)
	end
	return result
end

function LiveOps.current()
	return compute(schedule, workspace:GetServerTimeNow())
end

function LiveOps.isEnabled(feature)
	return table.find(schedule.enabledFeatures, feature) ~= nil
end

function LiveOps.codes()
	return schedule.codes
end

local function pushSchedule(player)
	local current = LiveOps.current()
	PlayerData.pushState(player, {
		enabledFeatures = schedule.enabledFeatures,
		notes = schedule.notes,
		-- For the client's displayed odds: event luck and the Shiny multiplier (events and Blood Bloom).
		eventLuckAdd = current.luckAdd,
		shinyMult = current.shinyMult,
	})
end

local function publish()
	for _, player in Players:GetPlayers() do
		pushSchedule(player)
	end
	changedEvent:Fire(LiveOps.current())
end

-- Fires publish() at the next event start or end, so every server switches together.
local function armTimer()
	timerGeneration += 1
	local generation = timerGeneration
	local now = workspace:GetServerTimeNow()
	local nextAt = math.huge
	for _, event in schedule.events do
		for _, at in { event.startUtc, event.endUtc } do
			if at > now then
				nextAt = math.min(nextAt, at)
			end
		end
	end
	if nextAt < math.huge then
		task.delay(nextAt - now, function()
			if generation == timerGeneration then
				publish()
				armTimer()
			end
		end)
	end
end

-- Seconds until Blood Bloom next starts or ends.
local function bloomWait(now)
	local bloom = Economy.blood_bloom
	local at = now % bloom.interval_s
	return (if at < bloom.duration_s then bloom.duration_s else bloom.interval_s) - at
end

-- Returns the raw schedule table (empty when the key does not exist yet). Errors on a bad value.
local function fetch()
	local value = DataStoreService:GetDataStore(STORE_NAME):GetAsync(KEY)
	if value == nil then
		return {}
	end
	local text = if type(value) == "string" then value else HttpService:JSONEncode(value)
	assert(#text <= Economy.liveops_max_bytes, "schedule is over " .. Economy.liveops_max_bytes .. " bytes")
	local decoded = HttpService:JSONDecode(text)
	assert(type(decoded) == "table", "schedule is not an object")
	return decoded
end

local function poll()
	local ok, result = pcall(fetch)
	if ok then
		failedPolls = 0
		local parsed = parse(result, game.PlaceVersion, warn)
		local changed = HttpService:JSONEncode(parsed) ~= HttpService:JSONEncode(schedule)
		schedule = parsed
		if changed then
			publish()
			armTimer()
		end
		return
	end
	failedPolls += 1
	local message = ("liveops_fetch_fail job=%s place=%d utc=%d reason=%s"):format(
		game.JobId,
		game.PlaceVersion,
		math.floor(workspace:GetServerTimeNow()),
		tostring(result)
	)
	warn(message)
	if failedPolls == Economy.liveops_fail_alert then
		task.spawn(error, message)
	end
end

-- Extends the paid Server Luck timer (the product's server_luck.seconds), capped like the potions.
function LiveOps.grantServerLuck(seconds)
	assert(typeof(seconds) == "number" and seconds > 0, "LiveOps.grantServerLuck: seconds must be > 0")
	local now = workspace:GetServerTimeNow()
	LiveOps.paidLuckUntil =
		math.min(math.max(now, LiveOps.paidLuckUntil) + seconds, now + Economy.potions.max_remaining_s)
	for _, player in Players:GetPlayers() do
		PlayerData.pushState(player, { paidLuckUntil = LiveOps.paidLuckUntil })
	end
	return LiveOps.paidLuckUntil
end

-- Sum of the active server-luck boosts: paid (+1.0) plus Mega-Pod (+0.25); the total luck cap still applies.
function LiveOps.serverLuckAdd()
	local now = workspace:GetServerTimeNow()
	local add = 0
	if LiveOps.paidLuckUntil > now then
		add += Economy.server_luck.luck_add
	end
	if LiveOps.megaPodLuckUntil > now then
		add += Economy.megapod.reward_luck_add
	end
	return add
end

function LiveOps.selfTest()
	local quiet = function() end
	-- A time just outside the Blood Bloom window.
	local t = Economy.blood_bloom.interval_s * 1000 + Economy.blood_bloom.duration_s

	assert(bloomWait(0) == Economy.blood_bloom.duration_s, "LiveOps.selfTest: bloom end")
	assert(bloomWait(t) == Economy.blood_bloom.interval_s - Economy.blood_bloom.duration_s, "LiveOps.selfTest: next bloom")
	local base = compute(defaults(), t)
	assert(base.yieldMult == 1 and base.luckAdd == 0 and base.shinyMult == 1, "LiveOps.selfTest: defaults")

	local function event(id, params, extra)
		local e = { eventId = id, startUtc = t - 10, endUtc = t + 10, params = params }
		for key, value in extra or {} do
			e[key] = value
		end
		return e
	end
	local parsed = parse({
		events = {
			event("a", { yieldMult = 2, luckAdd = 1, shinyMult = 2, megapodIntervalS = 600 }),
			event("b", { yieldMult = 3, luckAdd = 4, shinyMult = 2, megapodIntervalS = 300 }),
			event("future", { yieldMult = 9 }, { startUtc = t + 5 }),
			event("newer", { yieldMult = 9 }, { minPlaceVersion = 8 }),
			event("unknownKey", { coins = 2 }),
			event("notNumber", { yieldMult = "2" }),
			event("backwards", {}, { endUtc = t - 20 }),
		},
		enabledFeatures = { "blood_bloom", 5 },
	}, 7, quiet)
	assert(#parsed.events == 3, "LiveOps.selfTest: bad and newer-version events dropped")
	assert(#parsed.enabledFeatures == 1 and parsed.codes == Events.codes, "LiveOps.selfTest: features and codes")

	local stacked = compute(parsed, t)
	assert(stacked.yieldMult == 6 and stacked.luckAdd == 5, "LiveOps.selfTest: yield multiplies, luck adds")
	assert(stacked.shinyMult == 4 and stacked.megapodIntervalS == 300, "LiveOps.selfTest: shiny and interval")
	assert(compute(parsed, t + 10).yieldMult == 1, "LiveOps.selfTest: endUtc is exclusive")

	-- Inside the Blood Bloom window the larger of 3 and the event product applies, never both.
	local bloomAt = Economy.blood_bloom.interval_s * 1000
	parsed.events = {}
	assert(compute(parsed, bloomAt).shinyMult == Economy.blood_bloom.shiny_mult, "LiveOps.selfTest: bloom")
	parsed.events = { { startUtc = 0, endUtc = bloomAt + 1, params = { shinyMult = 2 } } }
	assert(compute(parsed, bloomAt).shinyMult == Economy.blood_bloom.shiny_mult, "LiveOps.selfTest: max, not product")

	local paid, mega = LiveOps.paidLuckUntil, LiveOps.megaPodLuckUntil
	local now = workspace:GetServerTimeNow()
	LiveOps.paidLuckUntil = now + 60
	LiveOps.megaPodLuckUntil = now + 60
	assert(
		math.abs(LiveOps.serverLuckAdd() - (Economy.server_luck.luck_add + Economy.megapod.reward_luck_add)) < 1e-9,
		"LiveOps.selfTest: both boosts active"
	)
	LiveOps.megaPodLuckUntil = 0
	assert(math.abs(LiveOps.serverLuckAdd() - Economy.server_luck.luck_add) < 1e-9, "LiveOps.selfTest: paid boost only")
	LiveOps.paidLuckUntil = 0
	assert(LiveOps.serverLuckAdd() == 0, "LiveOps.selfTest: no boost active")
	assert(math.abs(LiveOps.grantServerLuck(15) - (now + 15)) < 1, "LiveOps.selfTest: grant sets end time")
	assert(math.abs(LiveOps.grantServerLuck(15) - (now + 30)) < 1, "LiveOps.selfTest: grant extends")
	assert(
		math.abs(LiveOps.grantServerLuck(1e6) - (now + Economy.potions.max_remaining_s)) < 1,
		"LiveOps.selfTest: grant is capped"
	)
	assert(not pcall(LiveOps.grantServerLuck, 0), "LiveOps.selfTest: non-positive grant must error")
	LiveOps.paidLuckUntil = paid
	LiveOps.megaPodLuckUntil = mega
	for _, player in Players:GetPlayers() do
		PlayerData.pushState(player, { paidLuckUntil = paid })
	end
end

PlayerData.onLoaded:Connect(pushSchedule)

-- Blood Bloom flips on the clock with no schedule change, so resend shinyMult at each boundary.
task.spawn(function()
	while true do
		task.wait(bloomWait(workspace:GetServerTimeNow()) + 0.1) -- just past the boundary
		for _, player in Players:GetPlayers() do
			pushSchedule(player)
		end
	end
end)

task.spawn(function()
	local random = Random.new()
	task.wait(random:NextNumber(0, Economy.liveops_start_jitter_s))
	while true do
		poll()
		task.wait(Economy.liveops_poll_s + random:NextNumber(0, Economy.liveops_poll_jitter_s))
	end
end)

return LiveOps
