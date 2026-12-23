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
local Input = require(Client:WaitForChild("Input"))
local Pools = require(Client:WaitForChild("Pools"))
local Theme = require(Client:WaitForChild("Theme"))
local ClientState = require(Client:WaitForChild("ClientState"))

local ANIMATION_IDS = { Idle = 0, Run = 0, Slash = 0 } -- 0 = Motor6D fallback

local TOKENS = {
	rootY = 1.5, -- root height above the ground (feet sit at -rootY)
	rimRarity = 2, -- Epic: first rarity index with the neon rim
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
	proxyCount = 12,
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
	plain = { primary = "#9AA0AE", secondary = "#555B69", accent = "#FFFFFF", skin = "#F2C9A0" },
	eye = Color3.fromHex("#14141C"),
	glint = Color3.fromHex("#FFFFFF"),
	-- Breathing / victory
	idleBobStuds = 0.05, -- small root Y bob when idle
	idleBobHz = 1.0,
	hopHeight = 0.6, -- victory hop peak above ground
	hopTime = 0.35, -- seconds to apex
	shadowSize = Vector3.new(0.1, 2.2, 2.2), -- flat contact-shadow disc thickness and diameter
	shadowTransparency = 0.6,
	shadowLift = 0.05, -- disc centre above ground
}

-- Chibi proportions: the head is big, the body small. Hair, accessories and eyes scale with HEAD_K.
local HEAD_K = 1.1
local HEAD = Vector3.new(2, 1.8, 1.8) * HEAD_K

-- name = { size, joint position on the torso, joint position on the limb, colour key }
local BODY = {
	Torso = { Vector3.new(1.3, 1.2, 0.9), Vector3.zero, Vector3.zero, "primary" },
	Head = { HEAD, Vector3.new(0, 0.6, 0), Vector3.new(0, -HEAD.Y / 2, 0), "skin" },
	LeftArm = { Vector3.new(0.4, 1, 0.45), Vector3.new(-0.85, 0.5, 0), Vector3.new(0, 0.4, 0), "primary" },
	RightArm = { Vector3.new(0.4, 1, 0.45), Vector3.new(0.85, 0.5, 0), Vector3.new(0, 0.4, 0), "primary" },
	LeftLeg = { Vector3.new(0.45, 0.9, 0.5), Vector3.new(-0.3, -0.6, 0), Vector3.new(0, 0.45, 0), "secondary" },
	RightLeg = { Vector3.new(0.45, 0.9, 0.5), Vector3.new(0.3, -0.6, 0), Vector3.new(0, 0.45, 0), "secondary" },
}

