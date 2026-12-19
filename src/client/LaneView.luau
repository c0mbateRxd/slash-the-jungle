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

local heroesModule = Shared.Config:FindFirstChild("Heroes")
local HeroesConfig = if heroesModule then require(heroesModule) else nil

local STUDS_PER_M = Economy.units.studs_per_m
local REACH_M = Economy.units.reach_m
local WINDOW_M = Economy.lane_view.window_m
local REGROW_S = Economy.regrow_s
local REGROW_HP = Economy.regrow_hp
local CUT_FLUSH_S = Economy.cut_flush_s
local MIN_BATCH_INTERVAL_S = 1 / Economy.limits.cut_batches_per_s
local MAX_BATCH_ENTRIES = Economy.limits.cut_entries_max
local ZONE_LENGTH_M = Economy.zone_length_m
local TELEPORT_GRACE_MAX_S = Economy.units.teleport_grace_max_s
local GROUND_Y = Economy.hazards.ground_y_studs
local MAX_ZONES = #Economy.zones
local MAX_SQUAD = Economy.squad_size + (Economy.passes.extra_slot.squad_add or 1)

-- shortcut: visual-only constants live here until Theme.luau exists; move them there in M2 (GDD 09).
local TILT_DURATION_S = 0.12
local TILT_ANGLE_RAD = -0.22
local ENTRY_POOL_SIZE = 512
local BARRIER_SIZE = Vector3.new(1, 50, 16)
local STEM_SIZE = Vector3.new(1.1, 7, 1.1)
local LEAF_SIZE = Vector3.new(1.8, 0.45, 1.2)
local TIP_SIZE = Vector3.new(0.75, 0.9, 0.75)
local REGROW_SCALE = 0.65
local WHITE = Color3.new(1, 1, 1)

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

local clientState = nil
local columnState = {}
local slots = table.create(WINDOW_M)
local pendingCuts = table.create(MAX_BATCH_ENTRIES)

local freeEntries = table.create(ENTRY_POOL_SIZE)
for i = 1, ENTRY_POOL_SIZE do
	freeEntries[i] = { dead = false, regrowAt = 0, hpFraction = 1, regrown = false, tiltUntil = 0 }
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
local vineFolder = nil
local barrierPart = nil
local cutBatchRemote = nil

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
	p.Size = STEM_SIZE
	p.CFrame = Pools.PARK_CF
	p.Parent = vineFolder
	return p
end

local function releaseSlot(slot)
	if slot.stem then
		partPool.release(slot.stem)
		partPool.release(slot.leaf)
		partPool.release(slot.tip)
		slot.stem = nil
		slot.leaf = nil
		slot.tip = nil
	end
	slot.col = 0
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

local function positionCluster(slot, col, entry, isTilted)
	local stem = slot.stem
	local leaf = slot.leaf
	local tip = slot.tip
	if not stem then
		return
	end

	local regrown = entry ~= nil and entry.regrown == true
	local needsAppearance = slot.col ~= col or slot.regrown ~= regrown
	local needsPose = needsAppearance or isTilted or slot.tilted

	if not needsAppearance and not needsPose then
		return
	end

	local scale = if regrown then REGROW_SCALE else 1
	local hVar = ((col * 7) % 5) * 0.35
	local stemH = (STEM_SIZE.Y + hVar) * scale

	if needsAppearance then
		local zone = Formulas.zoneAt(col)
		local colors = ZONE_COLORS[zone] or ZONE_COLORS[1]
		local depthFrac = ((col - 1) % ZONE_LENGTH_M) / ZONE_LENGTH_M

		stem.Size = Vector3.new(STEM_SIZE.X, stemH, STEM_SIZE.Z)
		stem.Material = Enum.Material.SmoothPlastic
		stem.Color = colors.vines

		leaf.Size = LEAF_SIZE
		leaf.Material = Enum.Material.SmoothPlastic
		leaf.Color = colors.ground

		tip.Size = TIP_SIZE
		tip.Material = Enum.Material.Neon
		tip.Color = colors.accent:Lerp(WHITE, 0.15 + 0.45 * depthFrac)

		slot.col = col
		slot.regrown = regrown
	end

	if needsPose then
		local centerX = (col - 0.5) * STUDS_PER_M
		local tilt = if isTilted then TILT_ANGLE_RAD else 0
		local baseCf = CFrame.new(centerX, GROUND_Y, 0) * CFrame.Angles(0, 0, tilt)
		local leafSide = if col % 2 == 0 then 1 else -1

		stem.CFrame = baseCf * CFrame.new(0, stemH * 0.5, 0)
		leaf.CFrame = baseCf * CFrame.new(leafSide * 0.65, stemH * 0.72, 0) * CFrame.Angles(0, 0, leafSide * 0.45)
		tip.CFrame = baseCf * CFrame.new(0, stemH + TIP_SIZE.Y * 0.35, 0)
		slot.tilted = isTilted
	end
