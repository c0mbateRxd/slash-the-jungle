-- The player's own R15 character is their lead hero (owner override 2026-12-23): on spawn and whenever LeadHeroId
-- changes it is dressed from the R6 template ReplicatedStorage.Assets.Heroes.<id> (saved in the place), or from
-- Heroes[id].avatar as a HumanoidDescription when there is no template. Then the upright lock is enforced.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Heroes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Heroes"))

local APPLY_TRIES = 2 -- one retry
local APPEARANCE_FALLBACK = "#F2C9A0" -- hero without avatar.skin keeps a neutral skin tone
local PART_TAG = "HeroMorphPart"
-- Template part names that are a weapon the client already draws (Assets.Weapons). Fragments match anywhere in the name;
-- words match whole words only, so "elbow" or "bowtie" stay.
local WEAPON_FRAGMENTS = { "sword", "katana", "blade", "sheath", "scabbard", "odachi", "dagger", "scythe", "spear", "gauntlet" }
local WEAPON_WORDS = { "bow", "staff", "chain", "fan", "kick", "kicks", "quiver", "quarterstaff" }
local R15_PART = { -- R6 template part -> the player's R15 part
	Head = "Head",
	Torso = "UpperTorso",
	["Left Arm"] = "LeftUpperArm",
	["Right Arm"] = "RightUpperArm",
	["Left Leg"] = "LeftUpperLeg",
	["Right Leg"] = "RightUpperLeg",
	HumanoidRootPart = "HumanoidRootPart",
}
local DISABLED_STATES = {
	Enum.HumanoidStateType.FallingDown,
	Enum.HumanoidStateType.Ragdoll,
	Enum.HumanoidStateType.PlatformStanding,
	Enum.HumanoidStateType.Climbing,
	Enum.HumanoidStateType.Swimming,
}

local HeroMorph = {}
local applying = {} -- [player] = true while an apply runs
local dirty = {} -- [player] = true when the lead changed during an apply

-- Config -> description. Missing avatar fields are left at the HumanoidDescription defaults.
function HeroMorph.describe(heroId)
	local hero = Heroes[heroId]
	local avatar = hero and hero.avatar
	if not avatar then
		return nil
	end
	local desc = Instance.new("HumanoidDescription")
	local skin = Color3.fromHex(avatar.skin or APPEARANCE_FALLBACK)
	desc.HeadColor, desc.TorsoColor = skin, skin
	desc.LeftArmColor, desc.RightArmColor = skin, skin
	desc.LeftLegColor, desc.RightLegColor = skin, skin
	if avatar.shirt then
		desc.Shirt = avatar.shirt
	end
	if avatar.pants then
		desc.Pants = avatar.pants
	end
	if avatar.face then
		desc.Face = avatar.face
	end
	if avatar.accessories and #avatar.accessories > 0 then
		-- shortcut: every id goes in HatAccessory; the engine attaches each by its own attachment, so the slot name is cosmetic.
		desc.HatAccessory = table.concat(avatar.accessories, ",")
	end
	return desc
end

function HeroMorph.template(heroId)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local folder = assets and assets:FindFirstChild("Heroes")
	return folder and heroId and folder:FindFirstChild(heroId)
end

local function isJoint(item)
	return item:IsA("JointInstance") or item:IsA("WeldConstraint")
end

-- The templates name their head "hhead" and similar: it is the non-limb part on the torso's Motor6D.
local function templateHead(template)
	local head = template:FindFirstChild("Head")
	if head then
		return head
	end
	for _, joint in template:GetDescendants() do
		if joint:IsA("Motor6D") and joint.Part0 and joint.Part0.Name == "Torso" and joint.Part1 and not R15_PART[joint.Part1.Name] then
			return joint.Part1
		end
	end
	return nil
end

-- [template part] = the R6 limb name it hangs from, following the joints outward from the limbs.
local function partOwners(template, head)
	local owners = {}
	for name in R15_PART do
		local limb = template:FindFirstChild(name)
		if limb then
			owners[limb] = name
		end
	end
	if head then
		owners[head] = "Head"
	end
	local joints = {}
	for _, item in template:GetDescendants() do
		if isJoint(item) and item.Part0 and item.Part1 then
			table.insert(joints, item)
		end
	end
	local grew = true
	while grew do
		grew = false
		for _, joint in joints do
			local a, b = joint.Part0, joint.Part1
			if owners[a] and not owners[b] then
				owners[b], grew = owners[a], true
			elseif owners[b] and not owners[a] then
				owners[a], grew = owners[b], true
			end
		end
	end
	return owners
end

