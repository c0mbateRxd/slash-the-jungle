-- Auto-Delve movement (GDD 01, design item 21): walks right, walks home on "retreat", jumps thorn waves.
-- No Spore maths: the server decides when to turn back.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local Client = script.Parent.Parent
local ClientState = require(Client:WaitForChild("ClientState"))
local Input = require(Client:WaitForChild("Input"))
local Theme = require(Client:WaitForChild("Theme"))

local STUDS_PER_M = Economy.units.studs_per_m
local WALK_MPS = Economy.walk_mps
local WAVE_MPS = Economy.hazards.thorn_speed_mps
local THORN_START_M = Economy.hazards.hanging_start_m
local THORN_SPACING_M = Economy.hazards.hanging_spacing_m
local JUMP_LEAD_S = Economy.autopilot_jump_lead_s
local STOP_SHORT_M = Economy.autopilot_thorn_stop_m
local WINDOW_BEHIND_M = Economy.autopilot_thorn_window_m[1]
local WINDOW_AHEAD_M = Economy.autopilot_thorn_window_m[2]

local RENDER_STEP = "AutopilotMove"
local CHIP = { on = "Auto: ON", off = "Auto: OFF", widthPx = 112 }

local Autopilot = {}
local waves = {}
local chip = nil
local started = false

-- The hanging thorn a jump from x would hit, walking dir (1 or -1), or nil.
local function thornNear(x, dir)
	local lo = x - (if dir > 0 then WINDOW_BEHIND_M else WINDOW_AHEAD_M)
	local hi = x + (if dir > 0 then WINDOW_AHEAD_M else WINDOW_BEHIND_M)
	local n = math.max(0, math.ceil((lo - THORN_START_M) / THORN_SPACING_M))
	local thorn = THORN_START_M + n * THORN_SPACING_M
	return if thorn <= hi then thorn else nil
end

local function waveX(wave, now)
	return wave.x - WAVE_MPS * math.max(0, now - wave.atUtc)
end

-- Seconds until the wave meets a player at x moving at v m/s.
local function arrivalS(wave, x, v, now)
	local warnLeft = math.max(0, wave.atUtc - now)
	return warnLeft + (waveX(wave, now) - (x + v * warnLeft)) / (WAVE_MPS + v)
end

-- Returns the walk direction after thorn stops, and whether to jump this frame. Mutates list.
local function plan(list, x, dir, now)
	local move = dir
	for i = #list, 1, -1 do
		local wave = list[i]
		if now >= wave.atUtc and waveX(wave, now) < x - WINDOW_BEHIND_M then
			table.remove(list, i)
			continue
		end
		if wave.dir ~= dir then
			wave.dir = dir
			wave.stopX = nil
		end
		if not wave.stopX and not wave.jumped then
			local v = dir * WALK_MPS
			local jumpX = x + v * math.max(0, arrivalS(wave, x, v, now) - JUMP_LEAD_S)
			local thorn = thornNear(jumpX, dir)
			if thorn and dir * (thorn - dir * STOP_SHORT_M - x) >= 0 then
				wave.stopX = thorn - dir * STOP_SHORT_M
			end
		end
		if wave.stopX and dir * (x - wave.stopX) >= 0 then
			move = 0
		end
	end

	local jump = false
	for _, wave in list do
		-- Inside a thorn window it walks out without jumping, unless it stopped there on purpose.
		if not wave.jumped and arrivalS(wave, x, move * WALK_MPS, now) <= JUMP_LEAD_S and (move == 0 or not thornNear(x, dir)) then
			wave.jumped = true
			jump = true
		end
	end
	return move, jump
end

local function getMode()
	return ClientState.get().autoDelve or "off"
end

local function getCharacterParts()
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return root, humanoid
end

local function refreshChip(inHub)
	local state = ClientState.get()
	local mode = getMode()
	chip.Visible = state.AutoDelveUnlocked == true and (inHub or mode ~= "off")
	chip.Text = if mode == "off" then CHIP.off else CHIP.on
	chip.BackgroundColor3 = if mode == "off" then Theme.colors.panel else Theme.colors.buy
end

