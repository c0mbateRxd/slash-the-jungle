-- Wraps a remote handler: validates every argument against a schema, rate-limits per player, strikes bad payloads.
-- Spec kinds: { t = "number", int?, min?, max? } { t = "string", max? } { t = "boolean" }
--   { t = "table", maxKeys?, maxDepth?, fields? = { key = spec } } { t = "Instance", under = { containers } }
--   { anyOf = { spec, ... } }. Any spec takes optional = true. Extra arguments beyond the schema are rejected.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local AC = require(Config:WaitForChild("Economy")).anticheat
local Enforcement = require(script.Parent:WaitForChild("Enforcement"))

local remoteBuckets = {} -- [player][remoteName] = { tokens, at }
local globalBuckets = {} -- [player] = { tokens, at }
local lastBadAt = {} -- [player] = os.clock() of the last bad_payload strike

local RemoteGuard = {}

-- Luau has no math.isfinite.
local function finite(n)
	return n == n and n ~= math.huge and n ~= -math.huge
end

local function validString(s, maxBytes)
	return #s <= maxBytes and utf8.len(s) ~= nil
end

local function validTable(t, maxKeys, maxDepth, depth)
	if depth > maxDepth then
		return false
	end
	local count, keyType = 0, nil
	for k, v in t do
		count += 1
		local kt = type(k)
		if count > maxKeys or (kt ~= "number" and kt ~= "string") or (keyType and kt ~= keyType) then
			return false
		end
		keyType = kt
		if kt == "number" and not finite(k) then
			return false
		end
		local vt = type(v)
		if vt == "number" then
			if not finite(v) then
				return false
			end
		elseif vt == "string" then
			if not validString(v, AC.string_max_bytes) then
				return false
			end
		elseif vt == "table" then
			if not validTable(v, maxKeys, maxDepth, depth + 1) then
				return false
			end
		elseif vt ~= "boolean" then
			return false
		end
	end
	return true
end

local function check(spec, v)
	if v == nil then
		return spec.optional == true
	end
	if spec.anyOf then
		for _, alt in spec.anyOf do
			if check(alt, v) then
				return true
			end
		end
		return false
	end
	local t = spec.t
	if t == "number" then
		local limit = AC.number_max
		return type(v) == "number"
			and finite(v)
			and (not spec.int or v % 1 == 0)
			and v >= (spec.min or -limit)
			and v <= (spec.max or limit)
	elseif t == "string" then
		return type(v) == "string" and validString(v, spec.max or AC.string_max_bytes)
	elseif t == "boolean" then
		return type(v) == "boolean"
	elseif t == "table" then
		if type(v) ~= "table" or not validTable(v, spec.maxKeys or AC.table_max_keys, spec.maxDepth or AC.table_max_depth, 1) then
			return false
		end
		for key, sub in spec.fields or {} do
			if not check(sub, v[key]) then
				return false
			end
		end
		return true
	elseif t == "Instance" then
		if typeof(v) ~= "Instance" then
			return false
		end
		for _, container in spec.under do
			if v:IsDescendantOf(container) then
				return true
			end
		end
		return false
	end
	error(("RemoteGuard: unknown spec '%s'"):format(tostring(t)))
end

-- Pure: true when the arguments match the schema exactly (count and types).
function RemoteGuard.validate(schema, ...)
	if select("#", ...) > #schema then
		return false
	end
	for i, spec in schema do
		if not check(spec, (select(i, ...))) then
			return false
		end
	end
	return true
end

-- Pure: takes one token from `bucket` ({ tokens, at }); false when empty.
local function take(bucket, now, perS, burst)
	bucket.tokens = math.min(burst, bucket.tokens + (now - bucket.at) * perS)
	bucket.at = now
	if bucket.tokens < 1 then
		return false
	end
	bucket.tokens -= 1
	return true
end

local function allow(player, remoteName, now)
	local g = globalBuckets[player]
	if not g then
		g = { tokens = AC.global_burst, at = now }
		globalBuckets[player] = g
		remoteBuckets[player] = {}
	end
	local r = remoteBuckets[player][remoteName]
	if not r then
		r = { tokens = AC.remote_burst, at = now }
		remoteBuckets[player][remoteName] = r
	end
	-- Both buckets pay, so a flood on one remote also drains the global budget.
	local okRemote = take(r, now, AC.remote_rates[remoteName] or AC.remote_per_s, AC.remote_burst)
	local okGlobal = take(g, now, AC.global_per_s, AC.global_burst)
	return okRemote and okGlobal
