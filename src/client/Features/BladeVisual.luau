-- Player weapon visual (GDD 17): the lead hero's Assets.Weapons.<weaponId> model held in hand (or both hands, or feet),
-- with a palette Trail and a swing tilt. Visual only: no damage, HP, coins or server state is read or changed here.
-- One clone set per character, rebuilt only when the character or its LeadHeroId changes (never per frame or per hit).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Heroes = require(Shared:WaitForChild("Config"):WaitForChild("Heroes"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Client = script.Parent.Parent -- Features/ sits inside Client
local ClientState = require(Client:WaitForChild("ClientState"))
local Audio = require(Client:WaitForChild("Audio"))
local LaneView = require(Client:WaitForChild("LaneView"))
local CombatFx = require(script.Parent:WaitForChild("CombatFx"))
local Theme = require(Client:WaitForChild("Theme"))

local localPlayer = Players.LocalPlayer

local TOKENS = Theme.blade

local folder = nil
local weapons = nil -- Assets.Weapons
local owners = {} -- player -> { items = { weapon item }, width }
local generation = {} -- player -> bumped on every detach, so a slow attach can tell it was cancelled
local swingStartAt = nil -- os.clock() of the swing in progress, nil when idle
local colours = {} -- hex -> Color3

local function colour(hex)
	local c = colours[hex]
	if not c then
		c = Color3.fromHex(hex)
		colours[hex] = c
	end
	return c
end

local function bladeLengthStuds(width)
	return TOKENS.baseLengthStuds + TOKENS.lengthPerStepStuds * (width - 1)
end

-- progress runs 0..1 over one swing; the blade rises to full tilt at the middle and returns.
local function tiltAt(progress)
	return math.sin(math.pi * progress) * TOKENS.swingTiltRad
end

local function widthOf(state)
	local upgrades = state.Upgrades
	return Formulas.cutWidth(if upgrades and upgrades.blade then upgrades.blade else 0)
end

-- Model:ScaleTo is absolute, so grow from the scale the template was saved at.
local function scaleFor(templateScale, width)
	return templateScale * bladeLengthStuds(width) / TOKENS.baseLengthStuds
end

-- Model space (tip +Z, edge +X) to limb space.
local function poseRotation(pose)
	return CFrame.Angles(pose.pitchRad, 0, 0) * CFrame.Angles(0, pose.yawRad, 0) * CFrame.Angles(0, 0, pose.rollRad)
end

-- The swing chops about the limb's X axis; returned in the joint's own frame for Motor6D.Transform.
local function swingTransform(rot, tilt)
	return rot:Inverse() * CFrame.Angles(-tilt, 0, 0) * rot
end

local function applySize(item, width)
	local joined = item.grip.Part0
	item.grip.Part0 = nil -- resizing a joined assembly would drag the character with it
	item.model:ScaleTo(scaleFor(item.templateScale, width))
	-- ScaleTo also scales joints and attachments, so write them after it.
	local attachment = item.limb:FindFirstChild(item.slot.attach)
	item.grip.C0 = CFrame.new((if attachment then attachment.Position else Vector3.zero) + TOKENS.gripOffsetStuds) * item.rot
	item.grip.C1 = item.gripAttachment.CFrame
	item.trail.Lifetime = TOKENS.trailBaseLifeS + TOKENS.trailLifePerStepS * (width - 1)
	item.grip.Part0 = joined
end

local function createItem(template, slot, limb, palette, width)
	local model = template:Clone()
	model.Name = "Blade"
	local root = model.PrimaryPart
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = false
			part.Massless = true
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
			part.CastShadow = false
		end
	end

	local trail = Instance.new("Trail")
	trail.Attachment0 = root:FindFirstChild("BladeGuard")
	trail.Attachment1 = root:FindFirstChild("BladeTip")
	trail.Color = ColorSequence.new(
		if palette then colour(palette.dark) else TOKENS.trailColor,
		if palette then colour(palette.core) else TOKENS.trailColor
	)
	trail.LightEmission = 1
	trail.Enabled = false
	trail.Parent = root

	-- Motor6D is a rigid joint whose Transform is the runtime channel for the swing tilt.
	-- A direct child of the model named "Grip": PlayerAnim looks it up there.
	local grip = Instance.new("Motor6D")
	grip.Name = "Grip"
	grip.Part1 = root
	grip.Parent = model

	local item = {
		model = model,
		grip = grip,
		trail = trail,
		limb = limb,
		slot = slot,
		rot = poseRotation(TOKENS.poses[slot.pose]),
		templateScale = model:GetScale(),
		gripAttachment = root:FindFirstChild("Grip"),
	}
	model:PivotTo(limb.CFrame)
	model.Parent = folder
	applySize(item, width)
	grip.Part0 = limb
	return item
end

local function detach(player)
	generation[player] = (generation[player] or 0) + 1
	local owner = owners[player]
	if owner then
		owners[player] = nil
		for _, item in owner.items do
			item.model:Destroy()
		end
	end
end

local function attach(player, character)
	detach(player)
	local gen = generation[player]
	local humanoid = character:WaitForChild("Humanoid")
	local r15 = humanoid.RigType == Enum.HumanoidRigType.R15
	local hero = Heroes[player:GetAttribute("LeadHeroId") or ""]
	local weaponId = hero and hero.weaponId or TOKENS.defaultWeapon
	local template = weapons and (weapons:FindFirstChild(weaponId) or weapons:FindFirstChild(TOKENS.defaultWeapon))
	if not (template and template:IsA("Model") and template.PrimaryPart) then
		warn("[blade] Assets.Weapons." .. weaponId .. " missing; no weapon shown")
		return
	end

	local mounts = TOKENS.mounts[weaponId] or TOKENS.defaultMounts
	local limbs = {}
	for i, key in mounts do
		limbs[i] = character:WaitForChild(TOKENS.slots[key][if r15 then "r15" else "r6"])
	end
	if generation[player] ~= gen or player.Character ~= character then
		return -- the character or the hero changed while we waited for its parts
	end

	local isLocal = player == localPlayer
	-- Other players' weapons stay at base size with no trail: their levels are not sent to this client.
	local width = if isLocal then widthOf(ClientState.get()) else 1
	local items = table.create(#mounts)
	for i, key in mounts do
		items[i] = createItem(template, TOKENS.slots[key], limbs[i], if hero then hero.vfxPalette else nil, width)
	end
	owners[player] = { items = items }
end

local function updateLocalSwing(owner, now)
	if swingStartAt and now - swingStartAt >= Theme.fx.swingDurationS then
		swingStartAt = nil
	end
	local tilt = if swingStartAt then tiltAt((now - swingStartAt) / Theme.fx.swingDurationS) else 0
	-- Trail only during a swing: always on, walking dragged a ribbon behind the hand (owner report 2026-12-23).
	local swinging = swingStartAt ~= nil
	for _, item in owner.items do
		if tilt ~= item.lastTilt then -- idle frames skip the joint write
			item.lastTilt = tilt
			item.grip.Transform = swingTransform(item.rot, tilt)
		end
		if item.trail.Enabled ~= swinging then
			item.trail.Enabled = swinging
		end
	end
end

local BladeVisual = {}

function BladeVisual.start()
	if folder then
		return
	end
	folder = Instance.new("Folder")
	folder.Name = "Blades"
	folder.Parent = Workspace
	local assets = ReplicatedStorage:WaitForChild("Assets", TOKENS.assetWaitS)
	weapons = assets and assets:WaitForChild("Weapons", TOKENS.assetWaitS)
	-- Swing only when LaneView really swings at a column or boss, not on a timer.
	LaneView.onSwing:Connect(function()
		swingStartAt = os.clock()
		Audio.play("katana_swing")
	end)

	local function watch(player)
		player.CharacterAdded:Connect(function(character)
			task.spawn(attach, player, character)
		end)
		player.CharacterRemoving:Connect(function()
			detach(player)
		end)
		player:GetAttributeChangedSignal("LeadHeroId"):Connect(function()
			if player.Character then
				task.spawn(attach, player, player.Character) -- swap the weapon only when the hero changes
			end
		end)
		if player.Character then
			task.spawn(attach, player, player.Character)
		end
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		detach(player)
		generation[player] = nil
	end)

	ClientState.Changed:Connect(function(_, patch)
		local owner = owners[localPlayer]
		if owner and patch.Upgrades then
			local width = widthOf(ClientState.get())
			for _, item in owner.items do
				applySize(item, width)
			end
		end
	end)

	RunService.Heartbeat:Connect(function(dt)
		if CombatFx.frozen() then
			-- Hit-stop: push the start forward so the tilt holds and the swing (and its trail) resumes where it was.
			if swingStartAt then
				swingStartAt = math.min(os.clock(), swingStartAt + dt)
			end
			return
		end
		local owner = owners[localPlayer]
		if owner then
			updateLocalSwing(owner, os.clock())
		end
	end)
end

function BladeVisual.selfTest()
	assert(bladeLengthStuds(1) == TOKENS.baseLengthStuds, "BladeVisual.selfTest: base length")
	assert(bladeLengthStuds(6) > bladeLengthStuds(1), "BladeVisual.selfTest: length must grow with width")
	assert(math.abs(tiltAt(0)) < 1e-9 and math.abs(tiltAt(1)) < 1e-9, "BladeVisual.selfTest: tilt must start and end at 0")
	assert(math.abs(tiltAt(0.5) - TOKENS.swingTiltRad) < 1e-9, "BladeVisual.selfTest: peak tilt at mid-swing")
	assert(math.abs(scaleFor(0.5, 1) - 0.5) < 1e-9, "BladeVisual.selfTest: width 1 keeps the saved scale")
	assert(scaleFor(0.5, 6) > scaleFor(0.5, 1), "BladeVisual.selfTest: scale follows width")
	local rot = poseRotation(TOKENS.poses.hand)
	local pointing = rot * Vector3.new(0, 0, 1)
	assert(pointing.Y > 0 and pointing.Z < 0, "BladeVisual.selfTest: blade points forward-up")
	assert((rot * Vector3.new(1, 0, 0)).Y < 0, "BladeVisual.selfTest: edge faces down")
	assert((rot * swingTransform(rot, TOKENS.swingTiltRad) * Vector3.new(0, 0, 1)).Y < pointing.Y, "BladeVisual.selfTest: swing chops down")
	assert(Formulas.cutWidth(0) == 1, "BladeVisual.selfTest: width 1 at level 0")
	for id, hero in Heroes do
		for _, key in TOKENS.mounts[hero.weaponId] or TOKENS.defaultMounts do
			local slot = TOKENS.slots[key]
			assert(slot and TOKENS.poses[slot.pose], "BladeVisual.selfTest: " .. id .. " mount " .. key)
		end
	end
end

return BladeVisual
