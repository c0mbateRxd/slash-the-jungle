-- Client combat juice (GDD 17): pooled cut particles, flying coins, damage numbers, hit-stop, shake requests,
-- plus HUD effects (bank payout, upgrade sparkle, low-Spore vignette) read from ClientState.
-- Visual only. Every call is a no-op until Fx.start.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared.Config.Economy)
local Format = require(Shared.Format)
local Formulas = require(Shared.Formulas)
local Strings = require(Shared.Config.Strings)
local Sounds = require(Shared.Config.Sounds)
local Remotes = require(Shared.Remotes)
local Audio = require(script.Parent.Audio)
local Camera = require(script.Parent.Camera)
local CombatFx = require(script.Parent.Features.CombatFx)
local ClientState = require(script.Parent.ClientState)
local Pools = require(script.Parent.Pools)
local Theme = require(script.Parent.Theme)

local fx = Theme.fx

local Fx = {}

local state = nil
local folder = nil
local emitters = table.create(fx.maxEmitters)
local emitterCursor = 0
local colorCache = {}
local coinPool = nil
local sparklePool = nil
local numberPool = nil
local activeCoins = {}
local activeSparkles = {}
local activeNumbers = {}
local screen = nil -- full-screen root; offsets inside it are viewport pixels
local vignette = {}
local coinTokens = fx.coinsPerS
local batchPos = nil
local rng = Random.new()
local bossFlash = nil
local bossFlashAge = math.huge
local bossHitPending = false
local lastBurstPos = nil -- the Slam has no position of its own: it lands where the last burst did
local lastBurstColor = nil
local lastCoins = 0
local lastBag = 0
local lastLevels = {}
local predicted = {} -- column -> { count, at }: predicted hits the server has not confirmed yet
local lastColumn, lastColumnPos = nil, nil
local usedWeakWindow = nil -- weakStartUtc + window number already celebrated
local rollFrom, rollTo, rollAge = 0, 0, nil
local punches = {} -- card frame -> { scale, age }
local pendingBuys = {} -- card keys bought this patch; burst once the HUD has re-sorted
local hudCache = { amberLabel = nil, upgradesPanel = nil }

local function setting(name)
	local settings = state and state.Settings
	return settings and settings[name]
end

local function motionAllowed(shakeSetting, reducedMotion)
	return shakeSetting ~= false and not reducedMotion
end

local function damageTextPx(bladeL, critTier)
	local scale = 1 + math.min(fx.dmgBladeScaleMax, fx.dmgBladeScale * bladeL)
	local crit = if critTier > 0 then fx.critDmgScale + fx.critTierSizeStep * (math.min(critTier, 3) - 1) else 1
	return math.floor(fx.dmgTextPx * scale * crit + 0.5)
end

local function popPeak(critTier)
	return if critTier > 0 then fx.critPopPeak + fx.critTierPopStep * (math.min(critTier, 3) - 1) else fx.dmgPopPeak
end

local function predictHit(list, column, now)
	local p = list[column]
	if not p or now - p.at > fx.echoPredictS then
		p = { count = 0, at = now }
		list[column] = p
	end
	p.count += 1
	p.at = now
end

-- True when this server hit was already shown at prediction time.
local function takePredicted(list, column, now)
	local p = list[column]
	if not p or p.count <= 0 or now - p.at > fx.echoPredictS then
		return false
	end
	p.count -= 1
	return true
end

-- Overkill carry: a later column in the same push, after a kill, taking a different damage at the same crit tier.
-- shortcut: the delta carries no carry flag, so an extra hit right after a kill can also read as a cleave.
local function isCleave(prev, delta)
	return prev ~= nil
		and prev.hpFraction == 0
		and prev.index > 0
		and delta.index > prev.index
		and delta.critTier == prev.critTier
		and delta.dmg ~= prev.dmg
end

-- Mirrors the server's weak-point rule: the open window's number, or nil while closed.
local function weakWindow(weakStartUtc, now)
	if not weakStartUtc or weakStartUtc <= 0 or now < weakStartUtc then
		return nil
	end
	local since = now - weakStartUtc
	if since % Economy.boss.weak_cycle_s >= Economy.boss.weak_open_s then
		return nil
	end
	return since // Economy.boss.weak_cycle_s
