-- Frame-rate-independent smoothing helpers. No allocation (Vector3 results are the only new values).
local Theme = require(script.Parent:WaitForChild("Theme"))

local HITSTOP = Theme.input.hitstop

local MathUtil = {}

-- Exponential approach: same result for 60 x 1/60 s as for 30 x 1/30 s.
function MathUtil.damp(current: number, target: number, lambda: number, dt: number): number
	return current + (target - current) * (1 - math.exp(-lambda * dt))
end

function MathUtil.dampVector3(current: Vector3, target: Vector3, lambda: number, dt: number): Vector3
	return current:Lerp(target, 1 - math.exp(-lambda * dt))
end

-- Critically damped spring (zeta 1), exact solution. Returns the new position and velocity.
-- x, v and target are all numbers or all Vector3s.
function MathUtil.springStep(x, v, target, omega: number, dt: number)
	local d = x - target
	local e = math.exp(-omega * dt)
	local k = v + omega * d
	return target + (d + k * dt) * e, (v - omega * k * dt) * e
end

-- Camera hold length for a hit: grows with the log of damage over the reference hit.
function MathUtil.logHitstop(dmgRatio: number): number
	if not (dmgRatio > 0) then
		return HITSTOP.baseS
	end
	return math.clamp(HITSTOP.baseS + HITSTOP.perLnS * math.log(dmgRatio), HITSTOP.baseS, HITSTOP.maxS)
end

function MathUtil.selfTest()
	local a, b = 0, 0
	for _ = 1, 60 do
		a = MathUtil.damp(a, 10, 8, 1 / 60)
	end
	for _ = 1, 30 do
		b = MathUtil.damp(b, 10, 8, 1 / 30)
	end
	assert(math.abs(a - b) < 1e-6, "MathUtil.selfTest: damp depends on frame rate")
	local v3 = MathUtil.dampVector3(Vector3.zero, Vector3.new(10, 0, 0), 8, 1 / 60)
	assert(math.abs(v3.X - MathUtil.damp(0, 10, 8, 1 / 60)) < 1e-4, "MathUtil.selfTest: Vector3 (float32) damp differs from number damp")

	local x, v = 0, 0
	for _ = 1, 600 do
		x, v = MathUtil.springStep(x, v, 1, 10, 1 / 60)
		assert(x <= 1 + 1e-9, "MathUtil.selfTest: spring overshoots")
	end
	assert(math.abs(x - 1) < 1e-6 and math.abs(v) < 1e-6, "MathUtil.selfTest: spring does not converge")

	local goal = Vector3.new(10, 0, 0)
	local p, pv, q, qv = Vector3.zero, Vector3.zero, Vector3.zero, Vector3.zero
	for _ = 1, 30 do
		p, pv = MathUtil.springStep(p, pv, goal, 10, 1 / 60)
		p, pv = MathUtil.springStep(p, pv, goal, 10, 1 / 60)
		q, qv = MathUtil.springStep(q, qv, goal, 10, 1 / 30)
	end
	assert((p - q).Magnitude < 1e-3 and (pv - qv).Magnitude < 1e-3, "MathUtil.selfTest: spring depends on frame rate")

	assert(MathUtil.logHitstop(1) == HITSTOP.baseS and MathUtil.logHitstop(0) == HITSTOP.baseS, "MathUtil.selfTest: hitstop floor")
	assert(MathUtil.logHitstop(1e9) == HITSTOP.maxS, "MathUtil.selfTest: hitstop cap")
	local mid = MathUtil.logHitstop(2)
	assert(mid > HITSTOP.baseS and mid < HITSTOP.maxS, "MathUtil.selfTest: hitstop grows with damage")
end

return MathUtil
