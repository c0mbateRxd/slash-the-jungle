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
