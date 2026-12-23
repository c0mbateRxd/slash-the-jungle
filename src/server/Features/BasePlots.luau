-- Hub Base plots: owned heroes outside the squad stand on plots and earn passive Amber (Coins).
-- Remote arguments are positional: PlaceHero(slot, uid or 0), UnlockPlot(slot).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local Server = script.Parent.Parent
local PlayerData = require(Server:WaitForChild("Data"):WaitForChild("PlayerData"))
local Badges = require(Server:WaitForChild("Badges"))

local CFG = Economy.base_plots

local BasePlots = {}

local lastCall = {} -- [player] = { [remote name] = time }

local RemoteGuard = require(script.Parent.Parent:WaitForChild("Security"):WaitForChild("RemoteGuard"))

local function allow(player, key, perSecond)
	local calls = lastCall[player]
	if not calls then
		calls = {}
		lastCall[player] = calls
	end
	local now = workspace:GetServerTimeNow()
	if calls[key] and now - calls[key] < 1 / perSecond then
		return false
	end
	calls[key] = now
	return true
end

local function isInt(value)
	return typeof(value) == "number" and value == math.floor(value) and value == value
end

local function ownedEntry(data, uid)
	for _, entry in data.Heroes do
		if entry.uid == uid then
			return entry
		end
	end
	return nil
end

-- Keeps BasePlots a dense array of CFG.slots numbers (a sparse table would not save as JSON).
local function normalize(data)
	for slot = 1, CFG.slots do
		if typeof(data.BasePlots[slot]) ~= "number" then
			data.BasePlots[slot] = 0
		end
	end
end

-- Pure: a placed uid counts only while the hero is owned, outside the squad and in an unlocked slot.
local function activeEntry(data, slot)
	local uid = data.BasePlots[slot]
	if slot > data.BasePlotsUnlocked or not uid or uid == 0 or table.find(data.Squad, uid) then
		return nil
	end
	return ownedEntry(data, uid)
end

-- Pure: Amber per second of every active plot.
function BasePlots.rate(data)
	local total = 0
	for slot = 1, CFG.slots do
		local entry = activeEntry(data, slot)
		if entry then
			total += CFG.amber_per_s[entry.rarity] or 0
		end
	end
	return total
end

-- Pure: Amber for an absence, capped at offline_cap_s, rounded like currency.
function BasePlots.payout(perSec, elapsedS)
	return Formulas.round3(perSec * math.clamp(elapsedS, 0, CFG.offline_cap_s))
end

-- Pure: why a PlaceHero is refused, nil when it is allowed.
function BasePlots.placeError(data, slot, uid)
	if not (isInt(slot) and slot >= 1 and slot <= CFG.slots and slot <= data.BasePlotsUnlocked) then
		return "slot"
	end
	if not isInt(uid) or uid < 0 then
		return "uid"
	end
	if uid == 0 then
		return nil
	end
	if not ownedEntry(data, uid) then
		return "not_owned"
	end
	if table.find(data.Squad, uid) then
		return "in_squad"
	end
	local at = table.find(data.BasePlots, uid)
	if at and at ~= slot then
		return "already_placed"
	end
	return nil
end

local function push(player, data)
	PlayerData.pushState(player, {
		Coins = data.Coins,
		BasePlots = data.BasePlots,
		BasePlotsUnlocked = data.BasePlotsUnlocked,
	})
end

local function activeProfile(player)
	local profile = PlayerData.get(player)
	if profile and profile:IsActive() then
		return profile
	end
	return nil
end

function BasePlots.place(player, slot, uid)
	local profile = activeProfile(player)
	if not profile then
		return
	end
	local data = profile.Data
	normalize(data)
	if BasePlots.placeError(data, slot, uid) then
		return
	end
	data.BasePlots[slot] = uid
	push(player, data)
	if not table.find(data.BasePlots, 0) then
		task.spawn(Badges.award, player, "full_plots")
	end
end

function BasePlots.unlock(player, slot)
	local profile = activeProfile(player)
	if not profile then
		return
	end
	local data = profile.Data
	local cost = CFG.unlock_cost[slot]
	-- Slots unlock in order; Coins are compared with >= like every other purchase.
	if not (isInt(slot) and slot == data.BasePlotsUnlocked + 1 and cost and data.Coins >= cost) then
		return
	end
	normalize(data)
	data.Coins = Formulas.round3(data.Coins - cost)
	data.BasePlotsUnlocked = slot
	push(player, data)
end

