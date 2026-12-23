-- Full-size anime-parody hero rig (docs/designs/anime-roster.md rig blueprint).
-- Non-Humanoid R15 layout driven entirely by Heroes[heroId].palette and Heroes[heroId].look.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Heroes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Heroes"))

local V = Vector3.new
local R = math.rad
local DISC = CFrame.Angles(0, 0, R(90))

-- Every number used to build a rig lives here. Body coordinates are relative to the root at y = 0;
-- foot bottoms sit at -rootY. Spec format: { size, offset, colorKey?, anchor?, rot?, wedge?, cylinder? }.
local LOOK = {
	rootY = 2.2,
	rootSize = V(1, 1, 1),
	plain = { primary = "#9AA0AE", secondary = "#555B69", accent = "#FFFFFF", skin = "#F2C9A0" },
	fallbackLook = {
		hair = { style = "short", color = "#141414" },
		outfit = "shirt",
		weapon = { kind = "none", count = 0 },
		aura = nil,
	},
	shadow = { size = V(0.1, 2.2, 2.2), color = "#000000", transparency = 0.6, lift = 0.05 },
	rim = { size = V(0.1, 2.2, 2.2), minRarity = 2, lift = 0 },
	disc = DISC,
	body = {
		-- name = { size, offset, paletteKey, parent }
		LowerTorso = { V(1.6, 0.65, 0.9), V(0, 0.105, 0), "primary", "HumanoidRootPart" },
		UpperTorso = { V(1.8, 1.1, 1.0), V(0, 0.98, 0), "primary", "LowerTorso" },
		Head = { V(1.1, 1.1, 1.1), V(0, 2.13, 0), "skin", "UpperTorso" },
		LeftUpperArm = { V(0.55, 0.85, 0.55), V(-1.175, 1.025, 0), "primary", "UpperTorso" },
		LeftLowerArm = { V(0.5, 0.75, 0.5), V(-1.175, 0.225, 0), "skin", "LeftUpperArm" },
		LeftHand = { V(0.5, 0.5, 0.5), V(-1.175, -0.4, 0), "skin", "LeftLowerArm" },
		RightUpperArm = { V(0.55, 0.85, 0.55), V(1.175, 1.025, 0), "primary", "UpperTorso" },
		RightLowerArm = { V(0.5, 0.75, 0.5), V(1.175, 0.225, 0), "skin", "RightUpperArm" },
		RightHand = { V(0.5, 0.5, 0.5), V(1.175, -0.4, 0), "skin", "RightLowerArm" },
		LeftUpperLeg = { V(0.8, 0.85, 0.8), V(-0.4, -0.645, 0), "secondary", "LowerTorso" },
		LeftLowerLeg = { V(0.75, 0.85, 0.75), V(-0.4, -1.495, 0), "secondary", "LeftUpperLeg" },
		LeftFoot = { V(0.85, 0.28, 1.1), V(-0.4, -2.06, -0.1), "secondary", "LeftLowerLeg" },
		RightUpperLeg = { V(0.8, 0.85, 0.8), V(0.4, -0.645, 0), "secondary", "LowerTorso" },
		RightLowerLeg = { V(0.75, 0.85, 0.75), V(0.4, -1.495, 0), "secondary", "RightUpperLeg" },
		RightFoot = { V(0.85, 0.28, 1.1), V(0.4, -2.06, -0.1), "secondary", "RightLowerLeg" },
	},
	-- Eyes sit on both +-X faces, slightly toward the front (-Z), so the +Z side camera sees one in profile.
	eye = {
		size = V(0.04, 0.32, 0.24),
		offset = V(0.58, 0.1, -0.18),
		glintSize = V(0.02, 0.1, 0.08),
		glintOffset = V(0.02, 0.08, -0.06),
		color = "#14141C",
		glintColor = "#FFFFFF",
	},
	hair = {
		messy = {
			{ V(1.2, 0.3, 1.2), V(0, 0.54, 0) },
			{ V(0.38, 0.44, 0.38), V(-0.4, 0.7, -0.25), nil, nil, V(R(-20), 0, R(25)), true },
			{ V(0.38, 0.48, 0.38), V(0.02, 0.76, -0.3), nil, nil, V(R(-22), 0, 0), true },
			{ V(0.38, 0.44, 0.38), V(0.42, 0.7, -0.25), nil, nil, V(R(-20), 0, R(-25)), true },
		},
		short = {
			{ V(1.18, 0.28, 1.18), V(0, 0.53, 0) },
			{ V(0.28, 0.4, 0.88), V(-0.55, 0.3, 0) },
			{ V(0.28, 0.4, 0.88), V(0.55, 0.3, 0) },
			{ V(0.34, 0.3, 0.4), V(0, 0.66, -0.44), nil, nil, V(R(-20), 0, 0), true },
		},
		spiky = {
			{ V(1.16, 0.26, 1.16), V(0, 0.52, 0) },
			{ V(0.34, 0.56, 0.34), V(-0.44, 0.73, -0.18), nil, nil, V(R(-15), 0, R(28)), true },
			{ V(0.36, 0.62, 0.36), V(0, 0.8, -0.26), nil, nil, V(R(-15), 0, 0), true },
			{ V(0.34, 0.56, 0.34), V(0.44, 0.73, -0.18), nil, nil, V(R(-15), 0, R(-28)), true },
			{ V(0.3, 0.46, 0.3), V(0, 0.66, 0.44), nil, nil, V(R(25), 0, 0), true },
		},
		spiky_tilt = {
			{ V(1.16, 0.26, 1.16), V(0, 0.52, 0) },
			{ V(0.34, 0.54, 0.34), V(-0.42, 0.7, -0.15), nil, nil, V(R(-10), 0, R(38)), true },
			{ V(0.34, 0.56, 0.34), V(0, 0.76, -0.2), nil, nil, V(R(-10), 0, R(12)), true },
			{ V(0.34, 0.54, 0.34), V(0.42, 0.7, -0.15), nil, nil, V(R(-10), 0, R(-15)), true },
			{ V(0.3, 0.44, 0.3), V(0, 0.62, 0.44), nil, nil, V(R(28), 0, 0), true },
		},
		spiky_up = {
			{ V(1.18, 0.26, 1.18), V(0, 0.52, 0) },
			{ V(0.32, 0.58, 0.32), V(-0.44, 0.74, -0.14), nil, nil, V(0, 0, R(20)), true },
			{ V(0.34, 0.62, 0.34), V(-0.1, 0.8, -0.22), nil, nil, V(R(-8), 0, R(6)), true },
			{ V(0.34, 0.62, 0.34), V(0.28, 0.8, -0.22), nil, nil, V(R(-8), 0, R(-6)), true },
			{ V(0.3, 0.46, 0.3), V(0, 0.66, 0.44), nil, nil, V(R(26), 0, 0), true },
		},
		undercut = {
			{ V(1.16, 0.22, 1.16), V(0, 0.5, 0) },
			{ V(0.42, 0.3, 0.8), V(-0.38, 0.64, -0.2), nil, nil, V(R(-12), 0, R(14)), true },
			{ V(0.46, 0.34, 0.56), V(0.12, 0.67, -0.26), nil, nil, V(R(-16), 0, R(-10)), true },
			{ V(0.28, 0.32, 0.86), V(0, 0.4, 0.5) },
		},
	},
	outfit = {
		haori = {
			{ V(1.55, 1.18, 0.12), V(0, -0.05, -0.54), "primary" },
			{ V(1.72, 1.32, 0.12), V(0, -0.1, 0.54), "primary" },
		},
		vest = {
			{ V(0.55, 1.05, 0.12), V(-0.55, -0.05, -0.54), "primary" },
			{ V(0.55, 1.05, 0.12), V(0.55, -0.05, -0.54), "primary" },
			{ V(1.6, 0.9, 0.12), V(0, 0.05, 0.54), "primary" },
		},
		tracksuit = {
			{ V(0.12, 1.05, 0.06), V(-0.7, -0.05, -0.56), "secondary" },
			{ V(0.12, 1.05, 0.06), V(0.7, -0.05, -0.56), "secondary" },
			{ V(0.1, 1.05, 0.06), V(0, -0.05, -0.57), "accent" },
		},
		uniform = {
			{ V(1.05, 0.34, 0.9), V(0, 0.68, 0), "secondary" },
			{ V(0.14, 0.95, 0.06), V(-0.25, -0.05, -0.56), "secondary" },
			{ V(0.14, 0.95, 0.06), V(0.25, -0.05, -0.56), "secondary" },
		},
		shirt = {
			{ V(1.8, 0.22, 1.1), V(0, -0.05, 0), "secondary", "LowerTorso" },
			{ V(1.0, 0.14, 0.6), V(0, 0.6, -0.05), "accent" },
		},
		bare = {},
		coat = {
			{ V(1.7, 2.0, 0.12), V(0, -0.75, 0.56), "primary", "LowerTorso" },
			{ V(1.8, 0.22, 1.1), V(0, -0.05, 0), "secondary", "LowerTorso" },
		},
		kimono = {
			{ V(1.7, 1.2, 0.12), V(0, -0.05, -0.54), "primary" },
			{ V(1.85, 0.26, 1.15), V(0, -0.05, 0), "secondary", "LowerTorso" },
			{ V(1.0, 0.14, 0.65), V(0, 0.6, -0.05), "secondary" },
		},
	},
	-- Alternating thin panels laid over the haori.
	patterns = {
		check = {
			{ V(0.62, 0.14, 0.05), V(-0.4, -0.32, -0.62), "secondary" },
			{ V(0.62, 0.14, 0.05), V(0.4, 0.2, -0.62), "secondary" },
		},
		triangle = {
			{ V(0.42, 0.32, 0.05), V(-0.4, -0.2, -0.62), "secondary", nil, V(0, 0, R(45)), true },
			{ V(0.42, 0.32, 0.05), V(0.4, 0.2, -0.62), "secondary", nil, V(0, 0, R(-45)), true },
		},
	},
	headwear = {
		straw_hat = {
			{ V(2.2, 0.1, 2.2), V(0, 0.62, 0), "accent", nil, DISC, false, true },
			{ V(1.05, 0.45, 1.05), V(0, 0.85, 0), "primary" },
			{ V(1.1, 0.1, 1.1), V(0, 0.7, 0), "secondary" },
		},
		cowboy_hat = {
			{ V(1.9, 0.1, 1.7), V(0, 0.6, 0), "secondary", nil, DISC, false, true },
			{ V(1.0, 0.5, 1.0), V(0, 0.85, 0), "secondary" },
			{ V(1.04, 0.1, 1.04), V(0, 0.66, 0), "accent" },
		},
		headband = {
			{ V(1.18, 0.16, 1.18), V(0, 0.3, 0), "accent" },
			{ V(0.24, 0.24, 0.28), V(0, 0.3, 0.68), "accent" },
		},
		mask = {
			{ V(1.16, 0.42, 1.16), V(0, -0.28, 0), "secondary" },
		},
		blindfold = {
			{ V(1.18, 0.3, 1.18), V(0, 0.12, 0), "secondary" },
			{ V(1.2, 0.06, 1.2), V(0, 0.28, 0), "accent" },
		},
		hood = {
			{ V(1.32, 1.28, 0.95), V(0, 0.05, 0.28), "accent" },
			{ V(1.15, 0.28, 1.0), V(0, -0.55, 0.05), "accent", "UpperTorso" },
		},
	},
	-- One spec per side; each is mirrored to both +-X faces so either run direction reads from +Z.
	marks = {
		scar = {
			{ V(0.03, 0.32, 0.06), V(0.58, 0.02, -0.06), "secondary", nil, V(0, 0, R(-20)) },
		},
		whiskers = {
			{ V(0.03, 0.04, 0.3), V(0.58, -0.18, -0.22), "secondary" },
		},
		eye_lines = {
			{ V(0.03, 0.05, 0.28), V(0.58, -0.06, -0.18), "accent" },
		},
		glow_eyes = {
			{ V(0.03, 0.22, 0.16), V(0.59, 0.1, -0.18), "accent" },
		},
		curse_marks = {
			{ V(0.03, 0.06, 0.22), V(0.58, 0.32, -0.16), "accent" },
			{ V(0.03, 0.06, 0.22), V(0.58, -0.2, -0.16), "accent" },
		},
	},
	weapon = {
		katana = {
			bladeSize = V(0.08, 1.8, 0.16),
			hiltSize = V(0.12, 0.4, 0.12),
			handBladeOffset = V(0, 0.9, -0.35),
			handBladeRot = V(R(-30), 0, 0),
			handHiltOffset = V(0, -0.05, -0.05),
			handHiltRot = V(R(-30), 0, 0),
			mouthBladeOffset = V(0, 0.15, -0.62),
			mouthHiltOffset = V(0.98, 0.15, -0.62),
			rot90 = V(0, 0, R(90)),
		},
		dagger = {
			bladeSize = V(0.06, 0.75, 0.12),
			hiltSize = V(0.1, 0.22, 0.1),
			handBladeOffset = V(0, 0.42, -0.18),
			handBladeRot = V(R(-30), 0, 0),
			handHiltOffset = V(0, 0, -0.02),
			handHiltRot = V(R(-30), 0, 0),
		},
	},
	aura = {
		rate = 24,
		lifetime = NumberRange.new(0.3, 0.7),
		size = NumberSequence.new(0.32),
		speed = NumberRange.new(1, 3),
		spread = Vector2.new(55, 55),
		acceleration = V(0, 2, 0),
		transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.2),
			NumberSequenceKeypoint.new(1, 1),
		}),
	},
}

