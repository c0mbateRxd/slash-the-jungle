-- Pooled client audio player using the Roblox Audio API (AudioPlayer + AudioFader + AudioDeviceOutput + Wire).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Sounds = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Sounds"))

local Audio = {}

local started = false
local buses = {}
local pools = {}
local lastPlayAt = {}
local loggedMissing = {}
local rng = Random.new()

local comboStep = 0
local lastComboAt = 0
local duckToken = 0
local currentMusic = nil

local function wireUp(source, target, parent)
	local wire = Instance.new("Wire")
	wire.SourceInstance = source
	wire.TargetInstance = target
	wire.Parent = parent
	return wire
end

-- Returns PlaybackSpeed multiplier for a 0-based combo step: 2^(n/12), capped at 12 semitones.
function Audio.comboPitch(step)
	local clamped = math.clamp(math.floor(step), 0, Sounds.COMBO_MAX_STEPS)
	return 2 ^ (clamped / 12)
end

-- Advances and returns the current combo step, resetting after COMBO_RESET_S without a pickup.
function Audio.nextComboStep(now)
	if lastComboAt == 0 or (now - lastComboAt) > Sounds.COMBO_RESET_S then
		comboStep = 0
	else
		comboStep = math.min(Sounds.COMBO_MAX_STEPS, comboStep + 1)
	end
	lastComboAt = now
	return comboStep
end

-- Enforces minimum retrigger interval (default 30 ms) per sound name.
function Audio.canTrigger(name, now, minInterval)
	local interval = if minInterval ~= nil then minInterval else Sounds.MIN_RETRIGGER_S
	local prev = lastPlayAt[name]
	if prev ~= nil and (now - prev) < interval then
		return false
	end
	lastPlayAt[name] = now
	return true
end

local function duckMusic()
	local musicBus = buses.Music
	if not musicBus then
		return
	end
	duckToken += 1
	local myToken = duckToken
	local duckVol = 10 ^ (Sounds.DUCK_DB / 20)
	local downTween = TweenService:Create(
		musicBus,
		TweenInfo.new(Sounds.DUCK_DOWN_S, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Volume = duckVol }
	)
	downTween:Play()
	task.delay(Sounds.DUCK_DOWN_S, function()
		if duckToken ~= myToken then
			return
		end
		TweenService:Create(
			musicBus,
			TweenInfo.new(Sounds.DUCK_UP_S, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut),
			{ Volume = 1 }
		):Play()
	end)
end

-- Crossfades to the named music track (one voice per track); nil fades everything out.
local function setMusic(name)
	if name == currentMusic then
		return
	end
	local old = currentMusic
	currentMusic = name
	local fade = TweenInfo.new(Sounds.MUSIC_FADE_S, Enum.EasingStyle.Linear)
	if old then
		local voice = pools[old].voices[1]
		local tween = TweenService:Create(voice, fade, { Volume = 0 })
		tween.Completed:Connect(function()
			if currentMusic ~= old then
				voice:Stop()
			end
		end)
		tween:Play()
	end
	if name then
		local voice = pools[name].voices[1]
		voice.Asset = "rbxassetid://" .. tostring(Sounds.entries[name].ids[1])
		voice.Volume = 0
		voice:Play()
		TweenService:Create(voice, fade, { Volume = Sounds.entries[name].volume }):Play()
	end
end

local function musicLoop()
	while true do
		local root = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		if root then
			setMusic(if root.Position.X > Sounds.MUSIC_LANE_MIN_X then "music_lane" else "music_hub")
		end
		task.wait(Sounds.MUSIC_POLL_S)
	end
end

function Audio.start()
	if started then
		return
	end
	started = true

	local folder = Instance.new("Folder")
	folder.Name = "Audio"
	folder.Parent = SoundService

	local output = Instance.new("AudioDeviceOutput")
	output.Name = "Output"
	output.Parent = folder

	for _, busName in { "Music", "SFX", "UI" } do
		local fader = Instance.new("AudioFader")
		fader.Name = busName
		fader.Volume = 1
		fader.Parent = folder
		wireUp(fader, output, fader)
		buses[busName] = fader
	end

	for name, entry in Sounds.entries do
		local bus = buses[entry.bus] or buses.SFX
		local voices = table.create(Sounds.VOICES_PER_SOUND)
		for i = 1, Sounds.VOICES_PER_SOUND do
			local player = Instance.new("AudioPlayer")
			player.Name = ("%s_%d"):format(name, i)
			player.AutoLoad = true
			player.Looping = entry.loop == true
			player.Volume = entry.volume or 1
			player.Parent = bus
			wireUp(player, bus, player)
			voices[i] = player
		end
		pools[name] = { voices = voices, cursor = 1 }
	end
	Audio.play("ambient_jungle") -- the always-on bed; ducked by duckMusic cues
	task.spawn(musicLoop)
