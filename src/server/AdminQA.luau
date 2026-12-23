-- Owner-only QA panel backend: one AdminCommand remote, allowlist + Studio, every command from a fixed table.
-- A non-admin caller is dropped and struck. Nothing here touches real pity.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Economy = require(Config:WaitForChild("Economy"))
local Heroes = require(Config:WaitForChild("Heroes"))
local Admin = require(Config:WaitForChild("Admin"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local Server = script.Parent
local PlayerData = require(Server:WaitForChild("Data"):WaitForChild("PlayerData"))
local DataSchema = require(Server:WaitForChild("Data"):WaitForChild("DataSchema"))
local RemoteGuard = require(Server:WaitForChild("Security"):WaitForChild("RemoteGuard"))
local Enforcement = require(Server:WaitForChild("Security"):WaitForChild("Enforcement"))
local Summon = require(Server:WaitForChild("Features"):WaitForChild("Summon"))

local LAUNCH = Economy.launch
local STUDS_PER_M = Economy.units.studs_per_m
local SPAWN_X_M = Economy.units.spawn_x_m
local RARITY_MAX = #Economy.odds

local AdminQA = {}

-- Pure: allowlisted id, or any player while running in Studio.
function AdminQA.isAdmin(userId, isStudio)
	return isStudio or table.find(Admin.ADMIN_USER_IDS, userId) ~= nil
end

local function isAdminPlayer(player)
	return AdminQA.isAdmin(player.UserId, RunService:IsStudio())
end

local function validAmount(arg)
	return type(arg) == "number" and arg == arg and arg > 0 and arg <= LAUNCH.admin_amount_max
end

local function validRarity(arg)
	return type(arg) == "number" and arg % 1 == 0 and arg >= 1 and arg <= RARITY_MAX
end

local function anyArg()
	return true
end

local function grant(field, round)
	return {
		check = validAmount,
		run = function(player, profile, amount)
			local data = profile.Data
			local sum = data[field] + amount
			data[field] = if round then Formulas.round3(sum) else sum
			PlayerData.pushState(player, { [field] = data[field] })
			return true
		end,
	}
end

-- First hero of `rarity` by id, so a reveal is repeatable.
local function heroOfRarity(rarity)
	local best
	for id, hero in Heroes do
		if hero.rarity == rarity and (not best or id < best) then
			best = id
		end
	end
	return best
end

local function reveal(shiny)
	return {
		check = validRarity,
		run = function(player, _, rarity)
			local heroId = heroOfRarity(rarity)
			if not heroId then
				return false
			end
			-- Same row shape as Summon.sendResults; no hero is added and pity is untouched.
			-- qa = true: play the full ceremony even when the tester owns Skip Animations.
			Remotes.get("SummonResult"):FireClient(player, {
				qa = true,
				results = {
					{ heroId = heroId, shiny = shiny, rarity = rarity, starUp = false, overflowGems = 0 },
				},
			})
			return true
		end,
	}
end

local COMMANDS = {
	grant_amber = grant("Coins", true),
	grant_gems = grant("Gems", false),
	grant_scrolls = grant("TraitScrolls", false),
	grant_elixirs = grant("Elixirs", false),

	equip_hero = {
		check = function(arg)
			return type(arg) == "string" and Heroes[arg] ~= nil
		end,
		run = function(player, profile, heroId)
			local data = profile.Data
			local uid
			for _, entry in data.Heroes do
				if entry.heroId == heroId and not entry.shiny then
					uid = entry.uid
					break
				end
			end
			uid = uid or select(2, Summon.addHero(profile, heroId, false, false))
			if not uid then
				return false -- storage full
			end
			local slot = table.find(data.Squad, uid)
			if slot then
				table.remove(data.Squad, slot)
			end
			table.insert(data.Squad, 1, uid)
			local size = Economy.squad_size + (if data.Passes.extra_slot then Economy.passes.extra_slot.squad_add else 0)
			while #data.Squad > size do
				table.remove(data.Squad)
			end
			PlayerData.pushState(player, {
				Heroes = data.Heroes,
				NextHeroUid = data.NextHeroUid,
				Squad = data.Squad,
				Gems = data.Gems,
			})
			return true
		end,
	},

	reveal = reveal(false),
	reveal_shiny = reveal(true),

	toggle_restricted = {
		check = anyArg,
		run = function(player)
			PlayerData.setRestrictedOverride(player, not PlayerData.isRestricted(player))
			return true
		end,
	},

	teleport = {
		check = function(arg)
			return arg == "hub"
		end,
		run = function(player)
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if not root then
				return false
			end
			-- TODO: zone1 / boss / 150m need an exported Lane teleport (Lane.luau has only local ones).
			root.AssemblyLinearVelocity = Vector3.zero
			root:PivotTo(CFrame.new(SPAWN_X_M * STUDS_PER_M, root.Position.Y, 0))
			return true
		end,
	},

	reset_profile = {
		check = anyArg,
		run = function(player, profile)
			if not RunService:IsStudio() then
				return false
			end
			for key in profile.Data do
				profile.Data[key] = nil
			end
			profile:Reconcile()
			profile.Data.SchemaVersion = DataSchema.SCHEMA_VERSION
			player:Kick("Profile reset: rejoin")
			return true
		end,
	},
}
-- TODO: toggle Blood Bloom / LiveOps event. LiveOps.luau keeps its schedule local and has no setter.

-- Pure: true when `command` exists and `arg` suits it. Unknown commands and bad amounts fail.
function AdminQA.validate(command, arg)
	local entry = type(command) == "string" and COMMANDS[command] or nil
	return entry ~= nil and entry.check(arg)
end

local function onCommand(player, command, arg)
	if not isAdminPlayer(player) then
		warn(("AdminQA: %s (%d) is not an admin"):format(player.Name, player.UserId))
		Enforcement.strike(player, "bad_payload")
		return
	end
	local profile = PlayerData.get(player)
	if not profile or not profile:IsActive() or not AdminQA.validate(command, arg) then
		return
	end
	if not COMMANDS[command].run(player, profile, arg) then
		warn(("AdminQA: %s failed for %s"):format(command, player.Name))
	end
end

local function markAdmin(player)
	player:SetAttribute("IsAdmin", isAdminPlayer(player))
end

function AdminQA.start()
	Remotes.get("AdminCommand").OnServerEvent:Connect(RemoteGuard.wrap("AdminCommand", {
		{ t = "string", max = LAUNCH.admin_command_max_len },
		{ anyOf = { { t = "number" }, { t = "string", max = LAUNCH.admin_arg_max_len } }, optional = true },
	}, onCommand))
	Players.PlayerAdded:Connect(markAdmin)
	for _, player in Players:GetPlayers() do
		markAdmin(player)
	end
end

function AdminQA.selfTest()
	assert(not AdminQA.isAdmin(1, false), "AdminQA.selfTest: stranger accepted")
	assert(AdminQA.isAdmin(1, true), "AdminQA.selfTest: Studio must be allowed")
	table.insert(Admin.ADMIN_USER_IDS, 1)
	assert(AdminQA.isAdmin(1, false), "AdminQA.selfTest: allowlisted id rejected")
	table.remove(Admin.ADMIN_USER_IDS)

	assert(not AdminQA.validate("nope", 1), "AdminQA.selfTest: unknown command accepted")
	assert(not AdminQA.validate(nil, 1), "AdminQA.selfTest: nil command accepted")
	assert(AdminQA.validate("grant_gems", 5), "AdminQA.selfTest: valid grant rejected")
	for _, bad in { 0 / 0, math.huge, -math.huge, 0, -1, LAUNCH.admin_amount_max * 2, "5" } do
		assert(not AdminQA.validate("grant_amber", bad), "AdminQA.selfTest: bad amount accepted")
	end
	assert(not AdminQA.validate("reveal", 0) and not AdminQA.validate("reveal", RARITY_MAX + 1), "AdminQA.selfTest: rarity range")
	assert(AdminQA.validate("reveal_shiny", RARITY_MAX), "AdminQA.selfTest: top rarity")
	assert(not AdminQA.validate("equip_hero", "no_such_hero"), "AdminQA.selfTest: unknown hero accepted")
	assert(not AdminQA.validate("teleport", "boss"), "AdminQA.selfTest: unimplemented teleport accepted")
end

return AdminQA
