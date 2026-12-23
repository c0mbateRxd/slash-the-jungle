-- Hub Base plots (server: Features/BasePlots.luau): six wooden platforms where owned, non-squad heroes
-- stand and earn Amber. Parts are built once; a hero clone is rebuilt only when a slot's hero changes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Economy = require(Config:WaitForChild("Economy"))
local Heroes = require(Config:WaitForChild("Heroes"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Format = require(Shared:WaitForChild("Format"))
local Strings = require(Config:WaitForChild("Strings"))

local Client = script.Parent.Parent
local ClientState = require(Client:WaitForChild("ClientState"))
local Audio = require(Client:WaitForChild("Audio"))
local Theme = require(Client:WaitForChild("Theme"))
local Style = require(Client:WaitForChild("Style"))
local HubMenu = require(script.Parent:WaitForChild("HubMenu"))
local HeroAura = require(script.Parent:WaitForChild("HeroAura"))
local ContactShadows = require(script.Parent:WaitForChild("ContactShadows"))

local CFG = Economy.base_plots

-- x -58..-39 is free hub ground: the boards stand at z -7 (x -64..-55 behind the first plots), the Dojo mat
-- starts at x -38 (World.luau). Plots zigzag between two z rows so neighbours never touch.
local LAYOUT = {
	firstX = -57,
	stepX = 3.6,
	zRows = { -2.2, -5.2 },
	size = Vector3.new(2.6, 0.6, 2.6),
	topY = 0.6,
	border = Vector3.new(0.5, 0.2, 0.5), -- added to size: a darker frame slab under each plot
	borderDarken = 0.45,
	wood = Color3.fromHex("#8B5A2B"),
	lockedWood = Color3.fromHex("#5A5A66"),
	modelWaitS = 5,
	promptDistance = 10,
	billboardMaxDistance = 120,
	billboardSize = UDim2.fromScale(3.4, 1), -- studs: AlwaysOnTop pixel billboards did not render in playtests
	billboardRowRiseY = 1.3, -- back-row labels sit higher so the zigzag rows never overlap
	billboardOffsetY = 7.2, -- above the 5.4 stud hero
	billboardAlpha = 0.25,
	rowPx = Theme.sizes.minTouchPx,
	folder = "BasePlots",
}

local state = ClientState.get()
local plots = {} -- [slot] = { part, label, model, heroId }
local window

local function heroEntry(uid)
	for _, owned in state.Heroes or {} do
		if owned.uid == uid then
			return owned
		end
	end
	return nil
end

local function costText(cost)
	return ("Unlock %s %s"):format(Format.short(cost), Strings.coins)
end

local function rateText(rarity)
	return ("+%g/s"):format(CFG.amber_per_s[rarity] or 0)
end

local function unlocked()
	return state.BasePlotsUnlocked or CFG.unlocked_start
end

local function squadHas(uid)
	return table.find(state.Squad or {}, uid) ~= nil
end

local function clearModel(plot)
	if plot.model then
		HeroAura.removePlot(plot.model)
		ContactShadows.detach(plot.model)
		plot.model:Destroy() -- rebuilt only when the slot's hero changes, never per frame
		plot.model, plot.heroId = nil, nil
	end
end

local function placeModel(plot, heroId)
	local models = ReplicatedStorage:FindFirstChild("HeroModels")
		or ReplicatedStorage:WaitForChild("HeroModels", LAYOUT.modelWaitS)
	local source = models and models:FindFirstChild(heroId)
	if not source then
		return
	end
	local model = source:Clone()
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = true
		end
	end
	local boxCf, boxSize = model:GetBoundingBox()
	local top = plot.part.Position.Y + plot.part.Size.Y * 0.5
	local target = CFrame.new(plot.part.Position.X, top + boxSize.Y * 0.5, plot.part.Position.Z)
	model:PivotTo(target * boxCf:ToObjectSpace(model:GetPivot()))
	model.Name = "PlotHero"
	model.Parent = plot.part
	plot.model, plot.heroId = model, heroId
	HeroAura.addPlot(model, heroId)
	ContactShadows.attach(model)
end

local function refresh()
	local open = unlocked()
	for slot = 1, CFG.slots do
		local plot = plots[slot]
		local isOpen = slot <= open
		plot.part.Color = if isOpen then LAYOUT.wood else LAYOUT.lockedWood
		local uid = (state.BasePlots or {})[slot]
		local entry = isOpen and uid and uid ~= 0 and not squadHas(uid) and heroEntry(uid) or nil
		if entry then
			plot.label.Text = rateText(entry.rarity)
			if plot.heroId ~= entry.heroId then
				clearModel(plot)
				placeModel(plot, entry.heroId)
			end
		else
			clearModel(plot)
			plot.label.Text = if isOpen then "Empty" else costText(CFG.unlock_cost[slot])
		end
		plot.prompt.ActionText = if isOpen then "Place hero" else "Unlock plot"
	end
end

local function buildPlot(folder, slot)
	local part = Instance.new("Part")
	part.Name = "Plot" .. slot
	part.Size = LAYOUT.size
	part.Material = Enum.Material.WoodPlanks
	part.Anchored = true
	local z = LAYOUT.zRows[(slot - 1) % #LAYOUT.zRows + 1]
	part.Position = Vector3.new(LAYOUT.firstX + (slot - 1) * LAYOUT.stepX, LAYOUT.topY - LAYOUT.size.Y * 0.5, z)
	part.Parent = folder

	local frame = Instance.new("Part")
	frame.Name = "PlotBorder"
	frame.Size = LAYOUT.size + LAYOUT.border
	frame.Material = Enum.Material.Wood
	frame.Color = LAYOUT.wood:Lerp(Color3.new(), LAYOUT.borderDarken)
	frame.Anchored = true
	frame.CanCollide = false
	frame.Position = part.Position - Vector3.new(0, (LAYOUT.size.Y + LAYOUT.border.Y) * 0.5 - LAYOUT.border.Y * 0.5, 0)
	frame.Parent = part

	local billboard = Instance.new("BillboardGui")
	billboard.Size = LAYOUT.billboardSize
	local rise = if (slot - 1) % #LAYOUT.zRows == 0 then 0 else LAYOUT.billboardRowRiseY
	billboard.StudsOffsetWorldSpace = Vector3.new(0, LAYOUT.billboardOffsetY + rise, 0)
	billboard.MaxDistance = LAYOUT.billboardMaxDistance
	billboard.AlwaysOnTop = false
	billboard.LightInfluence = 0 -- the hub is lit at night: a lit label reads black
	billboard.Parent = part
	local label = Instance.new("TextLabel")
	label.BackgroundColor3 = Theme.colors.panel
	label.BackgroundTransparency = LAYOUT.billboardAlpha
	Style.corner(label)
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Theme.fonts.title
	label.AutoLocalize = false -- rates and costs
	label.TextScaled = true -- stud-sized label: text shrinks with distance like the board itself
	label.TextColor3 = Theme.colors.coins
	label.TextStrokeColor3 = Theme.colors.stroke
	label.TextStrokeTransparency = 0
	label.Parent = billboard

	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = "Base plot"
	prompt.MaxActivationDistance = LAYOUT.promptDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = part

	plots[slot] = { part = part, label = label, prompt = prompt }
	return prompt
end

local function remoteFire(name, ...)
	Remotes.get(name):FireServer(...)
end

local function fill(slot)
	window.heading.Text = ("Base plot %d"):format(slot)
	HubMenu.clear(window.body)
	local list = HubMenu.scroll(window.body, UDim2.fromScale(1, 1))

	if slot > unlocked() then
		local cost = CFG.unlock_cost[slot]
		local canBuy = slot == unlocked() + 1 and (state.Coins or 0) >= cost
		local text = if slot == unlocked() + 1 then ("Unlock: %d Amber"):format(cost) else "Unlock the earlier plots first"
		local button = HubMenu.button(list, text, Theme.colors.buy, 0, LAYOUT.rowPx)
		button.AutoLocalize = false -- shows the Amber cost
		button.Size = UDim2.new(1, 0, 0, LAYOUT.rowPx)
		HubMenu.setEnabled(button, canBuy, Theme.colors.buy)
		button.Activated:Connect(function()
			if canBuy then
				Audio.play("plot_unlock")
				remoteFire("UnlockPlot", slot)
				window.close()
			end
		end)
		return
	end

	local placed = {}
	for _, uid in state.BasePlots or {} do
		placed[uid] = true
	end
	local function row(text, color, uid)
		local button = HubMenu.button(list, text, color, 0, LAYOUT.rowPx)
		button.AutoLocalize = false -- hero names and rates
		button.Size = UDim2.new(1, 0, 0, LAYOUT.rowPx)
		button.Activated:Connect(function()
			Audio.play("plot_place")
			remoteFire("PlaceHero", slot, uid)
			window.close()
		end)
	end
	if ((state.BasePlots or {})[slot] or 0) ~= 0 then
		row("Remove hero", Theme.colors.close, 0)
	end
	for _, owned in state.Heroes or {} do
		if not squadHas(owned.uid) and not placed[owned.uid] then
			local def = Heroes[owned.heroId]
			row(("%s  %s"):format(def and def.name or owned.heroId, rateText(owned.rarity)), Theme.colors.card, owned.uid)
		end
	end
end

local BasePlotsView = {}

function BasePlotsView.start(_state)
	state = ClientState.get()
	local folder = Instance.new("Folder")
	folder.Name = LAYOUT.folder
	folder.Parent = Workspace
	window = HubMenu.window("Base plot")
	window.heading.AutoLocalize = false -- "Base plot N"
	for slot = 1, CFG.slots do
		buildPlot(folder, slot).Triggered:Connect(function()
			fill(slot)
			window.open()
		end)
	end
	refresh()
	ClientState.Changed:Connect(function(_, patch)
		state = ClientState.get()
		if patch.BasePlots or patch.BasePlotsUnlocked or patch.Heroes or patch.Squad then
			refresh()
		end
	end)
end

return BasePlotsView