-- Up to 3 tufts per style: { size, offset from the head centre }. The face is at -Z.
local V = Vector3.new
local HAIR = {
	ponytail = { { V(2.2, 0.5, 2), V(0, 1, 0) }, { V(0.6, 1.6, 0.6), V(0, 0.3, 1.2) } },
	bob = { { V(2.3, 0.6, 2.1), V(0, 1, 0) }, { V(0.4, 1.4, 1.6), V(-1.1, 0, 0.2) }, { V(0.4, 1.4, 1.6), V(1.1, 0, 0.2) } },
	hood = { { V(2.3, 0.6, 2.2), V(0, 1, 0.1) }, { V(2.3, 1.9, 0.5), V(0, 0.1, 1.1) } },
	spiky = { { V(0.6, 1.1, 0.6), V(-0.7, 1.2, 0) }, { V(0.6, 1.5, 0.6), V(0, 1.4, 0) }, { V(0.6, 1.1, 0.6), V(0.7, 1.2, 0) } },
	cap = { { V(2.2, 0.5, 2), V(0, 1, 0) }, { V(1.4, 0.2, 0.8), V(0, 0.8, -1.2) } },
	braid = { { V(2.2, 0.5, 2), V(0, 1, 0) }, { V(0.5, 1.2, 0.5), V(0, -0.1, 1.2) }, { V(0.4, 0.9, 0.4), V(0, -1.1, 1.2) } },
	horns = { { V(2.2, 0.5, 2), V(0, 1, 0) }, { V(0.35, 0.9, 0.35), V(-0.7, 1.6, 0) }, { V(0.35, 0.9, 0.35), V(0.7, 1.6, 0) } },
	crown = { { V(2.1, 0.4, 1.9), V(0, 1.05, 0) }, { V(0.4, 0.7, 0.4), V(-0.6, 1.5, 0) }, { V(0.4, 0.7, 0.4), V(0.6, 1.5, 0) } },
}
local MAX_HAIR = 3
-- One signature accessory per rarity index (Rare, Epic, Legendary, Mythic, Secret), same shape rules as HAIR.
-- disc = true makes a flat cylinder (halo). Sizes and offsets are at base scale; dress() applies HEAD_K.
local ACCESSORY = {
	[1] = { { V(1.9, 0.25, 1.9), V(0, 1, 0) } }, -- hat
	[2] = { { V(0.35, 0.9, 0.35), V(-0.7, 1.2, 0) }, { V(0.35, 0.9, 0.35), V(0.7, 1.2, 0) } }, -- horns
	[3] = { { V(2, 0.35, 2), V(0, 0.95, 0) }, { V(0.4, 0.5, 0.4), V(0, 1.25, 0) } }, -- crown
	[4] = { { V(0.1, 1.9, 1.9), V(0, 1.3, 0), true } }, -- halo
	[5] = { { V(0.4, 0.8, 0.4), V(-0.5, 1.1, 0) }, { V(0.4, 1, 0.4), V(0, 1.2, 0) }, { V(0.4, 0.8, 0.4), V(0.5, 1.1, 0) } }, -- flame
}
local MAX_ACC = 3
local DISC = CFrame.Angles(0, 0, math.rad(90)) -- turns a Cylinder's axis from X to Y (flat)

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
local proxyPool = nil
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

local function join(className, part0, part1, c0, c1)
	local joint = Instance.new(className)
	joint.Name = part1.Name
	joint.Part0 = part0
	joint.Part1 = part1
	joint.C0 = c0
	joint.C1 = c1
	joint.Parent = part0
	return joint
end

