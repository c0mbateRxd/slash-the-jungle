-- FTUE steps 1-6 and one-time hint flags, reported by the client through ClientEvent (GDD 06).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

local Server = script.Parent
local RemoteGuard = require(Server:WaitForChild("Security"):WaitForChild("RemoteGuard"))
local Telemetry = require(Server:WaitForChild("Telemetry"))
local PlayerData = require(Server:WaitForChild("Data"):WaitForChild("PlayerData"))

local LAST_STEP = 6 -- steps 7-8 need M3 heroes

local Ftue = {}

-- Applies one client report to profile data; returns the State patch, or nil when rejected.
-- Forward-only by exactly one step, so a player can log each step at most once.
local function apply(data, kind, value)
	if kind == "ftue_step" then
		if value ~= data.FtueStep + 1 or value > LAST_STEP then
			return nil
		end
		data.FtueStep = value
		return { FtueStep = value }
	elseif kind == "hint" then
		if type(value) ~= "string" or data.Hints[value] ~= false then
			return nil
		end
		data.Hints[value] = true
		return { Hints = data.Hints }
	end
	return nil
end

function Ftue.selfTest()
	local data = { FtueStep = 0, Hints = { jump = false, skill = false, boss = false } }
	assert(apply(data, "ftue_step", 2) == nil, "Ftue.selfTest: skipping a step must be rejected")
	assert(apply(data, "ftue_step", "1") == nil, "Ftue.selfTest: string step must be rejected")
	assert(apply(data, "other", 1) == nil, "Ftue.selfTest: unknown kind must be rejected")
	for step = 1, LAST_STEP do
		assert(apply(data, "ftue_step", step) ~= nil, "Ftue.selfTest: next step must be accepted")
	end
	assert(apply(data, "ftue_step", LAST_STEP) == nil, "Ftue.selfTest: repeat must be rejected")
	assert(apply(data, "ftue_step", LAST_STEP - 1) == nil, "Ftue.selfTest: going back must be rejected")
	assert(apply(data, "ftue_step", LAST_STEP + 1) == nil, "Ftue.selfTest: step 7+ must be rejected")
	assert(data.FtueStep == LAST_STEP, "Ftue.selfTest: step must stay at the last one")
	assert(apply(data, "hint", "jump") ~= nil and data.Hints.jump, "Ftue.selfTest: hint must be stored")
	assert(apply(data, "hint", "jump") == nil, "Ftue.selfTest: hint only once")
	assert(apply(data, "hint", "nope") == nil and data.Hints.nope == nil, "Ftue.selfTest: unknown hint")
end

local CLIENT_EVENT_SCHEMA = {
	{ t = "string" },
	{ anyOf = { { t = "number" }, { t = "string" } }, optional = true },
}

Remotes.get("ClientEvent").OnServerEvent:Connect(RemoteGuard.wrap("ClientEvent/Ftue", CLIENT_EVENT_SCHEMA, function(player, kind, value)
	local profile = PlayerData.get(player)
	if not profile then
		return
	end
	local patch = apply(profile.Data, kind, value)
	if not patch then
		return
	end
	PlayerData.pushState(player, patch)
	if patch.FtueStep then
		Telemetry.log(player, "ftue_step", patch.FtueStep)
	end
end))

return Ftue
