-- Pure movement checks. Lane wires them later; nothing here touches a Player or the world.
-- Margin rule for every check: an honest client at 300 ms RTT lags the server by up to ~0.3 s, and one server
-- frame can land late, so dt is floored (dt_floor_s) and each limit is a multiple of what honest play reaches.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local M = require(Config:WaitForChild("Economy")).anticheat.movement

local MovementGuard = {}

-- Farthest an honest player can move between two samples dt apart.
-- Margin: dt floored at 0.1 s, speed x3 (speed buffs, knockback, lag catch-up bursts) plus a flat 12 studs.
function MovementGuard.teleportCeiling(maxSpeed, dt)
	return maxSpeed * math.max(dt, M.dt_floor_s) * M.teleport_speed_mult + M.teleport_flat_studs
end

-- Leaky credit: movement past the ceiling spends credit; credit refills over time up to a cap.
-- Margin: the cap (40 studs) absorbs one 300 ms RTT burst of queued position updates without a flag.
function MovementGuard.refill(credit, dt)
	return math.min(M.credit_cap_studs, credit + M.credit_refill_studs_s * math.max(dt, 0))
end

-- Returns the new credit and whether the player is over budget. `excess` = distance beyond the ceiling (>= 0).
function MovementGuard.spend(credit, excess)
	local left = credit - math.max(excess, 0)
	return left, left < 0
end

-- Margin: 13.7 studs is above a full jump (jump height ~7.2 studs) plus ramps; 1.35 s covers a jump arc
-- (~0.8 s) plus 300 ms of lag; 72 studs/s climb is >4x the fastest honest vertical speed.
function MovementGuard.flyViolation(rootY, groundY, airborneS, climbStudsS)
	return rootY > groundY + M.fly_above_ground_studs
		or airborneS > M.airborne_max_s
		or climbStudsS > M.climb_max_studs_s
end

-- Upward speed from a height change. Margin: dt is floored like the teleport ceiling, so a late frame cannot inflate it.
function MovementGuard.climbRate(dy, dt)
	return dy / math.max(dt, M.dt_floor_s)
end

-- A fresh player starts with a full credit so the first honest burst is absorbed.
function MovementGuard.fullCredit()
	return M.credit_cap_studs
end

-- The lane is 2D: z stays on the lane plane. Margin: 2 studs covers hip sway and collision pushes.
function MovementGuard.zPlaneViolation(z, expectedZ)
	return math.abs(z - expectedZ) > M.z_tolerance_studs
end

local function finite(n)
	return n == n and n > -math.huge and n < math.huge
end

-- True when a CFrame/velocity pair is sane. Margin: 250 studs/s and 50 rad/s are far above honest physics
-- (walk ~16-32, fall ~120), so only exploit values or NaN trip it.
function MovementGuard.stateSane(cf, linear, angular)
	for _, n in { cf.X, cf.Y, cf.Z, linear.X, linear.Y, linear.Z, angular.X, angular.Y, angular.Z } do
		if not finite(n) then
			return false
		end
	end
	return linear.Magnitude <= M.velocity_max_studs_s and angular.Magnitude <= M.angular_max_rad_s
end

-- Clamps a velocity to the limit (for a safe reset instead of a strike).
function MovementGuard.clampVelocity(v)
	if v.Magnitude > M.velocity_max_studs_s then
		return v.Unit * M.velocity_max_studs_s
	end
	return v
end

function MovementGuard.selfTest()
	assert(MovementGuard.teleportCeiling(16, 0.05) == 16 * 0.1 * 3 + 12, "MovementGuard.selfTest: dt floor")
	assert(MovementGuard.teleportCeiling(16, 1) == 16 * 3 + 12, "MovementGuard.selfTest: ceiling math")
	-- A 300 ms RTT honest player at 16 studs/s covers ~4.8 studs, far under the 0.3 s ceiling.
	assert(16 * 0.3 < MovementGuard.teleportCeiling(16, 0.3), "MovementGuard.selfTest: honest lag flagged")
	assert(MovementGuard.refill(0, 1) == M.credit_refill_studs_s, "MovementGuard.selfTest: refill")
	assert(MovementGuard.refill(M.credit_cap_studs, 10) == M.credit_cap_studs, "MovementGuard.selfTest: cap")
	local left, over = MovementGuard.spend(10, 4)
	assert(left == 6 and not over, "MovementGuard.selfTest: spend")
	_, over = MovementGuard.spend(1, 5)
	assert(over, "MovementGuard.selfTest: overspend")
	assert(not MovementGuard.flyViolation(10, 0, 0.8, 30), "MovementGuard.selfTest: honest jump flagged")
	assert(MovementGuard.flyViolation(20, 0, 0, 0), "MovementGuard.selfTest: height")
	assert(MovementGuard.flyViolation(0, 0, 2, 0), "MovementGuard.selfTest: airtime")
	assert(MovementGuard.flyViolation(0, 0, 0, 100), "MovementGuard.selfTest: climb")
	assert(MovementGuard.climbRate(5, 0.01) == 5 / M.dt_floor_s, "MovementGuard.selfTest: climb dt floor")
	assert(MovementGuard.fullCredit() == M.credit_cap_studs, "MovementGuard.selfTest: full credit")
	assert(not MovementGuard.zPlaneViolation(1.5, 0) and MovementGuard.zPlaneViolation(3, 0), "MovementGuard.selfTest: z")
	local z = Vector3.zero
	assert(MovementGuard.stateSane(CFrame.new(1, 2, 3), Vector3.new(10, 0, 0), z), "MovementGuard.selfTest: sane")
	assert(not MovementGuard.stateSane(CFrame.new(1, 2, 3), Vector3.new(300, 0, 0), z), "MovementGuard.selfTest: speed")
	assert(not MovementGuard.stateSane(CFrame.new(1, 2, 3), Vector3.new(0 / 0, 0, 0), z), "MovementGuard.selfTest: NaN")
	assert(MovementGuard.clampVelocity(Vector3.new(500, 0, 0)).Magnitude == M.velocity_max_studs_s, "MovementGuard.selfTest: clamp")
end

return MovementGuard
