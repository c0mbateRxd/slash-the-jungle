-- Client entry point (M1 subset of design item 24).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local Client = script.Parent
local Input = require(Client:WaitForChild("Input"))
local Camera = require(Client:WaitForChild("Camera"))
local LaneView = require(Client:WaitForChild("LaneView"))

local state = {}

Remotes.get("State").OnClientEvent:Connect(function(patch)
	if type(patch) == "table" then
		for key, value in patch do
			state[key] = value
		end
	end
end)

local initSnapshot = Remotes.get("InitState").OnClientEvent:Wait()
if type(initSnapshot) == "table" then
	for key, value in initSnapshot do
		state[key] = value
	end
end

Input.start()
Camera.start()
LaneView.start(state)
require(Client:WaitForChild("PerfProbe")).start()
