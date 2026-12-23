-- UI colour, font, and size tokens (GDD 06).
local Theme = {}

Theme.colors = {
	panel = Color3.fromHex("#1E1E2E"),
	card = Color3.fromHex("#28283C"),
	track = Color3.fromHex("#11111B"),
	stroke = Color3.fromHex("#0B0B14"),
	text = Color3.fromHex("#FFFFFF"),
	mutedText = Color3.fromHex("#C8C8D8"),
	coins = Color3.fromHex("#FFC83D"),
	gems = Color3.fromHex("#3DD8FF"),
	crystals = Color3.fromHex("#FF4FD8"),
	buy = Color3.fromHex("#15803D"),
	close = Color3.fromHex("#B91C1C"),
	disabled = Color3.fromHex("#4B5563"),
	sporeSafe = Color3.fromHex("#22C55E"),
	sporeWarn = Color3.fromHex("#F59E0B"),
	sporeDanger = Color3.fromHex("#EF4444"),
	petTier = { -- indexed like Economy.pets.tiers: C, B, A, S, SS
		Color3.fromHex("#9CA3AF"),
		Color3.fromHex("#22C55E"),
		Color3.fromHex("#3B82F6"),
		Color3.fromHex("#A855F7"),
		Color3.fromHex("#F5B700"),
	},
	rarity = {
		Rare = Color3.fromHex("#3B82F6"),
		Epic = Color3.fromHex("#A855F7"),
		Legendary = Color3.fromHex("#F5B700"),
		Mythic = Color3.fromHex("#EF4444"),
	},
}

-- Onboarding guide beam (Features/GuideBeams).
Theme.guide = {
	texture = "rbxasset://textures/particles/sparkles_main.dds",
	textureLength = 3,
	textureSpeed = 2,
	widthStart = 1.4,
	widthEnd = 0.3,
	curveStuds = 6,
	segments = 20,
	laneEntryNames = { "HubThresholdStrip" }, -- default.project.json, at x = 0
}

Theme.fonts = {
	title = Enum.Font.FredokaOne,
	body = Enum.Font.BuilderSans,
}

Theme.sizes = {
	minTouchPx = 44,
	minTextPx = 16,
	titleTextPx = 18,
	bodyTextPx = 16,
	strokePx = 3,
	paddingPx = 8,
	gapPx = 8,
	cornerScale = 0.12,
	panelCornerPx = 10,
	topBarHeightPx = 56,
	sporeBarWidthPx = 210,
	sporeBarHeightPx = 24,
	recallSizePx = 60,
	recallOffsetX = -20,
	recallOffsetY = -128,
	upgradesWidthPx = 340,
	upgradesOffsetX = -10,
	upgradesToggleWidthPx = 104,
	buyOneWidthPx = 56,
	buyBtnWidthPx = 88,
	buyBtnHeightPx = 44,
	closeSizePx = 44,
	scrollBarPx = 4,
	cardTextGapPx = 2,
	refWidthPx = 705,
	refHeightPx = 338,
	panelTransparency = 0.08,
	returnTickPx = 3, -- Safe-Return mark on the Spore bar
	petRowHeightPx = 72, -- owned pet: name, up to two stats, reroll price
}

-- Pet follow: critically damped spring rate (Features/PetsView); higher trails closer.
Theme.petSpringOmega = 10

-- Summon panel and Hero Index layout and timing.
Theme.summon = {
	-- SummonStage hero: breathing bob, then the weapon arm is raised once and held.
	heroPose = {
		bobStuds = 0.12,
		bobRadPerS = 2.4,
		delayS = 0.2,
		raiseS = 0.45,
		raiseRad = math.rad(155),
		overshoot = 0.1,
		reducedScale = 0.5, -- of the raise with Reduced Motion on (no bob)
		followStuds = 0.35, -- welded statues: parts this close to the arm (sleeve, weapon) move with it
	},
	buttonColumnPx = 252,
	buttonWidthPx = 122,
	toggleWidthPx = 104,
	bannerLines = 2, -- name lines per featured hero
	autoPollS = 0.25, -- wait for the reveal to finish
	autoGapS = 0.4, -- between auto summons
	resultWaitS = 3, -- max wait for SummonResult after Summon returns
	glowS = 0.5, -- Bonus Roll text pulse half-period
	glowColor = Color3.fromHex("#FFE27A"),
	indexLockWidthPx = 76,
	indexBarHeightPx = 24,
}

-- Summon VFX and per-rarity escalation (Features/SummonStage, SummonReveal). Per-rarity lists run Rare..Secret.
Theme.summonFx = {
	sparkleTexture = "rbxasset://textures/particles/sparkles_main.dds",
	cues = { "summon_rare", "summon_epic", "summon_legendary", "summon_mythic", "summon_secret" },
	pitchStep = { 0, 1, 2, 4, 6 }, -- semitones up, for the charge and the burst cue
	boomCue = "boss_weak", -- layered under the cue from boomFromRarity up
	boomFromRarity = 4,
	implodeS = { 0.1, 0.12, 0.2, 0.25, 0.3 }, -- taken out of the tension beat, so totals do not grow
	vignetteDepth = 0.22,
	vignetteTransparency = { 0.8, 0.65, 0.5, 0.35, 0.2 },
	starPx = 32,
	starColor = Color3.fromHex("#FFE680"),
	revealStarsY = 0.3,
	stageStarsY = 0.38,
	stageStarStepS = 0.12,
	sigil = { innerRatio = 0.65, width = 0.7, radPerS = 0.9, liftStuds = 0.3 },
	shock = { width = 2, liftStuds = 0.6 },
	ringSegments = 12,
	wallColor = "#1C1826",
	roomLight = { x = 38, y = 20, z = 36, range = 60, brightness = 1.6 },
	shimmerRate = 35, -- 3D stage, Shiny only
	shimmerColors = { "#FF7A7A", "#FFE680", "#7CFF9B", "#7AC8FF", "#E29BFF" },
	sparklePool = 50, -- 10 grid cards of sparklesPerCard
	sparklesPerCard = 5,
	sparklePx = 20,
	twinkleS = 0.4,
	rimSpinS = 2,
	chimeStep = 7,
}