end

local function critColor(tier)
	return fx.critTierColors[math.min(tier, #fx.critTierColors - 1) + 1]
end

local function findNumber(list, key)
	for i, n in list do
		if n.key == key then
			return i, n
		end
	end
	return nil, nil
end

-- Scale-overshoot: grows from dmgPopFrom to the peak, then settles at 1.
local function popScale(age, peak)
	if age < fx.dmgPopInS then
		return fx.dmgPopFrom + (peak - fx.dmgPopFrom) * (age / fx.dmgPopInS)
	end
	return peak + (1 - peak) * math.min(1, (age - fx.dmgPopInS) / fx.dmgPopOutS)
end

local function bezier(a, b, c, t)
	return a:Lerp(b, t):Lerp(b:Lerp(c, t), t)
end

-- How many separate coins a kill may spawn now; 0 means it joins the next merged coin.
local function coinsAllowed(tokens)
	return math.min(fx.orbsPerKill, math.floor(tokens))
end

local function createPart(name, size)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Size = size
	p.CFrame = Pools.PARK_CF
	p.Parent = folder
	return p
end

local function createEmitter()
	local part = createPart("CutBurst", fx.anchorSize)
	part.Transparency = 1
	local emitter = Instance.new("ParticleEmitter")
	emitter.Rate = 0
	emitter.Enabled = false -- burst-only: Emit() works while disabled, and idle pooled emitters stay off the budget
	emitter.Lifetime = fx.particleLifetime
	emitter.Speed = fx.particleSpeed
	emitter.SpreadAngle = fx.particleSpread
	emitter.Acceleration = fx.particleAccel
	emitter.Size = fx.particleSize
	emitter.Parent = part
	return { part = part, emitter = emitter }
end

local function createDot(name, size, color)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Size = UDim2.fromOffset(size, size)
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	frame.Visible = false
	frame.Parent = screen
	return frame
end

local function createCoin()
	local frame = createDot("Coin", fx.coinPx, Theme.colors.coins)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = frame
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = fx.coinStrokePx
	stroke.Color = Theme.colors.stroke
	stroke.Parent = frame
	return { frame = frame, from = Vector2.zero, age = 0, life = 0, side = 0, arc = 0 }
end

local function createSparkle()
	local frame = createDot("Sparkle", fx.sparklePx, Theme.colors.coins)
	frame.Rotation = fx.sparkleRotation
	return { frame = frame, from = Vector2.zero, offset = Vector2.zero, age = 0 }
end

local function parkDot(item)
	item.frame.Visible = false
end

local function createVignetteEdge(anchor, size, rotation)
	local frame = Instance.new("Frame")
	frame.Name = "SporeVignette"
	frame.AnchorPoint = anchor
	frame.Position = UDim2.fromScale(anchor.X, anchor.Y)
	frame.Size = size
	frame.BackgroundColor3 = Theme.colors.sporeDanger
	frame.BorderSizePixel = 0
	frame.Visible = false
	frame.Parent = screen
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = rotation -- opaque at the screen edge, clear toward the middle
	gradient.Transparency = NumberSequence.new(0, 1)
	gradient.Parent = frame
	return frame
end

local function createNumber()
	local part = createPart("DamageNumber", fx.anchorSize)
	part.Transparency = 1
	local gui = Instance.new("BillboardGui")
	gui.Size = fx.dmgGuiSize
	gui.MaxDistance = fx.dmgMaxDistanceStuds
	gui.AlwaysOnTop = true
	gui.Enabled = false
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.AutoLocalize = false -- damage numbers
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Theme.fonts.body
	label.TextStrokeColor3 = Theme.colors.stroke
	label.TextStrokeTransparency = 0
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = label
	return { part = part, gui = gui, label = label, scale = scale, pos = Vector3.zero, age = 0, tier = 0 }
end

local function parkNumber(item)
	item.gui.Enabled = false
	item.part.CFrame = Pools.PARK_CF
end

local function removeAt(list, i)
	list[i] = list[#list]
	list[#list] = nil
end

local function localRoot()
	local character = Players.LocalPlayer.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

local function toScreen(position)
	local point = Workspace.CurrentCamera:WorldToViewportPoint(position)
	return Vector2.new(point.X, point.Y)
end

local function guiCenter(object)
	return object.AbsolutePosition + object.AbsoluteSize / 2 - screen.AbsolutePosition
end

local function initHudCache()
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not playerGui then
		return
	end
	local hud = playerGui:FindFirstChild("Hud")
	if hud then
		hudCache.amberLabel = hud:FindFirstChild("TopBar") and hud.TopBar:FindFirstChild("AmberLabel")
		hudCache.upgradesPanel = hud:FindFirstChild("UpgradesPanel")
	end
end



local function spawnCoin(from, sizeScale, side, arc, delayS)
	local coin = coinPool.acquire()
	if not coin then
		return
	end
	coin.from = from
	coin.age = -delayS
	coin.life = rng:NextNumber(fx.coinFlightS.Min, fx.coinFlightS.Max)
	coin.side = side
	coin.arc = arc
	coin.frame.Size = UDim2.fromOffset(fx.coinPx * sizeScale, fx.coinPx * sizeScale)
	activeCoins[#activeCoins + 1] = coin
end

local function updateCoins(dt)
	coinTokens = math.min(fx.coinsPerS, coinTokens + fx.coinsPerS * dt)
	if batchPos and coinTokens >= 1 then
		coinTokens -= 1
		spawnCoin(toScreen(batchPos), fx.coinBatchScale, 0, fx.coinArcPx, 0)
		batchPos = nil
	end
	if #activeCoins == 0 then
		return
	end
	local label = hudCache.amberLabel
	local target = if label then guiCenter(label) else Vector2.new(screen.AbsoluteSize.X / 2, 0)
	for i = #activeCoins, 1, -1 do
		local coin = activeCoins[i]
		coin.age += dt
		if coin.age >= coin.life then
			Audio.play("coin_pickup")
			coinPool.release(coin)
			removeAt(activeCoins, i)
		elseif coin.age >= 0 then
			local t = coin.age / coin.life
			local mid = coin.from:Lerp(target, fx.coinArcControl) + Vector2.new(coin.side, -coin.arc)
			local p = bezier(coin.from, mid, target, t * t * (2 - t)) -- slow launch, fast arrival
			coin.frame.Position = UDim2.fromOffset(p.X, p.Y)
			coin.frame.Visible = true
		end
	end
end

local function updateNumbers(dt)
	for i = #activeNumbers, 1, -1 do
		local n = activeNumbers[i]
		n.age += dt
		if n.age >= fx.dmgLifeS then
			numberPool.release(n)
			removeAt(activeNumbers, i)
		else
			n.pos += Vector3.new(0, fx.dmgFloatStudsS * dt, 0)
			n.part.CFrame = CFrame.new(n.pos)
			n.scale.Scale = popScale(n.age, popPeak(n.tier))
			local fade = math.clamp((n.age - fx.dmgFadeStartS) / (fx.dmgLifeS - fx.dmgFadeStartS), 0, 1)
			n.label.TextTransparency = fade
			n.label.TextStrokeTransparency = fade
			if n.tier > 0 then
				n.label.TextColor3 = Theme.colors.text:Lerp(critColor(n.tier), math.min(1, n.age / fx.critFlashS))
			end
		end
	end
end

local function burstSparkles(center)
	for i = 1, fx.sparklesPerBuy do
		local sparkle = sparklePool.acquire()
		if not sparkle then
			return
		end
		local angle = i / fx.sparklesPerBuy * 2 * math.pi
		local distance = rng:NextNumber(fx.sparkleDistancePx.Min, fx.sparkleDistancePx.Max)
		sparkle.from = center
		sparkle.offset = Vector2.new(math.cos(angle), math.sin(angle)) * distance
		sparkle.age = 0
		sparkle.frame.Position = UDim2.fromOffset(center.X, center.Y)
		sparkle.frame.Visible = true
		activeSparkles[#activeSparkles + 1] = sparkle
	end
end

local function updateCards(dt)
	-- Process pending purchases: only clear keys that successfully fired.
	-- If the card or panel isn't ready yet, keep the key for next frame.
	local i = 1
	while i <= #pendingBuys do
		local key = pendingBuys[i]
		local panel = hudCache.upgradesPanel
		local card = panel and panel:FindFirstChild("CardsScroll") and panel.CardsScroll:FindFirstChild("Card_" .. key)
		if card and panel.Visible then
			local punch = punches[card]
			if not punch then
				local scale = Instance.new("UIScale") -- once per card, then reused
				scale.Parent = card
				punch = { scale = scale }
				punches[card] = punch
			end
			punch.age = 0
			burstSparkles(guiCenter(card))
			table.remove(pendingBuys, i)
		else
			i += 1
		end
	end

	for _, punch in punches do
		if punch.age then
			punch.age += dt
			local t = math.min(1, punch.age / fx.cardPunchS)
			-- dips, overshoots a little, settles
			punch.scale.Scale = 1 - fx.cardPunchScale * math.sin(t * 2 * math.pi) * (1 - t)
			if t >= 1 then
				punch.age = nil
			end
		end
	end

	for s = #activeSparkles, 1, -1 do
		local sparkle = activeSparkles[s]
		sparkle.age += dt
		local t = sparkle.age / fx.sparkleS
		if t >= 1 then
			sparklePool.release(sparkle)
			removeAt(activeSparkles, s)
		else
			local p = sparkle.from + sparkle.offset * (1 - (1 - t) * (1 - t))
			sparkle.frame.Position = UDim2.fromOffset(p.X, p.Y)
			sparkle.frame.BackgroundTransparency = t
		end
	end
end

local function updateRoll(dt)
	if not rollAge then
		return
	end
	rollAge += dt
	local t = math.min(1, rollAge / fx.bankRollS)
	local label = hudCache.amberLabel
	if label then
		-- Same text as the HUD writes; this overrides it until the roll ends.
		local shown = if t >= 1 then rollTo else math.floor(rollFrom + (rollTo - rollFrom) * (1 - (1 - t) ^ 3))
		label.Text = ("%s: %s"):format(Strings.coins, Format.short(shown))
	end
	if t >= 1 then
		rollAge = nil
	end
end

local function updateBossFlash(dt)
	if bossFlashAge == math.huge then
		return
	end
	bossFlashAge += dt
	if bossFlashAge >= fx.bossFlashS then
		bossFlashAge = math.huge
		bossFlash.CFrame = Pools.PARK_CF
	else
		bossFlash.Transparency = fx.bossFlashTransparency + (1 - fx.bossFlashTransparency) * (bossFlashAge / fx.bossFlashS)
	end
end

local function updateVignette()
	local spore = state and state.spore
	local low = false
	local root = localRoot()
	if type(spore) == "number" and root and root.Position.X > 0 then
		local lungs = state.Upgrades and state.Upgrades.lungs or 0
		local mult = if state.Passes and state.Passes.deep_lungs then Economy.passes.deep_lungs.spore_mult else 1
		low = spore < Formulas.sporeCap(lungs, mult) * Economy.recall.red_spore_frac
	end
	local transparency = 0
	if low then
		local wave = if GuiService.ReducedMotionEnabled
			then 0.5
			else 0.5 + 0.5 * math.sin(os.clock() * fx.vignettePulseHz * 2 * math.pi)
		local range = fx.vignetteTransparency
		transparency = range.Min + (range.Max - range.Min) * wave
	end
	for _, edge in vignette do
		edge.Visible = low
		edge.BackgroundTransparency = transparency
	end
end

local function update(dt)
	updateNumbers(dt)
	updateCards(dt)
	updateCoins(dt)
	updateRoll(dt)
	updateBossFlash(dt)
	updateVignette()
end

local function bankPayout()
	local root = localRoot()
	if not root then
		return
	end
	local from = toScreen(root.Position)
	for i = 1, fx.bankCoins do
		local side = rng:NextNumber(-fx.bankSpreadPx, fx.bankSpreadPx)
		spawnCoin(from, 1, side, fx.bankArcPx * rng:NextNumber(fx.bankArcSpreadMin, fx.bankArcSpreadMax), (i - 1) * fx.bankStaggerS)
	end
end

-- Bank and purchase effects come from state changes, so no gameplay module has to call them.
local function onStateChanged(newState)
	local coins = newState.Coins or 0
	local bag = newState.bag or 0
	if lastBag > 0 and bag == 0 and coins > lastCoins then
		rollFrom, rollTo, rollAge = lastCoins, coins, 0
		bankPayout()
	elseif rollAge and coins ~= lastCoins then
		rollTo = coins
	end
	lastCoins, lastBag = coins, bag
	for key, level in newState.Upgrades or {} do
		if lastLevels[key] and level > lastLevels[key] then
			table.insert(pendingBuys, key)
		end
		lastLevels[key] = level
	end
end

-- Camera shake plus, for Slam, a camera hold. kind: "cut" | "crit" | "slam".
-- Returns the hit-stop in seconds (0 under reduced motion) so the caller can hold its vine visual.
function Fx.impact(kind)
	if not folder or not motionAllowed(setting("shake"), GuiService.ReducedMotionEnabled) then
		return 0
	end
	Camera.shake(fx[kind .. "ShakeStuds"], fx[kind .. "ShakeS"])
	if kind == "slam" then
		Camera.hitStop(fx.slamHitStopS)
		CombatFx.slam(lastBurstPos or Pools.PARK_CF.Position, lastBurstColor or Theme.colors.text)
		return fx.slamHitStopS
	end
	return fx.cutHitStopS
end

function Fx.burst(position, color, isCrit)
	if not folder then
		return
	end
	lastBurstPos, lastBurstColor = position, color
	-- LaneView bursts at the weak point right after Fx.sound("boss_hit").
	if bossHitPending then
		bossHitPending = false
		CombatFx.bossHit(position, color)
		bossFlashAge = 0
		bossFlash.Transparency = fx.bossFlashTransparency
		bossFlash.CFrame = CFrame.new(position.X, position.Y, fx.bossFlashZ)
	end
	if CombatFx.lowGfx() then
		return
	end
	emitterCursor = emitterCursor % #emitters + 1
	local e = emitters[emitterCursor]
	local sequence = colorCache[color]
	if not sequence then
		sequence = ColorSequence.new(color)
		colorCache[color] = sequence
	end
	e.part.CFrame = CFrame.new(position)
	e.emitter.Color = sequence
	e.emitter:Emit(if isCrit then fx.critParticles else fx.cutParticles)
end

local function showNumber(position, amount, critTier, px, key)
	if setting("dmgNumbers") == false then
		return
	end
	local isCrit = critTier > 0
	local i, n = nil, nil
	if isCrit and key then
		i, n = findNumber(activeNumbers, key)
	end
	if not n then
		n = numberPool.acquire()
		if not n then
			return
		end
		i = #activeNumbers + 1
		activeNumbers[i] = n
	end
	-- Only a predicted column number waits for a crit to take it over; boss numbers are all server hits.
	n.key = if not isCrit and key and key > 0 then key else nil
	n.pos = position
	n.age = 0
	n.label.Text = Format.short(amount)
	n.label.TextSize = px
	n.label.TextColor3 = critColor(0) -- crits flash white, then turn their tier colour in update
	n.label.TextTransparency = 0
	n.label.TextStrokeTransparency = 0
	n.tier = critTier
	n.scale.Scale = fx.dmgPopFrom
	n.part.CFrame = CFrame.new(position)
	n.gui.Enabled = true
end

-- key names the column: a server crit takes over the number predicted for it instead of adding a second one.
function Fx.damage(position, amount, critTier, bladeL, key)
	if not folder then
		return
	end
	if key > 0 then
		lastColumn, lastColumnPos = key, position
		if critTier == 0 then
			predictHit(predicted, key, os.clock())
		end
	end
	if critTier > 0 then
		CombatFx.crit(position, critColor(critTier), critTier)
	end
	showNumber(position, amount, critTier, damageTextPx(bladeL, critTier), key)
end

local function columnPos(column)
	-- Columns sit 1 m apart along X, so any predicted one locates the rest.
	return lastColumnPos + Vector3.new((column - lastColumn) * Economy.units.studs_per_m, 0, 0)
end

-- Server hits the client never predicted (pet haste echoes, multi-strike, overkill cleave) get their own feedback.
-- LaneView already shows server crits and boss numbers.
local function onLaneDelta(payload)
	if type(payload) ~= "table" then
		return
	end
	local list = if payload.index ~= nil then { payload } else payload
	local now = os.clock()
	local blade = state.Upgrades and state.Upgrades.blade or 0
	local wide = Formulas.cutWidth(blade) > 1
	local prev, bossHits = nil, 0
	for _, delta in list do
		local index, dmg = delta.index, delta.dmg
		if not index or not dmg or dmg <= 0 then
			continue
		end
		if index < 0 then
			bossHits += 1
			local window = weakWindow(state.weakStartUtc, Workspace:GetServerTimeNow())
			local id = window and state.weakStartUtc + window
			if lastBurstPos and id and id ~= usedWeakWindow then
				usedWeakWindow = id
				CombatFx.weakHit(lastBurstPos, Theme.colors.text)
			elseif lastBurstPos and bossHits > 1 then
				CombatFx.echo(lastBurstPos, Theme.colors.text)
			end
		elseif lastColumn then
			local shown = takePredicted(predicted, index, now)
			local cleave = wide and isCleave(prev, delta)
			local pos = columnPos(index)
			if cleave then
				CombatFx.cleave(columnPos(prev.index), pos, critColor(delta.critTier or 0))
			end
			if not shown and not delta.crit then
				local px = math.floor(damageTextPx(blade, 0) * fx.echoTextScale + 0.5)
				showNumber(pos + fx.echoOffsetStuds, dmg, 0, px, nil)
				if not cleave then
					CombatFx.echo(pos, critColor(0))
				end
			end
		end
		prev = delta
	end
end

function Fx.orbs(position)
	if not folder then
		return
	end
	local count = coinsAllowed(coinTokens)
	if count < 1 then
		batchPos = position
		return
	end
	coinTokens -= count
	local from = toScreen(position)
	for i = 1, count do
		local spread = if count > 1 then (i - 1) / (count - 1) - 1 / 2 else 0
		spawnCoin(from, 1, spread * fx.coinSpreadPx, fx.coinArcPx, 0)
	end
end

-- Sounds missing from Config/Sounds are skipped. No combo step: the combo belongs to coin pickups (GDD 07).
function Fx.sound(name)
	if not folder then
		return
	end
	if name == "boss_hit" and motionAllowed(setting("shake"), GuiService.ReducedMotionEnabled) then
		bossHitPending = true
		Camera.shake(fx.bossShakeStuds, fx.bossShakeS)
	end
	if Sounds.entries[name] then
		Audio.play(name)
	end
end

function Fx.start(clientState)
	state = clientState
	if folder then
		return
	end
	folder = Instance.new("Folder")
	folder.Name = "LaneFx"
	folder.Parent = Workspace
	for i = 1, fx.maxEmitters do
		emitters[i] = createEmitter()
	end
	CombatFx.start()
	bossFlash = createPart("BossFlash", Vector3.one * fx.bossFlashStuds)
	bossFlash.Shape = Enum.PartType.Ball
	bossFlash.Material = Enum.Material.Neon
	bossFlash.Color = Theme.colors.text

	local gui = Instance.new("ScreenGui")
	gui.Name = "FxOverlay"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 1 -- above the HUD
	screen = Instance.new("Frame")
	screen.Size = UDim2.fromScale(1, 1)
	screen.BackgroundTransparency = 1
	screen.Parent = gui
	local depth = fx.vignetteDepthScale
	vignette = {
		createVignetteEdge(Vector2.new(0.5, 0), UDim2.fromScale(1, depth), 90),
		createVignetteEdge(Vector2.new(0.5, 1), UDim2.fromScale(1, depth), -90),
		createVignetteEdge(Vector2.new(0, 0.5), UDim2.fromScale(depth, 1), 0),
		createVignetteEdge(Vector2.new(1, 0.5), UDim2.fromScale(depth, 1), 180),
	}
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	coinPool = Pools.new(fx.orbPoolSize, createCoin, parkDot)
	sparklePool = Pools.new(fx.sparklePoolSize, createSparkle, parkDot)
	numberPool = Pools.new(fx.dmgPoolSize, createNumber, parkNumber)
	lastCoins, lastBag = state.Coins or 0, state.bag or 0
	for key, level in state.Upgrades or {} do
		lastLevels[key] = level
	end
	initHudCache()
	ClientState.Changed:Connect(onStateChanged)
	Remotes.get("LaneDelta").OnClientEvent:Connect(onLaneDelta)
	RunService.Heartbeat:Connect(update)
end

function Fx.selfTest()
	assert(fx.maxEmitters <= 40 and fx.dmgPoolSize == 24, "Fx.selfTest: emitter and billboard budgets")
	assert(motionAllowed("auto", false) and motionAllowed(nil, false), "Fx.selfTest: motion on by default")
	assert(not motionAllowed("auto", true) and not motionAllowed(false, false), "Fx.selfTest: motion off")
	assert(damageTextPx(0, 0) == 18, "Fx.selfTest: base damage text size")
	assert(damageTextPx(40, 0) == 25, "Fx.selfTest: blade scale caps at +40%")
	assert(damageTextPx(0, 1) == 24, "Fx.selfTest: crit scale")
	assert(damageTextPx(0, 2) > damageTextPx(0, 1) and damageTextPx(0, 3) > damageTextPx(0, 2), "Fx.selfTest: size grows with tier")
	assert(popPeak(2) > popPeak(1) and popPeak(3) > popPeak(2) and popPeak(5) == popPeak(3), "Fx.selfTest: pop grows with tier")
	assert(damageTextPx(0, 0) * fx.echoTextScale >= 16, "Fx.selfTest: echo number stays readable")
	local hits = {}
	predictHit(hits, 4, 10)
	assert(takePredicted(hits, 4, 10) and not takePredicted(hits, 4, 10), "Fx.selfTest: one prediction covers one hit")
	predictHit(hits, 4, 10)
	assert(not takePredicted(hits, 4, 11 + fx.echoPredictS), "Fx.selfTest: stale prediction")
	local kill = { index = 4, hpFraction = 0, dmg = 10, critTier = 0 }
	assert(isCleave(kill, { index = 5, dmg = 12, critTier = 0 }), "Fx.selfTest: carry is a cleave")
	assert(not isCleave(kill, { index = 5, dmg = 10, critTier = 0 }), "Fx.selfTest: plain width hit is not")
	assert(weakWindow(0, 5) == nil and weakWindow(100, 101) == 0, "Fx.selfTest: weak window open")
	assert(weakWindow(100, 100 + Economy.boss.weak_open_s) == nil, "Fx.selfTest: weak window closed")
	assert(critColor(0) == fx.critTierColors[1] and critColor(3) == fx.critTierColors[4], "Fx.selfTest: tier colours")
	assert(critColor(5) == critColor(3), "Fx.selfTest: high tiers stay red")
	local numbers = { { key = 3 }, { key = 7 } }
	assert(findNumber(numbers, 7) == 2 and findNumber(numbers, 9) == nil, "Fx.selfTest: crit finds its column")
	assert(popScale(0, 1.3) == fx.dmgPopFrom and popScale(fx.dmgPopInS, 1.3) == 1.3, "Fx.selfTest: damage pop peak")
	assert(popScale(fx.dmgLifeS, 1.3) == 1, "Fx.selfTest: damage pop settles")
	assert(bezier(Vector2.zero, Vector2.one, Vector2.new(4, 0), 1) == Vector2.new(4, 0), "Fx.selfTest: coin lands")
	assert(coinsAllowed(8) == fx.orbsPerKill and coinsAllowed(0.9) == 0, "Fx.selfTest: coin batching")
	assert(fx.coinFlightS.Min > 0.34 and fx.coinFlightS.Max < 0.51, "Fx.selfTest: coin flight time")
end

return Fx
