-- Mega-Pod event view (GDD 01): hub portal, the shared lane at z = 40 studs, the pod, a status line and auto-swing.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared.Config.Economy)
local Strings = require(Shared.Config.Strings)
local Zones = require(Shared.Config.Zones)
local Formulas = require(Shared.Formulas)
local Remotes = require(Shared.Remotes)
local Client = script.Parent.Parent
local Fx = require(Client.Fx)
local Pools = require(Client.Pools)
local Theme = require(Client.Theme)

local CFG = Economy.megapod
local STUDS_PER_M = Economy.units.studs_per_m
local REACH_M = Economy.units.reach_m
local GROUND_Y = Economy.hazards.ground_y_studs
local LANE_Z = CFG.lane_z_studs
local POD_X_M = CFG.lane_m + 1

-- Visual-only layout (studs, px).
local LOOK = {
	columnSize = Vector3.new(2.4, 7, 3),
	barrierSize = Vector3.new(1, 50, 16),
	podDiameter = 3,
	podHeight = 2,
	podOverHead = 4,
	portalZ = -5,
	portalPostSize = Vector3.new(1, 10, 1),
	portalTopSize = Vector3.new(9, 1, 1),
	portalHalfWidth = 4,
	portalTransparency = 0.35,
	labelWidthPx = 300,
	labelHeightPx = 28,
	warnS = 60, -- the countdown shows this long before an event
}

local MegaPodView = {}

local state = nil
local event = nil -- last MegaPodState
local folder = nil
local columnPool = nil
local columns = {}
local shownFront = 0
local barrier = nil
local pod = nil
local portal = {}
local label = nil
local lastSwing = 0

local function makePart(name, size, color, material)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Size = size
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.CFrame = Pools.PARK_CF
	part.Parent = folder
	return part
end

local function place(part, cframe)
	if part.CFrame ~= cframe then
		part.CFrame = cframe
	end
end

local function columnPosition(index)
	return Vector3.new((index + 0.5) * STUDS_PER_M, GROUND_Y + LOOK.columnSize.Y / 2, LANE_Z)
end

