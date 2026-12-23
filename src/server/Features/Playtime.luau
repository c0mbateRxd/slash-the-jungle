-- Active-playtime milestones and the one-time group chest (launch readiness).
-- Active time only counts while the player moves (character root or lane x); it pauses after idle_s without movement.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Economy = require(Config:WaitForChild("Economy"))
local Events = require(Config:WaitForChild("Events"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local Server = script.Parent.Parent
local RemoteGuard = require(Server:WaitForChild("Security"):WaitForChild("RemoteGuard"))
local PlayerData = require(Server:WaitForChild("Data"):WaitForChild("PlayerData"))
local Lane = require(Server:WaitForChild("Lane"))
local Telemetry = require(Server:WaitForChild("Telemetry"))
local Badges = require(Server:WaitForChild("Badges"))

local CFG = Economy.launch.playtime
local CHEST = Economy.launch.group_chest
local MILESTONES = CFG.milestones
local DAY_KEY = "day"

local Playtime = {}

local sessions = {} -- [player] = { activeS, idleS, pos, x }
local claiming = {} -- [player] = true while the group check yields

local function utcDay()
	return math.floor(workspace:GetServerTimeNow() / Economy.seconds_per_day)
end

-- Pure: one poll. Moving resets idle; time counts until idle reaches idle_s.
function Playtime.tick(s, moved, dt)
	if moved then
		s.idleS = 0
	else
		s.idleS += dt
	end
	if s.idleS < CFG.idle_s then
		s.activeS += dt
	end
end

local function grant(data, reward)
	data.Coins = Formulas.round3(data.Coins + (reward.coins or 0))
	data.Gems += reward.gems or 0
	data.TraitScrolls += reward.scrolls or 0
	data.Elixirs += reward.elixirs or 0
end

local function rewardPatch(data)
	return { Coins = data.Coins, Gems = data.Gems, TraitScrolls = data.TraitScrolls, Elixirs = data.Elixirs }
end

-- Pure: claims milestone `index` for `day`. The flag is set before anything is granted. Returns the reward or nil.
function Playtime.claim(data, activeS, index, day)
	local milestone = MILESTONES[index]
	if not milestone or activeS < milestone.min * Economy.seconds_per_minute then
		return nil
	end
	local claimed = data.PlaytimeClaimed
	if claimed[DAY_KEY] ~= day then
		table.clear(claimed)
		claimed[DAY_KEY] = day
	end
	local key = tostring(index)
	if claimed[key] then
		return nil
	end
	claimed[key] = true
	grant(data, milestone)
	return milestone
end

local function claimedFor(data, day)
	return if data.PlaytimeClaimed[DAY_KEY] == day then data.PlaytimeClaimed else { [DAY_KEY] = day }
end

local function push(player, data, s)
	local patch = rewardPatch(data)
	patch.PlaytimeClaimed = claimedFor(data, utcDay())
	patch.PlaytimeActiveS = math.floor(s.activeS)
	PlayerData.pushState(player, patch)
end

local function poll(player, s)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local x = Lane.getServerX(player)
	local moved = x ~= s.x
	if root then
		moved = moved or s.pos == nil or (root.Position - s.pos).Magnitude >= CFG.move_studs
		s.pos = root.Position
	end
	s.x = x
	Playtime.tick(s, moved, CFG.poll_s)
	if s.activeS >= Economy.launch.badge_session_60m_s then
		task.spawn(Badges.award, player, "session_60m")
	end
	local profile = PlayerData.get(player)
	if profile then
		PlayerData.pushState(player, {
			PlaytimeActiveS = math.floor(s.activeS),
			PlaytimeClaimed = claimedFor(profile.Data, utcDay()),
		})
	end
end

function Playtime.start()
	PlayerData.onLoaded:Connect(function(player)
		sessions[player] = { activeS = 0, idleS = 0, pos = nil, x = nil }
	end)
	Players.PlayerRemoving:Connect(function(player)
		sessions[player] = nil
		claiming[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(CFG.poll_s)
			for player, s in sessions do
				poll(player, s)
			end
		end
	end)

	Remotes.get("ClaimPlaytime").OnServerEvent:Connect(
		RemoteGuard.wrap("ClaimPlaytime", { { t = "number", int = true, min = 1, max = #MILESTONES } }, function(player, index)
			local profile, s = PlayerData.get(player), sessions[player]
			if not profile or not profile:IsActive() or not s then
				return
			end
			local reward = Playtime.claim(profile.Data, s.activeS, index, utcDay())
			if reward then
				push(player, profile.Data, s)
				Telemetry.log(player, "playtime_claim", index)
			end
		end)
	)

	Remotes.get("ClaimGroupChest").OnServerEvent:Connect(RemoteGuard.wrap("ClaimGroupChest", {}, function(player)
		local profile = PlayerData.get(player)
		if Events.groupId == 0 or not profile or not profile:IsActive() or claiming[player] then
			return
		end
		if profile.Data.GroupChestClaimed then
			return
		end
		claiming[player] = true
		local ok, inGroup = pcall(player.IsInGroupAsync, player, Events.groupId)
		claiming[player] = nil
		-- Recheck after the yield: the session may have ended or another claim may have landed.
		if not (ok and inGroup) or not profile:IsActive() or profile.Data.GroupChestClaimed then
			return
		end
		profile.Data.GroupChestClaimed = true
		grant(profile.Data, CHEST)
		local patch = rewardPatch(profile.Data)
		patch.GroupChestClaimed = true
		PlayerData.pushState(player, patch)
		Telemetry.log(player, "group_chest", 1)
	end))
end

function Playtime.selfTest()
	-- Milestone math: not claimable early, claimable at the exact minute, never twice.
	local data = { Coins = 0, Gems = 0, TraitScrolls = 0, Elixirs = 0, PlaytimeClaimed = {} }
	local m1 = MILESTONES[1].min * Economy.seconds_per_minute
	assert(Playtime.claim(data, m1 - 1, 1, 7) == nil, "Playtime.selfTest: early claim")
	assert(Playtime.claim(data, m1, 1, 7) ~= nil and data.Gems == MILESTONES[1].gems, "Playtime.selfTest: exact claim")
	assert(Playtime.claim(data, m1 * 100, 1, 7) == nil and data.Gems == MILESTONES[1].gems, "Playtime.selfTest: double claim")
	assert(Playtime.claim(data, m1 * 100, #MILESTONES + 1, 7) == nil, "Playtime.selfTest: bad index")
	assert(Playtime.claim(data, m1, 1, 8) ~= nil, "Playtime.selfTest: next day resets")
	local last = MILESTONES[#MILESTONES]
	assert(last.min == 60 and MILESTONES[5].elixirs > 0, "Playtime.selfTest: 45 m pays Elixirs")

	-- Idle pause: moving counts; after idle_s without movement the timer stops, and movement resumes it.
	local s = { activeS = 0, idleS = 0 }
	Playtime.tick(s, true, CFG.poll_s)
	assert(s.activeS == CFG.poll_s, "Playtime.selfTest: moving counts")
	for _ = 1, CFG.idle_s / CFG.poll_s + 2 do
		Playtime.tick(s, false, CFG.poll_s)
	end
	local frozen = s.activeS
	Playtime.tick(s, false, CFG.poll_s)
	assert(s.activeS == frozen, "Playtime.selfTest: idle must pause")
	Playtime.tick(s, true, CFG.poll_s)
	assert(s.activeS == frozen + CFG.poll_s, "Playtime.selfTest: movement resumes")
end

return Playtime
