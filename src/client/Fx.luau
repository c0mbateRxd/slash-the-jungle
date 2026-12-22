-- Client combat juice (GDD 17): pooled cut particles, loot orbs, damage numbers, hit-stop, shake requests.
-- Visual only. Every call is a no-op until Fx.start.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared.Format)
local Sounds = require(Shared.Config.Sounds)
local Audio = require(script.Parent.Audio)
local Camera = require(script.Parent.Camera)
local Pools = require(script.Parent.Pools)
local Theme = require(script.Parent.Theme)

local fx = Theme.fx

local Fx = {}

local state = nil
local folder = nil
local emitters = table.create(fx.maxEmitters)
local emitterCursor = 0
local colorCache = {}
local orbPool = nil
local numberPool = nil
local activeOrbs = {}
local activeNumbers = {}

local function setting(name)
	local settings = state and state.Settings
	return settings and settings[name]
end

local function motionAllowed(shakeSetting, reducedMotion)
	return shakeSetting ~= false and not reducedMotion
end

local function damageTextPx(bladeL, isCrit)
	local scale = 1 + math.min(fx.dmgBladeScaleMax, fx.dmgBladeScale * bladeL)
	return math.floor(fx.dmgTextPx * scale * (if isCrit then fx.critDmgScale else 1) + 0.5)
end

local function findNumber(list, key)
	for i, n in list do
		if n.key == key then
			return i, n
		end
	end
	return nil, nil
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
	emitter.Lifetime = fx.particleLifetime
	emitter.Speed = fx.particleSpeed
	emitter.SpreadAngle = fx.particleSpread
	emitter.Acceleration = fx.particleAccel
	emitter.Size = fx.particleSize
	emitter.Parent = part
	return { part = part, emitter = emitter }
end

local function createOrb()
	local part = createPart("LootOrb", fx.orbSize)
	part.Shape = Enum.PartType.Ball
	part.Material = Enum.Material.Neon
	part.Color = Theme.colors.coins
	return { part = part, pos = Vector3.zero, age = 0, speed = 0 }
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
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Theme.fonts.body
	label.TextStrokeColor3 = Theme.colors.stroke
	label.TextStrokeTransparency = 0
	label.Parent = gui
	return { part = part, gui = gui, label = label, pos = Vector3.zero, age = 0 }
end

local function parkNumber(item)
	item.gui.Enabled = false
	item.part.CFrame = Pools.PARK_CF
end

local function parkOrb(item)
	item.part.CFrame = Pools.PARK_CF
end

local function removeAt(list, i)
	list[i] = list[#list]
	list[#list] = nil
end

local function update(dt)
	for i = #activeNumbers, 1, -1 do
		local n = activeNumbers[i]
		n.age += dt
		if n.age >= fx.dmgLifeS then
			numberPool.release(n)
			removeAt(activeNumbers, i)
		else
			n.pos += Vector3.new(0, fx.dmgFloatStudsS * dt, 0)
			n.part.CFrame = CFrame.new(n.pos)
		end
	end

	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	for i = #activeOrbs, 1, -1 do
		local orb = activeOrbs[i]
		orb.age += dt
		local done = root == nil
		if root and orb.age < fx.orbBobS then
			local bob = math.sin(orb.age / fx.orbBobS * math.pi) * fx.orbBobStuds
			orb.part.CFrame = CFrame.new(orb.pos + Vector3.new(0, bob, 0))
		elseif root then
			orb.speed += fx.orbAccelStudsS2 * dt
			local offset = root.Position - orb.pos
			local step = orb.speed * dt
			if offset.Magnitude <= step + fx.orbReachStuds then
				done = true
				Audio.play("coin_pickup")
			else
				orb.pos += offset.Unit * step
				orb.part.CFrame = CFrame.new(orb.pos)
			end
		end
		if done then
			orbPool.release(orb)
			removeAt(activeOrbs, i)
		end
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
		return fx.slamHitStopS
	end
	return fx.cutHitStopS
end

function Fx.burst(position, color, isCrit)
	if not folder or setting("lowGfx") == true then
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

-- key names the column: a server crit takes over the number predicted for it instead of adding a second one.
function Fx.damage(position, amount, isCrit, bladeL, key)
	if not folder or setting("dmgNumbers") == false then
		return
	end
	local i, n = nil, nil
	if isCrit then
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
	n.key = if isCrit then nil else key
	n.pos = position
	n.age = 0
	n.label.Text = Format.short(amount)
	n.label.TextSize = damageTextPx(bladeL, isCrit)
	n.label.TextColor3 = if isCrit then Theme.colors.coins else Theme.colors.text
	n.part.CFrame = CFrame.new(position)
	n.gui.Enabled = true
end

function Fx.orbs(position)
	if not folder then
		return
	end
	for i = 1, fx.orbsPerKill do
		local orb = orbPool.acquire()
		if not orb then
			return
		end
		local spread = if fx.orbsPerKill > 1 then (i - 1) / (fx.orbsPerKill - 1) - 1 / 2 else 0
		local angle = math.rad(fx.orbArcCenterDeg + spread * fx.orbArcDeg)
		orb.pos = position + Vector3.new(math.cos(angle), math.sin(angle), 0) * fx.orbArcRadiusStuds
		orb.age = 0
		orb.speed = 0
		orb.part.CFrame = CFrame.new(orb.pos)
		activeOrbs[#activeOrbs + 1] = orb
	end
end

-- Sounds missing from Config/Sounds are skipped. No combo step: the combo belongs to coin pickups (GDD 07).
function Fx.sound(name)
	if folder and Sounds.entries[name] then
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
	orbPool = Pools.new(fx.orbPoolSize, createOrb, parkOrb)
	numberPool = Pools.new(fx.dmgPoolSize, createNumber, parkNumber)
	RunService.Heartbeat:Connect(update)
end

function Fx.selfTest()
	assert(fx.maxEmitters <= 40 and fx.dmgPoolSize == 24, "Fx.selfTest: emitter and billboard budgets")
	assert(motionAllowed("auto", false) and motionAllowed(nil, false), "Fx.selfTest: motion on by default")
	assert(not motionAllowed("auto", true) and not motionAllowed(false, false), "Fx.selfTest: motion off")
	assert(damageTextPx(0, false) == 18, "Fx.selfTest: base damage text size")
	assert(damageTextPx(40, false) == 25, "Fx.selfTest: blade scale caps at +40%")
	assert(damageTextPx(0, true) == 24, "Fx.selfTest: crit scale")
	local numbers = { { key = 3 }, { key = 7 } }
	assert(findNumber(numbers, 7) == 2 and findNumber(numbers, 9) == nil, "Fx.selfTest: crit finds its column")
end

return Fx
