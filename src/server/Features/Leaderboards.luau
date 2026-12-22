-- Hub leaderboards: Deepest Depth and Top Rebirths (GDD 01, 19).
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Economy"))

local Server = script.Parent.Parent
local PlayerData = require(Server:WaitForChild("Data"):WaitForChild("PlayerData"))
local Lane = require(Server:WaitForChild("Lane"))

local BOARD = Economy.leaderboards
local CANVAS = Vector2.new(BOARD.canvas_px[1], BOARD.canvas_px[2])

local BOARDS = {
	{ field = "BestDepth", store = "BestDepth", title = "Deepest Depth", suffix = " m", centerX = BOARD.depth_center_x },
	{ field = "Rebirths", store = "Rebirths", title = "Top Rebirths", suffix = "", centerX = BOARD.rebirths_center_x },
}

local Leaderboards = {}

local written = {} -- [player] = { [field] = last value saved }
local datas = {} -- [player] = profile.Data, still readable after PlayerData.stop
local names = {}

function Leaderboards.userIdFromKey(key)
	return tonumber(string.match(key, "^u_(%d+)$"))
end

function Leaderboards.formatRows(rows, suffix)
	local lines = {}
	for rank, row in rows do
		lines[rank] = ("%d. %s  %d%s"):format(rank, row.name, row.value, suffix)
	end
	return if #lines > 0 then table.concat(lines, "\n") else "No records yet"
end

local function save(player)
	local profile = PlayerData.get(player)
	local data = if profile then profile.Data else datas[player]
	if not data then
		return
	end
	datas[player] = data
	local last = written[player] or {}
	written[player] = last
	for _, board in BOARDS do
		local value = math.floor(data[board.field] or 0)
		local previous = last[board.field]
		if board.ordered and value > 0 and value ~= previous then
			last[board.field] = value
			-- max: a Rebirth resets BestDepth, which must not lower the record.
			local ok, err = pcall(board.ordered.UpdateAsync, board.ordered, "u_" .. player.UserId, function(old)
				return math.max(old or 0, value)
			end)
			if not ok then
				last[board.field] = previous
				warn(("[leaderboards] save %s failed: %s"):format(board.field, tostring(err)))
			end
		end
	end
end

local function nameOf(userId)
	if not names[userId] then
		local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, userId)
		if not ok then
			return "Player " .. userId
		end
		names[userId] = name
	end
	return names[userId]
end

local function refresh(board)
	if not board.ordered then
		return
	end
	local ok, page = pcall(function()
		return board.ordered:GetSortedAsync(false, BOARD.rows):GetCurrentPage()
	end)
	if not ok then
		warn(("[leaderboards] read %s failed: %s"):format(board.field, tostring(page)))
		return
	end
	local rows = {}
	for _, entry in page do
		local userId = Leaderboards.userIdFromKey(entry.key)
		if userId then
			table.insert(rows, { name = nameOf(userId), value = entry.value })
		end
	end
	board.label.Text = Leaderboards.formatRows(rows, board.suffix)
end

local function makeLabel(parent, y, height, textPx, text)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromOffset(0, y)
	label.Size = UDim2.new(1, 0, 0, height)
	label.Font = Enum.Font.BuilderSansBold
	label.TextSize = textPx
	label.TextColor3 = Color3.fromHex(BOARD.text_hex)
	label.TextYAlignment = Enum.TextYAlignment.Top
	label.Text = text
	label.Parent = parent
	return label
end

local function build(board)
	local part = Instance.new("Part")
	part.Name = "Leaderboard_" .. board.field
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Color = Color3.fromHex(BOARD.panel_hex)
	part.Size = Vector3.new(BOARD.width_studs, BOARD.height_studs, BOARD.depth_studs)
	part.Position = Vector3.new(board.centerX, BOARD.center_y, BOARD.z)

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back -- +z, toward the side camera
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = CANVAS
	gui.Parent = part

	makeLabel(gui, 0, BOARD.title_px, BOARD.title_text_px, board.title)
	local rowsY = BOARD.title_px + BOARD.title_gap_px
	board.label = makeLabel(gui, rowsY, CANVAS.Y - rowsY, BOARD.text_px, "Loading...")
	part.Parent = workspace
end

function Leaderboards.selfTest()
	assert(Leaderboards.userIdFromKey("u_123") == 123, "Leaderboards.selfTest: key")
	assert(Leaderboards.userIdFromKey("123") == nil, "Leaderboards.selfTest: bad key")
	assert(Leaderboards.formatRows({ { name = "A", value = 5 } }, " m") == "1. A  5 m", "Leaderboards.selfTest: row")
	assert(Leaderboards.formatRows({}, "") == "No records yet", "Leaderboards.selfTest: empty")
end

function Leaderboards.start()
	for _, board in BOARDS do
		build(board)
		-- Throws in an unpublished place; the board then stays on "Loading...".
		local ok, store = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, board.store)
		board.ordered = if ok then store else nil
	end

	Lane.onHubReturn:Connect(save)
	PlayerData.onLoaded:Connect(function(player)
		local profile = PlayerData.get(player)
		if profile then
			datas[player] = profile.Data
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		-- Deferred so Lane.removePlayer has written the final BestDepth first.
		task.defer(function()
			save(player)
			written[player] = nil
			datas[player] = nil
		end)
	end)

	task.spawn(function()
		while true do
			-- shortcut: GDD 19 says write on hub bank only; this also saves on a timer and on leave,
			-- because Rebirths raise no hub return. Unchanged values are not rewritten.
			for _, player in Players:GetPlayers() do
				save(player)
			end
			for _, board in BOARDS do
				refresh(board)
			end
			task.wait(BOARD.refresh_s)
		end
	end)
end

return Leaderboards
