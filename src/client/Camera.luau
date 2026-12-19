-- Side-view Scriptable camera (GDD 09 "Movement and camera", design item 21).
-- Follows the local character at depth_studs behind the lane, leading lead_studs in the walking direction.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Economy = require(Config:WaitForChild("Economy"))

-- Fallbacks if Economy.json has no camera block; these numbers move to Theme.luau in M2.
local FALLBACK_DEPTH_STUDS = 24
local FALLBACK_LEAD_STUDS = 6
local CAMERA_HEIGHT_OFFSET_STUDS = 2
local SMOOTH_RATE = 10
local MOVE_EPSILON = 0.01
local BINDING_NAME = "SideCamera"

local cameraConfig = Economy.camera or {}
local DEPTH_STUDS = cameraConfig.depth_studs or FALLBACK_DEPTH_STUDS
local LEAD_STUDS = cameraConfig.lead_studs or FALLBACK_LEAD_STUDS

local Camera = {}

local started = false
local trackedCharacter = nil
local smoothedLead = 0
local smoothedY = nil

local function smooth(current, target, dt)
	if dt <= 0 then
		return current
	end
	return current + (target - current) * (1 - math.exp(-SMOOTH_RATE * dt))
end

local function leadGoal(moveDirX)
	if moveDirX > MOVE_EPSILON then
		return LEAD_STUDS
	elseif moveDirX < -MOVE_EPSILON then
		return -LEAD_STUDS
	end
	return 0
end

-- Camera CFrame and Focus point for a root position, lead offset and smoothed camera height.
local function cameraPose(rootPosition, lead, cameraY)
	local focus = Vector3.new(rootPosition.X + lead, cameraY - CAMERA_HEIGHT_OFFSET_STUDS, rootPosition.Z)
	local position = Vector3.new(focus.X, cameraY, focus.Z + DEPTH_STUDS)
	return CFrame.lookAt(position, focus), focus
end

local function onRenderStep(dt)
	local player = Players.LocalPlayer
	local character = player and player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	if camera.CameraType ~= Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Scriptable
	end

	if character ~= trackedCharacter then
		trackedCharacter = character
		smoothedLead = 0
		smoothedY = nil
	end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local moveDirX = if humanoid then humanoid.MoveDirection.X else 0
	smoothedLead = smooth(smoothedLead, leadGoal(moveDirX), dt)

	local rootPosition = root.Position
	local targetY = rootPosition.Y + CAMERA_HEIGHT_OFFSET_STUDS
	if smoothedY == nil then
		smoothedY = targetY
	else
		smoothedY = smooth(smoothedY, targetY, dt)
	end

	local cframe, focus = cameraPose(rootPosition, smoothedLead, smoothedY)
	camera.CFrame = cframe
	camera.Focus = CFrame.new(focus)
end

function Camera.start()
	if started then
		return
	end
	started = true
	local camera = workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Scriptable
	end
	RunService:BindToRenderStep(BINDING_NAME, Enum.RenderPriority.Camera.Value + 1, onRenderStep)
end

function Camera.selfTest()
	assert(FALLBACK_DEPTH_STUDS == 24 and FALLBACK_LEAD_STUDS == 6, "Camera.selfTest: fallback values")
	assert(DEPTH_STUDS > 0 and LEAD_STUDS > 0, "Camera.selfTest: depth and lead must be positive")
	assert(leadGoal(1) == LEAD_STUDS, "Camera.selfTest: walking right leads right")
	assert(leadGoal(-0.5) == -LEAD_STUDS, "Camera.selfTest: walking left leads left")
	assert(leadGoal(0) == 0, "Camera.selfTest: standing still has no lead")
	assert(leadGoal(MOVE_EPSILON) == 0, "Camera.selfTest: tiny drift has no lead")

	assert(smooth(4, 10, 0) == 4, "Camera.selfTest: zero dt leaves the value unchanged")
	local partial = smooth(4, 10, 0.1)
	assert(partial > 4 and partial < 10, "Camera.selfTest: smoothing moves partway")
	assert(math.abs(smooth(4, 10, 100) - 10) < 1e-4, "Camera.selfTest: smoothing converges")

	local rootPosition = Vector3.new(10, 3, 0)
	local cameraY = rootPosition.Y + CAMERA_HEIGHT_OFFSET_STUDS
	local cframe, focus = cameraPose(rootPosition, LEAD_STUDS, cameraY)
	local expectedFocus = Vector3.new(10 + LEAD_STUDS, 3, 0)
	local expectedPosition = Vector3.new(10 + LEAD_STUDS, cameraY, DEPTH_STUDS)
	assert((cframe.Position - expectedPosition).Magnitude < 1e-4, "Camera.selfTest: side-view distance and height")
	assert((focus - expectedFocus).Magnitude < 1e-4, "Camera.selfTest: camera leads by lead_studs")
	local look = (focus - cframe.Position).Unit
	assert((cframe.LookVector - look).Magnitude < 1e-4, "Camera.selfTest: camera looks at the focus point")
end

return Camera
