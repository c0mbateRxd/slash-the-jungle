-- Playtime rewards: a hub HUD pill with the next milestone timer (red dot only when one is claimable), a panel of
-- the milestones with Claim buttons, and the one-time Group Chest button. The server owns the rewards.
-- State read: PlaytimeActiveS (active seconds), PlaytimeClaimed (claimed milestone numbers), GroupChestClaimed.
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
local LAYOUT = {
	pillWidthPx = 124,
	chestWidthPx = 124,
	claimWidthPx = 112,
	dotPx = 14,
	rowY = Theme.sizes.paddingPx * 2 + Theme.sizes.topBarHeightPx, -- just under the top bar, like the Ftue prompt
	sidePx = 10, -- same right margin as the Upgrades button
}

local PlaytimeView = {}

local gui, pill, pillDot, chest, window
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
	return type(claimed) == "table" and (claimed[index] == true or table.find(claimed, index) ~= nil)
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
	local inHub = HubMenu.inHub()
	local hud = Players.LocalPlayer.PlayerGui:FindFirstChild("Hud")
	local upgrades = hud and hud:FindFirstChild("UpgradesPanel")
	local covered = upgrades ~= nil and upgrades.Visible -- the open Upgrades panel owns that corner

	pill.Visible = inHub and view.text ~= nil and not covered
	pillDot.Visible = view.claimable
	if view.text then
		pill.Text = view.text
	end
	chest.Visible = GROUP_ON and inHub and state.GroupChestClaimed ~= true and not covered
	if not window.isOpen() then
		return
	end

	for i, row in rows do
		local item = view.items[i]
		row.button.Text = if item.claimed then "Claimed" elseif item.ready then "Claim" else clock(item.left)
		HubMenu.setEnabled(row.button, item.ready, Theme.colors.buy)
	end
	chestRow.button.Text = if state.GroupChestClaimed == true then "Claimed" else "Claim"
	HubMenu.setEnabled(chestRow.button, state.GroupChestClaimed ~= true, Theme.colors.buy)
end

local function build()
	gui = HubMenu.screenGui("Playtime", 1)

	local function hudButton(text, width, offset)
		local button = HubMenu.button(gui, text, Style.colors.secondary, width, Theme.sizes.minTouchPx)
		button.AutoLocalize = false -- pill shows minutes and claim counts
		button.AnchorPoint = Vector2.new(1, 0)
		button.Position = UDim2.new(1, -(LAYOUT.sidePx + offset), 0, LAYOUT.rowY)
		button.Visible = false
		return button
	end
	pill = hudButton("", LAYOUT.pillWidthPx, 0)
	chest = hudButton(CFG.group_chest_gems_label, LAYOUT.chestWidthPx, LAYOUT.pillWidthPx + Theme.sizes.gapPx)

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
	chest.Activated:Connect(function()
		if HubMenu.inHub() then
			window.open()
			refresh()
		end
	end)
end

function PlaytimeView.start(_state)
	build()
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
	local after = PlaytimeView.summary({ PlaytimeClaimed = { 1 } }, first)
	assert(not after.claimable and after.text == "Next " .. clock(second - first), "PlaytimeView: next after a claim")
	local done = PlaytimeView.summary({ PlaytimeClaimed = { true, true, true, true, true, true } }, MILESTONES[#MILESTONES])
	assert(done.text == nil and not done.claimable, "PlaytimeView: all claimed hides the pill")
end

return PlaytimeView
