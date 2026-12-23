-- Squad followers, other players' lead heroes, the Ultimate button and Ultimate effects (GDD 12, 17).
-- Visual only: every number that matters stays on the server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Economy = require(Config:WaitForChild("Economy"))
local Heroes = require(Config:WaitForChild("Heroes"))
local Strings = require(Config:WaitForChild("Strings"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Client = script.Parent.Parent
local HeroRig = require(Client:WaitForChild("HeroRig"))
local Input = require(Client:WaitForChild("Input"))
local Pools = require(Client:WaitForChild("Pools"))
local Theme = require(Client:WaitForChild("Theme"))
local ClientState = require(Client:WaitForChild("ClientState"))

local TOKENS = {
	rootY = 2.2, -- root height above the ground (R15 foot bottoms sit at -rootY)
	auraRarity = 3, -- Legendary+: aura while attacking
	followStiffness = 60, -- critically damped spring stiffness (1/s^2)
	followDamping = 15.5, -- critically damped spring damping (1/s), ~2*sqrt(stiffness)
	snapStuds = 20, -- a longer jump is a teleport
	runStudsS = 2,
	turnStudsS = 0.5,
	bobStuds = 0.12,
	bobHz = 1.5,
	strideHz = 3,
	strideRad = 0.7,
	slashRad = 2.4,
	buttonPx = 72,
	smallScreenPx = 500, -- Roblox's TouchGui uses a smaller Jump button up to this short side
	buttonPosSmall = UDim2.new(1, -110, 1, -20),
	buttonPosLarge = UDim2.new(1, -190, 1, -90),
	effectPoolSize = 12,
	sweepS = 0.35,
	slashSize = Vector3.new(0.6, 7, 4),
	slashTiltRad = math.rad(-25),
	projectileSize = Vector3.new(2.5, 2.5, 2.5),
	dashHeight = 1.5,
	dashDepth = 1,
	dashMinLength = 0.1,
	fieldSize = Vector3.new(10, 10, 10),
	fieldTransparency = 0.75,
	-- Breathing / victory
	idleBobStuds = 0.05, -- small root Y bob when idle
	idleBobHz = 1.0,
	hopHeight = 0.6, -- victory hop peak above ground
	hopTime = 0.35, -- seconds to apex
}

local V = Vector3.new

local SPACING = Economy.squad_spacing_studs
local ATTACK_S = Economy.squad_visual_attack_s
local MAX_SQUAD = Economy.squad_size + Economy.passes.extra_slot.squad_add
local STUDS_PER_M = Economy.units.studs_per_m
local SLASH_S = Theme.fx.swingDurationS
-- Halfway between the personal lanes (z = 0) and the shared Mega-Pod lane.
local PRIVATE_LANE_Z = Economy.megapod.lane_z_studs / 2

local SquadView = {}

local localPlayer = Players.LocalPlayer
local state = nil
local folder = nil
local own = table.create(MAX_SQUAD)
local proxies = {} -- [Player] = rig
local leads = {} -- [Player] = { dir, x }
local heroPools = {} -- [heroId] = { free = { rig, ... } }; each hero's rig is built once and reused
local effectPool = nil
local effects = {}
local button, fill, label

local function newPart(model, name, size)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Massless = true
	p.Material = Enum.Material.SmoothPlastic
	p.Parent = model
	return p
end

local function park(rig)
	rig.pos = nil
	rig.vel = nil
	rig.slashAt = nil
	rig.hopStart = nil
	rig.hopEnd = nil
	rig.root.CFrame = Pools.PARK_CF
	rig.setAura(false)
	for name, joint in rig.joints do
		joint.C0 = rig.rest[name]
	end
	for _, track in rig.tracks do
		track:Stop(0)
	end
end

local function acquireHero(heroId)
	local pool = heroPools[heroId]
	if not pool then
		pool = { free = {} }
		heroPools[heroId] = pool
	end
	local rig = table.remove(pool.free)
	if not rig then
		rig = HeroRig.build(heroId, { parent = folder })
		rig.heroId = heroId
	end
	return rig
end

local function releaseHero(rig)
	if not rig then
		return
	end
	park(rig)
	local pool = heroPools[rig.heroId]
	if pool then
		pool.free[#pool.free + 1] = rig
	else
		rig.model:Destroy()
	end
end

local function dress(rig, heroId)
	if rig and rig.heroId == heroId then
		return rig
	end
	releaseHero(rig)
	return acquireHero(heroId)
end

local function setPose(rig, name, pose)
	rig.joints[name].C0 = rig.rest[name] * pose
end

local function animate(rig, running, attacking, now)
	local hero = Heroes[rig.heroId]
	rig.setAura(attacking and hero ~= nil and hero.rarity >= TOKENS.auraRarity)
	local slashing = attacking and rig.slashAt ~= nil and now - rig.slashAt < SLASH_S
	if attacking and (rig.slashAt == nil or now - rig.slashAt >= ATTACK_S) then
		rig.slashAt = now
		if rig.tracks.Slash then
			rig.tracks.Slash:Play()
		end
	end

	local loop = if running then rig.tracks.Run else rig.tracks.Idle
	local other = if running then rig.tracks.Idle else rig.tracks.Run
	if loop and not loop.IsPlaying then
		loop:Play()
	end
	if other and other.IsPlaying then
		other:Stop()
	end

	if not loop then
		local stride = if running then math.sin(now * TOKENS.strideHz * 2 * math.pi) * TOKENS.strideRad else 0
		-- Idle breathing: small root Y bob only when idle (not running, not attacking)
		local bob = 0
		if running then
			bob = math.sin(now * TOKENS.bobHz * 2 * math.pi) * TOKENS.bobStuds
		elseif not attacking then
			bob = math.sin(now * TOKENS.idleBobHz * 2 * math.pi) * TOKENS.idleBobStuds
		end
		-- Victory hop: parabolic arc
		local hopY = 0
		if rig.hopEnd then
			if now < rig.hopEnd then
				local t = (now - rig.hopStart) / (rig.hopEnd - rig.hopStart)
				hopY = TOKENS.hopHeight * 4 * t * (1 - t)
			else
				rig.hopStart = nil
				rig.hopEnd = nil
			end
		end
		setPose(rig, "LowerTorso", CFrame.new(0, hopY, 0))
		setPose(rig, "UpperTorso", CFrame.new(0, bob, 0))
		setPose(rig, "LeftUpperLeg", CFrame.Angles(stride, 0, 0))
		setPose(rig, "RightUpperLeg", CFrame.Angles(-stride, 0, 0))
		setPose(rig, "LeftUpperArm", CFrame.Angles(-stride, 0, 0))
		if not rig.tracks.Slash then
			local swing = if slashing then (1 - (now - rig.slashAt) / SLASH_S) * TOKENS.slashRad else stride
			setPose(rig, "RightUpperArm", CFrame.Angles(swing, 0, 0))
		end
	end
end

local function rootOf(player)
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

-- Which way the player last walked, so the line stays behind them when they stop.
local function facing(player, root)
	local lead = leads[player]
	if not lead then
		lead = { dir = 1 }
		leads[player] = lead
	end
	local vx = root.AssemblyLinearVelocity.X
	if math.abs(vx) > TOKENS.turnStudsS then
		lead.dir = math.sign(vx)
	end
	return lead.dir
end

local function follow(rig, root, dir, slot, dt, now)
	local target = V(root.Position.X - dir * SPACING * slot, TOKENS.rootY, root.Position.Z)
	local pos = rig.pos
	local vel = rig.vel
	if not pos or (target - pos).Magnitude > TOKENS.snapStuds then
		pos = target
		vel = V(0, 0, 0)
	end
	-- Critically damped spring: x'' + 2*zeta*omega*x' + omega^2*x = omega^2*target
	-- For critical damping: zeta = 1, so damping = 2*omega, where omega = sqrt(stiffness)
	local stiffness = TOKENS.followStiffness
	local damping = TOKENS.followDamping
	local disp = target - pos
	vel += disp * stiffness * dt - vel * damping * dt
	pos += vel * dt
	rig.pos = pos
	rig.vel = vel
	rig.root.CFrame = CFrame.lookAlong(pos, V(dir, 0, 0))
	local running = dt > 0 and vel.Magnitude > TOKENS.runStudsS
	animate(rig, running, root.Position.X > 0 and not running, now)
end

local function othersHidden()
	local settings = state.Settings
	return settings ~= nil and (settings.hideOtherHeroes == true or settings.lowGfx == true)
end

local function heroIdByUid(uid)
	for _, owned in state.Heroes or {} do
		if owned.uid == uid then
			return owned.heroId
		end
	end
	return nil
end

local function releaseProxy(player)
	local rig = proxies[player]
	if rig then
		proxies[player] = nil
		releaseHero(rig)
	end
end

local function updateRigs(dt, now)
	local root = rootOf(localPlayer)
	local dir = root and facing(localPlayer, root)
	local squad = state.Squad or {}
	for i = 1, MAX_SQUAD do
		local heroId = if root and squad[i] ~= nil then heroIdByUid(squad[i]) else nil
		local rig = own[i]
		if heroId then
			rig = dress(rig, heroId)
			own[i] = rig
			follow(rig, root, dir, i, dt, now)
		elseif rig then
			releaseHero(rig)
			own[i] = nil
		end
	end

	local hidden = othersHidden()
	for _, player in Players:GetPlayers() do
		if player ~= localPlayer then
			local heroId = player:GetAttribute("LeadHeroId")
			local other = rootOf(player)
			-- Personal lanes are private (GDD 02); the Mega-Pod lane (z away from 0) is shared.
			local private = other and other.Position.X > 0 and math.abs(other.Position.Z) < PRIVATE_LANE_Z
			local rig = proxies[player]
			if hidden or not heroId or not other or private then
				releaseProxy(player)
			else
				rig = dress(rig, heroId)
				proxies[player] = rig
				follow(rig, other, facing(player, other), 1, dt, now)
			end
		end
	end
end

local function createEffect()
	local part = newPart(folder, "UltimateEffect", V(1, 1, 1))
	part.Anchored = true
	part.Material = Enum.Material.Neon
	return { part = part }
end

local function cast(player)
	local hero = Heroes[player:GetAttribute("LeadHeroId") or ""]
	local root = rootOf(player)
	if not hero or not root or (player ~= localPlayer and (othersHidden() or root.Position.X > 0)) then
		return
	end
	local effect = effectPool.acquire()
	if not effect then
		return
	end
	local template = Economy.ultimate.templates[hero.template]
	effect.template = hero.template
	effect.player = player
	effect.origin = root.Position
	effect.age = 0
	effect.life = template.seconds or TOKENS.sweepS
	local reach = template.range_m or (template.move_m and Formulas.ultimateMove(hero.id)) or 0
	effect.reach = reach * STUDS_PER_M
	effect.part.Shape = if hero.template == "slash" or hero.template == "dash"
		then Enum.PartType.Block
		else Enum.PartType.Ball
	effect.part.Color = Color3.fromHex(hero.palette.accent)
	effects[#effects + 1] = effect
end

local function updateEffects(dt)
	for i = #effects, 1, -1 do
		local e = effects[i]
		e.age += dt
		local t = e.age / e.life
		if t >= 1 then
			effects[i] = effects[#effects]
			effects[#effects] = nil
			effectPool.release(e)
			continue
		end
		local part = e.part
		part.Transparency = t
		if e.template == "slash" then
			part.Size = TOKENS.slashSize
			part.CFrame = CFrame.new(e.origin + V(e.reach * t, 0, 0)) * CFrame.Angles(0, 0, TOKENS.slashTiltRad)
		elseif e.template == "projectile" then
			part.Size = TOKENS.projectileSize
			part.CFrame = CFrame.new(e.origin + V(e.reach * t, 0, 0))
		elseif e.template == "dash" then
			part.Size = V(math.max(TOKENS.dashMinLength, e.reach * t), TOKENS.dashHeight, TOKENS.dashDepth)
			part.CFrame = CFrame.new(e.origin + V(e.reach * t / 2, 0, 0))
		else
			local root = rootOf(e.player)
			part.Size = TOKENS.fieldSize
			part.Transparency = TOKENS.fieldTransparency
			part.CFrame = CFrame.new(if root then root.Position else e.origin)
		end
	end
end

local function buildButton()
	local gui = Instance.new("ScreenGui")
	gui.Name = "UltimateHud"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets

	button = Instance.new("TextButton")
	button.Name = "Ultimate"
	button.AnchorPoint = Vector2.new(1, 1)
	button.Size = UDim2.fromOffset(TOKENS.buttonPx, TOKENS.buttonPx)
	button.BackgroundColor3 = Theme.colors.panel
	button.AutoButtonColor = false
	button.Text = ""
	button.Visible = false
	button.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = button
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = Theme.sizes.strokePx
	stroke.Color = Theme.colors.stroke
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = button

	fill = Instance.new("Frame")
	fill.BackgroundColor3 = Theme.colors.buy
	fill.AnchorPoint = Vector2.new(0, 1)
	fill.Position = UDim2.fromScale(0, 1)
	fill.Parent = button
	corner:Clone().Parent = fill

	label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.ZIndex = 2
	label.Font = Theme.fonts.title
	label.TextSize = Theme.sizes.bodyTextPx
	label.TextColor3 = Theme.colors.text
	label.TextStrokeTransparency = 0
	label.TextWrapped = true
	label.Parent = button

	gui.Parent = localPlayer:WaitForChild("PlayerGui")
	Input.bindTouchButton("Skill", button) -- Input fires the Ultimate remote on Skill
end

local lastButtonCharge, lastButtonUid = nil, nil
local function updateButton()
	local uid = state.Squad and state.Squad[1]
	local root = rootOf(localPlayer)
	button.Visible = uid ~= nil and root ~= nil and root.Position.X > 0
	if not button.Visible then
		return
	end
	local camera = Workspace.CurrentCamera
	local small = camera and math.min(camera.ViewportSize.X, camera.ViewportSize.Y) <= TOKENS.smallScreenPx
	button.Position = if small then TOKENS.buttonPosSmall else TOKENS.buttonPosLarge
	local charge = math.clamp(state.UltimateCharge or 0, 0, 1)
	if charge == lastButtonCharge and uid == lastButtonUid then
		return -- charge only changes on kills; skip the per-frame writes
	end
	lastButtonCharge, lastButtonUid = charge, uid
	-- The fill is a rounded Frame; below a few percent it would draw as a sliver outside the circle.
	fill.Size = UDim2.fromScale(1, charge)
	fill.Visible = charge > 0.1
	label.Text = if charge >= 1
		then Strings.ultimates[heroIdByUid(uid)] or "Ultimate"
		else ("%d%%"):format(math.floor(charge * 100))
end

local function watch(player)
	player:GetAttributeChangedSignal("UltimateCastAt"):Connect(function()
		cast(player)
	end)
end

-- Bank detection for victory hop: bag goes from >0 to 0 and coins increase
local lastBag = 0
local lastCoins = 0
local function onStateChanged()
	local bag = state.bag or 0
	local coins = state.Coins or 0
	if lastBag > 0 and bag == 0 and coins > lastCoins then
		local now = os.clock()
		for _, rig in own do
			if rig and rig.pos then
				rig.hopStart = now
				rig.hopEnd = now + TOKENS.hopTime * 2
			end
		end
	end
	lastBag, lastCoins = bag, coins
end

function SquadView.start(clientState)
	state = clientState
	folder = Instance.new("Folder")
	folder.Name = "Squad"
	if RunService:IsStudio() then
		task.spawn(HeroRig.selfTest) -- a failure logs an error but never blocks the squad
		task.spawn(SquadView.selfTest)
	end
	folder.Parent = Workspace
	effectPool = Pools.new(TOKENS.effectPoolSize, createEffect, function(e)
		e.part.CFrame = Pools.PARK_CF
	end)
	buildButton()

	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		releaseProxy(player)
		leads[player] = nil
	end)

	-- Initialize bank detection state
	lastBag, lastCoins = state.bag or 0, state.Coins or 0
	ClientState.Changed:Connect(onStateChanged)

	RunService.Heartbeat:Connect(function(dt)
		updateRigs(dt, os.clock())
		updateEffects(dt)
		updateButton()
	end)
end

-- Build a fresh, dressed hero rig for ViewportFrame preview (summon reveal).
-- Same HeroRig.build path as live rigs; unparented, anchored at origin, never touches the pools.
function SquadView.previewRig(heroId)
	local rig = HeroRig.build(heroId)
	rig.root.CFrame = CFrame.identity
	rig.model.Name = "HeroPreview"
	return rig.model
end

function SquadView.selfTest()
	-- Test previewRig returns a Model with a PrimaryPart
	local preview = SquadView.previewRig("kaida_emberfang")
	assert(typeof(preview) == "Instance" and preview:IsA("Model"), "selfTest: previewRig must return a Model")
	assert(preview.PrimaryPart ~= nil, "selfTest: previewRig Model must have a PrimaryPart")
	assert(preview.PrimaryPart.Name == "HumanoidRootPart", "selfTest: PrimaryPart must be HumanoidRootPart")
	assert(preview.PrimaryPart.Anchored and preview.PrimaryPart.Position == Vector3.zero, "selfTest: preview root anchored at origin")
	assert(preview.Parent == nil and preview:FindFirstChild("Shadow") ~= nil, "selfTest: preview is unparented and dressed")
	preview:Destroy()

	-- Test TOKENS constants exist
	assert(TOKENS.rootY == 2.2, "selfTest: rootY matches HeroRig foot bottom")
	assert(TOKENS.followStiffness == 60, "selfTest: followStiffness token")
	assert(TOKENS.followDamping == 15.5, "selfTest: followDamping token")
	assert(TOKENS.idleBobStuds == 0.05, "selfTest: idleBobStuds token")
	assert(TOKENS.hopHeight == 0.6, "selfTest: hopHeight token")
	assert(TOKENS.hopTime == 0.35, "selfTest: hopTime token")

	-- Test HeroRig.build creates a valid rig with shadow and rim
	local testRig = HeroRig.build("kenta_windstep")
	assert(testRig.model:IsA("Model"), "selfTest: HeroRig.build returns a Model")
	assert(testRig.shadow ~= nil and testRig.shadow:IsA("BasePart"), "selfTest: rig has shadow part")
	assert(testRig.shadow.Shape == Enum.PartType.Cylinder, "selfTest: shadow is a Cylinder")
	assert(testRig.shadow.Color == Color3.fromHex("#000000"), "selfTest: shadow color is #000000")
	assert(math.abs(testRig.shadow.Transparency - 0.6) < 1e-3, "selfTest: shadow transparency is 0.6")
	assert(testRig.shadow.CastShadow == false, "selfTest: shadow CastShadow is false")
	assert(not testRig.shadow.CanCollide and not testRig.shadow.CanQuery and not testRig.shadow.CanTouch, "selfTest: shadow is non-solid")
	assert(math.abs(testRig.shadow.Size.X - 0.1) < 1e-3 and math.abs(testRig.shadow.Size.Y - 2.2) < 1e-3, "selfTest: shadow size token")
	assert(testRig.rim ~= nil and testRig.rim:IsA("BasePart"), "selfTest: rig has rim part")
	park(testRig)
	testRig.model:Destroy()

	print("SquadView.selfTest: all assertions passed")
end

return SquadView