end

-- Returns the handler to connect. Over the rate or a bad payload drops the call and returns `rejected` (for RemoteFunctions).
function RemoteGuard.wrap(remoteName, schema, handler, rejected)
	return function(player, ...)
		if not allow(player, remoteName, os.clock()) then
			return rejected
		end
		if not RemoteGuard.validate(schema, ...) then
			-- Claim and ClientEvent have several listeners: one bad call must be one strike, not one per listener.
			local now = os.clock()
			if not lastBadAt[player] or now - lastBadAt[player] >= AC.strike_dedupe_s then
				lastBadAt[player] = now
				Enforcement.strike(player, "bad_payload")
			end
			return rejected
		end
		return handler(player, ...)
	end
end

Players.PlayerRemoving:Connect(function(player)
	remoteBuckets[player] = nil
	globalBuckets[player] = nil
	lastBadAt[player] = nil
end)

function RemoteGuard.selfTest()
	local num = { { t = "number", int = true, min = 0, max = 100 } }
	assert(RemoteGuard.validate(num, 5), "RemoteGuard.selfTest: valid int")
	for _, bad in { 0 / 0, math.huge, -math.huge, 1e300, -999, 1.5, "5", true } do
		assert(not RemoteGuard.validate(num, bad), "RemoteGuard.selfTest: bad number accepted")
	end
	assert(not RemoteGuard.validate(num), "RemoteGuard.selfTest: missing required arg")
	assert(not RemoteGuard.validate(num, 1, 2), "RemoteGuard.selfTest: extra arg")
	assert(RemoteGuard.validate({ { t = "number", optional = true } }), "RemoteGuard.selfTest: optional may be nil")

	local str = { { t = "string", max = 8 } }
	assert(RemoteGuard.validate(str, "héllo"), "RemoteGuard.selfTest: valid utf8")
	assert(not RemoteGuard.validate(str, "\xff\xfe"), "RemoteGuard.selfTest: broken utf8 accepted")
	assert(not RemoteGuard.validate(str, string.rep("a", 9)), "RemoteGuard.selfTest: long string accepted")

	local tbl = { { t = "table", fields = { n = { t = "number" } } } }
	assert(RemoteGuard.validate(tbl, { n = 1 }), "RemoteGuard.selfTest: valid table")
	local big = {}
	for i = 1, 500 do
		big[i] = i
	end
	assert(not RemoteGuard.validate(tbl, big), "RemoteGuard.selfTest: 500-key table accepted")
	assert(not RemoteGuard.validate(tbl, { n = 1, [1] = 2 }), "RemoteGuard.selfTest: mixed keys accepted")
	assert(not RemoteGuard.validate(tbl, { n = 0 / 0 }), "RemoteGuard.selfTest: NaN field accepted")
	assert(not RemoteGuard.validate(tbl, { n = { { { { 1 } } } } }), "RemoteGuard.selfTest: deep table accepted")
	assert(not RemoteGuard.validate(tbl, { n = 1, f = print }), "RemoteGuard.selfTest: function value accepted")

	local either = { { anyOf = { { t = "string" }, { t = "number" } } } }
	assert(RemoteGuard.validate(either, 1) and RemoteGuard.validate(either, "a"), "RemoteGuard.selfTest: anyOf")
	assert(not RemoteGuard.validate(either, true), "RemoteGuard.selfTest: anyOf rejects boolean")

	local inst = { { t = "Instance", under = { workspace } } }
	assert(not RemoteGuard.validate(inst, ReplicatedStorage), "RemoteGuard.selfTest: Instance outside container")
	assert(not RemoteGuard.validate(inst, "x"), "RemoteGuard.selfTest: non-Instance")

	local bucket = { tokens = 2, at = 0 }
	assert(take(bucket, 0, 1, 2) and take(bucket, 0, 1, 2) and not take(bucket, 0, 1, 2), "RemoteGuard.selfTest: burst")
	assert(take(bucket, 1, 1, 2), "RemoteGuard.selfTest: refill")
end

return RemoteGuard
