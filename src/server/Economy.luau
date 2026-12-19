-- Server-authoritative upgrade purchasing (M2 subset of design item 15, GDD 04).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local EconomyConfig = require(Config:WaitForChild("Economy"))
local Formulas = require(Shared:WaitForChild("Formulas"))

local Server = script.Parent
local PlayerData = require(Server:WaitForChild("Data"):WaitForChild("PlayerData"))
local Lane = require(Server:WaitForChild("Lane"))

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
		levels, total = Formulas.buyMax(card, level, coins)
		if levels <= 0 or not (coins >= total) then
			return false
		end
	end

	profile.Data.Coins = coins - total
	profile.Data.Upgrades[card] = level + levels
	PlayerData.pushState(player, {
		Coins = profile.Data.Coins,
		Upgrades = profile.Data.Upgrades,
	})
	Lane.refreshUpgrades(player)

	return true
end

function Economy.selfTest()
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
