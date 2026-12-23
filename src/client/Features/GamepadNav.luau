-- Controller navigation, central for every panel: makes buttons selectable, moves focus into a panel when it
-- opens, ButtonB closes the topmost one. Event driven (DescendantAdded + Visible signals), no per-frame work.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Economy = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Economy"))

local GamepadNav = {}

-- Read by panels that want to follow the system accessibility settings; this module restyles nothing.
GamepadNav.scale = { text = 1, transparency = 0 }

local stack = {} -- visible panels, topmost last
local watched = {} -- Frame -> true, so each Frame gets one Visible connection

local function active()
	return UserInputService.GamepadEnabled or UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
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

local function shown(frame)
	local layer = frame:FindFirstAncestorWhichIsA("LayerCollector")
	return frame.Visible and layer ~= nil and layer.Enabled
end

local function firstButton(frame)
	for _, d in frame:GetDescendants() do
		if d:IsA("GuiButton") and d.Visible and d.Name ~= "Close" then
			return d
		end
	end
	return frame:FindFirstChild("Close", true)
end

local function focusTop()
	local top = stack[#stack]
	GuiService.SelectedObject = top and firstButton(top) or nil
end

local function onVisible(frame)
	local at = table.find(stack, frame)
	if shown(frame) and isPanel(frame) then
		frame.SelectionGroup = true
		if not at then
			table.insert(stack, frame)
		end
		task.defer(focusTop) -- let the layout and sibling Visible changes settle
	elseif at then
		table.remove(stack, at)
		task.defer(focusTop)
	end
end

local function track(inst)
	if inst:IsA("GuiButton") or inst:IsA("TextBox") then
		inst.Selectable = true
	elseif inst:IsA("Frame") and not watched[inst] then
		watched[inst] = true
		inst:GetPropertyChangedSignal("Visible"):Connect(function()
			if active() then
				onVisible(inst)
			end
		end)
		inst.Destroying:Connect(function()
			watched[inst] = nil
			local at = table.find(stack, inst)
			if at then
				table.remove(stack, at)
			end
		end)
	end
end

local function updateScale()
	GamepadNav.scale.text = Economy.text_scale[GuiService.PreferredTextSize.Name] or 1
	GamepadNav.scale.transparency = GuiService.PreferredTransparency
end

function GamepadNav.start()
	updateScale()
	GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(updateScale)
	GuiService:GetPropertyChangedSignal("PreferredTransparency"):Connect(updateScale)

	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	playerGui.DescendantAdded:Connect(track)
	for _, d in playerGui:GetDescendants() do
		track(d)
	end

	UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode ~= Enum.KeyCode.ButtonB then
			return
		end
		local top = table.remove(stack)
		if not top then
			return
		end
		-- shortcut: a script cannot fire a button's Activated, so hide the panel; a panel whose Close
		-- button also resets state must watch its own Visible. Upgrade if a panel needs the real handler.
		top.Visible = false
		focusTop()
	end)
end

return GamepadNav
