-- Remote registry (GDD 09 "Networking"). Loaded first; requires nothing.
-- The server creates every remote in one Folder under ReplicatedStorage.
-- The client waits for the Folder and remote with a timeout and errors clearly if either is missing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FOLDER_NAME = "Remotes"
local WAIT_TIMEOUT_S = 10

-- [name] = class name, exactly as listed in GDD 09 Networking.
local REMOTES = {
	-- client -> server
	CutBatch = "RemoteEvent",
	Slam = "RemoteEvent",
	Ultimate = "RemoteEvent",
	Recall = "RemoteEvent",
	SetSquad = "RemoteEvent",
	LockHero = "RemoteEvent",
	SetAutoConvert = "RemoteEvent",
	AutoDelve = "RemoteEvent",
	Claim = "RemoteEvent",
	CollectPod = "RemoteEvent",
	RollTrait = "RemoteEvent",
	ConfirmTrait = "RemoteEvent",
	Rebirth = "RemoteEvent",
	KeepLoot = "RemoteEvent",
	BuyDailyShop = "RemoteEvent",
	UpdateSetting = "RemoteEvent",
	ClientEvent = "RemoteEvent",
	MarkHeroSeen = "RemoteEvent",
	PlaceHero = "RemoteEvent",
	UnlockPlot = "RemoteEvent",
	MegaPodAction = "RemoteEvent",
	BuyUpgrade = "RemoteEvent",
	PerfReport = "RemoteEvent",
	-- Honeypots: no client code fires these; the server strikes anyone who does.
	AdminGrantCurrency = "RemoteEvent",
	UnlockAllHeroes = "RemoteEvent",
	SkipZoneBoss = "RemoteEvent",
	RedeemCode = "RemoteFunction",
	Summon = "RemoteFunction",
	BuyPet = "RemoteEvent",
	EquipPet = "RemoteEvent",
	RerollPet = "RemoteEvent",
	ClaimPlaytime = "RemoteEvent",
	ClaimGroupChest = "RemoteEvent",

	-- server -> client
	LaneDelta = "RemoteEvent",
	SummonResult = "RemoteEvent",
	Hazard = "RemoteEvent",
	Announce = "RemoteEvent",
	MegaPodState = "RemoteEvent",
	InitState = "RemoteEvent",
	State = "RemoteEvent",

	-- client -> server, owner-only QA panel (AdminQA.luau)
	AdminCommand = "RemoteEvent",
	SoftShutdown = "RemoteEvent", -- text: shown by the client overlay while the server migrates players
}

local Remotes = {}
local cache = {}

if RunService:IsServer() then
	local folder = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = FOLDER_NAME
		folder.Parent = ReplicatedStorage
	end
	for name, className in REMOTES do
		local remote = folder:FindFirstChild(name)
		if remote then
			assert(
				remote.ClassName == className,
				("Remotes: '%s' exists as %s, expected %s"):format(name, remote.ClassName, className)
			)
		else
			remote = Instance.new(className)
			remote.Name = name
			remote.Parent = folder
		end
		cache[name] = remote
	end
end

-- Returns the named remote instance. Errors on an unknown name, or when the client cannot find it.
function Remotes.get(name)
	local className = REMOTES[name]
	assert(className ~= nil, ("Remotes: unknown remote '%s'"):format(tostring(name)))

	local remote = cache[name]
	if remote then
		return remote
	end

	if RunService:IsServer() then
		local folder = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
		remote = folder and folder:FindFirstChild(name)
		assert(remote ~= nil, ("Remotes: '%s' was not created on the server"):format(name))
	else
		local folder = ReplicatedStorage:WaitForChild(FOLDER_NAME, WAIT_TIMEOUT_S)
		assert(
			folder ~= nil,
			("Remotes: folder '%s' missing from ReplicatedStorage after %d s"):format(FOLDER_NAME, WAIT_TIMEOUT_S)
		)
		remote = folder:WaitForChild(name, WAIT_TIMEOUT_S)
		assert(
			remote ~= nil,
			("Remotes: remote '%s' missing from %s after %d s"):format(name, FOLDER_NAME, WAIT_TIMEOUT_S)
		)
	end

	assert(
		remote.ClassName == className,
		("Remotes: '%s' is %s, expected %s"):format(name, remote.ClassName, className)
	)
	cache[name] = remote
	return remote
end

function Remotes.selfTest()
	for name, className in REMOTES do
		local remote = Remotes.get(name)
		assert(remote.Name == name and remote.ClassName == className, ("Remotes.selfTest: bad remote %s"):format(name))
		assert(remote.Parent ~= nil and remote.Parent.Name == FOLDER_NAME, "Remotes.selfTest: remote outside folder")
	end
	assert(not pcall(Remotes.get, "NotARemote"), "Remotes.selfTest: unknown name did not error")
end

return Remotes