-- Gamepad selection ring (Features/GamepadNav).
Theme.selection = {
	color = Theme.colors.coins,
	strokePx = 3,
	padPx = 3,
	cornerPx = 14,
}

-- Shared UI chrome (HubMenu buttons, windows, dots): chunky 2-layer controls and pop animation.
Theme.ui = {
	buttonLipPx = 4, -- darker lip frame offset under the face
	buttonCornerPx = 12,
	buttonStrokePx = 2,
	buttonShade = 0.72, -- face gradient bottom multiplier (top is white)
	lipDarken = 0.55, -- lip = variant colour lerped toward Theme.colors.stroke
	pressScale = 0.94,
	pressS = 0.08,
	releaseS = 0.08,
	textStrokeTransparency = 0.25,
	iconSlotPx = 24,
	iconPadPx = 6,
	iconGapPx = 4,
	titlePadPx = 8,
	panelStrokePx = 2,
	dotStrokePx = 2,
	dotPulseScale = 1.2,
	dotPulseS = 0.6,
}

-- Playtime pill (PlaytimeView): top-left corner beside the Hud top bar, with the friend-boost chip under it.
-- The hub menu row fills a 667 px phone from y = 72, so both end above it.
Theme.playtime = {
	pillWidthPx = 64, -- the room left of the centred top bar at 667 px
	pillHeightPx = 44,
	chipHeightPx = 18,
	chipGapPx = 1,
	claimWidthPx = 112,
	dotPx = 14,
}

-- "Updating" card (SoftShutdownView), over every other gui.
Theme.softShutdown = {
	displayOrder = 900, -- under the loading screen (launch.load_display_order)
	cardSize = UDim2.fromOffset(420, 120),
}