-- Credits dt seconds of income. Heroes that left the base (squad or gone) are cleared first.
local function tick(player, profile, dt)
	local data = profile.Data
	normalize(data)
	local changed = false
	for slot = 1, CFG.slots do
		if data.BasePlots[slot] ~= 0 and not activeEntry(data, slot) and slot <= data.BasePlotsUnlocked then
			data.BasePlots[slot] = 0
			changed = true
		end
	end
	local income = BasePlots.payout(BasePlots.rate(data), dt)
	if income > 0 then
		data.Coins += income -- income is already round3; rounding the sum up would mint
		changed = true
	end
	data.BaseLastCollectUtc = math.floor(workspace:GetServerTimeNow())
	if changed then
		push(player, data)
	end
end

local function onLoaded(player)
	local profile = PlayerData.get(player)
	if not profile then
		return
	end
	local data = profile.Data
	normalize(data)
	local last = data.BaseLastCollectUtc
	if last > 0 then
		local income = BasePlots.payout(BasePlots.rate(data), workspace:GetServerTimeNow() - last)
		data.Coins += income
	end
	data.BaseLastCollectUtc = math.floor(workspace:GetServerTimeNow())
	push(player, data)

	task.spawn(function()
		while PlayerData.get(player) == profile do
			task.wait(CFG.tick_s)
			if PlayerData.get(player) == profile then
				tick(player, profile, CFG.tick_s)
			end
		end
	end)
end

function BasePlots.selfTest()
	local data = {
		Heroes = { { uid = 1, rarity = 1 }, { uid = 2, rarity = 2 }, { uid = 3, rarity = 5 } },
		Squad = { 3 },
		BasePlots = { 1, 2, 0, 0, 0, 0 },
		BasePlotsUnlocked = 2,
		Coins = 0,
	}
	assert(BasePlots.rate(data) == CFG.amber_per_s[1] + CFG.amber_per_s[2], "BasePlots.selfTest: rate sums rarities")
	data.BasePlots[1] = 3 -- a squad hero earns nothing
	assert(BasePlots.rate(data) == CFG.amber_per_s[2], "BasePlots.selfTest: squad hero must not earn")
	data.BasePlots[1], data.BasePlots[3] = 1, 2 -- slot 3 is locked
	assert(BasePlots.rate(data) == CFG.amber_per_s[1] + CFG.amber_per_s[2], "BasePlots.selfTest: locked slot earns")
	assert(BasePlots.payout(1, 10) == 10, "BasePlots.selfTest: payout")
	assert(BasePlots.payout(1, 10 * CFG.offline_cap_s) == CFG.offline_cap_s, "BasePlots.selfTest: offline cap")
	assert(BasePlots.payout(1, -5) == 0, "BasePlots.selfTest: negative absence")
	assert(BasePlots.placeError(data, 1, 1) == nil and BasePlots.placeError(data, 1, 0) == nil, "BasePlots.selfTest: valid")
	assert(BasePlots.placeError(data, 3, 1) == "slot", "BasePlots.selfTest: locked slot accepted")
	assert(BasePlots.placeError(data, 1.5, 1) == "slot", "BasePlots.selfTest: fractional slot accepted")
	assert(BasePlots.placeError(data, "1", 1) == "slot", "BasePlots.selfTest: string slot accepted")
	assert(BasePlots.placeError(data, 1, 99) == "not_owned", "BasePlots.selfTest: unowned uid accepted")
	assert(BasePlots.placeError(data, 1, 3) == "in_squad", "BasePlots.selfTest: squad uid accepted")
	assert(BasePlots.placeError(data, 1, 2) == "already_placed", "BasePlots.selfTest: duplicate placement accepted")
	assert(BasePlots.placeError(data, 1, -1) == "uid" and BasePlots.placeError(data, 1, nil) == "uid", "BasePlots.selfTest: bad uid")
	assert(CFG.unlock_cost[1] == 0 and CFG.unlock_cost[CFG.unlocked_start] == 0, "BasePlots.selfTest: start slots are free")
end

function BasePlots.start()
	local limits = Economy.limits
	local function on(name, schema, handler)
		Remotes.get(name).OnServerEvent:Connect(RemoteGuard.wrap(name, schema, function(player, a, b)
			if allow(player, name, limits.default_remote_per_s) then
				handler(player, a, b)
			end
		end))
	end
	local slot = { t = "number", int = true, min = 1 }
	on("PlaceHero", { slot, { t = "number", int = true, min = 0 } }, BasePlots.place)
	on("UnlockPlot", { slot }, BasePlots.unlock)
	PlayerData.onLoaded:Connect(onLoaded)
	Players.PlayerRemoving:Connect(function(player)
		lastCall[player] = nil
	end)
end

return BasePlots
