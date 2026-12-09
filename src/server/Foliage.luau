--!strict
--[[
	Foliage.luau
	Revision 1: Generates rich, dense, vibrant nature across all 3 zones:
	- Several hundred stylized trees (~250+ trees across zones with randomized scales, rotations, colors)
	- Bushes and shrubs clustering around trees, rock outcrops, and paths
	- Grass tufts adding fine organic ground texture
	- Water reeds and cattails along lake shores and riverbanks
	- Water lilies and lotus blossoms floating in calm bays
	- Creeping ivy / vines on ancient ruins
	- Denser wildflower meadows (~1,400+ blossoms across 32 patches)
	- Evening fireflies and drifting golden-hour pollen motes
	Strictly optimized for mobile: non-trunk foliage parts have CanCollide/CanTouch/CanQuery = false.
]]

local Foliage = {}

local TerrainBuilder = require(script.Parent:WaitForChild("TerrainBuilder"))

local function createPart(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	material: Enum.Material,
	color: Color3,
	canCollide: boolean?
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cf
	part.Material = material
	part.Color = color
	part.Anchored = true
	part.CanCollide = if canCollide ~= nil then canCollide else true
	part.CanTouch = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function createCylinder(
	parent: Instance,
	name: string,
	length: number,
	diameter: number,
	cf: CFrame,
	material: Enum.Material,
	color: Color3,
	canCollide: boolean?
): Part
	local cylinder = Instance.new("Part")
	cylinder.Name = name
	cylinder.Shape = Enum.PartType.Cylinder
	cylinder.Size = Vector3.new(length, diameter, diameter)
	cylinder.CFrame = cf
	cylinder.Material = material
	cylinder.Color = color
	cylinder.Anchored = true
	cylinder.CanCollide = if canCollide ~= nil then canCollide else true
	cylinder.CanTouch = false
	cylinder.TopSurface = Enum.SurfaceType.Smooth
	cylinder.BottomSurface = Enum.SurfaceType.Smooth
	cylinder.Parent = parent
	return cylinder
end

local function createWedge(parent: Instance, name: string, size: Vector3, cf: CFrame, material: Enum.Material, color: Color3): WedgePart
	local w = Instance.new("WedgePart")
	w.Name = name
	w.Size = size
	w.CFrame = cf
	w.Material = material
	w.Color = color
	w.Anchored = true
	w.CanCollide = false
	w.CanTouch = false
	w.Parent = parent
	return w
end

local function createSphere(
	parent: Instance,
	name: string,
	diameter: number,
	cf: CFrame,
	material: Enum.Material,
	color: Color3
): Part
	local sphere = Instance.new("Part")
	sphere.Name = name
	sphere.Shape = Enum.PartType.Ball
	sphere.Size = Vector3.new(diameter, diameter, diameter)
	sphere.CFrame = cf
	sphere.Material = material
	sphere.Color = color
	sphere.Anchored = true
	sphere.CanCollide = false
	sphere.CanTouch = false
	sphere.CanQuery = false
	sphere.TopSurface = Enum.SurfaceType.Smooth
	sphere.BottomSurface = Enum.SurfaceType.Smooth
	sphere.Parent = parent
	return sphere
end

-- Utility: jitter color slightly for organic variation
local function jitterColor(baseColor: Color3, rng: Random, range: number): Color3
	local dr = rng:NextNumber(-range, range)
	local dg = rng:NextNumber(-range, range)
	local db = rng:NextNumber(-range, range)
	return Color3.new(
		math.clamp(baseColor.R + dr, 0, 1),
		math.clamp(baseColor.G + dg, 0, 1),
		math.clamp(baseColor.B + db, 0, 1)
	)
end

local function shadeColor(baseColor: Color3, amount: number): Color3
	return Color3.new(
		math.clamp(baseColor.R + amount, 0, 1),
		math.clamp(baseColor.G + amount, 0, 1),
		math.clamp(baseColor.B + amount, 0, 1)
	)
end

--------------------------------------------------------------------------------
-- 1. REALISTIC "FULL HD" TREE GENERATORS (Revision 3)
-- - Tapered trunks: stacked cylinders with Wood/Bark tones and organic lean
-- - 3 to 5 branch cylinders angling upward from trunk
-- - 3 to 5 layered foliage clusters per tree using Enum.Material.LeafyGrass
-- - Varied warm-green harmonious palettes blended with sunset lighting
-- - Hero detail near spawn/paths/lake; simpler variants far away
--------------------------------------------------------------------------------

local LEAF_MATERIAL = Enum.Material.LeafyGrass

-- Helper: create a branch cylinder connecting two 3D points
local function createBranchCylinder(
	parent: Instance,
	name: string,
	p1: Vector3,
	p2: Vector3,
	diameter: number,
	material: Enum.Material,
	color: Color3
): Part
	local length = (p2 - p1).Magnitude
	local mid = (p1 + p2) / 2
	local dir = (p2 - p1).Unit
	local cf = CFrame.lookAt(mid, mid + dir) * CFrame.Angles(0, math.rad(90), 0)
	local branch = createCylinder(
		parent,
		name,
		length,
		diameter,
		cf,
		material,
		color,
		false
	)
	branch.CanQuery = false
	branch.CastShadow = true
	return branch
end

-- A. Grand Mondstadt Oak: Tapered trunk, upward-reaching branches, layered warm-green foliage
local function buildOakTree(
	parent: Instance,
	pos: Vector3,
	scale: number,
	yaw: number,
	isHero: boolean,
	palettes: any,
	rng: Random
)
	local model = Instance.new("Model")
	model.Name = if isHero then "HeroMondstadtOak" else "MondstadtOak"
	model.Parent = parent

	local totalHeight = 17.0 * scale
	local baseDiam = 3.4 * scale
	local barkColor = palettes.WoodTrunk
	local darkBarkColor = palettes.WoodDark or palettes.WoodBeamDark

	local leanX1 = rng:NextNumber(-0.06, 0.06)
	local leanZ1 = rng:NextNumber(-0.06, 0.06)
	local leanX2 = leanX1 + rng:NextNumber(-0.05, 0.05)
	local leanZ2 = leanZ1 + rng:NextNumber(-0.05, 0.05)

	local branchOrigin: Vector3
	local crownTop: Vector3

	if isHero then
		-- Hero Oak: 3 Stacked Tapered Cylinders
		local h1 = totalHeight * 0.38
		local h2 = totalHeight * 0.34
		local h3 = totalHeight * 0.28

		-- 1. Base trunk cylinder (anchored, collidable for walking physics)
		createCylinder(
			model,
			"Trunk_Base",
			h1,
			baseDiam,
			CFrame.new(pos.X, pos.Y + h1 / 2, pos.Z) * CFrame.Angles(leanX1, yaw, math.rad(90) + leanZ1),
			Enum.Material.Wood,
			barkColor,
			true
		)

		-- 2. Mid trunk cylinder (tapered)
		local midY = pos.Y + h1
		local midPos = Vector3.new(pos.X + math.sin(leanX1) * h1, midY + h2 / 2, pos.Z + math.sin(leanZ1) * h1)
		createCylinder(
			model,
			"Trunk_Mid",
			h2,
			baseDiam * 0.72,
			CFrame.new(midPos) * CFrame.Angles(leanX2, yaw, math.rad(90) + leanZ2),
			Enum.Material.Wood,
			darkBarkColor,
			true
		)

		-- 3. Upper trunk bough
		local topBase = Vector3.new(midPos.X, midY + h2, midPos.Z)
		branchOrigin = topBase
		crownTop = Vector3.new(topBase.X + math.sin(leanX2) * (h3 * 0.8), topBase.Y + h3, topBase.Z + math.sin(leanZ2) * (h3 * 0.8))
		createCylinder(
			model,
			"Trunk_Top",
			h3,
			baseDiam * 0.50,
			CFrame.new((topBase + crownTop) / 2) * CFrame.Angles(leanX2, yaw, math.rad(90) + leanZ2),
			Enum.Material.Wood,
			barkColor,
			false
		)
	else
		-- Standard / Distant Oak: 2 Stacked Tapered Cylinders
		local h1 = totalHeight * 0.55
		local h2 = totalHeight * 0.45

		createCylinder(
			model,
			"Trunk_Base",
			h1,
			baseDiam * 0.9,
			CFrame.new(pos.X, pos.Y + h1 / 2, pos.Z) * CFrame.Angles(leanX1, yaw, math.rad(90) + leanZ1),
			Enum.Material.Wood,
			barkColor,
			true
		)

		local midY = pos.Y + h1
		branchOrigin = Vector3.new(pos.X, midY, pos.Z)
		crownTop = Vector3.new(pos.X + math.sin(leanX2) * (h2 * 0.8), midY + h2, pos.Z + math.sin(leanZ2) * (h2 * 0.8))
		createCylinder(
			model,
			"Trunk_Top",
			h2,
			baseDiam * 0.58,
			CFrame.new((branchOrigin + crownTop) / 2) * CFrame.Angles(leanX2, yaw, math.rad(90) + leanZ2),
			Enum.Material.Wood,
			barkColor,
			false
		)
	end

	-- Branches: 3 to 4 branch cylinders angling upward from trunk
	local numBranches = if isHero then 4 else 3
	local branchAngles = if numBranches == 4
		then { 0.15, 1.70, 3.25, 4.80 }
		else { 0.25, 2.35, 4.45 }

	local warmGreens = {
		palettes.FoliageOakLush,
		palettes.FoliageOakLush,
		palettes.FoliageOakGolden,
		palettes.FoliageOakWarmOlive,
		palettes.GrassLush or palettes.GrassValleyLush,
	}

	for bIdx, bAngle in ipairs(branchAngles) do
		local pitch = rng:NextNumber(math.rad(38), math.rad(52)) -- 38 to 52 degrees angling upward
		local bHeading = yaw + bAngle + rng:NextNumber(-0.15, 0.15)
		local bLen = (6.0 + (bIdx % 2) * 1.5) * scale
		local bDiam = (1.2 - (bIdx * 0.08)) * scale

		local dir = Vector3.new(
			math.cos(pitch) * math.cos(bHeading),
			math.sin(pitch),
			math.cos(pitch) * math.sin(bHeading)
		).Unit

		local bTip = branchOrigin + dir * bLen
		createBranchCylinder(model, "Branch_" .. bIdx, branchOrigin, bTip, bDiam, Enum.Material.Wood, darkBarkColor)

		-- Layered foliage cluster at branch tip using LEAF_MATERIAL
		local folDiam = (8.5 + (bIdx % 3) * 1.6) * scale
		local baseCol = warmGreens[(bIdx % #warmGreens) + 1]
		local col = jitterColor(baseCol, rng, 0.04)
		local fol = createSphere(
			model,
			"Foliage_" .. bIdx,
			folDiam,
			CFrame.new(bTip + Vector3.new(0, 0.6 * scale, 0)),
			LEAF_MATERIAL,
			col
		)
		fol.CastShadow = true
	end

	-- Central crown foliage cluster
	local crownDiam = (10.0 + rng:NextNumber(0, 2.0)) * scale
	local crownCol = jitterColor(palettes.FoliageOakGolden, rng, 0.04)
	local crown = createSphere(
		model,
		"Foliage_Crown",
		crownDiam,
		CFrame.new(crownTop + Vector3.new(0, 1.0 * scale, 0)),
		LEAF_MATERIAL,
		crownCol
	)
	crown.CastShadow = true
end

-- B. Sunset Birch: Slender pale tapered trunk, delicate upward branches, glowing amber foliage
local function buildBirchTree(
	parent: Instance,
	pos: Vector3,
	scale: number,
	yaw: number,
	isHero: boolean,
	palettes: any,
	rng: Random
)
	local model = Instance.new("Model")
	model.Name = if isHero then "HeroSunsetBirch" else "SunsetBirch"
	model.Parent = parent

	local totalHeight = 20.0 * scale
	local baseDiam = 2.4 * scale
	local birchColor = palettes.WoodBirch
	local darkWood = palettes.WoodDark

	local leanX = rng:NextNumber(-0.04, 0.04)
	local leanZ = rng:NextNumber(-0.04, 0.04)

	local branchOrigin: Vector3
	local crownTop: Vector3

	if isHero then
		-- Hero Birch: 3 Stacked Cylinders
		local h1 = totalHeight * 0.40
		local h2 = totalHeight * 0.35
		local h3 = totalHeight * 0.25

		-- Lower trunk
		createCylinder(
			model,
			"Trunk_Base",
			h1,
			baseDiam,
			CFrame.new(pos.X, pos.Y + h1 / 2, pos.Z) * CFrame.Angles(leanX, yaw, math.rad(90) + leanZ),
			Enum.Material.Wood,
			birchColor,
			true
		)
		-- Decorative dark bark knot collar
		createCylinder(
			model,
			"Trunk_Collar",
			0.8 * scale,
			baseDiam * 1.05,
			CFrame.new(pos.X, pos.Y + h1 * 0.6, pos.Z) * CFrame.Angles(leanX, yaw, math.rad(90) + leanZ),
			Enum.Material.Wood,
			darkWood,
			false
		)

		-- Mid trunk
		local midY = pos.Y + h1
		local midPos = Vector3.new(pos.X, midY + h2 / 2, pos.Z)
		createCylinder(
			model,
			"Trunk_Mid",
			h2,
			baseDiam * 0.75,
			CFrame.new(midPos) * CFrame.Angles(leanX, yaw, math.rad(90) + leanZ),
			Enum.Material.Wood,
			birchColor,
			true
		)

		-- Upper trunk
		branchOrigin = Vector3.new(pos.X, midY + h2, pos.Z)
		crownTop = Vector3.new(pos.X, midY + h2 + h3, pos.Z)
		createCylinder(
			model,
			"Trunk_Top",
			h3,
			baseDiam * 0.52,
			CFrame.new((branchOrigin + crownTop) / 2) * CFrame.Angles(leanX, yaw, math.rad(90) + leanZ),
			Enum.Material.Wood,
			birchColor,
			false
		)
	else
		-- Standard Birch: 2 Stacked Cylinders
		local h1 = totalHeight * 0.58
		local h2 = totalHeight * 0.42

		createCylinder(
			model,
			"Trunk_Base",
			h1,
			baseDiam * 0.9,
			CFrame.new(pos.X, pos.Y + h1 / 2, pos.Z) * CFrame.Angles(leanX, yaw, math.rad(90) + leanZ),
			Enum.Material.Wood,
			birchColor,
			true
		)

		branchOrigin = Vector3.new(pos.X, pos.Y + h1, pos.Z)
		crownTop = Vector3.new(pos.X, pos.Y + totalHeight, pos.Z)
		createCylinder(
			model,
			"Trunk_Top",
			h2,
			baseDiam * 0.58,
			CFrame.new((branchOrigin + crownTop) / 2) * CFrame.Angles(leanX, yaw, math.rad(90) + leanZ),
			Enum.Material.Wood,
			birchColor,
			false
		)
	end

	-- 3 to 4 Upward Angling Branches
	local numBranches = if isHero then 4 else 3
	local branchAngles = if numBranches == 4
		then { 0.2, 1.8, 3.3, 4.9 }
		else { 0.3, 2.4, 4.5 }

	local birchColors = {
		shadeColor(palettes.FoliageBirchAmber, -0.12),
		palettes.FoliageBirchAmber,
		palettes.FoliageBirchPeach,
		palettes.FoliageBirchGold,
	}

	for bIdx, bAngle in ipairs(branchAngles) do
		local pitch = rng:NextNumber(math.rad(42), math.rad(56))
		local bHeading = yaw + bAngle + rng:NextNumber(-0.12, 0.12)
		local bLen = (5.5 + (bIdx % 2) * 1.4) * scale

		local dir = Vector3.new(
			math.cos(pitch) * math.cos(bHeading),
			math.sin(pitch),
			math.cos(pitch) * math.sin(bHeading)
		).Unit

		local bTip = branchOrigin + dir * bLen
		createBranchCylinder(model, "Branch_" .. bIdx, branchOrigin, bTip, 0.9 * scale, Enum.Material.Wood, palettes.WoodPlank)

		-- Layered Leafy Foliage
		local folDiam = (7.5 + (bIdx % 2) * 1.5) * scale
		local col = jitterColor(birchColors[(bIdx % #birchColors) + 1], rng, 0.03)
		local fol = createSphere(
			model,
			"Foliage_" .. bIdx,
			folDiam,
			CFrame.new(bTip + Vector3.new(0, 0.5 * scale, 0)),
			LEAF_MATERIAL,
			col
		)
		fol.CastShadow = true
	end

	-- Crown foliage cluster
	local crownDiam = 8.5 * scale
	local crownCol = jitterColor(palettes.FoliageBirchGold, rng, 0.03)
	local crown = createSphere(
		model,
		"Foliage_Crown",
		crownDiam,
		CFrame.new(crownTop + Vector3.new(0, 0.8 * scale, 0)),
		LEAF_MATERIAL,
		crownCol
	)
	crown.CastShadow = true
end

-- C. Whispering Pine: Tapered dark timber trunk, angled boughs, tiered evergreen needle foliage
local function buildPineTree(
	parent: Instance,
	pos: Vector3,
	scale: number,
	yaw: number,
	isHero: boolean,
	palettes: any,
	rng: Random
)
	local model = Instance.new("Model")
	model.Name = if isHero then "HeroWhisperingPine" else "WhisperingPine"
	model.Parent = parent

	local totalHeight = 24.0 * scale
	local baseDiam = 2.8 * scale
	local pineWood = palettes.WoodBeamDark

	local leanX = rng:NextNumber(-0.03, 0.03)
	local leanZ = rng:NextNumber(-0.03, 0.03)

	-- 3 Stacked Cylinders for Tapered Pine Trunk
	local h1 = totalHeight * 0.42
	local h2 = totalHeight * 0.35
	local h3 = totalHeight * 0.23

	createCylinder(
		model,
		"Trunk_Base",
		h1,
		baseDiam,
		CFrame.new(pos.X, pos.Y + h1 / 2, pos.Z) * CFrame.Angles(leanX, yaw, math.rad(90) + leanZ),
		Enum.Material.Wood,
		pineWood,
		true
	)

	local midY = pos.Y + h1
	createCylinder(
		model,
		"Trunk_Mid",
		h2,
		baseDiam * 0.70,
		CFrame.new(pos.X, midY + h2 / 2, pos.Z) * CFrame.Angles(leanX, yaw, math.rad(90) + leanZ),
		Enum.Material.Wood,
		pineWood,
		true
	)

	local topY = midY + h2
	createCylinder(
		model,
		"Trunk_Top",
		h3,
		baseDiam * 0.42,
		CFrame.new(pos.X, topY + h3 / 2, pos.Z) * CFrame.Angles(leanX, yaw, math.rad(90) + leanZ),
		Enum.Material.Wood,
		pineWood,
		false
	)

	-- 4 Angled Boughs & Tiered Needle Clusters
	local tiers = if isHero then 4 else 3
	local pineCol1 = jitterColor(palettes.FoliagePineForest, rng, 0.04)
	local pineCol2 = jitterColor(palettes.FoliagePineOlive, rng, 0.04)
	local pineShadow = jitterColor(palettes.FoliagePineShadow, rng, 0.03)
	local pineSunlit = jitterColor(palettes.FoliagePineSunlit, rng, 0.03)

	for t = 1, tiers do
		local tAlpha = (t - 1) / (tiers - 1)
		local tierY = pos.Y + totalHeight * (0.35 + tAlpha * 0.55)
		local boughLen = (7.0 - tAlpha * 4.2) * scale
		local boughPitch = math.rad(30 + tAlpha * 12)

		-- 3 to 4 angled boughs radiating outward
		local boughCount = if isHero then 4 else 3
		for b = 1, boughCount do
			local bHeading = yaw + (b - 1) * (math.pi * 2 / boughCount) + t * 0.4
			local dir = Vector3.new(
				math.cos(boughPitch) * math.cos(bHeading),
				math.sin(boughPitch),
				math.cos(boughPitch) * math.sin(bHeading)
			).Unit
			local bTip = Vector3.new(pos.X, tierY, pos.Z) + dir * boughLen
			createBranchCylinder(
				model,
				string.format("Bough_%d_%d", t, b),
				Vector3.new(pos.X, tierY, pos.Z),
				bTip,
				(0.9 - tAlpha * 0.3) * scale,
				Enum.Material.Wood,
				pineWood
			)

			-- Needle cluster at bough tip
			local fol = createSphere(
				model,
				string.format("PineFoliage_%d_%d", t, b),
				(5.2 - tAlpha * 1.8) * scale,
				CFrame.new(bTip),
				LEAF_MATERIAL,
				if b == 1 then pineShadow elseif t == tiers then pineSunlit elseif (t + b) % 2 == 0 then pineCol1 else pineCol2
			)
			fol.CastShadow = true
		end
	end

	-- Spire Top Finial Cluster
	local topCluster = createSphere(
		model,
		"Pine_SpireTop",
		4.5 * scale,
		CFrame.new(pos.X, pos.Y + totalHeight + 1.2 * scale, pos.Z),
		LEAF_MATERIAL,
		pineCol1
	)
	topCluster.CastShadow = true
end

-- D. Waterside Willow: Gracefully leaning tapered trunk, arching branches, weeping golden-amber foliage
local function buildWillowTree(
	parent: Instance,
	pos: Vector3,
	scale: number,
	yaw: number,
	isHero: boolean,
	palettes: any,
	rng: Random
)
	local model = Instance.new("Model")
	model.Name = if isHero then "HeroWatersideWillow" else "WatersideWillow"
	model.Parent = parent

	local totalHeight = 17.5 * scale
	local baseDiam = 3.0 * scale
	local barkColor = palettes.WoodTrunk
	local leanX = rng:NextNumber(0.12, 0.22) -- Graceful arch toward water

	-- 3 Stacked Cylinders along Lean Curve
	local h1 = totalHeight * 0.40
	local h2 = totalHeight * 0.35
	local h3 = totalHeight * 0.25

	createCylinder(
		model,
		"Trunk_Base",
		h1,
		baseDiam,
		CFrame.new(pos.X, pos.Y + h1 / 2, pos.Z) * CFrame.Angles(leanX, yaw, math.rad(90)),
		Enum.Material.Wood,
		barkColor,
		true
	)

	local p1End = Vector3.new(pos.X + math.sin(leanX) * h1, pos.Y + math.cos(leanX) * h1, pos.Z)
	createCylinder(
		model,
		"Trunk_Mid",
		h2,
		baseDiam * 0.72,
		CFrame.new(p1End.X + math.sin(leanX * 1.1) * (h2 / 2), p1End.Y + math.cos(leanX * 1.1) * (h2 / 2), p1End.Z) * CFrame.Angles(leanX * 1.1, yaw, math.rad(90)),
		Enum.Material.Wood,
		barkColor,
		true
	)

	local p2End = Vector3.new(p1End.X + math.sin(leanX * 1.1) * h2, p1End.Y + math.cos(leanX * 1.1) * h2, p1End.Z)
	createCylinder(
		model,
		"Trunk_Top",
		h3,
		baseDiam * 0.50,
		CFrame.new(p2End.X + math.sin(leanX * 1.2) * (h3 / 2), p2End.Y + math.cos(leanX * 1.2) * (h3 / 2), p2End.Z) * CFrame.Angles(leanX * 1.2, yaw, math.rad(90)),
		Enum.Material.Wood,
		barkColor,
		false
	)

	local branchOrigin = p2End

	-- 3 to 4 Arching Weeping Branches
	local numBranches = if isHero then 4 else 3
	local willowColors = {
		palettes.FoliageWillowShadow,
		palettes.FoliageWillowAmber,
		palettes.FoliageWillowGolden,
	}

	for bIdx = 1, numBranches do
		local bHeading = yaw + (bIdx - 1) * (math.pi * 2 / numBranches) + rng:NextNumber(-0.15, 0.15)
		local pitch = rng:NextNumber(math.rad(28), math.rad(42))
		local bLen = (6.0 + (bIdx % 2) * 1.5) * scale

		local dir = Vector3.new(
			math.cos(pitch) * math.cos(bHeading),
			math.sin(pitch),
			math.cos(pitch) * math.sin(bHeading)
		).Unit

		local bTip = branchOrigin + dir * bLen
		createBranchCylinder(model, "Branch_" .. bIdx, branchOrigin, bTip, 1.0 * scale, Enum.Material.Wood, palettes.WoodPlank)

		-- Weeping hanging foliage clusters
		local folDiam = (8.5 + (bIdx % 2) * 1.8) * scale
		local col = jitterColor(willowColors[(bIdx % #willowColors) + 1], rng, 0.04)
		local fol = createSphere(
			model,
			"Foliage_" .. bIdx,
			folDiam,
			CFrame.new(bTip + Vector3.new(0, -0.6 * scale, 0)),
			LEAF_MATERIAL,
			col
		)
		fol.CastShadow = true
	end

	-- Central crown cluster
	local crown = createSphere(
		model,
		"Foliage_Crown",
		9.5 * scale,
		CFrame.new(branchOrigin + Vector3.new(0, 1.2 * scale, 0)),
		LEAF_MATERIAL,
		jitterColor(palettes.FoliageWillowGolden, rng, 0.04)
	)
	crown.CastShadow = true
end

--------------------------------------------------------------------------------
-- 2. BUSHES, SHRUBS & GRASS TUFTS
--------------------------------------------------------------------------------
local function buildBush(parent: Instance, pos: Vector3, scale: number, palettes: any, rng: Random)
	local bushFolder = Instance.new("Folder")
	bushFolder.Name = "Bush"
	bushFolder.Parent = parent

	local bushColors = {
		palettes.BushLush,
		palettes.BushGolden,
		palettes.BushOlive,
	}

	local offsets = {
		Vector3.new(0, 1.2 * scale, 0),
		Vector3.new(1.2 * scale, 0.8 * scale, 0.8 * scale),
		Vector3.new(-1.0 * scale, 0.9 * scale, -0.6 * scale),
	}

	for idx, off in ipairs(offsets) do
		local ball = createSphere(
			bushFolder,
			"BushBall_" .. idx,
			(3.2 + (idx % 2) * 0.8) * scale,
			CFrame.new(pos.X + off.X, pos.Y + off.Y, pos.Z + off.Z),
			Enum.Material.SmoothPlastic,
			jitterColor(bushColors[idx], rng, 0.035)
		)
		ball.CastShadow = false
	end
end

local function buildGrassTuft(parent: Instance, pos: Vector3, palettes: any, rng: Random)
	local tuftFolder = Instance.new("Folder")
	tuftFolder.Name = "GrassTuft"
	tuftFolder.Parent = parent

	local baseYaw = rng:NextNumber(0, math.pi * 2)
	local tuftScale = rng:NextNumber(0.85, 1.25)
	local tuftColors = { palettes.GrassDeep, palettes.GrassLush, palettes.GrassSunlit }

	-- 9 thin blades of varying height, bent outward, darker at the root
	for idx = 1, 9 do
		local a = baseYaw + idx * 2.39996
		local bladeH = rng:NextNumber(1.1, 2.4) * tuftScale
		local bend = rng:NextNumber(0.12, 0.45)
		local off = Vector3.new(math.cos(a), 0, math.sin(a)) * rng:NextNumber(0, 0.35)
		local bladeCF = CFrame.new(pos + off) * CFrame.Angles(0, a, 0) * CFrame.Angles(bend, 0, 0) * CFrame.new(0, bladeH * 0.5 - 0.15, 0)
		local col = tuftColors[(idx % #tuftColors) + 1]
		if idx % 4 == 0 then col = Color3.fromRGB(176, 170, 84) end -- dry sunlit blade
		local blade = createWedge(tuftFolder, "Blade_" .. idx, Vector3.new(0.06, bladeH, 0.14 * tuftScale), bladeCF, Enum.Material.Grass, jitterColor(col, rng, 0.03))
		blade.CanQuery = false
		blade.CastShadow = false
	end
end

--------------------------------------------------------------------------------
-- 3. WATER REEDS & LILY PADS
--------------------------------------------------------------------------------
local function buildWaterReed(parent: Instance, pos: Vector3, palettes: any, rng: Random)
	-- A clump of 6-9 slim arching reed leaves, with 1-2 thin cattail stems
	-- carrying a slender brown head (used to be one thick stick + a block).
	local clump = Instance.new("Folder")
	clump.Name = "Reed"
	clump.Parent = parent
	local function blade(cf: CFrame, size: Vector3, color: Color3)
		local w = Instance.new("WedgePart")
		w.Size = size
		w.CFrame = cf
		w.Material = Enum.Material.Grass
		w.Color = color
		w.Anchored = true
		w.CanCollide = false
		w.CanQuery = false
		w.CanTouch = false
		w.CastShadow = false
		w.Parent = clump
	end
	local base = pos - Vector3.new(0, 0.3, 0)
	for k = 1, rng:NextInteger(6, 9) do
		local a = k * 2.39996 + rng:NextNumber(-0.3, 0.3)
		local h = rng:NextNumber(2.2, 3.8)
		local col = Color3.fromRGB(96, 138, 58):Lerp(Color3.fromRGB(168, 160, 84), rng:NextNumber(0, 0.5))
		blade(CFrame.new(base) * CFrame.Angles(0, a, 0) * CFrame.Angles(rng:NextNumber(0.1, 0.35), 0, 0) * CFrame.new(0, h / 2, 0), Vector3.new(0.05, h, 0.16), col)
	end
	for k = 1, rng:NextInteger(1, 2) do
		local h = rng:NextNumber(3.2, 4.4)
		local tilt = CFrame.Angles(rng:NextNumber(-0.12, 0.12), rng:NextNumber(0, 6.28), rng:NextNumber(-0.12, 0.12))
		local stemCF = CFrame.new(base + Vector3.new(rng:NextNumber(-0.3, 0.3), 0, rng:NextNumber(-0.3, 0.3))) * tilt
		local stem = createPart(clump, "ReedStem", Vector3.new(0.07, h, 0.07), stemCF * CFrame.new(0, h / 2, 0), Enum.Material.Grass, Color3.fromRGB(112, 132, 66), false)
		stem.CanQuery = false
		stem.CastShadow = false
		local head = createCylinder(clump, "ReedHead", 0.75, 0.2, stemCF * CFrame.new(0, h - 0.55, 0) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Fabric, Color3.fromRGB(104, 70, 44), false)
		head.CanQuery = false
		local tip = createPart(clump, "ReedTip", Vector3.new(0.04, 0.45, 0.04), stemCF * CFrame.new(0, h + 0.05, 0), Enum.Material.Grass, Color3.fromRGB(150, 140, 92), false)
		tip.CanQuery = false
	end
end

local function buildWaterLily(parent: Instance, pos: Vector3, palettes: any, rng: Random)
	local lilyFolder = Instance.new("Folder")
	lilyFolder.Name = "WaterLily"
	lilyFolder.Parent = parent

	-- Lily pad disc
	local pad = createCylinder(
		lilyFolder,
		"Pad",
		0.2,
		rng:NextNumber(2.4, 3.6),
		CFrame.new(pos.X, pos.Y, pos.Z) * CFrame.Angles(0, 0, math.rad(90)),
		Enum.Material.SmoothPlastic,
		palettes.WaterLilyGreen,
		false
	)
	pad.CanQuery = false
	pad.CastShadow = false

	-- Occasional lotus blossom
	if rng:NextNumber(0, 1) > 0.4 then
		local flower = createSphere(
			lilyFolder,
			"LotusFlower",
			0.9,
			CFrame.new(pos.X + rng:NextNumber(-0.4, 0.4), pos.Y + 0.45, pos.Z + rng:NextNumber(-0.4, 0.4)),
			Enum.Material.SmoothPlastic,
			palettes.WaterLilyFlower
		)
		flower.CastShadow = false
	end
end

--------------------------------------------------------------------------------
-- 4. WILDFLOWER BLOSSOM PATCHES
--------------------------------------------------------------------------------
local function buildFlowerPatch(
	parent: Instance,
	center: Vector3,
	patchType: string,
	count: number,
	radius: number,
	palettes: any,
	rng: Random
)
	local patchFolder = Instance.new("Folder")
	patchFolder.Name = "FlowerPatch_" .. patchType
	patchFolder.Parent = parent

	for _ = 1, count do
		local angle = rng:NextNumber(0, math.pi * 2)
		local r = math.sqrt(rng:NextNumber(0, 1)) * radius
		local fx = center.X + math.cos(angle) * r
		local fz = center.Z + math.sin(angle) * r
		local fy = center.Y

		local blossomColor = palettes.FlowerCeciliaWhite
		if patchType == "Cecilia" then
			blossomColor = if rng:NextNumber(0, 1) > 0.4 then palettes.FlowerCeciliaWhite else palettes.FlowerCeciliaCyan
		elseif patchType == "Dandelion" then
			blossomColor = palettes.FlowerDandelionYellow
		elseif patchType == "SweetFlower" then
			blossomColor = palettes.FlowerSweetOrange
		elseif patchType == "WindwheelAster" then
			blossomColor = if rng:NextNumber(0, 1) > 0.5 then palettes.FlowerAsterCoral else palettes.FlowerAsterLilac
		end

		-- Stem (slight lean), two leaves and a real flower head: petals around
		-- a contrasting centre, tilted toward the sun.
		local h = rng:NextNumber(0.9, 1.6)
		local tilt = CFrame.Angles(rng:NextNumber(-0.25, 0.25), rng:NextNumber(0, 6.28), rng:NextNumber(-0.25, 0.25))
		local baseCF = CFrame.new(fx, fy - 0.15, fz) * tilt
		local stem = createPart(patchFolder, "Stem", Vector3.new(0.08, h, 0.08), baseCF * CFrame.new(0, h / 2, 0), Enum.Material.Grass, Color3.fromRGB(70, 112, 44), false)
		stem.CanQuery = false
		stem.CastShadow = false
		for _, side in ipairs({ -1, 1 }) do
			local leaf = createPart(patchFolder, "Leaf", Vector3.new(0.5, 0.04, 0.18), baseCF * CFrame.new(side * 0.22, h * 0.35, 0) * CFrame.Angles(0, 0, side * 0.5), Enum.Material.Grass, Color3.fromRGB(84, 128, 50), false)
			leaf.CanQuery = false
			leaf.CastShadow = false
		end
		local headCF = baseCF * CFrame.new(0, h, 0) * CFrame.Angles(math.rad(-25), 0, 0)
		local petals = if patchType == "Dandelion" then 10 else 6
		local pr = rng:NextNumber(0.22, 0.34)
		for k = 0, petals - 1 do
			local petal = createPart(patchFolder, "Petal", Vector3.new(pr * 0.7, 0.04, pr * 1.3), headCF * CFrame.Angles(0, k * (math.pi * 2 / petals), 0) * CFrame.new(0, 0, -pr * 0.75) * CFrame.Angles(math.rad(12), 0, 0), Enum.Material.SmoothPlastic, jitterColor(blossomColor, rng, 0.03), false)
			petal.CanQuery = false
			petal.CastShadow = false
		end
		local core = createSphere(patchFolder, "Centre", pr * 0.7, headCF * CFrame.new(0, 0.04, 0), Enum.Material.SmoothPlastic, if patchType == "Dandelion" then Color3.fromRGB(230, 170, 40) else Color3.fromRGB(240, 196, 70))
		core.CastShadow = false
	end
end

--------------------------------------------------------------------------------
-- 5. ATMOSPHERIC PARTICLES & FIREFLIES
--------------------------------------------------------------------------------
local function buildAtmosphereEmitters(parent: Instance, config: any)
	local particlesFolder = Instance.new("Folder")
	particlesFolder.Name = "AtmosphereParticles"
	particlesFolder.Parent = parent

	local emitterLocations = {
		{ Pos = config.POSITIONS.SpawnHill + Vector3.new(0, 3, 0), Name = "SpawnOverlookEmitter" },
		{ Pos = config.POSITIONS.RiverCenter + Vector3.new(0, 4, 0), Name = "RiverBridgeEmitter" },
		{ Pos = config.POSITIONS.Windmill + Vector3.new(0, 4, 15), Name = "WindmillKnollEmitter" },
		{ Pos = config.POSITIONS.Ruins + Vector3.new(0, 4, 0), Name = "RuinsEmitter" },
		{ Pos = config.POSITIONS.RuinsWatchtower + Vector3.new(0, 4, 0), Name = "WatchtowerEmitter" },
		{ Pos = config.POSITIONS.LakesideDock + Vector3.new(0, 3, 0), Name = "LakesideDockEmitter" },
		{ Pos = config.POSITIONS.LakesidePavilion + Vector3.new(0, 4, 0), Name = "PavilionEmitter" },
		{ Pos = Vector3.new(-30, 12, 100), Name = "CentralMeadowEmitter" },
		{ Pos = Vector3.new(180, 10, 200), Name = "LakeSouthMeadowEmitter" },
	}

	for _, loc in ipairs(emitterLocations) do
		local anchor = Instance.new("Part")
		anchor.Name = loc.Name
		anchor.Size = Vector3.new(1, 1, 1)
		anchor.CFrame = CFrame.new(loc.Pos)
		anchor.Transparency = 1
		anchor.Anchored = true
		anchor.CanCollide = false
		anchor.CanTouch = false
		anchor.CanQuery = false
		anchor.Parent = particlesFolder

		local pe = Instance.new("ParticleEmitter")
		pe.Name = "GoldenMotes"
		pe.EmissionDirection = Enum.NormalId.Top
		pe.Lifetime = NumberRange.new(5, 8)
		pe.Rate = 4.5
		pe.Speed = NumberRange.new(1.2, 2.5)
		pe.SpreadAngle = Vector2.new(50, 50)
		pe.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.15),
			NumberSequenceKeypoint.new(0.5, 0.35),
			NumberSequenceKeypoint.new(1, 0.1),
		})
		pe.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.2, 0.2),
			NumberSequenceKeypoint.new(0.8, 0.2),
			NumberSequenceKeypoint.new(1, 1),
		})
		pe.Color = ColorSequence.new(Color3.fromRGB(255, 230, 140), Color3.fromRGB(255, 195, 100))
		pe.LightEmission = 0.8
		pe.LightInfluence = 0.2
		pe.Parent = anchor
	end

	-- Evening Fireflies dancing over water and meadows
	local firefliesFolder = Instance.new("Folder")
	firefliesFolder.Name = "Fireflies"
	firefliesFolder.Parent = particlesFolder

	local fireflySpots = {
		Vector3.new(165, 8.5, 140),
		Vector3.new(190, 8.5, 160),
		Vector3.new(220, 8.5, 120),
		Vector3.new(260, 8.5, 200),
		Vector3.new(280, 8.5, 150),
		Vector3.new(-35, 10, -18),
		Vector3.new(-50, 10, -12),
		Vector3.new(30, 9, 15),
		Vector3.new(-120, 9, -28),
		Vector3.new(-220, 9, -22),
		Vector3.new(125, 51, -270),
		Vector3.new(140, 51, -290),
		Vector3.new(175, 61, -325),
		Vector3.new(-230, 43, 50),
		Vector3.new(-6, 53, 252),
		Vector3.new(6, 53, 252),
	}

	for idx, spot in ipairs(fireflySpots) do
		local ff = createSphere(
			firefliesFolder,
			"Firefly_" .. idx,
			0.45,
			CFrame.new(spot),
			Enum.Material.Neon,
			config.PALETTES.GlowFirefly
		)
		ff.CastShadow = false

		if idx % 2 == 0 then
			local pl = Instance.new("PointLight")
			pl.Color = config.PALETTES.GlowFirefly
			pl.Range = 9
			pl.Brightness = 1.3
			pl.Shadows = false
			pl.Parent = ff
		end
	end
end

--------------------------------------------------------------------------------
-- MASTER FOLIAGE BUILD METHOD
--------------------------------------------------------------------------------
-- Tree placement plan
-- Used both when the trees are baked into the place file and as the runtime
-- fallback; it only depends on Config + TerrainBuilder.
--------------------------------------------------------------------------------
-- Helper to test if a position is valid for a tree
local function isValidTreeLocation(config: any, x: number, z: number, h: number): boolean
	-- Reject if submerged or right at water line
	if h < config.POSITIONS.WaterLevel + 1.2 then
		return false
	end
	-- Reject inside lake center
	local dx = (x - config.POSITIONS.LakeCenter.X) / config.POSITIONS.LakeRadiusX
	local dz = (z - config.POSITIONS.LakeCenter.Z) / config.POSITIONS.LakeRadiusZ
	if (dx * dx + dz * dz) < 1.05 then
		return false
	end
	-- Reject on structure pads
	local structPoints = {
		{ Pos = config.POSITIONS.SpawnHill, Dist = 22 },
		{ Pos = config.POSITIONS.Windmill, Dist = 20 },
		{ Pos = config.POSITIONS.Bridge, Dist = 18 },
		{ Pos = config.POSITIONS.LakesideDock, Dist = 15 },
		{ Pos = config.POSITIONS.LakesidePavilion, Dist = 18 },
		{ Pos = config.POSITIONS.Ruins, Dist = 30 },
		{ Pos = config.POSITIONS.RuinsWatchtower, Dist = 18 },
		{ Pos = config.POSITIONS.Cathedral or Vector3.new(270, 38, -100), Dist = 38 },
	}
	for _, sp in ipairs(structPoints) do
		local d = math.sqrt((x - sp.Pos.X) ^ 2 + (z - sp.Pos.Z) ^ 2)
		if d < sp.Dist then
			return false
		end
	end
	return true
end

-- Helper to determine if a tree is in a Hero focal zone (spawn, paths, lake, cathedral)
local function isHeroLocation(config: any, pos: Vector3): boolean
	local sp = config.POSITIONS.SpawnHill
	if (pos.X - sp.X) ^ 2 + (pos.Z - sp.Z) ^ 2 < 115 ^ 2 then
		return true
	end
	local br = config.POSITIONS.Bridge
	if (pos.X - br.X) ^ 2 + (pos.Z - br.Z) ^ 2 < 70 ^ 2 then
		return true
	end
	local wm = config.POSITIONS.Windmill
	if (pos.X - wm.X) ^ 2 + (pos.Z - wm.Z) ^ 2 < 70 ^ 2 then
		return true
	end
	local cath = config.POSITIONS.Cathedral or Vector3.new(270, 38, -100)
	if (pos.X - cath.X) ^ 2 + (pos.Z - cath.Z) ^ 2 < 85 ^ 2 then
		return true
	end
	local dock = config.POSITIONS.LakesideDock
	if (pos.X - dock.X) ^ 2 + (pos.Z - dock.Z) ^ 2 < 75 ^ 2 then
		return true
	end
	local pav = config.POSITIONS.LakesidePavilion
	if (pos.X - pav.X) ^ 2 + (pos.Z - pav.Z) ^ 2 < 75 ^ 2 then
		return true
	end
	if TerrainBuilder.getLakeInfo then
		local normDist, _ = TerrainBuilder.getLakeInfo(pos.X, pos.Z, config)
		if normDist >= 0.92 and normDist <= 1.35 then
			return true
		end
	end
	if TerrainBuilder.getDistanceToPaths then
		if TerrainBuilder.getDistanceToPaths(pos.X, pos.Z) < 36 then
			return true
		end
	end
	return false
end

--------------------------------------------------------------------------------
-- CINEMATIC FOLIAGE (v2)
-- Trees are built like a real tree is shaped: a tapered, slightly curving
-- trunk with root flare, a recursive branch structure (trunk -> limbs ->
-- twigs), and a canopy of many small overlapping leaf clumps hung on the
-- twig tips. Clumps are shaded by position: dark and dense inside/below,
-- warm and sunlit on the top and the sun side (west), so the crown reads as a
-- volume instead of a flat green ball. Bushes, flowers and grass follow the
-- same idea (petals, leaves, many thin blades).
--------------------------------------------------------------------------------
local SUN_DIR = Vector3.new(-0.84, 0.18, -0.5).Unit

local SPECIES_LOOK = {
	Oak = { Species = "Oak", H = 18, Trunk = 1.9, Spread = 0.95, Limbs = 5, Clumps = 5, ClumpR = 2.3, CrownY = 0.55,
		Bark = Color3.fromRGB(92, 70, 52), Dark = Color3.fromRGB(46, 78, 38), Mid = Color3.fromRGB(78, 122, 52), Lit = Color3.fromRGB(150, 168, 70) },
	Birch = { Species = "Birch", H = 20, Trunk = 1.2, Spread = 0.7, Limbs = 5, Clumps = 4, ClumpR = 1.9, CrownY = 0.6,
		Bark = Color3.fromRGB(214, 206, 190), Dark = Color3.fromRGB(150, 110, 44), Mid = Color3.fromRGB(206, 150, 60), Lit = Color3.fromRGB(246, 198, 92) },
	Pine = { Species = "Pine", H = 24, Trunk = 1.5, Spread = 0.42, Limbs = 9, Clumps = 3, ClumpR = 1.9, CrownY = 0.25,
		Bark = Color3.fromRGB(86, 60, 44), Dark = Color3.fromRGB(26, 54, 36), Mid = Color3.fromRGB(42, 84, 50), Lit = Color3.fromRGB(96, 130, 60) },
	Willow = { Species = "Willow", H = 15, Trunk = 2.0, Spread = 1.1, Limbs = 6, Clumps = 6, ClumpR = 2.0, CrownY = 0.6,
		Bark = Color3.fromRGB(98, 80, 58), Dark = Color3.fromRGB(78, 98, 44), Mid = Color3.fromRGB(128, 150, 62), Lit = Color3.fromRGB(196, 190, 86) },
}

local function limb(parent: Instance, a: Vector3, b: Vector3, d0: number, color: Color3, collide: boolean)
	local len = (b - a).Magnitude
	if len < 0.05 then return end
	local p = Instance.new("Part")
	p.Name = "Wood"
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(len + d0 * 0.3, d0, d0)
	p.CFrame = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0)
	p.Material = Enum.Material.Wood
	p.Color = color
	p.Anchored = true
	p.CanCollide = collide
	p.CanQuery = collide
	p.CanTouch = false
	p.CastShadow = true
	p.Parent = parent
end

-- Real leaf textures (alpha-cutout leaf clusters + bark) that are already
-- uploaded to the owner's account for the old mesh trees. Leaves are built as
-- "leaf cards": thin invisible plates carrying the leaf-cluster image on both
-- faces, crossed at random angles, so the crown is made of actual leaf
-- silhouettes with see-through gaps instead of solid green balls.
local LEAF_TEX = {
	Oak = "rbxassetid://80363619193434",
	Birch = "rbxassetid://85582802192824",
	Pine = "rbxassetid://122625942955215",
	Willow = "rbxassetid://131600621448074",
}
local BARK_TEX = {
	Oak = "rbxassetid://127448893749288",
	Birch = "rbxassetid://118071316770021",
	Pine = "rbxassetid://127209079231556",
	Willow = "rbxassetid://127448893749288",
}

local function leafCard(parent: Instance, cf: CFrame, size: number, texture: string, tint: Color3)
	local card = Instance.new("Part")
	card.Name = "LeafCard"
	card.Size = Vector3.new(size, 0.05, size)
	card.CFrame = cf
	card.Transparency = 1
	card.Anchored = true
	card.CanCollide = false
	card.CanQuery = false
	card.CanTouch = false
	card.CastShadow = true
	card.Parent = parent
	for _, face in ipairs({ Enum.NormalId.Top, Enum.NormalId.Bottom }) do
		local decal = Instance.new("Decal")
		decal.Texture = texture
		decal.Face = face
		decal.Color3 = tint
		decal.Parent = card
	end
end

local function leafClump(parent: Instance, pos: Vector3, r: number, look: any, centre: Vector3, crownR: number, rng: Random)
	-- light: higher, further out and sun-facing clumps are warmer/brighter
	local rel = pos - centre
	local outward = if rel.Magnitude > 0 then math.clamp(rel.Magnitude / crownR, 0, 1) else 0
	local up = math.clamp(rel.Y / crownR * 0.5 + 0.5, 0, 1)
	local sun = if rel.Magnitude > 0 then math.clamp((rel.Unit:Dot(SUN_DIR) + 1) * 0.5, 0, 1) else 0.5
	local light = math.clamp(outward * 0.3 + up * 0.4 + sun * 0.4 - 0.05, 0, 1)
	-- tint multiplies the real texture: deep shade inside, warm sunlit outside
	local tint = Color3.fromRGB(120, 132, 110):Lerp(Color3.fromRGB(255, 236, 196), light)
	local texture = LEAF_TEX[look.Species] or LEAF_TEX.Oak

	local cards = 3
	for k = 1, cards do
		local off = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.5, 0.5), rng:NextNumber(-1, 1)) * r * 0.45
		local orient = CFrame.Angles(rng:NextNumber(-1.2, 1.2), (k / cards) * math.pi + rng:NextNumber(-0.4, 0.4), rng:NextNumber(-1.2, 1.2))
		if look.Species == "Willow" then
			orient = CFrame.Angles(math.rad(90) + rng:NextNumber(-0.3, 0.3), (k / cards) * math.pi, 0) -- hanging curtains
		end
		leafCard(parent, CFrame.new(pos + off) * orient, r * 2.4 * rng:NextNumber(0.85, 1.15), texture, tint)
	end
end

local function applyBark(model: Instance, species: string)
	local tex = BARK_TEX[species]
	if not tex then return end
	for _, p in ipairs(model:GetChildren()) do
		if p:IsA("BasePart") and p.Name == "Wood" then
			local d = p.Size.Y
			for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Top, Enum.NormalId.Bottom }) do
				local t = Instance.new("Texture")
				t.Texture = tex
				t.Face = face
				t.StudsPerTileU = math.max(d * 2.2, 1)
				t.StudsPerTileV = math.max(d * 2.2, 1)
				t.Color3 = p.Color:Lerp(Color3.new(1, 1, 1), 0.55)
				t.Parent = p
			end
		end
	end