Theme.world = {
	cameraFovDeg = 50,
	floorBottomFrac = 0.18,
	jumpDeadzoneY = 11,
	narrowAspectRef = 1.25,
	narrowAspectMaxScale = 1.85,
	backdropZ = { -20, -45, -80 },
	backdropZStagger = 0.35, -- studs each zone's backdrop sits behind the previous one (anti z-fighting)
	-- Share of the zone Atmosphere colour mixed in by depth. Backdrop layers: near, mid, far.
	depthBlend = { 0.15, 0.35, 0.6 },
	-- The 3D hills, peaks and rear cliff rocks sit in front of the backdrop, so they take less than depthBlend near.
	hillBlend = 0.08,
	peakBlend = 0.12,
	-- Rounded silhouettes (ellipsoids): depth in z, width as a multiple of the slot so neighbours merge.
	backdropDome = { depth = 8, overlap = 1.4 },
	peakDome = { depth = 6, width = 1.6 },
	sinkStuds = 0.65, -- trunks, rocks, ferns, pillars and posts reach this far into the ground (0.5 to 1)
	-- Tuft and pebble at tree and rock bases.
	skirtPerBase = 2,
	skirtBudget = 120,
	skirtSize = { 0.8, 1.4 },
	skirtRadius = 1.4, -- from a trunk's centre
	skirtShade = 0.18, -- zone ground tone darkened by this much
	-- Skirt distance from the centre of hub and lane structures.
	grounding = { lamp = 0.5, hut = 4.9, portal = 1.7, gate = 1.6, sign = 0.6 },
	-- Hills are ellipsoids this much wider than tall, so they read as rolling ground rather than balls.
	hillWidth = 1.6,
	flowerSize = Vector3.new(0.85, 0.36, 0.85),
	-- Entrance arch at the lane threshold (x = 0) and prop clusters in the hub. Back plane only (z <= -4).
	hubArch = {
		halfSpan = 3.6,
		z = -6.4,
		postHeight = 10.6,
		postDiameter = 0.9,
		beam = Vector3.new(9, 0.8, 1),
		roof = Vector3.new(5.4, 0.45, 2.2),
		roofPitch = 0.3,
		lanternX = 2,
		lanternDrop = 1.3, -- beam centre to lantern centre
	},
	hubDecor = {
		budget = 100, -- arch, clusters and floating islands; counted apart from the lane budgets
		baseY = -0.1, -- sunk into the floor and the mat so no two faces are level
		items = { -- { kind, x, z }
			{ "crateStack", -36.4, -6 }, -- Dojo mat
			{ "pot", -34.3, -5.8 },
			{ "lantern", -29.4, -6.1 },
			{ "pot", -27.4, -5.7 },
			{ "crate", -60.2, -6.2 }, -- under the near leaderboard
			{ "lantern", -58.2, -6 },
			{ "pot", -56.5, -6.3 },
			{ "crate", -51, -7.1 }, -- behind the plots
			{ "pot", -49.2, -6.9 },
			{ "signpost", -43.5, -7 },
		},
		skirts = { { -35.4, -6 }, { -28.4, -6 }, { -58.4, -6.2 }, { -50.2, -7 }, { -43.5, -7 } }, -- one per cluster
		skirtRadius = 1.9,
		crate = { size = 1.7, topScale = 0.7, lid = 0.22, brace = 0.24 },
		pot = {
			height = 0.9,
			diameter = 1.2,
			rim = 0.22,
			leaves = 1.3,
			flower = 0.5,
			color = Color3.fromHex("#B8623A"),
		},
		signpost = { height = 4.4, diameter = 0.35, board = Vector3.new(2, 0.7, 0.2), armY = { 3.8, 2.9 } },
	},
	-- Sky islands: they follow the camera and drift back by `drift` of its travel, wrapping over `span`.
	islands = {
		z = -155,
		span = 440,
		drift = 0.3,
		haze = 0.45, -- share of the zone Atmosphere colour, between the mid and far backdrop layers
		list = { -- x: offset from the camera, y: grass top, width in studs
			{ x = -115, y = 50, width = 30 },
			{ x = 35, y = 64, width = 20 },
			{ x = 165, y = 46, width = 25 },
		},
	},
	-- Deep Marsh landmark: a broken arch in the back plane.
	ruin = {
		z = -12,
		halfSpan = 5,
		leftHeight = 13,
		rightHeight = 7,
		diameter = 2.2,
		skirtPad = 0.4,
		moss = 3,
		lintelTilt = 0.12,
	},
	-- Bank hut: the door clears the ~5.5 stud hero with room to spare.
	hut = { bodyHeight = 9.5, doorHeight = 7, roofRise = 1.6, signDrop = 1.3 },
	cameraFollowRate = 8, -- 1/s, smoothing of camera X toward the player (filters stop-start jitter at vines)
	cameraLeadRate = 1.2, -- 1/s, slow lead turn so the view does not swing on every stop
	cameraTurnThreshold = 0.5, -- MoveDirection.X needed to flip the lead side
	backdropTops = { { 4, 10 }, { 8, 16 }, { 14, 24 } },
	backdropBlocks = {
		hub = { 6, 5, 4 },
		zone = { 8, 7, 6 },
	},
	atmoStartStuds = 30,
	zonePollS = 0.2,
	zoneTweenS = 1.5,
	sunRaysSpread = 0.7,
	ccBase = {
		saturation = 0.2,
		contrast = 0.08,
		brightness = 0.03,
	},
	bloom = {
		threshold = 1.2,
		intensity = 0.4,
		size = 18,
	},
	-- World motion (World): backdrop parallax, drifting mist cards, foliage wind sway.
	motion = {
		parallaxRate = { 0.04, 0.08, 0.12 }, -- near, mid, far: share of camera X the layer follows
		parallaxWindowStuds = 450,
		swayCap = 150,
		swayWindowStuds = 160,
		swayRefreshS = 0.5,
		swayNames = { Canopy = true, Bush = true, Fern = true, PropFern = true, CliffBush = true },
		swayAmpStuds = 0.12,
		swayTiltRad = 0.04,
		swayHz = 0.35,
		swayPhasePerStud = 0.15,
		lowGfxTag = "LowGfxHide",
		mist = {
			count = 8,
			color = Color3.fromHex("#FFF1DC"),
			transparency = 0.88,
			size = Vector3.new(36, 3.5, 0.5),
			y = { 1.5, 4 },
			z = { -34, -14 },
			spanStuds = 260,
			speed = { 0.6, 1.6 },
		},
	},
	lighting = {
		clockTime = 14.5,
		brightness = 2.2,
		globalShadows = true,
		environmentDiffuseScale = 0.4,
		environmentSpecularScale = 0.1,
		atmoOffset = 0.15,
		atmoHaze = 1.5,
	},
}

-- Contact shadows (Features/ContactShadows): two stacked flat discs under each character and pet (soft edge).
Theme.shadow = {
	color = Color3.new(0, 0, 0),
	outerTransparency = 0.85,
	innerTransparency = 0.7, -- together about 0.6 at the centre
	innerScale = 0.7, -- x the outer diameter
	layerGapStuds = 0.025, -- above thicknessStuds, so the discs share no face
	footprintScale = 0.8, -- x the model's footprint
	heroFootprintStuds = 3,
	thicknessStuds = 0.02,
	liftStuds = 0.05, -- above the ground hit
	maxDropStuds = 9, -- from the model pivot; higher than this (a big jump) hides the disc
	poolSize = 64, -- players, their pets and the 6 plot heroes; past this, extras go without
}

-- Combat juice (GDD 17); read by Fx.
-- Lane view (LaneView): vine hit tilt, delta-entry pool and the invisible barrier.
Theme.lane = {
	tiltDurationS = 0.12,
	tiltAngleRad = -0.22,
	entryPoolSize = 512,
	barrierSize = Vector3.new(1, 50, 16),
	rootHalfWidthStuds = 1, -- HumanoidRootPart half width: the hero stops this far before the lane wall
}

-- Input forgiveness (Input) and hit-stop curve (MathUtil.logHitstop).
Theme.input = {
	coyoteS = 0.10, -- a jump still works this long after leaving the ground
	bufferS = 0.12, -- a Jump or Slam press this early fires once it becomes allowed
	slamCooldownPadS = 0.1, -- added to the server's Slam cooldown before the client sends another
	hitstop = { baseS = 0.025, perLnS = 0.015, maxS = 0.085 },
}