local function buildRig()
	local model = Instance.new("Model")
	model.Name = "Hero"
	local root = newPart(model, "HumanoidRootPart", V(1, 1, 1))
	root.Transparency = 1
	root.Anchored = true
	root.CFrame = Pools.PARK_CF
	model.PrimaryPart = root

	local rig = { model = model, root = root, joints = {}, rest = {}, parts = {}, hair = {}, tracks = {} }
	local torso = newPart(model, "Torso", BODY.Torso[1])
	rig.parts.Torso = torso
	rig.joints.Torso = join("Motor6D", root, torso, CFrame.identity, CFrame.identity)
	for name, spec in BODY do
		if name ~= "Torso" then
			local part = newPart(model, name, spec[1])
			rig.parts[name] = part
			rig.joints[name] = join("Motor6D", torso, part, CFrame.new(spec[2]), CFrame.new(spec[3]))
		end
	end
	for name, joint in rig.joints do
		rig.rest[name] = joint.C0
	end
	local head = rig.parts.Head
	-- The rig faces its run direction (+-X), so the side camera sees the eye on its near side, not the front.
	for _, side in { -1, 1 } do
		local eye = newPart(model, "Eye", V(0.1, 0.6, 0.45) * HEAD_K)
		eye.Color = TOKENS.eye
		join("Weld", head, eye, CFrame.new(side * (HEAD.X / 2 + 0.02), HEAD.Y * 0.05, -HEAD.Z * 0.2), CFrame.identity)
		-- A catch-light makes the eye read as alive instead of a hole.
		local glint = newPart(model, "Glint", V(0.04, 0.18, 0.16) * HEAD_K)
		glint.Color = TOKENS.glint
		glint.Material = Enum.Material.Neon
		join("Weld", eye, glint, CFrame.new(side * 0.05, 0.15 * HEAD_K, -0.1 * HEAD_K), CFrame.identity)
	end
	for i = 1, MAX_HAIR do
		local tuft = newPart(model, "Hair", V(1, 1, 1))
		rig.hair[i] = { part = tuft, weld = join("Weld", head, tuft, CFrame.identity, CFrame.identity) }
	end
	rig.acc = {}
	for i = 1, MAX_ACC do
		local piece = newPart(model, "Accessory", V(1, 1, 1))
		rig.acc[i] = { part = piece, weld = join("Weld", head, piece, CFrame.identity, CFrame.identity) }
	end
	rig.rim = newPart(model, "Rim", V(0.1, 2.2, 2.2))
	rig.rim.Shape = Enum.PartType.Cylinder
	rig.rim.Material = Enum.Material.Neon
	rig.rim.Transparency = 1
	join("Weld", root, rig.rim, CFrame.new(0, -TOKENS.rootY, 0) * DISC, CFrame.identity)

	-- Contact shadow: flat dark disc at ground level
	rig.shadow = newPart(model, "Shadow", TOKENS.shadowSize)
	rig.shadow.Shape = Enum.PartType.Cylinder
	rig.shadow.Color = Color3.fromHex("#000000")
	rig.shadow.Transparency = TOKENS.shadowTransparency
	rig.shadow.CastShadow = false
	join("Weld", root, rig.shadow, CFrame.new(0, -TOKENS.rootY + TOKENS.shadowLift, 0) * DISC, CFrame.identity)

	local controller = Instance.new("AnimationController")
	local animator = Instance.new("Animator")
	animator.Parent = controller
	controller.Parent = model

	for name, id in ANIMATION_IDS do
		if id > 0 then
			local animation = Instance.new("Animation")
			animation.AnimationId = "rbxassetid://" .. id
			rig.tracks[name] = animator:LoadAnimation(animation)
		end
	end
	return rig
end

local function park(rig)
	rig.pos = nil
	rig.root.CFrame = Pools.PARK_CF
	for _, track in rig.tracks do
		track:Stop(0)
	end
end

local function dress(rig, heroId)
	if rig.heroId == heroId then
		return
	end
	rig.heroId = heroId
	local hero = Heroes[heroId]
	local palette = if hero then hero.palette else TOKENS.plain
	for name, part in rig.parts do
		part.Color = Color3.fromHex(palette[BODY[name][4]])
	end
	local style = HAIR[hero and hero.hair] or HAIR.cap
	for i, tuft in rig.hair do
		local spec = style[i]
		tuft.part.Transparency = if spec then 0 else 1
		if spec then
			tuft.part.Size = spec[1] * HEAD_K
			tuft.part.Color = Color3.fromHex(palette.accent)
			tuft.weld.C0 = CFrame.new(spec[2] * HEAD_K)
		end
	end
	-- One signature accessory per rarity; Epic and up also get the neon rim under the feet.
	local rarity = if hero then hero.rarity else 0
	local accessory = ACCESSORY[rarity] or {}
	for i, piece in rig.acc do
		local spec = accessory[i]
		piece.part.Transparency = if spec then 0 else 1
		if spec then
			piece.part.Size = spec[1] * HEAD_K
			piece.part.Shape = if spec[3] then Enum.PartType.Cylinder else Enum.PartType.Block
			piece.part.Color = Color3.fromHex(palette.accent)
			piece.weld.C0 = CFrame.new(spec[2] * HEAD_K) * (if spec[3] then DISC else CFrame.identity)
		end
	end
	rig.rim.Transparency = if rarity >= TOKENS.rimRarity then 0 else 1
	rig.rim.Color = Color3.fromHex(palette.accent)
