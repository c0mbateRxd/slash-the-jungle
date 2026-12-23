-- Controller navigation, central for every panel: makes buttons selectable, moves focus into a panel when it
-- opens, ButtonB closes the topmost one. Event driven (DescendantAdded + Visible signals), no per-frame work.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Economy = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Economy"))
local Theme = require(script.Parent.Parent:WaitForChild("Theme"))

local GamepadNav = {}

-- Read by panels that want to follow the system accessibility settings; this module restyles nothing.
GamepadNav.scale = { text = 1, transparency = 0 }
GamepadNav.opener = nil -- set by HubMenu to the menu button just pressed

local stack = {} -- visible panels, topmost last
local watched = {} -- Frame -> true, so each Frame gets one Visible connection
local returnTo = {} -- panel -> button that gets the selection back when it closes

local function active()
	return UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
end

local function isPanel(frame)
	if frame:GetAttribute("Modal") then
		return true
	end
	for _, d in frame:GetDescendants() do
		if d.Name == "Close" and d:IsA("GuiButton") then
			return true
		end
	end
	return false
end

-- Visible all the way up, inside an enabled ScreenGui.
local function shown(object)
	while object and object:IsA("GuiObject") do
		if not object.Visible then
			return false
		end
		object = object.Parent
	end
	local layer = object and (if object:IsA("LayerCollector") then object else object:FindFirstAncestorWhichIsA("LayerCollector"))
	return layer ~= nil and layer.Enabled
end

-- Index of the top-most, then left-most position; nil when the list is empty.
function GamepadNav.firstIndex(positions)
	local best = nil
	for i, p in positions do
		local q = best and positions[best]
		if not q or p.Y < q.Y or (p.Y == q.Y and p.X < q.X) then
			best = i
		end
	end
	return best
end

local function firstButton(frame)
	local buttons, positions = {}, {}
	for _, d in frame:GetDescendants() do
		if d:IsA("GuiButton") and d.Name ~= "Close" and shown(d) then
			table.insert(buttons, d)
			table.insert(positions, d.AbsolutePosition)
		end
	end
	local at = GamepadNav.firstIndex(positions)
	return if at then buttons[at] else frame:FindFirstChild("Close", true)
end

local function focusTop()
	local top = stack[#stack]
	if not (active() and top and shown(top)) then
		return
	end
	local selected = GuiService.SelectedObject
	-- Keep the player's place while it is still on screen.
	if selected and selected:IsDescendantOf(top) and shown(selected) then
		return
	end
	GuiService.SelectedObject = firstButton(top)
end

local function remove(frame)
	local at = table.find(stack, frame)
	if not at then
		return
	end
	table.remove(stack, at)
	local back = returnTo[frame]
	returnTo[frame] = nil
	task.defer(function()
		if stack[1] then
			focusTop()
		elseif active() then
			GuiService.SelectedObject = if back and shown(back) then back else nil
		end
	end)
end

-- The selected button was destroyed or hidden (panels rebuild their lists on state changes).
local function lost(object)
	if object == GuiService.SelectedObject and stack[1] then
		GuiService.SelectedObject = nil -- the SelectedObject watcher refocuses
	end
end

local function onVisible(frame)
	if not (shown(frame) and isPanel(frame)) then
		remove(frame)
		-- A sub-view (Summon details) may have hidden the selected button along with itself.
		local selected = GuiService.SelectedObject
		if selected and selected:IsDescendantOf(frame) and not shown(selected) then
			lost(selected)
		end
		return
	end
	frame.SelectionGroup = true
	-- The D-pad stays inside the panel.
	frame.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
	frame.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
	frame.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
	frame.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
	if not table.find(stack, frame) then
		returnTo[frame] = GamepadNav.opener or GuiService.SelectedObject
		GamepadNav.opener = nil
		table.insert(stack, frame)
	end
	task.defer(focusTop) -- let the layout and sibling Visible changes settle
end

local function track(inst)
	if inst:IsA("GuiButton") or inst:IsA("TextBox") then
		inst.Selectable = true
		inst:GetPropertyChangedSignal("Visible"):Connect(function()
			if not inst.Visible then
				lost(inst)
			end
		end)
	elseif inst:IsA("Frame") and not watched[inst] then
		watched[inst] = true
		inst:GetPropertyChangedSignal("Visible"):Connect(function()
			onVisible(inst) -- tracked on every device, so switching to a pad finds the open panel
		end)
		inst.Destroying:Connect(function()
			watched[inst] = nil
			remove(inst)
		end)
	end
end

local function selectionImage()
	local look = Theme.selection
	local ring = Instance.new("Frame")
	ring.BackgroundTransparency = 1
	ring.Position = UDim2.fromOffset(-look.padPx, -look.padPx)
	ring.Size = UDim2.new(1, 2 * look.padPx, 1, 2 * look.padPx)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, look.cornerPx)
	corner.Parent = ring
	local stroke = Instance.new("UIStroke")
	stroke.Color = look.color
	stroke.Thickness = look.strokePx
	stroke.Parent = ring
	return ring
end

function GamepadNav.selfTest()
	local v = Vector2.new
	assert(GamepadNav.firstIndex({}) == nil, "GamepadNav: no buttons")
	assert(GamepadNav.firstIndex({ v(0, 50), v(90, 10), v(20, 10) }) == 3, "GamepadNav: top row, then left")
end

local function updateScale()
	GamepadNav.scale.text = Economy.text_scale[GuiService.PreferredTextSize.Name] or 1
	GamepadNav.scale.transparency = GuiService.PreferredTransparency
end

function GamepadNav.start()
	if RunService:IsStudio() then
		GamepadNav.selfTest()
	end
	updateScale()
	GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(updateScale)
	GuiService:GetPropertyChangedSignal("PreferredTransparency"):Connect(updateScale)

	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	playerGui.SelectionImageObject = selectionImage()
	playerGui.DescendantAdded:Connect(track)
	playerGui.DescendantRemoving:Connect(lost)
	for _, d in playerGui:GetDescendants() do
		track(d)
	end

	GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(function()
		if not GuiService.SelectedObject and stack[1] then
			task.defer(focusTop)
		end
	end)

	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		if active() then
			focusTop()
		else
			GuiService.SelectedObject = nil
		end
	end)

	UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode ~= Enum.KeyCode.ButtonB or not active() then
			return
		end
		local top = stack[#stack]
		if not top then
			GuiService.SelectedObject = nil -- a second B leaves the menu, so the stick moves the hero again
		elseif shown(top) then
			-- shortcut: a script cannot fire a button's Activated, so hide the panel; a panel whose Close
			-- button also resets state must watch its own Visible. Upgrade if a panel needs the real handler.
			top.Visible = false
		end
	end)
end

return GamepadNav
