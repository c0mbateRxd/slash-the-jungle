-- M1 stub of MegaPod (GDD 09 "Soft-launch stubs"): the shared lane event arrives in M5.
local MegaPod = {}

-- Called by Lane.onMegaPodLeave through Bootstrap; nothing to clear until M5.
function MegaPod.exitMegaPod(_player)
end

function MegaPod.getState()
	return { active = false, nextAtUtc = 0 }
end

function MegaPod.selfTest()
	local state = MegaPod.getState()
	assert(state.active == false and state.nextAtUtc == 0, "MegaPod.selfTest: stub state")
end

return MegaPod
