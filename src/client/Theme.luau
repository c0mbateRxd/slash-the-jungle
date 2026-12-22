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
	rarity = {
		Rare = Color3.fromHex("#3B82F6"),
		Epic = Color3.fromHex("#A855F7"),
		Legendary = Color3.fromHex("#F5B700"),
		Mythic = Color3.fromHex("#EF4444"),
	},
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
}

Theme.world = {
	cameraFovDeg = 50,
	floorBottomFrac = 0.18,
	jumpDeadzoneY = 11,
	narrowAspectRef = 1.25,
	narrowAspectMaxScale = 1.85,
	backdropZ = { -20, -45, -80 },
	backdropZStagger = 0.35, -- studs each zone's backdrop sits behind the previous one (anti z-fighting)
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
	zoneTweenS = 0.6,
	ccBase = {
		saturation = 0.2,
		contrast = 0.08,
		brightness = 0.02,
	},
	bloom = {
		threshold = 1.0,
		intensity = 0.4,
		size = 18,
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

-- Combat juice (GDD 17); read by Fx.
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
	shakeYFreqRatio = 1.3, -- Y runs faster than X so the shake is not a straight diagonal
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
	orbArcDeg = 30,
	orbArcCenterDeg = 90, -- straight up
	columnFxHeightFrac = 0.6, -- of the tallest vine blade
	orbArcRadiusStuds = 2.5,
	orbAccelStudsS2 = 50,
	orbBobS = 0.25,
	orbBobStuds = 0.4,
	orbReachStuds = 1.5,
	orbSize = Vector3.new(0.6, 0.6, 0.6),
	dmgPoolSize = 24,
	dmgTextPx = 18,
	dmgFloatStudsS = 1.5,
	dmgLifeS = 0.55,
	critDmgScale = 1.35,
	dmgBladeScale = 0.04, -- per Blade level
	dmgBladeScaleMax = 0.4,
	dmgMaxDistanceStuds = 60,
	dmgGuiSize = UDim2.fromOffset(120, 36),
}

-- Vine clumps, sliced-off tops and the swing sweep; read by LaneView.
Theme.vines = {
	maxPooledParts = 200, -- clumps + stubble + debris + sweep
	-- One entry per blade: x is a fraction of the column width, z in studs (all different, so faces never overlap).
	blades = {
		{ x = -0.33, z = -0.55, lean = 0.22 },
		{ x = -0.11, z = 0.35, lean = -0.1 },
		{ x = 0.12, z = -0.15, lean = 0.12 },
		{ x = 0.34, z = 0.65, lean = -0.24 },
	},
	bladeWidth = 0.5,
	bladeDepth = 0.3,
	minHeight = 2,
	maxHeight = 4.5,
	heightSteps = 6,
	regrowScale = 0.65,
	tipSize = Vector3.new(0.4, 0.5, 0.4),
	tipWhiten = 0.15,
	tipDepthWhiten = 0.45, -- added across one zone
	stubbleHeight = 0.4,
	stubbleWidthFrac = 0.9, -- of the column width; the gap keeps neighbours from z-fighting
	stubbleDepth = 1.6,
	stubbleGroundBlend = 0.5,
	debrisCount = 24,
	debrisHeightFrac = 0.45, -- of the blade that is sliced off
	debrisLifeS = NumberRange.new(0.4, 0.6),
	debrisBackStudsS = NumberRange.new(4, 11),
	debrisUpStudsS = NumberRange.new(12, 22),
	debrisSpinRadS = NumberRange.new(8, 18),
	debrisGravityStudsS2 = 70,
	sweepS = 0.14,
	sweepThickness = 0.25,
	sweepDepth = 0.1,
	sweepZ = 1.4, -- must stay under 2 (side camera)
	sweepFromY = 4.2,
	sweepToY = 0.8,
	sweepAngleRad = 0.18,
	sweepColor = Color3.fromHex("#FFFFFF"),
}

return Theme
