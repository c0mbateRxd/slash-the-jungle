-- Client lane view: 40-column pooled vine window, front barrier, auto-swing prediction, and CutBatch (M1).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared.Config.Economy)
local Zones = require(Shared.Config.Zones)
local Formulas = require(Shared.Formulas)
local Remotes = require(Shared.Remotes)
local Pools = require(script.Parent.Pools)
local Fx = require(script.Parent.Fx)
local Audio = require(script.Parent.Audio)
local Theme = require(script.Parent.Theme)
local PetsView = require(script.Parent:WaitForChild("Features"):WaitForChild("PetsView"))

local heroesModule = Shared.Config:FindFirstChild("Heroes")
local HeroesConfig = if heroesModule then require(heroesModule) else nil

local STUDS_PER_M = Economy.units.studs_per_m
local REACH_M = Economy.units.reach_m
local WINDOW_M = Economy.lane_view.window_m
local REGROW_S = Economy.regrow_s
local REGROW_HP = Economy.regrow_hp
local CUT_FLUSH_S = Economy.cut_flush_s
local CUT_CONFIRM_S = Economy.cut_confirm_s
local MIN_BATCH_INTERVAL_S = 1 / Economy.limits.cut_batches_per_s
local MAX_BATCH_ENTRIES = Economy.limits.cut_entries_max
local ZONE_LENGTH_M = Economy.zone_length_m
local TELEPORT_GRACE_MAX_S = Economy.units.teleport_grace_max_s
local GROUND_Y = Economy.hazards.ground_y_studs
local THORN_SPEED_MPS = Economy.hazards.thorn_speed_mps
local THORN_HEIGHT_STUDS = Economy.hazards.thorn_height_studs
local HANGING_START_M = Economy.hazards.hanging_start_m
local HANGING_SPACING_M = Economy.hazards.hanging_spacing_m
local HANGING_HEIGHT_STUDS = Economy.hazards.hanging_height_studs
local HANGING_HALF_WIDTH_M = Economy.hazards.hanging_half_width_m
local POD_FIRST_M = Economy.pods.first_m
local POD_SPACING_M = Economy.pods.spacing_m
local POD_HEIGHT_STUDS = Economy.pods.height_studs
local POD_REACH_M = Economy.units.pod_reach_m
local MAX_ZONES = #Economy.zones
local WEAK_OPEN_S = Economy.boss.weak_open_s
local WEAK_CYCLE_S = Economy.boss.weak_cycle_s
local WEAK_HEIGHT_STUDS = Economy.boss.weak_height_studs
local MAX_SQUAD = Economy.squad_size + (Economy.passes.extra_slot.squad_add or 1)

local TILT_DURATION_S = Theme.lane.tiltDurationS
local TILT_ANGLE_RAD = Theme.lane.tiltAngleRad
local ENTRY_POOL_SIZE = Theme.lane.entryPoolSize
local BARRIER_SIZE = Theme.lane.barrierSize
local ROOT_HALF_WIDTH_STUDS = Theme.lane.rootHalfWidthStuds
local VINES = Theme.vines
local CLUMP_PARTS = #VINES.blades + 1 -- blades and the tip
local VINE_POOL_SIZE = VINES.maxPooledParts - VINES.debrisCount
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new()
local LOOK = Theme.hazardsLook
local WARN_SIZE = LOOK.warnSize
local SHADOW_SIZE = Vector3.new(HANGING_HALF_WIDTH_M * 2 * STUDS_PER_M, LOOK.shadowHeight, LOOK.shadowDepth)

local ZONE_COLORS = {}
for z = 1, MAX_ZONES do
	local zCfg = Zones[z]
	ZONE_COLORS[z] = {
		vines = Color3.fromHex(zCfg.colors.vines),
		accent = Color3.fromHex(zCfg.colors.accent),
		ground = Color3.fromHex(zCfg.colors.ground),
	}
end

local LaneView = {}

-- Fires (zone) when the server confirms a boss kill; the toast listens here.
local bossKillEvent = Instance.new("BindableEvent")
LaneView.onBossKill = bossKillEvent.Event
-- Fires each time the local blade swings at a real target (BladeVisual animates on it).
local swingEvent = Instance.new("BindableEvent")
LaneView.onSwing = swingEvent.Event

local bossGroup = nil -- box boss, only for zones with no mesh template
local bossModels = {} -- zone -> mesh boss clone (zones share the Zone1 clone)
local bossBaseColors = {} -- mesh -> its untinted colour
local bossReady = false
local weakPart = nil
local bossBarAnchor = nil
local bossBarFill = nil
local shownBossZone = 0
local shownWeakOpen = nil

local clientState = nil
local columnState = {}
local slots = table.create(WINDOW_M)
local pendingCuts = table.create(MAX_BATCH_ENTRIES)

local freeEntries = table.create(ENTRY_POOL_SIZE)
for i = 1, ENTRY_POOL_SIZE do
	freeEntries[i] = { dead = false, regrowAt = 0, hpFraction = 1, regrown = false, tiltUntil = 0, predictedAt = 0 }
end

local squadSlots = table.create(MAX_SQUAD)
local activeSquad = table.create(MAX_SQUAD)
for i = 1, MAX_SQUAD do
	squadSlots[i] = { rarity = 0, shiny = false, stars = 0, trait = false }
end

local combatParams = {
	bladeL = 0,
	zonesCleared = 0,
	rebirths = 0,
	fieldMult = 1,
	squad = activeSquad,
}

local partPool = nil
local debris = table.create(VINES.debrisCount)
local nextDebris = 1
local wavePool = nil
local warnPool = nil
local hangingPool = nil
local podPool = nil
local vineFolder = nil
local barrierPart = nil
local cutBatchRemote = nil
local collectPodRemote = nil

local activeWaves = {}
local activeHangings = {}
local activePods = {}
local collectedPods = {}

local started = false
local wasInLane = false
local lastInMegaPod = false
local teleportGraceUntil = 0
local lastSwingAt = 0
local lastFlushAt = 0

local function acquireEntry()
	local n = #freeEntries
	local entry
	if n > 0 then
		entry = freeEntries[n]
		freeEntries[n] = nil
	else
		-- Fallback only if a single delve touches more than ENTRY_POOL_SIZE columns.
		entry = {}
	end
	entry.dead = false
	entry.regrowAt = 0
	entry.hpFraction = 1
	entry.regrown = false
	entry.tiltUntil = 0
	entry.predictedAt = 0
	return entry
