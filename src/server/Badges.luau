-- Badge awards. Badges.award is safe to call repeatedly: one attempt per badge per session, id 0 is skipped.
-- Data-driven badges are checked by a poll so Lane/Summon/Combat need no edits (see docs/process/launch-checklist.md).
local BadgeService = game:GetService("BadgeService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Economy = require(Config:WaitForChild("Economy"))
local BadgeIds = require(Config:WaitForChild("Badges"))

local Server = script.Parent
local PlayerData = require(Server:WaitForChild("Data"):WaitForChild("PlayerData"))
local Lane = require(Server:WaitForChild("Lane"))

local LAUNCH = Economy.launch

local Badges = {}

local tried = {} -- [player][key] = true
local joinedAt = {}

function Badges.award(player, key)
	local entry = BadgeIds[key]
	if not entry or entry.id == 0 or player.Parent ~= Players then
		return false
	end
	local seen = tried[player]
	if not seen then
		seen = {}
		tried[player] = seen
	end
	if seen[key] then
		return false
	end
	seen[key] = true
	local ok, err = pcall(BadgeService.AwardBadge, BadgeService, player.UserId, entry.id)
	if not ok then
		warn(("[badges] %s failed: %s"):format(key, tostring(err)))
	end
	return ok
end

local function check(player)
	local profile = PlayerData.get(player)
	if not profile then
		return
	end
	local data = profile.Data
	if data.BestDepth > 0 or data.MaxZoneEverCleared > 0 then
		Badges.award(player, "first_delve")
	end
	if data.BestDepth >= LAUNCH.badge_depth_150 then
		Badges.award(player, "depth_150")
	end
	if data.Rebirths >= 1 then
		Badges.award(player, "first_rebirth")
	end
	if #data.Pets >= 1 then
		Badges.award(player, "first_pet")
	end
	if data.BasePlotsUnlocked >= Economy.base_plots.slots then
		Badges.award(player, "full_plots")
	end
	if workspace:GetServerTimeNow() - (joinedAt[player] or math.huge) >= LAUNCH.badge_session_60m_s then
		Badges.award(player, "session_60m")
	end
end

function Badges.start()
	PlayerData.onLoaded:Connect(function(player)
		joinedAt[player] = workspace:GetServerTimeNow()
	end)
	Lane.onBossKill:Connect(function(player, zone)
		Badges.award(player, "first_boss")
		if zone >= 2 then
			Badges.award(player, "zone2_boss")
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		tried[player] = nil
		joinedAt[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(LAUNCH.badge_poll_s)
			for _, player in Players:GetPlayers() do
				check(player)
			end
		end
	end)
end

return Badges
