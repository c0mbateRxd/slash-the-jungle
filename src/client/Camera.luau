-- Side-view Scriptable perspective camera (GDD 09, GDD 16 "Camera framing").
-- Follows the local character at depth_studs behind the lane, leading lead_studs in the walking direction.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Economy = require(Config:WaitForChild("Economy"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local FALLBACK_DEPTH_STUDS = 24
local FALLBACK_LEAD_STUDS = 6
local SMOOTH_RATE = 10
local MOVE_EPSILON = 0.01
local BINDING_NAME = "SideCamera"

local cameraConfig = Economy.camera or {}
local DEPTH_STUDS = cameraConfig.depth_studs or FALLBACK_DEPTH_STUDS
local LEAD_STUDS = cameraConfig.lead_studs or FALLBACK_LEAD_STUDS

local worldTheme = Theme.world
local CAMERA_FOV_DEG = worldTheme.cameraFovDeg
local FLOOR_BOTTOM_FRAC = worldTheme.floorBottomFrac
local JUMP_DEADZONE_Y = worldTheme.jumpDeadzoneY
local NARROW_ASPECT_REF = worldTheme.narrowAspectRef
local NARROW_ASPECT_MAX_SCALE = worldTheme.narrowAspectMaxScale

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

local function effectiveDepthForViewport(viewportSize)
	if not viewportSize or viewportSize.X <= 0 or viewportSize.Y <= 0 then
		return DEPTH_STUDS
	end
	local aspect = viewportSize.X / viewportSize.Y
	local scale = math.clamp(NARROW_ASPECT_REF / aspect, 1, NARROW_ASPECT_MAX_SCALE)
	return DEPTH_STUDS * scale
end

local function visibleHeight(depth, fovDeg)
	return 2 * depth * math.tan(math.rad(fovDeg * 0.5))
end

-- Place y = 0 at floorBottomFrac from the bottom and hold Y steady during normal jumps.
local function targetFocusY(rootY, depth)
	local groundY = math.max(0, rootY - JUMP_DEADZONE_Y)
	local spanY = visibleHeight(depth, CAMERA_FOV_DEG)
	return groundY + (0.5 - FLOOR_BOTTOM_FRAC) * spanY
end

-- Camera CFrame and Focus point for a root position, lead offset, focus height and depth.
local function cameraPose(rootPosition, lead, focusY, depth)
	local focus = Vector3.new(rootPosition.X + lead, focusY, rootPosition.Z)
	local position = Vector3.new(focus.X, focusY, focus.Z + depth)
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
	if camera.FieldOfView ~= CAMERA_FOV_DEG then
		camera.FieldOfView = CAMERA_FOV_DEG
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
	local depth = effectiveDepthForViewport(camera.ViewportSize)
	local desiredY = targetFocusY(rootPosition.Y, depth)
	if smoothedY == nil then
		smoothedY = desiredY
	else
		smoothedY = smooth(smoothedY, desiredY, dt)
	end

	local cframe, focus = cameraPose(rootPosition, smoothedLead, smoothedY, depth)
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
		camera.FieldOfView = CAMERA_FOV_DEG
	end
	RunService:BindToRenderStep(BINDING_NAME, Enum.RenderPriority.Camera.Value + 1, onRenderStep)
end

function Camera.selfTest()
	assert(FALLBACK_DEPTH_STUDS == 24 and FALLBACK_LEAD_STUDS == 6, "Camera.selfTest: fallback values")
	assert(DEPTH_STUDS > 0 and LEAD_STUDS > 0, "Camera.selfTest: depth and lead must be positive")
	assert(CAMERA_FOV_DEG == 50, "Camera.selfTest: FOV 50")
	assert(FLOOR_BOTTOM_FRAC == 0.18, "Camera.selfTest: floorBottomFrac 0.18")
	assert(JUMP_DEADZONE_Y == 11, "Camera.selfTest: jumpDeadzoneY 11")
	assert(NARROW_ASPECT_REF == 1.25 and NARROW_ASPECT_MAX_SCALE == 1.85, "Camera.selfTest: narrow-aspect tunables")

	assert(leadGoal(1) == LEAD_STUDS, "Camera.selfTest: walking right leads right")
	assert(leadGoal(-0.5) == -LEAD_STUDS, "Camera.selfTest: walking left leads left")
	assert(leadGoal(0) == 0, "Camera.selfTest: standing still has no lead")
	assert(leadGoal(MOVE_EPSILON) == 0, "Camera.selfTest: tiny drift has no lead")

	assert(smooth(4, 10, 0) == 4, "Camera.selfTest: zero dt leaves the value unchanged")
	local partial = smooth(4, 10, 0.1)
	assert(partial > 4 and partial < 10, "Camera.selfTest: smoothing moves partway")
	assert(math.abs(smooth(4, 10, 100) - 10) < 1e-4, "Camera.selfTest: smoothing converges")

	assert(effectiveDepthForViewport(Vector2.new(705, 338)) == DEPTH_STUDS, "Camera.selfTest: wide viewport keeps base depth")
	assert(effectiveDepthForViewport(Vector2.new(1024, 768)) == DEPTH_STUDS, "Camera.selfTest: 4:3 keeps base depth")
	assert(math.abs(effectiveDepthForViewport(Vector2.new(768, 1024)) - 40) < 1e-4, "Camera.selfTest: 3:4 scales depth to 40")
	assert(math.abs(effectiveDepthForViewport(Vector2.new(338, 705)) - DEPTH_STUDS * NARROW_ASPECT_MAX_SCALE) < 1e-4, "Camera.selfTest: portrait clamps at max scale")

	local spanAtBase = visibleHeight(DEPTH_STUDS, CAMERA_FOV_DEG)
	assert(math.abs(spanAtBase - 22.3828) < 1e-2, "Camera.selfTest: visible span at depth 24, FOV 50")
	local baseFocusY = targetFocusY(3, DEPTH_STUDS)
	assert(math.abs(baseFocusY - (0.5 - FLOOR_BOTTOM_FRAC) * spanAtBase) < 1e-4, "Camera.selfTest: grounded focusY places floor at 18%")
	assert(targetFocusY(10.2, DEPTH_STUDS) == baseFocusY, "Camera.selfTest: normal jump holds camera Y steady")
	assert(math.abs(targetFocusY(15, DEPTH_STUDS) - (baseFocusY + 4)) < 1e-4, "Camera.selfTest: camera pans above jump deadzone")

	local rootPosition = Vector3.new(10, 3, 0)
	local cframe, focus = cameraPose(rootPosition, LEAD_STUDS, baseFocusY, DEPTH_STUDS)
	local expectedFocus = Vector3.new(10 + LEAD_STUDS, baseFocusY, 0)
	local expectedPosition = Vector3.new(10 + LEAD_STUDS, baseFocusY, DEPTH_STUDS)
	assert((cframe.Position - expectedPosition).Magnitude < 1e-4, "Camera.selfTest: side-view distance and height")
	assert((focus - expectedFocus).Magnitude < 1e-4, "Camera.selfTest: camera leads by lead_studs")
	local look = (focus - cframe.Position).Unit
	assert((cframe.LookVector - look).Magnitude < 1e-4, "Camera.selfTest: camera looks at the focus point")
end

return Camera
