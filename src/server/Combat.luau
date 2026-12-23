-- Server combat handlers: Slam, weak-point multiplier, and boss kill rewards (GDD 02, design item 14).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local Server = script.Parent
local Telemetry = require(Server:WaitForChild("Telemetry"))
local PlayerData = require(Server:WaitForChild("Data"):WaitForChild("PlayerData"))
local Lane = require(Server:WaitForChild("Lane"))
local RemoteGuard = require(Server:WaitForChild("Security"):WaitForChild("RemoteGuard"))

local SLAM_COOLDOWN_S = Economy.slam_cooldown_s
local SLAM_MULT = Economy.slam_mult
local SLAM_HALF_WIDTH_M = Economy.units.slam_half_width_m
local BOSS_THORN_PAUSE_M = Economy.boss.thorn_pause_m
local ZONE_LENGTH_M = Economy.zone_length_m
local MAX_ZONES = #Economy.zones
local GEMS_BOSS_FIRST = Economy.gems_boss_first
local GEMS_BOSS_REPEAT = Economy.gems_boss_repeat
local SCROLLS_BOSS_FIRST = Economy.trait_scrolls_per_boss_first

local Combat = {}
local lastSlamAt = {}

local function isFiniteNumber(x)
	return type(x) == "number" and x == x and math.abs(x) < math.huge
end

local function rebirthBucket(rebirths)
	if rebirths <= 0 then
		return "0"
	elseif rebirths <= 2 then
		return "1-2"
	elseif rebirths <= 5 then
		return "3-5"
	end
	return "6+"
end

local function computeBossKillReward(isFirstKill)
	local gems = if isFirstKill then GEMS_BOSS_FIRST else GEMS_BOSS_REPEAT
	local scrolls = if isFirstKill then SCROLLS_BOSS_FIRST else 0
	return gems, scrolls
end

-- Column i spans [i - 1, i] m: every column overlapping the Slam interval.
local function slamColumns(x)
	return math.max(1, math.floor(x - SLAM_HALF_WIDTH_M) + 1), math.ceil(x + SLAM_HALF_WIDTH_M)
end

function Combat.slam(player, rawX)
	if not isFiniteNumber(rawX) then
		return
	end
	if Lane.isFlying(player) or Lane.isInMegaPod(player) or not Lane.isInLane(player) or Lane.getSpore(player) <= 0 then
		return
	end

	local now = workspace:GetServerTimeNow()
	if lastSlamAt[player] and now - lastSlamAt[player] < SLAM_COOLDOWN_S then
		return
	end

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local humState = humanoid:GetState()
	if humState ~= Enum.HumanoidStateType.Jumping and humState ~= Enum.HumanoidStateType.Freefall then
		return
	end

	local serverX = Lane.getServerX(player)
	if math.abs(rawX - serverX) > SLAM_HALF_WIDTH_M then
		return
	end

	local profile = PlayerData.get(player)
	if not profile then
		return
	end

	lastSlamAt[player] = now
	local dmg = Lane.computeSwingDamage(player) * SLAM_MULT
	local zonesCleared = profile.Data.ZoneCleared or 0

	if zonesCleared < MAX_ZONES then
		local bossX = (zonesCleared + 1) * ZONE_LENGTH_M
		if rawX >= bossX - BOSS_THORN_PAUSE_M then
			Lane.damageBoss(player, dmg, { isSlam = true, useCutWidth = false })
		end
	end

	local firstCol, lastCol = slamColumns(rawX)
	if zonesCleared < MAX_ZONES then
		lastCol = math.min(lastCol, (zonesCleared + 1) * ZONE_LENGTH_M)
	end
	if lastCol >= firstCol then
		Lane.damageColumns(player, firstCol, lastCol, dmg, false)
	end
end

function Combat.onBossKill(player, zone)
	local profile = PlayerData.get(player)
	if not profile then
		return
	end

	local maxEver = profile.Data.MaxZoneEverCleared or 0
	local isFirst = zone > maxEver
	if isFirst then
		profile.Data.MaxZoneEverCleared = zone
	end

	local gems, scrolls = computeBossKillReward(isFirst)
	profile.Data.Gems = (profile.Data.Gems or 0) + gems

	local patch = {
		MaxZoneEverCleared = profile.Data.MaxZoneEverCleared,
		Gems = profile.Data.Gems,
	}
	if scrolls > 0 then
		profile.Data.TraitScrolls = (profile.Data.TraitScrolls or 0) + scrolls
		patch.TraitScrolls = profile.Data.TraitScrolls
	end
	PlayerData.pushState(player, patch)

	local now = workspace:GetServerTimeNow()
	local firstJoin = profile.Data.FirstJoinUtc or 0
	local mins = if firstJoin > 0 then math.max(0, (now - firstJoin) / 60) else 0
	Telemetry.log(player, "boss_kill", mins, {
		zone = tostring(zone),
		rebirths = rebirthBucket(profile.Data.Rebirths or 0),
	})
end

function Combat.selfTest()
	-- Boss HP at zone 1 and zone 2 (80 * ColumnHP(100 * zone + 1)).
	local hp1 = Formulas.bossHp(1)
	local hp2 = Formulas.bossHp(2)
	assert(
		math.abs(hp1 - Economy.boss_cols * Formulas.columnHp(101)) < 1e-6,
		"Combat.selfTest: zone 1 boss HP mismatch"
	)
	assert(
		math.abs(hp2 - Economy.boss_cols * Formulas.columnHp(201)) < 1e-6,
		"Combat.selfTest: zone 2 boss HP mismatch"
	)
	assert(hp2 > hp1, "Combat.selfTest: zone 2 boss must have more HP than zone 1")

	-- Weak point: one hit per open window.
	local hit, win = Lane.weakHit(100, 100.5, -1)
	assert(hit and win == 0, "Combat.selfTest: open weak point must hit")
	assert(not Lane.weakHit(100, 101.5, win), "Combat.selfTest: same window must not hit twice")
	assert(not Lane.weakHit(100, 103, -1), "Combat.selfTest: closed weak point must not hit")
	local hitNext, winNext = Lane.weakHit(100, 108.5, win)
	assert(hitNext and winNext == 1, "Combat.selfTest: next window must hit")
	assert(not Lane.weakHit(0, 1, -1), "Combat.selfTest: no weak point before the first hit")

	local first, last = slamColumns(97.5)
	assert(first == 97 and last == 99, "Combat.selfTest: Slam must hit every overlapping column")
	first, last = slamColumns(98)
	assert(first == 98 and last == 99, "Combat.selfTest: Slam on a column edge")

	-- Boss kill rewards.
	local gFirst, sFirst = computeBossKillReward(true)
	assert(gFirst == GEMS_BOSS_FIRST and sFirst == SCROLLS_BOSS_FIRST, "Combat.selfTest: first kill reward mismatch")
	local gRepeat, sRepeat = computeBossKillReward(false)
	assert(gRepeat == GEMS_BOSS_REPEAT and sRepeat == 0, "Combat.selfTest: repeat kill reward mismatch")
end

Remotes.get("Slam").OnServerEvent:Connect(RemoteGuard.wrap("Slam", { { t = "number" } }, Combat.slam))
Lane.onBossKill:Connect(Combat.onBossKill)
Players.PlayerRemoving:Connect(function(player)
	lastSlamAt[player] = nil
end)

return Combat
