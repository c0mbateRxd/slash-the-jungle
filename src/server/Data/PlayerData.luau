-- Player session lifecycle, PolicyService check, pass sync, State batching, and receipt save wait (GDD 09).
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Economy = require(Config:WaitForChild("Economy"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local Server = script.Parent.Parent
local Telemetry = require(Server:WaitForChild("Telemetry"))
local DataSchema = require(script.Parent:WaitForChild("DataSchema"))
local ProfileStore = require(script.Parent:WaitForChild("ProfileStore"))

local STORE_NAME = "PlayerData"
local Store = ProfileStore.New(STORE_NAME, DataSchema.TEMPLATE)

local onLoadedEvent = Instance.new("BindableEvent")

local profiles = {}
local restricted = {}
local restrictedOverride = {} -- [player] = bool; QA panel only, never saved
local sessionIds = {}
local stateBuffers = {}
local inFlightSaves = {}
local saveQueued = {}

local PlayerData = {}
PlayerData.onLoaded = onLoadedEvent.Event

ProfileStore.OnError:Connect(function(msg, storeName, key)
	warn(("[ProfileStore] store=%s key=%s err=%s"):format(tostring(storeName), tostring(key), tostring(msg)))
end)

local function warnFailure(player, reason)
	warn(
		("[playerdata] session=%s job=%s place=%d reason=%s"):format(
			tostring(sessionIds[player]),
			game.JobId,
			game.PlaceVersion,
			reason
		)
	)
end

local function clearPlayerState(player)
	profiles[player] = nil
	restricted[player] = nil
	restrictedOverride[player] = nil
	sessionIds[player] = nil
	stateBuffers[player] = nil
	inFlightSaves[player] = nil
	saveQueued[player] = nil
end

-- Flush buffered State patches at most every 1 / state_hz (0.1 s).
task.spawn(function()
	local interval = 1 / Economy.limits.state_hz
	while true do
		task.wait(interval)
		local stateRemote = Remotes.get("State")
		for player, patch in stateBuffers do
			if next(patch) ~= nil then
				stateBuffers[player] = {}
				if player.Parent == Players then
					stateRemote:FireClient(player, patch)
				end
			end
		end
	end
end)

-- Public player attributes read by client chat tags.
local function setTags(player, data)
	player:SetAttribute("IsVip", data.Passes.vip == true)
	player:SetAttribute("Rebirths", data.Rebirths)
end

-- Defensively reads Config/Products.luau (which may not exist in M1) and checks all 6 passes in parallel.
local function checkGamePasses(player, profile)
	local productsMod = Config:FindFirstChild("Products")
	if not productsMod then
		return
	end
	local okMod, products = pcall(require, productsMod)
	if not okMod or type(products) ~= "table" or type(products.passes) ~= "table" then
		return
	end

	for passKey in DataSchema.TEMPLATE.Passes do
		local entry = products.passes[passKey]
		local passId = if type(entry) == "table" then entry.id else entry
		if type(passId) == "number" and passId > 0 then
			task.spawn(function()
				local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, passId)
				if not profile:IsActive() or profiles[player] ~= profile then
					return
				end
				if not ok then
					warnFailure(player, ("UserOwnsGamePassAsync(%s) failed: %s"):format(passKey, tostring(owns)))
					Telemetry.log(player, "api_fail", 1, { service = "gamepass" })
					return
				end
				local owned = owns == true
				if profile.Data.Passes[passKey] ~= owned then
					profile.Data.Passes[passKey] = owned
					PlayerData.pushState(player, { Passes = profile.Data.Passes })
				end
			end)
		end
	end
end

function PlayerData.start(player)
	local sessionId = HttpService:GenerateGUID(false)
	sessionIds[player] = sessionId
	Telemetry.setSessionId(player, sessionId)

	local key = "u_" .. tostring(player.UserId)
	-- Studio-only fresh save for playthrough tests: ServerStorage attribute StudioProfileSuffix picks a separate key,
	-- so the real save is never touched. Published servers ignore it.
	local suffix = if RunService:IsStudio() then ServerStorage:GetAttribute("StudioProfileSuffix") else nil
	if type(suffix) == "string" and suffix ~= "" then
		key ..= "_" .. suffix
	end
	local profile = Store:StartSessionAsync(key, {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})

	if not profile then
		if player.Parent == Players then
			Telemetry.log(player, "profile_lock_fail", 1)
			warnFailure(player, "profile_lock_fail")
			task.spawn(error, ("profile_lock_fail user=%d job=%s"):format(player.UserId, game.JobId))
			player:Kick("Could not load data, please rejoin")
		end
		clearPlayerState(player)
		return nil
	end

	if player.Parent ~= Players then
		profile:EndSession()
		clearPlayerState(player)
		return nil
	end

	profile:AddUserId(player.UserId)

	local version = profile.Data.SchemaVersion
	if type(version) == "number" and version > DataSchema.SCHEMA_VERSION then
		Telemetry.log(player, "schema_mismatch_kick", 1)
		warnFailure(player, ("schema_mismatch_kick version=%d"):format(version))
		task.spawn(error, ("schema_mismatch_kick version=%d user=%d"):format(version, player.UserId))
		profile:EndSession()
		clearPlayerState(player)
		player:Kick("Update available, rejoin")
		return nil
	end

	if type(version) == "number" and version < DataSchema.SCHEMA_VERSION then
		for step = version, DataSchema.SCHEMA_VERSION - 1 do
			local migrate = DataSchema.MIGRATIONS[step]
			if migrate then
				migrate(profile.Data)
			end
		end
	end

	profile.Data.SchemaVersion = DataSchema.SCHEMA_VERSION
	profile:Reconcile()

	if profile.Data.FirstJoinUtc == 0 then
		profile.Data.FirstJoinUtc = math.floor(workspace:GetServerTimeNow())
	end

	profile.OnSessionEnd:Connect(function()
		clearPlayerState(player)
		-- While the server closes, ProfileStore releases every profile; a kick would cut the soft-shutdown teleport short.
		if player.Parent == Players and not ProfileStore.IsClosing then
			player:Kick("Session ended, please rejoin")
		end
	end)

	inFlightSaves[player] = false
	profile.OnSave:Connect(function()
		inFlightSaves[player] = true
	end)
	profile.OnAfterSave:Connect(function()
		inFlightSaves[player] = false
	end)

	-- Fail closed on PolicyService errors so restricted markets never see paid random items.
	local policyOk, policyInfo = pcall(function()
		return PolicyService:GetPolicyInfoForPlayerAsync(player)
	end)
	local isRestricted = true
	if policyOk and type(policyInfo) == "table" then
		isRestricted = policyInfo.ArePaidRandomItemsRestricted == true
	else
		warnFailure(player, "PolicyService failed: " .. tostring(policyInfo))
		Telemetry.log(player, "api_fail", 1, { service = "policy" })
		task.spawn(error, ("PolicyService failed user=%d err=%s"):format(player.UserId, tostring(policyInfo)))
	end

	if player.Parent ~= Players or not profile:IsActive() then
		if profile:IsActive() then
			profile:EndSession()
		elseif player.Parent == Players then
			-- The session ended while loading: never leave a player in a game that cannot save.
			warnFailure(player, "profile_inactive_after_load")
			player:Kick("Could not load data, please rejoin")
		end
		clearPlayerState(player)
		return nil
	end

	profiles[player] = profile
	restricted[player] = isRestricted
	stateBuffers[player] = {}
	setTags(player, profile.Data)

	onLoadedEvent:Fire(player)
	return profile
end

function PlayerData.get(player)
	return profiles[player]
end

function PlayerData.isRestricted(player)
	if restrictedOverride[player] ~= nil then
		return restrictedOverride[player]
	end
	if restricted[player] == nil then
		return true
	end
	return restricted[player]
end

-- QA panel: force restricted simulation on or off for this session (nil clears it).
function PlayerData.setRestrictedOverride(player, value)
	restrictedOverride[player] = value
	PlayerData.pushState(player, { restricted = PlayerData.isRestricted(player) })
end

function PlayerData.sendInitState(player, snapshot)
	local profile = profiles[player]
	if not profile then
		return
	end

	local payload = {}
	for key, value in profile.Data do
		if key ~= "PurchaseIdCache" then
			payload[key] = value
		end
	end
	payload.restricted = PlayerData.isRestricted(player)

	if type(snapshot) == "table" then
		for key, value in snapshot do
			payload[key] = value
		end
	end

	Remotes.get("InitState"):FireClient(player, payload)
	checkGamePasses(player, profile)
end

function PlayerData.pushState(player, patch)
	if type(patch) ~= "table" or profiles[player] == nil then
		return
	end

	if patch.Passes ~= nil or patch.Rebirths ~= nil then
		setTags(player, profiles[player].Data) -- every pass grant and rebirth pushes one of these
	end

	local immediate = nil
	local buffer = stateBuffers[player]
	if not buffer then
		buffer = {}
		stateBuffers[player] = buffer
	end

	for key, value in patch do
		if key == "recall" or key == "outOfSpore" then
			if not immediate then
				immediate = {}
			end
			immediate[key] = value
		else
			buffer[key] = value
		end
	end

	if immediate then
		Remotes.get("State"):FireClient(player, immediate)
	end
end

local function hasPurchaseIdSaved(profile, purchaseId)
	local saved = profile.LastSavedData
	return saved ~= nil
		and type(saved.PurchaseIdCache) == "table"
		and table.find(saved.PurchaseIdCache, purchaseId) ~= nil
end

function PlayerData.saveAndWait(player, purchaseId)
	local profile = profiles[player]
	if not profile or not profile:IsActive() then
		return false
	end
	if hasPurchaseIdSaved(profile, purchaseId) then
		return true
	end

	if inFlightSaves[player] then
		saveQueued[player] = true
	else
		inFlightSaves[player] = true
		profile:Save()
	end

	local deadline = workspace:GetServerTimeNow() + Economy.receipt_wait_s
	while profile:IsActive() and not hasPurchaseIdSaved(profile, purchaseId) do
		local remaining = deadline - workspace:GetServerTimeNow()
		if remaining <= 0 then
			break
		end

		local done = false
		local thread = coroutine.running()
		local connAfter
		local connEnd

		local function wake()
			if not done then
				done = true
				if connAfter then
					connAfter:Disconnect()
				end
				if connEnd then
					connEnd:Disconnect()
				end
				task.spawn(thread)
			end
		end

		connAfter = profile.OnAfterSave:Connect(wake)
		connEnd = profile.OnSessionEnd:Connect(wake)
		task.delay(remaining, wake)
		coroutine.yield()

		if
			saveQueued[player]
			and not hasPurchaseIdSaved(profile, purchaseId)
			and profile:IsActive()
			and not inFlightSaves[player]
		then
			saveQueued[player] = false
			inFlightSaves[player] = true
			profile:Save()
		end
	end

	return hasPurchaseIdSaved(profile, purchaseId)
end

function PlayerData.stop(player)
	local profile = profiles[player]
	clearPlayerState(player)
	if profile and profile:IsActive() then
		profile:EndSession()
	end
end

return PlayerData
