-- One static display model per hero in ReplicatedStorage.HeroModels, cloned by the Index and the summon reveal.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Heroes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Heroes"))
local HeroMorph = require(script.Parent:WaitForChild("HeroMorph"))

local HeroModels = {}

-- Every part welded straight to the root: IndexPanel poses models by following JointInstances, and the templates
-- have unjointed parts and joints with a missing end.
local function fromTemplate(template)
	local model = template:Clone()
	local root = model.PrimaryPart or model:FindFirstChild("HumanoidRootPart")
	for _, item in model:GetDescendants() do
		if item:IsA("JointInstance") or item:IsA("WeldConstraint") then
			item:Destroy()
		end
	end
	model.PrimaryPart = root
	model:PivotTo(CFrame.identity) -- face -Z like a description-built rig, so the Index camera sees the front
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = true
			if part ~= root then
				local weld = Instance.new("Weld")
				weld.Part0, weld.Part1 = root, part
				weld.C0 = root.CFrame:ToObjectSpace(part.CFrame)
				weld.Parent = root
			end
		end
	end
	return model
end

local function fromDescription(heroId)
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
	model.HumanoidRootPart.Anchored = true
	return model
end

local function build(heroId)
	local template = HeroMorph.template(heroId)
	local model = if template then fromTemplate(template) else fromDescription(heroId)
	if not model then
		return nil
	end
	model.Name = heroId
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.EvaluateStateMachine = false
		humanoid.RequiresNeck = false
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
			part.Massless = true
		end
	end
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
