-- Summon reveal ceremony (style contract 3-5): anticipation, tension, flash and burst, card. One overlay, built once.
-- Honest escalation: every beat is coloured and timed by the ROLLED rarity only.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Heroes = require(Shared:WaitForChild("Config"):WaitForChild("Heroes"))
local Strings = require(Shared:WaitForChild("Config"):WaitForChild("Strings"))

local Client = script.Parent.Parent
local Audio = require(Client:WaitForChild("Audio"))
local Fx = require(Client:WaitForChild("Fx"))
local Style = require(Client:WaitForChild("Style"))
local Theme = require(Client:WaitForChild("Theme"))
local HubMenu = require(script.Parent:WaitForChild("HubMenu"))
local IndexPanel = require(script.Parent:WaitForChild("IndexPanel"))
local SummonStage = require(script.Parent:WaitForChild("SummonStage"))

local revealViews = IndexPanel.newViews() -- hero ViewportFrames, built once per hero and reused

-- Beat lengths in seconds, indexed by rarity (Rare..Secret). Style contract 5.
local TENSION_S = { 0.25, 0.5, 0.8, 1.0, 1.2 }
local VFX = Theme.summonFx
local SECRET_COLOR = Color3.fromHex("#E9F6FF")
local EPIC, LEGENDARY, MYTHIC, SECRET = 2, 3, 4, 5

local L = {
	anticipationS = 0.35,
	dimTransparency = 0.35,
	hitStopS = 0.08,
	flashFadeS = 0.2,
	secretFlashFadeS = 0.5,
	burstS = 0.4,
	ringS = 0.5,
	ringDelayS = 0.12,
	ringMaxPx = 520,
	ringSmallPx = 260,
	ringStrokePx = 6,
	orbPx = 80,
	orbStrokePx = 8,
	orbPulse = 1.2,
	orbPulseS = 0.15,
	pillarWidthPx = 90,
	rayCount = 6,
	rayWidthPx = 14,
	rayLengthPx = 640,
	raySpinS = 12,
	cardW = 0.4,
	cardH = 0.78,
	cardAspect = 0.8,
	cardTint = 0.35,
	popFromScale = 0.6,
	popS = 0.25,
	bounceS = 0.5,
	flipS = 0.2,
	flipStepS = 0.06,
	gridW = 0.96,
	gridH = 0.7,
	gridY = 0.4,
	actionWPx = 170,
	actionGapPx = 8,
	actionZ = 9,
	gridCols = 5,
	gridCellW = 0.19,
	gridCellH = 0.46,
	gridPad = 0.01,
	artTop = 0.04,
	artH = 0.6,
	nameTop = 0.66,
	nameH = 0.14,
	infoTop = 0.8,
	infoH = 0.16,
	hintPx = 40,
}

local SummonReveal = {}

local gui, dim, orb, orbScale, ringA, ringB, pillar, rays, flash, holder, hint, catcher
local taps = 0
local action = nil -- "equip" | "again" when a results-grid button was pressed
local actionRow
local spin, pulse = nil, nil
local starLabel, vignette
local sparkles = {} -- pooled Shiny twinkles: { label, tween }
local sparkleCursor = 0

local function rarityColor(rarity)
	local row = Economy.odds[rarity]
	return row and Theme.colors.rarity[row[1]] or SECRET_COLOR
end

local function solid(parent, name, z)
	local f = Instance.new("Frame")
	f.Name = name
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.BorderSizePixel = 0
	f.ZIndex = z
	f.Visible = false
	f.Parent = parent
	return f
end

local function circle(parent, name, z)
	local f = solid(parent, name, z)
	f.BackgroundTransparency = 1
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = f
	return f, Style.stroke(f, Style.colors.text, L.ringStrokePx)
end

