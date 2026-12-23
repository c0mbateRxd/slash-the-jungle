-- Ultimates (GDD 02): validates the Ultimate remote, spends the charge and tells every client through
-- public Player attributes. Lane has no public call for moving serverX or for a field multiplier, so only
-- slash and projectile deal damage; dash and field are visual until Lane offers one.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Economy = require(Config:WaitForChild("Economy"))
local Heroes = require(Config:WaitForChild("Heroes"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local Server = script.Parent.Parent
local PlayerData = require(Server:WaitForChild("Data"):WaitForChild("PlayerData"))
local Lane = require(Server:WaitForChild("Lane"))
local RemoteGuard = require(Server:WaitForChild("Security"):WaitForChild("RemoteGuard"))

local CUTS = Economy.ultimate.cuts_to_charge
-- The cooldown is the recharge itself (CUTS cuts); this only rate-limits the remote.
local MIN_INTERVAL_S = 1 / Economy.limits.default_remote_per_s
-- "serverX - 2 m" in GDD 02 is the swing reach.
local BACK_M = Economy.units.reach_m

local Ultimate = {}
local lastFire = {}

local function leadHero(data)
	local uid = data.Squad and data.Squad[1]
	if uid == nil then
		return nil
	end
	for _, owned in data.Heroes or {} do
		if owned.uid == uid then
			return owned, Heroes[owned.heroId]
		end
	end
	return nil
end

-- Charge is a 0..1 fraction stored in whole cuts, so 100 cuts is exactly full.
local function chargeAfter(charge, cuts)
	return math.min(CUTS, math.floor(charge * CUTS + 0.5) + cuts) / CUTS
end

-- Columns hit from serverX over range, stopping at the boss wall; third value: the wall is in range.
local function hitRange(serverX, range, zonesCleared)
	local first = math.max(1, math.floor(serverX - BACK_M) + 1)
	local last = math.floor(serverX + range)
	if zonesCleared < #Economy.zones then
		local wall = (zonesCleared + 1) * Economy.zone_length_m
		if last >= wall then
			return first, wall, true
		end
	end
	return first, last, false
end

-- For Lane to call once per column cut by a swing or Slam.
function Ultimate.addCharge(player, cuts)
	local profile = PlayerData.get(player)
	if not profile or not leadHero(profile.Data) then
		return
	end
	local charge = chargeAfter(profile.Data.UltimateCharge or 0, cuts)
	if charge ~= profile.Data.UltimateCharge then
		profile.Data.UltimateCharge = charge
		PlayerData.pushState(player, { UltimateCharge = charge })
	end
end

local function onUltimate(player)
	local now = workspace:GetServerTimeNow()
	if lastFire[player] and now - lastFire[player] < MIN_INTERVAL_S then
		return
	end
	lastFire[player] = now

	local profile = PlayerData.get(player)
	if not profile or (profile.Data.UltimateCharge or 0) < 1 then
		return
	end
	if Lane.isInMegaPod(player) or not Lane.isInLane(player) or Lane.getSpore(player) <= 0 then
		return
	end
	local serverX = Lane.getServerX(player)
	local owned, hero = leadHero(profile.Data)
	if serverX <= 0 or not hero then
		return
	end

	profile.Data.UltimateCharge = 0
	PlayerData.pushState(player, { UltimateCharge = 0 })
	player:SetAttribute("LeadHeroId", owned.heroId)
	player:SetAttribute("UltimateCastAt", now)

	local template = Economy.ultimate.templates[hero.template]
	local rarity = owned.rarity or hero.rarity
	-- Dash and field used to spend the charge and do nothing (playtest 2026-12-23).
	if hero.template == "field" then
		local rarityMult = Economy.ultimate.rarity_mult[rarity] or 1
		Lane.setField(player, template.damage_mult_plus_rarity + rarityMult, template.seconds)
		return
	end
	local dmg = Formulas.ultimateDamage(hero.template, rarity, Lane.computeSwingDamage(player))
	if hero.template == "dash" then
		Lane.dash(player, Formulas.ultimateMove(owned.heroId), dmg)
		return
	end
	if not template.range_m then
		return
	end
	local first, last, hitsBoss = hitRange(serverX, template.range_m, profile.Data.ZoneCleared or 0)
	Lane.damageColumns(player, first, last, dmg, false)
	if hitsBoss then
		Lane.damageBoss(player, dmg, { useCutWidth = true })
	end
end

function Ultimate.start()
	Remotes.get("Ultimate").OnServerEvent:Connect(RemoteGuard.wrap("Ultimate", {}, onUltimate))
	Lane.onColumnsCut:Connect(Ultimate.addCharge)
	Players.PlayerRemoving:Connect(function(player)
		lastFire[player] = nil
	end)

	-- PlayerData has no squad-changed signal, so the public lead hero is polled once per visual attack.
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				local profile = PlayerData.get(player)
				if profile then
					local owned = leadHero(profile.Data)
					player:SetAttribute("LeadHeroId", owned and owned.heroId)
				end
			end
			task.wait(Economy.squad_visual_attack_s)
		end
	end)
end

function Ultimate.selfTest()
	local charge = 0
	for _ = 1, CUTS - 1 do
		charge = chargeAfter(charge, 1)
	end
	assert(charge < 1, "Ultimate.selfTest: full too early")
	assert(chargeAfter(charge, 1) == 1 and chargeAfter(1, 5) == 1, "Ultimate.selfTest: charge must cap at full")

	local first, last, boss = hitRange(10.5, 12, 0)
	assert(first == 9 and last == 22 and not boss, "Ultimate.selfTest: open lane range")
	first, last, boss = hitRange(95, 12, 0)
	assert(last == 100 and boss, "Ultimate.selfTest: range stops at the boss wall")
	first, last, boss = hitRange(1, 12, #Economy.zones)
	assert(first == 1 and last == 13 and not boss, "Ultimate.selfTest: no wall past the last zone")

	local owned, hero = leadHero({ Squad = { 7 }, Heroes = { { uid = 7, heroId = "kenta_windstep" } } })
	assert(owned and hero.template == "slash", "Ultimate.selfTest: lead hero lookup")
	assert(leadHero({ Squad = {}, Heroes = {} }) == nil, "Ultimate.selfTest: empty squad")
end

return Ultimate
