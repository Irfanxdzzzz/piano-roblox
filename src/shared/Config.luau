--!strict
--[[
	Config.luau
	Configuration, palettes, landmark coordinates, and constants
	for the Golden Hour (Genshin-inspired) 3-Zone exploration world (Revision 1).
]]

local Config = {}

-- Deterministic seed for procedural generation
Config.SEED = 20261120

-- Map Dimensions & Bounds (Aligned to 64-stud chunk boundaries for smooth terrain)
Config.BOUNDS = {
	MinX = -480,
	MaxX = 544,
	MinZ = -448,
	MaxZ = 448,
	CellSizeX = 16.0,
	CellSizeZ = 16.0,
}

-- Smooth Terrain & HD Water configuration (Revision 2 & 3)
Config.TERRAIN = {
	Decoration = true,
	-- Clearer, deeper teal water: you can see the sand shelf near the shore,
	-- calmer waves, full sky reflection.
	WaterColor = Color3.fromRGB(28, 104, 120),
	WaterReflectance = 1.0,
	WaterTransparency = 0.62,
	WaterWaveSize = 0.1,
	WaterWaveSpeed = 6.0,
	Resolution = 4,
	MinY = -16,
	MaxY = 80,
	ChunkSize = 64, -- 16 voxels x 4 studs
	ChunkVoxelsX = 16,
	ChunkVoxelsZ = 16,
}

-- Golden-hour lighting constants (approved in v49, preserved)
Config.LIGHTING = {
	ClockTime = 17.8,
	GeographicLatitude = 38,
	Brightness = 3.2,
	GlobalShadows = true,
	Ambient = Color3.fromRGB(124, 108, 101),
	OutdoorAmbient = Color3.fromRGB(214, 166, 125),
	ColorShift_Top = Color3.fromRGB(255, 226, 178),
	ColorShift_Bottom = Color3.fromRGB(126, 84, 73),
	FogColor = Color3.fromRGB(244, 170, 116),
	FogStart = 135,
	FogEnd = 1050,
	EnvironmentDiffuseScale = 0.65,
	EnvironmentSpecularScale = 0.65,
	ExposureCompensation = 0.35,
}

-- Atmosphere properties
Config.ATMOSPHERE = {
	Density = 0.18,
	Offset = 0.18,
	Color = Color3.fromRGB(255, 180, 118),
	Decay = Color3.fromRGB(174, 91, 75),
	Glare = 0.58,
	Haze = 0.8,
}

-- Post-processing effects
Config.BLOOM = {
	Intensity = 0.58,
	Size = 28,
	Threshold = 1.0,
}

Config.SUN_RAYS = {
	Intensity = 0.3,
	Spread = 0.9,
}

Config.COLOR_CORRECTION = {
	Brightness = 0.08,
	Contrast = 0.1,
	Saturation = 0.18,
	TintColor = Color3.fromRGB(255, 235, 214),
}

-- Shared piano note table. These are the only audio assets used by the map.
Config.PIANO_NOTES = {
	{ Name = "C4", SoundId = "rbxassetid://71918623584149" },
	{ Name = "C#4", SoundId = "rbxassetid://83221164512278" },
	{ Name = "D4", SoundId = "rbxassetid://126380874190366" },
	{ Name = "D#4", SoundId = "rbxassetid://136491229069168" },
	{ Name = "E4", SoundId = "rbxassetid://95961629211458" },
	{ Name = "F4", SoundId = "rbxassetid://107265913128797" },
	{ Name = "F#4", SoundId = "rbxassetid://138216152737448" },
	{ Name = "G4", SoundId = "rbxassetid://91180356338216" },
	{ Name = "G#4", SoundId = "rbxassetid://131684339810654" },
	{ Name = "A4", SoundId = "rbxassetid://79460460699728" },
	{ Name = "A#4", SoundId = "rbxassetid://127439020245060" },
	{ Name = "B4", SoundId = "rbxassetid://107638573043354" },
	{ Name = "C5", SoundId = "rbxassetid://78882214597871" },
}

