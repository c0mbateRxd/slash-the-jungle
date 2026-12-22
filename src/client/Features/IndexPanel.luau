-- Hero collection grid: silhouettes until owned, shiny and star badges, red dot for unseen heroes (GDD 06).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Heroes = require(Shared:WaitForChild("Config"):WaitForChild("Heroes"))
local Strings = require(Shared:WaitForChild("Config"):WaitForChild("Strings"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local Client = script.Parent.Parent
local ClientState = require(Client:WaitForChild("ClientState"))
local Theme = require(Client:WaitForChild("Theme"))
local HubMenu = require(script.Parent:WaitForChild("HubMenu"))

local LAYOUT = {
	cellWidthPx = 112,
	cellHeightPx = 140,
	headPx = 28,
	bodyWidthPx = 44,
	bodyHeightPx = 24,
}
local SEEN_BATCH = Economy.limits.mark_seen_max
local SEEN_GAP_S = 2 / Economy.limits.mark_seen_per_s -- half the allowed rate, so jitter never trips it

local IndexPanel = {}

local window

-- heroId -> { shiny, stars } over every owned copy.
local function owned(state)
	local result = {}
	for _, entry in state.Heroes or {} do
		if Heroes[entry.heroId] then
			local info = result[entry.heroId] or { shiny = false, stars = 0 }
			info.shiny = info.shiny or entry.shiny == true
			info.stars = math.max(info.stars, entry.stars or 0)
			result[entry.heroId] = info
		end
	end
	return result
end

local function unseen(state)
	local seen = state.SeenHeroes or {}
	local ids = {}
	for id in owned(state) do
		if not seen[id] then
			table.insert(ids, id)
		end
	end
	return ids
end

local function markSeen()
	local ids = unseen(ClientState.get())
	task.spawn(function()
		for first = 1, #ids, SEEN_BATCH do
			Remotes.get("MarkHeroSeen"):FireServer(table.move(ids, first, math.min(#ids, first + SEEN_BATCH - 1), 1, {}))
			task.wait(SEEN_GAP_S)
		end
	end)
end

local function block(parent, y, width, height, color, round)
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0)
	frame.Position = UDim2.new(0.5, 0, 0, y)
	frame.Size = UDim2.fromOffset(width, height)
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	frame.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(round, 0)
	corner.Parent = frame
	return frame
end

local function text(parent, value, y, lines, color)
	local label = HubMenu.label(parent, value, color)
	label.AutomaticSize = Enum.AutomaticSize.None
	label.Position = UDim2.fromOffset(0, y)
	label.Size = UDim2.new(1, 0, 0, lines * Theme.sizes.titleTextPx)
	label.TextXAlignment = Enum.TextXAlignment.Center
end

local function addCard(grid, hero, info, order)
	local card = Instance.new("Frame")
	card.BackgroundColor3 = Theme.colors.card
	card.LayoutOrder = order
	card.Parent = grid
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, Theme.sizes.panelCornerPx)
	corner.Parent = card
	local rarityColor = Theme.colors.rarity[Economy.odds[hero.rarity][1]] or Theme.colors.text
	local stroke = Instance.new("UIStroke")
	stroke.Color = rarityColor
	stroke.Thickness = Theme.sizes.strokePx
	stroke.Parent = card

	local skin = if info then Color3.fromHex(hero.palette.skin) else Theme.colors.track
	local shirt = if info then Color3.fromHex(hero.palette.primary) else Theme.colors.track
	block(card, Theme.sizes.paddingPx, LAYOUT.headPx, LAYOUT.headPx, skin, 0.5)
	block(card, Theme.sizes.paddingPx + LAYOUT.headPx, LAYOUT.bodyWidthPx, LAYOUT.bodyHeightPx, shirt, 0.2)

	local y = Theme.sizes.paddingPx + LAYOUT.headPx + LAYOUT.bodyHeightPx
	text(card, if info then hero.name else "???", y, 2, Theme.colors.text)
	y += 2 * Theme.sizes.titleTextPx
	text(card, Strings.rarities[hero.rarity], y, 1, rarityColor)
	if info then
		local badges = {}
		if info.shiny then
			table.insert(badges, Strings.shiny)
		end
		if info.stars > 0 then
			table.insert(badges, "★" .. info.stars)
		end
		text(card, table.concat(badges, " "), y + Theme.sizes.titleTextPx, 1, Theme.colors.coins)
	end
end

local function render()
	if not window.isOpen() then
		return
	end
	HubMenu.clear(window.body)
	local have = owned(ClientState.get())

	local grid = HubMenu.scroll(window.body, UDim2.fromScale(1, 1))
	grid.UIListLayout:Destroy()
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromOffset(LAYOUT.cellWidthPx, LAYOUT.cellHeightPx)
	layout.CellPadding = UDim2.fromOffset(Theme.sizes.gapPx, Theme.sizes.gapPx)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid

	local ids, count, total = {}, 0, 0
	for id in Heroes do
		table.insert(ids, id)
		total += 1
		count += if have[id] then 1 else 0
	end
	table.sort(ids, function(a, b)
		if Heroes[a].rarity ~= Heroes[b].rarity then
			return Heroes[a].rarity < Heroes[b].rarity
		end
		return a < b
	end)
	for order, id in ids do
		addCard(grid, Heroes[id], have[id], order)
	end
	window.heading.Text = ("Index %d/%d"):format(count, total)
end

local function refreshDot()
	HubMenu.setDot("Index", #unseen(ClientState.get()) > 0)
end

function IndexPanel.start(_state)
	window = HubMenu.window("Index")
	HubMenu.register("Index", "Index", function()
		window.open()
		render()
		markSeen()
	end)
	ClientState.Changed:Connect(function(_, patch)
		if patch.Heroes ~= nil then
			render()
		end
		if patch.Heroes ~= nil or patch.SeenHeroes ~= nil then
			refreshDot()
		end
	end)
	refreshDot()
end

return IndexPanel
