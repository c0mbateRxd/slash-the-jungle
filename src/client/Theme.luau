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

return Theme
