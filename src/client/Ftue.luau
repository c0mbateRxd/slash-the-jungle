-- First-session prompts (FTUE steps 1-6) and the one-time jump and boss hints (GDD 06). Nothing here blocks input.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local Client = script.Parent
local ClientState = require(Client:WaitForChild("ClientState"))
local Hud = require(Client:WaitForChild("Hud"))
local Theme = require(Client:WaitForChild("Theme"))

local SPORE_WARN_FRAC = 0.5 -- same point where Hud turns the Spore bar yellow
local HUD_MAX_Y_SCALE = 0.4 -- HUD rule: stay in the top 40%
local PROMPT_Y = Theme.sizes.paddingPx * 2 + Theme.sizes.topBarHeightPx -- just under the top bar
local STUDS_PER_M = Economy.units.studs_per_m
local BOSS_HINT_X_M = Economy.zone_length_m - Economy.boss.leave_m
-- A wave's warning plus its run from spawn to the player.
local JUMP_HINT_S = Economy.hazards.thorn_warn_s
	+ Economy.hazards.thorn_spawn_ahead_m / Economy.hazards.thorn_speed_mps
local BOSS_HINT_S = Economy.boss.weak_cycle_s

local Ftue = {}

local gui, prompt, hint
local sentStep = 0
local seenHints = {}
local fading = false
local sporePulse = nil
local clientEvent

local function makeLabel(name, color)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.AutomaticSize = Enum.AutomaticSize.XY
	label.Size = UDim2.fromOffset(0, Theme.sizes.minTouchPx)
	label.BackgroundColor3 = Theme.colors.panel
	label.BackgroundTransparency = Theme.sizes.panelTransparency
	label.Font = Theme.fonts.title
	label.TextSize = Theme.sizes.titleTextPx
	label.TextColor3 = color
	label.Visible = false
	label.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, Theme.sizes.panelCornerPx)
	corner.Parent = label

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, Theme.sizes.paddingPx)
	pad.PaddingRight = UDim.new(0, Theme.sizes.paddingPx)
	pad.Parent = label
	return label
end

local function hasUpgrade(state)
	for _, level in state.Upgrades or {} do
		if level > 0 then
			return true
		end
	end
	return false
end

-- Highest step the player has reached. Later events imply the earlier steps.
local function reachedStep(upgraded, banked, affordable, sporeLow, hasCut)
	return if upgraded
		then 6
		elseif banked then 5
		elseif affordable then 4
		elseif sporeLow then 3
		elseif hasCut then 2
		else 1
end

-- The server only accepts the next step, so send every one in order.
local function advance(target)
	while sentStep < target do
		sentStep += 1
		clientEvent:FireServer("ftue_step", sentStep)
	end
end

