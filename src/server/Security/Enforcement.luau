-- Weighted strikes -> silent / kick / ban. Weights, decay and thresholds live in Economy.json "anticheat".
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local AC = require(Config:WaitForChild("Economy")).anticheat

local BAN_CODES = {}
for _, code in AC.ban_codes do
	BAN_CODES[code] = true
end

local scores = {} -- [player] = { score, at }
local lastLogAt = {} -- [player] = os.clock() of the last warn line
local studioKicks = {} -- Studio only: kick times live in memory, no DataStore writes

local Enforcement = {}

local function decayed(state, now)
	return math.max(0, state.score - (now - state.at) * AC.strike_decay_per_s)
end

-- Counts earlier bans so repeat offenders climb ban_durations_s. A failed lookup counts as the first ban.
local function priorBans(userId)
	local count = 0
	pcall(function()
		local pages = Players:GetBanHistoryAsync(userId)
		while true do
			for _, entry in pages:GetCurrentPage() do
				if entry.Ban then
					count += 1
				end
			end
			if pages.IsFinished then
				break
			end
			pages:AdvanceToNextPageAsync()
		end
	end)
	return count
end

local function ban(player, code)
	local reason = ("%s t=%d v=%d"):format(code, os.time(), game.PlaceVersion)
	if RunService:IsStudio() then
		print(("[Enforcement] dry-run ban %s: %s"):format(player.Name, reason))
		return
	end
	local durations = AC.ban_durations_s
	local duration = durations[math.min(priorBans(player.UserId) + 1, #durations)]
	local ok, err = pcall(function()
		Players:BanAsync({
			UserIds = { player.UserId },
			Duration = duration,
			DisplayReason = AC.ban_display_reason,
			PrivateReason = reason,
			ExcludeAltAccounts = false,
			ApplyToUniverse = true,
		})
	end)
	if not ok then
		warn(("Enforcement: BanAsync failed for %d: %s"):format(player.UserId, tostring(err)))
		player:Kick(AC.kick_message)
	end
end

-- Kick times still inside the window, plus this one.
local function addKick(times, now)
	local kept = { now }
	for _, t in times or {} do
		if now - t < AC.kick_ban_window_s then
			table.insert(kept, t)
		end
	end
	return kept
end

-- Saves the kick across sessions; the kick_ban_count-th one inside the window becomes a ban. Yields outside Studio.
-- A DataStore failure means no ban, never a wrong one.
local function recordKick(player)
	local userId = player.UserId
	local times
	if RunService:IsStudio() then
		times = addKick(studioKicks[userId], os.time())
		studioKicks[userId] = times
	else
		local ok, err = pcall(function()
			times = DataStoreService:GetDataStore("AntiCheatKicks"):UpdateAsync("u_" .. userId, function(old)
				return addKick(old, os.time()), { userId }
			end)
		end)
		if not ok then
			warn(("Enforcement: kick record failed for %d: %s"):format(userId, tostring(err)))
		end
	end
	if times and #times >= AC.kick_ban_count then
		warn(("Enforcement: %s (%d) banned for repeat_kick"):format(player.Name, userId))
		ban(player, "repeat_kick")
	end
end

-- Adds a strike. Returns "none", "kick" or "ban" (the action taken). `now` is for tests.
function Enforcement.strike(player, code, now)
	local weight = AC.strike_weights[code]
	assert(weight ~= nil, ("Enforcement.strike: unknown code '%s'"):format(tostring(code)))
	now = now or os.clock()
	local state = scores[player] or { score = 0, at = now }
	state.score = decayed(state, now) + weight
	state.at = now
	scores[player] = state

	if BAN_CODES[code] then
		warn(("Enforcement: %s (%d) banned for %s"):format(player.Name, player.UserId, code))
		ban(player, code)
		return "ban"
	end
	if state.score >= AC.kick_at then
		warn(("Enforcement: %s (%d) kicked, score %.2f (%s)"):format(player.Name, player.UserId, state.score, code))
		player:Kick(AC.kick_message)
		if not state.kicked then -- strikes landing while the player is leaving are the same kick
			state.kicked = true
			task.spawn(recordKick, player)
		end
		return "kick"
	end
	-- Below the kick line: silent to the player, one throttled line for us.
	if not lastLogAt[player] or now - lastLogAt[player] >= AC.log_throttle_s then
		lastLogAt[player] = now
		print(("[Enforcement] %s strike %s, score %.2f"):format(player.Name, code, state.score))
	end
	return "none"
end

function Enforcement.score(player, now)
	local state = scores[player]
	return state and decayed(state, now or os.clock()) or 0
end

Players.PlayerRemoving:Connect(function(player)
	scores[player] = nil
	lastLogAt[player] = nil
end)

function Enforcement.selfTest()
	local kicked = 0
	local fake = {
		Name = "ac_test",
		UserId = 1,
		Kick = function()
			kicked += 1
		end,
	}
	assert(Enforcement.strike(fake, "minor_drift", 0) == "none", "Enforcement.selfTest: one strike is silent")
	assert(math.abs(Enforcement.score(fake, 0) - 1) < 1e-9, "Enforcement.selfTest: score 1")
	assert(math.abs(Enforcement.score(fake, 2) - 0.5) < 1e-9, "Enforcement.selfTest: decay 0.25/s")
	assert(Enforcement.score(fake, 100) == 0, "Enforcement.selfTest: decay floors at 0")
	assert(Enforcement.strike(fake, "bad_payload", 100) == "none", "Enforcement.selfTest: 3 is silent")
	assert(Enforcement.strike(fake, "bad_payload", 100) == "kick" and kicked == 1, "Enforcement.selfTest: 6 kicks")
	-- Spread out, the same strikes decay away and never kick.
	local slow = { Name = "ac_slow", UserId = 2, Kick = fake.Kick }
	for i = 0, 9 do
		assert(Enforcement.strike(slow, "bad_payload", i * 12) == "none", "Enforcement.selfTest: slow strikes decay")
	end
	assert(kicked == 1, "Enforcement.selfTest: slow player kicked")
	-- Honeypot is a ban in one strike; in Studio that is the dry-run path (no BanAsync).
	local trap = { Name = "ac_trap", UserId = 3, Kick = fake.Kick }
	assert(Enforcement.strike(trap, "honeypot", 0) == "ban", "Enforcement.selfTest: honeypot must ban")
	assert(not pcall(Enforcement.strike, fake, "nope"), "Enforcement.selfTest: unknown code must error")
	local window = AC.kick_ban_window_s
	assert(#addKick(nil, 0) == 1, "Enforcement.selfTest: first kick")
	assert(#addKick({ 0, 1 }, window) == 2, "Enforcement.selfTest: old kicks expire")
	assert(#addKick({ 1, 2 }, 3) == 3, "Enforcement.selfTest: recent kicks count")
	studioKicks[fake.UserId] = nil
	for _, p in { fake, slow, trap } do
		scores[p] = nil
		lastLogAt[p] = nil
	end
end

return Enforcement