-- Player blade (BladeVisual): visual sizes only.
Theme.blade = {
	baseLengthStuds = 3,
	lengthPerStepStuds = 0.5,
	assetWaitS = 5, -- for Assets.Weapons before the weapon is skipped
	defaultWeapon = "katana", -- hero without a weaponId, or a weapon model that is missing
	-- Held pose. The model's tip is +Z and its cutting edge +X; yaw and roll turn that into the limb's frame.
	poses = {
		hand = { pitchRad = math.rad(40), yawRad = math.pi, rollRad = -math.pi / 2 }, -- forward-up, edge forward-down
		foot = { pitchRad = 0, yawRad = math.pi, rollRad = 0 }, -- tip along the toes
	},
	gripOffsetStuds = Vector3.new(0, 0, 0), -- from the limb's grip attachment
	-- Where a weapon is held: limb part per rig, the attachment on it, and the pose.
	slots = {
		right = { r15 = "RightHand", r6 = "Right Arm", attach = "RightGripAttachment", pose = "hand" },
		left = { r15 = "LeftHand", r6 = "Left Arm", attach = "LeftGripAttachment", pose = "hand" },
		rightFoot = { r15 = "RightFoot", r6 = "Right Leg", attach = "RightFootAttachment", pose = "foot" },
		leftFoot = { r15 = "LeftFoot", r6 = "Left Leg", attach = "LeftFootAttachment", pose = "foot" },
	},
	defaultMounts = { "right" },
	mounts = {
		twin_daggers = { "right", "left" },
		gauntlets = { "right", "left" },
		kicks = { "rightFoot", "leftFoot" },
	},
	trailColor = Color3.fromHex("#E8EEF5"), -- hero without a palette
	trailBaseLifeS = 0.15,
	trailLifePerStepS = 0.05,
	swingTiltRad = math.rad(75),
}

-- Procedural limb swings per hero attackStyle (PlayerAnim). Angles are degrees { pitch, yaw, roll } in torso axes:
-- pitch + raises the limb forward and up, yaw + sweeps it to the hero's left, roll + moves it to the hero's right.
Theme.limbSwing = {
	activeS = 0.3, -- strike + follow-through + settle after a swing, cut short by the next wind-up
	easeRate = 40, -- 1/s, hides the snap when a swing had no wind-up or the swings stop
	anticipationEnd = 0.25, -- shares of the whole swing curve
	strikeEnd = 0.45,
	followEnd = 0.65,
	overshoot = 0.12, -- follow-through, as a share of the strike pose
	reducedScale = 0.45, -- amplitude with Reduced Motion on
	maxDeg = 180, -- self-test limit per axis, overshoot included for smaller poses
	styles = {
		slash = { { joint = "RightShoulder", wind = { 150, -30, 20 }, hit = { 35, 45, -10 } } },
		cross_slash = { { joint = "RightShoulder", wind = { 145, -35, 20 }, hit = { 35, 50, -10 } } },
		wave = { { joint = "RightShoulder", wind = { 90, -85, 0 }, hit = { 90, 70, 0 } } },
		stab = { { joint = "RightShoulder", wind = { -55, 0, 10 }, hit = { 95, 0, 0 } } },
		smash = {
			{ joint = "RightShoulder", wind = { 160, 0, 10 }, hit = { 30, 0, 0 } },
			{ joint = "LeftShoulder", wind = { 160, 0, -10 }, hit = { 30, 0, 0 } },
		},
		kick = {
			{ joint = "RightHip", wind = { -40, 0, 0 }, hit = { 85, 0, 0 } },
			{ joint = "RightShoulder", wind = { 30, 0, 10 }, hit = { -35, 0, 15 } },
			{ joint = "LeftShoulder", wind = { -30, 0, -10 }, hit = { 45, 0, -15 } },
		},
	},
	alternate = { cross_slash = true }, -- every other swing uses the mirrored limbs
}

