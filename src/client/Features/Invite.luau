-- Hub-only friend invite button (GDD 19).
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SocialService = game:GetService("SocialService")

local Theme = require(script.Parent.Parent:WaitForChild("Theme"))

-- Left edge, under the top bar, so it stays in the top 40% and clear of the Upgrades button.
local LAYOUT = {
	widthPx = 96,
}

local Invite = {}

local function canInvite(player)
	local ok, can = pcall(SocialService.CanSendGameInviteAsync, SocialService, player)
	return ok and can
end

local function show(player)
	if not canInvite(player) then
		return
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "Invite"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Parent = player:WaitForChild("PlayerGui")

	local button = Instance.new("TextButton")
	-- Below the Auto chip (Autopilot sits at topBar + 2 * padding), so the two never share a tap target.
	button.Position = UDim2.fromOffset(
		Theme.sizes.paddingPx,
		Theme.sizes.topBarHeightPx + 2 * Theme.sizes.paddingPx + Theme.sizes.minTouchPx + Theme.sizes.gapPx
	)
	button.Size = UDim2.fromOffset(LAYOUT.widthPx, Theme.sizes.minTouchPx)
	button.BackgroundColor3 = Theme.colors.buy
	button.Font = Theme.fonts.title
	button.TextSize = Theme.sizes.titleTextPx
	button.TextColor3 = Theme.colors.text
	button.Text = "Invite"
	button.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, Theme.sizes.panelCornerPx)
	corner.Parent = button

	button.Activated:Connect(function()
		local ok, err = pcall(function()
			local options = Instance.new("ExperienceInviteOptions")
			options.LaunchData = HttpService:JSONEncode({ inviterId = player.UserId })
			SocialService:PromptGameInvite(player, options)
		end)
		if not ok then
			warn("[invite] prompt failed: " .. tostring(err))
		end
	end)

	RunService.Heartbeat:Connect(function()
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		button.Visible = root ~= nil and root.Position.X <= 0
	end)
end

function Invite.start(_state)
	-- canInvite yields; spawning keeps the Bootstrap moving to the next feature.
	task.spawn(show, Players.LocalPlayer)
end

return Invite
