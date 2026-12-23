-- Soft contact discs under player characters, following pets and hub plot heroes, so nothing looks pasted on.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local Pools = require(Client:WaitForChild("Pools"))
local Theme = require(Client:WaitForChild("Theme"))

local S = Theme.shadow

local ContactShadows = {}

local active = {} -- [model] = { discs, ray }
local pool

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
-- Only solid ground: the drawn grass is non-queryable, the hidden Map floors under it collide at the same height.
-- shortcut: the DojoMat is non-queryable too and covers the disc; make it solid-for-rays in World if that shows.
params.RespectCanCollide = true

local function diameter(footprintStuds)
	return footprintStuds * S.footprintScale
end

local function createDisc(transparency)
	local disc = Instance.new("Part")
	disc.Name = "ContactShadow"
	disc.Shape = Enum.PartType.Cylinder
	disc.Material = Enum.Material.SmoothPlastic
	disc.Color = S.color
	disc.Transparency = transparency
	disc.Anchored = true
	disc.CanCollide = false
	disc.CanQuery = false
	disc.CanTouch = false
	disc.CastShadow = false
	disc.Parent = Workspace -- stays on in Low Graphics, or phones show floating characters
	return disc
end

local function createShadow()
	return { outer = createDisc(S.outerTransparency), inner = createDisc(S.innerTransparency) }
end

local function parkShadow(discs)
	Pools.parkPart(discs.outer)
	Pools.parkPart(discs.inner)
end

-- footprintStuds is the model's width on the ground; nil means a hero. Safe to call before start().
function ContactShadows.attach(model, footprintStuds)
	if active[model] then
		return
	end
	pool = pool or Pools.new(S.poolSize, createShadow, parkShadow)
	local discs = pool.acquire()
	if discs then
		local d = diameter(footprintStuds or S.heroFootprintStuds)
		discs.outer.Size = Vector3.new(S.thicknessStuds, d, d)
		discs.inner.Size = Vector3.new(S.thicknessStuds, d * S.innerScale, d * S.innerScale)
		active[model] = { discs = discs, ray = Vector3.new(0, -S.maxDropStuds, 0) }
	end
end

function ContactShadows.detach(model)
	local shadow = active[model]
	if shadow then
		active[model] = nil
		pool.release(shadow.discs)
	end
end

local FLAT = CFrame.Angles(0, 0, math.pi / 2) -- a cylinder's axis is X

local function update()
	for model, shadow in active do
		local at = model:GetPivot().Position
		local hit = Workspace:Raycast(at, shadow.ray, params)
		if hit then
			local y = hit.Position.Y + S.liftStuds
			shadow.discs.outer.CFrame = CFrame.new(at.X, y, at.Z) * FLAT
			shadow.discs.inner.CFrame = CFrame.new(at.X, y + S.layerGapStuds, at.Z) * FLAT
		else
			parkShadow(shadow.discs)
		end
	end
end

local function excludeCharacters()
	local characters = {}
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(characters, player.Character)
		end
	end
	params.FilterDescendantsInstances = characters
end

local function watch(player)
	local function added(character)
		excludeCharacters()
		ContactShadows.attach(character)
	end
	player.CharacterAdded:Connect(added)
	player.CharacterRemoving:Connect(ContactShadows.detach)
	if player.Character then
		added(player.Character)
	end
end

function ContactShadows.selfTest()
	assert(math.abs(diameter(10) - 10 * S.footprintScale) < 1e-6, "ContactShadows.selfTest: diameter")
	assert(diameter(S.heroFootprintStuds) < S.heroFootprintStuds, "ContactShadows.selfTest: disc inside footprint")
	assert(S.outerTransparency > S.innerTransparency, "ContactShadows.selfTest: outer disc is fainter")
	assert(S.layerGapStuds > S.thicknessStuds, "ContactShadows.selfTest: discs share no face")
end

function ContactShadows.start()
	if RunService:IsStudio() then
		ContactShadows.selfTest()
	end
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function(player)
		if player.Character then
			ContactShadows.detach(player.Character)
		end
	end)
	RunService.Heartbeat:Connect(update)
end

return ContactShadows