local function newPart(model, name, size, className)
	local part = Instance.new(className or "Part")
	part.Name = name
	part.Size = size
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Massless = true
	part.Material = Enum.Material.SmoothPlastic
	part.Parent = model
	return part
end

-- spec[5] is a Vector3 of Euler angles in radians.
local function rotation(angles)
	return if angles then CFrame.Angles(angles.X, angles.Y, angles.Z) else CFrame.identity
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

local function addSpec(model, name, spec, parent, color)
	local part = newPart(model, name, spec[1], if spec[6] then "WedgePart" else "Part")
	if spec[7] then
		part.Shape = Enum.PartType.Cylinder
	end
	part.Color = color
	join("Weld", parent, part, CFrame.new(spec[2]) * rotation(spec[5]), CFrame.identity)
	return part
end

local function addMirrorSpec(model, name, spec, parent, color)
	for _, side in { -1, 1 } do
		local offset = spec[2]
		local part = newPart(model, name, spec[1])
		part.Color = color
		join("Weld", parent, part, CFrame.new(offset.X * side, offset.Y, offset.Z) * rotation(spec[5]), CFrame.identity)
	end
end

local function addWeapon(model, spec, parent, bladeCf, hiltCf, color)
	local blade = newPart(model, "Blade", spec.bladeSize)
	blade.Color = color
	blade.Material = Enum.Material.Neon
	join("Weld", parent, blade, bladeCf, CFrame.identity)
	local hilt = newPart(model, "Hilt", spec.hiltSize)
	hilt.Color = Color3.fromHex(LOOK.plain.secondary)
	join("Weld", parent, hilt, hiltCf, CFrame.identity)
