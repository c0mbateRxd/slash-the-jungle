-- The player's own R15 character is their lead hero (owner override 2026-12-23): Heroes[id].avatar is applied as a
-- HumanoidDescription on spawn and whenever LeadHeroId changes, then the upright lock is enforced.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Heroes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Heroes"))

local APPLY_TRIES = 2 -- one retry
local APPEARANCE_FALLBACK = "#F2C9A0" -- hero without avatar.skin keeps a neutral skin tone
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
	local desc = HeroMorph.describe(player:GetAttribute("LeadHeroId"))
	if not humanoid or not desc then
		return
	end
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

function HeroMorph.selfTest()
	assert(HeroMorph.describe("no_such_hero") == nil, "HeroMorph.selfTest: unknown hero")
	for id, hero in Heroes do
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