Theme.fx = {
	swingDurationS = 0.25,
	swingFadeS = 0.08,
	cutHitStopS = 0.016,
	slamHitStopS = 0.040,
	cutShakeStuds = 0.35,
	critShakeStuds = 0.7,
	slamShakeStuds = 1.4,
	cutShakeS = 0.08,
	critShakeS = 0.12,
	slamShakeS = 0.18,
	shakeHz = 30,
	shakeRadPerUnit = 0.03, -- shake intensity 1 = 0.03 rad (1.7 degrees) of pitch/yaw
	shakeYFreqRatio = 1.3, -- Y runs faster than X so the shake is not a straight diagonal
	-- Per-hero swing and Ultimate VFX (HeroSwingVfx). Kit meshes live in ReplicatedStorage.Assets.VFX, found by name prefix.
	hero = {
		swingLifeS = 0.22,
		startTransparency = 0.2,
		accentTransparency = 0.5,
		accentScale = 1.25,
		startScale = 0.4,
		swingEmit = 6,
		forwardStuds = 4,
		minStreakStuds = 0.5,
		spinRadPerS = math.rad(900),
		assetWaitS = 5,
		-- poolSize = records per kit; orient turns the mesh into lane space (guess: check in Studio when the asset changes).
		kits = {
			crescent = { prefix = "M1_01", poolSize = 8, orient = CFrame.new() },
			cross = { prefix = "M1_02", poolSize = 4, orient = CFrame.new() },
			ring = { prefix = "M1_04", poolSize = 6, orient = CFrame.Angles(0, 0, math.rad(90)) },
			dome = { prefix = "M1_05", poolSize = 2, orient = CFrame.new() },
			helix = { prefix = "M1_07", poolSize = 2, orient = CFrame.new() },
			halo = { prefix = "M1_09", poolSize = 6, orient = CFrame.new() },
			cone = { prefix = "M1_10", poolSize = 6, alignLongest = true },
		},
		-- Basic-swing crescent (slash, cross_slash, wave): a curved Beam pair, coloured blade + white-hot core, sweeping down
		-- and fading. Kit meshes stay for Ultimates. Sizes in studs at refStuds; style.studs scales them.
		arc = {
			poolSize = 8,
			segments = 20,
			refStuds = 7,
			halfHeightStuds = 3.2,
			bowStuds = 4.5,
			widthStuds = 1.6,
			tailWidthStuds = 0.15,
			coreWidthStuds = 0.6,
			coreZOffset = 0.1,
			sweepRad = math.rad(55),
			holdFrac = 0.35,
			lifeS = 0.24,
		},
		-- Basic swing per hero attackStyle. Arc styles (slash, cross_slash, wave) use a kit mesh: size of the longest side,
		-- roll (cross_slash draws +roll and -roll), and wave's travel. smash and kick use CombatFx rings and streaks.
		styles = {
			slash = { kit = "crescent", studs = 7, rollRad = math.rad(-20), thin = 1 },
			cross_slash = { kit = "crescent", studs = 7, rollRad = math.rad(35), thin = 1 },
			wave = { kit = "crescent", studs = 10, rollRad = math.rad(-40), thin = 1, reachStuds = 14 },
			stab = { studs = 7, thrustStuds = 6 }, -- straight tapered Beam thrust, travels thrustStuds forward
			smash = { ringRadiusStuds = 6 },
			kick = { ringRadiusStuds = 4, footDropStuds = 2.5 },
		},
		-- Ultimates (SquadView): sizes in studs; the dash streak is this thick, fields hold full strength for holdFrac of their time.
		ultSlashStuds = 8,
		ultWaveStuds = 12,
		ultStreakThickStuds = 3,
		ultFieldDomeStuds = 14,
		ultFieldHelixStuds = 12,
		ultFieldHoldFrac = 0.8,
		ultSweepS = 0.35,
	},
	-- Combat hit-feel (CombatFx): all pooled. Sizes in studs, times in seconds.
	combat = {
		-- Hit-stop lengths come from MathUtil.logHitstop (Theme.input.hitstop).
		impactCooldownS = 1, -- one full-screen flash per ultimate, even if it also kills the boss
		-- Impact frame: each step holds one rendered frame, then the effect is restored.
		impactFrames = {
			{ contrast = 2.5, saturation = -1, brightness = -0.3 },
			{ contrast = 0, saturation = -1, brightness = 1 },
		},
		craterRocks = 8,
		craterPoolSize = 2, -- craters alive at once
		craterRadiusStuds = 5,
		craterRiseStuds = 1.6,
		craterRockStuds = Vector3.new(1.4, 1.2, 1.4),
		craterS = 0.5,
		craterRockColor = Color3.fromRGB(70, 62, 56),
		groundRayUpStuds = 4,
		groundRayLenStuds = 24,
		groundLiftStuds = 0.15,
		ringPoolSize = 4,
		ringKit = "M1_04",
		ringStartFrac = 0.2,
		ringS = 0.35,
		ringThickStuds = 0.5,
		ringDarkGrow = 1.12, -- the dark base layer is a little larger than the bright one
		ringDarkColor = Color3.fromRGB(20, 18, 28),
		ringUltRadiusStuds = 12,
		ringSlamRadiusStuds = 9,
		sparkPoolSize = 4,
		sparkCrit = 14,
		sparkCritStep = 8, -- more sparks per crit tier above 1
		sparkEcho = 4, -- echo, multi-strike and cleave hits
		sparkBoss = 10,
		sparkDrag = NumberRange.new(5, 10),
		sparkRotation = NumberRange.new(0, 360),
		sparkZOffset = 1.5,
		sparkSpeed = NumberRange.new(16, 30),
		sparkSize = NumberSequence.new(0.7, 0),
		sparkLife = NumberRange.new(0.2, 0.4),
		sparkDarkColor = Color3.fromRGB(25, 20, 30),
		streakPoolSize = 4,
		streakCount = 3,
		streakSpeed = NumberRange.new(60, 90),
		streakLife = NumberRange.new(0.12, 0.2),
		streakSize = NumberSequence.new(0.5, 0),
		streakSpread = 6,
			streakDarkColor = Color3.fromRGB(25, 20, 30),
	},
	cutParticles = 8,
	critParticles = 18,
	maxEmitters = 40,
	particleLifetime = NumberRange.new(0.25, 0.45),
	particleSpeed = NumberRange.new(8, 14),
	particleSpread = Vector2.new(60, 60),
	particleAccel = Vector3.new(0, -40, 0),
	particleSize = NumberSequence.new(0.5, 0),
	anchorSize = Vector3.new(0.2, 0.2, 0.2),
	orbsPerKill = 3,
	orbPoolSize = 36,
	columnFxHeightFrac = 0.6, -- of the tallest vine blade
	-- Coins fly on screen, from the cut column to the HUD coin counter.
	coinPx = 18,
	coinStrokePx = 2,
	coinFlightS = NumberRange.new(0.35, 0.5),
	coinArcPx = 90, -- height of the arc above the straight path
	coinSpreadPx = 60, -- sideways spread between coins of one kill
	coinsPerS = 8, -- above this, kills merge into one bigger coin
	coinBatchScale = 1.6,
	bankCoins = 16,
	bankStaggerS = 0.02,
	bankArcPx = 160,
	bankSpreadPx = 260,
	bankRollS = 0.8,
	-- Upgrade purchase: sparkle burst and card punch.
	sparklePoolSize = 24,
	sparklesPerBuy = 12,
	sparklePx = 10,
	sparkleS = 0.45,
	sparkleDistancePx = NumberRange.new(40, 90),
	cardPunchS = 0.25,
	cardPunchScale = 0.08,
	-- Boss hit: a small white flash on the weak point and a low shake.
	bossShakeStuds = 0.45,
	bossShakeS = 0.1,
	bossFlashS = 0.08,
	bossFlashStuds = 2,
	bossFlashZ = 4.2, -- in front of the mesh boss (hazardsLook.bossMeshFrontZ)
	bossFlashTransparency = 0.25,
	-- Coins: arc control point for the bezier (0.25 = 25% from start toward HUD).
	coinArcControl = 0.25,
	-- Bank payout: arc spread multiplier range.
	bankArcSpreadMin = 0.4,
	bankArcSpreadMax = 1,
	-- Sparkle: diamond rotation.
	sparkleRotation = 45,
	-- Low Spore: red screen edges, slow pulse (static under reduced motion).
	vignetteDepthScale = 0.16,
	vignettePulseHz = 1,
	vignetteTransparency = NumberRange.new(0.45, 0.75),
	dmgPoolSize = 24,
	dmgTextPx = 18,
	dmgFloatStudsS = 1.5,
	dmgLifeS = 0.55,
	critDmgScale = 1.35,
	dmgBladeScale = 0.04, -- per Blade level
	dmgBladeScaleMax = 0.4,
	dmgMaxDistanceStuds = 60,
	dmgGuiSize = UDim2.fromOffset(180, 64),
	dmgPopFrom = 0.4,
	dmgPopPeak = 1.3,
	critPopPeak = 1.6,
	-- Per crit tier above 1: added to the number's size scale and pop peak.
	critTierSizeStep = 0.2,
	critTierPopStep = 0.25,
	-- Extra server hits the client did not predict (Fx): smaller number, dropped below the main one.
	echoTextScale = 0.9,
	echoOffsetStuds = Vector3.new(0, -1.5, 0),
	echoPredictS = 2, -- a predicted hit the server never confirmed is forgotten after this
	dmgPopInS = 0.08,
	dmgPopOutS = 0.1,
	dmgFadeStartS = 0.35,
	critFlashS = 0.12,
	-- Damage text by server critTier: 0 none, 1 crit, 2 overcrit, 3 double overcrit and above.
	critTierColors = {
		Color3.fromHex("#FFFFFF"),
		Color3.fromHex("#FFE14D"),
		Color3.fromHex("#FF8C1A"),
		Color3.fromHex("#FF3B30"),
	},
}