end

local function updateWindow(playerX, serverNow, now)
	local minCol = math.max(1, math.floor(playerX) - 10)
	local maxCol = minCol + WINDOW_M - 1

	for col = minCol, maxCol do
		local slotIdx = ((col - 1) % WINDOW_M) + 1
		local slot = slots[slotIdx]
		if slot.col ~= 0 and slot.col ~= col then
			releaseSlot(slot)
		end

		local entry = refreshColumnRegrowth(col, serverNow)
		local showTilt = entry ~= nil and entry.tiltUntil > 0 and now < entry.tiltUntil
		if entry == nil or not entry.dead or showTilt then
			if not slot.stem then
				slot.stem = partPool.acquire()
				slot.leaf = partPool.acquire()
				slot.tip = partPool.acquire()
				slot.col = 0
				slot.regrown = false
				slot.tilted = false
			end
			if slot.stem then
				positionCluster(slot, col, entry, showTilt)
			end
		elseif slot.stem then
			releaseSlot(slot)
		end
	end
end

local function updateBarrier(playerX, serverNow)
	if not barrierPart then
		return
	end
	local startCol = math.max(1, math.floor(playerX) + 1)
	local zoneCleared = getEffectiveZoneCleared()
	local maxSearch = startCol + WINDOW_M * 2
	local bossWallCol = if zoneCleared < MAX_ZONES then (zoneCleared + 1) * ZONE_LENGTH_M else nil
	if bossWallCol then
		maxSearch = math.min(maxSearch, bossWallCol)
	end

	local frontCol = nil
	for col = startCol, maxSearch do
		local entry = refreshColumnRegrowth(col, serverNow)
		if entry == nil or (not entry.dead and not entry.regrown) then
			frontCol = col
			break
		end
	end

	if frontCol then
		local edgeStuds = (frontCol - 1) * STUDS_PER_M
		barrierPart.CFrame = CFrame.new(edgeStuds + BARRIER_SIZE.X * 0.5, GROUND_Y + BARRIER_SIZE.Y * 0.5, 0)
	elseif bossWallCol then
		local edgeStuds = bossWallCol * STUDS_PER_M
		barrierPart.CFrame = CFrame.new(edgeStuds + BARRIER_SIZE.X * 0.5, GROUND_Y + BARRIER_SIZE.Y * 0.5, 0)
	else
		barrierPart.CFrame = Pools.PARK_CF
	end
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

local function predictSwing(frontIndex, serverNow, now, autoOn)
	if frontIndex == 0 then
		return
	end
	syncCombatParams(serverNow)
	local dmg = Formulas.swingDamage(combatParams)
	local width = Formulas.cutWidth(combatParams.bladeL)

	if frontIndex < 0 then
		local zone = -frontIndex
		local entry = columnState[frontIndex]
		if entry == nil then
			entry = acquireEntry()
			columnState[frontIndex] = entry
		end
		if entry.dead then
			return
		end
		local maxHp = Formulas.bossHp(zone)
		local newHp = math.max(0, maxHp * entry.hpFraction - dmg * width)
		entry.hpFraction = newHp / maxHp
		if entry.hpFraction <= 0 then
			entry.dead = true
		end
		return
	end

	local maxCol = math.huge
	if combatParams.zonesCleared < MAX_ZONES then
		maxCol = (combatParams.zonesCleared + 1) * ZONE_LENGTH_M
	end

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
			entry.tiltUntil = now + TILT_DURATION_S
			if newFrac <= 0 then
				entry.dead = true
				entry.regrowAt = serverNow + REGROW_S
			end
		end
	end
