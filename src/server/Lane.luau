-- Per-player delve lane state, movement bounds, CutBatch validation, regrowth, Spore, banking, and Recall (M1 subset of item 13).
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Economy = require(Config:WaitForChild("Economy"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local Server = script.Parent
local Telemetry = require(Server:WaitForChild("Telemetry"))
local PlayerData = require(Server:WaitForChild("Data"):WaitForChild("PlayerData"))
local LiveOps = require(Server:WaitForChild("LiveOps"))
local Pets = require(Server:WaitForChild("Features"):WaitForChild("Pets"))
local Enforcement = require(Server:WaitForChild("Security"):WaitForChild("Enforcement"))
local MovementGuard = require(Server:WaitForChild("Security"):WaitForChild("MovementGuard"))
local RemoteGuard = require(Server:WaitForChild("Security"):WaitForChild("RemoteGuard"))

local PLAYERS_GROUP = "Players"

local WALK_MPS = Economy.walk_mps
local MAXX_SPEED_SLACK = Economy.limits.maxx_speed_slack
local STUDS_PER_M = Economy.units.studs_per_m
local REACH_M = Economy.units.reach_m
local REACH_SLACK_M = Economy.limits.reach_slack_m
local TOTAL_REACH_M = REACH_M + REACH_SLACK_M
local KICK_SLACK_M = Economy.limits.kick_slack_m
local KICK_COUNT = Economy.limits.kick_count
local KICK_WINDOW_S = Economy.limits.kick_window_s
local HUB_MIN_X = Economy.units.hub_x_m[1]
local SPAWN_X_M = Economy.units.spawn_x_m
local STANDING_ROOT_Y = Economy.units.standing_root_y_studs
local TELEPORT_ARRIVE_M = Economy.units.teleport_arrive_m
local TELEPORT_GRACE_MAX_S = Economy.units.teleport_grace_max_s
local LAG_WINDOW_S = Economy.units.lag_window_s
local DRIFT_SNAP_M = Economy.limits.drift_snap_m
local BUCKET_S = Economy.limits.bucket_s
local CUT_BATCHES_PER_S = Economy.limits.cut_batches_per_s
local CUT_ENTRIES_MAX = Economy.limits.cut_entries_max
local DELTA_INTERVAL_S = 1 / Economy.limits.lane_delta_hz
local CUT_REJECT_LOG_S = Economy.limits.cut_reject_log_s
local BEST_DEPTH_PUSH_S = Economy.best_depth_push_s
local ACTIVE_MOVE_M = Economy.playtime_active_move_m
local REGROW_S = Economy.regrow_s
local REGROW_HP = Economy.regrow_hp
local CRIT_CHANCE = Economy.crit_chance
local COMBO_DECAY_S = Economy.math.combo_decay_s
local HAZARD_IFRAME_S = Economy.math.hazard_iframe_s
local RECALL_RED_FRAC = Economy.recall.red_spore_frac
local RECALL_TAP_FEE = Economy.recall.tap_fee
local DEFAULT_REMOTE_PER_S = Economy.limits.default_remote_per_s
local WALK_SPEED = Economy.character.walk_speed
local JUMP_HEIGHT = Economy.character.jump_height_studs

local THORN_START_M = Economy.hazards.thorn_start_m
local THORN_INTERVAL_MIN = Economy.hazards.thorn_interval_s[1]
local THORN_INTERVAL_MAX = Economy.hazards.thorn_interval_s[2]
local THORN_SPEED_MPS = Economy.hazards.thorn_speed_mps
local THORN_SPORE_LOSS_S = Economy.hazards.thorn_spore_loss_s
local THORN_WARN_S = Economy.hazards.thorn_warn_s
local THORN_JUMP_WINDOW_S = Economy.hazards.thorn_jump_window_s
local THORN_SPAWN_AHEAD_M = Economy.hazards.thorn_spawn_ahead_m
local HANGING_START_M = Economy.hazards.hanging_start_m
local HANGING_SPACING_M = Economy.hazards.hanging_spacing_m
local HANGING_HALF_WIDTH_M = Economy.hazards.hanging_half_width_m
local HANGING_TRIGGER_ROOT_STUDS = Economy.hazards.hanging_trigger_root_studs
local HANGING_SPORE_LOSS_S = Economy.hazards.hanging_spore_loss_s
local GROUND_Y = Economy.hazards.ground_y_studs
local BOSS_THORN_PAUSE_M = Economy.boss.thorn_pause_m
local BOSS_LEAVE_M = Economy.boss.leave_m
local WEAK_OPEN_S = Economy.boss.weak_open_s
local WEAK_CYCLE_S = Economy.boss.weak_cycle_s
local WEAK_MULT = Economy.boss_weakpoint_mult
local ZONE_LENGTH_M = Economy.zone_length_m
local MAX_ZONES = #Economy.zones

local POD_FIRST_M = Economy.pods.first_m
local POD_SPACING_M = Economy.pods.spacing_m
local POD_REACH_M = Economy.units.pod_reach_m
local POD_CONFIRM_S = Economy.units.pod_confirm_s
local DASH_GRACE_S = Economy.dash_grace_s
local POD_GEMS_BASE = Economy.pods.gems_base
local POD_GEMS_PER_20M = Economy.pods.gems_per_20m
local POD_GEMS_MAX = Economy.pods.gems_max

local CARRIER_SLOW = Economy.megapod.carrier_slow
local MEGA_Z = Economy.megapod.lane_z_studs
local MEGA_SPAWN_X_M = Economy.megapod.spawn_x_m
local MEGA_END_M = Economy.megapod.lane_m + 1 -- column i spans i..i+1 m; the pod sits past the last one

local RING_CAP = 128

local AC = Economy.anticheat
-- One drift strike per time its own decay clears it (weight / decay): a drift-only player can never reach the kick line.
local DRIFT_STRIKE_GAP_S = AC.strike_weights.minor_drift / AC.strike_decay_per_s
local FLY_STRIKE_GAP_S = AC.movement.airborne_max_s
-- Root height (studs above the ground hit) up to which a character counts as standing.
local GROUNDED_Y = STANDING_ROOT_Y + AC.movement.grounded_tolerance_studs

-- Loose on purpose: every payload the client sends must pass; Lane's handlers still check the values.
local CUT_BATCH_SCHEMA = { { t = "table" } }
local RECALL_SCHEMA = { { t = "table", optional = true } }
local COLLECT_POD_SCHEMA = { { t = "table", fields = { index = { t = "number", int = true, min = 1 } } } }

local groundParams = RaycastParams.new()
groundParams.CollisionGroup = PLAYERS_GROUP -- Players do not collide with Players, so no character is hit
groundParams.RespectCanCollide = true

local onBankEvent = Instance.new("BindableEvent")
local onLaneEnterEvent = Instance.new("BindableEvent")
local onOutOfSporeEvent = Instance.new("BindableEvent")
local onBossKillEvent = Instance.new("BindableEvent")
local onHubReturnEvent = Instance.new("BindableEvent")
local onMegaPodLeaveEvent = Instance.new("BindableEvent")
local onColumnsCutEvent = Instance.new("BindableEvent")

local Lane = {}
Lane.onBank = onBankEvent.Event
Lane.onLaneEnter = onLaneEnterEvent.Event
Lane.onOutOfSpore = onOutOfSporeEvent.Event
Lane.onBossKill = onBossKillEvent.Event
Lane.onHubReturn = onHubReturnEvent.Event
Lane.onMegaPodLeave = onMegaPodLeaveEvent.Event
Lane.onColumnsCut = onColumnsCutEvent.Event -- (player, columns killed): Ultimate charge

local playerStates = {}
local planeParts = {}
local playerConns = {}
local charConns = {}
local airborneConns = {}
local friendSets = {}
local friendCounts = {}
local squadScratch = {}
local heartbeatPatch = {}
local rng = Random.new()

local cutBatchRemote = Remotes.get("CutBatch")
local recallRemote = Remotes.get("Recall")
local collectPodRemote = Remotes.get("CollectPod")
local laneDeltaRemote = Remotes.get("LaneDelta")
local hazardRemote = Remotes.get("Hazard")

local function getNow()
	return workspace:GetServerTimeNow()
end

local function isFiniteNumber(x)
	return type(x) == "number" and x == x and math.abs(x) < math.huge
end

local function isFiniteVector(v)
	return isFiniteNumber(v.X) and isFiniteNumber(v.Y) and isFiniteNumber(v.Z)
end

local function createRing(now, x)
	local ring = {
		t = table.create(RING_CAP),
		x = table.create(RING_CAP),
		head = 1,
		tail = 1,
		count = 1,
		cap = RING_CAP,
	}
	ring.t[1] = now
	ring.x[1] = x
	return ring
end

local function resetRing(ring, now, x)
	ring.head = 1
	ring.tail = 1
	ring.count = 1
	ring.t[1] = now
	ring.x[1] = x
end

local function recordPosition(ring, now, x, windowS)
	if ring.count == 0 then
		resetRing(ring, now, x)
	else
		if ring.count == ring.cap then
			ring.tail = (ring.tail % ring.cap) + 1
			ring.count -= 1
		end
		ring.head = (ring.head % ring.cap) + 1
		ring.t[ring.head] = now
		ring.x[ring.head] = x
		ring.count += 1
	end

	local cutoff = now - windowS
	while ring.count > 1 and ring.t[ring.tail] < cutoff do
		ring.tail = (ring.tail % ring.cap) + 1
		ring.count -= 1
	end

	local minX = ring.x[ring.tail]
	local maxX = minX
	local idx = ring.tail
	for _ = 2, ring.count do
		idx = (idx % ring.cap) + 1
		local v = ring.x[idx]
		if v < minX then
			minX = v
		end
		if v > maxX then
			maxX = v
		end
	end
	return minX, maxX
end

local function consumeTokenFromBucket(bucket, swingsPerSec, bucketSeconds, now)
	local cap = swingsPerSec * bucketSeconds
	local elapsed = math.max(0, now - bucket.lastRefill)
	bucket.lastRefill = now
	bucket.tokens = math.min(cap, bucket.tokens + elapsed * swingsPerSec)
	if bucket.tokens < 1 then
		return false
	end
	bucket.tokens -= 1
	return true
end

-- PRD crit (GDD math-spec): the whole part of the chance is a guaranteed tier, the fraction gets one PRD roll.
-- critN counts swings since the last hit, this one included; roll is uniform in [0, 1).
local function rollCrit(state, chance, roll)
	local f = chance - math.floor(chance)
	if f <= 0 then
		return Formulas.critTier(chance, false)
	end
	local hit = roll < Formulas.prdChance(f, state.critN)
	state.critN = if hit then 1 else state.critN + 1
	return Formulas.critTier(chance, hit)
end

-- Spore lost to one hazard hit: 0 inside the i-frame window, else the resisted loss; a hit opens the next window.
local function resolveHazard(state, rawLoss, resist, sporeCap, now)
	if rawLoss <= 0 or now < state.hazardIframeUntil then
		return 0
	end
	state.hazardIframeUntil = now + HAZARD_IFRAME_S
	return Formulas.hazardLoss(rawLoss, 0, sporeCap, { resist })
end

local function getBossWallX(zonesCleared)
	if zonesCleared < MAX_ZONES then
		return (zonesCleared + 1) * ZONE_LENGTH_M
	end
	return math.huge
end

local function isBossIndexValid(rawIndex, zonesCleared, recentMinX, recentMaxX, totalReachM)
	if not isFiniteNumber(rawIndex) or rawIndex ~= math.floor(rawIndex) or rawIndex >= 0 then
		return false
	end
	if zonesCleared >= MAX_ZONES then
		return false
	end
	local targetZone = zonesCleared + 1
	if rawIndex ~= -targetZone then
		return false
	end
	local bossX = targetZone * ZONE_LENGTH_M
	return bossX >= recentMinX - totalReachM and bossX <= recentMaxX + totalReachM
end

local function isIndexInCutWindow(index, recentMinX, recentMaxX, totalReachM, maxCol)
	if not isFiniteNumber(index) or index ~= math.floor(index) then
		return false
	end
	if index < 1 or index > maxCol then
		return false
	end
	return index >= recentMinX - totalReachM and index <= recentMaxX + totalReachM
end

-- Clears regrowAt on first firing so regrown HP never resets on later hits (LESSONS Round 10).
local function syncColumnRegrowth(state, col, now)
	local regrowTime = state.regrowAt[col]
	if regrowTime ~= nil and now >= regrowTime then
		state.hp[col] = REGROW_HP * Formulas.columnHp(col)
		state.regrown[col] = true
		state.regrowAt[col] = nil
		return true
	end
	return false
end

local function isColumnAlive(state, col, now)
	syncColumnRegrowth(state, col, now)
	local hp = state.hp[col]
	return hp == nil or hp > 0
end

-- GDD 02 boss rule: in reach, and the zone's last column is dead. Every damage source goes through this.
local function isBossOpen(state, zone, now)
	local bossX = zone * ZONE_LENGTH_M
	return state.recentMaxX >= bossX - TOTAL_REACH_M and not isColumnAlive(state, bossX, now)
end

local function findFirstLivingColumn(state, startCol, maxCol, now)
	for col = math.max(1, startCol), maxCol do
		if isColumnAlive(state, col, now) then
			return col
		end
	end
	return nil
end

local function computeRecallBank(bag, spore, sporeCap, inLane, redFrac, tapFee)
	if not inLane or spore <= 0 or sporeCap <= 0 or spore >= sporeCap * redFrac then
		return false, 0
	end
	local kept = bag * (1 - tapFee)
	local amount = if kept > 0 then Formulas.round3(kept) else 0
	return true, amount
end

local function isNearLivingBoss(serverX, zonesCleared)
	if zonesCleared >= MAX_ZONES then
		return false
	end
	local bossX = (zonesCleared + 1) * ZONE_LENGTH_M
	return math.abs(serverX - bossX) <= BOSS_THORN_PAUSE_M
end

local function stepThornWaves(state, prevServerX, dt, now, isAirborne)
	local waves = state.thornWaves
	if not waves or #waves == 0 then
		return 0
	end
	local sporeLoss = 0
	local recentlyAirborne = isAirborne or (now - (state.lastAirborne or 0)) <= THORN_JUMP_WINDOW_S
	local inDashGrace = now < (state.dashGraceUntil or 0)

	for i = #waves, 1, -1 do
		local wave = waves[i]
		if now >= wave.atUtc then
			local activeDt = math.min(dt, now - wave.atUtc)
			local prevWaveX = wave.x
			wave.x -= THORN_SPEED_MPS * activeDt

			if not wave.hit and prevWaveX >= prevServerX and wave.x <= state.serverX then
				wave.hit = true
				if not inDashGrace and not recentlyAirborne then
					sporeLoss += THORN_SPORE_LOSS_S
				end
			end

			if wave.x <= 0 then
				table.remove(waves, i)
			end
		end
	end
	return sporeLoss
end

local function checkHangingThornHit(state, rootY, now)
	if state.serverX < HANGING_START_M - HANGING_HALF_WIDTH_M then
		return 0
	end
	if now < (state.dashGraceUntil or 0) or rootY <= GROUND_Y + HANGING_TRIGGER_ROOT_STUDS then
		return 0
	end
	local n = math.floor((state.serverX - HANGING_START_M) / HANGING_SPACING_M + 0.5)
	if n < 0 then
		return 0
	end
	local thornX = HANGING_START_M + n * HANGING_SPACING_M
	if math.abs(state.serverX - thornX) <= HANGING_HALF_WIDTH_M and not state.hangingHit[n] then
		state.hangingHit[n] = true
		return HANGING_SPORE_LOSS_S
	end
	return 0
end

local function validateCollectPod(state, index, isAirborne)
	if not state.inLane or state.inMegaPod or state.spore <= 0 then
		return false, 0
	end
	if not isFiniteNumber(index) or index ~= math.floor(index) or index < 1 then
		return false, 0
	end
	if state.podsCollected[index] then
		return false, 0
	end
	if not isAirborne then
		return false, 0
	end
	local podX = POD_FIRST_M + (index - 1) * POD_SPACING_M
	if math.abs(podX - state.serverX) > POD_REACH_M then
		return false, 0
	end
	local gems = math.min(POD_GEMS_MAX, POD_GEMS_BASE + math.floor(podX / 20) * POD_GEMS_PER_20M)
	return true, gems
end

local function stepServerX(state, reportedX, dt, now, maxCol)
	local maxStep = math.max(0, WALK_MPS * MAXX_SPEED_SLACK * dt)
	local delta = reportedX - state.serverX
	local step = math.clamp(delta, -maxStep, maxStep)
	local nextX = state.serverX + step

	if step > 0 then
		local searchStart = math.min(state.frontierCol, math.max(1, math.floor(state.serverX) + 1))
		local firstLiving = findFirstLivingColumn(state, searchStart, maxCol, now)
		if firstLiving then
			-- Column i front edge sits at i - 1 m; moving right stays <= reach_m past it without pulling back.
			local forwardCap = math.max(state.serverX, (firstLiving - 1) + REACH_M)
			nextX = math.min(nextX, forwardCap)
		end
	end

	return math.clamp(nextX, HUB_MIN_X, maxCol)
end

local function getSporeCap(profile, buffs)
	local lungs = profile.Data.Upgrades.lungs or 0
	local sporeMult = if profile.Data.Passes.deep_lungs then Economy.passes.deep_lungs.spore_mult else 1
	return Formulas.sporeCap(lungs, sporeMult * (1 + (buffs or Pets.buffs(profile)).sporeCap))
end

local function getSquadHeroes(profile)
	table.clear(squadScratch)
	local squad = profile.Data.Squad
	local heroes = profile.Data.Heroes
	if type(squad) ~= "table" or type(heroes) ~= "table" or #squad == 0 then
		return squadScratch
	end

	local heroesMod = Config:FindFirstChild("Heroes")
	local heroCatalog = nil
	if heroesMod then
		local ok, mod = pcall(require, heroesMod)
		if ok and type(mod) == "table" then
			heroCatalog = mod
		end
	end

	local byUid = {}
	for _, entry in heroes do
		if type(entry) == "table" and entry.uid ~= nil then
			byUid[entry.uid] = entry
		end
	end

	for _, uid in squad do
		local owned = byUid[uid]
		if owned then
			local rarity = owned.rarity
			if rarity == nil and heroCatalog and owned.heroId and heroCatalog[owned.heroId] then
				rarity = heroCatalog[owned.heroId].rarity
			end
			if rarity then
				table.insert(squadScratch, {
					rarity = rarity,
					shiny = owned.shiny,
					stars = owned.stars,
					trait = owned.trait,
				})
			end
		end
	end
	return squadScratch
end

local function ensureCollisionGroup()
	if not PhysicsService:IsCollisionGroupRegistered(PLAYERS_GROUP) then
		PhysicsService:RegisterCollisionGroup(PLAYERS_GROUP)
	end
	PhysicsService:CollisionGroupSetCollidable(PLAYERS_GROUP, PLAYERS_GROUP, false)
end

local function setCharacterCollisionGroup(player, character)
	if charConns[player] then
		charConns[player]:Disconnect()
		charConns[player] = nil
	end
	if airborneConns[player] then
		airborneConns[player]:Disconnect()
		airborneConns[player] = nil
	end
	for _, desc in character:GetDescendants() do
		if desc:IsA("BasePart") then
			desc.CollisionGroup = PLAYERS_GROUP
		end
	end
	charConns[player] = character.DescendantAdded:Connect(function(desc)
		if desc:IsA("BasePart") then
			desc.CollisionGroup = PLAYERS_GROUP
		end
	end)
end

local function getOrCreatePlaneAttachment(player)
	local existing = planeParts[player]
	if existing and existing.Parent then
		local attachment = existing:FindFirstChild("PlaneNormal")
		if attachment then
			return attachment
		end
		existing:Destroy()
	end

	local part = Instance.new("Part")
	part.Name = "PlanePart_" .. tostring(player.UserId)
	part.Size = Vector3.new(1, 1, 1)
	part.Position = Vector3.zero
	part.Anchored = true
	part.Transparency = 1
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Parent = workspace

	local attachment = Instance.new("Attachment")
	attachment.Name = "PlaneNormal"
	attachment.Orientation = Vector3.new(0, -90, 0)
	attachment.Parent = part

	planeParts[player] = part
	return attachment
end

local function moveRoot(rootPart, xM, z)
	rootPart.AssemblyLinearVelocity = Vector3.zero
	rootPart.AssemblyAngularVelocity = Vector3.zero
	local pos = Vector3.new(xM * STUDS_PER_M, STANDING_ROOT_Y, z)
	rootPart.CFrame = CFrame.lookAt(pos, pos + Vector3.new(1, 0, 0))
end

local function moveRootToHubSpawn(rootPart)
	moveRoot(rootPart, SPAWN_X_M, 0)
end

local function flushLaneDelta(player, state, now, force)
	if #state.deltaQueue == 0 then
		return
	end
	if not force and (now - state.lastDeltaFlush) < DELTA_INTERVAL_S then
		return
	end
	state.lastDeltaFlush = now
	if player.Parent == Players then
		laneDeltaRemote:FireClient(player, state.deltaQueue)
	end
	table.clear(state.deltaQueue)
end

local function updateBestDepth(player, state, profile, now, force)
	local depthInt = math.floor(math.max(state.runMaxX, state.serverX))
	if depthInt <= profile.Data.BestDepth then
		return
	end
	if not force and (now - state.lastBestDepthWrite) < BEST_DEPTH_PUSH_S then
		return
	end
	profile.Data.BestDepth = depthInt
	if depthInt >= Economy.launch.badge_depth_150 then
		task.spawn(require(Server:WaitForChild("Badges")).award, player, "depth_150") -- lazy: Badges requires Lane
	end
	state.lastBestDepthWrite = now
	PlayerData.pushState(player, { BestDepth = depthInt })
end

local function logDelveEnd(player, state, reason)
	local maxX = math.max(0, state.runMaxX)
	local zone = Formulas.zoneAt(math.max(1, math.ceil(maxX)))
	Telemetry.log(player, "delve_end", maxX, {
		reason = reason,
		is_auto = false,
		zone = zone,
	})
end

local function resetLaneRun(state, profile, now)
	state.bag = 0
	state.inLane = false
	state.runMaxX = 0
	state.frontierCol = 1
	table.clear(state.hp)
	table.clear(state.regrowAt)
	table.clear(state.regrown)
	table.clear(state.thornWaves)
	table.clear(state.hangingHit)
	table.clear(state.podsCollected)
	state.nextWaveWarnAt = 0
	state.lastAirborne = 0
	state.dashGraceUntil = 0
	state.fieldUntil = 0
	state.combo = 0
	state.lastKillAt = 0
	state.critN = 1
	state.hazardIframeUntil = 0
	state.bossHp = 0
	state.weakStartUtc = 0
	state.lastWeakWindow = -1
	state.spore = getSporeCap(profile)
	state.lastDeltaFlush = now
end

-- Dash (GDD 02): hits each column j from the start in order and stops at the front edge (j - 1) of the first
-- survivor, never behind the start; hit(j) returns true when column j is dead afterwards.
local function dashStopX(startX, targetX, hit)
	for j = math.floor(startX) + 1, math.ceil(targetX) do
		if not hit(j) then
			return math.max(startX, j - 1)
		end
	end
	return targetX
end

local function teleport(state, now, xM, z)
	state.serverX = xM
	resetRing(state.ring, now, xM)
	state.recentMinX = xM
	state.recentMaxX = xM
	state.teleportTargetX = xM
	state.teleportStartedAt = now
	state.teleportGraceUntil = now + TELEPORT_GRACE_MAX_S
	state.moveGraceUntil = now + TELEPORT_GRACE_MAX_S -- anti-cheat ignores stale client samples after any server move
	state.lastRawX = nil
	state.groundX, state.groundY = xM, STANDING_ROOT_Y
	if state.rootPart and state.rootPart.Parent then
		moveRoot(state.rootPart, xM, z)
	end
end

local function teleportToHub(state, now)
	teleport(state, now, SPAWN_X_M, 0)
end

local function completeBank(player, state, profile, reason, amountOverride)
	local now = getNow()
	if state.autoDelve == "retreat" then
		state.autoDelve = "on" -- banked: the next Auto run starts
		state.autoHazardHits = 0
		PlayerData.pushState(player, { autoDelve = "on" })
	end
	flushLaneDelta(player, state, now, true)
	updateBestDepth(player, state, profile, now, true)

	local amount
	if amountOverride ~= nil then
		amount = amountOverride
	else
		amount = if state.bag > 0 then Formulas.round3(state.bag) else 0
	end
	local wasFirstBank = false
	local patch = {
		bag = 0,
		combo = 0,
		weakStartUtc = 0,
	}

	if amount > 0 then
		wasFirstBank = not profile.Data.FirstBankDone
		profile.Data.Coins += amount
		profile.Data.FirstBankDone = true
		patch.Coins = profile.Data.Coins
		patch.FirstBankDone = true
	end

	logDelveEnd(player, state, reason)
	resetLaneRun(state, profile, now)
	patch.spore = state.spore

	if reason == "recall" then
		patch.recall = amount
	elseif reason == "out_of_spore" and amount == 0 then
		patch.outOfSpore = true
	end

	PlayerData.pushState(player, patch)

	-- A walk-in bank leaves the player where they stand: teleporting them felt like a glitch (owner report 2026-12-23).
	if reason == "recall" or reason == "out_of_spore" then
		teleportToHub(state, now)
	end

	if amount > 0 then
		onBankEvent:Fire(player, amount, wasFirstBank)
	end
	onHubReturnEvent:Fire(player, false)
end

local function outOfSpore(player)
	local state = playerStates[player]
	local profile = PlayerData.get(player)
	if not state or not profile or not state.inLane then
		return
	end

	local now = getNow()
	if not profile.Data.FirstBankDone then
		completeBank(player, state, profile, "out_of_spore")
		return
	end

	flushLaneDelta(player, state, now, true)
	updateBestDepth(player, state, profile, now, true)

	local depth = math.floor(math.max(state.runMaxX, state.serverX))
	local bagAmount = if state.bag > 0 then Formulas.round3(state.bag) else 0

	logDelveEnd(player, state, "out_of_spore")
	resetLaneRun(state, profile, now)

	local patch = {
		bag = 0,
		combo = 0,
		spore = state.spore,
		weakStartUtc = 0,
	}
	local hasKeepLoot = bagAmount > 0
	if hasKeepLoot then
		profile.Data.PendingKeepLootBag = bagAmount
		profile.Data.LastKeepLootBag = bagAmount
		patch.PendingKeepLootBag = bagAmount
		patch.LastKeepLootBag = bagAmount
	else
		patch.outOfSpore = true
	end

	PlayerData.pushState(player, patch)
	teleportToHub(state, now)
	onOutOfSporeEvent:Fire(player, depth, bagAmount)
	onHubReturnEvent:Fire(player, hasKeepLoot)
end

local function waitForCharacterParent(player, character)
	if character.Parent then
		return true
	end
	local thread = coroutine.running()
	local done = false
	local connChar, connPlayer, connProp
	local function finish()
		if not done then
			done = true
			connChar:Disconnect()
			connPlayer:Disconnect()
			connProp:Disconnect()
			task.spawn(thread)
		end
	end
	local function check()
		if character.Parent ~= nil or player.Parent ~= Players or player.Character ~= character then
			finish()
		end
	end
	connChar = character.AncestryChanged:Connect(check)
	connPlayer = player.AncestryChanged:Connect(check)
	connProp = player:GetPropertyChangedSignal("Character"):Connect(check)
	task.delay(5, finish)
	coroutine.yield()
	return character.Parent ~= nil and player.Parent == Players and player.Character == character
end

local function onCharacterAdded(player, character)
	if not waitForCharacterParent(player, character) then
		return
	end
	local rootPart = character:FindFirstChild("HumanoidRootPart") or character:WaitForChild("HumanoidRootPart", 5)
	local humanoid = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 5)
	if player.Parent ~= Players or player.Character ~= character or not rootPart or not humanoid or not character.Parent then
		return
	end

	setCharacterCollisionGroup(player, character)
	if airborneConns[player] then
		airborneConns[player]:Disconnect()
		airborneConns[player] = nil
	end
	airborneConns[player] = humanoid.StateChanged:Connect(function(_, newState)
		if newState == Enum.HumanoidStateType.Jumping or newState == Enum.HumanoidStateType.Freefall then
			local st = playerStates[player]
			if st then
				st.lastAirborne = getNow()
			end
		end
	end)
	humanoid.UseJumpPower = false
	humanoid.JumpHeight = JUMP_HEIGHT
	humanoid.WalkSpeed = WALK_SPEED
	humanoid.HipHeight = math.max(0, STANDING_ROOT_Y - rootPart.Size.Y / 2)

	local planeAttachment = getOrCreatePlaneAttachment(player)
	local rootAttachment = rootPart:FindFirstChild("LaneRootAttachment")
	if not rootAttachment then
		rootAttachment = Instance.new("Attachment")
		rootAttachment.Name = "LaneRootAttachment"
		rootAttachment.Parent = rootPart
	end
	local plane = rootPart:FindFirstChildOfClass("PlaneConstraint")
	if not plane then
		plane = Instance.new("PlaneConstraint")
		plane.Attachment0 = planeAttachment
		plane.Attachment1 = rootAttachment
		plane.Parent = rootPart
	end

	local state = playerStates[player]
	if state then
		state.rootPart = rootPart
		state.humanoid = humanoid
		if state.inMegaPod then
			onMegaPodLeaveEvent:Fire(player)
		elseif state.inLane then
			outOfSpore(player)
		else
			teleportToHub(state, getNow())
		end
	else
		moveRootToHubSpawn(rootPart)
	end
end

local function logCutReject(player, state, reason, now)
	if now - state.lastCutRejectLog >= CUT_REJECT_LOG_S then
		state.lastCutRejectLog = now
		Telemetry.log(player, "cut_reject", 1, { reason = reason })
	end
end

local function advanceFrontier(state, now)
	local nextCol = state.frontierCol
	while not isColumnAlive(state, nextCol, now) do
		nextCol += 1
	end
	state.frontierCol = nextCol
end

local function recountFriends(player)
	local set = friendSets[player]
	if not set then
		friendCounts[player] = nil
		return
	end
	local count = 0
	for _ in set do
		count += 1
	end
	friendCounts[player] = count
end

-- Checks only the joining player against current players and updates both sides symmetrically.
local function trackPlayerFriends(player)
	friendSets[player] = {}
	friendCounts[player] = 0
	for _, other in Players:GetPlayers() do
		if other ~= player and other.Parent == Players and friendSets[other] then
			task.spawn(function()
				local ok, isFriend = pcall(player.IsFriendsWithAsync, player, other.UserId)
				if
					not ok
					or not isFriend
					or player.Parent ~= Players
					or other.Parent ~= Players
					or not friendSets[player]
					or not friendSets[other]
				then
					return
				end
				friendSets[player][other] = true
				friendSets[other][player] = true
				recountFriends(player)
				recountFriends(other)
			end)
		end
	end
end

local function setupPlayerConnections(player)
	if playerConns[player] then
		return
	end
	getOrCreatePlaneAttachment(player)
	playerConns[player] = player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	if player.Character then
		task.spawn(onCharacterAdded, player, player.Character)
	end
	trackPlayerFriends(player)
end

function Lane.initPlayer(player)
	if playerStates[player] then
		return
	end
	local profile = PlayerData.get(player)
	if not profile then
		return
	end

	setupPlayerConnections(player)

	local now = getNow()
	local cap = getSporeCap(profile)
	local swingsPerSec = Formulas.swingsPerSec(profile.Data.Upgrades.speed or 0)
	local rootPart = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")

	local state = {
		serverX = SPAWN_X_M,
		ring = createRing(now, SPAWN_X_M),
		recentMinX = SPAWN_X_M,
		recentMaxX = SPAWN_X_M,
		teleportStartedAt = now,
		teleportGraceUntil = now + TELEPORT_GRACE_MAX_S,
		teleportTargetX = SPAWN_X_M,
		moveGraceUntil = now + TELEPORT_GRACE_MAX_S,
		moveCredit = MovementGuard.fullCredit(),
		lastRawX = nil,
		prevRootY = nil,
		airborneSince = nil,
		flying = false,
		groundX = SPAWN_X_M,
		groundY = STANDING_ROOT_Y,
		lastFlyStrikeAt = 0,
		lastDriftStrikeAt = 0,
		hp = {},
		regrowAt = {},
		regrown = {},
		frontierCol = 1,
		bag = 0,
		spore = cap,
		inLane = false,
		inMegaPod = false,
		megaFrontX = 1,
		carrier = false,
		runMaxX = 0,
		activeAnchorX = SPAWN_X_M,
		lastActiveUtc = now,
		lastBestDepthWrite = now,
		autoDelve = "off",
		autoHazardHits = 0,
		lastCutRejectLog = 0,
		lastRecallAttempt = 0,
		lastPodAttempt = 0,
		thornWaves = {},
		nextWaveWarnAt = 0,
		hangingHit = {},
		podsCollected = {},
		lastAirborne = 0,
		dashGraceUntil = 0,
		combo = 0,
		lastKillAt = 0,
		critN = 1,
		hazardIframeUntil = 0,
		bossHp = 0,
		weakStartUtc = 0,
		lastWeakWindow = -1,
		batchWindowStart = now,
		batchCount = 0,
		kickWindowStart = now,
		kickBadCount = 0,
		deltaQueue = table.create(16),
		lastDeltaFlush = now,
		bucket = {
			tokens = swingsPerSec * BUCKET_S,
			lastRefill = now,
		},
		rootPart = rootPart,
		humanoid = humanoid,
	}
	playerStates[player] = state

	if rootPart and rootPart.Parent then
		moveRootToHubSpawn(rootPart)
	end
end

function Lane.removePlayer(player)
	local state = playerStates[player]
	if state then
		if state.inLane then
			local profile = PlayerData.get(player)
			if profile then
				updateBestDepth(player, state, profile, getNow(), true)
			end
			logDelveEnd(player, state, "disconnect")
		end
		playerStates[player] = nil
	end

	if playerConns[player] then
		playerConns[player]:Disconnect()
		playerConns[player] = nil
	end
	if charConns[player] then
		charConns[player]:Disconnect()
		charConns[player] = nil
	end
	if airborneConns[player] then
		airborneConns[player]:Disconnect()
		airborneConns[player] = nil
	end
	if planeParts[player] then
		planeParts[player]:Destroy()
		planeParts[player] = nil
	end
	local oldSet = friendSets[player]
	friendSets[player] = nil
	friendCounts[player] = nil
	if oldSet then
		for other in oldSet do
			local otherSet = friendSets[other]
			if otherSet and otherSet[player] then
				otherSet[player] = nil
				recountFriends(other)
			end
		end
	end
end

-- onLoaded is a deferred BindableEvent, so Bootstrap can ask before initPlayer ran: init on demand.
local function getState(player)
	if not playerStates[player] then
		Lane.initPlayer(player)
	end
	return playerStates[player]
end

function Lane.getAutoDelve(player)
	local state = playerStates[player]
	return if state then state.autoDelve else "off"
end

function Lane.setAutoDelve(player, on)
	local state = getState(player)
	if not state then
		return
	end
	state.autoDelve = if on then "on" else "off"
	state.autoHazardHits = 0
	PlayerData.pushState(player, { autoDelve = state.autoDelve })
end

function Lane.getInitState(player)
	local state = getState(player)
	return {
		spore = if state then state.spore else Economy.spore_base_s,
		bag = if state then state.bag else 0,
		weakStartUtc = if state then state.weakStartUtc else 0,
		autoDelve = if state then state.autoDelve else "off",
		inMegaPod = state ~= nil and state.inMegaPod,
	}
end

function Lane.getSpore(player)
	local state = getState(player)
	return if state then state.spore else 0
end

function Lane.getBag(player)
	local state = getState(player)
	return if state then state.bag else 0
end

function Lane.getServerX(player)
	local state = playerStates[player]
	return if state then state.serverX else SPAWN_X_M
end

function Lane.isInLane(player)
	local state = playerStates[player]
	return state ~= nil and state.inLane == true
end

-- True while MovementGuard flags the player as flying; Slam and CollectPod are refused meanwhile.
function Lane.isFlying(player)
	local state = playerStates[player]
	return state ~= nil and state.flying == true
end

function Lane.isInMegaPod(player)
	local state = playerStates[player]
	return state ~= nil and state.inMegaPod == true
end

-- WalkSpeed and the server speed limit for whoever holds the pod.
function Lane.setCarrier(player, on)
	local state = playerStates[player]
	if not state then
		return
	end
	state.carrier = on == true
	if state.humanoid and state.humanoid.Parent then
		state.humanoid.WalkSpeed = if state.carrier then WALK_SPEED * (1 - CARRIER_SLOW) else WALK_SPEED
	end
end

-- Enters or leaves the shared lane; calling it again while inside only moves the front column (frontX, metres).
-- Returns true when the player is in the lane afterwards.
function Lane.setMegaPod(player, on, frontX)
	local state = playerStates[player]
	local profile = PlayerData.get(player)
	if not state or not profile then
		return false
	end
	if on then
		if state.inLane then
			return false
		end
		state.megaFrontX = frontX
		if state.inMegaPod then
			return true
		end
	elseif not state.inMegaPod then
		return false
	end

	state.inMegaPod = on
	local plane = planeParts[player]
	if plane then
		plane.Position = Vector3.new(0, 0, if on then MEGA_Z else 0)
	end
	if on then
		if profile.Data.PendingKeepLootBag > 0 then
			profile.Data.PendingKeepLootBag = 0
			PlayerData.pushState(player, { PendingKeepLootBag = 0 })
		end
		teleport(state, getNow(), MEGA_SPAWN_X_M, MEGA_Z)
	else
		Lane.setCarrier(player, false)
		teleportToHub(state, getNow())
	end
	PlayerData.pushState(player, { inMegaPod = on })
	return on
end

-- A valid Mega-Pod cut counts as activity for playtime Gems.
function Lane.markActive(player)
	local state = playerStates[player]
	if state then
		state.lastActiveUtc = getNow()
	end
end

function Lane.computeSwingDamage(player)
	local profile = PlayerData.get(player)
	if not profile then
		return 0
	end
	local state = playerStates[player]
	return Formulas.swingDamage({
		bladeL = profile.Data.Upgrades.blade or 0,
		zonesCleared = profile.Data.ZoneCleared or 0,
		squad = getSquadHeroes(profile),
		rebirths = profile.Data.Rebirths or 0,
		fieldMult = 1,
		petDamage = Pets.buffs(profile).dmg,
	}) * Formulas.comboMult(if state then state.combo else 0)
end

function Lane.getLastActiveUtc(player)
	local state = playerStates[player]
	return if state then state.lastActiveUtc else 0
end

function Lane.syncSpore(player)
	local state = playerStates[player]
	local profile = PlayerData.get(player)
	if not state or not profile then
		return
	end
	local cap = getSporeCap(profile)
	if not state.inLane then
		state.spore = cap
	else
		state.spore = math.min(state.spore, cap)
	end
	PlayerData.pushState(player, { spore = state.spore })
end

function Lane.refreshUpgrades(player)
	Lane.syncSpore(player)
end

function Lane.consumeSwingToken(player)
	local state = playerStates[player]
	local profile = PlayerData.get(player)
	if not state or not profile then
		return false
	end
	local swingsPerSec = Formulas.swingsPerSec(profile.Data.Upgrades.speed or 0)
	return consumeTokenFromBucket(state.bucket, swingsPerSec, BUCKET_S, getNow())
end

-- Returns killed, leftover: leftover is the overkill of a kill, 0 for a plain hit, nil when the column was already dead.
local function damageColumn(state, col, dmg, critTier, now, yieldMult, restrictedVip, coins2x, rebirths, friends)
	if not isColumnAlive(state, col, now) then
		return false, nil
	end
	local wasRegrown = state.regrown[col] == true
	local fullHp = Formulas.columnHp(col)
	local maxHp = if wasRegrown then REGROW_HP * fullHp else fullHp
	if state.hp[col] == nil then
		state.hp[col] = fullHp
	end

	state.hp[col] -= dmg
	state.lastActiveUtc = now

	if state.hp[col] <= 0 then
		local leftover = -state.hp[col]
		state.hp[col] = 0
		state.regrown[col] = nil
		local regrowAt = now + REGROW_S
		state.regrowAt[col] = regrowAt
		advanceFrontier(state, now)

		local paid = Formulas.coinsPaid(col, {
			regrown = wasRegrown,
			rebirths = rebirths,
			coins2x = coins2x,
			friends = friends,
			yieldMult = yieldMult,
			autoDelve = state.autoDelve ~= "off", -- Auto pays auto_delve.coin_mult (guardrail 7)
			restrictedVip = restrictedVip,
		})
		state.bag += paid

		table.insert(state.deltaQueue, {
			index = col,
			hpFraction = 0,
			dmg = dmg,
			crit = critTier >= 1,
			critTier = critTier,
			regrowAt = regrowAt,
		})
		return true, leftover
	end

	table.insert(state.deltaQueue, {
		index = col,
		hpFraction = state.hp[col] / maxHp,
		dmg = dmg,
		crit = critTier >= 1,
		critTier = critTier,
	})
	return false, 0
end

local function addCombo(state, kills, now)
	state.combo += kills
	state.lastKillAt = now
end

function Lane.damageColumns(player, firstCol, lastCol, dmg, isCrit)
	local state = playerStates[player]
	local profile = PlayerData.get(player)
	if not state or not profile or not state.inLane or state.spore <= 0 then
		return
	end
	local now = getNow()
	local yieldMult = LiveOps.current().yieldMult * (1 + Pets.buffs(profile).amber)
	local restrictedVip = profile.Data.Passes.vip == true and PlayerData.isRestricted(player)
	local coins2x = profile.Data.Passes.coins2x == true
	local rebirths = profile.Data.Rebirths or 0
	local friends = friendCounts[player] or 0
	local bagChanged = false
	local killed = 0
	local tier = if isCrit then 1 else 0
	for col = math.max(1, firstCol), lastCol do
		if damageColumn(state, col, dmg, tier, now, yieldMult, restrictedVip, coins2x, rebirths, friends) then
			bagChanged = true
			killed += 1
		end
	end
	if bagChanged then
		addCombo(state, killed, now)
		PlayerData.pushState(player, { bag = state.bag, combo = state.combo })
		onColumnsCutEvent:Fire(player, killed)
	end
end

-- Ultimate field (GDD 02): the caster's multiplier for `seconds`; a recast restarts it, no stacking.
function Lane.setField(player, fieldMult, seconds)
	local state = playerStates[player]
	if not state or not state.inLane then
		return
	end
	state.fieldMult = fieldMult
	state.fieldUntil = getNow() + seconds
end

-- Ultimate dash (GDD 02): moves serverX and the character up to moveM forward through the columns it kills.
function Lane.dash(player, moveM, dmg)
	local state = playerStates[player]
	local profile = PlayerData.get(player)
	if not state or not profile or not state.inLane or state.spore <= 0 then
		return
	end
	local now = getNow()
	local zonesCleared = profile.Data.ZoneCleared or 0
	local maxCol = getBossWallX(zonesCleared)
	local startX = state.serverX
	local targetX = math.min(startX + moveM, maxCol)
	local stopX = dashStopX(startX, targetX, function(col)
		if isColumnAlive(state, col, now) then
			Lane.damageColumns(player, col, col, dmg, false)
		end
		return not isColumnAlive(state, col, now)
	end)
	if stopX >= maxCol and zonesCleared < MAX_ZONES then
		Lane.damageBoss(player, dmg, { useCutWidth = true })
	end
	if stopX > startX then
		teleport(state, now, stopX, 0)
	end
	state.dashGraceUntil = now + DASH_GRACE_S
end

-- True on the first Slam of an open weak-point window; also returns the window to remember.
function Lane.weakHit(weakStartUtc, now, lastWindow)
	local elapsed = math.max(0, now - weakStartUtc)
	local windowIdx = math.floor(elapsed / WEAK_CYCLE_S)
	if weakStartUtc > 0 and elapsed % WEAK_CYCLE_S < WEAK_OPEN_S and lastWindow ~= windowIdx then
		return true, windowIdx
	end
	return false, lastWindow
end

function Lane.damageBoss(player, dmg, opts)
	local state = playerStates[player]
	local profile = PlayerData.get(player)
	if not state or not profile or not state.inLane or state.spore <= 0 then
		return false
	end
	local zonesCleared = profile.Data.ZoneCleared or 0
	if zonesCleared >= MAX_ZONES then
		return false
	end

	local zone = zonesCleared + 1
	local now = getNow()
	if not isBossOpen(state, zone, now) then
		return false
	end
	local maxHp = Formulas.bossHp(zone)

	if state.bossHp <= 0 then
		state.bossHp = maxHp
		state.weakStartUtc = now
		state.lastWeakWindow = -1
		PlayerData.pushState(player, { weakStartUtc = now })
	end

	local hitDmg = dmg * (opts and opts.buffs or Pets.buffs(profile)).bossMult
	if opts and opts.isSlam then
		local isWeak, window = Lane.weakHit(state.weakStartUtc, now, state.lastWeakWindow)
		if isWeak then
			state.lastWeakWindow = window
			hitDmg *= WEAK_MULT
		end
	end

	local width = if opts and opts.useCutWidth == false then 1 else Formulas.cutWidth(profile.Data.Upgrades.blade or 0)
	local totalDmg = hitDmg * width
	local critTier = if opts then opts.critTier or 0 else 0

	state.bossHp = math.max(0, state.bossHp - totalDmg)
	state.lastActiveUtc = now

	if state.bossHp <= 0 then
		state.bossHp = 0
		state.weakStartUtc = 0
		state.lastWeakWindow = -1
		profile.Data.ZoneCleared = zone
		task.spawn(require(Server:WaitForChild("Badges")).award, player, if zone >= 2 then "zone2_boss" else "first_boss")
		table.insert(state.deltaQueue, {
			index = -zone,
			hpFraction = 0,
			dmg = totalDmg,
			crit = critTier >= 1,
			critTier = critTier,
		})
		flushLaneDelta(player, state, now, true)
		PlayerData.pushState(player, {
			weakStartUtc = 0,
			ZoneCleared = zone,
		})
		onBossKillEvent:Fire(player, zone)
	else
		table.insert(state.deltaQueue, {
			index = -zone,
			hpFraction = state.bossHp / maxHp,
			dmg = totalDmg,
			crit = critTier >= 1,
			critTier = critTier,
		})
	end
	return true
end

function Lane.onCutBatch(player, frontIndices)
	local state = playerStates[player]
	local profile = PlayerData.get(player)
	if not state or not profile or state.inMegaPod or type(frontIndices) ~= "table" then
		return
	end

	local now = getNow()
	if now - state.batchWindowStart >= 1 then
		state.batchWindowStart = now
		state.batchCount = 0
	end
	state.batchCount += 1
	if state.batchCount > CUT_BATCHES_PER_S then
		return
	end

	if state.spore <= 0 then
		logCutReject(player, state, "spore_zero", now)
		return
	end

	local zonesCleared = profile.Data.ZoneCleared or 0
	local maxCol = getBossWallX(zonesCleared)
	local bladeL = profile.Data.Upgrades.blade or 0
	local width = Formulas.cutWidth(bladeL)
	local pb = Pets.buffs(profile)
	-- No combo here: it rises with every kill, so each hit multiplies it in below. The client predicts with the last pushed combo.
	local baseDmg = Formulas.swingDamage({
		bladeL = bladeL,
		zonesCleared = zonesCleared,
		squad = getSquadHeroes(profile),
		rebirths = profile.Data.Rebirths or 0,
		fieldMult = if now < (state.fieldUntil or 0) then state.fieldMult else 1,
		petDamage = pb.dmg,
	})
	local critChance = CRIT_CHANCE + pb.critChance
	-- The client sends swings at its own rate (fCap); pet haste lifts the rate the server credits (fRaw), paid as extra hits per token.
	local swingRate = Formulas.swingsPerSec(profile.Data.Upgrades.speed or 0)
	local yieldMult = LiveOps.current().yieldMult * (1 + pb.amber)
	local restrictedVip = profile.Data.Passes.vip == true and PlayerData.isRestricted(player)
	local coins2x = profile.Data.Passes.coins2x == true
	local rebirths = profile.Data.Rebirths or 0
	local friends = friendCounts[player] or 0

	local maxEntries = math.min(#frontIndices, CUT_ENTRIES_MAX)
	local bagChanged = false
	local killed = 0
	local hasKickViolation = false

	for entryIdx = 1, maxEntries do
		if not Lane.consumeSwingToken(player) then
			logCutReject(player, state, "no_token", now)
			continue
		end

		local rawIndex = frontIndices[entryIdx]
		if not isFiniteNumber(rawIndex) or rawIndex ~= math.floor(rawIndex) or rawIndex == 0 then
			continue
		end

		-- Rewrite dead boss-boundary column to the boss index before running the boss rule (GDD 02).
		if zonesCleared < MAX_ZONES then
			local nextZone = zonesCleared + 1
			local bossCol = nextZone * ZONE_LENGTH_M
			if rawIndex == bossCol and not isColumnAlive(state, bossCol, now) then
				rawIndex = -nextZone
			end
		end

		if rawIndex < 0 then
			-- Fresh ZoneCleared: an earlier entry in this batch may have killed the boss.
			local cleared = profile.Data.ZoneCleared or 0
			if not isBossIndexValid(rawIndex, cleared, state.recentMinX, state.recentMaxX, TOTAL_REACH_M) then
				logCutReject(player, state, "boss_rule", now)
				continue
			end
			local _, hits = Formulas.multiStrike(swingRate * (1 + pb.swingSpeed), swingRate, rng:NextNumber())
			for hit = 1, math.max(1, hits) do
				local tier = rollCrit(state, critChance, rng:NextNumber())
				local dmg = baseDmg * Formulas.comboMult(state.combo) * Formulas.critMult(tier)
				if not Lane.damageBoss(player, dmg, { critTier = tier, useCutWidth = true, buffs = pb }) then
					if hit == 1 then
						logCutReject(player, state, "boss_rule", now)
					end
					break
				end
			end
			continue
		end

		if rawIndex > state.recentMaxX + KICK_SLACK_M then
			hasKickViolation = true
		end
		-- A living column the server still holds behind the swing (its earlier cut was rejected) takes the hit first;
		-- forward-only redirect left it alive forever and the movement cap rubber-banded the player (2026-12-23).
		local windowStart = math.max(1, math.ceil(state.recentMinX - TOTAL_REACH_M))
		if not isIndexInCutWindow(rawIndex, state.recentMinX, state.recentMaxX, TOTAL_REACH_M, maxCol) then
			-- A client ahead of the server (its first swings landed while the server still had it in the hub) spends
			-- the swing on the nearest column the server allows; rejecting it kept that column alive and snapped it back.
			local reachEnd = math.min(maxCol, math.floor(state.recentMaxX + TOTAL_REACH_M))
			local fallback = findFirstLivingColumn(state, windowStart, reachEnd, now)
			if not fallback then
				logCutReject(player, state, "beyond_reach", now)
				continue
			end
			rawIndex = fallback
		end
		local targetIndex = findFirstLivingColumn(state, windowStart, rawIndex, now) or rawIndex
		if not isColumnAlive(state, targetIndex, now) then
			local maxAdvance = math.min(maxCol, math.floor(state.serverX + REACH_M))
			targetIndex = findFirstLivingColumn(state, targetIndex + 1, maxAdvance, now)
			if not targetIndex then
				continue
			end
		end

		local _, hits = Formulas.multiStrike(swingRate * (1 + pb.swingSpeed), swingRate, rng:NextNumber())
		for hit = 1, math.max(1, hits) do
			if hit > 1 then -- an earlier hit may have killed the target: the next one goes to the next living column in reach
				targetIndex = findFirstLivingColumn(state, targetIndex, math.min(maxCol, math.floor(state.serverX + REACH_M)), now)
				if not targetIndex then
					break
				end
			end
			local tier = rollCrit(state, critChance, rng:NextNumber())
			local dmg = baseDmg * Formulas.comboMult(state.combo) * Formulas.critMult(tier)
			local carry = 0 -- half the overkill of a dead column rolls on to the next living one inside the width, never past the boss wall
			for offset = 0, width - 1 do
				local col = targetIndex + offset
				if col > maxCol then
					break
				end
				local dead, leftover = damageColumn(state, col, dmg + carry, tier, now, yieldMult, restrictedVip, coins2x, rebirths, friends)
				if leftover then
					carry = if dead then Formulas.overkillCarry(leftover) else 0
				end
				if dead then
					bagChanged = true
					killed += 1
					addCombo(state, 1, now)
				end
			end
		end
	end

	if bagChanged then
		PlayerData.pushState(player, { bag = state.bag, combo = state.combo })
		onColumnsCutEvent:Fire(player, killed)
	end

	if hasKickViolation then
		if now - state.kickWindowStart >= KICK_WINDOW_S then
			state.kickWindowStart = now
			state.kickBadCount = 0
		end
		state.kickBadCount += 1
		if state.kickBadCount > KICK_COUNT then
			Telemetry.log(player, "cut_reject", 1, { reason = "kick" })
			warn(("[lane] repeated out-of-reach CutBatch user=%d"):format(player.UserId))
			Enforcement.strike(player, "bad_payload")
		end
	end
end

function Lane.recall(player)
	local state = playerStates[player]
	local profile = PlayerData.get(player)
	if not state or not profile then
		return
	end

	local now = getNow()
	if now - state.lastRecallAttempt < 1 / DEFAULT_REMOTE_PER_S then
		return
	end
	state.lastRecallAttempt = now

	local cap = getSporeCap(profile)
	local allowed, amount = computeRecallBank(state.bag, state.spore, cap, state.inLane, RECALL_RED_FRAC, RECALL_TAP_FEE)
	if not allowed then
		return
	end

	completeBank(player, state, profile, "recall", amount)
end

local function grantPod(player, state, profile, index, isAirborne)
	local ok, gems = validateCollectPod(state, index, isAirborne and not state.flying)
	if not ok then
		return false
	end
	state.podsCollected[index] = true
	state.pendingPod = nil
	profile.Data.Gems += gems
	PlayerData.pushState(player, { Gems = profile.Data.Gems })
	return true
end

function Lane.onCollectPod(player, payload)
	local state = playerStates[player]
	local profile = PlayerData.get(player)
	if not state or not profile then
		return
	end

	local now = getNow()
	if now - state.lastPodAttempt < 1 / DEFAULT_REMOTE_PER_S then
		return
	end
	state.lastPodAttempt = now

	local index = if type(payload) == "table" then payload.index else payload
	local hum = state.humanoid
	local humState = if hum and hum.Parent then hum:GetState() else nil
	local isAirborne = humState == Enum.HumanoidStateType.Jumping or humState == Enum.HumanoidStateType.Freefall

	if not grantPod(player, state, profile, index, isAirborne) and type(index) == "number" then
		-- The remote outruns the replicated jump and position (server saw Running, 2 m short): retry each step briefly.
		state.pendingPod = { index = index, untilT = now + POD_CONFIRM_S }
	end
end

-- Ignores stale in-lane positions during teleport grace; waits at least LAG_WINDOW_S before
-- clearing early so the server's own hub CFrame write cannot cancel grace on frame 1.
local function stepReportedX(state, rawX, dt, now, maxCol)
	if now < state.teleportGraceUntil then
		if now - state.teleportStartedAt >= LAG_WINDOW_S then
			if math.abs(rawX - state.teleportTargetX) <= TELEPORT_ARRIVE_M or rawX <= 0 then
				state.teleportGraceUntil = 0
				state.serverX = stepServerX(state, rawX, dt, now, maxCol)
			end
		elseif rawX <= 0 then
			state.serverX = stepServerX(state, rawX, dt, now, maxCol)
		end
		return false
	end

	state.serverX = stepServerX(state, rawX, dt, now, maxCol)
	return math.abs(rawX - state.serverX) > DRIFT_SNAP_M
end

-- Shared-lane movement: 0..MEGA_END_M, at most reach_m past the front column, stale hub positions ignored on entry.
local function stepMegaX(state, rawX, dt, now)
	if now < state.teleportGraceUntil then
		if now - state.teleportStartedAt < LAG_WINDOW_S or math.abs(rawX - state.teleportTargetX) > TELEPORT_ARRIVE_M then
			return false
		end
		state.teleportGraceUntil = 0
	end
	local speed = if state.carrier then WALK_MPS * (1 - CARRIER_SLOW) else WALK_MPS
	local maxStep = math.max(0, speed * MAXX_SPEED_SLACK * dt)
	local nextX = state.serverX + math.clamp(rawX - state.serverX, -maxStep, maxStep)
	if nextX > state.serverX then
		nextX = math.min(nextX, math.max(state.serverX, state.megaFrontX + REACH_M))
	end
	state.serverX = math.clamp(nextX, 0, MEGA_END_M)
	return math.abs(rawX - state.serverX) > DRIFT_SNAP_M
end

-- Repairs a bad root in place: NaN position/rotation -> back to serverX; speed past the limit -> clamped;
-- z off the lane plane -> back to laneZ keeping X and Y. Returns "nan", "velocity", "z" or nil.
local function sanitizeRoot(rootPart, serverX, laneZ)
	local cf = rootPart.CFrame
	local lin, ang = rootPart.AssemblyLinearVelocity, rootPart.AssemblyAngularVelocity
	if not (isFiniteVector(cf.Position) and isFiniteVector(cf.LookVector) and isFiniteVector(cf.UpVector)) then
		rootPart.AssemblyLinearVelocity = Vector3.zero
		rootPart.AssemblyAngularVelocity = Vector3.zero
		rootPart:PivotTo(CFrame.new(serverX * STUDS_PER_M, STANDING_ROOT_Y, laneZ))
		return "nan"
	end
	local kind
	if not MovementGuard.stateSane(cf, lin, ang) then
		rootPart.AssemblyLinearVelocity = if isFiniteVector(lin) then MovementGuard.clampVelocity(lin) else Vector3.zero
		rootPart.AssemblyAngularVelocity = Vector3.zero
		kind = "velocity"
	end
	if MovementGuard.zPlaneViolation(cf.Z, laneZ) then
		rootPart:PivotTo(CFrame.new(cf.X, cf.Y, laneZ) * cf.Rotation)
		kind = "z"
	end
	return kind
end

-- True when this step moved past the teleport ceiling and the leaky credit is spent. Skipped during any grace
-- (server teleport, drift snap, dash), and the baseline always follows the client so a stall costs one catch-up step only.
local function stepMoveGuard(state, rawX, dt, now)
	local prev = state.lastRawX
	state.lastRawX = rawX
	state.moveCredit = MovementGuard.refill(state.moveCredit, dt)
	if prev == nil or now < state.moveGraceUntil or now < state.dashGraceUntil then
		return false
	end
	local excess = math.abs(rawX - prev) * STUDS_PER_M - MovementGuard.teleportCeiling(WALK_SPEED, dt)
	local left, over = MovementGuard.spend(state.moveCredit, excess)
	state.moveCredit = math.max(0, left)
	return over
end

-- Sets state.flying; true when this step earns a fly_or_noclip strike (at most one per FLY_STRIKE_GAP_S).
local function stepFly(state, rootY, groundY, isAirborne, dt, now)
	local climb = MovementGuard.climbRate(rootY - (state.prevRootY or rootY), dt)
	state.prevRootY = rootY
	local inGrace = now < state.moveGraceUntil
	if not isAirborne then
		state.airborneSince = nil
	elseif inGrace or not state.airborneSince then
		state.airborneSince = now
	end
	if inGrace then
		state.flying = false
		return false
	end
	local airborneS = if state.airborneSince then now - state.airborneSince else 0
	state.flying = MovementGuard.flyViolation(rootY, groundY, airborneS, climb)
	if state.flying and now - state.lastFlyStrikeAt >= FLY_STRIKE_GAP_S then
		state.lastFlyStrikeAt = now
		return true
	end
	return false
end

-- Ground surface under the root; GROUND_Y when nothing is hit. Only cast when the root is above standing height.
local function groundYBelow(pos)
	if pos.Y <= GROUND_Y + STANDING_ROOT_Y then
		return GROUND_Y
	end
	local hit = workspace:Raycast(pos, Vector3.new(0, -(pos.Y - GROUND_Y + STANDING_ROOT_Y), 0), groundParams)
	return if hit then hit.Position.Y else GROUND_Y
end

-- Remembers where the server last saw the player standing; a flagged flyer who is off the ground goes back there.
local function stepGrounding(state, rootPart, rootY, groundY, isAirborne, laneZ, now)
	local standing = rootY <= groundY + GROUNDED_Y
	if state.flying and not standing then
		state.serverX = state.groundX
		state.prevRootY = state.groundY
		state.pendingPod = nil
		-- Same as the drift snap: the client keeps sending old positions for about one RTT.
		state.moveGraceUntil = math.max(state.moveGraceUntil, now + LAG_WINDOW_S)
		state.lastRawX = nil
		rootPart.AssemblyLinearVelocity = Vector3.zero
		rootPart:PivotTo(CFrame.new(state.groundX * STUDS_PER_M, state.groundY, laneZ) * rootPart.CFrame.Rotation)
	elseif standing and not state.flying and not isAirborne and now >= state.moveGraceUntil then
		state.groundX, state.groundY = state.serverX, rootY
	end
end

local function stepPlayer(player, state, dt, now)
	local profile = PlayerData.get(player)
	if not profile or player.Parent ~= Players then
		return
	end

	local zonesCleared = profile.Data.ZoneCleared or 0
	local maxCol = getBossWallX(zonesCleared)
	local prevServerX = state.serverX
	local rootY = STANDING_ROOT_Y
	local laneZ = if state.inMegaPod then MEGA_Z else 0
	local rootPart = state.rootPart
	local hum = state.humanoid
	local humState = if hum and hum.Parent then hum:GetState() else nil
	local isAirborne = humState == Enum.HumanoidStateType.Jumping or humState == Enum.HumanoidStateType.Freefall
	if rootPart and rootPart.Parent then
		if sanitizeRoot(rootPart, state.serverX, laneZ) == "nan" then
			state.lastRawX = nil
		end
		local pos = rootPart.Position
		rootY = pos.Y
		local rawX = pos.X / STUDS_PER_M
		if stepMoveGuard(state, rawX, dt, now) then
			Enforcement.strike(player, "hard_teleport")
		end
		local snap
		if state.inMegaPod then
			snap = stepMegaX(state, rawX, dt, now)
		else
			snap = stepReportedX(state, rawX, dt, now, maxCol)
		end
		if snap then
			if now - state.lastDriftStrikeAt >= DRIFT_STRIKE_GAP_S then
				state.lastDriftStrikeAt = now
				Enforcement.strike(player, "minor_drift")
			end
			-- The client keeps sending old positions for about one RTT after the snap.
			state.moveGraceUntil = math.max(state.moveGraceUntil, now + LAG_WINDOW_S)
			state.lastRawX = nil
			rootPart.AssemblyLinearVelocity = Vector3.zero
			rootPart:PivotTo(CFrame.new(state.serverX * STUDS_PER_M, pos.Y, laneZ) * rootPart.CFrame.Rotation)
		end
		local groundY = groundYBelow(pos)
		if stepFly(state, rootY, groundY, isAirborne, dt, now) then
			Enforcement.strike(player, "fly_or_noclip")
		end
		stepGrounding(state, rootPart, rootY, groundY, isAirborne, laneZ, now)
	end

	state.recentMinX, state.recentMaxX = recordPosition(state.ring, now, state.serverX, LAG_WINDOW_S)

	-- No Spore, hazards or banking in the shared lane. The carrier never leaves here: MegaPod sees the delivery.
	if state.inMegaPod then
		if state.serverX <= 0 and not state.carrier then
			onMegaPodLeaveEvent:Fire(player)
		end
		return
	end

	if not state.inLane and state.serverX > 0 then
		state.inLane = true
		task.spawn(require(Server:WaitForChild("Badges")).award, player, "first_delve")
		state.runMaxX = state.serverX
		state.activeAnchorX = state.serverX
		state.lastActiveUtc = now
		if profile.Data.PendingKeepLootBag > 0 then
			profile.Data.PendingKeepLootBag = 0
			PlayerData.pushState(player, { PendingKeepLootBag = 0 })
		end
		onLaneEnterEvent:Fire(player)
	end

	if state.inLane then
		if state.serverX <= 0 then
			completeBank(player, state, profile, "bank")
			return
		end

		if state.serverX > state.runMaxX then
			state.runMaxX = state.serverX
		end
		if math.abs(state.serverX - state.activeAnchorX) >= ACTIVE_MOVE_M then
			state.activeAnchorX = state.serverX
			state.lastActiveUtc = now
		end

		updateBestDepth(player, state, profile, now, false)

		local colIdx = math.max(1, math.ceil(state.serverX))
		local drainMult = Economy.zones[Formulas.zoneAt(colIdx)].drain_mult
		local drain = Formulas.sporeDrain(state.serverX, drainMult)
		state.spore = math.max(0, state.spore - drain * dt)

		if state.combo > 0 and now - state.lastKillAt > COMBO_DECAY_S then
			state.combo = 0
			PlayerData.pushState(player, { combo = 0 })
		end

		if state.bossHp > 0 and zonesCleared < MAX_ZONES then
			local bossX = (zonesCleared + 1) * ZONE_LENGTH_M
			if state.serverX < bossX - BOSS_LEAVE_M then
				state.bossHp = 0
				state.weakStartUtc = 0
				state.lastWeakWindow = -1
				table.insert(state.deltaQueue, { index = -(zonesCleared + 1), hpFraction = 1 })
				PlayerData.pushState(player, { weakStartUtc = 0 })
			end
		end

		if state.serverX >= THORN_START_M and not isNearLivingBoss(state.serverX, zonesCleared) then
			if state.nextWaveWarnAt == 0 then
				state.nextWaveWarnAt = now + rng:NextNumber(THORN_INTERVAL_MIN, THORN_INTERVAL_MAX)
			elseif now >= state.nextWaveWarnAt then
				state.nextWaveWarnAt = now + rng:NextNumber(THORN_INTERVAL_MIN, THORN_INTERVAL_MAX)
				local spawnX = state.serverX + THORN_SPAWN_AHEAD_M
				local atUtc = now + THORN_WARN_S
				table.insert(state.thornWaves, { x = spawnX, atUtc = atUtc, hit = false })
				if player.Parent == Players then
					hazardRemote:FireClient(player, { kind = "thorn_wave", x = spawnX, atUtc = atUtc })
				end
			end
		end

		local pod = state.pendingPod
		if pod then
			if now > pod.untilT then
				state.pendingPod = nil
			else
				grantPod(player, state, profile, pod.index, isAirborne)
			end
		end
		local rawHazard = stepThornWaves(state, prevServerX, dt, now, isAirborne) + checkHangingThornHit(state, rootY, now)
		local hazardLoss = 0
		if rawHazard > 0 then
			local pb = Pets.buffs(profile)
			hazardLoss = resolveHazard(state, rawHazard, pb.hazardResist, getSporeCap(profile, pb), now)
		end
		if hazardLoss > 0 then
			state.spore = math.max(0, state.spore - hazardLoss)
			if state.combo > 0 then
				state.combo = 0
				PlayerData.pushState(player, { combo = 0 })
			end
			if player.Parent == Players then
				hazardRemote:FireClient(player, { kind = "hit", loss = hazardLoss })
			end
			if state.autoDelve ~= "off" then
				state.autoHazardHits += 1
			end
		end

		-- Auto-Delve turns back at depth_frac of the best depth, when Spore can no longer cover the walk home
		-- with safety_mult margin, or after max_hazard_hits (GDD 01 Auto-Delve).
		if state.autoDelve == "on" then
			local ad = Economy.auto_delve
			local target = math.max(ad.min_depth_m, ad.depth_frac * (profile.Data.BestDepth or 0))
			local walkHomeS = state.serverX * STUDS_PER_M / WALK_SPEED
			if state.serverX >= target or state.spore <= ad.safety_mult * walkHomeS or state.autoHazardHits >= ad.max_hazard_hits then
				state.autoDelve = "retreat"
				PlayerData.pushState(player, { autoDelve = "retreat" })
			end
		end

		table.clear(heartbeatPatch)
		heartbeatPatch.spore = state.spore
		PlayerData.pushState(player, heartbeatPatch)

		if state.spore <= 0 then
			outOfSpore(player)
			return
		end
	else
		local cap = getSporeCap(profile)
		if state.spore ~= cap then
			state.spore = cap
			table.clear(heartbeatPatch)
			heartbeatPatch.spore = cap
			PlayerData.pushState(player, heartbeatPatch)
		end
	end

	flushLaneDelta(player, state, now, false)
end

local function onHeartbeat(dt)
	if next(playerStates) == nil then
		return
	end
	debug.profilebegin("Lane")
	local now = getNow()
	for player, state in playerStates do
		stepPlayer(player, state, dt, now)
	end
	debug.profileend()
end

function Lane.selfTest()
	assert(KICK_SLACK_M > Economy.limits.drift_snap_m + TOTAL_REACH_M, "kick slack must exceed the honest drift + reach")
	local alive = { [13] = true }
	assert(dashStopX(10.4, 20.4, function(j)
		return not alive[j]
	end) == 12, "dash stops at the front edge of the first survivor")
	assert(dashStopX(10.4, 20.4, function()
		return true
	end) == 20.4, "dash runs its full distance through dead columns")
	assert(dashStopX(10.4, 20.4, function()
		return false
	end) == 10.4, "dash never moves behind its start")
	-- Token bucket refill and 2 s capacity cap.
	local bucket = { tokens = 0, lastRefill = 100 }
	assert(not consumeTokenFromBucket(bucket, 2, BUCKET_S, 100), "empty bucket must reject")
	assert(not consumeTokenFromBucket(bucket, 2, BUCKET_S, 100.4), "0.8 tokens must reject")
	assert(consumeTokenFromBucket(bucket, 2, BUCKET_S, 100.5), "1.0 token must accept")
	assert(not consumeTokenFromBucket(bucket, 2, BUCKET_S, 100.5), "spent token must reject")
	assert(consumeTokenFromBucket(bucket, 2, BUCKET_S, 110.5), "capped refill 1")
	assert(consumeTokenFromBucket(bucket, 2, BUCKET_S, 110.5), "capped refill 2")
	assert(consumeTokenFromBucket(bucket, 2, BUCKET_S, 110.5), "capped refill 3")
	assert(consumeTokenFromBucket(bucket, 2, BUCKET_S, 110.5), "capped refill 4")
	assert(not consumeTokenFromBucket(bucket, 2, BUCKET_S, 110.5), "cap must block 5th burst")

	-- 0.5 s ring and cut-batch reach window filter.
	local ring = createRing(0, 10)
	local minX, maxX = recordPosition(ring, 0.2, 14, LAG_WINDOW_S)
	assert(minX == 10 and maxX == 14, "ring should include both samples within 0.5 s")
	minX, maxX = recordPosition(ring, 0.6, 12, LAG_WINDOW_S)
	assert(minX == 12 and maxX == 14, "ring should evict t=0 sample after 0.5 s")
	assert(isIndexInCutWindow(9, minX, maxX, TOTAL_REACH_M, ZONE_LENGTH_M), "minX - 3 m allowed")
	assert(not isIndexInCutWindow(8, minX, maxX, TOTAL_REACH_M, ZONE_LENGTH_M), "below minX - 3 m rejected")
	assert(isIndexInCutWindow(17, minX, maxX, TOTAL_REACH_M, ZONE_LENGTH_M), "maxX + 3 m allowed")
	assert(not isIndexInCutWindow(24, minX, maxX, TOTAL_REACH_M, ZONE_LENGTH_M), "10 m beyond maxX rejected")
	assert(not isIndexInCutWindow(0, minX, maxX, TOTAL_REACH_M, ZONE_LENGTH_M), "index 0 rejected")
	assert(not isIndexInCutWindow(-1, minX, maxX, TOTAL_REACH_M, ZONE_LENGTH_M), "negative index rejected")
	assert(not isIndexInCutWindow(101, minX, maxX, TOTAL_REACH_M, ZONE_LENGTH_M), "past zone 1 boss rejected")
	assert(not isIndexInCutWindow(0 / 0, minX, maxX, TOTAL_REACH_M, ZONE_LENGTH_M), "NaN rejected")
	assert(isBossIndexValid(-1, 0, 98, 100, TOTAL_REACH_M), "zone 1 boss index valid in reach")
	assert(not isBossIndexValid(-2, 0, 98, 100, TOTAL_REACH_M), "wrong zone boss index rejected")
	assert(not isBossIndexValid(-1, 2, 98, 100, TOTAL_REACH_M), "boss index rejected after all zones cleared")
	assert(not isBossIndexValid(-1, 0, 50, 55, TOTAL_REACH_M), "out-of-reach boss index rejected")

	assert(not isBossIndexValid(-1, 1, 98, 100, TOTAL_REACH_M), "killed boss index rejected for the rest of a batch")
	local bossState = { hp = {}, regrowAt = {}, regrown = {}, recentMaxX = ZONE_LENGTH_M }
	assert(not isBossOpen(bossState, 1, 0), "living boundary column must shield the boss")
	bossState.hp[ZONE_LENGTH_M] = 0
	assert(isBossOpen(bossState, 1, 0), "dead boundary column opens the boss")
	bossState.recentMaxX = ZONE_LENGTH_M - TOTAL_REACH_M - 1
	assert(not isBossOpen(bossState, 1, 0), "out-of-reach player cannot damage the boss")

	-- Lazy regrowth timing (once after 20 s, at 0.25 HP, never resets again on later hits).
	local colState = {
		hp = { [5] = 0 },
		regrowAt = { [5] = 100 + REGROW_S },
		regrown = {},
		frontierCol = 6,
		serverX = 0,
	}
	assert(not isColumnAlive(colState, 5, 100 + REGROW_S - 0.1), "column dead before 20 s")
	assert(isColumnAlive(colState, 5, 100 + REGROW_S), "column regrows at 20 s")
	assert(colState.regrown[5] == true and colState.regrowAt[5] == nil, "regrow trigger must clear")
	local expectedRegrowHp = REGROW_HP * Formulas.columnHp(5)
	assert(math.abs(colState.hp[5] - expectedRegrowHp) < 1e-9, "regrown HP must be 0.25x")
	colState.hp[5] -= 10
	assert(not syncColumnRegrowth(colState, 5, 150), "regrown column must not reset HP again")
	assert(math.abs(colState.hp[5] - (expectedRegrowHp - 10)) < 1e-9, "damage on regrown column must persist")

	-- Forward movement clamp (uncut vine blocks past +2 m, boss wall at 100 m * (zonesCleared + 1), open past all zones).
	local moveState = {
		hp = {},
		regrowAt = {},
		regrown = {},
		frontierCol = 1,
		serverX = 0,
	}
	local moved = stepServerX(moveState, 50, 1, 0, ZONE_LENGTH_M)
	assert(moved <= REACH_M + 1e-9, "uncut column 1 must block forward walk past 2 m")
	moveState.serverX = 99
	moveState.frontierCol = 101
	for c = 1, 100 do
		moveState.hp[c] = 0
		moveState.regrowAt[c] = 999
	end
	assert(stepServerX(moveState, 120, 1, 0, ZONE_LENGTH_M) == ZONE_LENGTH_M, "zone 1 boss must stop at x = 100 m")
	assert(stepServerX(moveState, 250, 1, 0, getBossWallX(MAX_ZONES)) > ZONE_LENGTH_M, "open lane after all zones cleared")

	-- Teleport grace keeps stale > 0 position from pulling serverX back into the lane.
	local tpState = {
		hp = {},
		regrowAt = {},
		regrown = {},
		frontierCol = 1,
		serverX = SPAWN_X_M,
		teleportTargetX = SPAWN_X_M,
		teleportStartedAt = 10,
		teleportGraceUntil = 10 + TELEPORT_GRACE_MAX_S,
	}
	assert(not stepReportedX(tpState, SPAWN_X_M, 0.016, 10.016, ZONE_LENGTH_M), "frame 1 should not snap")
	assert(tpState.teleportGraceUntil > 0, "server spawn CFrame must not cancel teleport grace on frame 1")
	assert(not stepReportedX(tpState, 50, 0.1, 10.1, ZONE_LENGTH_M), "stale lane position ignored in grace")
	assert(tpState.serverX == SPAWN_X_M, "stale lane position must not move serverX")
	assert(not stepReportedX(tpState, SPAWN_X_M, 0.1, 10.6, ZONE_LENGTH_M), "arrival after lag window")
	assert(tpState.teleportGraceUntil == 0, "grace should clear after arrival past lag window")

	-- Shared lane: entry ignores the stale hub position, the front column caps x, carrying is slower.
	local megaState = {
		serverX = MEGA_SPAWN_X_M,
		teleportTargetX = MEGA_SPAWN_X_M,
		teleportStartedAt = 10,
		teleportGraceUntil = 10 + TELEPORT_GRACE_MAX_S,
		megaFrontX = 1,
		carrier = false,
	}
	stepMegaX(megaState, Economy.megapod.portal_x_m, 0.5, 10 + LAG_WINDOW_S)
	assert(megaState.serverX == MEGA_SPAWN_X_M, "stale portal position must not leave the shared lane")
	stepMegaX(megaState, 30, 10, 10 + TELEPORT_GRACE_MAX_S)
	assert(megaState.serverX == 1 + REACH_M, "uncut shared column must block the walk")
	megaState.megaFrontX = MEGA_END_M
	megaState.serverX = 30
	megaState.carrier = true
	stepMegaX(megaState, 0, 1, 20)
	local carried = WALK_MPS * (1 - CARRIER_SLOW) * MAXX_SPEED_SLACK
	assert(math.abs(megaState.serverX - (30 - carried)) < 1e-9, "carrier speed limit")

	-- Recall eligibility (< 30% Spore) and 25% fee.
	local okRecall, feePaid = computeRecallBank(1000, 30, 100, true, RECALL_RED_FRAC, RECALL_TAP_FEE)
	assert(not okRecall and feePaid == 0, "recall at exact 30% Spore must fail")
	okRecall, feePaid = computeRecallBank(1000, 0, 100, true, RECALL_RED_FRAC, RECALL_TAP_FEE)
	assert(not okRecall and feePaid == 0, "recall at 0 Spore must fail")
	okRecall, feePaid = computeRecallBank(1000, 29.9, 100, false, RECALL_RED_FRAC, RECALL_TAP_FEE)
	assert(not okRecall, "recall outside lane must fail")
	okRecall, feePaid = computeRecallBank(1000, 29.9, 100, true, RECALL_RED_FRAC, RECALL_TAP_FEE)
	assert(okRecall and feePaid == 750, "recall under 30% must keep 75% of bag")
	okRecall, feePaid = computeRecallBank(0, 10, 100, true, RECALL_RED_FRAC, RECALL_TAP_FEE)
	assert(okRecall and feePaid == 0, "recall with empty bag allowed with 0 payout")
	okRecall, feePaid = computeRecallBank(1333, 10, 100, true, RECALL_RED_FRAC, RECALL_TAP_FEE)
	assert(okRecall and feePaid == 1000, "recall fee must round3 kept bag")
	okRecall, feePaid = computeRecallBank(1646, 10, 100, true, RECALL_RED_FRAC, RECALL_TAP_FEE)
	assert(okRecall and feePaid == 1240, "recall fee must round3 kept bag above 1000")

	-- Thorn wave hit, jump dodge, dash grace, and single-hit per wave.
	local waveState = {
		serverX = 50,
		lastAirborne = 0,
		dashGraceUntil = 0,
		thornWaves = {
			{ x = 51, atUtc = 10, hit = false },
		},
	}
	local loss = stepThornWaves(waveState, 50, 0.2, 10.2, false)
	assert(loss == THORN_SPORE_LOSS_S, "grounded player hit by wave must lose 4 s Spore")
	assert(waveState.thornWaves[1].hit == true, "wave must mark hit")
	assert(stepThornWaves(waveState, 50, 0.2, 10.4, false) == 0, "same wave must not hit twice")

	local dodgeState = {
		serverX = 50,
		lastAirborne = 9.9,
		dashGraceUntil = 0,
		thornWaves = {
			{ x = 51, atUtc = 10, hit = false },
		},
	}
	assert(stepThornWaves(dodgeState, 50, 0.2, 10.2, false) == 0, "recent jump within 0.45 s must dodge wave")

	local graceState = {
		serverX = 50,
		lastAirborne = 0,
		dashGraceUntil = 15,
		thornWaves = {
			{ x = 51, atUtc = 10, hit = false },
		},
	}
	assert(stepThornWaves(graceState, 50, 0.2, 10.2, false) == 0, "dash grace must block wave hit")

	-- Hanging thorn hit (> 5 studs, once per thorn per delve).
	local hangState = {
		serverX = HANGING_START_M,
		dashGraceUntil = 0,
		hangingHit = {},
	}
	assert(checkHangingThornHit(hangState, GROUND_Y + HANGING_TRIGGER_ROOT_STUDS, 10) == 0, "standing under hanging thorn must not hit")
	assert(checkHangingThornHit(hangState, GROUND_Y + HANGING_TRIGGER_ROOT_STUDS + 1, 10) == HANGING_SPORE_LOSS_S, "jumping into hanging thorn must hit")
	assert(checkHangingThornHit(hangState, GROUND_Y + HANGING_TRIGGER_ROOT_STUDS + 1, 11) == 0, "same hanging thorn must not hit twice")

	-- Cheated and valid pod collect checks.
	local podState = {
		inLane = true,
		inMegaPod = false,
		spore = 10,
		serverX = 0,
		podsCollected = {},
	}
	local podOk, podGems = validateCollectPod(podState, 1, true)
	assert(not podOk and podGems == 0, "cheated pod collect at serverX=0 must fail")
	podState.serverX = POD_FIRST_M
	podOk, podGems = validateCollectPod(podState, 1, false)
	assert(not podOk and podGems == 0, "grounded pod collect must fail")
	podOk, podGems = validateCollectPod(podState, 1, true)
	assert(podOk and podGems == POD_GEMS_BASE, "valid airborne pod collect must pay 5 Gems")
	podState.podsCollected[1] = true
	podOk, podGems = validateCollectPod(podState, 1, true)
	assert(not podOk and podGems == 0, "duplicate pod collect in same delve must fail")

	-- Anti-cheat wiring. Fake roots: a real Part may refuse NaN.
	local function fakeRoot(cf, lin)
		return {
			CFrame = cf,
			AssemblyLinearVelocity = lin or Vector3.zero,
			AssemblyAngularVelocity = Vector3.zero,
			PivotTo = function(self, to)
				self.CFrame = to
			end,
		}
	end
	local zRoot = fakeRoot(CFrame.new(100, 3, 10))
	assert(sanitizeRoot(zRoot, 25, 0) == "z", "Z escape must be flagged")
	assert(zRoot.CFrame.X == 100 and zRoot.CFrame.Y == 3 and zRoot.CFrame.Z == 0, "Z escape snaps back, keeping X and Y")
	assert(sanitizeRoot(fakeRoot(CFrame.new(100, 3, MEGA_Z)), 25, MEGA_Z) == nil, "Mega-Pod lane z is legal there")
	local nanRoot = fakeRoot(CFrame.new(0 / 0, 3, 0))
	assert(sanitizeRoot(nanRoot, 25, 0) == "nan", "NaN position must be rejected")
	assert(nanRoot.CFrame.X == 25 * STUDS_PER_M and nanRoot.CFrame.Y == STANDING_ROOT_Y, "NaN root goes back to serverX")
	local fastRoot = fakeRoot(CFrame.new(0, 3, 0), Vector3.new(0 / 0, 0, 0))
	assert(sanitizeRoot(fastRoot, 0, 0) == "velocity" and fastRoot.AssemblyLinearVelocity == Vector3.zero, "NaN velocity zeroed")

	local function guardState()
		return { lastRawX = 10, moveCredit = MovementGuard.fullCredit(), moveGraceUntil = 0, dashGraceUntil = 0 }
	end
	local dashing = guardState()
	dashing.dashGraceUntil = 51
	assert(not stepMoveGuard(dashing, 10 + 25, 1 / 60, 50), "a dash inside dashGraceUntil must not strike")
	local teleporting = guardState()
	assert(stepMoveGuard(teleporting, 10 + 25, 1 / 60, 50), "a 25 m hop outside any grace must strike")
	local stalled = guardState()
	local rawX, clock = 10, 100
	for _ = 1, 60 do
		rawX += WALK_SPEED * (1 / 60) / STUDS_PER_M
		clock += 1 / 60
		assert(not stepMoveGuard(stalled, rawX, 1 / 60, clock), "honest walking must not strike")
	end
	rawX += WALK_SPEED * 0.25 / STUDS_PER_M
	clock += 0.25
	assert(not stepMoveGuard(stalled, rawX, 0.25, clock), "a 250 ms stall then a catch-up step must not strike")
	rawX += WALK_SPEED * 0.05 / STUDS_PER_M
	assert(not stepMoveGuard(stalled, rawX, 1 / 60, clock + 1 / 60), "the step after the stall must not strike")

	local flyState = { moveGraceUntil = 0, lastFlyStrikeAt = 0, flying = false }
	assert(not stepFly(flyState, STANDING_ROOT_Y, GROUND_Y, false, 1 / 60, 10), "standing is honest")
	assert(stepFly(flyState, GROUND_Y + AC.movement.fly_above_ground_studs + 1, GROUND_Y, true, 1 / 60, 10.1), "hovering strikes")
	assert(flyState.flying, "hovering sets the fly flag")
	assert(not stepFly(flyState, GROUND_Y + AC.movement.fly_above_ground_studs + 1, GROUND_Y, true, 1 / 60, 10.2), "one strike per gap")

	local hoverY = GROUND_Y + AC.movement.fly_above_ground_studs + 1
	local hoverRoot = fakeRoot(CFrame.new(100, STANDING_ROOT_Y, 0))
	local hover = { serverX = 20, groundX = 0, groundY = 0, flying = false, moveGraceUntil = 0 }
	stepGrounding(hover, hoverRoot, STANDING_ROOT_Y, GROUND_Y, false, 0, 10)
	assert(hover.groundX == 20 and hover.groundY == STANDING_ROOT_Y, "standing records the grounded position")
	hover.serverX, hover.flying = 30, true
	stepGrounding(hover, hoverRoot, hoverY, GROUND_Y, true, 0, 11)
	assert(hover.serverX == 20 and hoverRoot.CFrame.X == 20 * STUDS_PER_M, "a flyer goes back to the grounded x")
	assert(hoverRoot.CFrame.Y == STANDING_ROOT_Y and hover.moveGraceUntil > 11, "a flyer is put down, with lag grace")

	-- Exactly what LaneView and Input send.
	assert(RemoteGuard.validate(CUT_BATCH_SCHEMA, { 1, 2, -1 }), "honest CutBatch rejected")
	assert(RemoteGuard.validate(RECALL_SCHEMA, {}), "honest Recall rejected")
	assert(RemoteGuard.validate(COLLECT_POD_SCHEMA, { index = 3 }), "honest CollectPod rejected")
	assert(not RemoteGuard.validate(CUT_BATCH_SCHEMA, "x"), "junk CutBatch accepted")
	assert(not RemoteGuard.validate(COLLECT_POD_SCHEMA, { index = 0 / 0 }), "NaN CollectPod accepted")

	-- Math wiring: PRD crit tiers, i-frames and resists, overkill carry, combo, multi-strike.
	local critState = { critN = 1 }
	assert(rollCrit(critState, 0.05, 0.999) == 0 and critState.critN == 2, "a missed PRD roll counts up the streak")
	assert(rollCrit(critState, 0.05, 0) == 1 and critState.critN == 1, "a PRD hit gives tier 1 and resets the streak")
	assert(rollCrit(critState, 1, 0.999) == 1 and critState.critN == 1, "chance 1.0 is a guaranteed tier 1 and leaves the streak alone")
	assert(rollCrit(critState, 1.4, 0) == 2 and rollCrit(critState, 1.4, 0.999) == 1, "overcrit: whole part plus the PRD roll")

	local hazState = { hazardIframeUntil = 0 }
	local hit1 = resolveHazard(hazState, THORN_SPORE_LOSS_S, 0.5, 100, 10)
	assert(math.abs(hit1 - THORN_SPORE_LOSS_S * 0.5) < 1e-9, "hazard resist cuts the Spore loss")
	assert(resolveHazard(hazState, THORN_SPORE_LOSS_S, 0, 100, 10 + HAZARD_IFRAME_S - 0.01) == 0, "i-frames block a second hit")
	assert(resolveHazard(hazState, THORN_SPORE_LOSS_S, 0, 100, 10 + HAZARD_IFRAME_S) == THORN_SPORE_LOSS_S, "hit after the i-frames lands")
	assert(resolveHazard({ hazardIframeUntil = 0 }, THORN_SPORE_LOSS_S, 5, 100, 0) > 0, "resist is clamped: never a free hazard")

	local cutState = { hp = {}, regrowAt = {}, regrown = {}, deltaQueue = {}, bag = 0, lastActiveUtc = 0, frontierCol = 1, autoDelve = "off", combo = 0, lastKillAt = 0 }
	local over = 10
	local killedCol, leftover = damageColumn(cutState, 1, Formulas.columnHp(1) + over, 2, 50, 1, false, false, 0, 0)
	assert(killedCol and math.abs(leftover - over) < 1e-9, "a kill reports its overkill")
	assert(math.abs(Formulas.overkillCarry(leftover) - over * Economy.math.overkill_carry_frac) < 1e-9, "carry is the configured share of the overkill")
	assert(cutState.deltaQueue[1].crit and cutState.deltaQueue[1].critTier == 2, "delta carries crit and critTier")
	local deadAgain, none = damageColumn(cutState, 1, 1, 0, 50, 1, false, false, 0, 0)
	assert(not deadAgain and none == nil, "a dead column takes no carry")
	local plainKilled, plainLeft = damageColumn(cutState, 2, 1, 0, 50, 1, false, false, 0, 0)
	assert(not plainKilled and plainLeft == 0 and cutState.deltaQueue[2].critTier == 0, "a plain hit reports no overkill")

	addCombo(cutState, 3, 60)
	assert(cutState.combo == 3 and cutState.lastKillAt == 60 and Formulas.comboMult(3) > 1, "kills raise the combo")

	-- The Python mirrors in tools/econ_sim.py (--parity) must agree with Formulas.
	local Parity = require(Config:WaitForChild("Parity"))
	local function near(a, b)
		return math.abs(a - b) <= 1e-9 * math.max(1, math.abs(a), math.abs(b))
	end
	for _, e in Parity.petStack do
		assert(near(Formulas.petStackEffective(e.raw, e.T), e.output), "petStack parity")
	end
	for _, e in Parity.comboMult do
		assert(near(Formulas.comboMult(e.k), e.output), "comboMult parity")
	end
	for _, e in Parity.hazardLoss do
		assert(near(Formulas.hazardLoss(e.args[1], e.args[2], e.args[3], e.args[4]), e.output), "hazardLoss parity")
	end
	for _, e in Parity.returnSporeCost do
		assert(near(Formulas.returnSporeCost(e.depth), e.output), "returnSporeCost parity")
	end
	for _, e in Parity.prdC do
		assert(near(Formulas.prdC(e.f), e.output), "prdC parity")
	end

	local rate = 4
	local _, noExtra = Formulas.multiStrike(rate, rate, 0.5)
	local _, twoHits = Formulas.multiStrike(rate * 1.5, rate, 0)
	local _, oneHit = Formulas.multiStrike(rate * 1.5, rate, 0.999)
	assert(math.max(1, noExtra) == 1 and twoHits == 2 and oneHit == 1, "pet haste pays extra hits per token only above the client rate")
end

ensureCollisionGroup()
PlayerData.onLoaded:Connect(Lane.initPlayer)
Players.PlayerAdded:Connect(setupPlayerConnections)
Players.PlayerRemoving:Connect(Lane.removePlayer)
for _, player in Players:GetPlayers() do
	setupPlayerConnections(player)
	if PlayerData.get(player) then
		Lane.initPlayer(player)
	end
end
cutBatchRemote.OnServerEvent:Connect(RemoteGuard.wrap("CutBatch", CUT_BATCH_SCHEMA, Lane.onCutBatch))
recallRemote.OnServerEvent:Connect(RemoteGuard.wrap("Recall", RECALL_SCHEMA, Lane.recall))
collectPodRemote.OnServerEvent:Connect(RemoteGuard.wrap("CollectPod", COLLECT_POD_SCHEMA, Lane.onCollectPod))
RunService.Heartbeat:Connect(onHeartbeat)

return Lane