local function onStep()
	local root, humanoid = getCharacterParts()
	local x = if root then root.Position.X / STUDS_PER_M else 0
	local inHub = x <= 0
	if inHub then
		table.clear(waves)
	end
	refreshChip(inHub)

	local mode = getMode()
	if mode == "off" or not humanoid or humanoid.Health <= 0 then
		return
	end
	local move, jump = plan(waves, x, if mode == "retreat" then -1 else 1, workspace:GetServerTimeNow())
	humanoid:Move(Vector3.new(move, 0, 0), false)
	-- Same as Input: PlayerModule rewrites humanoid.Jump every frame.
	if jump and humanoid.FloorMaterial ~= Enum.Material.Air then
		humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
	end
end

-- A toggle in the hub; in the lane it only shows while Auto runs, so one tap turns it off (GDD 06).
local function buildChip()
	local gui = Instance.new("ScreenGui")
	gui.Name = "AutoDelve"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	chip = Instance.new("TextButton")
	chip.Name = "AutoChip"
	chip.Position = UDim2.fromOffset(Theme.sizes.paddingPx, Theme.sizes.topBarHeightPx + 2 * Theme.sizes.paddingPx)
	chip.Size = UDim2.fromOffset(CHIP.widthPx, Theme.sizes.minTouchPx)
	chip.Font = Theme.fonts.title
	chip.TextSize = Theme.sizes.bodyTextPx
	chip.TextColor3 = Theme.colors.text
	chip.Visible = false
	chip.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, Theme.sizes.panelCornerPx)
	corner.Parent = chip

	local remote = Remotes.get("AutoDelve")
	chip.Activated:Connect(function()
		remote:FireServer({ on = getMode() == "off" })
	end)
end

function Autopilot.selfTest()
	local function wave()
		return { x = 65, atUtc = 10 }
	end
	local move, jump = plan({ wave() }, 50, 1, 10)
	assert(move == 1 and not jump, "Autopilot.selfTest: too early to jump")
	move, jump = plan({ wave() }, 50, 1, 10 + 8.1 / WAVE_MPS)
	assert(move == 1 and jump, "Autopilot.selfTest: jumps the lead time before arrival")

	-- Thorn at 112 m: stop 1.5 m short on the way out and on the way back.
	local list = { { x = 123, atUtc = 10 } }
	plan(list, 108, 1, 10)
	assert(list[1].stopX == THORN_START_M - STOP_SHORT_M, "Autopilot.selfTest: stop short of the thorn")
	move, jump = plan(list, list[1].stopX, 1, 10 + 9 / WAVE_MPS)
	assert(move == 0 and jump, "Autopilot.selfTest: jumps standing at the stop point")
	list = { { x = 124.4, atUtc = 10 } }
	plan(list, 120, -1, 10)
	assert(list[1].stopX == THORN_START_M + STOP_SHORT_M, "Autopilot.selfTest: mirrored stop on retreat")

	move, jump = plan({ { x = 115, atUtc = 10 } }, 111.8, 1, 10.1)
	assert(move == 1 and not jump, "Autopilot.selfTest: no jump under a hanging thorn")
end

function Autopilot.start()
	if started then
		return
	end
	started = true
	if RunService:IsStudio() then
		Autopilot.selfTest()
	end
	buildChip()

	Remotes.get("Hazard").OnClientEvent:Connect(function(payload)
		if
			type(payload) == "table"
			and payload.kind == "thorn_wave"
			and type(payload.x) == "number"
			and type(payload.atUtc) == "number"
			and getMode() ~= "off" -- plan() is what expires waves, and it only runs while Auto is on
		then
			table.insert(waves, { x = payload.x, atUtc = payload.atUtc })
		end
	end)

	local function applyMode()
		Input.setAutoMode(getMode() ~= "off")
	end
	ClientState.Changed:Connect(function(_, patch)
		if patch.autoDelve ~= nil then
			applyMode()
		end
	end)
	applyMode()

	-- After Input's own movement step, which idles while auto mode is on.
	RunService:BindToRenderStep(RENDER_STEP, Enum.RenderPriority.Input.Value + 2, onStep)
end

return Autopilot
