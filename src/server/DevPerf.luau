-- Dev-only server receiver for client PerfProbe reports; active only on Economy.dev_perf.place_id.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))

local DEV_PERF = Economy.dev_perf
local DEV_PLACE_ID = DEV_PERF.place_id
local BUFFER_SIZE = DEV_PERF.buffer_size
local RATE_LIMIT_S = DEV_PERF.server_rate_limit_s
local MAX_FRAME_MS = DEV_PERF.max_frame_ms
local MAX_VIEWPORT = DEV_PERF.max_viewport
local MAX_MEMORY_MB = DEV_PERF.max_memory_mb
local MAX_STRING_LEN = DEV_PERF.max_string_len
local DATASTORE_NAME = "DevPerf"

local DevPerf = {}

local function isFiniteInRange(v, minVal, maxVal)
	return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge and v >= minVal and v <= maxVal
end

local function isShortString(v)
	return type(v) == "string" and #v > 0 and #v <= MAX_STRING_LEN
end

local function sanitizeBucket(b)
	if type(b) ~= "table" then
		return nil
	end
	if
		not isFiniteInRange(b.count, 0, BUFFER_SIZE)
		or b.count ~= math.floor(b.count)
		or not isFiniteInRange(b.meanMs, 0, MAX_FRAME_MS)
		or not isFiniteInRange(b.p50Ms, 0, MAX_FRAME_MS)
		or not isFiniteInRange(b.p95Ms, 0, MAX_FRAME_MS)
		or not isFiniteInRange(b.p99Ms, 0, MAX_FRAME_MS)
		or not isFiniteInRange(b.overBudgetPct, 0, 100)
		or not isFiniteInRange(b.worstMs, 0, MAX_FRAME_MS)
	then
		return nil
	end
	return {
		count = b.count,
		meanMs = b.meanMs,
		p50Ms = b.p50Ms,
		p95Ms = b.p95Ms,
		p99Ms = b.p99Ms,
		overBudgetPct = b.overBudgetPct,
		worstMs = b.worstMs,
	}
end

local function sanitizePayload(payload)
	if type(payload) ~= "table" then
		return nil
	end
	local allBucket = sanitizeBucket(payload.all)
	local laneBucket = sanitizeBucket(payload.lane)
	local hubBucket = sanitizeBucket(payload.hub)
	if not allBucket or not laneBucket or not hubBucket then
		return nil
	end
	if
		not isFiniteInRange(payload.viewportW, 0, MAX_VIEWPORT)
		or not isFiniteInRange(payload.viewportH, 0, MAX_VIEWPORT)
		or not isFiniteInRange(payload.memoryMb, 0, MAX_MEMORY_MB)
		or not isShortString(payload.preferredInput)
		or not isShortString(payload.qualityLevel)
	then
		return nil
	end
	return {
		all = allBucket,
		lane = laneBucket,
		hub = hubBucket,
		viewportW = math.floor(payload.viewportW),
		viewportH = math.floor(payload.viewportH),
		preferredInput = payload.preferredInput,
		qualityLevel = payload.qualityLevel,
		memoryMb = payload.memoryMb,
	}
end

function DevPerf.start()
	if game.PlaceId ~= DEV_PLACE_ID then
		return
	end

	local store = DataStoreService:GetDataStore(DATASTORE_NAME)
	local lastReportAt = {}

	Players.PlayerRemoving:Connect(function(player)
		lastReportAt[player] = nil
	end)

	Remotes.get("PerfReport").OnServerEvent:Connect(function(player, payload)
		local now = os.clock()
		if lastReportAt[player] and (now - lastReportAt[player]) < RATE_LIMIT_S then
			return
		end

		local summary = sanitizePayload(payload)
		if not summary then
			return
		end

		lastReportAt[player] = now
		local ts = os.time()
		summary.userId = player.UserId
		summary.ts = ts

		local jsonOk, json = pcall(HttpService.JSONEncode, HttpService, summary)
		if jsonOk then
			print("PERF " .. json)
		end

		local key = ("u_%d_%d"):format(player.UserId, ts)
		local ok, err = pcall(function()
			store:SetAsync(key, summary)
		end)
		if not ok then
			warn(("DevPerf: SetAsync failed for %s: %s"):format(key, tostring(err)))
		end
	end)
end

function DevPerf.selfTest()
	local bucket = {
		count = 10,
		meanMs = 16.5,
		p50Ms = 16.0,
		p95Ms = 22.0,
		p99Ms = 25.0,
		overBudgetPct = 10.0,
		worstMs = 25.0,
	}
	local valid = {
		all = bucket,
		lane = bucket,
		hub = bucket,
		viewportW = 1920,
		viewportH = 1080,
		preferredInput = "Touch",
		qualityLevel = "Automatic",
		memoryMb = 450,
	}
	assert(sanitizePayload(valid) ~= nil, "DevPerf.selfTest: valid payload rejected")

	local badNaN = table.clone(valid)
	badNaN.memoryMb = 0 / 0
	assert(sanitizePayload(badNaN) == nil, "DevPerf.selfTest: NaN accepted")

	local badStr = table.clone(valid)
	badStr.preferredInput = string.rep("a", MAX_STRING_LEN + 1)
	assert(sanitizePayload(badStr) == nil, "DevPerf.selfTest: long string accepted")
end

return DevPerf
