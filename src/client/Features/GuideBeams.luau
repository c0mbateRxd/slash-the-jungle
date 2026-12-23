-- Ground arrow for the first minutes: one pooled Beam from the player to the next goal (lane entry -> shrine -> base plot).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Economy = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Economy"))

local Client = script.Parent.Parent
local ClientState = require(Client:WaitForChild("ClientState"))
local Theme = require(Client:WaitForChild("Theme"))
local Pools = require(Client:WaitForChild("Pools"))

local CFG = Economy.launch.guide
local PLOTS_FOLDER = "BasePlots"
local HEROES_NEEDED = Economy.launch.unlock_heroes

local GuideBeams = {}

local function vec(t)
	return Vector3.new(t[1], t[2], t[3])
end

local function countHeroes(state)
	local n = 0
	for _ in state.Heroes or {} do
		n += 1
	end
	return n
end

local function anyPlotFilled(state)
	for _, uid in state.BasePlots or {} do
		if uid ~= 0 then
			return true
		end
	end
	return false
end

-- Goal id for the player's state, or nil when nothing is left to point at.
function GuideBeams.step(state, inLane)
	if (state.ZoneCleared or 0) >= 1 then
		return nil
	end
	if state.FirstBankDone ~= true then
		-- In the lane the only goal is the walk back with a bag; with no bag the lane is the goal and Ftue prompts lead.
		if inLane then
			return if (state.bag or 0) > 0 then "lane_entry" else nil
		end
		return "lane_entry"
	end
	if countHeroes(state) < HEROES_NEEDED then
		return if inLane then nil else "shrine"
	end
	if not anyPlotFilled(state) then
		return if inLane then nil else "plot"
	end
	return nil
end

-- Hub objects found by name; the config position is the fallback.
local function findNamed(names)
	for _, name in names do
		local found = Workspace:FindFirstChild(name, true)
		if found then
			return if found:IsA("Model") then found:GetPivot().Position elseif found:IsA("BasePart") then found.Position else nil
		end
	end
	return nil
end

local function goalPosition(id)
	if id == "lane_entry" then
		return findNamed(Theme.guide.laneEntryNames) or vec(CFG.lane_entry)
	elseif id == "shrine" then
		return findNamed(CFG.shrine_names) -- no shrine in the world: no beam, never one to empty ground
	end
	local folder = Workspace:FindFirstChild(PLOTS_FOLDER)
	local plot = folder and folder:FindFirstChildWhichIsA("BasePart")
	return if plot then plot.Position else vec(CFG.plot_fallback)
end

local function newRig(_)
	local folder = Instance.new("Folder")
	folder.Name = "GuideBeam"
	folder.Parent = Workspace

	local function anchor(name)
		local part = Instance.new("Part")
		part.Name = name
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Transparency = 1
		part.Size = Vector3.one
		part.Parent = folder
		local attachment = Instance.new("Attachment")
		attachment.Parent = part
		return part, attachment
	end

	local from, a0 = anchor("From")
	local to, a1 = anchor("To")
	-- A Beam bends along its attachments' X axes: up at the start and down at the end makes an arc.
	a0.CFrame = CFrame.Angles(0, 0, math.rad(90))
	a1.CFrame = CFrame.Angles(0, 0, math.rad(-90))
	local look = Theme.guide
	local beam = Instance.new("Beam")
	beam.Attachment0 = a0
	beam.Attachment1 = a1
	beam.Width0 = look.widthStart
	beam.Width1 = look.widthEnd
	beam.CurveSize0 = look.curveStuds
	beam.CurveSize1 = look.curveStuds
	beam.Segments = look.segments
	beam.FaceCamera = true
	beam.LightEmission = 1
	beam.Color = ColorSequence.new(Color3.fromRGB(CFG.color[1], CFG.color[2], CFG.color[3]))
	beam.Transparency = NumberSequence.new(CFG.beam_transparency)
	beam.Texture = look.texture
	beam.TextureMode = Enum.TextureMode.Static
	beam.TextureLength = look.textureLength
	beam.TextureSpeed = look.textureSpeed -- positive flows from the player to the goal
	beam.Enabled = false
	beam.Parent = from
	return { from = from, to = to, beam = beam }
end

local function parkRig(rig)
	rig.beam.Enabled = false
	Pools.parkPart(rig.from)
	Pools.parkPart(rig.to)
end

function GuideBeams.start(_state)
	local pool = Pools.new(1, newRig, parkRig)
	local rig = pool.acquire()
	local elapsed = CFG.poll_s
	local goal = nil -- re-picked every poll_s; the start point follows the player every frame

	RunService.Heartbeat:Connect(function(dt)
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root then
			return
		end
		elapsed += dt
		if elapsed >= CFG.poll_s then
			elapsed = 0
			local id = GuideBeams.step(ClientState.get(), root.Position.X > 0)
			local position = if id then goalPosition(id) else nil
			goal = if position then Vector3.new(position.X, CFG.beam_ground_y, position.Z) else nil
		end

		local ground = Vector3.new(root.Position.X, CFG.beam_ground_y, root.Position.Z)
		if not goal or (goal - ground).Magnitude <= CFG.arrive_studs then
			rig.beam.Enabled = false
			return
		end
		rig.from.CFrame = CFrame.new(ground)
		rig.to.CFrame = CFrame.new(goal)
		rig.beam.Enabled = true
	end)
end

function GuideBeams.selfTest()
	assert(Theme.guide.widthStart > Theme.guide.widthEnd, "GuideBeams: beam tapers toward the goal")
	local fresh = { FirstBankDone = false }
	assert(GuideBeams.step(fresh, false) == "lane_entry", "GuideBeams: fresh hub points at the lane")
	assert(GuideBeams.step(fresh, true) == nil, "GuideBeams: empty-handed in the lane has no goal")
	assert(GuideBeams.step({ FirstBankDone = false, bag = 3 }, true) == "lane_entry", "GuideBeams: bag walks back")
	assert(GuideBeams.step({ FirstBankDone = true }, false) == "shrine", "GuideBeams: banked, no heroes")
	assert(GuideBeams.step({ FirstBankDone = true, Heroes = { {}, {} } }, false) == "plot", "GuideBeams: 2 heroes")
	assert(
		GuideBeams.step({ FirstBankDone = true, Heroes = { {}, {} }, BasePlots = { 0, 7 } }, false) == nil,
		"GuideBeams: a placed hero ends the guide"
	)
end

return GuideBeams
