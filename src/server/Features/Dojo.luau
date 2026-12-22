-- Offline Dojo payout on join and the LastOnline refresh (design item 15, GDD 04).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Formulas = require(Shared:WaitForChild("Formulas"))

local Server = script.Parent.Parent
local PlayerData = require(Server:WaitForChild("Data"):WaitForChild("PlayerData"))
local Telemetry = require(Server:WaitForChild("Telemetry"))
local Lane = require(Server:WaitForChild("Lane"))

-- shortcut: a local constant, not in Config, because the task's files exclude Economy.json; move it to Economy.json.
local LAST_ONLINE_REFRESH_S = 60
local SECONDS_PER_HOUR = 3600

local Dojo = {}

-- Pure: seconds credited for an absence, capped at offline_cap_h.
function Dojo.creditSeconds(elapsedS)
	return math.clamp(elapsedS, 0, Economy.offline_cap_h * SECONDS_PER_HOUR)
end

-- Pure: the payout for an absence, rounded like currency and drawn from what the cap has left.
function Dojo.payout(perSec, elapsedS, capLeft)
	return math.min(Formulas.round3(perSec * Dojo.creditSeconds(elapsedS)), capLeft)
end

-- The strongest dojo_slots heroes outside the squad, highest HeroBonus first.
local function idleHeroes(profile)
	local inSquad = {}
	for _, uid in profile.Data.Squad do
		inSquad[uid] = true
	end

	local candidates = {}
	for _, entry in profile.Data.Heroes do
		if type(entry) == "table" and entry.uid ~= nil and entry.rarity and not inSquad[entry.uid] then
			table.insert(candidates, entry)
		end
	end
	table.sort(candidates, function(a, b)
		return Formulas.heroBonus(a) > Formulas.heroBonus(b)
	end)

	local slots = {}
	for i = 1, math.min(#candidates, Economy.dojo_slots) do
		slots[i] = candidates[i]
	end
	return slots
end

local function creditOffline(player, profile)
	local data = profile.Data
	if data.LastOnline <= 0 then
		return
	end

	local elapsedS = workspace:GetServerTimeNow() - data.LastOnline
	local perSec = Formulas.dojoPerSec(idleHeroes(profile), data.BestDepth)
	local payout = Dojo.payout(perSec, elapsedS, data.DojoCapLeft)
	if payout <= 0 then
		return
	end

	local hours = Dojo.creditSeconds(elapsedS) / SECONDS_PER_HOUR
	data.DojoCapLeft -= payout
	data.Coins = Formulas.round3(data.Coins + payout)
	PlayerData.pushState(player, { Coins = data.Coins, dojoJoin = { coins = payout, hours = hours } })
	Telemetry.log(player, "dojo_claim", hours)
end

local function onLoaded(player)
	local profile = PlayerData.get(player)
	if not profile then
		return
	end

	creditOffline(player, profile)
	profile.Data.LastSessionBanked = 0 -- the next offline cap is built from this session's banks
	profile.Data.LastOnline = math.floor(workspace:GetServerTimeNow())

	task.spawn(function()
		while PlayerData.get(player) == profile do
			task.wait(LAST_ONLINE_REFRESH_S)
			if PlayerData.get(player) == profile then
				profile.Data.LastOnline = math.floor(workspace:GetServerTimeNow())
			end
		end
	end)
end

-- Offline cap = dojo_cap_last_session of what the last session banked (GDD 00 guardrail 7).
function Dojo.capFor(sessionBanked)
	return Formulas.round3(Economy.dojo_cap_last_session * sessionBanked)
end

local function onBank(player, amount)
	local profile = PlayerData.get(player)
	if not profile or type(amount) ~= "number" or amount <= 0 then
		return
	end
	local data = profile.Data
	data.LastSessionBanked = Formulas.round3(data.LastSessionBanked + amount)
	data.DojoCapLeft = Dojo.capFor(data.LastSessionBanked)
end

function Dojo.selfTest()
	assert(Dojo.capFor(2000) == 1000, "Dojo.selfTest: cap is half the session's banks")
	assert(Dojo.payout(1, 3600, 1e9) == 3600, "Dojo.selfTest: 1 h away")
	assert(Dojo.payout(1, 9 * 3600, 1e9) == 8 * 3600, "Dojo.selfTest: 9 h must cap at 8 h")
	assert(Dojo.payout(1, 3600, 1000) == 1000, "Dojo.selfTest: payout must draw on DojoCapLeft")
	assert(Dojo.payout(1, 3600, 0) == 0, "Dojo.selfTest: empty cap must pay nothing")
end

function Dojo.start()
	PlayerData.onLoaded:Connect(onLoaded)
	Lane.onBank:Connect(onBank)
end

return Dojo