-- HUD combo badge: shown from minShow kills, fading over the last fadeS of the server's combo window.
Theme.combo = {
	minShow = 5,
	textPx = 20,
	fadeS = 1,
}

-- Hero auras (HeroAura): pooled rigs; emitterCap and highlightCap are global across all auras.
local function vAlpha(mid)
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, mid), NumberSequenceKeypoint.new(1, 1) })
end
local EmitterShape = Enum.ParticleEmitterShape
local EmitterStyle = Enum.ParticleEmitterShapeStyle
local Orientation = Enum.ParticleOrientation
Theme.aura = {
	poolSize = 10, -- rigs; the emitter cap is the tighter limit
	emitterCap = 16,
	highlightCap = 12,
	otherRangeStuds = 60, -- other players' auras show only this close to the camera
	refreshS = 0.25,
	rigSizeStuds = Vector3.new(3.5, 4.5, 3.5), -- emitter shapes scale with this part
	charDropStuds = 3, -- HumanoidRootPart centre to the feet
	beamTopStuds = 2.4, -- HumanoidRootPart centre to the beams' top end
	lightEmission = 1,
	vAlpha = vAlpha(0.35),
	-- Rate x Lifetime = particles alive: motes 8, ring 6, streaks 6.
	body = {
		rate = 5, life = NumberRange.new(1.2, 1.8), speed = NumberRange.new(1.5, 2.5), spread = Vector2.new(15, 15),
		size = NumberSequence.new(0.25, 0.1), shape = EmitterShape.Cylinder, shapeStyle = EmitterStyle.Volume,
		orientation = Orientation.FacingCamera,
	},
	ring = {
		rate = 12, life = NumberRange.new(0.5), speed = NumberRange.new(0.01), spread = Vector2.zero,
		size = NumberSequence.new(0.4, 0.2), shape = EmitterShape.Disc, shapeStyle = EmitterStyle.Surface,
		orientation = Orientation.VelocityPerpendicular,
	},
	streak = {
		rate = 4, life = NumberRange.new(1, 1.5), speed = NumberRange.new(3, 5), spread = Vector2.new(5, 5),
		size = NumberSequence.new(0.35, 0.1), shape = EmitterShape.Disc, shapeStyle = EmitterStyle.Volume,
		orientation = Orientation.FacingCameraWorldUp,
	},
	beam = { width = 0.3, curveStuds = 1.6, segments = 12, spinRadPerS = 2, alpha = vAlpha(0.4) },
	highlight = { fillAlphaMin = 0.8, fillAlphaMax = 0.93, outlineAlpha = 0.6, pulseHz = 0.6 },
	tiers = {
		motes = { emitters = { "body" } },
		ring = { emitters = { "ring", "streak" } },
		layered = { emitters = { "body", "ring" }, beams = true, highlight = true },
	},
}

