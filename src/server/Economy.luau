-- Server-authoritative upgrade purchasing and Rebirth (design item 15, GDD 04).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local EconomyConfig = require(Config:WaitForChild("Economy"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local Server = script.Parent
local RemoteGuard = require(Server:WaitForChild("Security"):WaitForChild("RemoteGuard"))
local PlayerData = require(Server:WaitForChild("Data"):WaitForChild("PlayerData"))
local Lane = require(Server:WaitForChild("Lane"))
local Telemetry = require(Server:WaitForChild("Telemetry"))
local Badges = require(Server:WaitForChild("Badges"))

local VALID_CARDS = {
	blade = true,
	lungs = true,
	speed = true,
}

local VALID_MODES = {
	one = true,
	max = true,
}

local Economy = {}

function Economy.buyUpgrade(player, card, mode)
	if type(card) ~= "string" or not VALID_CARDS[card] then
		return false
	end
	if type(mode) ~= "string" or not VALID_MODES[mode] then
		return false
	end

	local profile = PlayerData.get(player)
	if not profile or not profile:IsActive() then
		return false
	end

	if Lane.getServerX(player) > 0 then
		return false
	end

	local level = profile.Data.Upgrades[card] or 0
	local coins = profile.Data.Coins or 0
	local levels = 0
	local total = 0

	if mode == "one" then
		if card == "speed" and level >= EconomyConfig.speed_max then
			return false
		end
		local price = Formulas.cost(card, level)
		if not (coins >= price) then
			return false
		end
		levels = 1
		total = price
	else
		levels, total = Formulas.buyMaxFast(card, level, coins)
		if levels <= 0 or not (coins >= total) then
			return false
		end
	end

	profile.Data.Coins = coins - total
	profile.Data.Upgrades[card] = level + levels
	Telemetry.log(player, "upgrade_buy", levels, { card = card })
	PlayerData.pushState(player, {
		Coins = profile.Data.Coins,
		Upgrades = profile.Data.Upgrades,
	})
	Lane.refreshUpgrades(player)

	return true
end

-- Checks and applies one Rebirth to profile data. Returns false and changes nothing if refused.
-- Cosmetics need no storage: they are unlocked by the Rebirths count (rebirth_cosmetics).
local function applyRebirth(data, serverX, inMegaPod)
	-- GDD 04: hub only, unlocked after the last V1 zone boss.
	if serverX > 0 or inMegaPod or data.ZoneCleared < #EconomyConfig.zones then
		return false
	end
	local price = Formulas.rebirthCost(data.Rebirths)
	if not (data.Coins >= price) then
		return false
	end

	data.Coins = 0
	data.Upgrades = { blade = 0, lungs = 0, speed = 0 }
	data.ZoneCleared = 0
	data.BestDepth = 0
	data.PendingKeepLootBag = 0
	data.UltimateCharge = 0
	data.Rebirths += 1
	return true
end

function Economy.rebirth(player)
	local profile = PlayerData.get(player)
	if not profile or not profile:IsActive() then
		return false
	end
	local inMegaPod = Lane.getInitState(player).inMegaPod
	if not applyRebirth(profile.Data, Lane.getServerX(player), inMegaPod) then
		return false
	end

	PlayerData.pushState(player, {
		Coins = profile.Data.Coins,
		Upgrades = profile.Data.Upgrades,
		ZoneCleared = profile.Data.ZoneCleared,
		BestDepth = profile.Data.BestDepth,
		PendingKeepLootBag = profile.Data.PendingKeepLootBag,
		UltimateCharge = profile.Data.UltimateCharge,
		Rebirths = profile.Data.Rebirths,
	})
	Lane.setAutoDelve(player, false) -- Rebirth turns Auto-Delve off (design item 15)
	Lane.refreshUpgrades(player)
	Telemetry.log(player, "rebirth", profile.Data.Rebirths)
	task.spawn(Badges.award, player, "first_rebirth") -- spawn: AwardBadge yields

	return true
end

local rebirthInterval = 1 / EconomyConfig.limits.default_remote_per_s
local lastRebirth = {}

Remotes.get("Rebirth").OnServerEvent:Connect(RemoteGuard.wrap("Rebirth", {}, function(player, extra)
	if extra ~= nil then
		return
	end
	local now = workspace:GetServerTimeNow()
	if lastRebirth[player] and now - lastRebirth[player] < rebirthInterval then
		return
	end
	lastRebirth[player] = now
	Economy.rebirth(player)
end))

Players.PlayerRemoving:Connect(function(player)
	lastRebirth[player] = nil
end)

function Economy.selfTest()
	assert(
		Formulas.tierMult(0) == 1 and Formulas.tierMult(1) == 7 and Formulas.tierMult(2) == 49,
		"Economy.selfTest: tier mult should be 1/7/49"
	)

	local rebirthPrice = Formulas.rebirthCost(0)
	local function fakeData(coins, zoneCleared)
		return {
			Coins = coins,
			Upgrades = { blade = 9, lungs = 8, speed = 7 },
			ZoneCleared = zoneCleared,
			MaxZoneEverCleared = zoneCleared,
			BestDepth = 150,
			PendingKeepLootBag = 5,
			LastKeepLootBag = 5,
			UltimateCharge = 0.5,
			Rebirths = 0,
			Gems = 3,
		}
	end
	local zones = #EconomyConfig.zones

	local poor = fakeData(rebirthPrice - 1, zones)
	assert(not applyRebirth(poor, 0), "Economy.selfTest: rebirth must be refused when poor")
	assert(poor.Coins == rebirthPrice - 1 and poor.Rebirths == 0, "Economy.selfTest: refused rebirth changed data")
	assert(not applyRebirth(fakeData(rebirthPrice, zones), 1), "Economy.selfTest: rebirth must be refused in lane")
	assert(not applyRebirth(fakeData(rebirthPrice, zones - 1), 0), "Economy.selfTest: rebirth must be locked before last boss")

	assert(
		not applyRebirth(fakeData(rebirthPrice, zones), 0, true),
		"Economy.selfTest: rebirth must be refused in Mega-Pod"
	)

	local data = fakeData(rebirthPrice, zones)
	assert(applyRebirth(data, 0), "Economy.selfTest: rebirth at exact price must pass")
	assert(
		data.Coins == 0 and data.ZoneCleared == 0 and data.BestDepth == 0 and data.PendingKeepLootBag == 0 and data.UltimateCharge == 0,
		"Economy.selfTest: run state not reset"
	)
	assert(
		data.Upgrades.blade == 0 and data.Upgrades.lungs == 0 and data.Upgrades.speed == 0,
		"Economy.selfTest: upgrades not reset"
	)
	assert(
		data.Rebirths == 1 and data.Gems == 3 and data.LastKeepLootBag == 5 and data.MaxZoneEverCleared == zones,
		"Economy.selfTest: rebirth count or kept state wrong"
	)

	for _, case in {
		{ "blade", 0, 100 },
		{ "blade", 7, 12345 },
		{ "blade", 25, 1e8 },
		{ "blade", 60, 1e20 },
		{ "lungs", 0, 1e4 },
		{ "lungs", 12, 3e6 },
		{ "lungs", 40, 1e15 },
		{ "speed", 0, 1e5 },
		{ "speed", EconomyConfig.speed_max - 2, 1e12 },
		{ "speed", EconomyConfig.speed_max, 1e12 },
	} do
		local n, total = Formulas.buyMax(case[1], case[2], case[3])
		local fastN, fastTotal = Formulas.buyMaxFast(case[1], case[2], case[3])
		assert(n == fastN and total == fastTotal, "Economy.selfTest: buyMaxFast differs from buyMax " .. case[1])
	end

	local testLevels = { 0, 1, 5, 15, EconomyConfig.speed_max - 1, EconomyConfig.speed_max }
	local testBudgets = { 0, 100, 1000, 1e6, 1e12, 1e30 }

	for card in VALID_CARDS do
		for _, level in testLevels do
			for _, coins in testBudgets do
				local n, total = Formulas.buyMax(card, level, coins)
				local bought = 0
				local sum = 0
				local curLevel = level
				local maxLevel = if card == "speed" then EconomyConfig.speed_max else math.huge
				while bought < EconomyConfig.buy_max_cap and curLevel < maxLevel do
					local price = Formulas.cost(card, curLevel)
					if not (coins >= sum + price) then
						break
					end
					sum += price
					curLevel += 1
					bought += 1
				end
				assert(
					n == bought and total == sum,
					("Economy.selfTest: buyMax mismatch card=%s L=%d coins=%s"):format(
						card,
						level,
						tostring(coins)
					)
				)
			end
		end
	end
end

return Economy
