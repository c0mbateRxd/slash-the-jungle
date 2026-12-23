-- Mega-Pod server event (GDD 01 "Server event: Mega-Pod", GDD 09 rules): a shared lane every few minutes.
-- Starts when first required; Lane owns every teleport and speed change.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local Server = script.Parent
local Telemetry = require(Server:WaitForChild("Telemetry"))
local PlayerData = require(Server:WaitForChild("Data"):WaitForChild("PlayerData"))
local LiveOps = require(Server:WaitForChild("LiveOps"))
local RemoteGuard = require(Server:WaitForChild("Security"):WaitForChild("RemoteGuard"))
local Lane = require(Server:WaitForChild("Lane"))

local CFG = Economy.megapod
local END_X_M = CFG.lane_m + 1
local CUT_REACH_M = Economy.units.reach_m + Economy.limits.reach_slack_m
local ACTIONS_PER_S = Economy.limits.megapod_actions_per_s
local STATE_INTERVAL_S = 1 / Economy.limits.megapod_state_hz
local STUDS_PER_M = Economy.units.studs_per_m
-- Floor under the shared lane (studs): the Map only covers z = 0. Same depth and thickness as the Map floors.
local FLOOR = { marginStuds = 16, depthStuds = 16, thickStuds = 2, color = Color3.fromRGB(139, 90, 43) }

local actionRemote = Remotes.get("MegaPodAction")
local stateRemote = Remotes.get("MegaPodState")

local MegaPod = {}

local active = false
local baseAt = workspace:GetServerTimeNow() -- the interval counts from server start, then from each event start
local nextAt = baseAt + CFG.interval_s
local sentNextAt = 0
local lastStateSent = 0
local endsAt = 0
local frontIndex = 1
local hitsLeft = 0 -- 0 until the front column's first hit
local hitsMax = 0
local podX = END_X_M
local carrier = nil
local progressX = 0
local progressAt = 0

local entrants = {} -- everyone who entered this event
local participants = {} -- earned the reward
local carriedS = {}
local lastCutAt = {}
local droppedAt = {}
local leftAt = {}
local actionWindow = {}

local function getNow()
	return workspace:GetServerTimeNow()
end

local function hitsFor(cutters)
	if cutters <= 1 then
		return CFG.solo_hits
	end
	return math.clamp(cutters, CFG.hits_per_column[1], CFG.hits_per_column[2])
end

-- A new checkpoint every progress_min_m gained toward the hub; stalled when one takes longer than the window.
local function stepProgress(anchorX, anchorAt, x, now)
	if x <= anchorX - CFG.progress_min_m then
		return x, now, false
	end
	return anchorX, anchorAt, now - anchorAt >= CFG.progress_window_s
end

function MegaPod.getState()
	if not active then
		return { active = false, nextAtUtc = nextAt }
	end
	return {
		active = true,
		frontIndex = frontIndex,
		frontHitsLeft = hitsLeft,
		frontHitsMax = hitsMax,
		podX = podX,
		carrierUserId = if carrier then carrier.UserId else 0,
		endsAtUtc = endsAt,
	}
end

local function broadcast(now)
	lastStateSent = now
	stateRemote:FireAllClients(MegaPod.getState())
end

local function dropPod(now)
	local player = carrier
	if not player then
		return
	end
	carrier = nil
	droppedAt[player] = now
	Lane.setCarrier(player, false)
end

local function clearEvent()
	carrier = nil
	table.clear(entrants)
	table.clear(participants)
	table.clear(carriedS)
	table.clear(lastCutAt)
	table.clear(droppedAt)
	table.clear(leftAt)
end

local function startEvent(now)
	clearEvent()
	active = true
	baseAt = now
	endsAt = now + CFG.duration_s
	frontIndex = 1
	hitsLeft = 0
	hitsMax = 0
	podX = END_X_M
	broadcast(now)
end

local function reward(now)
	for player in participants do
		local profile = PlayerData.get(player)
		if profile and player.Parent == Players then
			profile.Data.Gems += CFG.reward_gems
			profile.Data.TraitScrolls += CFG.reward_scrolls
			PlayerData.pushState(player, { Gems = profile.Data.Gems, TraitScrolls = profile.Data.TraitScrolls })
		end
	end
	-- The +25% timer, not LiveOps.grantServerLuck: that one extends the paid +100% Server Luck.
	LiveOps.megaPodLuckUntil = now + CFG.reward_luck_s
	for _, player in Players:GetPlayers() do
		PlayerData.pushState(player, { megaPodLuckUntil = LiveOps.megaPodLuckUntil })
	end
end

local function endEvent(now, delivered)
	active = false
	dropPod(now)
	if delivered then
		reward(now)
	end
	for player in entrants do
		Lane.setMegaPod(player, false)
		Telemetry.log(player, "megapod_join", 1, { completed = if delivered then "yes" else "no" })
	end
	clearEvent()
	nextAt = math.max(now, baseAt + LiveOps.current().megapodIntervalS)
end

-- Lane fires this on x <= 0 or a character reset (it can fire more than once before the exit lands).
function MegaPod.exitMegaPod(player)
	if not Lane.isInMegaPod(player) then
		return
	end
	if carrier == player then
		dropPod(getNow())
	end
	leftAt[player] = getNow()
	Lane.setMegaPod(player, false)
end

local function tryEnter(player, now)
	if Lane.isInMegaPod(player) or Lane.isInLane(player) or Lane.getServerX(player) > CFG.portal_x_m then
		return
	end
	if leftAt[player] and now - leftAt[player] < CFG.portal_debounce_s then
		return
	end
	if Lane.setMegaPod(player, true, frontIndex) then
		entrants[player] = true
	end
