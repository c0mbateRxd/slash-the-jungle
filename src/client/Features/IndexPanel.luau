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
local Style = require(Client:WaitForChild("Style"))
local HeroRig = require(Client:WaitForChild("HeroRig"))
local HubMenu = require(script.Parent:WaitForChild("HubMenu"))

local LAYOUT = {
	cellWidthPx = 136,
	cellHeightPx = 232,
	viewHeightPx = 104,
	nameLines = 2,
	ultimateLines = 2,
	silhouette = "#0C1710", -- unowned heroes: same model, one flat colour
	modelWaitS = 5, -- how long to wait for the server-built HeroModels before the part rig takes over
}
-- Camera for hero previews: 3/4 view from the front (-Z), a little above, framing the whole body.
local VIEW = { yawDeg = 35, pitchRatio = 0.15, distanceRatio = 0.95 }
local SEEN_BATCH = Economy.limits.mark_seen_max
local SEEN_GAP_S = 2 / Economy.limits.mark_seen_per_s -- half the allowed rate, so jitter never trips it

local IndexPanel = {}

local window
local cardViews -- set after IndexPanel.newViews is defined

-- heroId -> { shiny, stars, uids } over every owned copy.
local function owned(state)
	local result = {}
	for _, entry in state.Heroes or {} do
		if Heroes[entry.heroId] then
			local info = result[entry.heroId] or { shiny = false, stars = 0, uids = {} }
			info.shiny = info.shiny or entry.shiny == true
			info.stars = math.max(info.stars, entry.stars or 0)
			table.insert(info.uids, entry.uid)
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

-- Joints only resolve inside Workspace, so write each part's world CFrame by hand.
-- Accessory welds are Part0 = handle, Part1 = body part: the handle is the child there.
local function place(model)
	local links = {} -- [child part] = { parent, offset from parent }
	for _, joint in model:GetDescendants() do
		if joint:IsA("JointInstance") then
			if joint:IsA("Weld") and joint.Part0.Parent:IsA("Accessory") then
				links[joint.Part0] = { joint.Part1, joint.C1 * joint.C0:Inverse() }
			else
				links[joint.Part1] = { joint.Part0, joint.C0 * joint.C1:Inverse() }
			end
		end
	end
	local worlds = { [model.PrimaryPart] = model.PrimaryPart.CFrame }
	local function world(part)
		if not worlds[part] then
			local link = links[part]
			worlds[part] = world(link[1]) * link[2]
		end
		return worlds[part]
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CFrame = world(part)
			part.Anchored = true
		end
	end
end

