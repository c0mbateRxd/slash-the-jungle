-- Client entry point (M2 subset of design item 24).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local Client = script.Parent
local ClientState = require(Client:WaitForChild("ClientState"))
local Input = require(Client:WaitForChild("Input"))
local Camera = require(Client:WaitForChild("Camera"))
local World = require(Client:WaitForChild("World"))
local ZoneLighting = require(Client:WaitForChild("ZoneLighting"))
local LaneView = require(Client:WaitForChild("LaneView"))
local Hud = require(Client:WaitForChild("Hud"))
local Audio = require(Client:WaitForChild("Audio"))

if game:GetService("RunService"):IsStudio() then
	require(Client:WaitForChild("MathUtil")).selfTest()
	Input.selfTest()
	require(Client:WaitForChild("Features"):WaitForChild("PlaytimeView")).selfTest()
end

local state = ClientState.start()

Audio.start()
World.start()
ZoneLighting.start()
Input.start()
Camera.start()
LaneView.start(state)
Hud.start()
require(Client:WaitForChild("Ftue")).start()
require(Client:WaitForChild("PerfProbe")).start()
require(Client:WaitForChild("ChatTags")).start()

-- Feature modules (M3+): every ModuleScript in Client/Features is required in name order and start(state) called.
local featuresFolder = Client:FindFirstChild("Features")
if featuresFolder then
	local modules = featuresFolder:GetChildren()
	table.sort(modules, function(a, b)
		return a.Name < b.Name
	end)
	for _, m in modules do
		if m:IsA("ModuleScript") then
			local feature = require(m)
			if type(feature) == "table" and type(feature.start) == "function" then
				feature.start(state)
			end
		end
	end
end
