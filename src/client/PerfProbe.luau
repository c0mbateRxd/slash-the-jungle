-- Dev-only client frame-time probe; active only on Economy.dev_perf.place_id.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))

local DEV_PERF = Economy.dev_perf
local DEV_PLACE_ID = DEV_PERF.place_id
local BUFFER_SIZE = DEV_PERF.buffer_size
local REPORT_INTERVAL_S = DEV_PERF.report_interval_s
local FRAME_BUDGET_MS = DEV_PERF.frame_budget_ms
local LANE_MIN_X = DEV_PERF.lane_min_x_studs

local MS_PER_SECOND = 1000
local PERCENT_SCALE = 100
local P50_Q = 0.50
local P95_Q = 0.95
local P99_Q = 0.99

local PerfProbe = {}

local function percentile(sorted, q)
	local n = #sorted
	local idx = math.clamp(math.ceil(q * n), 1, n)
	return sorted[idx]
end

local function summarize(samples)
	local n = #samples
	if n == 0 then
		return {
			count = 0,
			meanMs = 0,
			p50Ms = 0,
			p95Ms = 0,
			p99Ms = 0,
			overBudgetPct = 0,
			worstMs = 0,
		}
	end

	local sorted = table.clone(samples)
	table.sort(sorted)

	local sum = 0
	local overBudget = 0
	for _, ms in sorted do
		sum += ms
		if ms > FRAME_BUDGET_MS then
			overBudget += 1
		end
	end

	return {
		count = n,
		meanMs = sum / n,
		p50Ms = percentile(sorted, P50_Q),
		p95Ms = percentile(sorted, P95_Q),
		p99Ms = percentile(sorted, P99_Q),
		overBudgetPct = (overBudget / n) * PERCENT_SCALE,
		worstMs = sorted[n],
	}
end

local function readDeviceInfo()
	local cam = workspace.CurrentCamera
	local viewportW = if cam then math.floor(cam.ViewportSize.X) else 0
	local viewportH = if cam then math.floor(cam.ViewportSize.Y) else 0

	local inputOk, inputEnum = pcall(function()
		return UserInputService.PreferredInput.Name
	end)
	local preferredInput = if inputOk and inputEnum then tostring(inputEnum) else "unknown"

	local qualityOk, qualityEnum = pcall(function()
		return settings().Rendering.QualityLevel.Name
	end)
	local qualityLevel = if qualityOk and qualityEnum then tostring(qualityEnum) else "unknown"

	return viewportW, viewportH, preferredInput, qualityLevel
end

function PerfProbe.start()
	if game.PlaceId ~= DEV_PLACE_ID then
		return
	end

	-- Preallocate ring buffers once so RenderStepped never grows a table.
	local bufMs = table.create(BUFFER_SIZE, 0)
	local bufLane = table.create(BUFFER_SIZE, false)
	local writeIdx = 1
	local count = 0

	local viewportW, viewportH, preferredInput, qualityLevel = readDeviceInfo()
	local reportRemote = Remotes.get("PerfReport")

	RunService.RenderStepped:Connect(function(dt)
		local char = Players.LocalPlayer and Players.LocalPlayer.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local inLane = root ~= nil and root:IsA("BasePart") and root.Position.X > LANE_MIN_X

		bufMs[writeIdx] = dt * MS_PER_SECOND
		bufLane[writeIdx] = inLane
		writeIdx = if writeIdx >= BUFFER_SIZE then 1 else writeIdx + 1
		if count < BUFFER_SIZE then
			count += 1
		end
	end)

	task.spawn(function()
		while true do
			task.wait(REPORT_INTERVAL_S)
			if count > 0 then
				local n = count
				local startIdx = if n < BUFFER_SIZE then 1 else writeIdx
				local allSamples = table.create(n)
				local laneSamples = {}
				local hubSamples = {}

				for i = 0, n - 1 do
					local idx = ((startIdx - 1 + i) % BUFFER_SIZE) + 1
					local ms = bufMs[idx]
					allSamples[i + 1] = ms
					if bufLane[idx] then
						table.insert(laneSamples, ms)
					else
						table.insert(hubSamples, ms)
					end
				end

				count = 0
				writeIdx = 1

				local memOk, memMb = pcall(function()
					return Stats:GetTotalMemoryUsageMb()
				end)

				reportRemote:FireServer({
					all = summarize(allSamples),
					lane = summarize(laneSamples),
					hub = summarize(hubSamples),
					viewportW = viewportW,
					viewportH = viewportH,
					preferredInput = preferredInput,
					qualityLevel = qualityLevel,
					memoryMb = if memOk and type(memMb) == "number" then memMb else 0,
				})
			end
		end
	end)
end

function PerfProbe.selfTest()
	local empty = summarize({})
	assert(empty.count == 0 and empty.meanMs == 0 and empty.worstMs == 0, "PerfProbe.selfTest: empty summary")

	local samples = {}
	for i = 20, 1, -1 do
		table.insert(samples, i)
	end
	local s = summarize(samples)
	assert(s.count == 20, "PerfProbe.selfTest: count")
	assert(math.abs(s.meanMs - 10.5) < 1e-6, "PerfProbe.selfTest: mean")
	assert(s.p50Ms == 10, "PerfProbe.selfTest: p50")
	assert(s.p95Ms == 19, "PerfProbe.selfTest: p95")
	assert(s.p99Ms == 20, "PerfProbe.selfTest: p99")
	assert(s.worstMs == 20, "PerfProbe.selfTest: worst")
	assert(math.abs(s.overBudgetPct - 20) < 1e-6, "PerfProbe.selfTest: overBudgetPct")
end

return PerfProbe