local function build()
	gui = HubMenu.screenGui("SummonReveal", 3)
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.Enabled = false

	dim = solid(gui, "Dim", 1)
	dim.Size = UDim2.fromScale(1, 1)
	dim.BackgroundColor3 = Color3.new()
	dim.Visible = true

	pillar = solid(gui, "Pillar", 2)
	pillar.Size = UDim2.new(0, L.pillarWidthPx, 1, 0)
	local pillarGradient = Instance.new("UIGradient")
	pillarGradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	pillarGradient.Parent = pillar

	rays = solid(gui, "Rays", 2)
	rays.Size = UDim2.fromOffset(0, 0)
	rays.BackgroundTransparency = 1
	for i = 1, L.rayCount do
		local ray = Instance.new("Frame")
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Size = UDim2.fromOffset(L.rayWidthPx, L.rayLengthPx)
		ray.Rotation = (i - 1) * 180 / L.rayCount
		ray.BorderSizePixel = 0
		ray.BackgroundColor3 = Color3.new(1, 1, 1)
		ray.Parent = rays
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = 90
		gradient.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.3),
			NumberSequenceKeypoint.new(1, 1),
		})
		gradient.Parent = ray
	end

	orb = solid(gui, "Orb", 3)
	orb.Size = UDim2.fromOffset(L.orbPx, L.orbPx)
	local orbCorner = Instance.new("UICorner")
	orbCorner.CornerRadius = UDim.new(0.5, 0)
	orbCorner.Parent = orb
	local orbStroke = Style.stroke(orb, Color3.new(1, 1, 1), L.orbStrokePx)
	orbStroke.Transparency = 0.5
	orbScale = Instance.new("UIScale")
	orbScale.Parent = orb

	ringA = circle(gui, "RingA", 4)
	ringB = circle(gui, "RingB", 4)

	holder = Instance.new("Frame")
	holder.Name = "Holder"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.ZIndex = 5
	holder.Parent = gui

	flash = solid(gui, "Flash", 6)
	flash.Size = UDim2.fromScale(1, 1)
	flash.BackgroundColor3 = Color3.new(1, 1, 1)

	vignette = SummonStage.vignette(gui, 2)
	starLabel = Instance.new("TextLabel")
	starLabel.Name = "Stars"
	starLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	starLabel.Position = UDim2.fromScale(0.5, VFX.revealStarsY)
	starLabel.Size = UDim2.new(1, 0, 0, VFX.starPx + Theme.sizes.paddingPx)
	starLabel.BackgroundTransparency = 1
	starLabel.Font = Theme.fonts.title
	starLabel.TextSize = VFX.starPx
	starLabel.TextColor3 = VFX.starColor
	starLabel.TextStrokeTransparency = 0
	starLabel.AutoLocalize = false
	starLabel.ZIndex = 4
	starLabel.Visible = false
	starLabel.Parent = gui

	for i = 1, VFX.sparklePool do
		local s = Instance.new("TextLabel")
		s.AnchorPoint = Vector2.new(0.5, 0.5)
		s.Size = UDim2.fromOffset(VFX.sparklePx, VFX.sparklePx)
		s.BackgroundTransparency = 1
		s.Text = "✦"
		s.TextSize = VFX.sparklePx
		s.TextColor3 = Color3.fromHex(VFX.shimmerColors[(i - 1) % #VFX.shimmerColors + 1])
		s.AutoLocalize = false
		s.ZIndex = 3
		-- three speeds, so neighbours drift out of step
		local info = TweenInfo.new(VFX.twinkleS * (1 + (i % 3) * 0.35), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
		sparkles[i] = { label = s, tween = TweenService:Create(s, info, { TextTransparency = 1, Rotation = 90 }) }
	end

	hint = Instance.new("TextLabel")
	hint.Name = "Hint"
	hint.AnchorPoint = Vector2.new(0.5, 1)
	hint.Position = UDim2.fromScale(0.5, 1)
	hint.Size = UDim2.new(1, 0, 0, L.hintPx)
	hint.BackgroundTransparency = 1
	hint.Text = "Tap to continue"
	hint.ZIndex = 7
	hint.Visible = false
	Style.text(hint, "muted")
	hint.Parent = gui

	actionRow = Instance.new("Frame")
	actionRow.Name = "Actions"
	actionRow.AnchorPoint = Vector2.new(0.5, 1)
	actionRow.Position = UDim2.new(0.5, 0, 1, -(L.hintPx + L.actionGapPx))
	actionRow.Size = UDim2.fromOffset(2 * L.actionWPx + L.actionGapPx, Theme.sizes.minTouchPx)
	actionRow.BackgroundTransparency = 1
	actionRow.ZIndex = L.actionZ
	actionRow.Visible = false
	actionRow.Parent = gui
	for i, spec in { { "Equip Best", "equip" }, { "Summon Again", "again" } } do
		local button = HubMenu.button(actionRow, spec[1], Style.colors.primary, L.actionWPx, Theme.sizes.minTouchPx)
		button.Position = UDim2.fromOffset((i - 1) * (L.actionWPx + L.actionGapPx), 0)
		button.ZIndex = L.actionZ
		button.Activated:Connect(function()
			action = spec[2]
			taps += 1
		end)
	end

	catcher = Instance.new("TextButton")
	catcher.Name = "Catcher"
	catcher.BackgroundTransparency = 1
	catcher.Text = ""
	catcher.Size = UDim2.fromScale(1, 1)
	catcher.ZIndex = 8
	catcher.Parent = gui
	catcher.Activated:Connect(function()
		taps += 1
	end)
end

local function tween(object, seconds, goal, style, direction)
	local t = TweenService:Create(object, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), goal)
	t:Play()
	return t
end

-- Waits up to seconds; returns true when the player tapped (skip) first.
local function pause(seconds, base)
	local elapsed = 0
	while elapsed < seconds and taps == base do
		elapsed += task.wait()
	end
	return taps ~= base
end

local function resetEffects()
	if spin then
		spin:Cancel()
		spin = nil
	end
	if pulse then
		pulse:Cancel()
		pulse = nil
	end
	for _, f in { orb, ringA, ringB, pillar, rays, flash } do
		f.Visible = false
	end
	dim.BackgroundTransparency = 1
	actionRow.Visible = false
	starLabel.Visible = false
	vignette()
end

local function clearCards()
	for _, s in sparkles do
		s.tween:Cancel()
		s.label.Parent = nil -- pooled: survives the card
	end
	IndexPanel.releaseViews(revealViews) -- detach the pooled hero views before destroying the cards
	for _, child in holder:GetChildren() do
		child:Destroy()
	end
end

local function ring(f, color, maxPx, delayS)
	task.delay(delayS, function()
		local stroke = f:FindFirstChildOfClass("UIStroke")
		stroke.Color = color
		stroke.Transparency = 0
		f.Size = UDim2.fromOffset(L.orbPx, L.orbPx)
		f.Visible = true
		tween(f, L.ringS, { Size = UDim2.fromOffset(maxPx, maxPx) })
		local fade = tween(stroke, L.ringS, { Transparency = 1 })
		fade.Completed:Wait()
		f.Visible = false
	end)
end

local function burst(rarity, color, motion)
	orb.Visible = false
	if pulse then
		pulse:Cancel()
		pulse = nil
	end
	if rarity >= EPIC and motion then
		flash.BackgroundTransparency = 0
		flash.Visible = true
		task.wait(L.hitStopS)
		tween(flash, if rarity >= SECRET then L.secretFlashFadeS else L.flashFadeS, { BackgroundTransparency = 1 })
	end
	SummonStage.cue(rarity)
	ring(ringA, color, if rarity >= EPIC then L.ringMaxPx else L.ringSmallPx, 0)
	if rarity >= MYTHIC then
		ring(ringB, color, L.ringMaxPx, L.ringDelayS)
		Fx.impact("crit")
	end
	if rarity >= EPIC then
		pillar.BackgroundColor3 = color
		pillar.BackgroundTransparency = 0
		pillar.Visible = true
		tween(pillar, L.burstS, { BackgroundTransparency = 1 })
	end
	if rarity >= LEGENDARY then
		for _, ray in rays:GetChildren() do
			ray.BackgroundColor3 = color
		end
		rays.Visible = true
		spin = TweenService:Create(rays, TweenInfo.new(L.raySpinS, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1), { Rotation = 360 })
		spin:Play()
	end
end

-- Legendary+: the 3D stage replaces the UI burst. The overlay hides under the flash and returns for the card.
local function playStage(result)
	if pulse then
		pulse:Cancel()
		pulse = nil
	end
	local finished = false
	SummonStage.play(result, function()
		finished = true
	end, function()
		resetEffects()
		gui.Enabled = false
	end)
	local base = taps
	while not finished do
		task.wait()
		if taps ~= base then
			base = taps
			SummonStage.skip()
		end
	end
	gui.Enabled = true
	dim.BackgroundTransparency = L.dimTransparency
end

-- Beats 1-3. A tap anywhere ends it early; the caller then shows the card.
local function ceremony(result)
	local rarity = result.rarity
	local color = rarityColor(rarity)
	local base = taps
	resetEffects()
	tween(dim, L.anticipationS, { BackgroundTransparency = L.dimTransparency })
	orb.BackgroundColor3 = color
	orbScale.Scale = 0
	orb.Visible = true
	tween(orbScale, L.anticipationS, { Scale = 1 }, Enum.EasingStyle.Back)
	Audio.play("summon_charge", VFX.pitchStep[rarity])
	vignette(color, rarity)
	if not pause(L.anticipationS, base) then
		pulse = TweenService:Create(orbScale, TweenInfo.new(L.orbPulseS, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, -1, true), { Scale = L.orbPulse })
		pulse:Play()
		-- stars light one by one up to the rolled rarity, then everything implodes into the orb
		local motion = not GuiService.ReducedMotionEnabled
		local implodeS = if motion then VFX.implodeS[rarity] else 0
		local skipped = false
		starLabel.Visible = true
		for i = 1, rarity do
			starLabel.Text = string.rep("★", i)
			skipped = pause((TENSION_S[rarity] - implodeS) / rarity, base)
			if skipped then
				break
			end
		end
		if not skipped and motion then
			pulse:Cancel()
			local stroke = ringA:FindFirstChildOfClass("UIStroke")
			stroke.Color, stroke.Transparency = color, 0
			ringA.Size = UDim2.fromOffset(L.ringMaxPx, L.ringMaxPx)
			ringA.Visible = true
			tween(ringA, implodeS, { Size = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			tween(orbScale, implodeS, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
			skipped = pause(implodeS, base)
			ringA.Visible = false
		end
		starLabel.Visible = false
		if not skipped then
			if rarity >= LEGENDARY and not GuiService.ReducedMotionEnabled then
				playStage(result)
			else
				burst(rarity, color, not GuiService.ReducedMotionEnabled)
				pause(L.burstS, base)
			end
		end
	end
	orb.Visible = false
	ringA.Visible = false
	ringB.Visible = false
	if pulse then
		pulse:Cancel()
		pulse = nil
	end
end

local function label(parent, text, top, height, color, font)
	local l = Instance.new("TextLabel")
	l.AutoLocalize = false -- hero names, stars and gem counts (both callers)
	l.BackgroundTransparency = 1
	l.Position = UDim2.fromScale(0.04, top)
	l.Size = UDim2.fromScale(0.92, height)
	l.TextWrapped = true
	l.Text = text
	Style.text(l, "body")
	l.TextColor3 = color
	l.Font = font
	l.Parent = parent
	return l
end

local function addArt(card, result)
	local art = Instance.new("Frame")
	art.BackgroundTransparency = 1
	art.Position = UDim2.fromScale(0.04, L.artTop)
	art.Size = UDim2.fromScale(0.92, L.artH)
	art.Parent = card
	local view = IndexPanel.heroView(art, result.heroId, false, revealViews)
	view.Position = UDim2.fromScale(0, 0)
	view.Size = UDim2.fromScale(1, 1)
end

-- Shiny: a rainbow rim turning round the card, twinkles over it and a SHINY badge.
local function shimmer(card)
	local motion = not GuiService.ReducedMotionEnabled
	local keys = {}
	for i, hex in VFX.shimmerColors do
		keys[i] = ColorSequenceKeypoint.new((i - 1) / (#VFX.shimmerColors - 1), Color3.fromHex(hex))
	end
	for _, stroke in card:GetChildren() do -- Style.card adds one stroke, buildCard another
		if stroke:IsA("UIStroke") then
			stroke.Color = Color3.new(1, 1, 1)
			local rim = Instance.new("UIGradient")
			rim.Color = ColorSequence.new(keys)
			rim.Parent = stroke
			if motion then
				local info = TweenInfo.new(VFX.rimSpinS, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1)
				TweenService:Create(rim, info, { Rotation = 360 }):Play()
			end
		end
	end
	for _ = 1, VFX.sparklesPerCard do
		sparkleCursor = sparkleCursor % #sparkles + 1
		local s = sparkles[sparkleCursor]
		s.label.Position = UDim2.fromScale(0.1 + math.random() * 0.8, 0.08 + math.random() * 0.8)
		s.label.TextTransparency, s.label.Rotation = 0, 0
		s.label.Parent = card
		if motion then
			s.tween:Play()
		end
	end
	local badge = label(card, "✦ " .. Strings.shiny:upper() .. " ✦", L.artTop, L.nameH, VFX.starColor, Theme.fonts.title)
	badge.TextStrokeTransparency = 0
	badge.ZIndex = 4
end

local function chime(results)
	for _, result in results do
		if result.shiny then
			Audio.play("shiny", VFX.chimeStep)
			return
		end
	end
end

-- A rarity-stroked card with art, hero name, rarity + stars and the NEW / +1 ★ tag.
local function buildCard(parent, result)
	local hero = Heroes[result.heroId]
	if not hero or not Economy.odds[result.rarity] then
		return nil
	end
	local color = rarityColor(result.rarity)
	local card = Instance.new("Frame")
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.Size = UDim2.fromScale(1, 1)
	card.ClipsDescendants = true
	card.Parent = parent
	Style.card(card)
	Style.stroke(card, color)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new(Style.colors.card:Lerp(color, L.cardTint), Style.colors.card)
	gradient.Parent = card

	local tag = if result.starUp
		then "+1 ★"
		elseif (result.overflowGems or 0) > 0 then ("+%d %s"):format(result.overflowGems, Strings.gems)
		else "NEW"
	addArt(card, result)
	label(card, if result.shiny then Strings.hero_shiny:format(hero.name, Strings.shiny) else hero.name, L.nameTop, L.nameH, Style.colors.text, Theme.fonts.title)
	label(
		card,
		("%s %s · %s"):format(Strings.rarities[result.rarity], string.rep("★", result.rarity), tag),
		L.infoTop,
		L.infoH,
		color,
		Theme.fonts.body
	)
	if result.shiny then
		shimmer(card)
	end
	return card
end

-- popS: length of the card's pop-in; nil shows it at once.
local function showSingle(result, popS, style)
	clearCards()
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromScale(L.cardW, L.cardH)
	frame.BackgroundTransparency = 1
	frame.Parent = holder
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = L.cardAspect
	aspect.Parent = frame
	local card = buildCard(frame, result)
	chime({ result })
	if card and popS then
		local scale = Instance.new("UIScale")
		scale.Scale = L.popFromScale
		scale.Parent = card
		tween(scale, popS, { Scale = 1 }, style)
	end
end

-- holdS: Auto-Summon closes the result by itself after this long.
local function waitTap(holdS)
	hint.Text = if holdS then "Tap to stop Auto-Summon" else "Tap to continue"
	hint.Visible = true
	local base, elapsed = taps, 0
	while taps == base and not (holdS and elapsed >= holdS) do
		elapsed += task.wait()
	end
	hint.Visible = false
end

-- Plays one hero: the ceremony then its card, or below skipBelow just a short card pop with the rarity's sound.
-- Returns after a tap (or holdS).
local function spotlight(result, full, skipAll, holdS)
	clearCards()
	if full then
		ceremony(result)
		showSingle(result, L.bounceS, Enum.EasingStyle.Elastic)
	else
		dim.BackgroundTransparency = L.dimTransparency
		SummonStage.cue(result.rarity)
		showSingle(result, if skipAll then nil else L.popS, Enum.EasingStyle.Back)
	end
	waitTap(holdS)
	resetEffects()
end

local function showGrid(results, animate)
	clearCards()
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromScale(L.gridW, L.gridH)
	frame.Position = UDim2.fromScale(0.5, L.gridY)
	frame.BackgroundTransparency = 1
	frame.Parent = holder
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromScale(L.gridCellW, L.gridCellH)
	grid.CellPadding = UDim2.fromScale(L.gridPad, L.gridPad)
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	grid.VerticalAlignment = Enum.VerticalAlignment.Center
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = frame

	chime(results)
	local base = taps
	local skipped = not animate
	for i, result in results do
		local cell = Instance.new("Frame")
		cell.BackgroundTransparency = 1
		cell.LayoutOrder = i
		cell.Parent = frame
		local card = buildCard(cell, result)
		if card and not skipped then
			card.Size = UDim2.fromScale(0, 1)
			tween(card, L.flipS, { Size = UDim2.fromScale(1, 1) }, Enum.EasingStyle.Back)
			skipped = pause(L.flipStepS, base)
		end
	end
end

-- results: SummonResult list. skipAll: Skip Animations pass or reduced motion. skipBelow: lowest rarity that gets a ceremony.
-- autoHoldS: set while Auto-Summon runs; nothing waits for a tap.
-- Yields until the player has seen everything. Returns "equip" or "again" when a results-grid button ended it,
-- "stop" when the player tapped during Auto-Summon, else nil.
function SummonReveal.play(results, skipAll, skipBelow, autoHoldS)
	if not gui then
		build()
	end
	gui.Enabled = true
	resetEffects()
	local startTaps = taps
	if #results == 1 then
		spotlight(results[1], not skipAll and results[1].rarity >= skipBelow, skipAll, autoHoldS)
	else
		-- One ceremony for the best pull, then the grid with its staggered flip-in.
		local best = results[1]
		for _, result in results do
			if result.rarity > best.rarity then
				best = result
			end
		end
		if not skipAll and best.rarity >= math.max(EPIC, skipBelow) then
			clearCards()
			ceremony(best)
		else
			SummonStage.cue(best.rarity)
		end
		dim.BackgroundTransparency = L.dimTransparency
		showGrid(results, not skipAll)
		actionRow.Visible = autoHoldS == nil
		waitTap(autoHoldS)
	end
	resetEffects()
	clearCards()
	gui.Enabled = false
	local pressed = action
	action = nil
	if autoHoldS and taps ~= startTaps then
		return "stop"
	end
	return pressed
end

function SummonReveal.selfTest()
	assert(#TENSION_S == #Economy.odds, "SummonReveal: one beat length per rarity")
	for i = 1, #TENSION_S do
		assert(VFX.implodeS[i] < TENSION_S[i], "SummonReveal: the implosion fits inside the tension beat")
	end
	for i = 2, #TENSION_S do
		assert(TENSION_S[i] > TENSION_S[i - 1], "SummonReveal: tension grows with rarity")
	end
	assert(rarityColor(SECRET) == SECRET_COLOR and rarityColor(1) == Theme.colors.rarity.Rare, "SummonReveal: rarity colours")
end

function SummonReveal.start(_state)
	if RunService:IsStudio() then
		SummonReveal.selfTest()
	end
end

return SummonReveal
