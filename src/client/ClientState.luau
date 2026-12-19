-- Client-side state store: holds InitState snapshot, applies State patches, fires Changed.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

local ClientState = {}

local state = {}
local changedEvent = Instance.new("BindableEvent")
local started = false

ClientState.Changed = changedEvent.Event

function ClientState.get()
	return state
end

function ClientState.applyPatch(patch)
	if type(patch) ~= "table" then
		return
	end
	for key, value in patch do
		state[key] = value
	end
	changedEvent:Fire(state, patch)
end

function ClientState.start()
	if started then
		return state
	end
	started = true

	Remotes.get("State").OnClientEvent:Connect(function(patch)
		ClientState.applyPatch(patch)
	end)

	local initSnapshot = Remotes.get("InitState").OnClientEvent:Wait()
	ClientState.applyPatch(initSnapshot)
	return state
end

function ClientState.selfTest()
	local fired = 0
	local lastPatch = nil
	local conn = ClientState.Changed:Connect(function(_, patch)
		fired += 1
		lastPatch = patch
	end)

	local prevCoins = state.Coins
	ClientState.applyPatch({ Coins = 1234 })
	assert(state.Coins == 1234, "ClientState.selfTest: Coins not updated")
	assert(fired == 1 and lastPatch and lastPatch.Coins == 1234, "ClientState.selfTest: Changed did not fire")

	state.Coins = prevCoins
	conn:Disconnect()
end

return ClientState
