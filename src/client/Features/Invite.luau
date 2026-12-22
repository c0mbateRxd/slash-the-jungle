-- Hub-only friend invite button (GDD 19), the last entry in the hub menu row (top 40%).
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local SocialService = game:GetService("SocialService")

local HubMenu = require(script.Parent:WaitForChild("HubMenu"))

local Invite = {}

local function canInvite(player)
	local ok, can = pcall(SocialService.CanSendGameInviteAsync, SocialService, player)
	return ok and can
end

local function show(player)
	if not canInvite(player) then
		return
	end
	HubMenu.register("Invite", "Invite", function()
		local ok, err = pcall(function()
			local options = Instance.new("ExperienceInviteOptions")
			options.LaunchData = HttpService:JSONEncode({ inviterId = player.UserId })
			SocialService:PromptGameInvite(player, options)
		end)
		if not ok then
			warn("[invite] prompt failed: " .. tostring(err))
		end
	end)
end

function Invite.start(_state)
	-- canInvite yields; spawning keeps the Bootstrap moving to the next feature.
	task.spawn(show, Players.LocalPlayer)
end

return Invite
