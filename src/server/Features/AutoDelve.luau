-- Auto-Delve server side (GDD 01): unlock rule and the AutoDelve remote. Lane owns the mode and the run rules.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local Server = script.Parent.Parent
local RemoteGuard = require(Server:WaitForChild("Security"):WaitForChild("RemoteGuard"))
local PlayerData = require(Server:WaitForChild("Data"):WaitForChild("PlayerData"))
local LiveOps = require(Server:WaitForChild("LiveOps"))
local Lane = require(Server:WaitForChild("Lane"))

local AutoDelve = {}
local lastRequest = {}

-- Free after the zone 1 boss; MaxZoneEverCleared covers saves made before the flag was set.
function AutoDelve.isUnlocked(data)
	return data.AutoDelveUnlocked == true or data.MaxZoneEverCleared >= 1
end

-- For Meta: no playtime Gems while Auto runs.
function AutoDelve.isOn(player)
	return Lane.getAutoDelve(player) ~= "off"
end

local function unlock(player)
	local profile = PlayerData.get(player)
	if profile and not profile.Data.AutoDelveUnlocked then
		profile.Data.AutoDelveUnlocked = true
		PlayerData.pushState(player, { AutoDelveUnlocked = true })
	end
end

local function onRequest(player, payload)
	if type(payload) ~= "table" or type(payload.on) ~= "boolean" then
		return
	end
	local profile = PlayerData.get(player)
	if not profile then
		return
	end
	local now = workspace:GetServerTimeNow()
	if lastRequest[player] and now - lastRequest[player] < 1 / Economy.limits.default_remote_per_s then
		return
	end
	lastRequest[player] = now
	-- GDD 00 launch scope: Auto-Delve ships after the soft-launch gate; LiveOps schedule turns it on.
	if payload.on and (not LiveOps.isEnabled("auto_delve") or not AutoDelve.isUnlocked(profile.Data)) then
		return
	end
	Lane.setAutoDelve(player, payload.on)
end

function AutoDelve.selfTest()
	assert(not AutoDelve.isUnlocked({ AutoDelveUnlocked = false, MaxZoneEverCleared = 0 }), "AutoDelve.selfTest: locked before the zone 1 boss")
	assert(AutoDelve.isUnlocked({ AutoDelveUnlocked = true, MaxZoneEverCleared = 0 }), "AutoDelve.selfTest: flag unlocks")
	assert(AutoDelve.isUnlocked({ AutoDelveUnlocked = false, MaxZoneEverCleared = 1 }), "AutoDelve.selfTest: old save unlocks")
end

function AutoDelve.start()
	Remotes.get("AutoDelve").OnServerEvent:Connect(
		RemoteGuard.wrap("AutoDelve", { { t = "table", fields = { on = { t = "boolean" } } } }, onRequest)
	)
	Lane.onBossKill:Connect(unlock) -- every boss kill means zone 1 is behind the player
	PlayerData.onLoaded:Connect(function(player)
		local profile = PlayerData.get(player)
		if profile and AutoDelve.isUnlocked(profile.Data) then
			unlock(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastRequest[player] = nil
	end)
end

return AutoDelve