end

-- Plays a named sound from its pre-warmed 4-voice pool. Skips placeholder asset id 0 (logged once).
function Audio.play(name, stepOverride)
	local entry = Sounds.entries[name]
	if not entry then
		if not loggedMissing[name] then
			loggedMissing[name] = true
			warn(("Audio.play: unknown sound '%s'"):format(tostring(name)))
		end
		return false
	end

	local ids = entry.ids
	local id = ids[rng:NextInteger(1, #ids)]
	if not id or id == 0 then
		if not loggedMissing[name] then
			loggedMissing[name] = true
			warn(("Audio.play: placeholder asset id 0 for '%s', skipping"):format(name))
		end
		return false
	end

	local now = os.clock()
	if not Audio.canTrigger(name, now, entry.minInterval) then
		return false
	end

	if not started then
		Audio.start()
	end

	local pool = pools[name]
	local voice = pool.voices[pool.cursor]
	pool.cursor = (pool.cursor % #pool.voices) + 1

	local asset = "rbxassetid://" .. tostring(id)
	if voice.Asset ~= asset then
		voice.Asset = asset
	end

	local pitch = 1
	if entry.combo then
		local step = if stepOverride ~= nil then stepOverride else Audio.nextComboStep(now)
		pitch = Audio.comboPitch(step)
	elseif stepOverride ~= nil then
		pitch = Audio.comboPitch(stepOverride)
	end
	if entry.pitchVar and entry.pitchVar > 0 then
		pitch *= 1 + (rng:NextNumber() * 2 - 1) * entry.pitchVar
	end

	local vol = entry.volume or 1
	if entry.dbVar and entry.dbVar > 0 then
		vol *= 10 ^ (((rng:NextNumber() * 2 - 1) * entry.dbVar) / 20)
	end

	voice.PlaybackSpeed = pitch
	voice.Volume = vol
	voice.TimePosition = 0
	voice:Play()

	if entry.duckMusic then
		duckMusic()
	end
	return true
end

function Audio.selfTest()
	assert(Sounds.VOICES_PER_SOUND == 4, "Audio.selfTest: expected 4 voices per sound")
	assert(Audio.comboPitch(0) == 1, "Audio.selfTest: step 0 should be pitch 1")
	assert(Audio.comboPitch(12) == 2, "Audio.selfTest: step 12 should be pitch 2")
	assert(Audio.comboPitch(20) == 2, "Audio.selfTest: combo pitch must cap at 12 steps")
	assert(math.abs(Audio.comboPitch(1) - 2 ^ (1 / 12)) < 1e-6, "Audio.selfTest: step 1 should be 2^(1/12)")

	assert(Audio.canTrigger("__test", 10.0), "Audio.selfTest: first trigger should succeed")
	assert(not Audio.canTrigger("__test", 10.01), "Audio.selfTest: retrigger within 30ms must be blocked")
	assert(Audio.canTrigger("__test", 10.031), "Audio.selfTest: trigger after 30ms should succeed")
	lastPlayAt["__test"] = nil

	for name, entry in Sounds.entries do
		if name:sub(1, 6) == "music_" then
			assert(entry.loop == true and entry.bus == "Music", "Audio.selfTest: " .. name .. " must loop on the Music bus")
		end
	end

	local prevComboStep, prevLastComboAt = comboStep, lastComboAt
	lastComboAt = 0
	assert(Audio.nextComboStep(1.0) == 0, "Audio.selfTest: first pickup should be step 0")
	assert(Audio.nextComboStep(1.5) == 1, "Audio.selfTest: pickup within 1.2s should increment")
	assert(Audio.nextComboStep(2.8) == 0, "Audio.selfTest: pickup after 1.2s should reset to 0")
	comboStep, lastComboAt = prevComboStep, prevLastComboAt
end

return Audio