-- Vine clumps and sliced-off tops; read by LaneView. The swing look is HeroSwingVfx + CombatFx.
Theme.vines = {
	maxPooledParts = 200, -- clumps + stubble + debris
	-- One entry per blade: x is a fraction of the column width, z in studs (all different, so faces never overlap).
	blades = {
		{ x = -0.33, z = -0.55, lean = 0.22 },
		{ x = -0.11, z = 0.35, lean = -0.1 },
		{ x = 0.12, z = -0.15, lean = 0.12 },
		{ x = 0.34, z = 0.65, lean = -0.24 },
	},
	bladeWidth = 0.75,
	bladeShade = 0.15, -- every other blade this much darker
	bladeDepth = 0.3,
	minHeight = 2,
	maxHeight = 4.5,
	heightSteps = 6,
	regrowScale = 0.65,
	tipSize = Vector3.new(0.4, 0.5, 0.4),
	tipWhiten = 0.15,
	tipDepthWhiten = 0.45, -- added across one zone
	stubbleHeight = 0.2, -- below the uncut blades
	stubbleWidthFrac = 1, -- of the column width: touching slabs leave no gaps (only side faces meet)
	stubbleDepth = 1.6,
	stubbleGroundBlend = 0.4,
	stubbleDarken = 0.35, -- toward black: reads as cut, natural grass
	debrisCount = 24,
	debrisHeightFrac = 0.45, -- of the blade that is sliced off
	debrisLifeS = NumberRange.new(0.4, 0.6),
	debrisBackStudsS = NumberRange.new(4, 11),
	debrisUpStudsS = NumberRange.new(12, 22),
	debrisSpinRadS = NumberRange.new(8, 18),
	debrisGravityStudsS2 = 70,
}

-- Hazards, Gem pods and the zone boss (studs, radians); read by LaneView.
-- A piece is one Part relative to its group's origin. color: a Color3, or a zone palette key (boss only).
-- Everything stays within |z| <= 2: the side camera sits at +z.
local function box(x, y, z, sx, sy, sz, color, rz)
	return { pos = Vector3.new(x, y, z), size = Vector3.new(sx, sy, sz), color = color, angles = Vector3.new(0, 0, rz or 0) }
end

local function neon(piece)
	piece.neon = true
	return piece
end

local function ball(x, y, z, d, color)
	local piece = box(x, y, z, d, d, d, color)
	piece.ball = true
	return piece
end

local CRIMSON = Color3.fromHex("#FF3755")
local DARK_CRIMSON = Color3.fromHex("#8A0F2B")
local AMBER = Color3.fromHex("#FF821E")
local STEM = Color3.fromHex("#4A2E1A")
local GEM = Color3.fromHex("#3CE1FF")
local GEM_SPARK = Color3.fromHex("#B5F3FF")
local TOOTH = Color3.fromHex("#F4EFD8")
local MOUTH = Color3.fromHex("#5A0A1E")
local PUPIL = Color3.fromHex("#14060A")

-- Thorn wave: origin is the middle of the rolling ball (half of thorn_height_studs above ground).
local wave = {
	ball(0, 0, 0, 1.7, DARK_CRIMSON),
	ball(0.45, 0.3, 0.6, 0.9, CRIMSON),
	ball(-0.4, -0.35, -0.6, 0.9, CRIMSON),
}
for i = 1, 8 do
	local a = i * math.pi / 4
	local z = if i % 2 == 0 then 0.45 else -0.45
	table.insert(wave, neon(box(-math.sin(a) * 0.75, math.cos(a) * 0.75, z, 0.35, 1, 0.35, CRIMSON, a)))
end

-- Hanging thorn: origin is the lowest tip (hanging_height_studs).
local hanging = {
	box(0, 8, 0, 0.5, 12, 0.5, STEM),
	ball(0, 2.1, 0, 2.2, AMBER),
	neon(box(0, 0.7, 0.3, 0.45, 1.4, 0.45, AMBER)),
	neon(box(-1.1, 1.2, -0.3, 0.45, 1.6, 0.45, AMBER, -0.75)),
	neon(box(1.1, 1.2, -0.35, 0.45, 1.6, 0.45, AMBER, 0.75)),
	neon(box(-1.6, 2.3, 0.35, 0.4, 1.5, 0.4, AMBER, 1.55)),
	neon(box(1.6, 2.3, 0.4, 0.4, 1.5, 0.4, AMBER, -1.55)),
	neon(box(-0.7, 5, 0.1, 0.3, 1.2, 0.3, AMBER, 1.1)),
	neon(box(0.7, 6.5, -0.1, 0.3, 1.2, 0.3, AMBER, -1.1)),
}

-- Gem pod: origin is the gem's middle.
local gem = {
	neon(box(0, 0, 0, 1.5, 1.5, 1.5, GEM)),
	neon(box(1.6, 0.5, 0, 0.3, 0.3, 0.3, GEM_SPARK, 0.8)),
	neon(box(-0.8, -0.2, 1.4, 0.3, 0.3, 0.3, GEM_SPARK, 0.8)),
	neon(box(-0.8, 0.9, -1.4, 0.3, 0.3, 0.3, GEM_SPARK, 0.8)),
}
gem[1].angles = Vector3.new(math.rad(45), 0, math.rad(35))

