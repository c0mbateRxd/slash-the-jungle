-- More drawer: daily login claim, update notes, codes and settings (GDD 06).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Strings = require(Shared:WaitForChild("Config"):WaitForChild("Strings"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local Client = script.Parent.Parent
local ClientState = require(Client:WaitForChild("ClientState"))
local Theme = require(Client:WaitForChild("Theme"))
local Style = require(Client:WaitForChild("Style"))
local HubMenu = require(script.Parent:WaitForChild("HubMenu"))

local LAYOUT = { buttonWidthPx = 128 }
local VOLUMES = { 0, 0.2, 0.4, 0.6, 0.8, 1 }
local ON_OFF = { true, false }
local AUTO = { "auto", true, false }

local function onOff(value)
	return if value == "auto" then "Auto" elseif value then "On" else "Off"
end

local function volume(name)
	return function(value)
		return ("%s %d%%"):format(name, math.floor(value * 100 + 0.5))
	end
end

local skipValues = {}
for rarity = 1, Economy.skip_below_free_max do
	table.insert(skipValues, rarity)
end

-- One row per GDD 06 setting; each button cycles through its values.
local ROWS = {
	{ "Volume", { { "musicVol", VOLUMES, volume("Music") }, { "sfxVol", VOLUMES, volume("Effects") } } },
	{ "Low graphics", { { "lowGfx", AUTO, onOff } } },
	{ "Hide other players' heroes", { { "hideOtherHeroes", ON_OFF, onOff } } },
	{ "Damage numbers", { { "dmgNumbers", ON_OFF, onOff } } },
	{ "Screen shake", { { "shake", AUTO, onOff } } },
	{
		"Skip summon reveals below",
		{
			{
				"skipBelow",
				skipValues,
				function(value)
					return Strings.rarities[value]
				end,
			},
		},
	},
	{ "Other players' rare pulls", { { "showAnnounce", ON_OFF, onOff } } },
}

local CODE_ERRORS = {
	invalid = "That code doesn't exist.",
	redeemed = "You already used that code.",
	expired = "That code has expired.",
	rate_limit = "Wait a moment, then try again.",
}

local MorePanel = {}

local window, loginLabel, claimButton, notesLabel, codeBox, codeStatus
local settingButtons = {}
local redeeming = false

-- The value after current; the next higher one for a volume that is between steps.
local function nextValue(values, current)
	local index = table.find(values, current)
	if not index and type(current) == "number" then
		for _, value in values do
			if value > current then
				return value
			end
		end
	end
	return values[(index or 0) % #values + 1]
end

local function notesUnread(state)
	local notes = state.notes
	local seen = state.Settings and state.Settings.notesSeen or 0
	return notes ~= nil and notes.text ~= "" and notes.version > seen
end

local function refresh()
	local state = ClientState.get()
	HubMenu.setDot("More", state.loginReady == true or notesUnread(state))
	if not window.isOpen() then
		return
	end

	local streak = state.LoginStreak or 0
	loginLabel.Text = if state.loginReady
		then "Your daily reward is ready."
		else ("Daily reward: nothing to claim right now. Streak day %d of %d."):format(streak, Economy.login.streak_days)
	claimButton.Visible = state.loginReady == true

	local notes = state.notes
	notesLabel.Visible = notes ~= nil and notes.text ~= ""
	notesLabel.Text = if notes then Strings.update_notes:format(notes.text) else ""

	local settings = state.Settings or {}
	for _, entry in settingButtons do
		local value = settings[entry.key]
		if value ~= nil then
			entry.button.Text = entry.text(value)
		end
	end
end

local function redeem()
	local code = codeBox.Text
	if redeeming or code:match("^%s*$") then
		return
	end
	if #code > Economy.limits.code_max_len then
		codeStatus.Text = CODE_ERRORS.invalid
		return
	end
	redeeming = true
	codeStatus.Text = "Checking..."
	task.spawn(function()
		local ok, result = pcall(function()
			return Remotes.get("RedeemCode"):InvokeServer(code)
		end)
		redeeming = false
		if ok and type(result) == "table" and result.ok then
			codeBox.Text = ""
			codeStatus.Text = ("+%d %s"):format(result.gems, Strings.gems)
		else
			local err = ok and type(result) == "table" and result.err
			codeStatus.Text = CODE_ERRORS[err] or "The code didn't go through. Try again."
		end
	end)
end

-- A row of fixed height: a text on the left, controls added from the right.
local function row(parent, order, text)
	local frame = Instance.new("Frame")
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.new(1, 0, 0, Theme.sizes.minTouchPx)
	frame.LayoutOrder = order
	frame.Parent = parent
	local label = HubMenu.label(frame, text)
	label.AutomaticSize = Enum.AutomaticSize.None
	label.Size = UDim2.fromScale(1, 1)
	return frame, label
end

local function placeRight(control, slot)
	control.AnchorPoint = Vector2.new(1, 0)
	control.Position = UDim2.new(1, -(slot - 1) * (LAYOUT.buttonWidthPx + Theme.sizes.gapPx), 0, 0)
end

local function build()
	window = HubMenu.window("More")
	local list = HubMenu.scroll(window.body, UDim2.fromScale(1, 1))
	local order = 0
	local function nextOrder()
		order += 1
		return order
	end

	local loginRow
	loginRow, loginLabel = row(list, nextOrder(), "")
	loginLabel.AutoLocalize = false -- streak day numbers
	loginLabel.Size = UDim2.new(1, -(LAYOUT.buttonWidthPx + Theme.sizes.gapPx), 1, 0)
	claimButton = HubMenu.button(loginRow, "Claim", Style.colors.primary, LAYOUT.buttonWidthPx)
	placeRight(claimButton, 1)
	claimButton.Activated:Connect(function()
		Remotes.get("Claim"):FireServer({ what = "login" })
	end)

	notesLabel = HubMenu.label(list, "")
	notesLabel.AutoLocalize = false -- server update notes
	notesLabel.LayoutOrder = nextOrder()

	local codeRow = row(list, nextOrder(), "")
	codeBox = Instance.new("TextBox")
	codeBox.Size = UDim2.new(1, -(LAYOUT.buttonWidthPx + Theme.sizes.gapPx), 1, 0)
	codeBox.BackgroundColor3 = Style.colors.track
	codeBox.BorderSizePixel = 0
	Style.text(codeBox, "body")
	Style.corner(codeBox)
	Style.stroke(codeBox)
	codeBox.PlaceholderColor3 = Style.colors.mutedText
	codeBox.PlaceholderText = "Enter a code"
	codeBox.Text = ""
	codeBox.ClearTextOnFocus = false
	codeBox.Parent = codeRow
	local redeemButton = HubMenu.button(codeRow, "Redeem", Style.colors.primary, LAYOUT.buttonWidthPx)
	placeRight(redeemButton, 1)
	redeemButton.Activated:Connect(redeem)

	codeStatus = HubMenu.label(list, "", Style.colors.coins)
	codeStatus.AutoLocalize = false -- gem count on redeem
	codeStatus.LayoutOrder = nextOrder()
	HubMenu.label(list, "Settings", Style.colors.text, Theme.fonts.title).LayoutOrder = nextOrder()

	for _, spec in ROWS do
		local text, controls = spec[1], spec[2]
		local frame, label = row(list, nextOrder(), text)
		label.Size = UDim2.new(1, -#controls * (LAYOUT.buttonWidthPx + Theme.sizes.gapPx), 1, 0)
		for index, control in controls do
			local key, values, format = control[1], control[2], control[3]
			local button = HubMenu.button(frame, "", Style.colors.secondary, LAYOUT.buttonWidthPx)
			button.AutoLocalize = false -- shows the current value (volume percent)
			placeRight(button, #controls - index + 1)
			button.Activated:Connect(function()
				local settings = ClientState.get().Settings
				if settings then
					-- The server validates and echoes Settings back; the button shows only that.
					Remotes.get("UpdateSetting"):FireServer(key, nextValue(values, settings[key]))
				end
			end)
			table.insert(settingButtons, { key = key, text = format, button = button })
		end
	end
end

function MorePanel.selfTest()
	assert(nextValue(AUTO, "auto") == true and nextValue(AUTO, false) == "auto", "MorePanel: auto cycle")
	assert(nextValue(VOLUMES, 0.5) == 0.6 and nextValue(VOLUMES, 1) == 0, "MorePanel: volume cycle")
end

function MorePanel.start(_state)
	if RunService:IsStudio() then
		MorePanel.selfTest()
	end
	build()
	-- Deferred so More registers after the other panels and sits last in the menu row.
	task.defer(function()
		HubMenu.register("More", "More", function()
			window.open()
			codeStatus.Text = ""
			refresh()
			local state = ClientState.get()
			if notesUnread(state) then
				Remotes.get("UpdateSetting"):FireServer("notesSeen", state.notes.version)
			end
		end)
		refresh()
	end)
	ClientState.Changed:Connect(refresh)
end

return MorePanel