local function setSporePulse(on)
	if on == (sporePulse ~= nil) then
		return
	end
	if not on then
		sporePulse.tween:Cancel()
		sporePulse.stroke.Color = Theme.colors.stroke
		sporePulse = nil
		return
	end
	local hud = gui.Parent:FindFirstChild("Hud")
	local track = hud and hud:FindFirstChild("SporeTrack", true)
	local stroke = track and track:FindFirstChildOfClass("UIStroke")
	if stroke then
		local info = TweenInfo.new(Theme.world.zoneTweenS, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
		local tween = TweenService:Create(stroke, info, { Color = Theme.colors.sporeWarn })
		tween:Play()
		sporePulse = { stroke = stroke, tween = tween }
	end
end

local function showPrompt(text, anchor, position)
	fading = false
	prompt.TextTransparency = 0
	prompt.BackgroundTransparency = Theme.sizes.panelTransparency
	prompt.Text = text
	prompt.AnchorPoint = anchor
	prompt.Position = position
	prompt.Visible = true
end

-- Arrow beside the cheapest affordable card, or beside the Upgrades button if the panel is closed.
local function pointAtCard(card)
	local hud = gui.Parent:FindFirstChild("Hud")
	local panel = hud and hud:FindFirstChild("UpgradesPanel")
	local target = panel and panel.Visible and panel:FindFirstChild("Card_" .. card, true)
	target = target or (hud and hud:FindFirstChild("UpgradesToggle"))
	if not target or not target.Visible then
		prompt.Visible = false
		return
	end
	local at = target.AbsolutePosition - gui.AbsolutePosition
	local maxY = gui.AbsoluteSize.Y * HUD_MAX_Y_SCALE - Theme.sizes.minTouchPx / 2
	showPrompt(
		"Buy this →",
		Vector2.new(1, 0.5),
		UDim2.fromOffset(at.X - Theme.sizes.gapPx, math.min(at.Y + target.AbsoluteSize.Y / 2, maxY))
	)
end

local function fadePrompt()
	if fading or not prompt.Visible then
		return
	end
	fading = true
	local tween = TweenService:Create(
		prompt,
		TweenInfo.new(Theme.world.zoneTweenS),
		{ TextTransparency = 1, BackgroundTransparency = 1 }
	)
	tween.Completed:Once(function()
		if fading then
			prompt.Visible = false
		end
	end)
	tween:Play()
end

local function showHint(name, text, seconds)
	if seenHints[name] then
		return
	end
	seenHints[name] = true
	clientEvent:FireServer("hint", name)
	hint.Text = text
	hint.Visible = true
	task.delay(seconds, function()
		if hint.Text == text then
			hint.Visible = false
		end
	end)
end

local function refresh()
	local state = ClientState.get()
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local x = if root then root.Position.X / STUDS_PER_M else 0
	local inLane = x > 0

	if x >= BOSS_HINT_X_M and (state.ZoneCleared or 0) == 0 then
		showHint("boss", "Jump, then jump again to slam", BOSS_HINT_S)
	end

	local upgraded = hasUpgrade(state)
	if upgraded then
		advance(6)
		setSporePulse(false)
		fadePrompt()
		return
	end

	local coins = state.Coins or 0
	local bag = state.bag or 0
	local banked = state.FirstBankDone == true
	local lungs = state.Upgrades and state.Upgrades.lungs or 0
	local mult = if state.Passes and state.Passes.deep_lungs then Economy.passes.deep_lungs.spore_mult else 1
	local sporeLow = inLane and (state.spore or math.huge) <= Formulas.sporeCap(lungs, mult) * SPORE_WARN_FRAC
	-- The bag counts in the lane: it is what the player can spend after walking back.
	local best = Hud.sortCards({ Coins = coins + bag, Upgrades = state.Upgrades })[1]

	advance(reachedStep(false, banked, best.affordable, sporeLow, bag > 0))
	setSporePulse(sporeLow and not banked)

	local left = UDim2.fromOffset(Theme.sizes.paddingPx, PROMPT_Y) -- the thumbstick side
	if sporeLow and not banked then
		showPrompt("← Walk back to bank!", Vector2.zero, left)
	elseif inLane and best.affordable then
		showPrompt("← Upgrade ready at the hub", Vector2.zero, left)
	elseif not inLane and banked and best.affordable then
		pointAtCard(best.card)
	elseif not banked and bag == 0 then
		showPrompt("→ Hold to cut", Vector2.zero, left)
	else
		prompt.Visible = false
	end
end

function Ftue.start()
	if gui then
		return
	end
	local state = ClientState.get()
	sentStep = state.FtueStep or 0
	for name, seen in state.Hints or {} do
		seenHints[name] = seen
	end
	clientEvent = Remotes.get("ClientEvent")

	gui = Instance.new("ScreenGui")
	gui.Name = "Ftue"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.DisplayOrder = 1 -- above the Hud panel it points at
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	prompt = makeLabel("Prompt", Theme.colors.text)
	hint = makeLabel("Hint", Theme.colors.sporeWarn)
	hint.AnchorPoint = Vector2.new(0.5, 0)
	hint.Position = UDim2.new(0.5, 0, 0, PROMPT_Y)

	Remotes.get("Hazard").OnClientEvent:Connect(function(payload)
		if type(payload) == "table" and payload.kind == "thorn_wave" then
			showHint("jump", "↑ JUMP!", JUMP_HINT_S)
		end
	end)

	-- Position (lane or hub, boss distance) has no State patch, so poll.
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed >= Theme.world.zonePollS then
			elapsed = 0
			refresh()
		end
	end)
end

function Ftue.selfTest()
	assert(reachedStep(false, false, false, false, false) == 1, "Ftue.selfTest: spawn")
	assert(reachedStep(false, false, false, false, true) == 2, "Ftue.selfTest: first cut")
	assert(reachedStep(false, true, false, false, false) == 5, "Ftue.selfTest: bank implies earlier steps")
	assert(reachedStep(true, false, false, false, false) == 6, "Ftue.selfTest: upgrade is the last step")
end

return Ftue
