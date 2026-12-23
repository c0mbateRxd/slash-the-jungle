-- Chat prefixes ([DEV] [VIP] [Rebirth N]) and Mythic/Secret pull announcements in the default chat.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Heroes = require(Shared:WaitForChild("Config"):WaitForChild("Heroes"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local ClientState = require(script.Parent:WaitForChild("ClientState"))

local launch = Economy.launch
local ChatTags = {}

local function escape(s)
	return (s:gsub("[&<>\"']", { ["&"] = "&amp;", ["<"] = "&lt;", [">"] = "&gt;", ['"'] = "&quot;", ["'"] = "&apos;" }))
end

local function tag(hex, text)
	return `<font color="{hex}">[{escape(text)}]</font> `
end

local function isDev(player)
	return player.UserId == game.CreatorId or table.find(launch.admin_user_ids, player.UserId) ~= nil
end

function ChatTags.prefixFor(player)
	local out = ""
	if isDev(player) then
		out ..= tag(launch.tag_dev, "DEV")
	end
	if player:GetAttribute("IsVip") then
		out ..= tag(launch.tag_vip, "VIP")
	end
	local rebirths = player:GetAttribute("Rebirths")
	if type(rebirths) == "number" and rebirths > 0 then
		out ..= tag(launch.tag_rebirth, `Rebirth {rebirths}`)
	end
	return out
end

function ChatTags.start()
	TextChatService.OnIncomingMessage = function(message)
		local props = Instance.new("TextChatMessageProperties")
		local source = message.TextSource
		local player = source and Players:GetPlayerByUserId(source.UserId)
		if player then
			-- PrefixText arrives already escaped by the engine ("DisplayName:"); ours goes in front.
			props.PrefixText = ChatTags.prefixFor(player) .. message.PrefixText
		end
		return props
	end

	Remotes.get("Announce").OnClientEvent:Connect(function(data)
		local settings = ClientState.get().Settings
		if type(data) ~= "table" or data.kind ~= "pull" or (settings and settings.showAnnounce == false) then
			return
		end
		local hero = Heroes[data.heroId]
		local channel = TextChatService:FindFirstChild("TextChannels") and TextChatService.TextChannels:FindFirstChild("RBXGeneral")
		if not (hero and channel and hero.rarity >= launch.announce_min_rarity) then
			return
		end
		local hex = if hero.rarity > launch.announce_min_rarity then launch.announce_secret else launch.announce_mythic
		local rarityName = Economy.odds[hero.rarity][1]
		local name = escape(tostring(data.playerName))
		local shiny = if data.shiny then "Shiny " else ""
		channel:DisplaySystemMessage(`<font color="{hex}">{name} summoned a {shiny}{rarityName} {escape(hero.name)}!</font>`)
	end)
end

return ChatTags