end

local function stepCarrier(dt, now)
	if carrier then
		local x = Lane.getServerX(carrier)
		podX = x
		carriedS[carrier] = (carriedS[carrier] or 0) + dt
		if carriedS[carrier] >= CFG.min_carry_s then
			participants[carrier] = true
		end
		if x <= CFG.deliver_x_m then
			endEvent(now, true)
			return
		end
		local stalled
		progressX, progressAt, stalled = stepProgress(progressX, progressAt, x, now)
		if stalled then
			dropPod(now)
		end
		return
	end
	-- The pod cannot be taken through uncut columns.
	if frontIndex <= CFG.lane_m then
		return
	end
	for player in entrants do
		if
			Lane.isInMegaPod(player)
			and math.abs(Lane.getServerX(player) - podX) <= CFG.pod_reach_m
			and now - (droppedAt[player] or 0) >= CFG.regrab_cooldown_s
		then
			carrier = player
			podX = Lane.getServerX(player)
			progressX, progressAt = podX, now
			Lane.setCarrier(player, true)
			return
		end
	end
end

local function onHeartbeat(dt)
	local now = getNow()
	if not active then
		nextAt = math.max(now, baseAt + LiveOps.current().megapodIntervalS)
		if now >= nextAt then
			startEvent(now)
		elseif math.abs(nextAt - sentNextAt) >= 1 then
			sentNextAt = nextAt
			broadcast(now)
		end
		return
	end

	if now >= endsAt then
		endEvent(now, false)
	else
		for _, player in Players:GetPlayers() do
			tryEnter(player, now)
		end
		stepCarrier(dt, now)
	end

	if not active then
		sentNextAt = nextAt
		broadcast(now)
	elseif now - lastStateSent >= STATE_INTERVAL_S then
		broadcast(now)
	end
end

local function rateLimited(player, now)
	local window = actionWindow[player]
	if not window or now - window.start >= 1 then
		actionWindow[player] = { start = now, count = 1 }
		return false
	end
	window.count += 1
	return window.count > ACTIONS_PER_S
end

local function onAction(player, payload)
	local now = getNow()
	if not active or rateLimited(player, now) or type(payload) ~= "table" or payload.action ~= "cut" then
		return
	end
	-- Equality with frontIndex also rejects non-numbers, NaN and fractions.
	if payload.index ~= frontIndex or frontIndex > CFG.lane_m or not Lane.isInMegaPod(player) then
		return
	end
	if math.abs(frontIndex - Lane.getServerX(player)) > CUT_REACH_M or not Lane.consumeSwingToken(player) then
		return
	end

	lastCutAt[player] = now
	participants[player] = true
	Lane.markActive(player)
	if hitsMax == 0 then
		local cutters = 0
		for _, at in lastCutAt do
			if now - at <= CFG.active_cutter_s then
				cutters += 1
			end
		end
		hitsMax = hitsFor(cutters)
		hitsLeft = hitsMax
	end
	hitsLeft -= 1
	if hitsLeft > 0 then
		return
	end
	frontIndex += 1
	hitsMax = 0
	for other in entrants do
		if Lane.isInMegaPod(other) then
			Lane.setMegaPod(other, true, frontIndex)
		end
	end
end

local function onPlayerRemoving(player)
	if entrants[player] then
		if carrier == player then
			-- podX already holds the last heartbeat position; Lane may have removed the player by now.
			carrier = nil
		end
		Telemetry.log(player, "megapod_join", 1, { completed = "no" })
	end
	entrants[player] = nil
	participants[player] = nil
	carriedS[player] = nil
	lastCutAt[player] = nil
	droppedAt[player] = nil
	leftAt[player] = nil
	actionWindow[player] = nil
end

local function buildFloor()
	local width = END_X_M * STUDS_PER_M + 2 * FLOOR.marginStuds
	local floor = Instance.new("Part")
	floor.Name = "MegaPodFloor"
	floor.Anchored = true
	floor.Size = Vector3.new(width, FLOOR.thickStuds, FLOOR.depthStuds)
	floor.Position = Vector3.new(width / 2 - FLOOR.marginStuds, -FLOOR.thickStuds / 2, CFG.lane_z_studs)
	floor.Color = FLOOR.color
	floor.Material = Enum.Material.Ground
	floor.Parent = workspace
end

function MegaPod.selfTest()
	assert(hitsFor(1) == 1 and hitsFor(2) == 2 and hitsFor(9) == 6, "MegaPod.selfTest: hits per column")
	local x, at, stalled = stepProgress(30, 0, 28, 4)
	assert(x == 28 and at == 4 and not stalled, "MegaPod.selfTest: progress moves the checkpoint")
	x, at, stalled = stepProgress(x, at, 29, 4 + CFG.progress_window_s)
	assert(x == 28 and at == 4 and stalled, "MegaPod.selfTest: walking away stalls")
end

buildFloor()
actionRemote.OnServerEvent:Connect(RemoteGuard.wrap("MegaPodAction", {
	{ t = "table", fields = { action = { t = "string" }, index = { t = "number", int = true, min = 0 } } },
}, onAction))
Lane.onMegaPodLeave:Connect(MegaPod.exitMegaPod)
Players.PlayerRemoving:Connect(onPlayerRemoving)
RunService.Heartbeat:Connect(onHeartbeat)

return MegaPod
