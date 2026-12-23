-- Side-view Scriptable perspective camera (GDD 09, GDD 16 "Camera framing").
-- Follows the local character at depth_studs behind the lane, leading lead_studs in the walking direction.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Economy = require(Config:WaitForChild("Economy"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local FALLBACK_DEPTH_STUDS = 24
local FALLBACK_LEAD_STUDS = 6
local SMOOTH_RATE = 10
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
local smoothedX = nil
local leadSide = 1 -- last walking direction; kept while standing so the view does not slide back on every stop
local shakeAmp = 0
local shakeStart = 0
local shakeDuration = 0
local holdUntil = 0
local cinematicCFrame, cinematicFov = nil, nil -- set by Camera.cinematic (summon stage): replaces the side view until released

-- Pitch/yaw wobble (radians = value * shakeRadPerUnit) on top of the freshly computed pose; decays linearly to zero.
local function shakeOffset(amp, elapsed, duration)
	if elapsed >= duration then
		return 0, 0
	end
	local k = amp * (1 - elapsed / duration)
	local phase = elapsed * Theme.fx.shakeHz * 2 * math.pi
	return math.sin(phase) * k, math.cos(phase * Theme.fx.shakeYFreqRatio) * k
end

local function smooth(current, target, dt, rate)
	if dt <= 0 then
		return current
	end
	return current + (target - current) * (1 - math.exp(-(rate or SMOOTH_RATE) * dt))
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
	if cinematicCFrame then
		local camera = workspace.CurrentCamera
		if camera then
			camera.CameraType = Enum.CameraType.Scriptable
			camera.FieldOfView = cinematicFov
			camera.CFrame = cinematicCFrame
			camera.Focus = cinematicCFrame
		end
		return
	end
	local now = os.clock()
	if now < holdUntil then
		return
	end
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
		smoothedLead = LEAD_STUDS
		leadSide = 1
		smoothedY = nil
		smoothedX = nil
	end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local moveDirX = if humanoid then humanoid.MoveDirection.X else 0
	if math.abs(moveDirX) >= worldTheme.cameraTurnThreshold then
		leadSide = if moveDirX > 0 then 1 else -1
	end
	smoothedLead = smooth(smoothedLead, leadSide * LEAD_STUDS, dt, worldTheme.cameraLeadRate)

	local rootPosition = root.Position
	smoothedX = if smoothedX == nil then rootPosition.X else smooth(smoothedX, rootPosition.X, dt, worldTheme.cameraFollowRate)
	local depth = effectiveDepthForViewport(camera.ViewportSize)
	local desiredY = targetFocusY(rootPosition.Y, depth)
	if smoothedY == nil then
		smoothedY = desiredY
	else
		smoothedY = smooth(smoothedY, desiredY, dt)
	end

	local cframe, focus = cameraPose(Vector3.new(smoothedX, rootPosition.Y, rootPosition.Z), smoothedLead, smoothedY, depth)
	local shakeX, shakeY = shakeOffset(shakeAmp, now - shakeStart, shakeDuration)
	camera.CFrame = cframe * CFrame.Angles(shakeY * Theme.fx.shakeRadPerUnit, shakeX * Theme.fx.shakeRadPerUnit, 0)
	camera.Focus = CFrame.new(focus)
end

-- Rotation-only; intensity is in the old stud units (Theme.fx *ShakeStuds). A weaker request never cuts off a stronger shake that is still running.
function Camera.shake(studs, seconds)
	if GuiService.ReducedMotionEnabled then
		return
	end
	local now = os.clock()
	local elapsed = now - shakeStart
	if elapsed < shakeDuration and studs < shakeAmp * (1 - elapsed / shakeDuration) then
		return
	end
	shakeAmp, shakeStart, shakeDuration = studs, now, seconds
end

-- Takes the camera for a scripted shot; call with no arguments to hand it back to the side view.
function Camera.cinematic(cframe, fovDeg)
	cinematicCFrame, cinematicFov = cframe, fovDeg
end

-- Freezes the camera for a few frames (Slam).
function Camera.hitStop(seconds)
	if not GuiService.ReducedMotionEnabled then
		holdUntil = os.clock() + seconds
	end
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


	local endX, endY = shakeOffset(1, 0.2, 0.1)
	assert(endX == 0 and endY == 0, "Camera.selfTest: shake ends at zero")
	local sx, sy = shakeOffset(1, 0.05, 0.1)
	assert(math.abs(sx) <= 0.5 and math.abs(sy) <= 0.5, "Camera.selfTest: shake decays")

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
