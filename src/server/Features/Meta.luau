-- Meta progression: daily login, first-bank and playtime Gems, codes, settings, Keep Loot and offers
-- (design item 15, GDD 04/06). Free summon is Summon's half of the Claim remote.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Economy = require(Config:WaitForChild("Economy"))
local Products = require(Config:WaitForChild("Products"))
local OfferRules = require(Shared:WaitForChild("OfferRules"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local RemoteGuard = require(script.Parent.Parent:WaitForChild("Security"):WaitForChild("RemoteGuard"))

local Server = script.Parent.Parent
local PlayerData = require(Server:WaitForChild("Data"):WaitForChild("PlayerData"))
local Lane = require(Server:WaitForChild("Lane"))
local LiveOps = require(Server:WaitForChild("LiveOps"))
local Telemetry = require(Server:WaitForChild("Telemetry"))

local SECONDS_PER_DAY = Economy.seconds_per_day

local VOLUME_KEYS = { musicVol = true, sfxVol = true }
local BOOLEAN_KEYS = { hideOtherHeroes = true, dmgNumbers = true, showAnnounce = true }
local AUTO_KEYS = { lowGfx = true, shake = true }

local Meta = {}

-- [player] = { profile, joinedAt, offers, views, depths, rebirths, activeS, activeBase, rate }
local sessions = {}

local function now()
	return workspace:GetServerTimeNow()
end

local function getSession(player)
	local session = sessions[player]
	return if session and session.profile:IsActive() then session else nil
end

local function allow(session, key, perSecond)
	local t = now()
	if session.rate[key] and t - session.rate[key] < 1 / perSecond then
		return false
	end
	session.rate[key] = t
	return true
end

local function feature(name)
	-- The design puts Summon in the Server folder; task-added systems live in Features.
	local module = script.Parent:FindFirstChild(name) or Server:FindFirstChild(name)
	return if module then require(module) else nil
end

-- Pure: the streak day a claim today would be, or nil when already claimed.
local function nextStreak(streak, lastClaimUtc, nowUtc)
	local today = math.floor(nowUtc / SECONDS_PER_DAY)
	local last = math.floor(lastClaimUtc / SECONDS_PER_DAY)
	if lastClaimUtc > 0 and today <= last then
		return nil
	end
	if lastClaimUtc > 0 and today == last + 1 then
		return streak % Economy.login.streak_days + 1
	end
	return 1
end

local function claimLogin(player, session)
	local profile = session.profile
	local data = profile.Data
	local t = now()
	local day = nextStreak(data.LoginStreak, data.LastLoginClaimUtc, t)
	if not data.FirstBankDone or not day then
		return
	end

	local gems = Economy.login.day_gems
	local heroResult = nil
	local patch = {}
	if day == Economy.login.streak_days then
		if data.LoginDay7HeroClaimed then
			gems = Economy.login.day7_after_gems
		else
			local summon = feature("Summon")
			if not (summon and summon.addHero) then
				-- Claim nothing rather than lose the hero.
				warn("[meta] day 7 claim refused: Summon.addHero is missing")
				return
			end
			heroResult = summon.addHero(profile, Economy.login.day7_first_week, false, true)
			data.LoginDay7HeroClaimed = true
			patch.LoginDay7HeroClaimed = true
			patch.Heroes = data.Heroes
			patch.Squad = data.Squad
			patch.NextHeroUid = data.NextHeroUid
			patch.SeenHeroes = data.SeenHeroes
		end
	end
	if data.Passes.vip and not PlayerData.isRestricted(player) then
		gems += Economy.passes.vip.daily_gems
	end

	data.Gems += gems
	data.LoginStreak = day
	data.LastLoginClaimUtc = math.floor(t)
	patch.Gems = data.Gems
	patch.LoginStreak = day
	patch.LastLoginClaimUtc = data.LastLoginClaimUtc
	patch.loginReady = false
	PlayerData.pushState(player, patch)
	if type(heroResult) == "table" then
		Remotes.get("SummonResult"):FireClient(player, { results = { heroResult } })
	end
end

-- Pure apart from data: grants a code once per account.
local function redeem(data, code, codes, nowUtc)
	if type(code) ~= "string" or #code > Economy.limits.code_max_len then
		return { ok = false, gems = 0, err = "invalid" }
	end
	local key = string.upper((string.match(code, "^%s*(.-)%s*$")))
	for _, entry in codes do
		if string.upper(entry.code) == key then
			if data.RedeemedCodes[key] then
				return { ok = false, gems = 0, err = "redeemed" }
			end
			if entry.expiresUtc > 0 and nowUtc >= entry.expiresUtc then
				return { ok = false, gems = 0, err = "expired" }
			end
			data.RedeemedCodes[key] = true
			data.Gems += entry.gems
			return { ok = true, gems = entry.gems }
		end
	end
	return { ok = false, gems = 0, err = "invalid" }
end

local function isValidSetting(key, value, notesVersion)
	if type(key) ~= "string" then
		return false
	end
	if VOLUME_KEYS[key] then
		return type(value) == "number" and value >= 0 and value <= 1
	elseif BOOLEAN_KEYS[key] then
		return type(value) == "boolean"
	elseif AUTO_KEYS[key] then
		return value == "auto" or type(value) == "boolean"
	elseif key == "skipBelow" then
		return type(value) == "number" and value % 1 == 0 and value >= 1 and value <= Economy.skip_below_free_max
	elseif key == "notesSeen" then
		return type(value) == "number" and value % 1 == 0 and value >= 0 and value <= notesVersion
	end
	return false
end

local function pushOffers(player, session)
	PlayerData.pushState(player, { offers = table.clone(session.offers) })
end

local function queueOffer(player, session, key)
	if not table.find(session.offers, key) then
		table.insert(session.offers, key)
		pushOffers(player, session)
	end
end

local function offerState(player, data)
	return {
		nowUtc = now(),
		restricted = PlayerData.isRestricted(player),
		Passes = data.Passes,
		StarterPack = data.StarterPack,
		LastLungsOfferUtc = data.LastLungsOfferUtc,
		PendingKeepLootBag = data.PendingKeepLootBag,
		-- The 3-banks and once-per-session limits of coins2x live in the client's Hud (GDD 06).
		banksNoAfford = Economy.offers.coins_card_banks,
	}
end

local function tryQueueStarter(player)
	local session = getSession(player)
	if not session then
		return
	end
	local data = session.profile.Data
	if
		now() - session.joinedAt >= Economy.offers.min_join_s
		and Lane.getServerX(player) <= 0
		and data.MaxZoneEverCleared >= 1
		and data.StarterPack.shownUtc == 0
		and OfferRules.canShow(offerState(player, data), "starter")
	then
		queueOffer(player, session, "starter")
	end
end

-- Pure: true when the last N out-of-Spore depths are close enough to show Deep Lungs.
local function isStuck(depths)
	local n = Economy.offers.lungs_card_runs
	if #depths < n then
		return false
	end
	local low, high = math.huge, -math.huge
	for i = #depths - n + 1, #depths do
		low = math.min(low, depths[i])
		high = math.max(high, depths[i])
	end
	return high - low <= Economy.offers.lungs_card_depth_m
end

local function onOutOfSpore(player, depth, bag)
	local session = getSession(player)
	if not session then
		return
	end
	local data = session.profile.Data
	if data.Rebirths ~= session.rebirths then
		session.rebirths = data.Rebirths
		table.clear(session.depths)
	end
	table.insert(session.depths, depth)
	if #session.depths > Economy.offers.lungs_card_runs then
		table.remove(session.depths, 1)
	end
	if bag > 0 and isStuck(session.depths) and OfferRules.canShow(offerState(player, data), "lungs") then
		table.clear(session.depths)
		queueOffer(player, session, "lungs")
	end
end

local function onOfferView(player, session, key)
	if type(key) ~= "string" or Lane.getServerX(player) > 0 then
		return
	end
	local data = session.profile.Data
	local index = table.find(session.offers, key)
	if key == "starter" or key == "lungs" then
		if not index then
			return
		end
	elseif not OfferRules.canShow(offerState(player, data), key) then
		return
	end
	if not allow(session, "offer_view_" .. key, Economy.limits.client_event_per_s) then
		return
	end

	if index then
		table.remove(session.offers, index)
		pushOffers(player, session)
	end
	if key == "starter" and data.StarterPack.shownUtc == 0 then
		data.StarterPack.shownUtc = math.floor(now())
		PlayerData.pushState(player, { StarterPack = data.StarterPack })
	elseif key == "lungs" then
		data.LastLungsOfferUtc = math.floor(now())
		PlayerData.pushState(player, { LastLungsOfferUtc = data.LastLungsOfferUtc })
	end
	session.views[key] = now()
	Telemetry.log(player, "offer_view", 1, { trigger = key })
end

-- Called by Receipts after a real purchase; logs offer_buy once if the card was seen recently.
function Meta.recordOfferBuy(player, key)
	local session = getSession(player)
	local seen = session and session.views[key]
	if seen and now() - seen <= Economy.offers.buy_attribution_s then
		session.views[key] = nil
		Telemetry.log(player, "offer_buy", 1, { trigger = key })
	end
end

local function onClaim(player, payload)
	local what = if type(payload) == "table" then payload.what else payload
	local session = getSession(player)
	if session and what == "login" and allow(session, "claim", Economy.limits.default_remote_per_s) then
		claimLogin(player, session)
	end
end

local function onRedeemCode(player, payload)
	local session = getSession(player)
	if not session or not allow(session, "code", Economy.limits.code_per_s) then
		return { ok = false, gems = 0, err = "rate_limit" }
	end
	local code = if type(payload) == "table" then payload.code else payload
	local data = session.profile.Data
	local result = redeem(data, code, LiveOps.codes(), now())
	if result.ok then
		PlayerData.pushState(player, { Gems = data.Gems, RedeemedCodes = data.RedeemedCodes })
	end
	return result
end

local function onUpdateSetting(player, payload, value)
	local key = payload
	if type(payload) == "table" then
		key, value = payload.key, payload.value
	end
	local session = getSession(player)
	if
		not session
		or not isValidSetting(key, value, LiveOps.current().notes.version)
		-- Per key, so dragging one slider does not drop another setting.
		or not allow(session, "setting_" .. key, Economy.limits.default_remote_per_s)
	then
		return
	end
	local settings = session.profile.Data.Settings
	settings[key] = value
	PlayerData.pushState(player, { Settings = settings })
end

-- "buy" opens the Robux prompt (Receipts pays it); "decline" drops the pending bag.
local function onKeepLoot(player, payload)
	local choice = if type(payload) == "table" then payload.choice else payload
	local session = getSession(player)
	if not session or (choice ~= "buy" and choice ~= "decline") then
		return
	end
	local data = session.profile.Data
	if
		not (data.PendingKeepLootBag > 0)
		or Lane.getServerX(player) > 0
		or not allow(session, "keep_loot", Economy.limits.default_remote_per_s)
	then
		return
	end
	if choice == "decline" then
		data.PendingKeepLootBag = 0
		PlayerData.pushState(player, { PendingKeepLootBag = 0 })
	elseif Products.products.keep_loot.id > 0 then
		MarketplaceService:PromptProductPurchase(player, Products.products.keep_loot.id)
	end
end

local autoFeature = nil -- resolved once on first use (lookups every frame were wasteful)
local function isAutoOn(player)
	-- Optional feature, found lazily through feature() like the others; nil means nobody is on Auto.
	if autoFeature == nil then
		autoFeature = feature("AutoDelve") or false
	end
	local auto = autoFeature or nil
	return auto ~= nil and auto.isOn ~= nil and auto.isOn(player)
end

local function tickPlaytime(player, session, dt)
	local last = Lane.getLastActiveUtc(player)
	-- Lane stamps lastActiveUtc at join, so the first value seen is not activity.
	session.activeBase = session.activeBase or last
	if last == session.activeBase or now() - last > Economy.playtime_gems_active_window_s or isAutoOn(player) then
		return
	end
	session.activeS += dt
	if session.activeS < Economy.playtime_gems_tick_s then
		return
	end
	session.activeS -= Economy.playtime_gems_tick_s
	local data = session.profile.Data
	local gems = Economy.gems_per_min * Economy.playtime_gems_tick_s / Economy.seconds_per_minute
	if data.Passes.vip and not PlayerData.isRestricted(player) then
		gems *= Economy.passes.vip.gem_mult
	end
	data.Gems += gems
	PlayerData.pushState(player, { Gems = data.Gems })
end

local function onLoaded(player)
	local profile = PlayerData.get(player)
	if not profile then
		return
	end
	local data = profile.Data
	sessions[player] = {
		profile = profile,
		joinedAt = now(),
		offers = {},
		views = {},
		depths = {},
		rebirths = data.Rebirths,
		activeS = 0,
		rate = {},
	}
	if data.FirstBankDone and nextStreak(data.LoginStreak, data.LastLoginClaimUtc, now()) then
		PlayerData.pushState(player, { loginReady = true })
	end
	task.delay(Economy.offers.min_join_s, tryQueueStarter, player)
end

function Meta.start()
	PlayerData.onLoaded:Connect(onLoaded)
	Players.PlayerRemoving:Connect(function(player)
		sessions[player] = nil
	end)

	Lane.onBank:Connect(function(player, _amount, wasFirstBank)
		local session = getSession(player)
		if not session then
			return
		end
		table.clear(session.depths)
		if wasFirstBank then
			local data = session.profile.Data
			data.Gems += Economy.gems_first_bank
			PlayerData.pushState(player, { Gems = data.Gems })
		end
	end)
	Lane.onHubReturn:Connect(function(player, hasKeepLoot)
		if not hasKeepLoot then
			tryQueueStarter(player)
		end
	end)
	Lane.onOutOfSpore:Connect(onOutOfSpore)
	Lane.onLaneEnter:Connect(function(player)
		local session = getSession(player)
		if session and #session.offers > 0 then
			table.clear(session.offers)
			pushOffers(player, session)
		end
	end)

	-- Payloads may be a bare value or a table (old and new clients), so each schema accepts both.
	local text = { t = "string", max = Economy.limits.code_max_len }
	local function either(fields)
		return { anyOf = { text, { t = "table", fields = fields } } }
	end
	Remotes.get("Claim").OnServerEvent:Connect(RemoteGuard.wrap("Claim/Meta", { either({ what = text }) }, onClaim))
	Remotes.get("RedeemCode").OnServerInvoke =
		RemoteGuard.wrap("RedeemCode", { either({ code = text }) }, onRedeemCode, { ok = false, gems = 0, err = "rate_limit" })
	local settingValue = { anyOf = { { t = "number" }, { t = "boolean" }, text }, optional = true }
	Remotes.get("UpdateSetting").OnServerEvent:Connect(RemoteGuard.wrap("UpdateSetting", {
		either({ key = text, value = settingValue }),
		settingValue,
	}, onUpdateSetting))
	Remotes.get("KeepLoot").OnServerEvent:Connect(RemoteGuard.wrap("KeepLoot", { either({ choice = text }) }, onKeepLoot))
	-- A client "offer_buy" is ignored: only Meta.recordOfferBuy (a real purchase) may log it.
	Remotes.get("ClientEvent").OnServerEvent:Connect(RemoteGuard.wrap("ClientEvent/Meta", { text, { anyOf = { { t = "number" }, text }, optional = true } }, function(player, kind, value)
		local session = getSession(player)
		if session and kind == "offer_view" then
			onOfferView(player, session, value)
		end
	end))

	task.spawn(function()
		while true do
			local dt = task.wait()
			for player, session in sessions do
				if session.profile:IsActive() then
					tickPlaytime(player, session, dt)
				end
			end
		end
	end)
end

function Meta.selfTest()
	local data = { RedeemedCodes = {}, Gems = 0 }
	local codes = { { code = "SLASH", gems = 100, expiresUtc = 0 }, { code = "OLD", gems = 5, expiresUtc = 10 } }
	local first = redeem(data, "  slash ", codes, 100)
	assert(first.ok and first.gems == 100 and data.Gems == 100, "Meta.selfTest: SLASH must pay 100 Gems")
	assert(redeem(data, "SLASH", codes, 100).err == "redeemed" and data.Gems == 100, "Meta.selfTest: SLASH only once")
	assert(redeem(data, "old", codes, 100).err == "expired", "Meta.selfTest: expired code")
	assert(redeem(data, "nope", codes, 100).err == "invalid", "Meta.selfTest: unknown code")
	assert(redeem(data, 5, codes, 100).err == "invalid", "Meta.selfTest: non-string code")

	local day = SECONDS_PER_DAY
	assert(nextStreak(0, 0, day) == 1, "Meta.selfTest: first claim")
	assert(nextStreak(1, day, day + 1) == nil, "Meta.selfTest: one claim per UTC day")
	assert(nextStreak(1, 2 * day - 1, 2 * day) == 2, "Meta.selfTest: UTC midnight starts a new day")
	assert(nextStreak(6, day, 2 * day) == 7, "Meta.selfTest: day 7")
	assert(nextStreak(7, day, 2 * day) == 1, "Meta.selfTest: streak wraps 7 -> 1")
	assert(nextStreak(4, day, 3 * day) == 1, "Meta.selfTest: a missed day restarts")

	assert(isValidSetting("musicVol", 0, 0) and isValidSetting("sfxVol", 1, 0), "Meta.selfTest: volume bounds")
	assert(not isValidSetting("musicVol", 1.1, 0), "Meta.selfTest: volume too high")
	assert(not isValidSetting("sfxVol", 0 / 0, 0), "Meta.selfTest: NaN volume")
	assert(isValidSetting("lowGfx", "auto", 0) and isValidSetting("shake", false, 0), "Meta.selfTest: auto keys")
	assert(not isValidSetting("shake", "on", 0), "Meta.selfTest: bad auto value")
	assert(isValidSetting("dmgNumbers", false, 0) and not isValidSetting("showAnnounce", 1, 0), "Meta.selfTest: booleans")
	assert(isValidSetting("hideOtherHeroes", true, 0), "Meta.selfTest: hideOtherHeroes")
	assert(isValidSetting("skipBelow", 1, 0) and not isValidSetting("skipBelow", 2.5, 0), "Meta.selfTest: skipBelow")
	assert(not isValidSetting("skipBelow", Economy.skip_below_free_max + 1, 0), "Meta.selfTest: skipBelow cap")
	assert(isValidSetting("notesSeen", 2, 2) and not isValidSetting("notesSeen", 3, 2), "Meta.selfTest: notesSeen")
	assert(not isValidSetting("Coins", 1, 0) and not isValidSetting(nil, 1, 0), "Meta.selfTest: unknown key")

	local reach = Economy.offers.lungs_card_depth_m
	assert(not isStuck({ 50, 50 }), "Meta.selfTest: too few runs")
	assert(isStuck({ 50, 50 + reach, 50 }), "Meta.selfTest: close runs")
	assert(not isStuck({ 50, 51 + reach, 50 }), "Meta.selfTest: spread too wide")
end

return Meta