-- Zone boss plant: origin is the foot of the boss wall face; +x is behind the wall, so it faces -x.
local boss = {
	-- roots
	box(1, 0.7, 1.2, 0.9, 3, 0.8, "vines", 1.25),
	box(6, 0.7, 1.1, 0.9, 3, 0.8, "vines", -1.25),
	box(2.5, 0.5, -1.3, 0.9, 3.4, 0.8, "vines", 1.4),
	box(5, 0.5, -1.4, 0.9, 3.4, 0.8, "vines", -1.4),
	-- body, belly, bulb collar, neck, head, jaw, mouth
	box(3.5, 4, 0, 5, 7, 3.6, "ground"),
	box(1, 3.8, 0, 0.9, 4.6, 3, "vines"),
	box(0.7, 4, 0, 0.45, 2.4, 2.4, "accent"),
	box(3.5, 8, 0, 2.8, 2.5, 2.8, "vines"),
	box(3.2, 12.2, 0, 6, 3.5, 3.7, "ground"),
	box(3, 8.7, 0, 5.6, 1.6, 3.4, "ground"),
	box(3.8, 9.9, 0, 3.6, 1.6, 3.1, MOUTH),
	-- eyes, pupils, angry brows
	ball(1.7, 12.6, 1.35, 1.1, TOOTH),
	ball(3.6, 12.6, 1.35, 1.1, TOOTH),
	ball(1.45, 12.55, 1.75, 0.5, PUPIL),
	ball(3.35, 12.55, 1.75, 0.5, PUPIL),
	box(1.7, 13.4, 1.88, 1.5, 0.35, 0.2, PUPIL, -0.35),
	box(3.6, 13.4, 1.9, 1.5, 0.35, 0.2, PUPIL, 0.35),
	-- leaf crown
	box(1, 14.4, -0.9, 0.9, 2.8, 0.4, "vines", 0.9),
	box(2, 15, 0.4, 0.9, 2.8, 0.4, "accent", 0.45),
	box(3.2, 15.4, -0.4, 0.9, 3, 0.4, "vines", 0),
	box(4.4, 15, 0.8, 0.9, 2.8, 0.4, "accent", -0.45),
	box(5.5, 14.4, -0.1, 0.9, 2.8, 0.4, "vines", -0.9),
	box(2.6, 14.5, -1.4, 0.9, 2.4, 0.4, "accent", 0.2),
	box(4, 14.5, 1.4, 0.9, 2.4, 0.4, "vines", -0.25),
	-- vine arms and claws
	box(0.8, 5.5, 1.5, 0.6, 4, 0.6, "vines", 0.9),
	neon(ball(-0.8, 6.8, 1.5, 0.9, "accent")),
	box(6, 5.5, -1.5, 0.6, 4, 0.6, "vines", -0.8),
	neon(ball(7.4, 6.9, -1.5, 0.9, "accent")),
}
-- teeth: four upper (hanging from the head) and four lower (on the jaw)
for i = 0, 3 do
	table.insert(boss, box(0.7 + i * 1.1, 10.35, 1.83, 0.5, 0.5, 0.2, TOOTH, math.pi / 4))
	table.insert(boss, box(1.2 + i * 1.1, 9.55, 1.76, 0.5, 0.5, 0.2, TOOTH, math.pi / 4))
end

Theme.hazardsLook = {
	bossBarY = 13.5, -- studs above the ground, over the boss head and below the HUD top bar
	bossBarSize = UDim2.fromScale(8, 0.7), -- studs, like the plot labels (AlwaysOnTop pixel billboards did not render)
	wave = wave,
	wavePool = 4,
	waveCullBehindM = 20, -- waves this far behind the player are off screen and give their parts back
	warnSize = Vector3.new(6, 0.4, 3.8),
	warnColor = CRIMSON,
	warnFlashHz = 8,
	warnDimTransparency = 0.7,
	hanging = hanging,
	hangingPool = 4,
	hangingSwayRad = 0.05,
	hangingSwayRadS = 2,
	hangingPivotY = 14,
	shadowHeight = 0.1,
	shadowDepth = 3.6,
	shadowColor = Color3.fromHex("#12070A"),
	shadowTransparency = 0.35,
	gem = gem,
	gemColor = GEM,
	gemPool = 5,
	gemCenterY = 1.2, -- above pods.height_studs
	gemBobStuds = 0.35,
	gemBobRadS = 2,
	gemSpinRadS = 1.2,
	gemMeshOffset = CFrame.new(0, -1, 0), -- Assets.Pickups.GemPod has a bottom-centre pivot, 2 studs tall
	gemAssetWaitS = 5, -- before the cube gem is used
	boss = boss,
	bossAssetWaitS = 5, -- for Assets.Bosses before the box boss is used
	bossMeshOffset = Vector3.new(3.5, 0, 0), -- from the wall foot to the box body's centre, so the mesh stays behind the wall
	bossMeshFrontZ = 4.2, -- template is 7.7 studs deep
	bossMeshBarY = 13.5, -- across the head top: 16 sat behind the HUD top bar (screenshot 2026-12-23)
	bossMaxParts = 40, -- pieces plus the weak-point bulb
	bulbDiameter = 1.6,
	bulbPulseRadS = 9,
	bulbPulseOpen = 0.25, -- size fraction
	bulbPulseClosed = 0.08,
	deathBursts = {
		Vector3.new(1, 4, 0),
		Vector3.new(4, 2, 0),
		Vector3.new(4, 7, 0),
		Vector3.new(1, 10, 0),
		Vector3.new(5, 12, 0),
		Vector3.new(2, 14, 0),
	},
}

return Theme