local function clearParts(character)
	for _, item in character:GetChildren() do
		if CollectionService:HasTag(item, PART_TAG) then
			item:Destroy()
		end
	end
end

-- Hair, capes, weapons: every template part that is not a limb, welded at its offset from the template's limb.
local function isWeaponPart(part)
	local lowerName = part.Name:lower()
	for _, fragment in WEAPON_FRAGMENTS do
		if lowerName:find(fragment) then
			return true
		end
	end
	for _, word in WEAPON_WORDS do
		if lowerName:find("%f[%a]" .. word .. "%f[%A]") then
			return true
		end
	end
	return false
end

local function addParts(character, template, head)
	local owners = partOwners(template, head)
	for _, source in template:GetDescendants() do
		if not source:IsA("BasePart") or source == head or (source.Parent == template and R15_PART[source.Name]) then
			continue
		end
		-- The template's own sword/sheath would hang off the hip; the player holds BladeVisual's weapon instead.
		if isWeaponPart(source) then
			continue
		end
		local limbName = owners[source] or "Head" -- the few unjointed parts are all hair
		local from = if limbName == "Head" then head else template:FindFirstChild(limbName)
		local to = character:FindFirstChild(R15_PART[limbName])
		if not from or not to then
			continue
		end
		local part = source:Clone()
		for _, item in part:GetDescendants() do
			if item:IsA("BasePart") or isJoint(item) then
				item:Destroy()
			end
		end
		part.Anchored = false
		part.Massless = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.CFrame = to.CFrame * from.CFrame:ToObjectSpace(source.CFrame)
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = to, part
		weld.Parent = part
		CollectionService:AddTag(part, PART_TAG)
		part.Parent = character
	end
end

local function bodyColorsOf(template, head)
	local existing = template:FindFirstChildOfClass("BodyColors")
	if existing then
		return existing:Clone()
	end
	-- Most templates colour their parts directly.
	local colors = Instance.new("BodyColors")
	local function copy(property, part)
		if part then
			colors[property] = part.Color
		end
	end
	copy("HeadColor3", head)
	copy("TorsoColor3", template:FindFirstChild("Torso"))
	copy("LeftArmColor3", template:FindFirstChild("Left Arm"))
	copy("RightArmColor3", template:FindFirstChild("Right Arm"))
	copy("LeftLegColor3", template:FindFirstChild("Left Leg"))
	copy("RightLegColor3", template:FindFirstChild("Right Leg"))
	return colors
end

function HeroMorph.dress(character, template)
	clearParts(character)
	for _, item in character:GetChildren() do
		if item:IsA("Accessory") or item:IsA("Shirt") or item:IsA("Pants") or item:IsA("ShirtGraphic") or item:IsA("BodyColors") then
			item:Destroy()
		end
	end
	local head = templateHead(template)
	local characterHead = character:FindFirstChild("Head")
	if characterHead then
		for _, item in characterHead:GetChildren() do
			if item:IsA("Decal") then
				item:Destroy()
			end
		end
		for _, item in if head then head:GetChildren() else {} do
			if item:IsA("Decal") then
				item:Clone().Parent = characterHead
			end
		end
	end
	for _, item in template:GetChildren() do
		if item:IsA("Shirt") or item:IsA("Pants") then
			item:Clone().Parent = character
		end
	end
	bodyColorsOf(template, head).Parent = character
	addParts(character, template, head)
	-- Roblox's default R15 head is a dynamic head that ignores face Decals: show the template's classic head over it.
	if head and characterHead and characterHead:IsA("BasePart") then
		local classic = head:Clone()
		classic.Name = "HeroHead"
		for _, item in classic:GetChildren() do
			if not (item:IsA("Decal") or item:IsA("DataModelMesh")) then
				item:Destroy()
			end
		end
		classic.Anchored = false
		classic.Massless = true
		classic.CanCollide = false
		classic.CanTouch = false
		classic.CanQuery = false
		classic.CastShadow = false
		classic.CFrame = characterHead.CFrame
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = characterHead, classic
		weld.Parent = classic
		CollectionService:AddTag(classic, PART_TAG)
		classic.Parent = character
		characterHead.Transparency = 1
	end
end

local function lock(character, humanoid)
	humanoid.UseJumpPower = false
	for _, state in DISABLED_STATES do
		humanoid:SetStateEnabled(state, false)
	end
	for _, item in character:GetChildren() do
		if item:IsA("Accessory") then
			local handle = item:FindFirstChild("Handle")
			if handle and handle:IsA("BasePart") then
				handle.Massless = true
				handle.CanCollide = false
				handle.CanTouch = false
				handle.CanQuery = false
				handle.CastShadow = false
			end
		end
	end