end

local function releaseAllEntries()
	for k, entry in columnState do
		freeEntries[#freeEntries + 1] = entry
		columnState[k] = nil
	end
end

local function createVinePart(index)
	local p = Instance.new("Part")
	p.Name = "VinePart" .. tostring(index)
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	p.Size = VINES.tipSize
	p.CFrame = Pools.PARK_CF
	p.Parent = vineFolder
	return p
end

local function createDecorPart(name, size, material, color)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = material
	p.Color = color
	p.Size = size
	p.CFrame = Pools.PARK_CF
	p.Parent = vineFolder
	return p
end

-- A group is one pooled prop made of several Parts (pieces from Theme.hazardsLook).
local function createGroup(name, pieces)
	local group = { parts = table.create(#pieces), offsets = table.create(#pieces) }
	for i, piece in pieces do
		local color = if type(piece.color) == "string" then WHITE else piece.color
		local material = if piece.neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
		local p = createDecorPart(name .. "_" .. i, piece.size, material, color)
		if piece.ball then
			p.Shape = Enum.PartType.Ball
			p.Size = piece.size
		end
		local a = piece.angles
		group.parts[i] = p
		group.offsets[i] = CFrame.new(piece.pos) * CFrame.Angles(a.X, a.Y, a.Z)
	end
	return group
end

local function placeGroup(group, origin)
	if group.model then
		group.model:PivotTo(origin * group.modelOffset)
	end
	for i, p in group.parts do
		p.CFrame = origin * group.offsets[i]
	end
end

local function parkGroup(group)
	if group.model then
		group.model:PivotTo(Pools.PARK_CF)
	end
	for _, p in group.parts do
		p.CFrame = Pools.PARK_CF
	end
	if group.shadow then
		group.shadow.CFrame = Pools.PARK_CF
	end
end

-- Gem pods use the crystal mesh plus the spark bits; the neon cube only if the mesh is missing. Yields.
local function createPodPool()
	local assets = ReplicatedStorage:WaitForChild("Assets", LOOK.gemAssetWaitS)
	local pickups = assets and assets:WaitForChild("Pickups", LOOK.gemAssetWaitS)
	local template = pickups and pickups:WaitForChild("GemPod", LOOK.gemAssetWaitS)
	local pieces = if template then { table.unpack(LOOK.gem, 2) } else LOOK.gem
	podPool = Pools.new(LOOK.gemPool, function(i)
		local group = createGroup("GemPod" .. tostring(i), pieces)
		if template then
			local model = template:Clone()
			for _, part in model:GetDescendants() do
				if part:IsA("BasePart") then
					part.Anchored = true
					part.CanCollide = false
					part.CanTouch = false
					part.CanQuery = false
					part.CastShadow = false
				end
			end
			model.Parent = vineFolder
			group.model = model
			group.modelOffset = LOOK.gemMeshOffset
		end
		return group
	end, parkGroup)
end

local function podXAt(index)
	return POD_FIRST_M + (index - 1) * POD_SPACING_M
end

local function hangingXAt(n)
	return HANGING_START_M + n * HANGING_SPACING_M
end

local function clearHazardsAndPods()
	for i = #activeWaves, 1, -1 do
		local w = activeWaves[i]
		if w.wavePart and wavePool then
			wavePool.release(w.wavePart)
		end
		if w.warnPart and warnPool then
			warnPool.release(w.warnPart)
		end
		activeWaves[i] = nil
	end
	if hangingPool then
		for k, p in activeHangings do
			hangingPool.release(p)
			activeHangings[k] = nil
		end
	else
		table.clear(activeHangings)
	end
	if podPool then
		for k, p in activePods do
			podPool.release(p)
			activePods[k] = nil
		end
	else
		table.clear(activePods)
	end
	table.clear(collectedPods)
end

local function releaseSlot(slot)
	for i = #slot.parts, 1, -1 do
		partPool.release(slot.parts[i])
		slot.parts[i] = nil
	end
	slot.col = 0
	slot.stubble = false
	slot.regrown = false
	slot.tilted = false
end

local function clearAllSlots()
	for i = 1, WINDOW_M do
		local slot = slots[i]
		if slot then
			releaseSlot(slot)
		end
	end
end

local function refreshColumnRegrowth(index, serverNow)
	local entry = columnState[index]
	-- A predicted kill the server never confirmed was rejected: revive it so it is cut again (and blocks again).
	if entry and entry.dead and entry.predictedAt > 0 and serverNow - entry.predictedAt > CUT_CONFIRM_S then
		entry.dead = false
		entry.predictedAt = 0
		entry.hpFraction = 1
		entry.regrowAt = 0
	end
	if entry and entry.dead and entry.regrowAt > 0 and serverNow >= entry.regrowAt then
		entry.dead = false
		entry.regrown = true
		entry.regrowAt = 0
		entry.hpFraction = REGROW_HP
		entry.tiltUntil = 0
	end
	return entry
end

local function isColumnLiving(index, serverNow)
	local entry = refreshColumnRegrowth(index, serverNow)
	return entry == nil or not entry.dead
end

local function getEffectiveZoneCleared()
	local zc = (clientState and clientState.ZoneCleared) or 0
	while zc < MAX_ZONES do
		local bossEntry = columnState[-(zc + 1)]
		if bossEntry and bossEntry.dead then
			zc += 1
		else
			break
		end
	end
	return zc
end

local function bladeHeight(col, i, regrown)
	local step = (col * 7 + i * 5) % VINES.heightSteps
	local h = VINES.minHeight + (VINES.maxHeight - VINES.minHeight) * step / (VINES.heightSteps - 1)
	return if regrown then h * VINES.regrowScale else h
end

local function bladeBaseCf(col, blade, tilt)
	local x = (col - 0.5 + blade.x) * STUDS_PER_M
	return CFrame.new(x, GROUND_Y, blade.z) * CFrame.Angles(0, 0, blade.lean + tilt)
end

local function bladeColor(colors, i)
	-- Two shades of the vine colour; the zone ground colour made clumps read as orange sticks.
	return if i % 2 == 0 then colors.vines:Lerp(Color3.new(), VINES.bladeShade) else colors.vines
end

local function rand(range)
	return range.Min + math.random() * (range.Max - range.Min)
end

-- Throws the sliced top of every blade. The ring overwrites the oldest piece when all are in the air.
local function sliceTops(col, regrown)
	local colors = ZONE_COLORS[Formulas.zoneAt(col)] or ZONE_COLORS[1]
	for i, blade in VINES.blades do
		local d = debris[nextDebris]
		if not d then
			return
		end
		nextDebris = nextDebris % #debris + 1

		local h = bladeHeight(col, i, regrown)
		local cut = h * VINES.debrisHeightFrac
		local pos = (bladeBaseCf(col, blade, 0) * CFrame.new(0, h - cut * 0.5, 0)).Position
		d.x, d.y, d.z = pos.X, pos.Y, pos.Z
		d.vx = -rand(VINES.debrisBackStudsS)
		d.vy = rand(VINES.debrisUpStudsS)
		d.spin = rand(VINES.debrisSpinRadS)
		d.angle = blade.lean
		d.life = rand(VINES.debrisLifeS)
		d.part.Size = Vector3.new(VINES.bladeWidth, cut, VINES.bladeDepth)
		d.part.Color = bladeColor(colors, i)
		d.part.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, d.angle)
	end
end

local function updateEffects(dt)
	for _, d in debris do
		if d.life > 0 then
			d.life -= dt
			if d.life <= 0 then
				d.part.CFrame = Pools.PARK_CF
			else
				d.vy -= VINES.debrisGravityStudsS2 * dt
				d.x += d.vx * dt
				d.y += d.vy * dt
				d.angle += d.spin * dt
				d.part.CFrame = CFrame.new(d.x, d.y, d.z) * CFrame.Angles(0, 0, d.angle)
			end
		end
	end
end

local function positionCluster(slot, col, entry, isTilted, stubble)
	local regrown = entry ~= nil and entry.regrown == true
	local needsAppearance = slot.col ~= col or slot.regrown ~= regrown or slot.stubble ~= stubble
	local needsPose = needsAppearance or isTilted or slot.tilted

	if not needsPose then
		return
	end

	local parts = slot.parts
	local colors = ZONE_COLORS[Formulas.zoneAt(col)] or ZONE_COLORS[1]

	if stubble then
		local p = parts[1]
		p.Size = Vector3.new(STUDS_PER_M * VINES.stubbleWidthFrac, VINES.stubbleHeight, VINES.stubbleDepth)
		p.Material = Enum.Material.Grass
		p.Color = colors.vines:Lerp(colors.ground, VINES.stubbleGroundBlend):Lerp(BLACK, VINES.stubbleDarken)
		p.CFrame = CFrame.new((col - 0.5) * STUDS_PER_M, GROUND_Y + VINES.stubbleHeight * 0.5, 0)
	else
		local tilt = if isTilted then TILT_ANGLE_RAD else 0
		local tallest, tallestCf = 0, nil
		for i, blade in VINES.blades do
			local p = parts[i]
			local h = bladeHeight(col, i, regrown)
			local baseCf = bladeBaseCf(col, blade, tilt)
			if needsAppearance then
				p.Size = Vector3.new(VINES.bladeWidth, h, VINES.bladeDepth)
				p.Material = Enum.Material.Grass
				p.Color = bladeColor(colors, i)
			end
			p.CFrame = baseCf * CFrame.new(0, h * 0.5, 0)
			if h > tallest then
				tallest, tallestCf = h, baseCf
			end
		end

		local tip = parts[CLUMP_PARTS]
		if needsAppearance then
			local depthFrac = ((col - 1) % ZONE_LENGTH_M) / ZONE_LENGTH_M
			tip.Size = VINES.tipSize
			tip.Material = Enum.Material.Neon
			tip.Color = colors.accent:Lerp(WHITE, VINES.tipWhiten + VINES.tipDepthWhiten * depthFrac)
		end
		tip.CFrame = tallestCf * CFrame.new(0, tallest + VINES.tipSize.Y * 0.5, 0)
	end

	slot.col = col
	slot.stubble = stubble
	slot.regrown = regrown
	slot.tilted = isTilted
end

local function updateWindow(playerX, serverNow, now)
	local minCol = math.max(1, math.floor(playerX) - 10)
	local maxCol = minCol + WINDOW_M - 1

	-- Free the columns that left the window first, so their parts can be reused this frame.
	for _, slot in slots do
		if slot.col ~= 0 and (slot.col < minCol or slot.col > maxCol) then
			releaseSlot(slot)
		end
	end

	for col = minCol, maxCol do
		local slot = slots[((col - 1) % WINDOW_M) + 1]
		local entry = refreshColumnRegrowth(col, serverNow)
		local showTilt = entry ~= nil and entry.tiltUntil > 0 and now < entry.tiltUntil
		local stubble = entry ~= nil and entry.dead and not showTilt
		local need = if stubble then 1 else CLUMP_PARTS

		if #slot.parts ~= need then
			-- A standing clump we are still showing just died: slice it.
			if stubble and slot.col == col then
				sliceTops(col, slot.regrown)
			end
			releaseSlot(slot)
			-- Out of parts: take them from the farthest (off-screen) columns, never from a nearer one.
			local far = maxCol
			while partPool.available() < need and far > col do
				local other = slots[((far - 1) % WINDOW_M) + 1]
				if other.col == far then
					releaseSlot(other)
				end
				far -= 1
			end
			if partPool.available() >= need then
				for i = 1, need do
					slot.parts[i] = partPool.acquire()
				end
			end
		end
		if #slot.parts > 0 then
			positionCluster(slot, col, entry, showTilt, stubble)
		end
	end
end

local function updateBarrier(playerX, serverNow, rootPart)
	if not barrierPart then
		return
	end
	-- Search from REACH_M behind like the server: a column the hero slipped past (barrier one frame late, or revived by
	-- the server) dropped out of an ahead-only search, the wall jumped forward and the server snapped the hero 6 m.
	local startCol = math.max(1, math.floor(playerX - REACH_M) + 1)
	local zoneCleared = getEffectiveZoneCleared()
	local maxSearch = startCol + WINDOW_M * 2
	local bossWallCol = if zoneCleared < MAX_ZONES then (zoneCleared + 1) * ZONE_LENGTH_M else nil
	if bossWallCol then
		maxSearch = math.min(maxSearch, bossWallCol)
	end

	local frontCol = nil
	local unconfirmedCol = nil
	for col = startCol, maxSearch do
		local entry = refreshColumnRegrowth(col, serverNow)
		if entry == nil or (not entry.dead and not entry.regrown) then
			frontCol = col
			break
		end
		-- The server lets the player walk REACH_M past the first column it still holds alive.
		-- Only ahead: an unconfirmed kill behind the hero already sits inside the server's reach.
		if entry.dead and entry.predictedAt > 0 and not unconfirmedCol and col > playerX then
			unconfirmedCol = col
		end
	end

	local edgeStuds = nil
	if unconfirmedCol and (not frontCol or unconfirmedCol < frontCol) then
		edgeStuds = (unconfirmedCol - 1 + REACH_M) * STUDS_PER_M
	elseif frontCol then
		edgeStuds = (frontCol - 1) * STUDS_PER_M
	elseif bossWallCol then
		edgeStuds = bossWallCol * STUDS_PER_M
	end
	local target = Pools.PARK_CF
	if edgeStuds then
		target = CFrame.new(edgeStuds + BARRIER_SIZE.X * 0.5, GROUND_Y + BARRIER_SIZE.Y * 0.5, 0)
		-- Already past the wall: step back to it here (a few cm) instead of waiting for the server's drift snap.
		local maxRootX = edgeStuds - ROOT_HALF_WIDTH_STUDS
		if rootPart.Position.X > maxRootX then
			rootPart.CFrame += Vector3.new(maxRootX - rootPart.Position.X, 0, 0)
		end
	end
	-- Write only on change: re-setting the CFrame every frame re-solves the contact with the player (stutter).
	if barrierPart.CFrame ~= target then
		barrierPart.CFrame = target
	end
end

local function isWeakOpen(weakStartUtc, serverNow)
	return math.max(0, serverNow - weakStartUtc) % WEAK_CYCLE_S < WEAK_OPEN_S
end

-- Builds the boss visuals once; yields while the templates load.
local function createBoss()
	local assets = ReplicatedStorage:WaitForChild("Assets", LOOK.bossAssetWaitS)
	local bosses = assets and assets:WaitForChild("Bosses", LOOK.bossAssetWaitS)
	local fallback = bosses and bosses:WaitForChild("Zone1", LOOK.bossAssetWaitS)
	local clones = {}
	for zone = 1, MAX_ZONES do
		local template = bosses and (bosses:FindFirstChild("Zone" .. zone) or fallback)
		if not template then
			bossGroup = bossGroup or createGroup("Boss", LOOK.boss)
			continue
		end
		if not clones[template] then
			local model = template:Clone()
			model:PivotTo(Pools.PARK_CF)
			model.Parent = vineFolder
			clones[template] = model
		end
		bossModels[zone] = clones[template]
	end
	bossReady = true
end

-- z that puts the bulb and hit effects in front of the boss (the mesh is deeper than the box group).
local function bossFrontZ(zone)
	return if bossModels[zone] then LOOK.bossMeshFrontZ else 0
end

local function parkBoss(zone)
	if bossModels[zone] then
		bossModels[zone]:PivotTo(Pools.PARK_CF)
	elseif bossGroup then
		parkGroup(bossGroup)
	end
end

local function placeBoss(zone, origin)
	local model = bossModels[zone]
	if not model then
		for i, piece in LOOK.boss do
			if type(piece.color) == "string" then
				bossGroup.parts[i].Color = ZONE_COLORS[zone][piece.color]
			end
		end
		placeGroup(bossGroup, origin)
		return
	end
	local mesh = model:FindFirstChildWhichIsA("MeshPart")
	if mesh and mesh.TextureID == "" then
		bossBaseColors[mesh] = bossBaseColors[mesh] or mesh.Color
		mesh.Color = if zone > 1 then ZONE_COLORS[zone].vines else bossBaseColors[mesh]
	end
	model:PivotTo(origin + LOOK.bossMeshOffset)
end

-- Shows the next living boss (0 = none) and its weak point.
local function updateBoss(serverNow)
	if not bossReady then
		return
	end
	local zoneCleared = getEffectiveZoneCleared()
	local zone = if zoneCleared < MAX_ZONES then zoneCleared + 1 else 0
	local wallX = zone * ZONE_LENGTH_M * STUDS_PER_M

	if zone ~= shownBossZone then
		parkBoss(shownBossZone)
		shownBossZone = zone
		shownWeakOpen = nil
		weakPart.CFrame = Pools.PARK_CF
		if zone ~= 0 then
			placeBoss(zone, CFrame.new(wallX, GROUND_Y, 0))
		end
	end

	if zone == 0 then
		bossBarAnchor.CFrame = Pools.PARK_CF
	else
		local bossEntry = columnState[-zone]
		local frac = if bossEntry then math.clamp(bossEntry.hpFraction, 0, 1) else 1
		local barY = if bossModels[zone] then LOOK.bossMeshBarY else LOOK.bossBarY
		bossBarAnchor.CFrame = CFrame.new(wallX, GROUND_Y + barY, 0)
		bossBarFill.Size = UDim2.fromScale(frac, 1)
	end

	local weakStartUtc = (clientState and clientState.weakStartUtc) or 0
	if zone == 0 or weakStartUtc <= 0 then
		if shownWeakOpen ~= nil then
			shownWeakOpen = nil
			weakPart.CFrame = Pools.PARK_CF
		end
		return
	end

	local open = isWeakOpen(weakStartUtc, serverNow)
	if open ~= shownWeakOpen then
		shownWeakOpen = open
		weakPart.Material = if open then Enum.Material.Neon else Enum.Material.SmoothPlastic
		weakPart.Color = if open then WHITE else ZONE_COLORS[zone].accent
		weakPart.CFrame = CFrame.new(wallX, GROUND_Y + WEAK_HEIGHT_STUDS, bossFrontZ(zone))
	end
	local amp = if open then LOOK.bulbPulseOpen else LOOK.bulbPulseClosed
	local d = LOOK.bulbDiameter * (1 + amp * math.sin(serverNow * LOOK.bulbPulseRadS))
	weakPart.Size = Vector3.new(d, d, d)
end

local function findHeroByUid(heroes, uid)
	for i = 1, #heroes do
		local h = heroes[i]
		if h and h.uid == uid then
			return h
		end
	end
	return nil
end

local function syncCombatParams(serverNow)
	local upgrades = clientState and clientState.Upgrades
	combatParams.bladeL = if upgrades and upgrades.blade then upgrades.blade else 0
	combatParams.zonesCleared = getEffectiveZoneCleared()
	combatParams.rebirths = (clientState and clientState.Rebirths) or 0

	local fieldUntil = clientState and clientState.fieldUntil
	local fieldMult = 1
	if fieldUntil ~= nil then
		if fieldUntil > 0 and serverNow < fieldUntil then
			fieldMult = (clientState and clientState.fieldMult) or 1
		end
	elseif clientState and clientState.fieldMult then
		fieldMult = clientState.fieldMult
	end
	combatParams.fieldMult = fieldMult
	-- Same buff as server Pets.buffs; without it a Ferocity pet leaves predicted health behind the server.
	combatParams.petDamage = PetsView.buffs(clientState or {}).dmg

	table.clear(activeSquad)
	local squadUids = clientState and clientState.Squad
	local heroes = clientState and clientState.Heroes
	if squadUids and heroes then
		local n = 0
		for i = 1, #squadUids do
			local h = findHeroByUid(heroes, squadUids[i])
			if h then
				-- Same resolution order as server Lane.getSquadHeroes, so predicted and real kills match.
				local rarity = h.rarity
				if rarity == nil and HeroesConfig and h.heroId and HeroesConfig[h.heroId] then
					rarity = HeroesConfig[h.heroId].rarity
				end
				if rarity then
					n += 1
					local slot = squadSlots[n]
					if slot then
						slot.rarity = rarity
						slot.shiny = h.shiny == true
						slot.stars = h.stars or 0
						slot.trait = h.trait or false
						activeSquad[n] = slot
					end
				end
			end
		end
	end
end

local function columnFxPos(idx)
	return Vector3.new((idx - 0.5) * STUDS_PER_M, GROUND_Y + VINES.maxHeight * Theme.fx.columnFxHeightFrac, 0)
end

local function bossFxPos(zone)
	return Vector3.new(zone * ZONE_LENGTH_M * STUDS_PER_M, GROUND_Y + WEAK_HEIGHT_STUDS, bossFrontZ(zone))
end

local function zoneColor(zone)
	return (ZONE_COLORS[zone] or ZONE_COLORS[1]).vines
end

local function bossDeathBurst(zone)
	local colors = ZONE_COLORS[zone] or ZONE_COLORS[1]
	local foot = Vector3.new(zone * ZONE_LENGTH_M * STUDS_PER_M, GROUND_Y, bossFrontZ(zone))
	for i, offset in LOOK.deathBursts do
		Fx.burst(foot + offset, if i % 2 == 0 then colors.accent else colors.vines, true)
	end
	Fx.impact("slam")
end

local function predictSwing(frontIndex, serverNow, now, autoOn)
	-- Boss entries (negative) are server-only: a wrong predicted kill would stop swings at a living boss.
	if frontIndex <= 0 then
		return
	end
	syncCombatParams(serverNow)
	-- The server multiplies by the combo too; predict with the last pushed value.
	local dmg = Formulas.swingDamage(combatParams) * Formulas.comboMult((clientState and clientState.combo) or 0)
	local width = Formulas.cutWidth(combatParams.bladeL)

	local maxCol = math.huge
	if combatParams.zonesCleared < MAX_ZONES then
		maxCol = (combatParams.zonesCleared + 1) * ZONE_LENGTH_M
	end

	local hitStop = nil
	for idx = frontIndex, frontIndex + width - 1 do
		if idx > maxCol then
			break
		end
		local entry = refreshColumnRegrowth(idx, serverNow)
		if entry == nil or (not entry.dead and not (autoOn and entry.regrown)) then
			if entry == nil then
				entry = acquireEntry()
				columnState[idx] = entry
			end
			local maxHp = Formulas.columnHp(idx)
			local newHp = math.max(0, maxHp * entry.hpFraction - dmg)
			local newFrac = newHp / maxHp
			entry.hpFraction = newFrac
			if not hitStop then
				hitStop = Fx.impact("cut")
				Fx.sound("vine_cut")
			end
			-- shortcut: the tilt has no tween, so hit-stop only holds it longer; freeze it once the vine or blade is animated.
			entry.tiltUntil = now + TILT_DURATION_S + hitStop
			local pos = columnFxPos(idx)
			Fx.burst(pos, zoneColor(Formulas.zoneAt(idx)), false)
			Fx.damage(pos, dmg, 0, combatParams.bladeL, idx)
			if newFrac <= 0 then
				entry.dead = true
				entry.predictedAt = serverNow
				entry.regrowAt = serverNow + REGROW_S
				Fx.orbs(pos)
			end
		end
	end
end

local function findSwingTarget(playerX, rootPart, humanoid, serverNow, autoOn)
	local zoneCleared = getEffectiveZoneCleared()
	local nextBossZone = if zoneCleared < MAX_ZONES then zoneCleared + 1 else nil
	local maxCol = if nextBossZone then nextBossZone * ZONE_LENGTH_M else math.huge

	-- Walking left only swings left: an ahead target made the blade slash backwards (owner report 2026-12-23).
	local walkingLeft = rootPart.AssemblyLinearVelocity.X < -0.5 or humanoid.MoveDirection.X < -0.1
	-- Start where the server does (REACH_M behind): a column the server revived behind the hero takes the swing on both
	-- sides; searching only ahead spent predictions on columns the server never hit and snapped the hero 6 m (2026-12-23).
	local aheadStart = math.max(1, math.floor(playerX - REACH_M) + 1)
	local aheadEnd = if walkingLeft then 0 else math.min(maxCol, math.floor(playerX + REACH_M) + 1)
	for col = aheadStart, aheadEnd do
		if (col - 1) <= playerX + REACH_M then
			local entry = refreshColumnRegrowth(col, serverNow)
			if entry == nil or (not entry.dead and not (autoOn and entry.regrown)) then
				return col
			end
		end
	end

	if nextBossZone and not autoOn and not walkingLeft then
		local bossCol = nextBossZone * ZONE_LENGTH_M
		local bossEntry = columnState[-nextBossZone]
		if
			(bossEntry == nil or not bossEntry.dead)
			and not isColumnLiving(bossCol, serverNow)
			and bossCol - playerX <= REACH_M
			and bossCol >= playerX - 0.5
		then
			return -nextBossZone
		end
	end

	if walkingLeft and not autoOn then
		local backStart = math.min(math.floor(playerX), maxCol)
		local backEnd = math.max(1, math.floor(playerX - REACH_M))
		for col = backStart, backEnd, -1 do
			local entry = refreshColumnRegrowth(col, serverNow)
			if entry and not entry.dead and entry.regrown and (playerX - col) <= REACH_M then
				return col
			end
		end
	end

	return nil
end

local function flushCutBatch(now, force)
	local count = #pendingCuts
	if count == 0 then
		return
	end
	if now - lastFlushAt < MIN_BATCH_INTERVAL_S then
		return
	end
	if not force and count < MAX_BATCH_ENTRIES and (now - lastFlushAt) < CUT_FLUSH_S then
		return
	end

	lastFlushAt = now
	cutBatchRemote:FireServer(pendingCuts)
	table.clear(pendingCuts)
end

local function applyDeltaItem(delta, serverNow, now)
	local idx = delta and delta.index
	if not idx or idx == 0 then
		return
	end
	local entry = columnState[idx]
	if not entry then
		entry = acquireEntry()
		columnState[idx] = entry
	end
	local wasDead = entry.dead
	entry.predictedAt = 0
	local frac = delta.hpFraction
	if frac == nil then
		frac = 1
	end
	entry.hpFraction = frac
	local dmg = delta.dmg
	if dmg and dmg > 0 then
		local pos = if idx > 0 then columnFxPos(idx) else bossFxPos(-idx)
		-- Normal column hits already showed at prediction time; boss numbers only come from the server.
		if delta.crit then
			Fx.impact("crit")
			Fx.burst(pos, zoneColor(if idx > 0 then Formulas.zoneAt(idx) else -idx), true)
		end
		if delta.crit or idx < 0 then
			Fx.damage(pos, dmg, delta.critTier or 0, combatParams.bladeL, idx)
		end
		if frac <= 0 and not wasDead then
			Fx.orbs(pos)
		end
	end
	if frac <= 0 then
		entry.dead = true
		if idx < 0 then
			if not wasDead then
				bossDeathBurst(-idx)
			end
			bossKillEvent:Fire(-idx)
		end
		if idx > 0 then
			entry.regrowAt = delta.regrowAt or (serverNow + REGROW_S)
			if not wasDead and entry.tiltUntil == 0 then
				entry.tiltUntil = now + TILT_DURATION_S
			end
		end
	else
		entry.dead = false
		entry.regrowAt = 0
		if idx > 0 and not wasDead and (delta.dmg == nil or delta.dmg > 0) and entry.tiltUntil == 0 then
			entry.tiltUntil = now + TILT_DURATION_S
		end
	end
end

local function onLaneDelta(payload)
	if type(payload) ~= "table" then
		return
	end
	local serverNow = Workspace:GetServerTimeNow()
	local now = os.clock()
	if payload.index ~= nil then
		applyDeltaItem(payload, serverNow, now)
	else
		for i = 1, #payload do
			applyDeltaItem(payload[i], serverNow, now)
		end
	end
end

local function onHazard(payload)
	if type(payload) == "table" and payload.kind == "hit" then
		-- A thorn hit was silent (owner report 2026-12-23): shake, red burst and a hit sound on the hero.
		local root = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		Fx.impact("crit")
		Audio.play("boss_hit")
		if root then
			Fx.burst(root.Position, Theme.colors.sporeDanger, true)
		end
		return
	end
	if type(payload) ~= "table" or payload.kind ~= "thorn_wave" then
		return
	end
	if type(payload.x) ~= "number" or type(payload.atUtc) ~= "number" then
		return
	end
	table.insert(activeWaves, {
		spawnX = payload.x,
		x = payload.x,
		atUtc = payload.atUtc,
		wavePart = nil,
		warnPart = nil,
	})
end

local function updateWaves(playerX, serverNow)
	if not wavePool or not warnPool then
		return
	end
	for i = #activeWaves, 1, -1 do
		local w = activeWaves[i]
		if serverNow < w.atUtc then
			if not w.warnPart then
				w.warnPart = warnPool.acquire()
			end
			if w.warnPart then
				local lit = math.floor(serverNow * LOOK.warnFlashHz) % 2 == 0
				w.warnPart.Transparency = if lit then 0 else LOOK.warnDimTransparency
				w.warnPart.CFrame = CFrame.new(w.spawnX * STUDS_PER_M, GROUND_Y + WARN_SIZE.Y * 0.5, 0)
			end
		else
			if w.warnPart then
				warnPool.release(w.warnPart)
				w.warnPart = nil
			end
			w.x = w.spawnX - THORN_SPEED_MPS * (serverNow - w.atUtc)
			if w.x <= 0 then
				if w.wavePart then
					wavePool.release(w.wavePart)
					w.wavePart = nil
				end
				table.remove(activeWaves, i)
			else
				if w.x < playerX - LOOK.waveCullBehindM then
					wavePool.release(w.wavePart)
					w.wavePart = nil
				else
					if not w.wavePart then
						w.wavePart = wavePool.acquire()
					end
					if w.wavePart then
						-- Rolling without slipping, moving -x.
						local radius = THORN_HEIGHT_STUDS * 0.5
						local angle = (w.spawnX - w.x) * STUDS_PER_M / radius
						local center = CFrame.new(w.x * STUDS_PER_M, GROUND_Y + radius, 0)
						placeGroup(w.wavePart, center * CFrame.Angles(0, 0, angle))
					end
				end
			end
		end
	end
end

local function updateHangings(playerX)
	if not hangingPool then
		return
	end
	local minX = playerX - 15
	local maxX = playerX + WINDOW_M
	local firstN = math.max(0, math.ceil((minX - HANGING_START_M) / HANGING_SPACING_M))
	local lastN = math.floor((maxX - HANGING_START_M) / HANGING_SPACING_M)

	for n, p in activeHangings do
		if n < firstN or n > lastN then
			hangingPool.release(p)
			activeHangings[n] = nil
		end
	end

	for n = firstN, lastN do
		local p = activeHangings[n]
		if not p then
			p = hangingPool.acquire()
			if p then
				activeHangings[n] = p
				local x = hangingXAt(n) * STUDS_PER_M
				p.shadow.CFrame = CFrame.new(x, GROUND_Y + SHADOW_SIZE.Y * 0.5, 0)
			end
		end
		if p then
			local hx = hangingXAt(n)
			local sway = math.sin(os.clock() * LOOK.hangingSwayRadS + n) * LOOK.hangingSwayRad
			local pivot = CFrame.new(hx * STUDS_PER_M, GROUND_Y + HANGING_HEIGHT_STUDS + LOOK.hangingPivotY, 0)
			placeGroup(p, pivot * CFrame.Angles(0, 0, sway) * CFrame.new(0, -LOOK.hangingPivotY, 0))
		end
	end
end

local function updatePods(playerX, serverX, isAirborne, now)
	if not podPool then
		return
	end
	local minX = playerX - 15
	local maxX = playerX + WINDOW_M
	local firstK = math.max(1, math.ceil((minX - POD_FIRST_M) / POD_SPACING_M) + 1)
	local lastK = math.floor((maxX - POD_FIRST_M) / POD_SPACING_M) + 1

	for k, p in activePods do
		if k < firstK or k > lastK or collectedPods[k] then
			podPool.release(p)
			activePods[k] = nil
		end
	end

	local bob = math.sin(now * LOOK.gemBobRadS) * LOOK.gemBobStuds
	for k = firstK, lastK do
		if not collectedPods[k] then
			local p = activePods[k]
			if not p then
				p = podPool.acquire()
				if p then
					activePods[k] = p
				end
			end
			if p then
				local px = podXAt(k)
				local center = CFrame.new(px * STUDS_PER_M, GROUND_Y + POD_HEIGHT_STUDS + LOOK.gemCenterY + bob, 0)
				placeGroup(p, center * CFrame.Angles(0, now * LOOK.gemSpinRadS, 0))
			end
		end
	end

	if serverX > 0 and isAirborne and collectPodRemote then
		local nearestK = math.floor((playerX - POD_FIRST_M) / POD_SPACING_M + 0.5) + 1
		if nearestK >= 1 and not collectedPods[nearestK] then
			local px = podXAt(nearestK)
			if math.abs(px - playerX) <= POD_REACH_M then
				collectedPods[nearestK] = true
				local center = Vector3.new(px * STUDS_PER_M, GROUND_Y + POD_HEIGHT_STUDS + LOOK.gemCenterY, 0)
				Fx.burst(center, LOOK.gemColor, true)
				if activePods[nearestK] then
					podPool.release(activePods[nearestK])
					activePods[nearestK] = nil
				end
				collectPodRemote:FireServer({ index = nearestK })
			end
		end
	end
end

local function onHeartbeat(dt)
	updateEffects(dt)
	local now = os.clock()
	local serverNow = Workspace:GetServerTimeNow()

	local inMegaPod = (clientState and clientState.inMegaPod) == true
	if inMegaPod ~= lastInMegaPod then
		lastInMegaPod = inMegaPod
		wasInLane = false
		teleportGraceUntil = now + TELEPORT_GRACE_MAX_S
		releaseAllEntries()
		clearHazardsAndPods()
		table.clear(pendingCuts)
		clearAllSlots()
		if barrierPart then
			barrierPart.CFrame = Pools.PARK_CF
		end
	end

	if inMegaPod then
		return
	end

	local player = Players.LocalPlayer
	local character = player and player.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not rootPart or not humanoid then
		return
	end

	local playerX = rootPart.Position.X / STUDS_PER_M
	local serverX = if clientState and clientState.serverX ~= nil then clientState.serverX else playerX

	-- Only clear when returning to the hub from the lane (or walking back deep into the hub),
	-- never while standing just in front of column 1 to start a delve.
	if now >= teleportGraceUntil then
		if serverX > 0 then
			wasInLane = true
		elseif wasInLane or serverX <= -(REACH_M + 0.5) then
			if next(columnState) ~= nil or #pendingCuts > 0 or #activeWaves > 0 or next(collectedPods) ~= nil then
				releaseAllEntries()
				clearHazardsAndPods()
				table.clear(pendingCuts)
			end
			wasInLane = false
		end
	elseif wasInLane and serverX <= -(REACH_M + 0.5) then
		releaseAllEntries()
		clearHazardsAndPods()
		table.clear(pendingCuts)
		wasInLane = false
	end

	local humState = humanoid:GetState()
	local isAirborne = humState == Enum.HumanoidStateType.Jumping or humState == Enum.HumanoidStateType.Freefall

	updateWindow(playerX, serverNow, now)
	updateBarrier(playerX, serverNow, rootPart)
	updateBoss(serverNow)
	updateWaves(playerX, serverNow)
	updateHangings(playerX)
	updatePods(playerX, serverX, isAirborne, now)

	local spore = clientState and clientState.spore
	if spore == nil or spore > 0 then
		local upgrades = clientState and clientState.Upgrades
		local speedL = if upgrades and upgrades.speed then upgrades.speed else 0
		local swingInterval = 1 / Formulas.swingsPerSec(speedL)
		if now - lastSwingAt >= swingInterval then
			local autoMode = clientState and clientState.autoDelve
			local autoOn = autoMode ~= nil and autoMode ~= "off"
			local target = findSwingTarget(playerX, rootPart, humanoid, serverNow, autoOn)
			if target then
				lastSwingAt = now
				swingEvent:Fire()
				if target < 0 then
					Fx.impact("cut")
					Fx.sound("boss_hit")
					Fx.burst(bossFxPos(-target), zoneColor(-target), false)
				end
				predictSwing(target, serverNow, now, autoOn)
				if #pendingCuts < MAX_BATCH_ENTRIES then
					pendingCuts[#pendingCuts + 1] = target
				end
			end
		end
	end

	flushCutBatch(now, false)
end

function LaneView.start(state)
	if started then
		clientState = state
		return
	end
	started = true
	clientState = state
	wasInLane = false
	Fx.start(state)

	vineFolder = Workspace:FindFirstChild("LaneVines")
	if not vineFolder then
		vineFolder = Instance.new("Folder")
		vineFolder.Name = "LaneVines"
		vineFolder.Parent = Workspace
	end

	if not partPool then
		partPool = Pools.new(VINE_POOL_SIZE, createVinePart, Pools.parkPart)
		for i = 1, WINDOW_M do
			slots[i] = { col = 0, parts = table.create(CLUMP_PARTS), stubble = false, regrown = false, tilted = false }
		end
		for i = 1, VINES.debrisCount do
			local part = createDecorPart("VineDebris" .. tostring(i), VINES.tipSize, Enum.Material.Grass, WHITE) -- matte like the vines it was cut from
			debris[i] = { part = part, life = 0, x = 0, y = 0, z = 0, vx = 0, vy = 0, angle = 0, spin = 0 }
		end
	end

	if not wavePool then
		wavePool = Pools.new(LOOK.wavePool, function(i)
			return createGroup("ThornWave" .. tostring(i), LOOK.wave)
		end, parkGroup)
		warnPool = Pools.new(LOOK.wavePool, function(i)
			return createDecorPart("ThornWarn" .. tostring(i), WARN_SIZE, Enum.Material.Neon, LOOK.warnColor)
		end, Pools.parkPart)
		hangingPool = Pools.new(LOOK.hangingPool, function(i)
			local group = createGroup("HangingThorn" .. tostring(i), LOOK.hanging)
			local name = "ThornShadow" .. tostring(i)
			group.shadow = createDecorPart(name, SHADOW_SIZE, Enum.Material.SmoothPlastic, LOOK.shadowColor)
			group.shadow.Transparency = LOOK.shadowTransparency
			return group
		end, parkGroup)
		task.spawn(createPodPool)
	end

	if not barrierPart then
		barrierPart = Instance.new("Part")
		barrierPart.Name = "LaneBarrier"
		barrierPart.Anchored = true
		barrierPart.CanCollide = true
		barrierPart.CanTouch = false
		barrierPart.CanQuery = false
		barrierPart.CastShadow = false
		barrierPart.Transparency = 1
		barrierPart.Size = BARRIER_SIZE
		barrierPart.CFrame = Pools.PARK_CF
		barrierPart.Parent = Workspace
	end

	if not weakPart then
		task.spawn(createBoss)
		local d = LOOK.bulbDiameter
		weakPart = createDecorPart("BossWeakPoint", Vector3.new(d, d, d), Enum.Material.Neon, WHITE)
		weakPart.Shape = Enum.PartType.Ball
		-- Boss HP bar: the server already sends the boss hpFraction; nothing showed it (playtest 2026-12-23).
		bossBarAnchor = createDecorPart("BossBarAnchor", Vector3.one, Enum.Material.SmoothPlastic, WHITE)
		bossBarAnchor.Transparency = 1
		local bar = Instance.new("BillboardGui")
		bar.Size = LOOK.bossBarSize
		bar.LightInfluence = 0
		bar.Parent = bossBarAnchor
		local back = Instance.new("Frame")
		back.Size = UDim2.fromScale(1, 1)
		back.BackgroundColor3 = Theme.colors.panel
		back.BorderSizePixel = 0
		back.Parent = bar
		bossBarFill = Instance.new("Frame")
		bossBarFill.Size = UDim2.fromScale(1, 1)
		bossBarFill.BackgroundColor3 = Theme.colors.sporeDanger
		bossBarFill.BorderSizePixel = 0
		bossBarFill.Parent = back
	end

	cutBatchRemote = Remotes.get("CutBatch")
	collectPodRemote = Remotes.get("CollectPod")
	Remotes.get("LaneDelta").OnClientEvent:Connect(onLaneDelta)
	Remotes.get("Hazard").OnClientEvent:Connect(onHazard)
	RunService.Heartbeat:Connect(onHeartbeat)
end

function LaneView.selfTest()
	Pools.selfTest()
	Fx.selfTest()
	for z = 1, MAX_ZONES do
		assert(ZONE_COLORS[z] ~= nil, "LaneView.selfTest: missing zone colors for " .. tostring(z))
	end
	assert(type(LaneView.start) == "function", "LaneView.selfTest: missing start")
	assert(#LOOK.boss + 1 <= LOOK.bossMaxParts, "LaneView.selfTest: boss part budget")
	for _, pieces in { LOOK.wave, LOOK.hanging, LOOK.gem, LOOK.boss } do
		for _, piece in pieces do
			assert(math.abs(piece.pos.Z) + piece.size.Z * 0.5 <= 2, "LaneView.selfTest: prop in front of the lane")
		end
	end
	assert(VINE_POOL_SIZE + VINES.debrisCount + 1 <= VINES.maxPooledParts, "LaneView.selfTest: part budget")
	for col = 1, VINES.heightSteps do
		local h = bladeHeight(col, 1, false)
		assert(h >= VINES.minHeight and h <= VINES.maxHeight, "LaneView.selfTest: blade height range")
	end
	assert(isWeakOpen(100, 101) and not isWeakOpen(100, 103), "LaneView.selfTest: weak point window")
	assert(podXAt(1) == 10 and podXAt(2) == 25, "LaneView.selfTest: pod positions")
	assert(hangingXAt(0) == 112 and hangingXAt(1) == 132, "LaneView.selfTest: hanging thorn positions")

	if not started then
		local prevState = clientState
		clientState = {
			Upgrades = { blade = 0, speed = 0 },
			ZoneCleared = 0,
			Rebirths = 0,
			Squad = { 1 },
			Heroes = { { uid = 1, heroId = "kaida_emberfang", rarity = 2, shiny = false, stars = 0, trait = false } },
			fieldUntil = 100,
			fieldMult = 2,
			Pets = { { uid = 1, petId = "tiger", tier = 1 } },
			EquippedPets = { 1 },
		}
		syncCombatParams(50)
		assert(combatParams.fieldMult == 2, "LaneView.selfTest: active fieldMult mismatch")
		local petDmg = Formulas.petBuffs({ { archetype = "ferocity", rarity = 1 } }).dmg
		assert(petDmg > 0 and combatParams.petDamage == petDmg, "LaneView.selfTest: pet damage not predicted")
		clientState.Pets = nil -- the kill math below is petless
		syncCombatParams(150)
		assert(combatParams.fieldMult == 1, "LaneView.selfTest: expired fieldMult mismatch")
		if not HeroesConfig then
			assert(#combatParams.squad == 1 and combatParams.squad[1].rarity == 2, "LaneView.selfTest: squad resolve mismatch")
		end
		predictSwing(1, 1, 10, false)
		assert(columnState[1] ~= nil and columnState[1].tiltUntil > 10, "LaneView.selfTest: hit tilt not set")
		predictSwing(1, 1, 11, false)
		predictSwing(1, 1, 12, false)
		-- The 2nd hit kills the column (52+52 >= 60), so the lethal tilt is set at now=11; the 3rd call is a no-op.
		assert(columnState[1].dead and columnState[1].tiltUntil > 11, "LaneView.selfTest: lethal hit tilt not set")
		-- An unconfirmed predicted kill is revived after CUT_CONFIRM_S so a rejected cut is retried, not walked over.
		assert(refreshColumnRegrowth(1, 1 + CUT_CONFIRM_S).dead, "LaneView.selfTest: confirm window not open")
		assert(not refreshColumnRegrowth(1, 2 + CUT_CONFIRM_S).dead, "LaneView.selfTest: unconfirmed kill not revived")
		releaseAllEntries()
		table.clear(activeSquad)
		clientState = prevState
	end
end

return LaneView
