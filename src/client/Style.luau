-- UI building helpers: jungle palette (GDD 06, 12) on canopy-dark panels with a carved wood rim, amber for coins.
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent:WaitForChild("Theme"))

local Style = {}

Style.colors = {
	panel = Color3.fromHex("#16291D"), -- deep canopy
	card = Color3.fromHex("#213A29"),
	track = Color3.fromHex("#0C1710"),
	rim = Color3.fromHex("#8B5A2B"), -- hub wood
	stroke = Color3.fromHex("#08100B"),
	text = Color3.fromHex("#F7F4E6"),
	mutedText = Color3.fromHex("#B9C9B4"),
	coins = Color3.fromHex("#FFC83D"),
	primary = Color3.fromHex("#2E7D3A"), -- leaf
	secondary = Color3.fromHex("#6B4423"), -- bark
	danger = Color3.fromHex("#B23A28"),
	disabled = Color3.fromHex("#3A463D"),
	sporeSafe = Color3.fromHex("#3FA34D"),
	sporeWarn = Color3.fromHex("#E8930C"),
	sporeDanger = Color3.fromHex("#E0402F"),
}

Style.space = { xs = 4, s = 8, m = 12, l = 16 }
Style.radius = { panel = 16, control = 10 }

local PRESS_SCALE = 0.94
local PRESS_INFO = TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local HALF_SPORE = 0.5 -- where the bar is fully the warning colour

function Style.corner(object, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius or Style.radius.control)
	corner.Parent = object
	return corner
end

function Style.stroke(object, color, thickness)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color or Style.colors.stroke
	stroke.Thickness = thickness or Theme.sizes.strokePx
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = object
	return stroke
end

function Style.pad(object, px)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, px)
	pad.PaddingRight = UDim.new(0, px)
	pad.PaddingTop = UDim.new(0, px)
	pad.PaddingBottom = UDim.new(0, px)
	pad.Parent = object
	return pad
end

-- A window or bar. Pass padding = nil for panels that place children by offset.
function Style.panel(frame, padding)
	frame.BackgroundColor3 = Style.colors.panel
	frame.BackgroundTransparency = Theme.sizes.panelTransparency
	frame.BorderSizePixel = 0
	Style.corner(frame, Style.radius.panel)
	Style.stroke(frame, Style.colors.rim)
	if padding then
		Style.pad(frame, padding)
	end
end

function Style.card(object, padding)
	object.BackgroundColor3 = Style.colors.card
	object.BorderSizePixel = 0
	Style.corner(object)
	if padding then
		Style.pad(object, padding)
	end
end

-- kind: "title" | "body" | "muted" | "coins"
function Style.text(label, kind)
	local title = kind == "title"
	label.Font = if title then Theme.fonts.title else Theme.fonts.body
	label.TextSize = if title then Theme.sizes.titleTextPx else Theme.sizes.bodyTextPx
	label.TextColor3 = if kind == "muted"
		then Style.colors.mutedText
		elseif kind == "coins" then Style.colors.coins
		else Style.colors.text
end

-- color is the variant: colors.primary, colors.secondary or colors.danger.
function Style.setEnabled(button, enabled, color)
	button.Active = enabled
	button.AutoButtonColor = enabled
	button.BackgroundColor3 = if enabled then color else Style.colors.disabled
	button.TextColor3 = if enabled then Style.colors.text else Style.colors.mutedText
end

local function isPress(input)
	return input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1
end

function Style.button(button, color)
	button.BackgroundColor3 = color
	button.BorderSizePixel = 0
	button.Font = Theme.fonts.title
	button.TextSize = Theme.sizes.bodyTextPx
	button.TextColor3 = Style.colors.text
	Style.corner(button)
	Style.stroke(button)

	local scale = Instance.new("UIScale")
	scale.Parent = button
	local down = TweenService:Create(scale, PRESS_INFO, { Scale = PRESS_SCALE })
	local up = TweenService:Create(scale, PRESS_INFO, { Scale = 1 })
	button.InputBegan:Connect(function(input)
		if button.Active and isPress(input) then
			down:Play()
		end
	end)
	button.InputEnded:Connect(function(input)
		if isPress(input) or input.UserInputType == Enum.UserInputType.MouseMovement then
			up:Play()
		end
	end)
end

-- Green when full, sliding to amber at half and to red at redFrac.
function Style.sporeColor(frac, redFrac)
	local c = Style.colors
	if frac < redFrac then
		return c.sporeDanger
	elseif frac < HALF_SPORE then
		return c.sporeDanger:Lerp(c.sporeWarn, (frac - redFrac) / (HALF_SPORE - redFrac))
	end
	return c.sporeWarn:Lerp(c.sporeSafe, math.min(1, (frac - HALF_SPORE) / (1 - HALF_SPORE)))
end

function Style.selfTest()
	local c = Style.colors
	assert(Style.sporeColor(1, 0.3):ToHex() == c.sporeSafe:ToHex(), "Style.selfTest: full Spore is green")
	assert(Style.sporeColor(0.5, 0.3):ToHex() == c.sporeWarn:ToHex(), "Style.selfTest: half Spore is amber")
	assert(Style.sporeColor(0.1, 0.3):ToHex() == c.sporeDanger:ToHex(), "Style.selfTest: low Spore is red")
end

return Style