end

local function apply(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local heroId = player:GetAttribute("LeadHeroId")
	if not humanoid then
		return
	end
	local template = HeroMorph.template(heroId)
	if template then
		HeroMorph.dress(character, template)
		lock(character, humanoid)
		return
	end
	local desc = HeroMorph.describe(heroId)
	if not desc then
		return
	end
	clearParts(character)
	-- ApplyDescription can reset these; Lane owns the values, so put back what it set.
	local walkSpeed, jumpHeight, hipHeight = humanoid.WalkSpeed, humanoid.JumpHeight, humanoid.HipHeight
	local ok = false
	for _ = 1, APPLY_TRIES do
		ok = pcall(humanoid.ApplyDescription, humanoid, desc)
		if ok then
			break
		end
	end
	desc:Destroy()
	if not ok then
		warn("HeroMorph: ApplyDescription failed for " .. player.Name)
		return
	end
	if humanoid.Parent then
		humanoid.WalkSpeed, humanoid.JumpHeight, humanoid.HipHeight = walkSpeed, jumpHeight, hipHeight
		lock(character, humanoid)
	end
end

-- One apply at a time per player; a change during an apply runs one more afterwards.
local function request(player)
	if applying[player] then
		dirty[player] = true
		return
	end
	applying[player] = true
	repeat
		dirty[player] = nil
		apply(player)
	until not dirty[player] or player.Parent ~= Players
	applying[player] = nil
end

local function onCharacter(player)
	if not player:HasAppearanceLoaded() then
		player.CharacterAppearanceLoaded:Wait() -- the default look would overwrite ours
	end
	request(player)
end

local function watch(player)
	player.CharacterAdded:Connect(function()
		onCharacter(player)
	end)
	player:GetAttributeChangedSignal("LeadHeroId"):Connect(function()
		request(player)
	end)
	if player.Character then
		task.spawn(onCharacter, player)
	end
end

function HeroMorph.start()
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		applying[player], dirty[player] = nil, nil
	end)
end

-- Dresses a stand-in R15 character twice: clothing and colours arrive, nothing stacks up.
local function testDress(id, template)
	local character = Instance.new("Model")
	for _, name in R15_PART do
		local part = Instance.new("Part")
		part.Name = name
		part.Parent = character
	end
	Instance.new("Accessory").Parent = character
	HeroMorph.dress(character, template)
	local count = #character:GetChildren()
	HeroMorph.dress(character, template)
	assert(#character:GetChildren() == count, "HeroMorph.selfTest: re-dress stacks on " .. id)
	assert(not character:FindFirstChildOfClass("Accessory"), "HeroMorph.selfTest: accessory left on " .. id)
	assert(character:FindFirstChildOfClass("BodyColors"), "HeroMorph.selfTest: body colors on " .. id)
	assert(
		(character:FindFirstChildOfClass("Shirt") ~= nil) == (template:FindFirstChildOfClass("Shirt") ~= nil),
		"HeroMorph.selfTest: shirt on " .. id
	)
	local extras = 0
	for _, item in template:GetDescendants() do
		if
			item:IsA("BasePart")
			and item ~= templateHead(template)
			and not (item.Parent == template and R15_PART[item.Name])
			and not isWeaponPart(item)
		then
			extras += 1
		end
	end
	local added = 0
	for _, item in character:GetChildren() do
		if CollectionService:HasTag(item, PART_TAG) and item.Name ~= "HeroHead" then
			added += 1
		end
	end
	assert(added == extras, "HeroMorph.selfTest: extra parts on " .. id)
	character:Destroy()
end

function HeroMorph.selfTest()
	assert(HeroMorph.describe("no_such_hero") == nil, "HeroMorph.selfTest: unknown hero")
	for id, hero in Heroes do
		local template = HeroMorph.template(id)
		if template then
			testDress(id, template)
			continue
		end
		local avatar = hero.avatar
		local desc = HeroMorph.describe(id)
		if avatar then
			local skin = Color3.fromHex(avatar.skin or APPEARANCE_FALLBACK)
			assert(desc.HeadColor == skin and desc.LeftLegColor == skin, "HeroMorph.selfTest: skin on " .. id)
			assert(desc.Shirt == (avatar.shirt or 0) and desc.Pants == (avatar.pants or 0), "HeroMorph.selfTest: clothing on " .. id)
			assert(desc.HatAccessory == table.concat(avatar.accessories or {}, ","), "HeroMorph.selfTest: accessories on " .. id)
			desc:Destroy()
		else
			assert(desc == nil, "HeroMorph.selfTest: no avatar, no description")
		end
	end
end

return HeroMorph