end

local function setPose(rig, name, pose)
	rig.joints[name].C0 = rig.rest[name] * pose
end

local function animate(rig, running, attacking, now)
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
		setPose(rig, "Torso", CFrame.new(0, bob + hopY, 0))
		setPose(rig, "LeftLeg", CFrame.Angles(stride, 0, 0))
		setPose(rig, "RightLeg", CFrame.Angles(-stride, 0, 0))
		setPose(rig, "LeftArm", CFrame.Angles(-stride, 0, 0))
		if not rig.tracks.Slash then
			local swing = if slashing then (1 - (now - rig.slashAt) / SLASH_S) * TOKENS.slashRad else stride
			setPose(rig, "RightArm", CFrame.Angles(swing, 0, 0))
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
		proxyPool.release(rig)
	end
end

local function updateRigs(dt, now)
	local root = rootOf(localPlayer)
	local dir = root and facing(localPlayer, root)
	local squad = state.Squad or {}
	for i = 1, MAX_SQUAD do
		local rig = own[i]
		if root and squad[i] ~= nil then
			dress(rig, heroIdByUid(squad[i]))
			follow(rig, root, dir, i, dt, now)
		elseif rig.pos then
			park(rig)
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
				rig = rig or proxyPool.acquire()
				if rig then
					proxies[player] = rig
					dress(rig, heroId)
					follow(rig, other, facing(player, other), 1, dt, now)
				end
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
			if rig.pos then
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
	folder.Parent = Workspace
	for i = 1, MAX_SQUAD do
		local rig = buildRig()
		rig.model.Parent = folder
		own[i] = rig
	end
	proxyPool = Pools.new(TOKENS.proxyCount, function()
		local rig = buildRig()
		rig.model.Parent = folder
		return rig
	end, park)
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
-- Same buildRig + dress path as live rigs; unparented, anchored at origin, never touches the pools.
function SquadView.previewRig(heroId)
	local rig = buildRig()
	rig.root.CFrame = CFrame.identity
	rig.model.Name = "HeroPreview"
	dress(rig, heroId)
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
	assert(TOKENS.rootY == 1.5, "selfTest: rootY token")
	assert(TOKENS.followStiffness == 60, "selfTest: followStiffness token")
	assert(TOKENS.followDamping == 15.5, "selfTest: followDamping token")
	assert(TOKENS.idleBobStuds == 0.05, "selfTest: idleBobStuds token")
	assert(TOKENS.hopHeight == 0.6, "selfTest: hopHeight token")
	assert(TOKENS.hopTime == 0.35, "selfTest: hopTime token")

	-- Test buildRig creates a valid rig with shadow and rim
	local testRig = buildRig()
	assert(testRig.model:IsA("Model"), "selfTest: buildRig returns a Model")
	assert(testRig.shadow ~= nil and testRig.shadow:IsA("BasePart"), "selfTest: rig has shadow part")
	assert(testRig.shadow.Shape == Enum.PartType.Cylinder, "selfTest: shadow is a Cylinder")
	assert(testRig.shadow.Color == Color3.fromHex("#000000"), "selfTest: shadow color is #000000")
	assert(testRig.shadow.Transparency == 0.6, "selfTest: shadow transparency is 0.6")
	assert(testRig.shadow.CastShadow == false, "selfTest: shadow CastShadow is false")
	assert(not testRig.shadow.CanCollide and not testRig.shadow.CanQuery and not testRig.shadow.CanTouch, "selfTest: shadow is non-solid")
	assert(testRig.shadow.Size == TOKENS.shadowSize and testRig.shadow.Size.X == 0.1, "selfTest: shadow size token")
	assert(testRig.rim ~= nil and testRig.rim:IsA("BasePart"), "selfTest: rig has rim part")
	park(testRig)
	testRig.model:Destroy()

	print("SquadView.selfTest: all assertions passed")
end

return SquadView
