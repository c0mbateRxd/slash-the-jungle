-- Generic object pool; pre-warms instances and parks unused Parts by CFrame (GDD 15 rule 10).
local PARK_CF = CFrame.new(0, -5000, 0)

local Pools = {}
Pools.PARK_CF = PARK_CF

function Pools.parkPart(part)
	part.CFrame = PARK_CF
end

function Pools.new(count, createFn, parkFn)
	local free = table.create(count)
	for i = 1, count do
		local item = createFn(i)
		if parkFn then
			parkFn(item)
		end
		free[i] = item
	end

	local pool = {}

	function pool.acquire()
		local n = #free
		if n == 0 then
			return nil
		end
		local item = free[n]
		free[n] = nil
		return item
	end

	function pool.release(item)
		if item == nil then
			return
		end
		if parkFn then
			parkFn(item)
		end
		free[#free + 1] = item
	end

	function pool.available()
		return #free
	end

	return pool
end

function Pools.selfTest()
	local parked = 0
	local nextId = 0
	local p = Pools.new(3, function()
		nextId += 1
		return { id = nextId }
	end, function()
		parked += 1
	end)

	assert(p.available() == 3, "Pools.selfTest: expected 3 available after warm-up")
	assert(parked == 3, "Pools.selfTest: expected 3 parked on warm-up")

	local a = p.acquire()
	local b = p.acquire()
	local c = p.acquire()
	local d = p.acquire()
	assert(a ~= nil and b ~= nil and c ~= nil, "Pools.selfTest: acquire failed")
	assert(d == nil, "Pools.selfTest: expected nil when empty")
	assert(p.available() == 0, "Pools.selfTest: expected 0 available")

	p.release(b)
	assert(p.available() == 1, "Pools.selfTest: expected 1 available after release")
	assert(parked == 4, "Pools.selfTest: expected parkFn on release")
	assert(p.acquire() == b, "Pools.selfTest: expected LIFO reuse")
end

return Pools
