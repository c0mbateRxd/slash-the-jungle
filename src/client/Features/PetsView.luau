-- Following pets: equipped pets trail every player with a critically damped spring follow and a bob, plus the hub
-- "Pets" window (buy, equip, reroll; tier odds and each pet's tier and pct). Server truth: ClientState
-- (Pets, EquippedPets uids) for the local window, Player attribute "EquippedPets" (comma ids) for drawing.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Economy = require(Config:WaitForChild("Economy"))
local PetConfig = require(Config:WaitForChild("Pets"))
local Strings = require(Config:WaitForChild("Strings"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Format = require(Shared:WaitForChild("Format"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SummonOdds = require(Shared:WaitForChild("SummonOdds"))

local Client = script.Parent.Parent
local ClientState = require(Client:WaitForChild("ClientState"))
local Audio = require(Client:WaitForChild("Audio"))
local MathUtil = require(Client:WaitForChild("MathUtil"))
local Pools = require(Client:WaitForChild("Pools"))
local Style = require(Client:WaitForChild("Style"))
local Theme = require(Client:WaitForChild("Theme"))
local HubMenu = require(script.Parent:WaitForChild("HubMenu"))
local ContactShadows = require(script.Parent:WaitForChild("ContactShadows"))

local LAYOUT = {
	poolPerPet = 8, -- clones kept per pet type; more wearers than this just skip the extra pet
	behindStuds = 3,
	sideStuds = 2,
	heightStuds = 2.5,
	bobStuds = 0.3,
	bobHz = 1.6,
	snapStuds = 40,
	maxDtS = 0.1,
	assetsWaitS = 10,
	buttonWidthPx = 96,
	iconPx = 40,
	badgePx = 28,
	cameraDistance = 2.4, -- x the model's longest side
	cameraFov = 40,
	cameraTilt = Vector3.new(0.6, 0.35, 1), -- direction from the model centre to the camera
}
local KIND_TEXT = { amber = "Amber", luck = "Luck", spore = "Spore", damage = "Damage", swing = "Swing speed", boss = "Boss damage" }
-- Formulas.petBuffs buckets in display order. armorPen is left out: nothing has armor.
local STATS = {
	{ "dmg", "damage" },
	{ "amber", "Amber" },
	{ "bossMult", "boss damage" },
	{ "sporeCap", "Spore cap" },
	{ "hazardResist", "hazard resist" },
	{ "luck", "luck" },
	{ "swingSpeed", "swing speed" },
	{ "critChance", "crit chance" },
}

local PetsView = {}

local pools = {} -- [petId] = pool of anchored clones
local wearers = {} -- [Player] = { key = comma string, pets = { { id, model, pos, vel } } }
local window, list, oddsLabel

local function prepareModel(model)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = true
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
			part.CastShadow = false
		end
	end
	return model
end

local function buildPools(assets)
	for id, item in PetConfig.items do
		local source = assets:FindFirstChild(item.model)
		if source then
			pools[id] = Pools.new(LAYOUT.poolPerPet, function()
				local clone = prepareModel(source:Clone())
				clone.Parent = workspace
				return clone
			end, function(model)
				model:PivotTo(Pools.PARK_CF)
			end)
		else
			warn("[pets] missing Assets.Pets." .. item.model)
		end
	end
end

local function release(wearer)
	for _, pet in wearer.pets do
		ContactShadows.detach(pet.model)
		pools[pet.id].release(pet.model)
	end
	table.clear(wearer.pets)
end

local function refresh(player)
	local wearer = wearers[player]
	if not wearer then
		wearer = { key = "", pets = {} }
		wearers[player] = wearer
	end
	local key = player:GetAttribute("EquippedPets") or ""
	if key == wearer.key then
		return
	end
	wearer.key = key
	release(wearer)
	for id in key:gmatch("[^,]+") do
		local pool = pools[id]
		local model = pool and pool.acquire()
		if model then
			table.insert(wearer.pets, { id = id, model = model, pos = nil, vel = Vector3.zero })
			local size = model:GetExtentsSize()
			ContactShadows.attach(model, math.max(size.X, size.Z))
		end
	end
end

local function follow(dt, now)
	for player, wearer in wearers do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			look = if look.Magnitude > 0 then look.Unit else Vector3.xAxis
			local right = look:Cross(Vector3.yAxis)
			for i, pet in wearer.pets do
				local side = if i % 2 == 1 then -1 else 1
				local target = root.Position - look * LAYOUT.behindStuds + right * side * LAYOUT.sideStuds
				target += Vector3.yAxis * (LAYOUT.heightStuds - root.Size.Y)
				if not pet.pos or (pet.pos - target).Magnitude > LAYOUT.snapStuds then
					pet.pos, pet.vel = target, Vector3.zero
				end
				pet.pos, pet.vel = MathUtil.springStep(pet.pos, pet.vel, target, Theme.petSpringOmega, dt)
				local bob = math.sin(now * LAYOUT.bobHz * math.pi * 2 + i) * LAYOUT.bobStuds
				local at = pet.pos + Vector3.yAxis * bob
				pet.model:PivotTo(CFrame.lookAt(at, at + look))
			end
		end
	end
end

local function formulaPet(entry)
	local item = PetConfig.items[entry.petId]
	return item and { archetype = item.archetype, rarity = entry.tier, stars = entry.stars, shiny = entry.shiny }
end

-- Client copy of server Pets.buffs: the stacked effect of the equipped pets.
function PetsView.buffs(state)
	local pets = {}
	for _, entry in state.Pets or {} do
		if table.find(state.EquippedPets or {}, entry.uid) then
			table.insert(pets, formulaPet(entry))
		end
	end
	return Formulas.petBuffs(pets)
end

-- One line per non-zero bucket of a Formulas.petBuffs result (consumes it).
local function buffLines(buffs)
	buffs.bossMult -= 1
	local lines = {}
	for _, stat in STATS do
		local key, name = stat[1], stat[2]
		local value = buffs[key]
		if value > 1e-9 then
			table.insert(lines, ("+%s%% %s"):format(math.floor(value * 1000 + 0.5) / 10, name))
		end
	end
	return lines
end

-- What this one pet gives when equipped alone.
local function statText(entry)
	return table.concat(buffLines(Formulas.petBuffs({ formulaPet(entry) })), "\n")
end

-- The stacked effect of everything equipped, plus why matching pets can add less than their sum.
local function squadText(state)
	local lines = buffLines(PetsView.buffs(state))
	local total = if #lines > 0 then table.concat(lines, ", ") else "no pets out"
	return ("Squad total: %s\nMatching boosts add in full up to a limit. Past it, a 2nd pet of a kind adds less."):format(total)
end

function PetsView.selfTest()
	local state = { Pets = { { uid = 1, petId = "tiger", tier = 1 }, { uid = 2, petId = "panda", tier = 1 } }, EquippedPets = { 1 } }
	local buffs = PetsView.buffs(state)
	assert(buffs.dmg > 0 and buffs.sporeCap == 0, "PetsView.selfTest: only equipped pets count")
	assert(statText(state.Pets[1]):find("damage") and statText(state.Pets[2]):find("Spore cap"), "PetsView.selfTest: stat text")
	local twins = { Pets = { { uid = 1, petId = "tiger", tier = 5 }, { uid = 2, petId = "tiger", tier = 5 } }, EquippedPets = { 1, 2 } }
	local one = PetsView.buffs({ Pets = twins.Pets, EquippedPets = { 1 } }).dmg
	local two = PetsView.buffs(twins).dmg
	assert(two > one and two < 2 * one, "PetsView.selfTest: a 2nd SS pet of a kind adds less")
	assert(squadText(twins):find("damage") and squadText({}):find("no pets out"), "PetsView.selfTest: squad text")
	local slayer = statText({ petId = "penguin", tier = 1 })
	assert(slayer:find("boss damage") and not slayer:find("armor"), "PetsView.selfTest: slayer text")
end

-- The odds this player's next buy or reroll uses (server: Summon.luck, so no bonus roll or Elixir).
local function oddsText()
	local state = ClientState.get()
	local mods = SummonOdds.clientMods(state, workspace:GetServerTimeNow(), PetsView.buffs(state).luck)
	local luck = SummonOdds.finalLuck(mods)
	local parts = {}
	for i, chance in PetConfig.tierOdds(luck) do
		parts[i] = ("%s %s"):format(Economy.pets.tiers[i], SummonOdds.formatOdds(chance))
	end
	return ("Tier odds at your %.2f× luck: %s\nHigher tiers give bigger buffs.\nLuck raises A, S and SS odds."):format(
		luck,
		table.concat(parts, "  ")
	)
end

-- One ViewportFrame per row: the model is cloned once into it and framed by the camera.
local function addIcon(frame, petId)
	local source = ReplicatedStorage:FindFirstChild("Assets")
	source = source and source:FindFirstChild("Pets")
	source = source and source:FindFirstChild(PetConfig.items[petId].model)
	if not source then
		return
	end
	local view = Instance.new("ViewportFrame")
	view.Name = "PetIcon"
	view.AnchorPoint = Vector2.new(0, 0.5)
	view.Position = UDim2.fromScale(0, 0.5)
	view.Size = UDim2.fromOffset(LAYOUT.iconPx, LAYOUT.iconPx)
	view.BackgroundTransparency = 1
	view.Parent = frame
	local model = source:Clone()
	model.Parent = view
	local center, size = model:GetBoundingBox()
	local camera = Instance.new("Camera")
	camera.FieldOfView = LAYOUT.cameraFov
	camera.CFrame = CFrame.lookAt(center.Position + LAYOUT.cameraTilt.Unit * math.max(size.X, size.Y, size.Z) * LAYOUT.cameraDistance, center.Position)
	camera.Parent = view
	view.CurrentCamera = camera
end

local function addBadge(frame, tier)
	local badge = Instance.new("TextLabel")
	badge.Name = "TierBadge"
	badge.AnchorPoint = Vector2.new(0, 0.5)
	badge.Position = UDim2.new(0, LAYOUT.iconPx + Theme.sizes.gapPx, 0.5, 0)
	badge.Size = UDim2.fromOffset(LAYOUT.badgePx + Theme.sizes.gapPx, LAYOUT.badgePx)
	badge.BackgroundColor3 = Theme.colors.petTier[tier]
	badge.Font = Theme.fonts.title
	badge.TextSize = Theme.sizes.minTextPx
	badge.TextColor3 = Theme.colors.stroke
	badge.Text = Economy.pets.tiers[tier]
	Style.corner(badge)
	badge.Parent = frame
end

local function row(order, text, color, petId, tier)
	local frame = Instance.new("Frame")
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.new(1, 0, 0, Theme.sizes.minTouchPx)
	frame.LayoutOrder = order
	frame.Parent = list
	local label = HubMenu.label(frame, text, color)
	label.AutoLocalize = false -- pet names, boosts and costs
	label.AutomaticSize = Enum.AutomaticSize.None
	label.Size = UDim2.new(1, -2 * (LAYOUT.buttonWidthPx + Theme.sizes.gapPx), 1, 0)
	if petId then
		addIcon(frame, petId)
		local inset = LAYOUT.iconPx + Theme.sizes.gapPx
		if tier then
			addBadge(frame, tier)
			inset += LAYOUT.badgePx + 2 * Theme.sizes.gapPx
		end
		label.Position = UDim2.fromOffset(inset, 0)
		label.Size = UDim2.new(1, -(2 * (LAYOUT.buttonWidthPx + Theme.sizes.gapPx) + inset), 1, 0)
	end
	return frame
end

local function addButton(frame, slot, text, color, enabled, onClick)
	local button = HubMenu.button(frame, text, color, LAYOUT.buttonWidthPx)
	button.AnchorPoint = Vector2.new(1, 0)
	button.Position = UDim2.new(1, -(slot - 1) * (LAYOUT.buttonWidthPx + Theme.sizes.gapPx), 0, 0)
	HubMenu.setEnabled(button, enabled, color)
	button.Activated:Connect(function()
		if button.Active then
			onClick()
		end
	end)
end

local function render()
	local state = ClientState.get()
	local gems, coins = state.Gems or 0, state.Coins or 0
	local owned, equipped = state.Pets or {}, state.EquippedPets or {}
	HubMenu.clear(list)

	local order = 0
	local function nextOrder()
		order += 1
		return order
	end
	oddsLabel = HubMenu.label(list, oddsText(), Style.colors.mutedText)
	oddsLabel.AutoLocalize = false -- percentages
	oddsLabel.LayoutOrder = nextOrder()

	for _, id in PetConfig.order do
		local item = PetConfig.items[id]
		local frame = row(nextOrder(), ("%s: boosts %s\n%s %s"):format(item.name, KIND_TEXT[item.kind], Format.short(item.cost), Strings.gems), nil, id)
		addButton(frame, 1, "Buy", Style.colors.primary, gems >= item.cost and #owned < Economy.pets.max_owned, function()
			Remotes.get("BuyPet"):FireServer(id)
		end)
	end

	local header = HubMenu.label(list, ("Your pets (%d of %d out)"):format(#equipped, Economy.pets.max_equipped), Style.colors.text, Theme.fonts.title)
	header.AutoLocalize = false -- counts
	header.LayoutOrder = nextOrder()
	local squad = HubMenu.label(list, squadText(state), Style.colors.text)
	squad.AutoLocalize = false -- percentages
	squad.LayoutOrder = nextOrder()
	for _, entry in owned do
		local isOut = table.find(equipped, entry.uid) ~= nil
		local cost = Formulas.round3(Economy.pets.reroll_amber * Economy.pets.reroll_growth ^ entry.rerolls)
		local text = ("%s\n%s\nReroll: %s %s"):format(PetConfig.items[entry.petId].name, statText(entry), Format.short(cost), Strings.coins)
		local frame = row(nextOrder(), text, nil, entry.petId, entry.tier)
		frame.Size = UDim2.new(1, 0, 0, Theme.sizes.petRowHeightPx)
		addButton(frame, 1, if isOut then "Put away" else "Equip", Style.colors.primary, isOut or #equipped < Economy.pets.max_equipped, function()
			Audio.play("pet_equip")
			Remotes.get("EquipPet"):FireServer(entry.uid, not isOut)
		end)
		addButton(frame, 2, "Reroll", Style.colors.secondary, coins >= cost, function()
			Audio.play("pet_reroll")
			Remotes.get("RerollPet"):FireServer(entry.uid)
		end)
	end
end

local function open()
	if not window then
		window = HubMenu.window("Pets")
		list = HubMenu.scroll(window.body, UDim2.fromScale(1, 1))
	end
	render()
	window.open()
end

function PetsView.start(_state)
	task.spawn(function()
		local assets = ReplicatedStorage:WaitForChild("Assets", LAYOUT.assetsWaitS)
		local folder = assets and assets:WaitForChild("Pets", LAYOUT.assetsWaitS)
		if folder then
			buildPools(folder)
		else
			warn("[pets] ReplicatedStorage.Assets.Pets missing; pets will not be drawn")
		end
		local function watch(player)
			player:GetAttributeChangedSignal("EquippedPets"):Connect(function()
				refresh(player)
			end)
			refresh(player)
		end
		for _, player in Players:GetPlayers() do
			watch(player)
		end
		Players.PlayerAdded:Connect(watch)
		Players.PlayerRemoving:Connect(function(player)
			local wearer = wearers[player]
			if wearer then
				release(wearer)
				wearers[player] = nil
			end
		end)
		local second = 0
		RunService.Heartbeat:Connect(function(dt)
			-- Once a second: luck changes (passes, potions, events, timers running out) reach the open window.
			if window and window.isOpen() and os.clock() - second >= 1 then
				second = os.clock()
				oddsLabel.Text = oddsText()
			end
			follow(math.min(dt, LAYOUT.maxDtS), os.clock())
		end)
	end)

	HubMenu.register("Pets", "Pets", open)
	ClientState.Changed:Connect(function(_, patch)
		if window and window.isOpen() and (patch.Pets or patch.EquippedPets or patch.Gems or patch.Coins) then
			render()
		end
	end)
end

return PetsView