end

local HeroRig = {}

function HeroRig.build(heroId, opts)
	opts = opts or {}
	local hero = Heroes[heroId]
	local palette = if hero then hero.palette else LOOK.plain
	local look = if hero and hero.look then hero.look else LOOK.fallbackLook
	local rarity = if hero then hero.rarity else 0

	local model = Instance.new("Model")
	model.Name = "Hero"
	local root = newPart(model, "HumanoidRootPart", LOOK.rootSize)
	root.Transparency = 1
	root.Anchored = true
	model.PrimaryPart = root

	local rig = { model = model, root = root, joints = {}, rest = {}, parts = {}, tracks = {} }
	for name, spec in LOOK.body do
		local part = newPart(model, name, spec[1])
		part.Color = Color3.fromHex(palette[spec[3]])
		rig.parts[name] = part
	end
	for name, spec in LOOK.body do
		local parent = if spec[4] == "HumanoidRootPart" then root else rig.parts[spec[4]]
		local parentOffset = if spec[4] == "HumanoidRootPart" then Vector3.zero else LOOK.body[spec[4]][2]
		local c1 = V(0, spec[1].Y / 2, 0) -- limb pivots at its top, like R15
		local c0 = CFrame.new(spec[2] - parentOffset + c1)
		rig.joints[name] = join("Motor6D", parent, rig.parts[name], c0, CFrame.new(c1))
		rig.rest[name] = c0
	end

	local head = rig.parts.Head
	local iris = Color3.fromHex(look.eye and look.eye.color or LOOK.eye.color)
	for _, side in { -1, 1 } do
		local eye = newPart(model, "Eye", LOOK.eye.size)
		eye.Color = iris
		join("Weld", head, eye, CFrame.new(LOOK.eye.offset.X * side, LOOK.eye.offset.Y, LOOK.eye.offset.Z), CFrame.identity)
		local glint = newPart(model, "Glint", LOOK.eye.glintSize)
		glint.Color = Color3.fromHex(LOOK.eye.glintColor)
		glint.Material = Enum.Material.Neon
		join("Weld", eye, glint, CFrame.new(LOOK.eye.glintOffset.X * side, LOOK.eye.glintOffset.Y, LOOK.eye.glintOffset.Z), CFrame.identity)
	end

	local hair = LOOK.hair[look.hair and look.hair.style] or LOOK.hair.short
	local hairColor = Color3.fromHex(if look.hair and look.hair.color then look.hair.color else LOOK.fallbackLook.hair.color)
	for i, spec in hair do
		addSpec(model, "Hair" .. i, spec, head, hairColor)
	end

	local outfit = LOOK.outfit[look.outfit] or {}
	for i, spec in outfit do
		local anchor = rig.parts[spec[4] or "UpperTorso"]
		addSpec(model, "Outfit" .. i, spec, anchor, Color3.fromHex(palette[spec[3] or "primary"]))
	end
	if look.pattern then
		for i, spec in LOOK.patterns[look.pattern] or {} do
			addSpec(model, "Pattern" .. i, spec, rig.parts[spec[4] or "UpperTorso"], Color3.fromHex(palette[spec[3] or "secondary"]))
		end
	end

	if look.headwear then
		for i, spec in LOOK.headwear[look.headwear] or {} do
			local anchor = rig.parts[spec[4] or "Head"]
			addSpec(model, "Headwear" .. i, spec, anchor, Color3.fromHex(palette[spec[3] or "accent"]))
		end
	end
	if look.marks then
		for i, spec in LOOK.marks[look.marks] or {} do
			addMirrorSpec(model, "Mark" .. i, spec, head, Color3.fromHex(palette[spec[3] or "accent"]))
		end
	end

	local weapon = look.weapon or LOOK.fallbackLook.weapon
	local weaponSpec = LOOK.weapon[weapon.kind]
	if weaponSpec and weapon.count and weapon.count > 0 then
		local handBlade = CFrame.new(weaponSpec.handBladeOffset) * rotation(weaponSpec.handBladeRot)
		local handHilt = CFrame.new(weaponSpec.handHiltOffset) * rotation(weaponSpec.handHiltRot)
		local placements = {
			{ rig.parts.RightHand, handBlade, handHilt },
		}
		if weapon.count >= 2 then
			placements[2] = { rig.parts.LeftHand, handBlade, handHilt }
		end
		if weapon.kind == "katana" and weapon.count >= 3 then
			placements[3] = {
				head,
				CFrame.new(weaponSpec.mouthBladeOffset) * rotation(weaponSpec.rot90),
				CFrame.new(weaponSpec.mouthHiltOffset) * rotation(weaponSpec.rot90),
			}
		end
		local color = Color3.fromHex(palette.accent)
		for i = 1, math.min(weapon.count, #placements) do
			addWeapon(model, weaponSpec, placements[i][1], placements[i][2], placements[i][3], color)
		end
	end

	rig.shadow = newPart(model, "Shadow", LOOK.shadow.size)
	rig.shadow.Shape = Enum.PartType.Cylinder
	rig.shadow.Color = Color3.fromHex(LOOK.shadow.color)
	rig.shadow.Transparency = LOOK.shadow.transparency
	join("Weld", root, rig.shadow, CFrame.new(0, -LOOK.rootY + LOOK.shadow.lift, 0) * LOOK.disc, CFrame.identity)

	rig.rim = newPart(model, "Rim", LOOK.rim.size)
	rig.rim.Shape = Enum.PartType.Cylinder
	rig.rim.Material = Enum.Material.Neon
	rig.rim.Color = Color3.fromHex(palette.accent)
	rig.rim.Transparency = if rarity >= LOOK.rim.minRarity then 0 else 1
	join("Weld", root, rig.rim, CFrame.new(0, -LOOK.rootY + LOOK.rim.lift, 0) * LOOK.disc, CFrame.identity)

	local aura = Instance.new("ParticleEmitter")
	aura.Color = ColorSequence.new(Color3.fromHex(if look.aura then look.aura else palette.accent))
	aura.Rate = LOOK.aura.rate
	aura.Lifetime = LOOK.aura.lifetime
	aura.Size = LOOK.aura.size
	aura.Speed = LOOK.aura.speed
	aura.SpreadAngle = LOOK.aura.spread
	aura.Acceleration = LOOK.aura.acceleration
	aura.Transparency = LOOK.aura.transparency
	aura.Enabled = false
	aura.Parent = rig.parts.LowerTorso
	rig.aura = aura
	function rig.setAura(on)
		aura.Enabled = on == true
	end

	local controller = Instance.new("AnimationController")
	local animator = Instance.new("Animator")
	animator.Parent = controller
	controller.Parent = model

	if opts.parent then
		model.Parent = opts.parent
	end
	return rig
end

function HeroRig.selfTest()
	for heroId in Heroes do
		local rig = HeroRig.build(heroId)
		assert(rig.model:IsA("Model") and rig.model.PrimaryPart == rig.root, "HeroRig.selfTest: model and root")
		assert(rig.root.Anchored and not rig.root.CanCollide, "HeroRig.selfTest: root is anchored and non-solid")
		assert(rig.aura ~= nil and not rig.aura.Enabled, "HeroRig.selfTest: aura disabled by default")
		rig.setAura(true)
		assert(rig.aura.Enabled, "HeroRig.selfTest: setAura(true)")
		rig.setAura(false)
		assert(not rig.aura.Enabled, "HeroRig.selfTest: setAura(false)")
		local controller = rig.model:FindFirstChildOfClass("AnimationController")
		assert(controller and controller:FindFirstChildOfClass("Animator"), "HeroRig.selfTest: AnimationController + Animator")

		local parts = 0
		for name in LOOK.body do
			assert(rig.parts[name] ~= nil, "HeroRig.selfTest: body part " .. name)
		end
		for name, joint in rig.joints do
			assert(joint:IsA("Motor6D") and rig.rest[name] == joint.C0, "HeroRig.selfTest: R15 Motor6D joint " .. name)
		end
		for _, obj in rig.model:GetDescendants() do
			if obj:IsA("BasePart") then
				parts += 1
				assert(not obj.CanCollide and not obj.CanQuery and not obj.CanTouch, "HeroRig.selfTest: non-solid part " .. obj.Name)
				assert(not obj.CastShadow and obj.Massless, "HeroRig.selfTest: no shadow, massless " .. obj.Name)
			end
		end
		assert(parts <= 35, "HeroRig.selfTest: part budget for " .. heroId .. " = " .. parts)
		-- Joints only move parts inside workspace, so place head and feet through the joint chain by hand.
		local function world(part)
			for _, joint in rig.model:GetDescendants() do
				if joint:IsA("JointInstance") and joint.Part1 == part then
					return world(joint.Part0) * joint.C0 * joint.C1:Inverse()
				end
			end
			return part.CFrame
		end
		local head = rig.parts.Head
		local top = world(head).Position.Y + head.Size.Y / 2
		local foot = rig.parts.LeftFoot
		local bottom = world(foot).Position.Y - foot.Size.Y / 2
		local height = top - bottom
		assert(height >= 4.5 and height <= 5.6, "HeroRig.selfTest: height for " .. heroId .. " = " .. height)
		rig.model:Destroy()
	end
end

return HeroRig
