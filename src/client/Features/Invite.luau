-- Hub-only friend invite button (GDD 19), the last entry in the hub menu row (top 40%).
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local SocialService = game:GetService("SocialService")

local HubMenu = require(script.Parent:WaitForChild("HubMenu"))
local ClientState = require(script.Parent.Parent:WaitForChild("ClientState"))

local Invite = {}

local function canInvite(player)
	local ok, can = pcall(SocialService.CanSendGameInviteAsync, SocialService, player)
	return ok and can
end

-- state.FriendBoost is the friends-in-server multiplier (1.25 = +25%); the button shows it while it is active.
local function refreshBoost()
	local boost = ClientState.get().FriendBoost
	local text = if type(boost) == "number" and boost > 1 then ("+%d%%"):format(math.floor((boost - 1) * 100 + 0.5)) else "Invite"
	HubMenu.setLabel("Invite", text)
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
	refreshBoost()
	ClientState.Changed:Connect(refreshBoost)
end

function Invite.start(_state)
	-- canInvite yields; spawning keeps the Bootstrap moving to the next feature.
	task.spawn(show, Players.LocalPlayer)
end

return Invite
