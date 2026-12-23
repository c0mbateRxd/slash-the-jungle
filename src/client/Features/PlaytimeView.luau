-- Playtime rewards: a hub HUD pill with the next milestone timer (red dot only when one is claimable), a panel of
-- the milestones and the one-time Group Chest with Claim buttons, and the friend-boost chip. The server owns the rewards.
-- State read: PlaytimeActiveS (active seconds), PlaytimeClaimed (claimed milestone numbers as string keys),
-- GroupChestClaimed, FtueStep.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local GROUP_ON = require(Shared.Config:WaitForChild("Events")).groupId ~= 0 -- no group yet: no chest to show
local Remotes = require(Shared:WaitForChild("Remotes"))

local Client = script.Parent.Parent
local ClientState = require(Client:WaitForChild("ClientState"))
local Theme = require(Client:WaitForChild("Theme"))
local Style = require(Client:WaitForChild("Style"))
local HubMenu = require(script.Parent:WaitForChild("HubMenu"))

local CFG = Economy.launch
-- Same list the server pays out (launch.playtime.milestones, minutes): one source, no drift.
local MILESTONES = {}
for i, m in CFG.playtime.milestones do
	MILESTONES[i] = m.min * 60
end
local LAYOUT = Theme.playtime
local CLAIMED_TEXT = "✓ Claimed"

local PlaytimeView = {}

local gui, pill, pillDot, chip, window
local friends = {} -- [player] = true: friends of the local player in this server
local rows = {}
local chestRow
local playedAt = 0 -- PlaytimeActiveS as of the last patch
local stamp = os.clock()
local lookups = {}

local function fire(name, ...)
	-- Another worker adds these remotes; until then the tap does nothing. Remotes.get errors at once on an unknown name.
	local remote = lookups[name]
	if not remote then
		local ok, found = pcall(Remotes.get, name)
		if not ok then
			return
		end
		remote = found
		lookups[name] = found
	end
	remote:FireServer(...)
end

local function played()
	return playedAt + (os.clock() - stamp)
end

local function isClaimed(state, index)
	local claimed = state.PlaytimeClaimed
	return type(claimed) == "table" and claimed[tostring(index)] == true
end

