-- Soft shutdown: on a published server closing for an update, move players to a reserved "migration" server,
-- then send them back to a fresh public server from there. Never runs in Studio.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local CFG = Economy.launch.shutdown
local FLAG = "softShutdown"

local SoftShutdown = {}

local function isMigrationServer()
	return game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0
end

local function teleportWithRetries(players, options)
	for attempt = 1, CFG.teleport_retries do
		local ok, err = pcall(TeleportService.TeleportAsync, TeleportService, game.PlaceId, players, options)
		if ok then
			return true
		end
		warn(("[softshutdown] teleport attempt %d failed: %s"):format(attempt, tostring(err)))
		task.wait(CFG.retry_wait_s)
	end
	return false
end

-- Called first thing from Bootstrap's BindToClose. Returns once players have left (or the wait ran out), so
-- Bootstrap's own PlayerData release then runs as usual; this never ends a profile session itself.
function SoftShutdown.onClose()
	if RunService:IsStudio() or isMigrationServer() or #Players:GetPlayers() == 0 then
		return
	end
	local okReserve, code = pcall(TeleportService.ReserveServer, TeleportService, game.PlaceId)
	if not okReserve then
		warn("[softshutdown] ReserveServer failed: " .. tostring(code))
		return
	end
	Remotes.get("SoftShutdown"):FireAllClients(CFG.message)
	local options = Instance.new("TeleportOptions")
	options.ReservedServerAccessCode = code
	options:SetTeleportData({ [FLAG] = true })
	teleportWithRetries(Players:GetPlayers(), options)
	local deadline = os.clock() + CFG.leave_wait_s
	while #Players:GetPlayers() > 0 and os.clock() < deadline do
		task.wait(CFG.leave_poll_s)
	end
end

function SoftShutdown.start()
	if RunService:IsStudio() or not isMigrationServer() then
		return
	end
	Players.PlayerAdded:Connect(function(player)
		local joinData = player:GetJoinData()
		if type(joinData.TeleportData) ~= "table" or joinData.TeleportData[FLAG] ~= true then
			return
		end
		Remotes.get("SoftShutdown"):FireClient(player, CFG.message)
		task.wait(CFG.return_delay_s)
		if player.Parent == Players then
			teleportWithRetries({ player })
		end
	end)
	-- Players already present when this script ran (PlayerAdded fired before start).
	for _, player in Players:GetPlayers() do
		task.spawn(function()
			local joinData = player:GetJoinData()
			if type(joinData.TeleportData) == "table" and joinData.TeleportData[FLAG] == true then
				task.wait(CFG.return_delay_s)
				if player.Parent == Players then
					teleportWithRetries({ player })
				end
			end
		end)
	end
end

return SoftShutdown