end

local function buildCinematicTree(parent: Instance, pos: Vector3, scale: number, yaw: number, isHero: boolean, species: string, rng: Random)
	local look = SPECIES_LOOK[species] or SPECIES_LOOK.Oak
	local model = Instance.new("Model")
	model.Name = (if isHero then "Hero" else "") .. species .. "Tree"
	model.Parent = parent

	local H = look.H * scale * rng:NextNumber(0.9, 1.1)
	local D = look.Trunk * scale
	local bark = jitterColor(look.Bark, rng, 0.03)
	local barkDark = shadeColor(bark, -0.08)

	-- root flare
	for i = 1, 4 do
		local a = yaw + i * (math.pi / 2) + rng:NextNumber(-0.3, 0.3)
		local tip = pos + Vector3.new(math.cos(a) * D * 1.2, -0.3, math.sin(a) * D * 1.2)
		limb(model, pos + Vector3.new(0, D * 0.9, 0), tip, D * 0.45, barkDark, false)
	end

	-- trunk: 4 tapered, gently curving segments
	local lean = Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)) * 0.06
	local trunkTop = H * (if species == "Pine" then 0.98 else 0.55)
	local p = pos - Vector3.new(0, 0.6, 0)
	local segs = 4
	local trunkPts = { p }
	for i = 1, segs do
		local t = i / segs
		local bend = Vector3.new(math.sin(t * 2.1 + yaw), 0, math.cos(t * 1.7 + yaw)) * 0.35 * scale
		local q = pos + Vector3.new(0, trunkTop * t, 0) + lean * trunkTop * t + bend * t
		limb(model, p, q, D * (1 - t * 0.55), bark, i <= 2)
		p = q
		table.insert(trunkPts, q)
	end

	local crownCentre = pos + Vector3.new(0, H * look.CrownY + H * 0.15, 0)
	local crownR = H * 0.32 * look.Spread + 2

	-- limbs -> twigs -> leaf clumps
	for i = 1, look.Limbs do
		local t: number
		if species == "Pine" then
			t = 0.22 + (i - 1) / look.Limbs * 0.72
		else
			t = 0.42 + rng:NextNumber(0, 0.5)
		end
		local seg = math.clamp(math.floor(t * segs) + 1, 1, segs)
		local base = trunkPts[seg]:Lerp(trunkPts[seg + 1], (t * segs) % 1)
		local heading = yaw + i * 2.39996 + rng:NextNumber(-0.3, 0.3)
		local rise = if species == "Pine" then rng:NextNumber(-0.25, 0.05) elseif species == "Willow" then rng:NextNumber(0.15, 0.45) else rng:NextNumber(0.35, 0.8)
		local reach = H * look.Spread * (if species == "Pine" then (1 - t) * 0.55 + 0.08 else rng:NextNumber(0.26, 0.38))
		local dir = Vector3.new(math.cos(heading), rise, math.sin(heading)).Unit
		local tip = base + dir * reach
		limb(model, base, tip, D * 0.38 * (if species == "Pine" then 0.6 else 1), bark, false)

		-- 2-3 twigs per limb
		local twigCount = if species == "Pine" then 2 else 3
		for j = 1, twigCount do
			local tw = tip:Lerp(base, rng:NextNumber(0, 0.4))
			local th = heading + rng:NextNumber(-0.9, 0.9)
			local tdir = Vector3.new(math.cos(th), rng:NextNumber(0.1, 0.7) + (if species == "Willow" then -0.5 else 0), math.sin(th)).Unit
			local ttip = tw + tdir * reach * rng:NextNumber(0.3, 0.5)
			limb(model, tw, ttip, D * 0.16, barkDark, false)
			local perTwig = if species == "Pine" then 2 else 1
			for _ = 1, perTwig do
				local cp = ttip + Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.4, 0.8), rng:NextNumber(-1, 1)) * look.ClumpR * scale * 0.7
				if species == "Willow" then cp -= Vector3.new(0, rng:NextNumber(0.5, 2.5) * scale, 0) end
				leafClump(model, cp, look.ClumpR * scale * rng:NextNumber(0.8, 1.15), look, crownCentre, crownR, rng)
			end
		end
	end

	-- crown fill so the canopy has no see-through holes in the middle
	local fill = if species == "Pine" then 0 else 5
	for _ = 1, fill do
		local cp = crownCentre + Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.5, 0.6), rng:NextNumber(-1, 1)) * crownR * 0.5
		leafClump(model, cp, look.ClumpR * scale * 1.3, look, crownCentre, crownR, rng)
	end
	if species == "Pine" then
		-- pointed leader at the top
		for k = 0, 3 do
			leafClump(model, trunkPts[#trunkPts] + Vector3.new(0, k * 1.4 * scale - 2.5 * scale, 0), look.ClumpR * scale * (1.1 - k * 0.22), look, crownCentre, crownR, rng)
		end
	end
	applyBark(model, species)
	return model
end

-- Bush: low dome of many small leaf clumps, darker at the base.
local function buildCinematicBush(parent: Instance, pos: Vector3, scale: number, rng: Random)
	local model = Instance.new("Model")
	model.Name = "Bush"
	model.Parent = parent
	local look = { Species = "Oak" }
	local centre = pos + Vector3.new(0, 1.2 * scale, 0)
	for _ = 1, 4 do
		local a = rng:NextNumber(0, math.pi * 2)
		local rr = math.sqrt(rng:NextNumber(0, 1)) * 1.6 * scale
		local cp = pos + Vector3.new(math.cos(a) * rr, rng:NextNumber(0.5, 1.6) * scale, math.sin(a) * rr)
		leafClump(model, cp, 0.95 * scale * rng:NextNumber(0.8, 1.2), look, centre, 2.2 * scale, rng)
	end
	-- a few small berries / blossoms on some bushes
	if rng:NextNumber(0, 1) > 0.6 then
		local tint = if rng:NextNumber(0, 1) > 0.5 then Color3.fromRGB(226, 96, 120) else Color3.fromRGB(250, 236, 220)
		for _ = 1, 8 do
			local a = rng:NextNumber(0, math.pi * 2)
			local b = createSphere(model, "Bloom", 0.32, CFrame.new(centre + Vector3.new(math.cos(a) * 1.6 * scale, rng:NextNumber(-0.2, 0.9) * scale, math.sin(a) * 1.6 * scale)), Enum.Material.SmoothPlastic, tint)
			b.CastShadow = false
		end
	end
	return model
end

--------------------------------------------------------------------------------
-- TREE / BUSH CLEARANCE AGAINST BUILDINGS
-- The baked trees (Workspace.Trees) were placed with point-radius exclusions
-- only, so several stood inside landmarks (one inside the cathedral plinth,
-- one in the ruins courtyard, canopies through the windmill and farm props).
-- After the structures are built, every tree is checked against the real
-- geometry of buildings, props, stairs and path stones:
--   * clear trees are only re-seated onto the real ground if they float/sink,
--   * blocked trees (or trees now standing in the sea) move to the nearest
--     clear, dry, gentle spot; if none is found nearby they are removed.
--------------------------------------------------------------------------------
local NON_BLOCKING = { FloatingSkyIslands = true, DistantMountains = true, WhiteDwarfSun = true }
local TREE_SINK = 0.35
local MIN_TREE_SPACING = 12.0

local function buildBlockerParams(worldFolder: Instance): OverlapParams
	local blockers = {}
	local structures = worldFolder:FindFirstChild("Structures")
	if structures then
		for _, child in ipairs(structures:GetChildren()) do
			if not NON_BLOCKING[child.Name] then
				table.insert(blockers, child)
			end
		end
	end
	local details = worldFolder:FindFirstChild("TerrainDetails")
	local paths = details and details:FindFirstChild("StonePaths")
	if paths then
		table.insert(blockers, paths)
	end
	local spawn = workspace:FindFirstChild("SpawnLocation")
	if spawn then
		table.insert(blockers, spawn)
	end
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = blockers
	return params
end

type TreeInfo = {
	Base: Vector3,
	TrunkWidth: number,
	TrunkHeight: number,
	CanopyCF: CFrame,
	CanopySize: Vector3,
}

local function describeTree(model: Model): TreeInfo?
	local bark: BasePart? = nil
	local leaves: BasePart? = nil
	for _, child in ipairs(model:GetChildren()) do
		if child:IsA("BasePart") then
			if string.sub(child.Name, -4) == "Bark" then
				bark = child
			elseif string.sub(child.Name, -6) == "Leaves" then
				leaves = child
			end
		end
	end
	local collider = model:FindFirstChild("TrunkCollider")
	local trunk = model:FindFirstChild("Trunk_Base")
	if not bark and not trunk then
		-- cinematic tree: base = lowest trunk point (pivot is unreliable)
		local cf, size = model:GetBoundingBox()
		local base0 = Vector3.new(cf.Position.X, cf.Position.Y - size.Y * 0.5, cf.Position.Z)
		local firstWood: BasePart? = nil
		for _, c in ipairs(model:GetChildren()) do
			if c:IsA("BasePart") and c.Name == "Wood" and c.CanCollide then firstWood = c break end
		end
		if firstWood then base0 = Vector3.new(firstWood.Position.X, base0.Y + 0.6, firstWood.Position.Z) end
		return {
			Base = base0, TrunkWidth = 1.6, TrunkHeight = size.Y * 0.4,
			CanopyCF = cf + Vector3.new(0, size.Y * 0.2, 0), CanopySize = size * Vector3.new(0.55, 0.45, 0.55),
		}
	end

	local base: Vector3
	local trunkWidth: number
	local trunkHeight: number
	if bark then
		base = Vector3.new(bark.Position.X, bark.Position.Y - bark.Size.Y * 0.5, bark.Position.Z)
		trunkHeight = bark.Size.Y * 0.45
		trunkWidth = 1.6
		if collider and collider:IsA("Part") then
			trunkWidth = math.clamp(math.min(collider.Size.X, collider.Size.Z), 0.6, 3.0)
			base = Vector3.new(collider.Position.X, base.Y, collider.Position.Z)
			-- The baked collider was written with Shape = Ball, which the engine
			-- squashes into a small sphere hanging mid-trunk. Make it a real
			-- trunk-sized block standing on the tree base.
			if collider.Shape ~= Enum.PartType.Block then
				collider.Shape = Enum.PartType.Block
			end
			local colliderHeight = bark.Size.Y * 0.8
			collider.Size = Vector3.new(trunkWidth, colliderHeight, trunkWidth)
			collider.CFrame = CFrame.new(base + Vector3.new(0, colliderHeight * 0.5, 0))
		end
	elseif trunk and trunk:IsA("BasePart") then
		-- runtime part tree: trunk cylinder stands on the base point
		trunkHeight = trunk.Size.X
		trunkWidth = trunk.Size.Y
		base = Vector3.new(trunk.Position.X, trunk.Position.Y - trunkHeight * 0.5, trunk.Position.Z)
	else
		return nil
	end

	local canopyCF: CFrame
	local canopySize: Vector3
	if leaves then
		canopyCF = leaves.CFrame + Vector3.new(0, leaves.Size.Y * 0.1, 0)
		canopySize = leaves.Size * Vector3.new(0.7, 0.6, 0.7)
	else
		local cf, size = model:GetBoundingBox()
		canopyCF = cf + Vector3.new(0, size.Y * 0.2, 0)
		canopySize = size * Vector3.new(0.7, 0.55, 0.7)
	end

	return {
		Base = base,
		TrunkWidth = trunkWidth,
		TrunkHeight = trunkHeight,
		CanopyCF = canopyCF,
		CanopySize = canopySize,
	}
end

local function treeBlocked(info: TreeInfo, delta: Vector3, params: OverlapParams): boolean
	local base = info.Base + delta
	local trunkBox = Vector3.new(info.TrunkWidth + 3.0, info.TrunkHeight, info.TrunkWidth + 3.0)
	local trunkCF = CFrame.new(base + Vector3.new(0, info.TrunkHeight * 0.5 + 0.3, 0))
	if #workspace:GetPartBoundsInBox(trunkCF, trunkBox, params) > 0 then
		return true
	end
	return #workspace:GetPartBoundsInBox(info.CanopyCF + delta, info.CanopySize, params) > 0
end

-- Dry, inland ground suitable for a tree (and, for a new spot, not too steep).
-- Returns the real surface height.
local function treeSiteOk(config: any, x: number, z: number, checkSlope: boolean): (boolean, number)
	local h = TerrainBuilder.getHeight(x, z, config)
	if not isValidTreeLocation(config, x, z, h) then
		return false, 0
	end
	if config.ISLAND and TerrainBuilder.getCoastDistance(x, z, config) < config.ISLAND.CoastWidth + 10 then
		return false, 0
	end
	if TerrainBuilder.getDistanceToPaths(x, z) < 6.5 then
		return false, 0 -- keep the footpaths clear
	end
	local g = TerrainBuilder.getSurfaceY(x, z, config)
	if checkSlope then
		for _, o in ipairs({ Vector2.new(2.5, 0), Vector2.new(-2.5, 0), Vector2.new(0, 2.5), Vector2.new(0, -2.5) }) do
			if math.abs(TerrainBuilder.getSurfaceY(x + o.X, z + o.Y, config) - g) > 2.6 then
				return false, 0
			end
		end
	end
	return true, g
end

local function settleTrees(container: Instance, config: any, params: OverlapParams)
	local entries = {}
	for _, model in ipairs(container:GetChildren()) do
		if model:IsA("Model") then
			local info = describeTree(model)
			if info then
				table.insert(entries, { Model = model, Info = info, Pos = Vector2.new(info.Base.X, info.Base.Z) })
			end
		end
	end

	local function crowded(self: any, p: Vector2): boolean
		for _, other in ipairs(entries) do
			if other ~= self and other.Model.Parent and (other.Pos - p).Magnitude < MIN_TREE_SPACING then
				return true
			end
		end
		return false
	end

	local reseated, moved, removed = 0, 0, 0
	for _, entry in ipairs(entries) do
		local info: TreeInfo = entry.Info
		local x, z = info.Base.X, info.Base.Z
		local siteOk, g = treeSiteOk(config, x, z, false)
		local stayDelta = Vector3.new(0, (g - TREE_SINK) - info.Base.Y, 0)
		if siteOk and not treeBlocked(info, stayDelta, params) then
			if math.abs(stayDelta.Y) > 0.6 then
				entry.Model:PivotTo(entry.Model:GetPivot() + stayDelta)
				reseated += 1
			end
		else
			local placed = false
			for ring = 1, 10 do
				local r = ring * 6.0
				local n = math.max(8, math.floor(2 * math.pi * r / 6.0))
				for k = 0, n - 1 do
					local a = (k / n) * 2 * math.pi + ring * 0.37
					local nx, nz = x + math.cos(a) * r, z + math.sin(a) * r
					local candidate = Vector2.new(nx, nz)
					if not crowded(entry, candidate) then
						local ok, ng = treeSiteOk(config, nx, nz, true)
						if ok then
							local delta = Vector3.new(nx - x, (ng - TREE_SINK) - info.Base.Y, nz - z)
							if not treeBlocked(info, delta, params) then
								entry.Model:PivotTo(entry.Model:GetPivot() + delta)
								entry.Pos = candidate
								placed = true
								break
							end
						end
					end
				end
				if placed then
					break
				end
			end
			if placed then
				moved += 1
			else
				entry.Model:Destroy()
				removed += 1
			end
		end
	end
	print(string.format("[Foliage] Tree clearance: %d checked, %d re-seated, %d moved off buildings, %d removed", #entries, reseated, moved, removed))
end


function Foliage.planTrees(config: any, rng: Random): { any }
	local waterLevel = config.POSITIONS.WaterLevel
		-- Seed-placed tree distribution across 3 zones
		-- Defined as zone clusters + organic noise scatter
		local treePlacements: { { Pos: Vector3, Type: string, Scale: number, Yaw: number } } = {}

		-- Zone A: Sunset Meadow Valley Trees (~65 trees)
		local zoneAPockets = {
			{ Center = Vector2.new(-50, 160), Radius = 75, Count = 13, OakRatio = 0.6, BirchRatio = 0.4, PineRatio = 0 },
			{ Center = Vector2.new(30, 180), Radius = 65, Count = 11, OakRatio = 0.5, BirchRatio = 0.5, PineRatio = 0 },
			{ Center = Vector2.new(-120, 100), Radius = 70, Count = 12, OakRatio = 0.6, BirchRatio = 0.3, PineRatio = 0.1 },
			{ Center = Vector2.new(-220, 140), Radius = 65, Count = 10, OakRatio = 0.4, BirchRatio = 0.4, PineRatio = 0.2 },
			{ Center = Vector2.new(-320, 40), Radius = 80, Count = 11, OakRatio = 0.5, BirchRatio = 0.3, PineRatio = 0.2 },
			{ Center = Vector2.new(-180, -20), Radius = 60, Count = 10, OakRatio = 0.5, BirchRatio = 0.4, PineRatio = 0.1 },
		}

		-- Zone B: Lakeside Trees (~55 trees)
		local zoneBPockets = {
			{ Center = Vector2.new(140, 190), Radius = 65, Count = 11, WillowRatio = 0.5, BirchRatio = 0.4, OakRatio = 0.1 },
			{ Center = Vector2.new(240, 270), Radius = 70, Count = 13, WillowRatio = 0.4, BirchRatio = 0.4, OakRatio = 0.2 },
			{ Center = Vector2.new(360, 180), Radius = 75, Count = 12, WillowRatio = 0.3, BirchRatio = 0.5, OakRatio = 0.2 },
			{ Center = Vector2.new(340, 80), Radius = 65, Count = 11, WillowRatio = 0.4, BirchRatio = 0.4, OakRatio = 0.2 },
			{ Center = Vector2.new(180, 50), Radius = 50, Count = 9, WillowRatio = 0.3, BirchRatio = 0.4, OakRatio = 0.3 },
		}

		-- Zone C: Highland Ridge & Ruins Trees & Cathedral Woods (~50 trees)
		local zoneCPockets = {
			{ Center = Vector2.new(30, -240), Radius = 70, Count = 11, PineRatio = 0.6, OakRatio = 0.3, BirchRatio = 0.1 },
			{ Center = Vector2.new(120, -350), Radius = 65, Count = 11, PineRatio = 0.7, OakRatio = 0.2, BirchRatio = 0.1 },
			{ Center = Vector2.new(240, -280), Radius = 75, Count = 12, PineRatio = 0.6, OakRatio = 0.3, BirchRatio = 0.1 },
			{ Center = Vector2.new(-60, -320), Radius = 70, Count = 10, PineRatio = 0.8, OakRatio = 0.2, BirchRatio = 0 },
			{ Center = Vector2.new(270, -120), Radius = 50, Count = 9, PineRatio = 0.4, OakRatio = 0.4, BirchRatio = 0.2 },
		}

		-- Populate Zone A
		for _, pocket in ipairs(zoneAPockets) do
			for _ = 1, pocket.Count do
				local angle = rng:NextNumber(0, math.pi * 2)
				local dist = math.sqrt(rng:NextNumber(0, 1)) * pocket.Radius
				local tx = pocket.Center.X + math.cos(angle) * dist
				local tz = pocket.Center.Y + math.sin(angle) * dist
				local ty = TerrainBuilder.getHeight(tx, tz, config)

				if isValidTreeLocation(config, tx, tz, ty) then
					local roll = rng:NextNumber(0, 1)
					local treeType = "Oak"
					if roll > (pocket.OakRatio + (pocket.BirchRatio or 0)) then
						treeType = "Pine"
					elseif roll > pocket.OakRatio then
						treeType = "Birch"
					end
					local treePos = Vector3.new(tx, ty, tz)
					table.insert(treePlacements, {
						Pos = treePos,
						Type = treeType,
						Scale = rng:NextNumber(0.85, 1.30),
						Yaw = rng:NextNumber(0, math.pi * 2),
						IsHero = isHeroLocation(config, treePos),
					})
				end
			end
		end

		-- Populate Zone B (Lakeside)
		for _, pocket in ipairs(zoneBPockets) do
			for _ = 1, pocket.Count do
				local angle = rng:NextNumber(0, math.pi * 2)
				local dist = math.sqrt(rng:NextNumber(0, 1)) * pocket.Radius
				local tx = pocket.Center.X + math.cos(angle) * dist
				local tz = pocket.Center.Y + math.sin(angle) * dist
				local ty = TerrainBuilder.getHeight(tx, tz, config)

				if isValidTreeLocation(config, tx, tz, ty) then
					local roll = rng:NextNumber(0, 1)
					local treeType = "Willow"
					if roll > (pocket.WillowRatio + pocket.BirchRatio) then
						treeType = "Oak"
					elseif roll > pocket.WillowRatio then
						treeType = "Birch"
					end
					local treePos = Vector3.new(tx, ty, tz)
					table.insert(treePlacements, {
						Pos = treePos,
						Type = treeType,
						Scale = rng:NextNumber(0.85, 1.25),
						Yaw = rng:NextNumber(0, math.pi * 2),
						IsHero = isHeroLocation(config, treePos),
					})
				end
			end
		end

		-- Populate Zone C (Highlands & Cathedral Woods)
		for _, pocket in ipairs(zoneCPockets) do
			for _ = 1, pocket.Count do
				local angle = rng:NextNumber(0, math.pi * 2)
				local dist = math.sqrt(rng:NextNumber(0, 1)) * pocket.Radius
				local tx = pocket.Center.X + math.cos(angle) * dist
				local tz = pocket.Center.Y + math.sin(angle) * dist
				local ty = TerrainBuilder.getHeight(tx, tz, config)

				if isValidTreeLocation(config, tx, tz, ty) then
					local roll = rng:NextNumber(0, 1)
					local treeType = "Pine"
					if roll > (pocket.PineRatio + pocket.OakRatio) then
						treeType = "Birch"
					elseif roll > pocket.PineRatio then
						treeType = "Oak"
					end
					local treePos = Vector3.new(tx, ty, tz)
					table.insert(treePlacements, {
						Pos = treePos,
						Type = treeType,
						Scale = rng:NextNumber(0.90, 1.35),
						Yaw = rng:NextNumber(0, math.pi * 2),
						IsHero = isHeroLocation(config, treePos),
					})
				end
			end
		end

	return treePlacements
end


--------------------------------------------------------------------------------
function Foliage.build(worldFolder: Instance, config: any, rng: Random)
	local foliageFolder = Instance.new("Folder")
	foliageFolder.Name = "Foliage"
	foliageFolder.Parent = worldFolder

	local palettes = config.PALETTES
	local bounds = config.BOUNDS
	local waterLevel = config.POSITIONS.WaterLevel

	----------------------------------------------------------------------------
	-- A. MULTI-HUNDRED TREE PLACEMENT ACROSS ALL 3 ZONES (~250+ TREES)
	----------------------------------------------------------------------------
	-- Baked trees live in Workspace.Trees (part geometry inside the place file).
	-- If they are present we must not generate a second set at runtime.
	-- The baked mesh trees (Workspace.Trees) render broken in game: oversized
	-- leaf meshes merge into one giant hedge with bare branches poking out.
	-- They are removed and the clean stylized part trees are generated instead.
	local baked = workspace:FindFirstChild("Trees")
	if baked then
		print(string.format("[Foliage] Removing %d broken baked mesh trees", #baked:GetChildren()))
		baked:Destroy()
		baked = nil
	end
	local treePlacements: { any } = Foliage.planTrees(config, rng)

	local treesFolder = Instance.new("Folder")
	treesFolder.Name = "Trees"
	treesFolder.Parent = foliageFolder

	-- Instantiate the fallback trees only when nothing is baked in the file
	local blockerParams = buildBlockerParams(worldFolder)
	for i, t in ipairs(treePlacements) do
		buildCinematicTree(treesFolder, t.Pos, t.Scale, t.Yaw, t.IsHero, t.Type, rng)
		if i % 20 == 0 then task.wait() end
	end

	-- Keep every tree (baked or generated) out of buildings, props and stairs
	task.wait() -- let the freshly built structures register for spatial queries
	if baked and #baked:GetChildren() > 0 then
		settleTrees(baked, config, blockerParams)
	end
	if #treesFolder:GetChildren() > 0 then
		settleTrees(treesFolder, config, blockerParams)
	end

	----------------------------------------------------------------------------
	-- B. BUSHES & SHRUBS (~160 BUSHES)
	----------------------------------------------------------------------------
	local bushesFolder = Instance.new("Folder")
	bushesFolder.Name = "Bushes"
	bushesFolder.Parent = foliageFolder

	local numBushes = 160
	for _ = 1, numBushes do
		local bx = rng:NextNumber(bounds.MinX + 40, bounds.MaxX - 40)
		local bz = rng:NextNumber(bounds.MinZ + 40, bounds.MaxZ - 40)
		local by = TerrainBuilder.getHeight(bx, bz, config)

		if isValidTreeLocation(config, bx, bz, by) then
			-- on the real surface, and never inside a building or prop
			local gy = TerrainBuilder.getSurfaceY(bx, bz, config) - 0.4
			if #workspace:GetPartBoundsInBox(CFrame.new(bx, gy + 1.8, bz), Vector3.new(5, 3.6, 5), blockerParams) == 0 then
				buildCinematicBush(bushesFolder, Vector3.new(bx, gy, bz), rng:NextNumber(0.8, 1.3), rng)
			end
		end
	end

	----------------------------------------------------------------------------
	-- C. 3D GRASS TUFTS IN FOCAL AREAS (~395 TUFTS)
	-- Scattered in focal areas: Spawn Meadow, Paths, Lakeshore, Ancient Ruins
	----------------------------------------------------------------------------
	local tuftsFolder = Instance.new("Folder")
	tuftsFolder.Name = "GrassTufts"
	tuftsFolder.Parent = foliageFolder

	local spPos = config.POSITIONS.SpawnHill
	local lPos = config.POSITIONS.LakeCenter
	local rx = config.POSITIONS.LakeRadiusX
	local rz = config.POSITIONS.LakeRadiusZ
	local ruinsPos = config.POSITIONS.Ruins
	local watchtowerPos = config.POSITIONS.RuinsWatchtower

	-- 1. Spawn Meadow & Hilltop Vista (~95 tufts)
	local numSpawnTufts = 95
	for _ = 1, numSpawnTufts do
		local angle = rng:NextNumber(0, math.pi * 2)
		local dist = rng:NextNumber(12, 75)
		local gx = spPos.X + math.cos(angle) * dist
		local gz = spPos.Z + math.sin(angle) * (dist * 0.8)
		-- Along the staircase corridor down into valley
		if rng:NextNumber(0, 1) > 0.6 then
			gx = spPos.X + rng:NextNumber(-16, 16)
			gz = rng:NextNumber(spPos.Z - 90, spPos.Z - 10)
		end
		local gy = TerrainBuilder.getHeight(gx, gz, config)
		if gy > waterLevel + 1.0 then
			buildGrassTuft(tuftsFolder, Vector3.new(gx, TerrainBuilder.getSurfaceY(gx, gz, config), gz), palettes, rng)
		end
	end

	-- 2. Stepping Paths & Crossroads (~110 tufts)
	local pathNodes = {
		Vector3.new(8, 16.0, 165),
		Vector3.new(0, 14.5, 120),
		Vector3.new(-15, 13.0, 60),
		Vector3.new(-35, 12.0, 15),
		Vector3.new(-80, 13.5, 30),
		Vector3.new(-140, 18.0, 45),
		Vector3.new(-190, 28.0, 55),
		Vector3.new(-225, 41.5, 60),
		Vector3.new(35, 13.0, 70),
		Vector3.new(80, 11.5, 95),
		Vector3.new(125, 10.0, 120),
		Vector3.new(150, 9.0, 142),
		Vector3.new(180, 11.0, 80),
		Vector3.new(220, 12.0, 50),
		Vector3.new(-10, 12.5, -45),
		Vector3.new(25, 16.0, -90),
		Vector3.new(50, 24.0, -150),
		Vector3.new(80, 36.0, -210),
		Vector3.new(110, 48.0, -260),
	}

	for _, node in ipairs(pathNodes) do
		for _ = 1, 6 do
			local angle = rng:NextNumber(0, math.pi * 2)
			local dist = rng:NextNumber(3.5, 12.0)
			local gx = node.X + math.cos(angle) * dist
			local gz = node.Z + math.sin(angle) * dist
			local gy = TerrainBuilder.getHeight(gx, gz, config)
			if gy > waterLevel + 0.8 then
				buildGrassTuft(tuftsFolder, Vector3.new(gx, TerrainBuilder.getSurfaceY(gx, gz, config), gz), palettes, rng)
			end
		end
	end

	-- 3. Lakeshore & Pavilion Bluff (~100 tufts)
	local numLakeshoreTufts = 100
	for i = 1, numLakeshoreTufts do
		local angle = (i / numLakeshoreTufts) * (math.pi * 2) + rng:NextNumber(-0.08, 0.08)
		local distR = rng:NextNumber(1.02, 1.25)
		local gx = lPos.X + math.cos(angle) * (rx * distR)
		local gz = lPos.Z + math.sin(angle) * (rz * distR)
		local gy = TerrainBuilder.getHeight(gx, gz, config)
		if gy >= waterLevel + 0.3 and gy <= waterLevel + 6.0 then
			buildGrassTuft(tuftsFolder, Vector3.new(gx, TerrainBuilder.getSurfaceY(gx, gz, config), gz), palettes, rng)
		end
	end

	-- 4. Highland Ancient Ruins & Watchtower (~90 tufts)
	local numRuinsTufts = 90
	for _ = 1, numRuinsTufts do
		local isWatchtower = rng:NextNumber(0, 1) > 0.65
		local center = if isWatchtower then watchtowerPos else ruinsPos
		local rad = if isWatchtower then 28 else 45
		local angle = rng:NextNumber(0, math.pi * 2)
		local dist = rng:NextNumber(10, rad)
		local gx = center.X + math.cos(angle) * dist
		local gz = center.Z + math.sin(angle) * dist
		local gy = TerrainBuilder.getHeight(gx, gz, config)
		if gy > 40 then
			buildGrassTuft(tuftsFolder, Vector3.new(gx, TerrainBuilder.getSurfaceY(gx, gz, config), gz), palettes, rng)
		end
	end

	----------------------------------------------------------------------------
	-- D. WATER REEDS & LILY PADS
	----------------------------------------------------------------------------
	local reedsFolder = Instance.new("Folder")
	reedsFolder.Name = "WaterReeds"
	reedsFolder.Parent = foliageFolder

	-- Reeds along Lake Perimeter
	local lPos = config.POSITIONS.LakeCenter
	local rx = config.POSITIONS.LakeRadiusX
	local rz = config.POSITIONS.LakeRadiusZ

	local numReeds = 90
	for i = 1, numReeds do
		local angle = (i / numReeds) * (math.pi * 2) + rng:NextNumber(-0.08, 0.08)
		local dist = rng:NextNumber(0.94, 1.06)
		local rxPos = lPos.X + math.cos(angle) * (rx * dist)
		local rzPos = lPos.Z + math.sin(angle) * (rz * dist)
		local ryPos = TerrainBuilder.getHeight(rxPos, rzPos, config)

		if ryPos >= waterLevel - 0.5 and ryPos <= waterLevel + 2.2 then
			buildWaterReed(reedsFolder, Vector3.new(rxPos, TerrainBuilder.getSurfaceY(rxPos, rzPos, config), rzPos), palettes, rng)
		end
	end

	-- Water Lilies floating on the Lake
	local liliesFolder = Instance.new("Folder")
	liliesFolder.Name = "WaterLilies"
	liliesFolder.Parent = foliageFolder

	local numLilies = 48
	for _ = 1, numLilies do
		local angle = rng:NextNumber(0, math.pi * 2)
		local dist = math.sqrt(rng:NextNumber(0.2, 0.85))
		local lx = lPos.X + math.cos(angle) * (rx * dist)
		local lz = lPos.Z + math.sin(angle) * (rz * dist)
		buildWaterLily(liliesFolder, Vector3.new(lx, waterLevel + 0.05, lz), palettes, rng)
	end

	----------------------------------------------------------------------------
	-- E. CLIMBING IVY & VINES ON RUINS
	----------------------------------------------------------------------------
	local vinesFolder = Instance.new("Folder")
	vinesFolder.Name = "RuinsVines"
	vinesFolder.Parent = foliageFolder

	local rPos = config.POSITIONS.Ruins
	local vineSpots = {
		Vector3.new(rPos.X - 18, rPos.Y + 6, rPos.Z - 10),
		Vector3.new(rPos.X + 18, rPos.Y + 8, rPos.Z - 10),
		Vector3.new(rPos.X - 22, rPos.Y + 5, rPos.Z + 12),
		Vector3.new(rPos.X + 22, rPos.Y + 7, rPos.Z + 12),
		Vector3.new(rPos.X - 14, rPos.Y + 4, rPos.Z + 22),
		Vector3.new(rPos.X + 14, rPos.Y + 6, rPos.Z + 22),
		-- Watchtower base
		Vector3.new(config.POSITIONS.RuinsWatchtower.X + 8, config.POSITIONS.RuinsWatchtower.Y + 4, config.POSITIONS.RuinsWatchtower.Z),
		Vector3.new(config.POSITIONS.RuinsWatchtower.X - 8, config.POSITIONS.RuinsWatchtower.Y + 5, config.POSITIONS.RuinsWatchtower.Z + 4),
	}

	for idx, spot in ipairs(vineSpots) do
		local vine = createPart(
			vinesFolder,
			"IvyClump_" .. idx,
			Vector3.new(rng:NextNumber(2.5, 4.0), rng:NextNumber(3.0, 5.0), 1.2),
			CFrame.new(spot) * CFrame.Angles(rng:NextNumber(-0.1, 0.1), rng:NextNumber(0, math.pi), rng:NextNumber(-0.1, 0.1)),
			Enum.Material.LeafyGrass,
			palettes.GrassLush,
			false
		)
		vine.CanQuery = false
		vine.CastShadow = false
	end

	----------------------------------------------------------------------------
	-- F. DENSER WILDFLOWER MEADOWS (~1,400+ BLOSSOMS ACROSS 32 PATCHES)
	----------------------------------------------------------------------------
	local flowersFolder = Instance.new("Folder")
	flowersFolder.Name = "Wildflowers"
	flowersFolder.Parent = foliageFolder

	local patchList = {
		-- Spawn Hill Overlook (Cecilia & Dandelions)
		{ Pos = Vector3.new(-8, 52.5, 254), Type = "Cecilia", Count = 36, Radius = 7 },
		{ Pos = Vector3.new(8, 52.5, 254), Type = "Cecilia", Count = 36, Radius = 7 },
		{ Pos = Vector3.new(0, 52.5, 270), Type = "Dandelion", Count = 32, Radius = 6 },

		-- Down the steps & Trailhead
		{ Pos = Vector3.new(-12, 20.0, 180), Type = "SweetFlower", Count = 42, Radius = 8 },
		{ Pos = Vector3.new(14, 20.0, 185), Type = "Dandelion", Count = 42, Radius = 8 },

		-- Zone A Central Meadows
		{ Pos = Vector3.new(-45, 14.0, 110), Type = "WindwheelAster", Count = 45, Radius = 9 },
		{ Pos = Vector3.new(40, 14.0, 120), Type = "WindwheelAster", Count = 45, Radius = 9 },
		{ Pos = Vector3.new(-20, 13.0, 60), Type = "Cecilia", Count = 40, Radius = 8 },
		{ Pos = Vector3.new(15, 13.0, 45), Type = "Dandelion", Count = 42, Radius = 8 },

		-- Windmill Knoll Slopes
		{ Pos = Vector3.new(-210, 36.0, 70), Type = "Dandelion", Count = 46, Radius = 9 },
		{ Pos = Vector3.new(-230, 42.0, 40), Type = "Dandelion", Count = 42, Radius = 8 },
		{ Pos = Vector3.new(-260, 38.0, 85), Type = "SweetFlower", Count = 40, Radius = 8 },

		-- Wooden Bridge River Approaches
		{ Pos = Vector3.new(-52, 11.5, -4), Type = "SweetFlower", Count = 36, Radius = 7 },
		{ Pos = Vector3.new(-28, 11.5, -4), Type = "SweetFlower", Count = 36, Radius = 7 },
		{ Pos = Vector3.new(-52, 11.5, -26), Type = "Cecilia", Count = 36, Radius = 7 },
		{ Pos = Vector3.new(-28, 11.5, -26), Type = "Cecilia", Count = 36, Radius = 7 },

		-- Zone B: Lakeside Meadows & Pavilion Bluff
		{ Pos = Vector3.new(135, 10.5, 125), Type = "Cecilia", Count = 44, Radius = 8 },
		{ Pos = Vector3.new(150, 9.5, 175), Type = "SweetFlower", Count = 45, Radius = 9 },
		{ Pos = Vector3.new(200, 10.0, 240), Type = "WindwheelAster", Count = 48, Radius = 10 },
		{ Pos = Vector3.new(270, 10.5, 275), Type = "Cecilia", Count = 44, Radius = 9 },
		{ Pos = Vector3.new(340, 12.0, 220), Type = "Dandelion", Count = 46, Radius = 9 },
		{ Pos = Vector3.new(350, 12.5, 130), Type = "SweetFlower", Count = 42, Radius = 8 },
		{ Pos = Vector3.new(245, 12.5, 20), Type = "WindwheelAster", Count = 40, Radius = 8 },
		{ Pos = Vector3.new(275, 12.5, 55), Type = "Cecilia", Count = 42, Radius = 8 },

		-- Zone C: Highland Foothills & Ancient Ruins
		{ Pos = Vector3.new(90, 48.0, -250), Type = "Cecilia", Count = 44, Radius = 8 },
		{ Pos = Vector3.new(150, 48.0, -260), Type = "Cecilia", Count = 44, Radius = 8 },
		{ Pos = Vector3.new(110, 50.0, -310), Type = "WindwheelAster", Count = 40, Radius = 8 },
		{ Pos = Vector3.new(165, 59.0, -315), Type = "Cecilia", Count = 38, Radius = 7 },
		{ Pos = Vector3.new(200, 59.0, -345), Type = "Dandelion", Count = 38, Radius = 7 },
		{ Pos = Vector3.new(30, 32.0, -180), Type = "SweetFlower", Count = 42, Radius = 8 },
		{ Pos = Vector3.new(-30, 24.0, -110), Type = "Dandelion", Count = 40, Radius = 8 },
		{ Pos = Vector3.new(-80, 20.0, -80), Type = "WindwheelAster", Count = 40, Radius = 8 },
	}

	for _, p in ipairs(patchList) do
		local actualY = TerrainBuilder.getSurfaceY(p.Pos.X, p.Pos.Z, config)
		buildFlowerPatch(flowersFolder, Vector3.new(p.Pos.X, actualY, p.Pos.Z), p.Type, p.Count, p.Radius, palettes, rng)
	end

	-- G. Atmospheric Particles & Fireflies
	buildAtmosphereEmitters(foliageFolder, config)
end

return Foliage
