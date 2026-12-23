-- Server entry point (M1 subset of design item 20).
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyConfig = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Server = script.Parent

-- Require in dependency order (no cycles).
local Remotes = require(Shared:WaitForChild("Remotes"))
require(Server:WaitForChild("Telemetry"))
require(Server:WaitForChild("DevPerf")).start()
local PlayerData = require(Server:WaitForChild("Data"):WaitForChild("PlayerData"))
local LiveOps = require(Server:WaitForChild("LiveOps"))
local Lane = require(Server:WaitForChild("Lane"))
require(Server:WaitForChild("Combat"))
local MegaPod = require(Server:WaitForChild("MegaPod"))
local Economy = require(Server:WaitForChild("Economy"))
local RemoteGuard = require(Server:WaitForChild("Security"):WaitForChild("RemoteGuard"))
local Enforcement = require(Server:WaitForChild("Security"):WaitForChild("Enforcement"))
local SoftShutdown = require(Server:WaitForChild("SoftShutdown"))
local Badges = require(Server:WaitForChild("Badges"))

local PLAYERS_GROUP = "Players"
if not PhysicsService:IsCollisionGroupRegistered(PLAYERS_GROUP) then
	PhysicsService:RegisterCollisionGroup(PLAYERS_GROUP)
end
PhysicsService:CollisionGroupSetCollidable(PLAYERS_GROUP, PLAYERS_GROUP, false)

PlayerData.onLoaded:Connect(function(player)
	Lane.initPlayer(player)
	local snapshot = Lane.getInitState(player)
	snapshot.paidLuckUntil = LiveOps.paidLuckUntil
	snapshot.megaPodLuckUntil = LiveOps.megaPodLuckUntil
	snapshot.megaPod = MegaPod.getState()
	PlayerData.sendInitState(player, snapshot)
end)

local VALID_UPGRADE_CARDS = { blade = true, lungs = true, speed = true }
local VALID_UPGRADE_MODES = { one = true, max = true }
local buyUpgradeInterval = 1 / EconomyConfig.limits.default_remote_per_s
local lastBuyUpgrade = {}

local BUY_UPGRADE_SCHEMA = { { t = "string" }, { t = "string" } }

Remotes.get("BuyUpgrade").OnServerEvent:Connect(RemoteGuard.wrap("BuyUpgrade", BUY_UPGRADE_SCHEMA, function(player, card, mode)
	if
		type(card) ~= "string"
		or not VALID_UPGRADE_CARDS[card]
		or type(mode) ~= "string"
		or not VALID_UPGRADE_MODES[mode]
	then
		return
	end
	local now = workspace:GetServerTimeNow()
	if lastBuyUpgrade[player] and now - lastBuyUpgrade[player] < buyUpgradeInterval then
		return
	end
	lastBuyUpgrade[player] = now
	Economy.buyUpgrade(player, card, mode)
end))

-- Decoys: no client code references these, so any call is a modified client.
for _, name in { "AdminGrantCurrency", "UnlockAllHeroes", "SkipZoneBoss" } do
	Remotes.get(name).OnServerEvent:Connect(function(player)
		Enforcement.strike(player, "honeypot")
	end)
end

Players.PlayerAdded:Connect(PlayerData.start)
for _, player in Players:GetPlayers() do
	task.spawn(PlayerData.start, player)
end

Players.PlayerRemoving:Connect(function(player)
	lastBuyUpgrade[player] = nil
	Lane.removePlayer(player)
	PlayerData.stop(player)
end)

-- Soft shutdown moves players out first; the loop below then releases profiles as usual.
game:BindToClose(function()
	SoftShutdown.onClose()
	for _, player in Players:GetPlayers() do
		Lane.removePlayer(player)
		PlayerData.stop(player)
	end
end)
require(script.Parent.Ftue)
SoftShutdown.start()
Badges.start()

-- Feature modules (M3+): every ModuleScript in Server/Features is required in name order and its start() called.
-- New systems add a file there instead of editing this script (parallel tasks would conflict here).
local featuresFolder = script.Parent:FindFirstChild("Features")
if featuresFolder then
	local modules = featuresFolder:GetChildren()
	table.sort(modules, function(a, b)
		return a.Name < b.Name
	end)
	for _, m in modules do
		if m:IsA("ModuleScript") then
			local feature = require(m)
			if type(feature) == "table" and type(feature.start) == "function" then
				feature.start()
			end
		end
	end
end

require(Server:WaitForChild("AdminQA")).start()