local function clock(seconds)
	local s = math.max(0, math.ceil(seconds))
	return ("%d:%02d"):format(s // 60, s % 60)
end

-- Status line text; nil hides it.
local function statusText(ev, inLane, userId, now)
	if not ev.active then
		local left = (ev.nextAtUtc or 0) - now
		if left <= 0 or left > LOOK.warnS then
			return nil
		end
		return ("%s in %s"):format(Strings.megapod, clock(left))
	end
	local time = clock(ev.endsAtUtc - now)
	if not inLane then
		return ("%s %s: enter at the hub portal"):format(Strings.megapod, time)
	elseif ev.carrierUserId == userId then
		return ("%s  Carry the pod home!"):format(time)
	elseif ev.carrierUserId ~= 0 then
		return ("%s  Pod is heading home"):format(time)
	elseif ev.frontIndex > CFG.lane_m then
		return ("%s  Grab the pod!"):format(time)
	end
	local hits = if ev.frontHitsMax > 0 then ("  (hits left: %d)"):format(ev.frontHitsLeft) else ""
	return ("%s  Vines left: %d%s"):format(time, CFG.lane_m - ev.frontIndex + 1, hits)
end

local function refreshColumns(front)
	if front == shownFront then
		return
	end
	shownFront = front
	for i = 1, CFG.lane_m do
		local alive = front > 0 and i >= front
		if alive and not columns[i] then
			columns[i] = columnPool.acquire()
			columns[i].CFrame = CFrame.new(columnPosition(i))
		elseif not alive and columns[i] then
			columnPool.release(columns[i])
			columns[i] = nil
		end
	end
end

local function swing(rootPart, front)
	local upgrades = state.Upgrades
	local rate = math.min(Formulas.swingsPerSec(upgrades and upgrades.speed or 0), Economy.limits.megapod_actions_per_s)
	local now = os.clock()
	if front > CFG.lane_m or front - rootPart.Position.X / STUDS_PER_M > REACH_M or now - lastSwing < 1 / rate then
		return
	end
	lastSwing = now
	Remotes.get("MegaPodAction"):FireServer({ action = "cut", index = front })
	Fx.impact("cut")
	Fx.sound("vine_cut")
	Fx.burst(columnPosition(front), columns[front] and columns[front].Color or Theme.colors.gems, false)
end

local function update()
	local ev = event
	local active = ev ~= nil and ev.active == true
	local player = Players.LocalPlayer
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local inLane = state.inMegaPod == true

	local text = ev and statusText(ev, inLane, player.UserId, workspace:GetServerTimeNow())
	label.Visible = text ~= nil
	label.Text = text or ""

	for _, entry in portal do
		place(entry.part, if active then entry.cframe else Pools.PARK_CF)
	end
	refreshColumns(if active then ev.frontIndex else 0)

	if not active then
		place(barrier, Pools.PARK_CF)
		place(pod, Pools.PARK_CF)
		return
	end

	local front = ev.frontIndex
	place(
		barrier,
		if front <= CFG.lane_m
			then CFrame.new(front * STUDS_PER_M + LOOK.barrierSize.X / 2, LOOK.barrierSize.Y / 2, LANE_Z)
			else Pools.PARK_CF
	)

	local carrier = if ev.carrierUserId ~= 0 then Players:GetPlayerByUserId(ev.carrierUserId) else nil
	local head = carrier and carrier.Character and carrier.Character:FindFirstChild("HumanoidRootPart")
	pod.CFrame = if head
		then CFrame.new(head.Position + Vector3.new(0, LOOK.podOverHead, 0))
		else CFrame.new((ev.podX or POD_X_M) * STUDS_PER_M, GROUND_Y + LOOK.podHeight, LANE_Z)

	if inLane and root then
		swing(root, front)
	end
end

local function build()
	folder = Instance.new("Folder")
	folder.Name = "MegaPodView"
	folder.Parent = workspace

	local zone = Zones[1].colors
	local vine = Color3.fromHex(zone.vines)
	columnPool = Pools.new(CFG.lane_m, function()
		return makePart("MegaVine", LOOK.columnSize, vine)
	end, Pools.parkPart)

	barrier = makePart("MegaBarrier", LOOK.barrierSize, vine)
	barrier.Transparency = 1
	barrier.CanCollide = true

	pod = makePart("MegaPod", Vector3.one * LOOK.podDiameter, Theme.colors.gems, Enum.Material.Neon)
	pod.Shape = Enum.PartType.Ball

	local x = CFG.portal_x_m * STUDS_PER_M
	local function addPortalPart(size, offset)
		-- Glass, not Neon: flat neon strips read as goofy against the wooden hub (owner, style contract 2).
		local part = makePart("MegaPortal", size, Color3.fromHex(zone.accent), Enum.Material.Glass)
		part.Transparency = LOOK.portalTransparency
		table.insert(portal, { part = part, cframe = CFrame.new(Vector3.new(x, 0, LOOK.portalZ) + offset) })
	end
	local post = LOOK.portalPostSize
	addPortalPart(post, Vector3.new(-LOOK.portalHalfWidth, post.Y / 2, 0))
	addPortalPart(post, Vector3.new(LOOK.portalHalfWidth, post.Y / 2, 0))
	addPortalPart(LOOK.portalTopSize, Vector3.new(0, post.Y, 0))

	local gui = Instance.new("ScreenGui")
	gui.Name = "MegaPod"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	label = Instance.new("TextLabel")
	label.AutoLocalize = false -- countdowns
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Position = UDim2.new(0.5, 0, 0, Theme.sizes.paddingPx + Theme.sizes.topBarHeightPx + Theme.sizes.gapPx)
	label.Size = UDim2.fromOffset(LOOK.labelWidthPx, LOOK.labelHeightPx)
	label.BackgroundColor3 = Theme.colors.panel
	label.BackgroundTransparency = Theme.sizes.panelTransparency
	label.Font = Theme.fonts.body
	label.TextSize = Theme.sizes.bodyTextPx
	label.TextColor3 = Theme.colors.text
	label.Visible = false
	label.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, Theme.sizes.panelCornerPx)
	corner.Parent = label
end

function MegaPodView.start(clientState)
	state = clientState
	event = state.megaPod
	-- WaitForChild yields; spawning keeps the Bootstrap moving to the next feature.
	task.spawn(function()
		build()
		Remotes.get("MegaPodState").OnClientEvent:Connect(function(payload)
			if payload.active and not (event and event.active) then
				Fx.sound("megapod_start")
			end
			event = payload
		end)
		RunService.Heartbeat:Connect(update)
	end)
end

return MegaPodView
