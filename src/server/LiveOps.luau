-- M1 stub of LiveOps (GDD 09 "Soft-launch stubs"): Events.luau defaults, no schedule reader,
-- feature flags off, codes from Events.luau, and the two server-luck timers. M5 adds LiveOps/Schedule.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Economy = require(Config:WaitForChild("Economy"))
local Events = require(Config:WaitForChild("Events"))

local LiveOps = {}

-- UTC end times of the active server-luck boosts (sent in State).
LiveOps.paidLuckUntil = 0
LiveOps.megaPodLuckUntil = 0

function LiveOps.current()
	return Events
end

function LiveOps.isEnabled(_feature)
	return false
end

function LiveOps.codes()
	return Events.codes
end

-- Extends the paid Server Luck timer (the product's server_luck.seconds).
function LiveOps.grantServerLuck(seconds)
	assert(typeof(seconds) == "number" and seconds > 0, "LiveOps.grantServerLuck: seconds must be > 0")
	local now = workspace:GetServerTimeNow()
	LiveOps.paidLuckUntil = math.max(now, LiveOps.paidLuckUntil) + seconds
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
	assert(LiveOps.current() == Events, "LiveOps.selfTest: current() must be Events defaults")
	assert(LiveOps.current().yieldMult == 1, "LiveOps.selfTest: yieldMult default")
	assert(LiveOps.isEnabled("blood_bloom") == false, "LiveOps.selfTest: features off in stub")
	assert(LiveOps.isEnabled("daily_shop") == false, "LiveOps.selfTest: features off in stub")
	assert(LiveOps.codes() == Events.codes, "LiveOps.selfTest: codes from Events")

	local paid, mega = LiveOps.paidLuckUntil, LiveOps.megaPodLuckUntil
	local now = workspace:GetServerTimeNow()
	LiveOps.paidLuckUntil = now + 60
	LiveOps.megaPodLuckUntil = now + 60
	assert(
		math.abs(LiveOps.serverLuckAdd() - (Economy.server_luck.luck_add + Economy.megapod.reward_luck_add)) < 1e-9,
		"LiveOps.selfTest: both boosts active"
	)
	LiveOps.megaPodLuckUntil = 0
	assert(
		math.abs(LiveOps.serverLuckAdd() - Economy.server_luck.luck_add) < 1e-9,
		"LiveOps.selfTest: paid boost only"
	)
	LiveOps.paidLuckUntil = 0
	assert(LiveOps.serverLuckAdd() == 0, "LiveOps.selfTest: no boost active")

	local extended = LiveOps.grantServerLuck(15)
	assert(math.abs(extended - (now + 15)) < 1, "LiveOps.selfTest: grantServerLuck sets end time")
	assert(
		math.abs(LiveOps.grantServerLuck(15) - (now + 30)) < 1,
		"LiveOps.selfTest: grantServerLuck extends from the current end time"
	)
	assert(not pcall(LiveOps.grantServerLuck, 0), "LiveOps.selfTest: non-positive grant must error")

	LiveOps.paidLuckUntil = paid
	LiveOps.megaPodLuckUntil = mega
end

return LiveOps