local function clock(seconds)
	seconds = math.max(0, math.ceil(seconds))
	return ("%d:%02d"):format(seconds // 60, seconds % 60)
end

-- Pure view model: per-milestone status plus the pill text and whether anything is claimable.
function PlaytimeView.summary(state, seconds)
	local items, soonest, claimable = {}, nil, false
	for i, need in MILESTONES do
		local claimed = isClaimed(state, i)
		local ready = not claimed and seconds >= need
		items[i] = { claimed = claimed, ready = ready, left = need - seconds }
		claimable = claimable or ready
		if not claimed and not ready and not soonest then
			soonest = items[i].left
		end
	end
	local text = if claimable then "Claim!" elseif soonest then "Next " .. clock(soonest) else nil
	return { items = items, text = text, claimable = claimable }
end

local function ftueDone(state)
	return (state.FtueStep or 0) >= CFG.ftue_done_step
end

-- Same formula as the server's friend coin bonus (Formulas, Economy.friends).
local function friendPct(count)
	return math.floor(math.min(Economy.friends.coin_bonus_max, Economy.friends.coin_bonus_each * count) * 100 + 0.5)
end

local function buildRow(parent, order, text)
	local frame = Instance.new("Frame")
	frame.LayoutOrder = order
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.new(1, 0, 0, Theme.sizes.minTouchPx)
	frame.Parent = parent
	local label = HubMenu.label(frame, text)
	label.AutomaticSize = Enum.AutomaticSize.None
	label.Size = UDim2.new(1, -(LAYOUT.claimWidthPx + Theme.sizes.gapPx), 1, 0)
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.AutoLocalize = false -- minutes played and gem counts
	local button = HubMenu.button(frame, "", Theme.colors.buy, LAYOUT.claimWidthPx, Theme.sizes.minTouchPx)
	button.AutoLocalize = false -- shows the countdown
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.Position = UDim2.fromScale(1, 0.5)
	return { label = label, button = button }
end

local function refresh()
	if not gui then
		return
	end
	local state = ClientState.get()
	local view = PlaytimeView.summary(state, played())
	local show = HubMenu.inHub() and ftueDone(state)
	local chestOpen = GROUP_ON and state.GroupChestClaimed ~= true
	local text = view.text or (if chestOpen then "Gift" else nil)

	pill.Visible = show and text ~= nil
	pillDot.Visible = view.claimable
	if text then
		pill.Text = (text:gsub(" ", "\n")) -- the pill is narrow: "Next" over the time
	end
	local count = 0
	for _ in friends do
		count += 1
	end
	chip.Visible = show and count > 0
	chip.Text = ("Pals +%d%%"):format(friendPct(count))
	if not window.isOpen() then
		return
	end

	for i, row in rows do
		local item = view.items[i]
		row.button.Text = if item.claimed then CLAIMED_TEXT elseif item.ready then "Claim" else clock(item.left)
		HubMenu.setEnabled(row.button, item.ready, Theme.colors.buy)
	end
	chestRow.button.Text = if state.GroupChestClaimed == true then CLAIMED_TEXT else "Claim"
	HubMenu.setEnabled(chestRow.button, state.GroupChestClaimed ~= true, Theme.colors.buy)
end

local function build()
	gui = HubMenu.screenGui("Playtime", 1)

	pill = HubMenu.button(gui, "", Style.colors.secondary, LAYOUT.pillWidthPx, LAYOUT.pillHeightPx)
	pill.AutoLocalize = false -- shows the countdown
	pill.Position = UDim2.fromOffset(Theme.sizes.paddingPx, Theme.sizes.paddingPx)
	pill.Visible = false

	chip = Instance.new("TextLabel")
	chip.Name = "FriendBoost"
	chip.Position =
		UDim2.fromOffset(Theme.sizes.paddingPx, Theme.sizes.paddingPx + LAYOUT.pillHeightPx + LAYOUT.chipGapPx)
	chip.Size = UDim2.fromOffset(LAYOUT.pillWidthPx, LAYOUT.chipHeightPx)
	chip.BackgroundColor3 = Theme.colors.panel
	chip.BorderSizePixel = 0
	chip.Font = Theme.fonts.body
	chip.TextSize = Theme.sizes.minTextPx
	chip.TextColor3 = Theme.colors.coins
	chip.AutoLocalize = false -- percent
	chip.Visible = false
	chip.Parent = gui
	Style.corner(chip, Theme.sizes.panelCornerPx)

	pillDot = Instance.new("Frame")
	pillDot.Name = "Dot"
	pillDot.AnchorPoint = Vector2.new(0.5, 0.5)
	pillDot.Position = UDim2.fromScale(1, 0)
	pillDot.Size = UDim2.fromOffset(LAYOUT.dotPx, LAYOUT.dotPx)
	pillDot.BackgroundColor3 = Theme.colors.sporeDanger
	pillDot.BorderSizePixel = 0
	pillDot.Visible = false
	pillDot.Parent = pill
	Style.corner(pillDot, LAYOUT.dotPx // 2)
	Style.stroke(pillDot, Theme.colors.text, Theme.ui.dotStrokePx)

	window = HubMenu.window("Playtime Rewards")
	local list = HubMenu.scroll(window.body, UDim2.fromScale(1, 1))
	for i, need in MILESTONES do
		local row = buildRow(list, i, ("%d min played"):format(need // Economy.seconds_per_minute))
		row.button.Activated:Connect(function()
			fire("ClaimPlaytime", i)
		end)
		rows[i] = row
	end
	chestRow = buildRow(list, #MILESTONES + 1, CFG.group_chest_gems_label)
	chestRow.button.Parent.Visible = GROUP_ON
	chestRow.button.Activated:Connect(function()
		fire("ClaimGroupChest")
	end)

	pill.Activated:Connect(function()
		if HubMenu.inHub() then
			window.open()
			refresh()
		end
	end)
end

local function trackFriend(player)
	local me = Players.LocalPlayer
	if player == me then
		return
	end
	task.spawn(function()
		local ok, isFriend = pcall(me.IsFriendsWithAsync, me, player.UserId)
		if ok and isFriend and player.Parent == Players then
			friends[player] = true
			refresh()
		end
	end)
end

function PlaytimeView.start(_state)
	build()
	Players.PlayerAdded:Connect(trackFriend)
	Players.PlayerRemoving:Connect(function(player)
		friends[player] = nil
		refresh()
	end)
	for _, player in Players:GetPlayers() do
		trackFriend(player)
	end
	ClientState.Changed:Connect(function(_, patch)
		if patch.PlaytimeActiveS ~= nil then
			playedAt = patch.PlaytimeActiveS
			stamp = os.clock()
		end
		refresh()
	end)
	local initial = ClientState.get().PlaytimeActiveS
	playedAt = if type(initial) == "number" then initial else 0
	stamp = os.clock()

	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed >= CFG.playtime_tick_s then
			elapsed = 0
			refresh()
		end
	end)
	refresh()
end

function PlaytimeView.selfTest()
	local first, second = MILESTONES[1], MILESTONES[2]
	local none = PlaytimeView.summary({}, 0)
	assert(not none.claimable and none.text == "Next " .. clock(first), "PlaytimeView: first timer")
	local ready = PlaytimeView.summary({}, first)
	assert(ready.claimable and ready.text == "Claim!", "PlaytimeView: claimable at the threshold")
	-- The server's shape: { day = n, ["1"] = true }.
	local after = PlaytimeView.summary({ PlaytimeClaimed = { day = 1, ["1"] = true } }, first)
	assert(after.items[1].claimed, "PlaytimeView: string keys read as claimed")
	assert(not after.claimable and after.text == "Next " .. clock(second - first), "PlaytimeView: next after a claim")
	local all = {}
	for i in MILESTONES do
		all[tostring(i)] = true
	end
	local done = PlaytimeView.summary({ PlaytimeClaimed = all }, MILESTONES[#MILESTONES])
	assert(done.text == nil and not done.claimable, "PlaytimeView: all claimed hides the pill")
	assert(not ftueDone({}) and ftueDone({ FtueStep = CFG.ftue_done_step }), "PlaytimeView: hidden during the FTUE")
	assert(friendPct(0) == 0 and friendPct(99) == friendPct(100), "PlaytimeView: friend boost is capped")
end

return PlaytimeView