-- Background music. Put Roblox audio asset ids here (rbxassetid://...) to
-- play your own tracks in a loop. While this list is empty the game plays a
-- calm gamelan-style melody built from the piano notes above.
-- Each track: { Id = "rbxassetid://<number>", Title = "...", Artist = "..." }
Config.MUSIC = {
	Tracks = {
		{ Id = "rbxassetid://87536123803949", Title = "Felt", Artist = "Claire" },
	} :: { { Id: string, Title: string, Artist: string? } },
	Volume = 0.35,
}

-- Key Landmark Positions across the 3 Zones
Config.POSITIONS = {
	-- Zone A: Sunset Meadow Valley
	SpawnHill = Vector3.new(0, 52, 260),
	Bridge = Vector3.new(-40, 11, -15),
	RiverCenter = Vector3.new(-40, 8, -15),
	Windmill = Vector3.new(-240, 42, 60),

	-- Zone B: Lakeside & Shoreline
	LakeCenter = Vector3.new(250, 8.0, 160),
	LakeRadiusX = 115,
	LakeRadiusZ = 95,
	WaterLevel = 8.0,
	LakesideDock = Vector3.new(155, 9, 145),
	LakesidePavilion = Vector3.new(260, 12.5, 35),

	-- Zone C: Highland Ridge & Ancient Ruins & Cathedral
	Ruins = Vector3.new(120, 50, -280),
	RuinsWatchtower = Vector3.new(180, 60, -330),
	HighlandVista = Vector3.new(40, 54, -310),
	Cathedral = Vector3.new(270, 38.0, -100), -- Old Gothic Cathedral terrace overlooking lake

	-- Distant Sky Islands
	FloatingIsland1 = Vector3.new(140, 160, -380),
	FloatingIsland2 = Vector3.new(-260, 185, -420),
	-- Kept over the island: the old (310, -450) spot hung past the north coast.
	FloatingIsland3 = Vector3.new(320, 170, -400),
}

-- Island coastline & surrounding sea. The playable land used to stop in a
-- vertical cut at BOUNDS with nothing around it, so the mountain ring and
-- everything past the edge stood in empty void. The heightfield now sinks
-- into a sea over the outer CoastWidth studs (rounded corners, noisy shore)
-- and terrain water fills everything out to the mountain ring.
Config.ISLAND = {
	CoastWidth = 52, -- studs over which the land slopes down into the sea
	CoastNoise = 10, -- +/- studs of irregularity along the shoreline
	CornerRadius = 96, -- rounded island corners
	SeabedY = -7, -- heightfield target at the shore line
}

Config.OCEAN = {
	Extent = 2048, -- sea covers (far enough that its edge sits inside the haze) X/Z in [-Extent, Extent] (32-stud aligned)
	FloorTop = -8, -- sand seabed below the open sea
	BoundaryInset = 16, -- invisible wall this far inside the sea edge
}

-- Values measured on the server while the world is generated (for example
-- the real height of the spawn plaza). Filled in by TerrainBuilder.
Config.RUNTIME = {} :: { [string]: number }

-- Aesthetic Genshin-inspired Color Palettes with Continuous Gradients
Config.PALETTES = {
	-- Ground & Terrain Blending Palette
	SandWet = Color3.fromRGB(182, 162, 128),
	SandDry = Color3.fromRGB(212, 194, 156),
	GrassValleyLush = Color3.fromRGB(108, 168, 64),
	GrassValleyLight = Color3.fromRGB(132, 185, 72),
	GrassGolden = Color3.fromRGB(158, 186, 76),
	GrassHighland = Color3.fromRGB(124, 152, 70),
	HighlandStone = Color3.fromRGB(146, 138, 122),
	CliffRock = Color3.fromRGB(132, 122, 114),
	CliffRockDark = Color3.fromRGB(110, 102, 96),

	-- Additional Meadow Shades
	GrassLush = Color3.fromRGB(114, 172, 66),
	GrassDeep = Color3.fromRGB(86, 142, 54),
	GrassSunlit = Color3.fromRGB(138, 188, 76),

	-- Stone & Minerals
	StoneAncient = Color3.fromRGB(188, 182, 172),
	StoneWeathered = Color3.fromRGB(155, 150, 142),
	StoneDark = Color3.fromRGB(115, 110, 105),
	StoneMossy = Color3.fromRGB(135, 148, 120),
	StoneCliff = Color3.fromRGB(140, 125, 118),
	MountainDusk = Color3.fromRGB(145, 122, 132),
	MountainDuskDark = Color3.fromRGB(125, 105, 118),

	-- Wood & Timber
	WoodTrunk = Color3.fromRGB(115, 80, 50),
	WoodBirch = Color3.fromRGB(230, 224, 214),
	WoodPlank = Color3.fromRGB(145, 100, 65),
	WoodWarm = Color3.fromRGB(165, 115, 75),
	WoodDark = Color3.fromRGB(92, 60, 38),
	WoodBeamDark = Color3.fromRGB(78, 50, 32),

	-- Architecture & Windmill & Pavilion
	PlasterCream = Color3.fromRGB(238, 226, 202),
	RoofTerracotta = Color3.fromRGB(156, 74, 52),
	RoofTerracottaLight = Color3.fromRGB(175, 88, 62),
	CanvasSail = Color3.fromRGB(242, 236, 224),

	-- Farmstead & Beach Props
	HayGold = Color3.fromRGB(214, 178, 92),
	HayGoldDark = Color3.fromRGB(168, 132, 62),
	BlanketRose = Color3.fromRGB(214, 138, 126),
	BlanketCream = Color3.fromRGB(244, 232, 210),
	CushionSand = Color3.fromRGB(232, 208, 168),
	TerracottaPot = Color3.fromRGB(186, 104, 74),
	SoilDark = Color3.fromRGB(74, 54, 38),

	-- Water & Shore
	WaterSurface = Color3.fromRGB(54, 156, 182),
	WaterDeep = Color3.fromRGB(40, 116, 146),
	WaterLilyGreen = Color3.fromRGB(55, 118, 55),
	WaterLilyFlower = Color3.fromRGB(245, 185, 205),
	ReedStem = Color3.fromRGB(110, 148, 62),
	ReedHead = Color3.fromRGB(95, 62, 40),
	RiverSand = Color3.fromRGB(202, 184, 150),
	RiverPebble = Color3.fromRGB(138, 134, 128),

	-- Foliage Warm Sunset Harmonious Palette
	FoliageOakLush = Color3.fromRGB(98, 158, 62),
	FoliageOakGolden = Color3.fromRGB(138, 172, 68),
	FoliageOakWarmOlive = Color3.fromRGB(122, 162, 58),
	FoliageBirchAmber = Color3.fromRGB(245, 185, 75),
	FoliageBirchPeach = Color3.fromRGB(240, 145, 85),
	FoliageBirchGold = Color3.fromRGB(248, 205, 85),
	FoliagePineForest = Color3.fromRGB(46, 90, 44),
	FoliagePineOlive = Color3.fromRGB(60, 102, 50),
	FoliagePineShadow = Color3.fromRGB(29, 61, 38),
	FoliagePineSunlit = Color3.fromRGB(82, 124, 54),
	FoliageWillowAmber = Color3.fromRGB(215, 175, 72),
	FoliageWillowGolden = Color3.fromRGB(172, 192, 75),
	FoliageWillowShadow = Color3.fromRGB(126, 139, 57),

	-- Bush & Shrub Palette
	BushLush = Color3.fromRGB(105, 162, 65),
	BushGolden = Color3.fromRGB(142, 175, 70),
	BushOlive = Color3.fromRGB(118, 148, 58),

	-- Wildflowers
	FlowerCeciliaWhite = Color3.fromRGB(246, 250, 255),
	FlowerCeciliaCyan = Color3.fromRGB(172, 235, 252),
	FlowerDandelionYellow = Color3.fromRGB(255, 224, 60),
	FlowerSweetOrange = Color3.fromRGB(255, 180, 50),
	FlowerAsterCoral = Color3.fromRGB(246, 122, 136),
	FlowerAsterLilac = Color3.fromRGB(216, 152, 226),

	-- Lighting & Magic Glow
	GlowLantern = Color3.fromRGB(255, 195, 110),
	GlowEmber = Color3.fromRGB(255, 120, 40),
	GlowFirefly = Color3.fromRGB(230, 255, 120),
	GlowRuneCyan = Color3.fromRGB(125, 225, 255),
	GlowRuneAmber = Color3.fromRGB(255, 210, 130),
	RoseWindowGlass = Color3.fromRGB(255, 195, 95),
	WindowAmber = Color3.fromRGB(255, 185, 80),
}

return Config
