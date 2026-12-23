-- Studio-only self-test runner (M1 subset of design item 20). Never requires Bootstrap.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

if not RunService:IsStudio() then
	return
end

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Economy = require(Config:WaitForChild("Economy"))
local Zones = require(Config:WaitForChild("Zones"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Format = require(Shared:WaitForChild("Format"))

local Server = script.Parent
local DataSchema = require(Server:WaitForChild("Data"):WaitForChild("DataSchema"))
local Telemetry = require(Server:WaitForChild("Telemetry"))
local Lane = require(Server:WaitForChild("Lane"))
local Combat = require(Server:WaitForChild("Combat"))
local EconomyModule = require(Server:WaitForChild("Economy"))
local Security = Server:WaitForChild("Security")

assert(Zones.hub ~= nil, "SelfTest: Zones.hub missing")
for i = 1, #Economy.zones do
	assert(Economy.zones[i].id == i, ("SelfTest: Economy.zones[%d].id mismatch"):format(i))
	assert(Zones[i] ~= nil, ("SelfTest: Zones[%d] missing"):format(i))
end

Formulas.selfTest()
Format.selfTest()
DataSchema.selfTest()
Telemetry.selfTest()
Lane.selfTest()
Combat.selfTest()
EconomyModule.selfTest()
require(Security:WaitForChild("Enforcement")).selfTest()
require(Security:WaitForChild("RemoteGuard")).selfTest()
require(Security:WaitForChild("MovementGuard")).selfTest()
require(Server:WaitForChild("AdminQA")).selfTest()

-- Feature modules (Server/Features and the shared ones they own) expose selfTest() when they have pure logic.
local featuresFolder = script.Parent:FindFirstChild("Features")
if featuresFolder then
	for _, m in featuresFolder:GetChildren() do
		if m:IsA("ModuleScript") then
			local feature = require(m)
			if type(feature) == "table" and type(feature.selfTest) == "function" then
				feature.selfTest()
			end
		end
	end
end

print("SELFTEST OK")