end

local function findSwingTarget(playerX, rootPart, humanoid, serverNow, autoOn)
	local zoneCleared = getEffectiveZoneCleared()
	local nextBossZone = if zoneCleared < MAX_ZONES then zoneCleared + 1 else nil
	local maxCol = if nextBossZone then nextBossZone * ZONE_LENGTH_M else math.huge

	local aheadStart = math.max(1, math.floor(playerX) + 1)
	local aheadEnd = math.min(maxCol, math.floor(playerX + REACH_M) + 1)
	for col = aheadStart, aheadEnd do
		if (col - 1) <= playerX + REACH_M then
			local entry = refreshColumnRegrowth(col, serverNow)
			if entry == nil or (not entry.dead and not (autoOn and entry.regrown)) then
				return col
			end
		end
	end

	if nextBossZone and not autoOn then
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

	local walkingLeft = rootPart.AssemblyLinearVelocity.X < -0.5 or humanoid.MoveDirection.X < -0.1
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
	local frac = delta.hpFraction
	if frac == nil then
		frac = 1
	end
	entry.hpFraction = frac
	if frac <= 0 then
		entry.dead = true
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

local function onHeartbeat()
	local now = os.clock()
	local serverNow = Workspace:GetServerTimeNow()

	local inMegaPod = (clientState and clientState.inMegaPod) == true
	if inMegaPod ~= lastInMegaPod then
		lastInMegaPod = inMegaPod
		wasInLane = false
		teleportGraceUntil = now + TELEPORT_GRACE_MAX_S
		releaseAllEntries()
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
			if next(columnState) ~= nil or #pendingCuts > 0 then
				releaseAllEntries()
				table.clear(pendingCuts)
			end
			wasInLane = false
		end
	elseif wasInLane and serverX <= -(REACH_M + 0.5) then
		releaseAllEntries()
		table.clear(pendingCuts)
		wasInLane = false
	end

	updateWindow(playerX, serverNow, now)
	updateBarrier(playerX, serverNow)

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

	vineFolder = Workspace:FindFirstChild("LaneVines")
	if not vineFolder then
		vineFolder = Instance.new("Folder")
		vineFolder.Name = "LaneVines"
		vineFolder.Parent = Workspace
	end

	if not partPool then
		partPool = Pools.new(WINDOW_M * 3, createVinePart, Pools.parkPart)
		for i = 1, WINDOW_M do
			slots[i] = { col = 0, stem = nil, leaf = nil, tip = nil, regrown = false, tilted = false }
		end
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

	cutBatchRemote = Remotes.get("CutBatch")
	Remotes.get("LaneDelta").OnClientEvent:Connect(onLaneDelta)
	RunService.Heartbeat:Connect(onHeartbeat)
end

function LaneView.selfTest()
	Pools.selfTest()
	for z = 1, MAX_ZONES do
		assert(ZONE_COLORS[z] ~= nil, "LaneView.selfTest: missing zone colors for " .. tostring(z))
	end
	assert(type(LaneView.start) == "function", "LaneView.selfTest: missing start")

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
		}
		syncCombatParams(50)
		assert(combatParams.fieldMult == 2, "LaneView.selfTest: active fieldMult mismatch")
		syncCombatParams(150)
		assert(combatParams.fieldMult == 1, "LaneView.selfTest: expired fieldMult mismatch")
		if not HeroesConfig then
			assert(#combatParams.squad == 1 and combatParams.squad[1].rarity == 2, "LaneView.selfTest: squad resolve mismatch")
		end
		predictSwing(1, 0, 10, false)
		assert(columnState[1] ~= nil and columnState[1].tiltUntil > 10, "LaneView.selfTest: hit tilt not set")
		predictSwing(1, 0, 11, false)
		predictSwing(1, 0, 12, false)
		-- The 2nd hit kills the column (52+52 >= 60), so the lethal tilt is set at now=11; the 3rd call is a no-op.
		assert(columnState[1].dead and columnState[1].tiltUntil > 11, "LaneView.selfTest: lethal hit tilt not set")
		releaseAllEntries()
		table.clear(activeSquad)
		clientState = prevState
	end
end

return LaneView
