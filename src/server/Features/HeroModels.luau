-- One static display model per hero in ReplicatedStorage.HeroModels, cloned by the Index and the summon reveal.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Heroes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Heroes"))
local HeroMorph = require(script.Parent:WaitForChild("HeroMorph"))

local HeroModels = {}

local function build(heroId)
	local desc = HeroMorph.describe(heroId)
	if not desc then
		return nil
	end
	local ok, model = pcall(Players.CreateHumanoidModelFromDescription, Players, desc, Enum.HumanoidRigType.R15)
	desc:Destroy()
	if not ok then
		warn("HeroModels: " .. heroId .. " skipped: " .. tostring(model))
		return nil
	end
	model.Name = heroId
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.EvaluateStateMachine = false
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
			part.Massless = true
		end
	end
	model.HumanoidRootPart.Anchored = true
	return model
end

function HeroModels.start()
	local folder = Instance.new("Folder")
	folder.Name = "HeroModels"
	folder.Parent = ReplicatedStorage
	task.spawn(function() -- the builds yield; do not hold up the other features
		for id in Heroes do
			local model = build(id)
			if model then
				model.Parent = folder
			end
		end
	end)
end

return HeroModels