-- The server-built hero model (HeroMorph's avatar); the part rig only when it never arrives.
local modelsMissing = false
local function heroModel(heroId)
	local models = not modelsMissing and ReplicatedStorage:WaitForChild("HeroModels", LAYOUT.modelWaitS)
	local template = models and models:WaitForChild(heroId, LAYOUT.modelWaitS)
	if template then
		return template:Clone()
	end
	modelsMissing = true
	local rig = HeroRig.build(heroId)
	return rig.model, rig
end

-- All parts one flat colour, no clothing, face or textures.
local function silhouetteOf(model)
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.Color = Color3.fromHex(LAYOUT.silhouette)
			item.Material = Enum.Material.SmoothPlastic
			if item:IsA("MeshPart") then
				item.TextureID = ""
			end
		elseif item:IsA("SpecialMesh") then
			item.TextureId = ""
		elseif item:IsA("Clothing") or item:IsA("ShirtGraphic") or item:IsA("BodyColors") or item:IsA("Decal") or item:IsA("SurfaceAppearance") then
			item:Destroy()
		end
	end
end

local function buildView(heroId, silhouette)
	local model, rig = heroModel(heroId)
	if silhouette then
		silhouetteOf(model)
		if rig then
			rig.shadow.Transparency = 1
			rig.rim.Transparency = 1
		end
	end
	place(model)

	local view = Instance.new("ViewportFrame")
	view.BackgroundTransparency = 1
	view.Size = UDim2.fromScale(1, 1)
	model.Parent = view
	local center, size = model:GetBoundingBox()
	local yaw = math.rad(VIEW.yawDeg)
	local direction = Vector3.new(math.sin(yaw), VIEW.pitchRatio, -math.cos(yaw)).Unit
	local camera = Instance.new("Camera")
	camera.CFrame = CFrame.lookAt(center.Position + direction * size.Y * VIEW.distanceRatio, center.Position)
	camera.Parent = view
	view.CurrentCamera = camera
	return view
end

-- Each panel owns one views set; rigs are built once per hero and re-parented on every rebuild.
function IndexPanel.newViews()
	return { pool = {}, used = {} }
end
cardViews = IndexPanel.newViews()

-- Call before clearing the panel body, so the cached views are not destroyed with it.
function IndexPanel.releaseViews(views)
	for _, list in views.pool do
		for _, view in list do
			view.Parent = nil
		end
	end
	table.clear(views.used)
end

-- A ViewportFrame (transparent, fills `parent`) showing one HeroRig posed toward its own Camera.
function IndexPanel.heroView(parent, heroId, silhouette, views)
	local key = if silhouette then heroId .. "#" else heroId
	local list = views.pool[key] or {}
	views.pool[key] = list
	local n = (views.used[key] or 0) + 1
	views.used[key] = n
	local view = list[n]
	if not view then
		view = buildView(heroId, silhouette)
		list[n] = view
	end
	view.Parent = parent
	return view
end

local function text(parent, value, y, lines, color)
	local label = HubMenu.label(parent, value, color)
	label.AutomaticSize = Enum.AutomaticSize.None
	label.Position = UDim2.fromOffset(0, y)
	label.Size = UDim2.new(1, 0, 0, lines * Theme.sizes.titleTextPx)
	label.TextXAlignment = Enum.TextXAlignment.Center
	return label
end

local function addCard(grid, heroId, info, order)
	local hero = Heroes[heroId]
	local card = Instance.new("Frame")
	card.LayoutOrder = order
	card.Parent = grid
	local rarityColor = Theme.colors.rarity[Economy.odds[hero.rarity][1]] or Style.colors.text
	Style.card(card, nil, rarityColor)

	local pad = Theme.sizes.paddingPx
	local view = IndexPanel.heroView(card, heroId, info == nil, cardViews)
	view.Position = UDim2.fromOffset(0, pad)
	view.Size = UDim2.new(1, 0, 0, LAYOUT.viewHeightPx)

	local y = pad + LAYOUT.viewHeightPx
	text(card, if info then hero.name else "???", y, LAYOUT.nameLines, Style.colors.text).AutoLocalize = false -- hero name
	y += LAYOUT.nameLines * Theme.sizes.titleTextPx
	if info then
		text(card, Strings.ultimates[heroId] or "Ultimate", y, LAYOUT.ultimateLines, Style.colors.mutedText)
	end
	y += LAYOUT.ultimateLines * Theme.sizes.titleTextPx
	text(card, Strings.rarities[hero.rarity], y, 1, rarityColor)
	if info then
		local badges = {}
		if info.shiny then
			table.insert(badges, Strings.shiny)
		end
		if info.stars >= Economy.awaken_max then
			table.insert(badges, Strings.index.maxStar:format(info.stars))
		elseif info.stars > 0 then
			table.insert(badges, "★" .. info.stars)
		end
		text(card, table.concat(badges, " "), y + Theme.sizes.titleTextPx, 1, Style.colors.coins).AutoLocalize = false -- star counts

		-- Lock covers every copy of the hero (a Shiny and a plain one are different entries).
		local locks = ClientState.get().LockedHeroes or {}
		local locked = true
		for _, uid in info.uids do
			locked = locked and locks[tostring(uid)] == true
		end
		local lock = HubMenu.button(
			card,
			if locked then Strings.index.locked else Strings.index.lock,
			if locked then Style.colors.danger else Style.colors.secondary,
			Theme.summon.indexLockWidthPx,
			Theme.sizes.minTouchPx
		)
		lock.AnchorPoint = Vector2.new(1, 0)
		lock.Position = UDim2.new(1, -pad, 0, pad)
		lock.Activated:Connect(function()
			for _, uid in info.uids do
				Remotes.get("LockHero"):FireServer(uid, not locked)
			end
		end)
	end
end

local function render()
	if not window.isOpen() then
		return
	end
	IndexPanel.releaseViews(cardViews)
	HubMenu.clear(window.body)
	local have = owned(ClientState.get())

	-- Milestone luck bars: one third of the width each, filled by unique heroes owned.
	local unique = 0
	for _ in have do
		unique += 1
	end
	local milestones = Economy.summon.index_luck
	local barH = Theme.summon.indexBarHeightPx
	for i, row in milestones do
		local track = Instance.new("Frame")
		track.BackgroundColor3 = Style.colors.track
		track.BorderSizePixel = 0
		track.Position = UDim2.new((i - 1) / #milestones, if i > 1 then Theme.sizes.gapPx else 0, 0, 0)
		track.Size = UDim2.new(1 / #milestones, if i > 1 then -Theme.sizes.gapPx else 0, 0, barH)
		track.Parent = window.body
		local reached = unique >= row[1]
		local fill = Instance.new("Frame")
		fill.BackgroundColor3 = if reached then Style.colors.coins else Style.colors.primary
		fill.BorderSizePixel = 0
		fill.Size = UDim2.fromScale(math.min(1, unique / row[1]), 1)
		fill.Parent = track
		local label = HubMenu.label(track, Strings.index.milestone:format(row[1], math.round(row[2] * 100)), Style.colors.text)
		label.AutoLocalize = false -- counts and luck percent
		label.AutomaticSize = Enum.AutomaticSize.None
		label.Size = UDim2.fromScale(1, 1)
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.TextStrokeTransparency = Theme.ui.textStrokeTransparency
	end

	local gridTop = barH + Theme.sizes.gapPx
	local grid = HubMenu.scroll(window.body, UDim2.new(1, 0, 1, -gridTop), UDim2.fromOffset(0, gridTop))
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
		addCard(grid, id, have[id], order)
	end
	window.heading.Text = ("Index %d/%d"):format(count, total)
end

local function refreshDot()
	HubMenu.setDot("Index", #unseen(ClientState.get()) > 0)
end

function IndexPanel.start(_state)
	window = HubMenu.window("Index")
	window.heading.AutoLocalize = false -- "Index N/M"
	HubMenu.register("Index", "Index", function()
		window.open()
		render()
		markSeen()
	end)
	ClientState.Changed:Connect(function(_, patch)
		if patch.Heroes ~= nil or patch.LockedHeroes ~= nil then
			render()
		end
		if patch.Heroes ~= nil or patch.SeenHeroes ~= nil then
			refreshDot()
		end
	end)
	refreshDot()
end

return IndexPanel
