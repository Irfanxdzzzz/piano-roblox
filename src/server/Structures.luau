--!strict
--[[
	Structures.luau
	Revision 1: Generates landmark points of interest for all 3 zones:
	- Zone A: Gentle Windmill, Spawn Hill Shrine & Overlook, Wooden Bridge
	- Zone B: Lakeside Wooden Dock with moored rowboat, Lakeside Pavilion/Gazebo
	- Zone C: Expanded Ancient Ruins (Grand Arch, Colonnade, Runic Altar) & High Vista Watchtower
	- Distant: Floating Sky Islands and Ring of Majestic Mountain Peaks
]]

local Structures = {}
local TerrainBuilder = require(script.Parent:WaitForChild("TerrainBuilder"))

local function stoneVariation(name: string, color: Color3): Color3
	local hash = 0
	for i = 1, #name do
		hash = (hash + string.byte(name, i) * i) % 9
	end
	local amount = (hash - 4) * 0.012
	return Color3.new(
		math.clamp(color.R + amount, 0, 1),
		math.clamp(color.G + amount, 0, 1),
		math.clamp(color.B + amount, 0, 1)
	)
end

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
	part.Color = if material == Enum.Material.Cobblestone or material == Enum.Material.Slate then stoneVariation(name, color) else color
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
	cylinder.Color = if material == Enum.Material.Cobblestone or material == Enum.Material.Slate then stoneVariation(name, color) else color
	cylinder.Anchored = true
	cylinder.CanCollide = if canCollide ~= nil then canCollide else true
	cylinder.CanTouch = false
	cylinder.TopSurface = Enum.SurfaceType.Smooth
	cylinder.BottomSurface = Enum.SurfaceType.Smooth
	cylinder.Parent = parent
	return cylinder
end

local function createWedge(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	material: Enum.Material,
	color: Color3,
	canCollide: boolean?
): WedgePart
	local wedge = Instance.new("WedgePart")
	wedge.Name = name
	wedge.Size = size
	wedge.CFrame = cf
	wedge.Material = material
	wedge.Color = color
	wedge.Anchored = true
	wedge.CanCollide = if canCollide ~= nil then canCollide else true
	wedge.CanTouch = false
	wedge.TopSurface = Enum.SurfaceType.Smooth
	wedge.BottomSurface = Enum.SurfaceType.Smooth
	wedge.Parent = parent
	return wedge
end

--------------------------------------------------------------------------------
-- 1. ZONE A: GENTLE WINDMILL ON WEST KNOL
--------------------------------------------------------------------------------
local function buildWindmill(parent: Instance, config: any)
	local wmPos = config.POSITIONS.Windmill
	local palettes = config.PALETTES

	local windmillModel = Instance.new("Model")
	windmillModel.Name = "Windmill"
	windmillModel.Parent = parent

	-- Stone Foundation Base (Y: 41.5 to 51.5)
	createCylinder(
		windmillModel,
		"BaseStone",
		10,
		24,
		CFrame.new(wmPos.X, wmPos.Y + 5, wmPos.Z) * CFrame.Angles(0, 0, math.rad(90)),
		Enum.Material.Cobblestone,
		palettes.StoneWeathered
	)

	-- Timber Entrance Door (its sill sits on the real ground, not under it)
	local doorBottom = math.max(wmPos.Y, TerrainBuilder.getSurfaceY(wmPos.X, wmPos.Z + 13.0, config) - 0.15)
	createPart(
		windmillModel,
		"Door",
		Vector3.new(4, 7.5, 0.8),
		CFrame.new(wmPos.X, doorBottom + 3.75, wmPos.Z + 11.6),
		Enum.Material.WoodPlanks,
		palettes.WoodDark
	)

	-- Tower Body (Warm plaster walls, Y: 51.5 to 75.5)
	createCylinder(
		windmillModel,
		"TowerBody",
		24,
		19,
		CFrame.new(wmPos.X, wmPos.Y + 22, wmPos.Z) * CFrame.Angles(0, 0, math.rad(90)),
		Enum.Material.SmoothPlastic,
		palettes.PlasterCream
	)

	-- Timber Framing Vertical Beams
	local beamCount = 8
	for i = 1, beamCount do
		local angle = (i / beamCount) * (math.pi * 2)
		local bx = wmPos.X + math.cos(angle) * 9.3
		local bz = wmPos.Z + math.sin(angle) * 9.3
		createPart(
			windmillModel,
			"TimberBeam_" .. i,
			Vector3.new(1.2, 24, 1.2),
			CFrame.new(bx, wmPos.Y + 22, bz),
			Enum.Material.Wood,
			palettes.WoodBeamDark
		)
	end

	-- Wooden Balcony / Observation Gallery (Y: wmPos.Y + 32)
	createCylinder(
		windmillModel,
		"BalconyDeck",
		1.6,
		25,
		CFrame.new(wmPos.X, wmPos.Y + 32, wmPos.Z) * CFrame.Angles(0, 0, math.rad(90)),
		Enum.Material.WoodPlanks,
		palettes.WoodPlank
	)

	-- Balcony Railing Posts
	for i = 1, 12 do
		local angle = (i / 12) * (math.pi * 2)
		local rx = wmPos.X + math.cos(angle) * 11.8
		local rz = wmPos.Z + math.sin(angle) * 11.8
		createPart(
			windmillModel,
			"RailingPost_" .. i,
			Vector3.new(0.8, 3.5, 0.8),
			CFrame.new(rx, wmPos.Y + 34.5, rz),
			Enum.Material.Wood,
			palettes.WoodBeamDark
		)
	end

	-- Conical Timber Roof (Stepped terracotta discs)
	createCylinder(
		windmillModel,
		"RoofTier1",
		4,
		21,
		CFrame.new(wmPos.X, wmPos.Y + 36, wmPos.Z) * CFrame.Angles(0, 0, math.rad(90)),
		Enum.Material.WoodPlanks,
		palettes.RoofTerracotta
	)
	createCylinder(
		windmillModel,
		"RoofTier2",
		4,
		15,
		CFrame.new(wmPos.X, wmPos.Y + 40, wmPos.Z) * CFrame.Angles(0, 0, math.rad(90)),
		Enum.Material.WoodPlanks,
		palettes.RoofTerracotta
	)
	createCylinder(
		windmillModel,
		"RoofTier3",
		4,
		9,
		CFrame.new(wmPos.X, wmPos.Y + 44, wmPos.Z) * CFrame.Angles(0, 0, math.rad(90)),
		Enum.Material.WoodPlanks,
		palettes.RoofTerracotta
	)
	-- Roof Spire / Finial
	createPart(
		windmillModel,
		"RoofSpire",
		Vector3.new(1.0, 5.5, 1.0),
		CFrame.new(wmPos.X, wmPos.Y + 48.5, wmPos.Z),
		Enum.Material.Wood,
		palettes.WoodBeamDark
	)

	-- ROTOR & BLADES ASSEMBLY (Facing East into sunset valley)
	local hubPos = Vector3.new(wmPos.X + 10.0, wmPos.Y + 33, wmPos.Z)

	local bladesModel = Instance.new("Model")
	bladesModel.Name = "WindmillBlades"
	bladesModel.Parent = windmillModel

	local hub = createCylinder(
		bladesModel,
		"Hub",
		3.5,
		4.2,
		CFrame.new(hubPos),
		Enum.Material.Wood,
		palettes.WoodBeamDark
	)
	bladesModel.PrimaryPart = hub

	local bladeLength = 23
	local bladeOffset = 13.5
	local bladeAngles = { 0, math.pi / 2, math.pi, math.pi * 1.5 }

	for idx, angle in ipairs(bladeAngles) do
		local dirY = math.sin(angle)
		local dirZ = math.cos(angle)
		local bPos = hubPos + Vector3.new(0.6, dirY * bladeOffset, dirZ * bladeOffset)

		local sparCF = CFrame.new(bPos) * CFrame.Angles(angle, 0, 0)
		createPart(
			bladesModel,
			"Spar_" .. idx,
			Vector3.new(0.8, 0.8, bladeLength),
			sparCF,
			Enum.Material.Wood,
			palettes.WoodBeamDark,
			false
		)

		-- Canvas sail slat
		local sailCF = sparCF * CFrame.new(0.1, 1.8, 0) * CFrame.Angles(math.rad(12), 0, 0)
		local sail = createPart(
			bladesModel,
			"Sail_" .. idx,
			Vector3.new(0.25, 3.4, bladeLength - 2),
			sailCF,
			Enum.Material.Fabric,
			palettes.CanvasSail,
			false
		)
		sail.CastShadow = false

		-- Cross ribs
		for rib = -4, 4, 2 do
			local ribCF = sparCF * CFrame.new(0, 1.5, rib * 2.2)
			local ribPart = createPart(
				bladesModel,
				"Rib_" .. idx .. "_" .. rib,
				Vector3.new(0.4, 3.6, 0.4),
				ribCF,
				Enum.Material.Wood,
				palettes.WoodBeamDark,
				false
			)
			ribPart.CastShadow = false
		end
	end

	bladesModel:SetAttribute("IsRotating", true)
	bladesModel:SetAttribute("RotationSpeed", 0.35)
end

--------------------------------------------------------------------------------
-- 2. ZONE A: SPAWN HILL SHRINE & PANORAMIC LOOKOUT
--------------------------------------------------------------------------------
local function buildSpawnShrine(parent: Instance, config: any)
	local authoredSpawn = config.POSITIONS.SpawnHill
	-- TerrainBuilder raises the plaza when the real ground is higher than authored
	local plazaY = (config.RUNTIME and config.RUNTIME.SpawnPlazaY) or authoredSpawn.Y
	local shPos = Vector3.new(authoredSpawn.X, plazaY, authoredSpawn.Z)
	local palettes = config.PALETTES

	local shrineModel = Instance.new("Model")
	shrineModel.Name = "SpawnShrine"
	shrineModel.Parent = parent

	-- Stone Overlook Terrace Plaza (circular cobblestone dais)
	createCylinder(
		shrineModel,
		"OverlookTerrace",
		2.2,
		32,
		CFrame.new(shPos.X, shPos.Y - 0.5, shPos.Z) * CFrame.Angles(0, 0, math.rad(90)),
		Enum.Material.Cobblestone,
		palettes.StoneAncient
	)

	-- Inner decorative compass ring
	createCylinder(
		shrineModel,
		"TerraceCenterRing",
		2.3,
		14,
		CFrame.new(shPos.X, shPos.Y - 0.45, shPos.Z) * CFrame.Angles(0, 0, math.rad(90)),
		Enum.Material.Slate,
		palettes.StoneWeathered
	)

	-- Stone Balustrade along northern rim overlooking the valley. It used to
	-- run straight across the head of the stair flight (players had to climb
	-- over the rail to reach the steps); it now leaves a gateway between two
	-- gate pillars where the stairs leave the terrace.
	local railingRadius = 15.0
	local postsPerSide = 4
	local gateAngle = math.rad(30)
	local outerAngle = math.rad(70)
	local postIndex = 0

	for _, side in ipairs({ -1, 1 }) do
		local prevPost: Vector3? = nil
		for k = 0, postsPerSide - 1 do
			local alpha = k / (postsPerSide - 1)
			local angle = side * (gateAngle + (outerAngle - gateAngle) * alpha)
			local px = shPos.X + math.sin(angle) * railingRadius
			local pz = shPos.Z - math.cos(angle) * railingRadius
			local isGate = k == 0
			local postSize = if isGate then Vector3.new(1.9, 4.4, 1.9) else Vector3.new(1.4, 3.4, 1.4)
			local postCF = CFrame.new(px, shPos.Y + 0.5 + postSize.Y * 0.5, pz) * CFrame.Angles(0, -angle, 0)
			postIndex += 1
			createPart(shrineModel, (if isGate then "GatePillar_" else "BalustradePost_") .. postIndex, postSize, postCF, Enum.Material.Cobblestone, palettes.StoneAncient)
			if isGate then
				createPart(shrineModel, "GateCap_" .. postIndex, Vector3.new(2.4, 0.6, 2.4), postCF * CFrame.new(0, postSize.Y * 0.5 + 0.3, 0), Enum.Material.Slate, palettes.StoneWeathered)
			end

			local here = Vector3.new(px, 0, pz)
			if prevPost then
				local midP = Vector3.new((prevPost.X + px) / 2, shPos.Y + 3.2, (prevPost.Z + pz) / 2)
				local dist = (here - prevPost).Magnitude
				local dir = (here - prevPost).Unit
				createPart(shrineModel, "BalustradeRail_" .. postIndex, Vector3.new(0.8, 1.2, dist), CFrame.lookAt(midP, midP + dir), Enum.Material.Slate, palettes.StoneAncient)
			end
			prevPost = here
		end
	end

	-- 4 Carved Pagoda Stone Lanterns with warm golden flame
	local lanternPositions = {
		Vector3.new(shPos.X - 12, shPos.Y + 0.6, shPos.Z - 6),
		Vector3.new(shPos.X + 12, shPos.Y + 0.6, shPos.Z - 6),
		Vector3.new(shPos.X - 10, shPos.Y + 0.6, shPos.Z + 11),
		Vector3.new(shPos.X + 10, shPos.Y + 0.6, shPos.Z + 11),
	}

	for idx, lp in ipairs(lanternPositions) do
		createPart(shrineModel, "LanternBase_" .. idx, Vector3.new(2.4, 1.2, 2.4), CFrame.new(lp.X, lp.Y + 0.6, lp.Z), Enum.Material.Cobblestone, palettes.StoneAncient)
		createCylinder(shrineModel, "LanternCol_" .. idx, 2.4, 1.4, CFrame.new(lp.X, lp.Y + 2.4, lp.Z) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Slate, palettes.StoneAncient)
		createPart(shrineModel, "LanternTray_" .. idx, Vector3.new(2.8, 0.8, 2.8), CFrame.new(lp.X, lp.Y + 4, lp.Z), Enum.Material.Cobblestone, palettes.StoneAncient)

		local flame = createPart(shrineModel, "LanternFlame_" .. idx, Vector3.new(1.2, 1.4, 1.2), CFrame.new(lp.X, lp.Y + 5.1, lp.Z), Enum.Material.Neon, palettes.GlowLantern, false)
		flame.CastShadow = false

		local pLight = Instance.new("PointLight")
		pLight.Color = palettes.GlowLantern
		pLight.Brightness = 2.4
		pLight.Range = 18
		pLight.Shadows = true
		pLight.Parent = flame

		createPart(shrineModel, "LanternRoof_" .. idx, Vector3.new(3.5, 0.9, 3.5), CFrame.new(lp.X, lp.Y + 6.2, lp.Z), Enum.Material.Slate, palettes.StoneDark)
		createPart(shrineModel, "LanternFinial_" .. idx, Vector3.new(0.8, 0.8, 0.8), CFrame.new(lp.X, lp.Y + 7, lp.Z), Enum.Material.Cobblestone, palettes.StoneAncient)
	end

	-- (The plaza bench is built with the other seats in buildLandmarkSeating:
	-- it used to stand in the walkway to the stairs with its back to the view.)

	-- Traveler's Monolith at south edge
	local monoPos = Vector3.new(shPos.X, shPos.Y + 0.6, shPos.Z + 13)
	createPart(shrineModel, "MonolithBase", Vector3.new(3.2, 1, 3.2), CFrame.new(monoPos.X, monoPos.Y + 0.5, monoPos.Z), Enum.Material.Cobblestone, palettes.StoneAncient)
	createPart(shrineModel, "MonolithStone", Vector3.new(2.2, 6.5, 2.0), CFrame.new(monoPos.X, monoPos.Y + 4.2, monoPos.Z), Enum.Material.Slate, palettes.StoneAncient)
	local monoGem = createPart(shrineModel, "MonolithGem", Vector3.new(0.9, 1.4, 0.5), CFrame.new(monoPos.X, monoPos.Y + 5.8, monoPos.Z - 0.9), Enum.Material.Neon, palettes.GlowRuneAmber, false)
	monoGem.CastShadow = false
	local gemLight = Instance.new("PointLight")
	gemLight.Color = palettes.GlowRuneAmber
	gemLight.Range = 12
	gemLight.Brightness = 2.0
	gemLight.Parent = monoGem
end

--------------------------------------------------------------------------------
-- 3. ZONE A: WOODEN BRIDGE OVER WINDING RIVER
--------------------------------------------------------------------------------
local function buildWoodenBridge(parent: Instance, config: any)
	local bPos = config.POSITIONS.Bridge
	local palettes = config.PALETTES

	local bridgeModel = Instance.new("Model")
	bridgeModel.Name = "WoodenBridge"
	bridgeModel.Parent = parent

	local bridgeLength = 38
	local bridgeWidth = 13
	local northZ = bPos.Z - bridgeLength / 2
	local southZ = bPos.Z + bridgeLength / 2

	-- Both ends of the deck land on the real bank surface. With the analytic
	-- height the first and last planks were buried in the approach banks.
	local northGround = TerrainBuilder.getSurfaceY(bPos.X, northZ - 1.0, config)
	local southGround = TerrainBuilder.getSurfaceY(bPos.X, southZ + 1.0, config)
	local archRise = 2.6
	local plankThickness = 0.9
	local function deckTopAt(alpha: number): number
		return northGround + (southGround - northGround) * alpha + 0.3 + math.sin(alpha * math.pi) * archRise
	end

	-- Rebuilt so no two parts share a face. Shared faces between the old posts,
	-- rails and planks fought for the same pixels (z-fighting), which made the
	-- post feet and rail joints flicker in and out as the camera moved.
	--   * planks tilt with the arch and leave a small gap between each other
	--   * a curved stringer beam runs under each deck edge
	--   * posts are thinner than the rail, start inside the stringer and end
	--     inside a post cap, so every joint is a real overlap, never flush
	local function slopeAt(alpha: number): number
		local e = 0.01
		return (deckTopAt(alpha + e) - deckTopAt(alpha - e)) / (2 * e * bridgeLength)
	end

	local numPlanks = 19
	local pitch = bridgeLength / numPlanks
	for i = 1, numPlanks do
		local alpha = (i - 0.5) / numPlanks
		local pZ = northZ + alpha * bridgeLength
		local tilt = math.atan(slopeAt(alpha))
		createPart(
			bridgeModel,
			"DeckPlank_" .. i,
			Vector3.new(bridgeWidth, plankThickness, pitch - 0.14),
			CFrame.new(bPos.X, deckTopAt(alpha) - plankThickness / 2, pZ) * CFrame.Angles(-tilt, 0, 0),
			Enum.Material.WoodPlanks,
			if i % 2 == 0 then palettes.WoodPlank else palettes.WoodWarm
		)
	end

	-- under-deck stringers (one curved beam per side, in short straight runs)
	local runs = 10
	for _, side in ipairs({ -1, 1 }) do
		local sx = bPos.X + side * (bridgeWidth / 2 + 0.35)
		for i = 1, runs do
			local a0, a1 = (i - 1) / runs, i / runs
			local p0 = Vector3.new(sx, deckTopAt(a0) - 0.75, northZ + a0 * bridgeLength)
			local p1 = Vector3.new(sx, deckTopAt(a1) - 0.75, northZ + a1 * bridgeLength)
			createPart(bridgeModel, "Stringer_" .. side .. "_" .. i, Vector3.new(0.7, 1.3, (p1 - p0).Magnitude + 0.5), CFrame.lookAt((p0 + p1) / 2, p1), Enum.Material.Wood, palettes.WoodDark)
		end
	end

	-- Support Log Pylons: from the riverbed up into the stringers
	for idx, offset in ipairs({
		Vector2.new(-bridgeWidth / 2 - 0.35, -10),
		Vector2.new(bridgeWidth / 2 + 0.35, -10),
		Vector2.new(-bridgeWidth / 2 - 0.35, 10),
		Vector2.new(bridgeWidth / 2 + 0.35, 10),
	}) do
		local px, pz = bPos.X + offset.X, bPos.Z + offset.Y
		local top = deckTopAt((pz - northZ) / bridgeLength) - 0.9
		local bottom = TerrainBuilder.getSurfaceY(px, pz, config) - 2.0
		local length = math.max(top - bottom, 2.0)
		createCylinder(bridgeModel, "BridgePylon_" .. idx, length, 1.6, CFrame.new(px, bottom + length / 2, pz) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Wood, palettes.WoodDark)
	end

	-- Handrails: posts rise from the stringers through a cap; the rail runs
	-- cap to cap on top of the posts.
	for side = -1, 1, 2 do
		local sideX = bPos.X + side * (bridgeWidth / 2 + 0.35)
		local numPosts = 8
		local prev: Vector3? = nil
		for p = 1, numPosts do
			local alpha = (p - 1) / (numPosts - 1)
			local postZ = northZ + alpha * bridgeLength
			local deckTop = deckTopAt(alpha)
			local railY = deckTop + 3.0
			local bottom = deckTop - 1.3
			createPart(bridgeModel, "BridgePost_" .. side .. "_" .. p, Vector3.new(0.62, railY - bottom, 0.62), CFrame.new(sideX, (railY + bottom) / 2, postZ), Enum.Material.Wood, palettes.WoodDark)
			createPart(bridgeModel, "BridgePostCap_" .. side .. "_" .. p, Vector3.new(1.05, 0.5, 1.05), CFrame.new(sideX, railY + 0.18, postZ), Enum.Material.Wood, palettes.WoodBeamDark)
			local railPoint = Vector3.new(sideX, railY, postZ)
			if prev then
				local mid = (prev + railPoint) / 2
				createPart(bridgeModel, "BridgeHandrail_" .. side .. "_" .. p, Vector3.new(0.82, 0.7, (railPoint - prev).Magnitude - 0.2), CFrame.lookAt(mid, railPoint), Enum.Material.WoodPlanks, palettes.WoodWarm)
				-- mid rail a little lower, also cap to cap
				local m0, m1 = prev - Vector3.new(0, 1.35, 0), railPoint - Vector3.new(0, 1.35, 0)
				createPart(bridgeModel, "BridgeMidRail_" .. side .. "_" .. p, Vector3.new(0.4, 0.36, (m1 - m0).Magnitude - 0.1), CFrame.lookAt((m0 + m1) / 2, m1), Enum.Material.Wood, palettes.WoodDark)
			end
			prev = railPoint
		end
	end

	-- Walking surface: smooth invisible ramps along the arch (no stepping)
	local rampSegments = 12
	for i = 1, rampSegments do
		local a0, a1 = (i - 1) / rampSegments, i / rampSegments
		local p0 = Vector3.new(bPos.X, deckTopAt(a0), northZ + a0 * bridgeLength)
		local p1 = Vector3.new(bPos.X, deckTopAt(a1), northZ + a1 * bridgeLength)
		local mid = (p0 + p1) * 0.5
		local ramp = createPart(bridgeModel, "DeckWalkSurface_" .. i, Vector3.new(bridgeWidth - 1.6, 1.0, (p1 - p0).Magnitude + 0.15), CFrame.lookAt(mid, p1) * CFrame.new(0, -0.48, 0), Enum.Material.SmoothPlastic, palettes.WoodPlank, true)
		ramp.Transparency = 1
		ramp.CastShadow = false
		ramp.CanQuery = false
		workspace.Terrain:FillBlock(CFrame.lookAt(mid, p1) * CFrame.new(0, 5.05, 0), Vector3.new(bridgeWidth + 2, 10, (p1 - p0).Magnitude + 0.2), Enum.Material.Air)
	end
	for _, plank in ipairs(bridgeModel:GetChildren()) do
		if plank:IsA("BasePart") and string.sub(plank.Name, 1, 10) == "DeckPlank_" then
			plank.CanCollide = false
		end
	end

	-- Entrance Lantern Posts with warm hanging lanterns
	local entrancePosts = {}
	for _, xz in ipairs({
		Vector2.new(bPos.X - bridgeWidth / 2 - 1.5, northZ - 2),
		Vector2.new(bPos.X + bridgeWidth / 2 + 1.5, southZ + 2),
	}) do
		-- post foot sunk slightly into the real bank
		table.insert(entrancePosts, Vector3.new(xz.X, TerrainBuilder.getSurfaceY(xz.X, xz.Y, config) - 0.3, xz.Y))
	end

	for idx, ep in ipairs(entrancePosts) do
		createPart(bridgeModel, "LanternPost_" .. idx, Vector3.new(1.2, 9.5, 1.2), CFrame.new(ep.X, ep.Y + 4.75, ep.Z), Enum.Material.Wood, palettes.WoodDark)
		createPart(bridgeModel, "LanternArm_" .. idx, Vector3.new(2.6, 0.8, 0.8), CFrame.new(ep.X + (if idx == 1 then 1.1 else -1.1), ep.Y + 9.0, ep.Z), Enum.Material.Wood, palettes.WoodDark)

		local lX = ep.X + (if idx == 1 then 2.1 else -2.1)
		local lanternCore = createPart(bridgeModel, "BridgeLantern_" .. idx, Vector3.new(1.2, 1.5, 1.2), CFrame.new(lX, ep.Y + 7.2, ep.Z), Enum.Material.Neon, palettes.GlowLantern, false)
		lanternCore.CastShadow = false

		local lLight = Instance.new("PointLight")
		lLight.Color = palettes.GlowLantern
		lLight.Brightness = 2.4
		lLight.Range = 18
		lLight.Shadows = true
		lLight.Parent = lanternCore
	end
end

--------------------------------------------------------------------------------
-- 4. ZONE B: LAKESIDE DOCK & PAVILION
--------------------------------------------------------------------------------
local function buildLakesideStructures(parent: Instance, config: any)
	local palettes = config.PALETTES
	local lakesideFolder = Instance.new("Folder")
	lakesideFolder.Name = "LakesideStructures"
	lakesideFolder.Parent = parent

	-- A. WOODEN LAKESIDE DOCK (extending into the calm water)
	local dPos = config.POSITIONS.LakesideDock
	local dockModel = Instance.new("Model")
	dockModel.Name = "LakesideDock"
	dockModel.Parent = lakesideFolder

	local dockLength = 32
	local dockWidth = 9
	local numPlanks = 16

	-- The deck must clear the bank it starts on: with the analytic height the
	-- landward planks disappeared into the shore. Take the highest real
	-- ground under the deck (lakebed under water is far lower) and keep the
	-- planks just above it, never lower than authored.
	local deckTop = dPos.Y + 0.4
	for i = 1, numPlanks do
		local px = dPos.X + ((i - 1) / (numPlanks - 1)) * dockLength
		for _, dz in ipairs({ -dockWidth / 2, 0, dockWidth / 2 }) do
			deckTop = math.max(deckTop, TerrainBuilder.getSurfaceY(px, dPos.Z + dz, config) + 0.2)
		end
	end
	deckTop = math.min(deckTop, dPos.Y + 3.5)
	dockModel:SetAttribute("DeckTopY", deckTop)
	local deckY = deckTop - 0.4

	-- Wooden plank deck
	for i = 1, numPlanks do
		local alpha = (i - 1) / (numPlanks - 1)
		local px = dPos.X + alpha * dockLength
		createPart(
			dockModel,
			"DockPlank_" .. i,
			Vector3.new(1.9, 0.8, dockWidth),
			CFrame.new(px, deckY, dPos.Z),
			Enum.Material.WoodPlanks,
			if i % 2 == 0 then palettes.WoodPlank else palettes.WoodWarm
		)
	end

	-- Wooden pilings into the lakebed
	local pylonOffsets = {
		Vector3.new(4, -4.5, -dockWidth / 2 + 0.6),
		Vector3.new(4, -4.5, dockWidth / 2 - 0.6),
		Vector3.new(16, -4.5, -dockWidth / 2 + 0.6),
		Vector3.new(16, -4.5, dockWidth / 2 - 0.6),
		Vector3.new(28, -4.5, -dockWidth / 2 + 0.6),
		Vector3.new(28, -4.5, dockWidth / 2 - 0.6),
	}
	for idx, off in ipairs(pylonOffsets) do
		createCylinder(
			dockModel,
			"DockPiling_" .. idx,
			11,
			1.8,
			CFrame.new(dPos.X + off.X, deckY + off.Y, dPos.Z + off.Z) * CFrame.Angles(0, 0, math.rad(90)),
			Enum.Material.Wood,
			palettes.WoodBeamDark
		)
		-- Mooring Cleat / Bollard at top
		createCylinder(
			dockModel,
			"DockBollard_" .. idx,
			1.6,
			1.2,
			CFrame.new(dPos.X + off.X, deckY + 1.2, dPos.Z + off.Z) * CFrame.Angles(0, 0, math.rad(90)),
			Enum.Material.Wood,
			palettes.WoodDark
		)
	end
	-- (The dock bench is built in buildLandmarkSeating: the old seat hovered
	-- above the planks with no legs and faced the shore instead of the lake.)

	-- Dock Lantern Post at the water's edge
	createPart(dockModel, "DockLanternPost", Vector3.new(1.0, 7.5, 1.0), CFrame.new(dPos.X + dockLength - 1, deckY + 3.75, dPos.Z - dockWidth / 2 + 0.6), Enum.Material.Wood, palettes.WoodDark)
	local dLantern = createPart(dockModel, "DockLantern", Vector3.new(1.2, 1.4, 1.2), CFrame.new(dPos.X + dockLength - 1, deckY + 6.8, dPos.Z - dockWidth / 2 + 0.6), Enum.Material.Neon, palettes.GlowLantern, false)
	dLantern.CastShadow = false
	local dLight = Instance.new("PointLight")
	dLight.Color = palettes.GlowLantern
	dLight.Brightness = 2.2
	dLight.Range = 20
	dLight.Shadows = true
	dLight.Parent = dLantern

	-- Moored Wooden Rowboat beside the dock. It floats on the water line (it
	-- used to sit almost entirely under water) and is built in one local frame
	-- so the hull boards actually meet; the slight angle keeps it clear of the
	-- dock edge.
	local waterLevel = config.POSITIONS.WaterLevel
	local boatCF = CFrame.new(dPos.X + 20, waterLevel + 0.1, dPos.Z + dockWidth / 2 + 3.9) * CFrame.Angles(0, math.rad(8), 0)
	createPart(dockModel, "BoatFloor", Vector3.new(11.4, 0.5, 4.2), boatCF, Enum.Material.WoodPlanks, palettes.WoodPlank)
	for _, sz in ipairs({ -1, 1 }) do
		createPart(dockModel, if sz < 0 then "BoatHullL" else "BoatHullR", Vector3.new(12, 1.6, 0.5), boatCF * CFrame.new(0, 0.55, sz * 2.35), Enum.Material.Wood, palettes.WoodDark)
	end
	createPart(dockModel, "BoatBow", Vector3.new(0.5, 1.6, 5.2), boatCF * CFrame.new(6.0, 0.55, 0), Enum.Material.Wood, palettes.WoodDark)
	createPart(dockModel, "BoatStern", Vector3.new(0.5, 1.6, 5.2), boatCF * CFrame.new(-6.0, 0.55, 0), Enum.Material.Wood, palettes.WoodDark)
	createPart(dockModel, "BoatSeat", Vector3.new(1.4, 0.35, 4.2), boatCF * CFrame.new(0, 0.85, 0), Enum.Material.WoodPlanks, palettes.WoodWarm)

	-- (Lakeside tea pavilion replaced by the Javanese pendopo)
end

--------------------------------------------------------------------------------
-- 5. ZONE C: EXPANDED ANCIENT RUINS & HIGH VISTA WATCHTOWER
--------------------------------------------------------------------------------
local function buildAncientRuins(parent: Instance, config: any)
	local rPos = config.POSITIONS.Ruins
	local palettes = config.PALETTES

	local ruinsModel = Instance.new("Model")
	ruinsModel.Name = "AncientRuins"
	ruinsModel.Parent = parent

	-- A. GRAND RUINED ARCHWAY
	local archCenter = Vector3.new(rPos.X, rPos.Y + 1.0, rPos.Z)

	local colLeftPos = archCenter + Vector3.new(-8, 0, 0)
	createPart(ruinsModel, "ArchPedestalL", Vector3.new(4.5, 2, 4.5), CFrame.new(colLeftPos.X, colLeftPos.Y + 1, colLeftPos.Z), Enum.Material.Cobblestone, palettes.StoneAncient)
	createCylinder(ruinsModel, "ArchColL", 18, 3.4, CFrame.new(colLeftPos.X, colLeftPos.Y + 11, colLeftPos.Z) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Slate, palettes.StoneAncient)
	createPart(ruinsModel, "ArchCapitalL", Vector3.new(4.6, 2.0, 4.6), CFrame.new(colLeftPos.X, colLeftPos.Y + 21, colLeftPos.Z), Enum.Material.Cobblestone, palettes.StoneAncient)

	local colRightPos = archCenter + Vector3.new(8, 0, 0)
	createPart(ruinsModel, "ArchPedestalR", Vector3.new(4.5, 2, 4.5), CFrame.new(colRightPos.X, colRightPos.Y + 1, colRightPos.Z), Enum.Material.Cobblestone, palettes.StoneAncient)
	createCylinder(ruinsModel, "ArchColR", 18, 3.4, CFrame.new(colRightPos.X, colRightPos.Y + 11, colRightPos.Z) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Slate, palettes.StoneAncient)
	createPart(ruinsModel, "ArchCapitalR", Vector3.new(4.6, 2.0, 4.6), CFrame.new(colRightPos.X, colRightPos.Y + 21, colRightPos.Z), Enum.Material.Cobblestone, palettes.StoneAncient)

	createPart(ruinsModel, "ArchLintelL", Vector3.new(9, 2.6, 3.8), CFrame.new(archCenter.X - 4.0, archCenter.Y + 23, archCenter.Z) * CFrame.Angles(0, 0, math.rad(10)), Enum.Material.Slate, palettes.StoneAncient)
	createPart(ruinsModel, "ArchLintelR", Vector3.new(9, 2.6, 3.8), CFrame.new(archCenter.X + 4.0, archCenter.Y + 23, archCenter.Z) * CFrame.Angles(0, 0, math.rad(-10)), Enum.Material.Slate, palettes.StoneAncient)
	createPart(ruinsModel, "ArchKeystone", Vector3.new(4.0, 3.4, 4.2), CFrame.new(archCenter.X, archCenter.Y + 24.4, archCenter.Z), Enum.Material.Cobblestone, palettes.StoneWeathered)

	-- Creeping moss / ivy clinging to the arch
	local ivy = createPart(ruinsModel, "ArchIvy", Vector3.new(5.0, 1.8, 1.8), CFrame.new(archCenter.X - 4.5, archCenter.Y + 21.5, archCenter.Z + 1.4), Enum.Material.LeafyGrass, palettes.GrassLush, false)
	ivy.CastShadow = false

	-- B. EXPANDED RUINED COLONNADE
	local pillarData = {
		-- Standing Intact Columns
		{ Pos = Vector3.new(rPos.X - 20, rPos.Y + 1.0, rPos.Z - 10), Height = 18, Intact = true },
		{ Pos = Vector3.new(rPos.X + 20, rPos.Y + 1.0, rPos.Z - 10), Height = 18, Intact = true },
		{ Pos = Vector3.new(rPos.X - 22, rPos.Y + 1.0, rPos.Z + 12), Height = 18, Intact = true },
		{ Pos = Vector3.new(rPos.X + 22, rPos.Y + 1.0, rPos.Z + 12), Height = 18, Intact = true },

		-- Broken Standing Columns
		{ Pos = Vector3.new(rPos.X - 14, rPos.Y + 1.0, rPos.Z + 22), Height = 9, Intact = false },
		{ Pos = Vector3.new(rPos.X + 14, rPos.Y + 1.0, rPos.Z + 22), Height = 13, Intact = false },
		{ Pos = Vector3.new(rPos.X - 28, rPos.Y + 1.0, rPos.Z - 2), Height = 7, Intact = false },
		{ Pos = Vector3.new(rPos.X + 28, rPos.Y + 1.0, rPos.Z - 2), Height = 11, Intact = false },
	}

	for idx, p in ipairs(pillarData) do
		-- Each pillar stands on the real ground where it is (outer pillars sit
		-- on the edge of the flattened courtyard).
		local pedGround = TerrainBuilder.getSurfaceY(p.Pos.X, p.Pos.Z, config) - 0.4
		p.Pos = Vector3.new(p.Pos.X, math.max(p.Pos.Y, pedGround), p.Pos.Z)
		createPart(ruinsModel, "PillarPed_" .. idx, Vector3.new(3.8, 1.6, 3.8), CFrame.new(p.Pos.X, p.Pos.Y + 0.8, p.Pos.Z), Enum.Material.Cobblestone, palettes.StoneAncient)
		createCylinder(ruinsModel, "PillarCol_" .. idx, p.Height, 2.8, CFrame.new(p.Pos.X, p.Pos.Y + 0.8 + p.Height / 2, p.Pos.Z) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Slate, palettes.StoneAncient)
		if p.Intact then
			createPart(ruinsModel, "PillarCap_" .. idx, Vector3.new(4.0, 1.6, 4.0), CFrame.new(p.Pos.X, p.Pos.Y + 0.8 + p.Height + 0.8, p.Pos.Z), Enum.Material.Cobblestone, palettes.StoneAncient)
		else
			createPart(ruinsModel, "PillarBreak_" .. idx, Vector3.new(2.6, 1.4, 2.6), CFrame.new(p.Pos.X, p.Pos.Y + 0.8 + p.Height + 0.7, p.Pos.Z) * CFrame.Angles(0.2, 0.4, -0.2), Enum.Material.Slate, palettes.StoneWeathered)
		end
	end

	-- Toppled fluted columns lying horizontally on the grass. Each drum rests
	-- on the real surface (they were half sunk into the ground before).
	local function toppledDrum(name: string, length: number, x: number, z: number, yawDeg: number)
		local restY = TerrainBuilder.getSurfaceY(x, z, config) + 1.4 - 0.25
		createCylinder(ruinsModel, name, length, 2.8, CFrame.new(x, restY, z) * CFrame.Angles(0, math.rad(yawDeg), 0), Enum.Material.Slate, palettes.StoneAncient)
	end
	toppledDrum("ToppledCol1_A", 7, rPos.X - 8, rPos.Z + 18, 35)
	toppledDrum("ToppledCol1_B", 6, rPos.X - 1.5, rPos.Z + 22, 45)
	toppledDrum("ToppledCol2_A", 8, rPos.X + 8, rPos.Z - 20, -25)
	toppledDrum("ToppledCol2_B", 5, rPos.X + 14, rPos.Z - 22.5, -15)

	-- C. ANCIENT RUNIC ALTAR DAIS
	local altarCenter = Vector3.new(rPos.X, rPos.Y + 1.0, rPos.Z - 12)
	createPart(ruinsModel, "AltarDaisTier1", Vector3.new(18, 1.4, 18), CFrame.new(altarCenter.X, altarCenter.Y + 0.7, altarCenter.Z), Enum.Material.Cobblestone, palettes.StoneAncient)
	createPart(ruinsModel, "AltarDaisTier2", Vector3.new(13, 1.4, 13), CFrame.new(altarCenter.X, altarCenter.Y + 2.1, altarCenter.Z), Enum.Material.Cobblestone, palettes.StoneAncient)
	createPart(ruinsModel, "AltarTable", Vector3.new(7, 2.6, 7), CFrame.new(altarCenter.X, altarCenter.Y + 4.1, altarCenter.Z), Enum.Material.Slate, palettes.StoneAncient)

	-- Glowing Ancient Runic Seal in center
	local runeDisc = createCylinder(
		ruinsModel,
		"RuneSeal",
		0.4,
		4.2,
		CFrame.new(altarCenter.X, altarCenter.Y + 5.5, altarCenter.Z) * CFrame.Angles(0, 0, math.rad(90)),
		Enum.Material.Neon,
		palettes.GlowRuneCyan,
		false
	)
	runeDisc.CastShadow = false

	local runeLight = Instance.new("PointLight")
	runeLight.Name = "RuneLight"
	runeLight.Color = palettes.GlowRuneCyan
	runeLight.Range = 18
	runeLight.Brightness = 2.4
	runeLight.Shadows = true
	runeLight.Parent = runeDisc

	-- D. HIGH VISTA RUINED WATCHTOWER (Highest viewpoint in the game)
	local wtPos = config.POSITIONS.RuinsWatchtower
	local wtModel = Instance.new("Model")
	wtModel.Name = "RuinedWatchtower"
	wtModel.Parent = ruinsModel

	-- Circular Stone Tower Base
	createCylinder(
		wtModel,
		"TowerBase",
		3.0,
		24,
		CFrame.new(wtPos.X, wtPos.Y + 1.5, wtPos.Z) * CFrame.Angles(0, 0, math.rad(90)),
		Enum.Material.Cobblestone,
		palettes.StoneAncient
	)

	-- Semi-circular Ruined Stone Walls (overlooking the southern valleys)
	local wallRadius = 10.5
	local numWallBlocks = 9
	for i = 1, numWallBlocks do
		local alpha = (i - 1) / (numWallBlocks - 1)
		local angle = math.rad(130) + alpha * math.rad(160)
		local wx = wtPos.X + math.cos(angle) * wallRadius
		local wz = wtPos.Z + math.sin(angle) * wallRadius
		local wallHeight = if i % 2 == 0 then 14.0 else 10.5

		createPart(
			wtModel,
			"TowerWall_" .. i,
			Vector3.new(3.4, wallHeight, 3.4),
			CFrame.new(wx, wtPos.Y + 3.0 + wallHeight / 2, wz) * CFrame.Angles(0, -angle, 0),
			Enum.Material.Slate,
			if i % 3 == 0 then palettes.StoneMossy else palettes.StoneAncient
		)
	end

	-- (The high vista stone bench is built in buildLandmarkSeating: it used to
	-- be a decorative slab hovering above the floor that nobody could sit on.)
	wtModel:SetAttribute("FloorTopY", wtPos.Y + 3.0)

	-- Ancient Glowing Relic Pillar at the tower edge
	local relicPillar = createPart(
		wtModel,
		"RelicPedestal",
		Vector3.new(2.4, 4.5, 2.4),
		CFrame.new(wtPos.X + 6.0, wtPos.Y + 5.25, wtPos.Z - 5.0),
		Enum.Material.Slate,
		palettes.StoneAncient
	)
	local relicGem = createPart(
		wtModel,
		"RelicGem",
		Vector3.new(1.2, 1.6, 1.2),
		CFrame.new(wtPos.X + 6.0, wtPos.Y + 8.2, wtPos.Z - 5.0),
		Enum.Material.Neon,
		palettes.GlowRuneAmber,
		false
	)
	relicGem.CastShadow = false
	local rLight = Instance.new("PointLight")
	rLight.Color = palettes.GlowRuneAmber
	rLight.Brightness = 2.2
	rLight.Range = 16
	rLight.Parent = relicGem
end

--------------------------------------------------------------------------------
-- 6. DISTANT FLOATING SKY ISLANDS
--------------------------------------------------------------------------------
local function buildFloatingIslands(parent: Instance, config: any)
	local palettes = config.PALETTES

	local skyIslandsFolder = Instance.new("Folder")
	skyIslandsFolder.Name = "FloatingSkyIslands"
	skyIslandsFolder.Parent = parent

	local islandData = {
		{ Pos = config.POSITIONS.FloatingIsland1, Radius = 26, Height = 15 },
		{ Pos = config.POSITIONS.FloatingIsland2, Radius = 20, Height = 12 },
		{ Pos = config.POSITIONS.FloatingIsland3, Radius = 17, Height = 10 },
	}

	for idx, isl in ipairs(islandData) do
		local islModel = Instance.new("Model")
		islModel.Name = "FloatingIsland_" .. idx
		islModel.Parent = skyIslandsFolder

		-- Grassy Flat Top Plateau
		createCylinder(
			islModel,
			"GrassyTop",
			3.2,
			isl.Radius * 2,
			CFrame.new(isl.Pos) * CFrame.Angles(0, 0, math.rad(90)),
			Enum.Material.Grass,
			palettes.GrassSunlit
		)

		-- Inverted Rocky Cone Underneath (Tapering slate tiers)
		local steps = 5
		for s = 1, steps do
			local sAlpha = s / steps
			local curR = isl.Radius * (1 - sAlpha * 0.75)
			local curY = isl.Pos.Y - (s * (isl.Height / steps))
			createCylinder(
				islModel,
				"RockTier_" .. s,
				isl.Height / steps + 0.6,
				curR * 2,
				CFrame.new(isl.Pos.X, curY, isl.Pos.Z) * CFrame.Angles(0, 0, math.rad(90)),
				Enum.Material.Slate,
				palettes.StoneAncient
			)
		end

		-- Solitary Golden Tree on the floating island
		local treeX = isl.Pos.X + 2
		local treeZ = isl.Pos.Z - 3
		local treeBaseY = isl.Pos.Y + 1.6

		createCylinder(
			islModel,
			"IslandTrunk",
			10,
			1.8,
			CFrame.new(treeX, treeBaseY + 5.0, treeZ) * CFrame.Angles(0, 0, math.rad(90)),
			Enum.Material.Wood,
			palettes.WoodTrunk
		)

		local foliageOffsets = {
			Vector3.new(0, 11, 0),
			Vector3.new(3.5, 9.5, 2.5),
			Vector3.new(-3.0, 10, -2.5),
		}
		for fIdx, fOff in ipairs(foliageOffsets) do
			local fol = Instance.new("Part")
			fol.Name = "IslandFoliage_" .. fIdx
			fol.Shape = Enum.PartType.Ball
			fol.Size = Vector3.new(8, 8, 8)
			fol.CFrame = CFrame.new(treeX + fOff.X, treeBaseY + fOff.Y, treeZ + fOff.Z)
			fol.Material = Enum.Material.SmoothPlastic
			fol.Color = palettes.FoliageBirchAmber
			fol.Anchored = true
			fol.CanCollide = false
			fol.CanTouch = false
			fol.CanQuery = false
			fol.Parent = islModel
		end

		-- Small ancient ruin pillar fragment
		createCylinder(
			islModel,
			"RuinFragment",
			5.5,
			2.2,
			CFrame.new(isl.Pos.X - isl.Radius * 0.4, isl.Pos.Y + 3.8, isl.Pos.Z + isl.Radius * 0.3) * CFrame.Angles(0.2, 0.3, math.rad(85)),
			Enum.Material.Cobblestone,
			palettes.StoneAncient
		)

		-- Floating Rock Shards orbiting nearby
		local shardOffsets = {
			Vector3.new(isl.Radius + 7, 4, 6),
			Vector3.new(-isl.Radius - 8, -5, -5),
			Vector3.new(5, -7, isl.Radius + 8),
		}
		for sIdx, sOff in ipairs(shardOffsets) do
			local shard = createPart(
				islModel,
				"RockShard_" .. sIdx,
				Vector3.new(4.5, 5.5, 4.5),
				CFrame.new(isl.Pos + sOff) * CFrame.Angles(0.3 * sIdx, 0.5 * sIdx, 0.2 * sIdx),
				Enum.Material.Slate,
				palettes.StoneWeathered
			)
			shard.CastShadow = false
		end
	end
end

--------------------------------------------------------------------------------
-- 7. DISTANT MOUNTAIN PEAKS FRAMING THE EXPANDED 3X MAP
--------------------------------------------------------------------------------
local function buildDistantMountains(parent: Instance, config: any)
	local palettes = config.PALETTES

	local mountainsFolder = Instance.new("Folder")
	mountainsFolder.Name = "DistantMountains"
	mountainsFolder.Parent = parent

	-- Ring of 24 mountain peaks enclosing the expanded map horizon
	local numPeaks = 24
	local minRadius = 720
	local maxRadius = 1050

	for i = 1, numPeaks do
		local angle = (i / numPeaks) * (math.pi * 2)
		local dist = minRadius + (i % 4) * 90
		local px = math.cos(angle) * dist
		local pz = math.sin(angle) * dist

		local peakHeight = 160 + ((i * 37) % 130) -- 160 to 290
		local peakWidth = 110 + ((i * 23) % 60)   -- 110 to 170

		local mountainCF = CFrame.new(px, peakHeight / 2 - 10, pz) * CFrame.Angles(0, angle + math.rad(90), 0)

		local mainWedge = createWedge(
			mountainsFolder,
			"MountainWedgeA_" .. i,
			Vector3.new(peakWidth, peakHeight, peakWidth * 0.65),
			mountainCF * CFrame.new(0, 0, -peakWidth * 0.16),
			Enum.Material.Slate,
			if i % 2 == 0 then palettes.MountainDusk else palettes.MountainDuskDark,
			true
		)
		mainWedge.CastShadow = true

		local backWedge = createWedge(
			mountainsFolder,
			"MountainWedgeB_" .. i,
			Vector3.new(peakWidth, peakHeight, peakWidth * 0.65),
			mountainCF * CFrame.new(0, 0, peakWidth * 0.16) * CFrame.Angles(0, math.pi, 0),
			Enum.Material.Slate,
			if i % 2 == 0 then palettes.MountainDusk else palettes.MountainDuskDark,
			true
		)
		backWedge.CastShadow = true
	end
end

--------------------------------------------------------------------------------
-- 8. WHITE DWARF SUN (Revision 3: Single White Celestial Body in Sunset Sky)
--------------------------------------------------------------------------------
local function buildWhiteDwarfSun(parent: Instance, config: any)
	local Lighting = game:GetService("Lighting")

	-- Compute normalized sunset direction dynamically from Lighting, with analytical fallback
	local sunDir: Vector3
	local ok, dir = pcall(function()
		return Lighting:GetSunDirection()
	end)
	if ok and typeof(dir) == "Vector3" and dir.Magnitude > 0.1 then
		sunDir = dir.Unit
	else
		-- ClockTime 17.8 and GeographicLatitude 38 sunset vector
		sunDir = Vector3.new(-0.844, 0.182, -0.505).Unit
	end

	-- Place large white dwarf glowing sun in the sunset direction beyond distant mountains
	local sunDistance = 2100.0
	local sunDiameter = 220.0
	local sunPos = sunDir * sunDistance

	local sun = Instance.new("Part")
	sun.Name = "WhiteDwarfSun"
	sun.Shape = Enum.PartType.Ball
	sun.Size = Vector3.new(sunDiameter, sunDiameter, sunDiameter)
	sun.CFrame = CFrame.new(sunPos)
	sun.Material = Enum.Material.Neon
	sun.Color = Color3.fromRGB(255, 255, 255) -- Pure white
	sun.Anchored = true
	sun.CanCollide = false
	sun.CanTouch = false
	sun.CanQuery = false
	sun.CastShadow = false
	sun.TopSurface = Enum.SurfaceType.Smooth
	sun.BottomSurface = Enum.SurfaceType.Smooth
	sun.Parent = parent
end

--------------------------------------------------------------------------------
-- 9. ZONE C: OLD CATHEDRAL FROM ANOTHER REALM (Revision 3 Landmark)
--------------------------------------------------------------------------------
local function buildCathedral(parent: Instance, config: any)
	local authoredPos = config.POSITIONS.Cathedral or Vector3.new(270, 38.0, -100)
	local palettes = config.PALETTES

	local cathedralModel = Instance.new("Model")
	cathedralModel.Name = "OldCathedral"
	cathedralModel.Parent = parent

	-- Facing West into the setting sun (local +Z points toward sunset West / -X world)
	local facing = CFrame.Angles(0, -math.pi / 2, 0)

	-- Site grading. The plinth used to sit at a fixed height that was about
	-- level with the real ground, so the lower grand steps were buried and the
	-- footprint edges were swallowed by the slope. Sample the real surface
	-- under the plinth, seat the building on the average, cut away any ground
	-- poking up inside the footprint and give the low side a foundation.
	local footprintCF = CFrame.new(authoredPos.X, 0, authoredPos.Z) * facing
	local groundSum, groundCount = 0, 0
	local minGround, maxGround = math.huge, -math.huge
	for lx = -22, 22, 11 do
		for lz = -46, 38, 12 do
			local p = footprintCF:PointToWorldSpace(Vector3.new(lx, 0, lz))
			local g = TerrainBuilder.getSurfaceY(p.X, p.Z, config)
			groundSum += g
			groundCount += 1
			minGround = math.min(minGround, g)
			maxGround = math.max(maxGround, g)
		end
	end
	local baseY = groundSum / groundCount - 0.4
	local cPos = Vector3.new(authoredPos.X, baseY, authoredPos.Z)
	local baseCF = CFrame.new(cPos) * facing
	cathedralModel:SetAttribute("PlinthTopY", baseY + 3.0)

	if maxGround > baseY + 0.6 then
		local cutHeight = (maxGround - baseY) + 8.0
		workspace.Terrain:FillBlock(baseCF * CFrame.new(0, 0.6 + cutHeight * 0.5, -4), Vector3.new(44, cutHeight, 84), Enum.Material.Air)
	end
	local function toWorld(lx: number, ly: number, lz: number, angX: number?, angY: number?, angZ: number?): CFrame
		local cf = baseCF * CFrame.new(lx, ly, lz)
		if angX or angY or angZ then
			cf = cf * CFrame.Angles(angX or 0, angY or 0, angZ or 0)
		end
		return cf
	end

	----------------------------------------------------------------------------
	-- A. FOUNDATION PLATFORM & APPROACH STEPS
	----------------------------------------------------------------------------
	-- Weathered stone foundation plinth
	createPart(
		cathedralModel,
		"CathedralPlinth",
		Vector3.new(44, 3.0, 84),
		toWorld(0, 1.5, -4),
		Enum.Material.Cobblestone,
		palettes.StoneWeathered
	)

	-- Foundation skirt on the downhill side so the plinth never hovers
	local skirtDepth = baseY - minGround + 1.2
	if skirtDepth > 0.6 then
		createPart(
			cathedralModel,
			"CathedralFoundation",
			Vector3.new(43.6, skirtDepth, 83.6),
			toWorld(0, 0.2 - skirtDepth * 0.5, -4),
			Enum.Material.Cobblestone,
			palettes.StoneDark
		)
	end

	-- Grand West entrance stairs: one continuous flight from the plinth top
	-- all the way down to the real ground in front of the portal. Each step is
	-- a solid stone block resting on the ground (classic stepped stair), so
	-- the flight never stops short and never shows raw earth or floating slabs.
	local plinthTop = 3.0
	local tread = 2.4
	local rise = 0.7
	local stairWidth = 22
	local prevTop = plinthTop
	for idx = 1, 40 do
		local lz = 38 + tread * (idx - 0.5)
		local lowG = math.huge
		local highG = -math.huge
		for _, lx in ipairs({ -stairWidth / 2 + 1, 0, stairWidth / 2 - 1 }) do
			local p = baseCF:PointToWorldSpace(Vector3.new(lx, 0, lz))
			local g = TerrainBuilder.getSurfaceY(p.X, p.Z, config) - baseY
			lowG = math.min(lowG, g)
			highG = math.max(highG, g)
		end
		local top = prevTop - rise
		if top <= highG + 0.1 then
			break -- this tread would be at/below the ground: we reached the bottom
		end
		local bottom = lowG - 1.0
		createPart(
			cathedralModel,
			"GrandStep_" .. idx,
			Vector3.new(stairWidth, top - bottom, tread + 0.05),
			toWorld(0, (top + bottom) * 0.5, lz),
			Enum.Material.Cobblestone,
			if idx % 2 == 0 then palettes.StoneAncient else palettes.StoneWeathered
		)
		prevTop = top
	end

	----------------------------------------------------------------------------
	-- B. TALL GOTHIC NAVE (Main Body & Pitched Gable Roof)
	----------------------------------------------------------------------------
	-- Nave interior floor
	createPart(
		cathedralModel,
		"NaveFloor",
		Vector3.new(26, 1.2, 58),
		toWorld(0, 3.6, -8),
		Enum.Material.Slate,
		palettes.StoneAncient
	)

	-- Left wall (South, overlooking the lake)
	createPart(
		cathedralModel,
		"NaveWallSouth",
		Vector3.new(2.4, 28, 58),
		toWorld(-13.2, 17.0, -8),
		Enum.Material.Cobblestone,
		palettes.StoneWeathered
	)

	-- Right wall (North, facing highland ridge)
	createPart(
		cathedralModel,
		"NaveWallNorth",
		Vector3.new(2.4, 28, 58),
		toWorld(13.2, 17.0, -8),
		Enum.Material.Cobblestone,
		palettes.StoneWeathered
	)

	-- Rear Apse Wall (East)
	createPart(
		cathedralModel,
		"NaveApseWall",
		Vector3.new(28.8, 30, 2.4),
		toWorld(0, 18.0, -37.2),
		Enum.Material.Cobblestone,
		palettes.StoneAncient
	)

	-- Nave Gable Roof Ridge Beam
	createPart(
		cathedralModel,
		"RoofRidge",
		Vector3.new(2.0, 2.0, 60),
		toWorld(0, 43.5, -8),
		Enum.Material.Slate,
		palettes.StoneDark
	)

	-- High Gothic pitched roof slopes (South and North pitched eaves)
	createPart(
		cathedralModel,
		"RoofSlopeSouth",
		Vector3.new(17.5, 1.4, 60),
		toWorld(-6.8, 37.0, -8, 0, 0, math.rad(-42)),
		Enum.Material.Slate,
		palettes.StoneWeathered
	)
	createPart(
		cathedralModel,
		"RoofSlopeNorth",
		Vector3.new(17.5, 1.4, 60),
		toWorld(6.8, 37.0, -8, 0, 0, math.rad(42)),
		Enum.Material.Slate,
		palettes.StoneWeathered
	)

	-- Triangular Gable Pediment above the West entrance
	createPart(
		cathedralModel,
		"WestGableTympanum",
		Vector3.new(24, 12, 1.8),
		toWorld(0, 36.5, 21.0),
		Enum.Material.Cobblestone,
		palettes.StoneAncient
	)

	----------------------------------------------------------------------------
	-- C. SIDE BUTTRESSES (Flying & Pier Buttresses along South & North Nave)
	----------------------------------------------------------------------------
	local buttressZ = { -30, -16, -2, 12 }
	for bIdx, zPos in ipairs(buttressZ) do
		for _, side in ipairs({ -1, 1 }) do
			local sideName = if side == -1 then "S" else "N"
			local bx = side * 15.6

			-- Foundation pier
			createPart(
				cathedralModel,
				string.format("ButtressBase_%s_%d", sideName, bIdx),
				Vector3.new(3.8, 9.0, 3.8),
				toWorld(bx, 7.5, zPos),
				Enum.Material.Cobblestone,
				palettes.StoneAncient
			)
			-- Weathered sloped step
			createWedge(
				cathedralModel,
				string.format("ButtressSlope_%s_%d", sideName, bIdx),
				Vector3.new(3.8, 3.2, 3.8),
				toWorld(bx, 13.6, zPos, 0, if side == -1 then -math.pi / 2 else math.pi / 2, 0),
				Enum.Material.Slate,
				palettes.StoneWeathered
			)
			-- Upper pier shaft
			createPart(
				cathedralModel,
				string.format("ButtressShaft_%s_%d", sideName, bIdx),
				Vector3.new(2.8, 16.0, 2.8),
				toWorld(bx - side * 0.5, 23.0, zPos),
				Enum.Material.Cobblestone,
				palettes.StoneAncient
			)
			-- Pinnacle finial
			createPart(
				cathedralModel,
				string.format("ButtressPinnacle_%s_%d", sideName, bIdx),
				Vector3.new(1.8, 4.5, 1.8),
				toWorld(bx - side * 0.5, 33.2, zPos),
				Enum.Material.Slate,
				palettes.StoneWeathered
			)
		end
	end

	----------------------------------------------------------------------------
	-- D. TWIN GOTHIC SPIRES (Westwork Towers Framing Front Portal)
	----------------------------------------------------------------------------
	local towerX = { -12.5, 12.5 }
	for tIdx, tx in ipairs(towerX) do
		local tName = if tIdx == 1 then "TowerLeft" else "TowerRight"
		local tz = 27.5

		-- Square tower base
		createPart(
			cathedralModel,
			tName .. "_Base",
			Vector3.new(11.0, 28.0, 11.0),
			toWorld(tx, 17.0, tz),
			Enum.Material.Cobblestone,
			palettes.StoneAncient
		)

		-- Decorative cornice belt
		createPart(
			cathedralModel,
			tName .. "_Cornice",
			Vector3.new(12.4, 2.0, 12.4),
			toWorld(tx, 31.8, tz),
			Enum.Material.Slate,
			palettes.StoneWeathered
		)

		-- Upper belfry stage with arched window louvers
		createPart(
			cathedralModel,
			tName .. "_Belfry",
			Vector3.new(10.0, 18.0, 10.0),
			toWorld(tx, 41.5, tz),
			Enum.Material.Cobblestone,
			palettes.StoneAncient
		)

		-- Belfry glowing window slits (Neon amber glow within tower)
		local belfryGlow = createPart(
			cathedralModel,
			tName .. "_BelfryGlow",
			Vector3.new(2.6, 6.0, 0.5),
			toWorld(tx, 42.0, tz + 5.1),
			Enum.Material.Neon,
			palettes.WindowAmber or Color3.fromRGB(255, 185, 80),
			false
		)
		belfryGlow.CastShadow = false

		-- Tower battlements & 4 corner pinnacles
		createPart(
			cathedralModel,
			tName .. "_Parapet",
			Vector3.new(10.8, 2.5, 10.8),
			toWorld(tx, 51.5, tz),
			Enum.Material.Slate,
			palettes.StoneWeathered
		)
		local pinOffsets = {
			Vector3.new(-4.2, 0, -4.2),
			Vector3.new(4.2, 0, -4.2),
			Vector3.new(-4.2, 0, 4.2),
			Vector3.new(4.2, 0, 4.2),
		}
		for pIdx, po in ipairs(pinOffsets) do
			createPart(
				cathedralModel,
				string.format("%s_Pin_%d", tName, pIdx),
				Vector3.new(1.6, 4.5, 1.6),
				toWorld(tx + po.X, 54.5, tz + po.Z),
				Enum.Material.Slate,
				palettes.StoneDark
			)
		end

		-- Pointed spire: shrinking square stone tiers turned 45 degrees.
		-- (The old tiers were cylinders lying on their side, so they looked
		-- like logs/poles sticking out of the tower top.)
		for k, tier in ipairs({ { 8.6, 5.0 }, { 6.4, 5.0 }, { 4.4, 5.0 }, { 2.6, 5.0 } }) do
			createPart(
				cathedralModel,
				tName .. "_SpireTier" .. k,
				Vector3.new(tier[1], tier[2], tier[1]),
				toWorld(tx, 52.75 + tier[2] * (k - 0.5), tz, 0, math.rad(45), 0),
				Enum.Material.Slate,
				if k % 2 == 0 then palettes.StoneAncient else palettes.StoneWeathered
			)
		end

		-- Needle Spire Finial (reaching Y = 88 studs into the sunset sky!)
		createPart(
			cathedralModel,
			tName .. "_Finial",
			Vector3.new(1.0, 6.0, 1.0),
			toWorld(tx, 75.5, tz),
			Enum.Material.Slate,
			palettes.StoneDark
		)
	end

	----------------------------------------------------------------------------
	-- E. POINTED-ARCH DOORWAY (Grand Gothic Portal)
	----------------------------------------------------------------------------
	-- Portal frame jambs
	createPart(cathedralModel, "PortalJambL", Vector3.new(1.8, 15.0, 1.8), toWorld(-5.8, 10.5, 23.5), Enum.Material.Cobblestone, palettes.StoneAncient)
	createPart(cathedralModel, "PortalJambR", Vector3.new(1.8, 15.0, 1.8), toWorld(5.8, 10.5, 23.5), Enum.Material.Cobblestone, palettes.StoneAncient)
	createPart(cathedralModel, "PortalInnerJambL", Vector3.new(1.4, 13.0, 1.4), toWorld(-4.4, 9.5, 23.0), Enum.Material.Slate, palettes.StoneWeathered)
	createPart(cathedralModel, "PortalInnerJambR", Vector3.new(1.4, 13.0, 1.4), toWorld(4.4, 9.5, 23.0), Enum.Material.Slate, palettes.StoneWeathered)

	-- Pointed arch lintels (slanted stone beams meeting at apex)
	createPart(cathedralModel, "PortalArchL", Vector3.new(5.5, 1.6, 1.6), toWorld(-2.4, 17.5, 23.5, 0, 0, math.rad(34)), Enum.Material.Slate, palettes.StoneAncient)
	createPart(cathedralModel, "PortalArchR", Vector3.new(5.5, 1.6, 1.6), toWorld(2.4, 17.5, 23.5, 0, 0, math.rad(-34)), Enum.Material.Slate, palettes.StoneAncient)
	createPart(cathedralModel, "PortalKeystone", Vector3.new(2.4, 2.4, 2.0), toWorld(0, 19.5, 23.5), Enum.Material.Cobblestone, palettes.StoneWeathered)

	-- Carved stone tympanum relief above door
	createPart(cathedralModel, "PortalTympanum", Vector3.new(7.5, 3.2, 0.8), toWorld(0, 16.0, 22.8), Enum.Material.Slate, palettes.StoneWeathered)

	-- Heavy ancient timber portal doors, swung wide open inward on their
	-- hinges so players can walk into the nave (they used to block the portal).
	for _, side in ipairs({ -1, 1 }) do
		createPart(
			cathedralModel,
			if side < 0 then "TimberDoorLeft" else "TimberDoorRight",
			Vector3.new(0.8, 11.5, 4.2),
			toWorld(side * 4.0, 8.8, 20.3),
			Enum.Material.WoodPlanks,
			palettes.WoodBeamDark
		)
	end
	-- Facade wall closing the gaps between portal jambs and the towers
	for _, side in ipairs({ -1, 1 }) do
		createPart(cathedralModel, "PortalFacade_" .. side, Vector3.new(1.4, 15.0, 1.6), toWorld(side * 6.9, 10.5, 23.3), Enum.Material.Cobblestone, palettes.StoneAncient)
	end
	createPart(cathedralModel, "PortalLintelWall", Vector3.new(14.0, 7.0, 1.6), toWorld(0, 21.5, 23.3), Enum.Material.Cobblestone, palettes.StoneAncient)

	----------------------------------------------------------------------------
	-- F. ROUND ROSE WINDOW (Glowing Warm Neon Glass in Sunset)
	----------------------------------------------------------------------------
	local roseY = 27.5
	local roseZ = 23.4

	-- Outer stone tracery ring disc
	createCylinder(
		cathedralModel,
		"RoseWindowStoneRim",
		1.6,
		13.4,
		toWorld(0, roseY, roseZ),
		Enum.Material.Cobblestone,
		palettes.StoneAncient
	)

	-- Inner glowing stained glass rose disc
	local roseGlass = createCylinder(
		cathedralModel,
		"RoseWindowGlass",
		0.6,
		10.4,
		toWorld(0, roseY, roseZ + 0.2),
		Enum.Material.Neon,
		palettes.RoseWindowGlass or Color3.fromRGB(255, 195, 95),
		false
	)
	roseGlass.CastShadow = false

	-- Radial stone tracery mullions (8-spoke Gothic rose pattern)
	for spoke = 1, 4 do
		local rotAngle = (spoke - 1) * (math.pi / 4)
		local spokeBar = createPart(
			cathedralModel,
			"RoseSpoke_" .. spoke,
			Vector3.new(0.6, 9.8, 0.8),
			toWorld(0, roseY, roseZ + 0.35, 0, 0, rotAngle),
			Enum.Material.Slate,
			palettes.StoneWeathered,
			false
		)
		spokeBar.CastShadow = false
	end

	-- Center rosette quatrefoil boss
	createCylinder(
		cathedralModel,
		"RoseCenterBoss",
		1.0,
		2.8,
		toWorld(0, roseY, roseZ + 0.4),
		Enum.Material.Cobblestone,
		palettes.StoneAncient,
		false
	)

	-- Radiant PointLight casting warm sunset amber light from rose window
	local roseLight = Instance.new("PointLight")
	roseLight.Name = "RoseWindowLight"
	roseLight.Color = palettes.RoseWindowGlass or Color3.fromRGB(255, 195, 95)
	roseLight.Brightness = 3.2
	roseLight.Range = 28
	roseLight.Shadows = true
	roseLight.Parent = roseGlass

	----------------------------------------------------------------------------
	-- G. WARM GLOWING GOTHIC LANCET WINDOWS (Along Nave Walls & High Altar)
	----------------------------------------------------------------------------
	local windowZ = { -23, -9, 5 }
	for wIdx, wz in ipairs(windowZ) do
		for _, side in ipairs({ -1, 1 }) do
			local sideName = if side == -1 then "S" else "N"
			local wx = side * 13.2

			-- Stone window arch trim
			createPart(
				cathedralModel,
				string.format("LancetTrim_%s_%d", sideName, wIdx),
				Vector3.new(1.0, 11.0, 3.8),
				toWorld(wx, 18.0, wz),
				Enum.Material.Slate,
				palettes.StoneAncient
			)

			-- Glowing amber stained glass panel
			local winGlass = createPart(
				cathedralModel,
				string.format("LancetGlass_%s_%d", sideName, wIdx),
				Vector3.new(0.5, 9.4, 2.6),
				toWorld(wx, 18.0, wz),
				Enum.Material.Neon,
				palettes.WindowAmber or Color3.fromRGB(255, 185, 80),
				false
			)
			winGlass.CastShadow = false

			-- Soft ambient glow from side windows
			if wIdx == 2 then
				local wLight = Instance.new("PointLight")
				wLight.Color = palettes.WindowAmber or Color3.fromRGB(255, 185, 80)
				wLight.Brightness = 2.0
				wLight.Range = 16
				wLight.Shadows = false
				wLight.Parent = winGlass
			end
		end
	end

	-- Interior: aisle carpet, wooden pews facing the altar, hanging lanterns
	createPart(cathedralModel, "AisleCarpet", Vector3.new(4.0, 0.1, 34), toWorld(0, 4.25, 3), Enum.Material.Fabric, Color3.fromRGB(128, 38, 42), false)
	for row = 0, 4 do
		local lz = 14 - row * 5.5
		for _, side in ipairs({ -1, 1 }) do
			local px = side * 7.2
			createPart(cathedralModel, string.format("PewBack_%d_%d", row, side), Vector3.new(8.0, 2.2, 0.35), toWorld(px, 6.3, lz + 0.95), Enum.Material.WoodPlanks, palettes.WoodDark)
			for _, lx in ipairs({ -3.6, 3.6 }) do
				createPart(cathedralModel, string.format("PewLeg_%d_%d_%d", row, side, lx), Vector3.new(0.4, 1.6, 1.6), toWorld(px + lx, 5.0, lz), Enum.Material.Wood, palettes.WoodDark)
			end
			local pew = Instance.new("Seat")
			pew.Name = string.format("Pew_%d_%d", row, side)
			pew.Size = Vector3.new(8.0, 0.4, 1.8)
			pew.CFrame = toWorld(px, 5.95, lz)
			pew.Material = Enum.Material.WoodPlanks
			pew.Color = palettes.WoodPlank
			pew.Anchored = true
			pew.Parent = cathedralModel
		end
	end
	for i, lz in ipairs({ 8, -10, -26 }) do
		createPart(cathedralModel, "ChandelierChain_" .. i, Vector3.new(0.2, 12, 0.2), toWorld(0, 30, lz), Enum.Material.Metal, palettes.StoneDark, false)
		local glow = createPart(cathedralModel, "Chandelier_" .. i, Vector3.new(3.0, 1.2, 3.0), toWorld(0, 23.5, lz), Enum.Material.Neon, palettes.GlowLantern, false)
		glow.CastShadow = false
		local l = Instance.new("PointLight")
		l.Color = palettes.GlowLantern
		l.Brightness = 2.2
		l.Range = 24
		l.Parent = glow
	end

	-- Raised sanctuary for the priest: a wide platform across the whole apse
	-- with a step, so there is room to stand behind and around the altar.
	createPart(cathedralModel, "SanctuaryPlatform", Vector3.new(24.0, 1.4, 14.0), toWorld(0, 4.9, -29.0), Enum.Material.Slate, palettes.StoneAncient)
	createPart(cathedralModel, "SanctuaryStep", Vector3.new(24.0, 0.7, 2.0), toWorld(0, 4.55, -21.0), Enum.Material.Slate, palettes.StoneWeathered)
	createPart(cathedralModel, "Lectern", Vector3.new(1.6, 3.4, 1.2), toWorld(-6.5, 7.3, -23.5), Enum.Material.WoodPlanks, palettes.WoodDark)
	createPart(cathedralModel, "LecternTop", Vector3.new(2.2, 0.3, 1.6), toWorld(-6.5, 9.1, -23.6, math.rad(-20), 0, 0), Enum.Material.WoodPlanks, palettes.WoodWarm)

	-- High Altar East Window (Apse)
	local altarGlass = createPart(
		cathedralModel,
		"AltarEastWindow",
		Vector3.new(4.2, 12.0, 0.6),
		toWorld(0, 19.0, -37.0),
		Enum.Material.Neon,
		palettes.WindowAmber or Color3.fromRGB(255, 185, 80),
		false
	)
	altarGlass.CastShadow = false

	-- High Stone Altar Table inside Apse
	createPart(
		cathedralModel,
		"HighAltar",
		Vector3.new(8.0, 3.2, 3.2),
		toWorld(0, 7.2, -32.0),
		Enum.Material.Slate,
		palettes.StoneAncient
	)
	-- Ethereal cyan relic flame on cathedral altar
	local altarRelic = createPart(
		cathedralModel,
		"AltarRelicGlow",
		Vector3.new(0.8, 1.2, 0.8),
		toWorld(0, 9.4, -32.0),
		Enum.Material.Neon,
		palettes.GlowRuneCyan,
		false
	)
	altarRelic.CastShadow = false
	local aLight = Instance.new("PointLight")
	aLight.Color = palettes.GlowRuneCyan
	aLight.Brightness = 2.2
	aLight.Range = 14
	aLight.Parent = altarRelic

	----------------------------------------------------------------------------
	-- H. ANCIENT OVERGROWN DETAILS (Ivy Clumps & Lookout Corbels)
	----------------------------------------------------------------------------
	local ivyPositions = {
		Vector3.new(-15.8, 7.5, 12),
		Vector3.new(-15.8, 9.5, -2),
		Vector3.new(-12.8, 12.0, 26.5),
		Vector3.new(12.8, 8.5, 26.5),
		Vector3.new(-5.0, 5.0, 24.0),
	}
	for iIdx, ip in ipairs(ivyPositions) do
		local ivy = createPart(
			cathedralModel,
			"CathedralIvy_" .. iIdx,
			Vector3.new(2.8, 4.5, 1.4),
			toWorld(ip.X, ip.Y, ip.Z),
			Enum.Material.LeafyGrass,
			palettes.GrassLush,
			false
		)
		ivy.CanQuery = false
		ivy.CastShadow = false
	end

	-- Fallen ancient column fragment lying ON the plinth near the lake-side rim
	-- (it used to be half inside the plinth slab)
	createCylinder(
		cathedralModel,
		"FallenCathedralCol",
		7.0,
		2.4,
		toWorld(-18.5, plinthTop + 1.15, -18, 0, math.rad(35), 0),
		Enum.Material.Slate,
		palettes.StoneAncient
	)
	-- (The front benches are built in buildLandmarkSeating, on the plinth top:
	-- the old one was sunk ~3 studs into the plinth and blocked the portal.)
end

--------------------------------------------------------------------------------
-- 11. REVISION 11: DECORATIVE PROPS (build v79)
--     Farmstead around the windmill, rest stop at the highland vista, sunset
--     lounge on the beach, pavilion garden seats, ruins courtyard and the
--     cathedral overlook.
--
--     The voxel terrain surface sits ~2 studs above TerrainBuilder.getHeight,
--     so props are grounded with a short downward raycast instead of the
--     analytic height; that keeps them from sinking into the ground. Legs and
--     posts are sunk below the sampled surface so nothing floats on a slope.
--------------------------------------------------------------------------------
local decorRayParams = RaycastParams.new()
decorRayParams.RespectCanCollide = true
decorRayParams.IgnoreWater = true

local function rayGroundY(x: number, z: number, config: any): number
	local analytic = TerrainBuilder.getHeight(x, z, config)
	local hit = workspace:Raycast(Vector3.new(x, analytic + 9, z), Vector3.new(0, -40, 0), decorRayParams)
	if hit then
		return hit.Position.Y
	end
	return analytic + 2.0
end

-- Mean ground under a rectangular footprint (centre + four corners). Solid
-- bases are seated just below this line so the downhill side never floats:
-- sinking a little into the slope is hidden by the terrain, hovering is not.
local function footGroundY(x: number, z: number, halfX: number, halfZ: number, config: any): number
	local total = rayGroundY(x, z, config)
	for _, off in ipairs({
		Vector2.new(-halfX, -halfZ),
		Vector2.new(halfX, -halfZ),
		Vector2.new(-halfX, halfZ),
		Vector2.new(halfX, halfZ),
	}) do
		total += rayGroundY(x + off.X, z + off.Y, config)
	end
	return total / 5
end

local function newPropModel(folder: Instance, name: string): Model
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = folder
	return model
end

local function makeSeat(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material,
	seatingType: string
): Seat
	local seat = Instance.new("Seat")
	seat.Name = name
	seat.Size = size
	seat.CFrame = cf
	seat.Color = color
	seat.Material = material
	seat.Anchored = true
	seat.CanCollide = true
	seat.CanTouch = true
	seat.TopSurface = Enum.SurfaceType.Smooth
	seat.BottomSurface = Enum.SurfaceType.Smooth
	seat.Parent = parent
	seat:SetAttribute("SeatingType", seatingType)
	return seat
end

local function addWarmLight(part: Instance, color: Color3, brightness: number, range: number)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Brightness = brightness
	light.Range = range
	light.Shadows = false
	light.Parent = part
end

-- Rustic park bench. The seat itself is a Seat part so players can sit on it.
-- Each leg is grounded where it actually stands and the seat stays level, the
-- way a real bench is levelled on a slope.
local function buildDecorBench(
	folder: Instance,
	name: string,
	x: number,
	z: number,
	yaw: number,
	config: any,
	width: number?,
	groundBase: number?
): Model
	local palettes = config.PALETTES
	local benchWidth = width or 6.2
	local model = newPropModel(folder, name)
	local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, yaw, 0)

	local armOffset = benchWidth * 0.5 - 0.5
	local legData = {
		{ Offset = Vector3.new(-armOffset, 0, -0.72), Tall = false },
		{ Offset = Vector3.new(armOffset, 0, -0.72), Tall = false },
		{ Offset = Vector3.new(-armOffset, 0, 0.85), Tall = true },
		{ Offset = Vector3.new(armOffset, 0, 0.85), Tall = true },
	}
	local grounds = {}
	local maxGround = -math.huge
	for i, leg in ipairs(legData) do
		local p = cf:PointToWorldSpace(leg.Offset)
		local gy = groundBase or rayGroundY(p.X, p.Z, config)
		grounds[i] = gy
		maxGround = math.max(maxGround, gy)
	end
	local seatY = maxGround + 1.9

	makeSeat(model, name .. "_Seat", Vector3.new(benchWidth, 0.38, 2.0), cf * CFrame.new(0, seatY, 0), palettes.WoodPlank, Enum.Material.WoodPlanks, "Bench")

	for i, leg in ipairs(legData) do
		local p = cf:PointToWorldSpace(leg.Offset)
		local top = if leg.Tall then seatY + 1.42 else seatY - 0.19
		local bottom = grounds[i] - 0.45
		local height = top - bottom
		createPart(
			model,
			name .. "_Leg" .. i,
			Vector3.new(0.46, height, 0.46),
			CFrame.new(p.X, bottom + height * 0.5, p.Z) * CFrame.Angles(0, yaw, 0),
			Enum.Material.Wood,
			palettes.WoodDark
		)
	end
	createPart(model, name .. "_BackA", Vector3.new(benchWidth, 0.52, 0.26), cf * CFrame.new(0, seatY + 0.85, 0.86) * CFrame.Angles(math.rad(-7), 0, 0), Enum.Material.WoodPlanks, palettes.WoodWarm)
	createPart(model, name .. "_BackB", Vector3.new(benchWidth, 0.44, 0.26), cf * CFrame.new(0, seatY + 1.38, 0.94) * CFrame.Angles(math.rad(-7), 0, 0), Enum.Material.WoodPlanks, palettes.WoodPlank)
	return model
end

local function buildLanternPost(
	folder: Instance,
	name: string,
	x: number,
	z: number,
	yaw: number,
	config: any,
	withLight: boolean
)
	local palettes = config.PALETTES
	local model = newPropModel(folder, name)
	local g = footGroundY(x, z, 0.5, 0.5, config)
	local cf = CFrame.new(x, g, z) * CFrame.Angles(0, yaw, 0)

	createPart(model, name .. "_Post", Vector3.new(0.4, 6.4, 0.4), cf * CFrame.new(0, 2.25, 0), Enum.Material.Wood, palettes.WoodDark)
	createPart(model, name .. "_Arm", Vector3.new(1.6, 0.22, 0.22), cf * CFrame.new(0.62, 5.42, 0), Enum.Material.Wood, palettes.WoodBeamDark)
	createPart(model, name .. "_Hook", Vector3.new(0.14, 0.42, 0.14), cf * CFrame.new(1.24, 5.16, 0), Enum.Material.Metal, palettes.StoneDark, false)
	local lantern = createPart(model, name .. "_Glass", Vector3.new(0.8, 1.0, 0.8), cf * CFrame.new(1.24, 4.55, 0), Enum.Material.Neon, palettes.GlowLantern, false)
	createPart(model, name .. "_Cap", Vector3.new(1.0, 0.16, 1.0), cf * CFrame.new(1.24, 5.1, 0), Enum.Material.Metal, palettes.StoneDark, false)
	createPart(model, name .. "_Base", Vector3.new(0.9, 0.14, 0.9), cf * CFrame.new(1.24, 4.02, 0), Enum.Material.Metal, palettes.StoneDark, false)
	if withLight then
		addWarmLight(lantern, palettes.GlowLantern, 1.4, 15)
	end
	return model
end

local function buildWell(folder: Instance, name: string, x: number, z: number, config: any)
	local palettes = config.PALETTES
	local model = newPropModel(folder, name)

	local ringSum = 0
	local ringMin = math.huge
	for i = 0, 9 do
		local angle = (i / 10) * math.pi * 2
		local sx, sz = x + math.cos(angle) * 1.95, z + math.sin(angle) * 1.95
		local gy = rayGroundY(sx, sz, config)
		ringSum += gy
		ringMin = math.min(ringMin, gy)
		createPart(
			model,
			name .. "_Stone" .. i,
			Vector3.new(1.35, 1.7, 1.0),
			CFrame.new(sx, gy + 0.55, sz) * CFrame.Angles(0, -angle, 0),
			Enum.Material.Cobblestone,
			palettes.StoneWeathered
		)
	end
	local ringGround = ringSum / 10

	local water = createCylinder(
		model,
		name .. "_Water",
		0.14,
		3.5,
		CFrame.new(x, ringMin + 1.15, z) * CFrame.Angles(0, 0, math.rad(90)),
		Enum.Material.Glass,
		palettes.WaterDeep,
		false
	)
	water.Transparency = 0.2

	local topY = ringGround + 5.6
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			local px, pz = x + sx * 2.0, z + sz * 1.05
			local pgy = rayGroundY(px, pz, config)
			local height = topY - (pgy - 0.8)
			createPart(model, name .. "_Post" .. sx .. "_" .. sz, Vector3.new(0.38, height, 0.38), CFrame.new(px, (pgy - 0.8) + height * 0.5, pz), Enum.Material.Wood, palettes.WoodDark)
		end
	end
	createPart(model, name .. "_BeamF", Vector3.new(4.9, 0.36, 0.36), CFrame.new(x, topY - 0.6, z - 1.05), Enum.Material.Wood, palettes.WoodBeamDark)
	createPart(model, name .. "_BeamB", Vector3.new(4.9, 0.36, 0.36), CFrame.new(x, topY - 0.6, z + 1.05), Enum.Material.Wood, palettes.WoodBeamDark)
	createPart(model, name .. "_RoofL", Vector3.new(5.6, 0.28, 2.0), CFrame.new(x, topY + 0.16, z - 0.7) * CFrame.Angles(math.rad(-33), 0, 0), Enum.Material.WoodPlanks, palettes.RoofTerracotta)
	createPart(model, name .. "_RoofR", Vector3.new(5.6, 0.28, 2.0), CFrame.new(x, topY + 0.16, z + 0.7) * CFrame.Angles(math.rad(33), 0, 0), Enum.Material.WoodPlanks, palettes.RoofTerracotta)
	createPart(model, name .. "_Ridge", Vector3.new(5.7, 0.22, 0.4), CFrame.new(x, topY + 0.65, z), Enum.Material.Wood, palettes.RoofTerracottaLight)

	createPart(model, name .. "_Crank", Vector3.new(4.2, 0.24, 0.24), CFrame.new(x, ringGround + 4.2, z), Enum.Material.Wood, palettes.WoodBeamDark)
	createPart(model, name .. "_Rope", Vector3.new(0.1, 1.7, 0.1), CFrame.new(x, ringGround + 3.3, z), Enum.Material.Fabric, palettes.WoodDark, false)
	local bucket = createCylinder(model, name .. "_Bucket", 0.62, 0.9, CFrame.new(x, ringGround + 2.2, z), Enum.Material.WoodPlanks, palettes.WoodWarm)
	bucket.CanCollide = false
end

local function buildPicnicTable(folder: Instance, name: string, x: number, z: number, yaw: number, config: any)
	local palettes = config.PALETTES
	local model = newPropModel(folder, name)
	local g = footGroundY(x, z, 3.3, 2.4, config)
	local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, yaw, 0)
	local topY = g + 2.58

	createPart(model, name .. "_Top", Vector3.new(6.6, 0.34, 2.9), cf * CFrame.new(0, topY, 0), Enum.Material.WoodPlanks, palettes.WoodWarm)
	for i, row in ipairs({ -1, 1 }) do
		createPart(model, name .. "_Frame" .. i, Vector3.new(6.9, 0.22, 0.3), cf * CFrame.new(0, topY - 0.24, row * 1.28), Enum.Material.Wood, palettes.WoodBeamDark)
		-- Both rows face the table (the -Z row used to face away from it)
		local faceTable = if row < 0 then CFrame.Angles(0, math.pi, 0) else CFrame.new()
		makeSeat(model, name .. "_Seat" .. i, Vector3.new(6.4, 0.32, 1.0), cf * CFrame.new(0, g + 1.42, row * 1.95) * faceTable, palettes.WoodPlank, Enum.Material.WoodPlanks, "Bench")
		createPart(model, name .. "_SeatRail" .. i, Vector3.new(6.6, 0.2, 0.28), cf * CFrame.new(0, g + 1.18, row * 2.42), Enum.Material.Wood, palettes.WoodBeamDark, false)
	end
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			local p = cf:PointToWorldSpace(Vector3.new(sx * 2.6, 0, sz * 1.3))
			local pgy = rayGroundY(p.X, p.Z, config) - 0.4
			local top = topY - 0.2
			local height = top - pgy
			createPart(model, name .. "_Trestle" .. sx .. "_" .. sz, Vector3.new(0.42, height, 0.42), CFrame.new(p.X, pgy + height * 0.5, p.Z) * CFrame.Angles(0, yaw, 0), Enum.Material.Wood, palettes.WoodDark)
		end
		createPart(model, name .. "_TrestleBar" .. sx, Vector3.new(0.3, 0.24, 2.9), cf * CFrame.new(sx * 2.6, g + 1.1, 0), Enum.Material.Wood, palettes.WoodBeamDark, false)
	end

	-- Picnic dressing: a wicker basket, two plates and a clay jug.
	createPart(model, name .. "_Basket", Vector3.new(1.2, 0.7, 0.9), cf * CFrame.new(-1.6, topY + 0.52, 0.2), Enum.Material.Fabric, palettes.HayGoldDark)
	createPart(model, name .. "_BasketLid", Vector3.new(1.26, 0.16, 0.96), cf * CFrame.new(-1.6, topY + 0.93, 0.2), Enum.Material.Fabric, palettes.HayGold, false)
	for i, px in ipairs({ 0.4, 1.5 }) do
		createCylinder(model, name .. "_Plate" .. i, 0.08, 0.85, cf * CFrame.new(px, topY + 0.2, 0.5) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.SmoothPlastic, palettes.CanvasSail, false)
	end
	createCylinder(model, name .. "_Jug", 0.7, 0.5, cf * CFrame.new(2.2, topY + 0.5, -0.7) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.SmoothPlastic, palettes.TerracottaPot, false)
end

local function buildCampfire(folder: Instance, name: string, x: number, z: number, config: any)
	local palettes = config.PALETTES
	local model = newPropModel(folder, name)
	local g = rayGroundY(x, z, config)

	for i = 0, 8 do
		local angle = (i / 9) * math.pi * 2 + 0.2
		local sx, sz = x + math.cos(angle) * 1.62, z + math.sin(angle) * 1.62
		local sgy = rayGroundY(sx, sz, config)
		createPart(
			model,
			name .. "_Hearth" .. i,
			Vector3.new(0.9, 0.68, 0.66),
			CFrame.new(sx, sgy + 0.24, sz) * CFrame.Angles(0.08, -angle, 0.12),
			Enum.Material.Cobblestone,
			if i % 2 == 0 then palettes.StoneWeathered else palettes.StoneDark
		)
	end
	createPart(model, name .. "_Ash", Vector3.new(3.2, 0.16, 3.2), CFrame.new(x, g + 0.04, z), Enum.Material.Sand, palettes.StoneDark, false)
	for i = 0, 3 do
		local angle = i * 1.57 + 0.45
		createCylinder(
			model,
			name .. "_Log" .. i,
			2.2,
			0.34,
			CFrame.new(x + math.cos(angle) * 0.45, g + 0.62, z + math.sin(angle) * 0.45) * CFrame.Angles(math.rad(32), -angle, 0),
			Enum.Material.Wood,
			palettes.WoodTrunk
		)
	end
	local ember = createPart(model, name .. "_Ember", Vector3.new(1.5, 0.1, 1.5), CFrame.new(x, g + 0.2, z), Enum.Material.Neon, palettes.GlowEmber, false)
	local flameCore = createPart(model, name .. "_FlameCore", Vector3.new(0.72, 1.5, 0.56), CFrame.new(x, g + 1.0, z) * CFrame.Angles(0, 0.5, 0.06), Enum.Material.Neon, Color3.fromRGB(255, 168, 70), false)
	flameCore.Transparency = 0.25
	local flameTip = createPart(model, name .. "_FlameTip", Vector3.new(0.34, 1.15, 0.3), CFrame.new(x + 0.1, g + 1.72, z) * CFrame.Angles(0.12, 1.1, -0.08), Enum.Material.Neon, Color3.fromRGB(255, 220, 130), false)
	flameTip.Transparency = 0.35
	addWarmLight(ember, Color3.fromRGB(255, 158, 78), 2.0, 18)

	local attachment = Instance.new("Attachment")
	attachment.Parent = ember
	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(Color3.fromRGB(255, 198, 96), Color3.fromRGB(255, 108, 40))
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.4),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.42),
		NumberSequenceKeypoint.new(1, 0.05),
	})
	emitter.Lifetime = NumberRange.new(0.6, 1.15)
	emitter.Rate = 20
	emitter.Speed = NumberRange.new(1.4, 2.6)
	emitter.SpreadAngle = Vector2.new(16, 16)
	emitter.Acceleration = Vector3.new(0, 6, 0)
	emitter.LightEmission = 1
	emitter.LightInfluence = 0
	emitter.Parent = ember
end

local function buildHayBale(folder: Instance, name: string, x: number, z: number, yaw: number, config: any, lift: number?)
	local palettes = config.PALETTES
	local model = newPropModel(folder, name)
	local g = footGroundY(x, z, 1.2, 1.2, config) + (lift or 0)
	local cf = CFrame.new(x, g, z) * CFrame.Angles(0, yaw, 0)

	createPart(model, name .. "_Bale", Vector3.new(2.9, 1.55, 1.8), cf * CFrame.new(0, 0.72, 0), Enum.Material.Fabric, palettes.HayGold)
	for _, sx in ipairs({ -0.75, 0.75 }) do
		createPart(model, name .. "_Twine" .. sx, Vector3.new(0.14, 1.62, 1.86), cf * CFrame.new(sx, 0.72, 0), Enum.Material.Fabric, palettes.HayGoldDark, false)
	end
end

local function buildBarrel(folder: Instance, name: string, x: number, z: number, config: any)
	local palettes = config.PALETTES
	local model = newPropModel(folder, name)
	local g = footGroundY(x, z, 0.85, 0.85, config)

	createCylinder(model, name .. "_Body", 1.85, 1.72, CFrame.new(x, g + 0.72, z) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.WoodPlanks, palettes.WoodWarm)
	for i, hy in ipairs({ 0.22, 1.22 }) do
		createCylinder(model, name .. "_Hoop" .. i, 0.16, 1.78, CFrame.new(x, g + hy, z) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Metal, palettes.StoneDark, false)
	end
	createCylinder(model, name .. "_Lid", 0.1, 1.6, CFrame.new(x, g + 1.68, z) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.WoodPlanks, palettes.WoodDark, false)
end

local function buildCrate(folder: Instance, name: string, x: number, z: number, yaw: number, config: any)
	local palettes = config.PALETTES
	local model = newPropModel(folder, name)
	local g = footGroundY(x, z, 1.35, 1.35, config)
	local cf = CFrame.new(x, g, z) * CFrame.Angles(0, yaw, 0)

	createPart(model, name .. "_Box", Vector3.new(2.0, 2.0, 2.0), cf * CFrame.new(0, 0.92, 0), Enum.Material.WoodPlanks, palettes.WoodPlank)
	for _, sx in ipairs({ -0.94, 0.94 }) do
		createPart(model, name .. "_Slat" .. sx, Vector3.new(0.18, 2.06, 0.1), cf * CFrame.new(sx, 0.92, 1.01), Enum.Material.Wood, palettes.WoodBeamDark, false)
	end
	createPart(model, name .. "_BraceA", Vector3.new(2.5, 0.16, 0.08), cf * CFrame.new(0, 0.92, 1.02) * CFrame.Angles(0, 0, math.rad(40)), Enum.Material.Wood, palettes.WoodBeamDark, false)
	createPart(model, name .. "_BraceB", Vector3.new(2.5, 0.16, 0.08), cf * CFrame.new(0, 0.92, 1.02) * CFrame.Angles(0, 0, math.rad(-40)), Enum.Material.Wood, palettes.WoodBeamDark, false)
	createPart(model, name .. "_Lid", Vector3.new(2.06, 0.14, 2.06), cf * CFrame.new(0, 1.98, 0), Enum.Material.WoodPlanks, palettes.WoodWarm, false)
end

local function buildScarecrow(folder: Instance, name: string, x: number, z: number, yaw: number, config: any)
	local palettes = config.PALETTES
	local model = newPropModel(folder, name)
	local g = footGroundY(x, z, 0.8, 0.8, config)
	local cf = CFrame.new(x, g, z) * CFrame.Angles(0, yaw, 0)

	createPart(model, name .. "_Post", Vector3.new(0.4, 8.3, 0.4), cf * CFrame.new(0, 2.45, 0), Enum.Material.Wood, palettes.WoodTrunk)
	createPart(model, name .. "_Arms", Vector3.new(4.4, 0.3, 0.3), cf * CFrame.new(0, 5.1, 0) * CFrame.Angles(0, 0, math.rad(3)), Enum.Material.Wood, palettes.WoodDark)
	createPart(model, name .. "_Body", Vector3.new(2.2, 2.4, 0.9), cf * CFrame.new(0, 3.7, 0), Enum.Material.Fabric, palettes.HayGold, false)
	createPart(model, name .. "_Collar", Vector3.new(2.4, 0.3, 1.0), cf * CFrame.new(0, 4.9, 0), Enum.Material.Fabric, palettes.HayGoldDark, false)
	for _, sx in ipairs({ -1, 1 }) do
		createPart(model, name .. "_Sleeve" .. sx, Vector3.new(1.5, 0.5, 0.5), cf * CFrame.new(sx * 1.5, 5.05, 0), Enum.Material.Fabric, palettes.HayGoldDark, false)
	end
	local head = createPart(model, name .. "_Head", Vector3.new(1.0, 1.0, 1.0), cf * CFrame.new(0, 5.9, 0), Enum.Material.Fabric, palettes.HayGold, false)
	head.Shape = Enum.PartType.Ball
	createPart(model, name .. "_HatBrim", Vector3.new(2.2, 0.18, 2.2), cf * CFrame.new(0, 6.4, 0), Enum.Material.Fabric, palettes.HayGoldDark, false)
	createPart(model, name .. "_HatCrown", Vector3.new(1.3, 0.7, 1.3), cf * CFrame.new(0, 6.78, 0), Enum.Material.Fabric, palettes.HayGoldDark, false)
	createPart(model, name .. "_Nose", Vector3.new(0.16, 0.16, 0.5), cf * CFrame.new(0, 5.92, 0.62), Enum.Material.Wood, palettes.WoodDark, false)
end

-- Open timber shelter (gubug): four grounded posts carry a gabled roof; a
-- stone footing levels the uneven ground, and a bench + side table sit inside.
local function buildShelter(folder: Instance, name: string, x: number, z: number, yaw: number, config: any)
	local palettes = config.PALETTES
	local model = newPropModel(folder, name)
	local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, yaw, 0)

	local postOffsets = {
		Vector3.new(-3.4, 0, -2.5),
		Vector3.new(3.4, 0, -2.5),
		Vector3.new(-3.4, 0, 2.5),
		Vector3.new(3.4, 0, 2.5),
	}
	local grounds = {}
	local maxGround = -math.huge
	for i, off in ipairs(postOffsets) do
		local p = cf:PointToWorldSpace(off)
		local gy = rayGroundY(p.X, p.Z, config)
		grounds[i] = gy
		maxGround = math.max(maxGround, gy)
	end
	local padTop = maxGround + 0.14

	local pad = createPart(model, name .. "_Pad", Vector3.new(8.0, 1.8, 6.2), cf * CFrame.new(0, padTop - 0.9, 0), Enum.Material.Cobblestone, palettes.StoneWeathered)
	pad.CanCollide = true

	-- Bench along the back wall (facing out of the shelter) and a side table.
	local benchCenter = cf:PointToWorldSpace(Vector3.new(0, 0, -1.15))
	buildDecorBench(model, name .. "_Bench", benchCenter.X, benchCenter.Z, yaw + math.pi, config, 5.4, padTop)
	local tableCenter = cf:PointToWorldSpace(Vector3.new(2.35, 0, 0.35))
	createPart(model, name .. "_TableTop", Vector3.new(1.5, 0.18, 1.5), CFrame.new(tableCenter.X, padTop + 1.62, tableCenter.Z) * CFrame.Angles(0, yaw, 0), Enum.Material.WoodPlanks, palettes.WoodWarm)
	createPart(model, name .. "_TableLeg", Vector3.new(0.45, 1.7, 0.45), CFrame.new(tableCenter.X, padTop + 0.75, tableCenter.Z) * CFrame.Angles(0, yaw, 0), Enum.Material.Wood, palettes.WoodDark)
	local mug = createCylinder(model, name .. "_Mug", 0.34, 0.38, CFrame.new(tableCenter.X, padTop + 1.86, tableCenter.Z) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.SmoothPlastic, palettes.TerracottaPot, false)
	mug.CanCollide = false

	local topY = padTop + 6.0
	for i, off in ipairs(postOffsets) do
		local p = cf:PointToWorldSpace(off)
		local bottom = grounds[i] - 1.1
		local height = topY - bottom
		createPart(model, name .. "_Post" .. i, Vector3.new(0.62, height, 0.62), CFrame.new(p.X, bottom + height * 0.5, p.Z) * CFrame.Angles(0, yaw, 0), Enum.Material.Wood, palettes.WoodDark)
	end
	for _, sz in ipairs({ -1, 1 }) do
		createPart(model, name .. "_Beam" .. sz, Vector3.new(7.9, 0.44, 0.42), cf * CFrame.new(0, topY + 0.25, sz * 2.5), Enum.Material.Wood, palettes.WoodBeamDark)
	end
	createPart(model, name .. "_Ridge", Vector3.new(8.6, 0.4, 0.42), cf * CFrame.new(0, topY + 1.95, 0), Enum.Material.Wood, palettes.WoodBeamDark)
	createPart(model, name .. "_RoofL", Vector3.new(9.2, 0.3, 3.7), cf * CFrame.new(0, topY + 1.15, -1.62) * CFrame.Angles(math.rad(-30), 0, 0), Enum.Material.WoodPlanks, palettes.RoofTerracotta)
	createPart(model, name .. "_RoofR", Vector3.new(9.2, 0.3, 3.7), cf * CFrame.new(0, topY + 1.15, 1.62) * CFrame.Angles(math.rad(30), 0, 0), Enum.Material.WoodPlanks, palettes.RoofTerracotta)

	-- Back wall of vertical planks (open on the other three sides).
	for i = -2, 2 do
		createPart(model, name .. "_Wall" .. i, Vector3.new(1.18, 4.4, 0.22), cf * CFrame.new(i * 1.24, padTop + 2.4, -2.46), Enum.Material.WoodPlanks, palettes.WoodPlank)
	end

	return model
end

local function buildTreeSwing(folder: Instance, name: string, x: number, z: number, yaw: number, config: any)
	local palettes = config.PALETTES
	local model = newPropModel(folder, name)
	model:SetAttribute("IsSwing", true)

	local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, yaw, 0)
	local left = cf:PointToWorldSpace(Vector3.new(-5.5, 0, 0))
	local right = cf:PointToWorldSpace(Vector3.new(5.5, 0, 0))
	local gl = rayGroundY(left.X, left.Z, config)
	local gr = rayGroundY(right.X, right.Z, config)
	local topY = math.max(gl, gr) + 7.6

	for i, p in ipairs({ left, right }) do
		local gy = if i == 1 then gl else gr
		local bottom = gy - 1.2
		createPart(model, name .. "_Post" .. i, Vector3.new(0.55, topY - bottom, 0.55), CFrame.new(p.X, (topY + bottom) * 0.5, p.Z) * CFrame.Angles(0, yaw, 0), Enum.Material.Wood, palettes.WoodDark)
		local braceBase = cf:PointToWorldSpace(Vector3.new(if i == 1 then -3.6 else 3.6, 0, 1.9))
		local bg = rayGroundY(braceBase.X, braceBase.Z, config)
		local topPoint = Vector3.new(p.X, topY - 1.6, p.Z)
		local basePoint = Vector3.new(braceBase.X, bg, braceBase.Z)
		local braceMid = (topPoint + basePoint) * 0.5
		local delta = topPoint - basePoint
		createPart(model, name .. "_Brace" .. i, Vector3.new(0.42, 0.42, delta.Magnitude), CFrame.lookAt(braceMid, topPoint), Enum.Material.Wood, palettes.WoodBeamDark)
	end

	createPart(model, name .. "_Beam", Vector3.new(11.7, 0.5, 0.5), cf * CFrame.new(0, topY + 0.28, 0), Enum.Material.Wood, palettes.WoodBeamDark)

	local seatY = topY - 4.9
	for _, sx in ipairs({ -1, 1 }) do
		local rope = createPart(model, name .. "_Rope" .. sx, Vector3.new(0.13, topY - seatY - 0.1, 0.13), cf * CFrame.new(sx * 1.85, (topY + seatY) * 0.5, 0), Enum.Material.Fabric, palettes.WoodDark, false)
		rope.CanCollide = false
	end
	local seat = makeSeat(model, "SwingSeat", Vector3.new(4.6, 0.38, 1.6), cf * CFrame.new(0, seatY, 0), palettes.WoodPlank, Enum.Material.WoodPlanks, "Swing")
	seat:SetAttribute("SwingSeat", true)
	return model
end

local function buildBirdhouse(folder: Instance, name: string, x: number, z: number, yaw: number, config: any)
	local palettes = config.PALETTES
	local model = newPropModel(folder, name)
	local g = footGroundY(x, z, 0.4, 0.4, config)
	local cf = CFrame.new(x, g, z) * CFrame.Angles(0, yaw, 0)

	createPart(model, name .. "_Post", Vector3.new(0.34, 5.6, 0.34), cf * CFrame.new(0, 2.1, 0), Enum.Material.Wood, palettes.WoodDark)
	createPart(model, name .. "_House", Vector3.new(1.3, 1.2, 1.1), cf * CFrame.new(0, 5.15, 0), Enum.Material.WoodPlanks, palettes.WoodWarm)
	createPart(model, name .. "_RoofL", Vector3.new(1.7, 0.12, 0.78), cf * CFrame.new(0, 5.95, -0.34) * CFrame.Angles(math.rad(-34), 0, 0), Enum.Material.WoodPlanks, palettes.RoofTerracotta)
	createPart(model, name .. "_RoofR", Vector3.new(1.7, 0.12, 0.78), cf * CFrame.new(0, 5.95, 0.34) * CFrame.Angles(math.rad(34), 0, 0), Enum.Material.WoodPlanks, palettes.RoofTerracotta)
	local hole = createCylinder(model, name .. "_Hole", 0.12, 0.42, cf * CFrame.new(0, 5.3, 0.56) * CFrame.Angles(0, math.rad(90), math.rad(90)), Enum.Material.SmoothPlastic, Color3.fromRGB(38, 28, 22), false)
	hole.CanCollide = false
	createCylinder(model, name .. "_Perch", 0.5, 0.12, cf * CFrame.new(0, 4.9, 0.78) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Wood, palettes.WoodDark, false)
end

local function buildPlanter(folder: Instance, name: string, x: number, z: number, yaw: number, config: any)
	local palettes = config.PALETTES
	local model = newPropModel(folder, name)
	local g = footGroundY(x, z, 1.45, 1.05, config)
	local cf = CFrame.new(x, g, z) * CFrame.Angles(0, yaw, 0)
	local flowerColors = { palettes.FlowerAsterCoral, palettes.FlowerDandelionYellow, palettes.FlowerCeciliaWhite, palettes.FlowerAsterLilac }

	createPart(model, name .. "_Box", Vector3.new(2.9, 2.2, 2.1), cf * CFrame.new(0, 0.25, 0), Enum.Material.Slate, palettes.StoneWeathered)
	createPart(model, name .. "_Rim", Vector3.new(3.1, 0.22, 2.3), cf * CFrame.new(0, 1.42, 0), Enum.Material.Slate, palettes.StoneAncient, false)
	createPart(model, name .. "_Soil", Vector3.new(2.4, 0.3, 1.6), cf * CFrame.new(0, 1.32, 0), Enum.Material.Ground, palettes.SoilDark, false)
	createPart(model, name .. "_Bush", Vector3.new(1.9, 0.95, 1.35), cf * CFrame.new(0, 1.77, 0) * CFrame.Angles(0, 0.4, 0.05), Enum.Material.Grass, palettes.BushLush, false)
	for i = 1, 6 do
		local angle = i * 2.399
		local radius = 0.4 + (i % 3) * 0.38
		createPart(
			model,
			name .. "_Flower" .. i,
			Vector3.new(0.3, 0.3, 0.3),
			cf * CFrame.new(math.cos(angle) * radius, 2.17 + (i % 2) * 0.16, math.sin(angle) * radius * 0.62),
			Enum.Material.SmoothPlastic,
			flowerColors[(i % 4) + 1],
			false
		)
	end
end

local function buildParasol(folder: Instance, name: string, x: number, z: number, yaw: number, config: any)
	local palettes = config.PALETTES
	local model = newPropModel(folder, name)
	local g = footGroundY(x, z, 0.9, 0.9, config)

	createCylinder(model, name .. "_Base", 0.42, 2.6, CFrame.new(x, g + 0.1, z) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Slate, palettes.StoneWeathered)
	createPart(model, name .. "_Pole", Vector3.new(0.28, 8.2, 0.28), CFrame.new(x, g + 4.1, z), Enum.Material.Wood, palettes.WoodWarm)
	createPart(model, name .. "_Hub", Vector3.new(0.7, 0.3, 0.7), CFrame.new(x, g + 7.85, z), Enum.Material.Wood, palettes.WoodDark, false)
	for i = 0, 7 do
		local panelYaw = yaw + math.rad(i * 45)
		local color = if i % 2 == 0 then palettes.CanvasSail else palettes.BlanketRose
		local panel = createPart(
			model,
			name .. "_Panel" .. i,
			Vector3.new(4.3, 0.12, 2.3),
			CFrame.new(x, g + 7.65, z) * CFrame.Angles(0, panelYaw, 0) * CFrame.new(2.0, 0, 0) * CFrame.Angles(0, 0, math.rad(-13)),
			Enum.Material.Fabric,
			color,
			false
		)
		panel.CastShadow = true
	end
	local finial = createPart(model, name .. "_Finial", Vector3.new(0.4, 0.5, 0.4), CFrame.new(x, g + 8.35, z), Enum.Material.Wood, palettes.WoodDark, false)
	finial.Shape = Enum.PartType.Ball
end

local function buildLounger(folder: Instance, name: string, x: number, z: number, yaw: number, config: any)
	local palettes = config.PALETTES
	local model = newPropModel(folder, name)
	local g = footGroundY(x, z, 1.3, 2.7, config)
	local cf = CFrame.new(x, g, z) * CFrame.Angles(0, yaw, 0)

	for _, sx in ipairs({ -1, 1 }) do
		createPart(model, name .. "_Rail" .. sx, Vector3.new(0.24, 0.3, 5.2), cf * CFrame.new(sx * 1.05, 0.95, 0), Enum.Material.Wood, palettes.WoodWarm)
		createPart(model, name .. "_LegF" .. sx, Vector3.new(0.26, 1.5, 0.26), cf * CFrame.new(sx * 0.95, 0.3, -2.1), Enum.Material.Wood, palettes.WoodDark)
		createPart(model, name .. "_LegB" .. sx, Vector3.new(0.26, 1.5, 0.26), cf * CFrame.new(sx * 0.95, 0.3, 1.9), Enum.Material.Wood, palettes.WoodDark)
	end
	for i = 0, 4 do
		createPart(model, name .. "_Slat" .. i, Vector3.new(2.3, 0.14, 0.62), cf * CFrame.new(0, 1.08, -1.9 + i * 0.86), Enum.Material.WoodPlanks, palettes.WoodPlank, false)
	end
	createPart(model, name .. "_BackFrame", Vector3.new(2.3, 0.18, 2.2), cf * CFrame.new(0, 1.72, 2.0) * CFrame.Angles(math.rad(-38), 0, 0), Enum.Material.WoodPlanks, palettes.WoodPlank)
	createPart(model, name .. "_Pillow", Vector3.new(1.7, 0.3, 0.95), cf * CFrame.new(0, 2.02, 2.32) * CFrame.Angles(math.rad(-38), 0, 0), Enum.Material.Fabric, palettes.CushionSand, false)
	createPart(model, name .. "_Cushion", Vector3.new(2.0, 0.24, 3.1), cf * CFrame.new(0, 1.25, -0.55), Enum.Material.Fabric, palettes.CushionSand, false)
	local towel = createCylinder(model, name .. "_Towel", 1.9, 0.42, cf * CFrame.new(0, 1.45, -2.15) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Fabric, palettes.CanvasSail, false)
	towel.CanCollide = false
end

local function buildBeachBlanket(folder: Instance, name: string, x: number, z: number, yaw: number, config: any)
	local palettes = config.PALETTES
	local model = newPropModel(folder, name)
	local g = footGroundY(x, z, 2.6, 2.4, config)
	local cf = CFrame.new(x, g + 0.05, z) * CFrame.Angles(0, yaw, 0)

	createPart(model, name .. "_Cloth", Vector3.new(5.3, 0.1, 4.8), cf, Enum.Material.Fabric, palettes.BlanketRose, false)
	createPart(model, name .. "_StripeA", Vector3.new(5.3, 0.11, 0.6), cf * CFrame.new(0, 0.02, -1.2), Enum.Material.Fabric, palettes.BlanketCream, false)
	createPart(model, name .. "_StripeB", Vector3.new(5.3, 0.11, 0.6), cf * CFrame.new(0, 0.02, 1.2), Enum.Material.Fabric, palettes.BlanketCream, false)
	createPart(model, name .. "_StripeC", Vector3.new(0.6, 0.11, 4.8), cf * CFrame.new(-1.5, 0.02, 0), Enum.Material.Fabric, palettes.BlanketCream, false)
	createPart(model, name .. "_StripeD", Vector3.new(0.6, 0.11, 4.8), cf * CFrame.new(1.5, 0.02, 0), Enum.Material.Fabric, palettes.BlanketCream, false)

	createPart(model, name .. "_Basket", Vector3.new(1.3, 0.8, 0.95), cf * CFrame.new(-1.3, 0.45, 1.6), Enum.Material.Fabric, palettes.HayGoldDark)
	createPart(model, name .. "_BasketLid", Vector3.new(1.36, 0.14, 1.0), cf * CFrame.new(-1.3, 0.92, 1.6), Enum.Material.Fabric, palettes.HayGold, false)
	for i, px in ipairs({ 0.2, 1.4 }) do
		createCylinder(model, name .. "_Plate" .. i, 0.07, 0.9, cf * CFrame.new(px, 0.14, -0.4) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.SmoothPlastic, palettes.CanvasSail, false)
	end
	for i = 0, 2 do
		local apple = createPart(model, name .. "_Apple" .. i, Vector3.new(0.34, 0.34, 0.34), cf * CFrame.new(0.9 + i * 0.42, 0.24, 0.9 - i * 0.3), Enum.Material.SmoothPlastic, Color3.fromRGB(196, 74, 58), false)
		apple.Shape = Enum.PartType.Ball
	end
end

local function buildBrazier(folder: Instance, name: string, x: number, z: number, config: any)
	local palettes = config.PALETTES
	local model = newPropModel(folder, name)
	local g = footGroundY(x, z, 1.0, 1.0, config)

	createCylinder(model, name .. "_Pedestal", 1.5, 1.15, CFrame.new(x, g + 0.6, z) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Slate, palettes.StoneDark)
	createCylinder(model, name .. "_Bowl", 0.55, 2.5, CFrame.new(x, g + 1.55, z) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Cobblestone, palettes.StoneWeathered)
	local coals = createCylinder(model, name .. "_Coals", 0.12, 2.0, CFrame.new(x, g + 1.84, z) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Neon, palettes.GlowEmber, false)
	local flame = createPart(model, name .. "_Flame", Vector3.new(0.7, 1.25, 0.55), CFrame.new(x, g + 2.4, z) * CFrame.Angles(0, 0.6, 0.05), Enum.Material.Neon, Color3.fromRGB(255, 172, 74), false)
	flame.Transparency = 0.28
	addWarmLight(coals, Color3.fromRGB(255, 164, 82), 1.7, 16)
end

local function buildAncientUrn(folder: Instance, name: string, x: number, z: number, yaw: number, config: any)
	local palettes = config.PALETTES
	local model = newPropModel(folder, name)
	local g = footGroundY(x, z, 0.9, 0.9, config)
	local cf = CFrame.new(x, g, z) * CFrame.Angles(0, yaw, 0)

	createCylinder(model, name .. "_Foot", 0.35, 1.7, cf * CFrame.new(0, 0.1, 0) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Slate, palettes.StoneDark)
	createCylinder(model, name .. "_Belly", 1.5, 2.3, cf * CFrame.new(0, 0.95, 0) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Slate, palettes.StoneWeathered)
	createCylinder(model, name .. "_Neck", 0.4, 1.2, cf * CFrame.new(0, 1.85, 0) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Slate, palettes.StoneWeathered)
	createCylinder(model, name .. "_Lip", 0.22, 1.7, cf * CFrame.new(0, 2.12, 0) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Slate, palettes.StoneAncient)
	createPart(model, name .. "_Plant", Vector3.new(1.5, 0.8, 1.2), cf * CFrame.new(0, 2.42, 0) * CFrame.Angles(0, 0.5, 0.04), Enum.Material.Grass, palettes.BushLush, false)
	for i = 1, 3 do
		local angle = i * 2.1
		createPart(model, name .. "_Flower" .. i, Vector3.new(0.26, 0.26, 0.26), cf * CFrame.new(math.cos(angle) * 0.45, 2.78 + (i % 2) * 0.12, math.sin(angle) * 0.4), Enum.Material.SmoothPlastic, if i % 2 == 0 then palettes.FlowerAsterLilac else palettes.FlowerCeciliaWhite, false)
	end
end

-- Stone bench (slate slab on two stone legs) for the stone landmarks.
local function buildStoneBench(folder: Instance, name: string, x: number, z: number, yaw: number, config: any, groundBase: number): Model
	local palettes = config.PALETTES
	local model = newPropModel(folder, name)
	local cf = CFrame.new(x, groundBase, z) * CFrame.Angles(0, yaw, 0)
	for i, sx in ipairs({ -2.6, 2.6 }) do
		createPart(model, name .. "_Leg" .. i, Vector3.new(0.9, 1.75, 1.6), cf * CFrame.new(sx, 0.8, 0), Enum.Material.Slate, palettes.StoneWeathered)
	end
	makeSeat(model, name .. "_Seat", Vector3.new(7.0, 0.5, 2.2), cf * CFrame.new(0, 1.92, 0), palettes.StoneAncient, Enum.Material.Slate, "Bench")
	return model
end

-- Yaw that turns a seat (which faces its -Z / LookVector) toward a point.
local function yawToward(fromX: number, fromZ: number, toX: number, toZ: number): number
	return math.atan2(-(toX - fromX), -(toZ - fromZ))
end

--------------------------------------------------------------------------------
-- 12. LANDMARK SEATING
-- Every seat on the landmarks, rebuilt with the grounded bench builders:
-- legs reach the floor they stand on (terrace, deck, plinth, pavilion floor or
-- real terrain), the seat is level, and each one faces what it is for (the
-- view, the table, the lake). Several old seats hovered without legs, sank
-- into the ground or faced a wall.
--------------------------------------------------------------------------------
local function buildLandmarkSeating(parent: Instance, folder: Instance, interactive: Instance, config: any)
	local spawnHill = config.POSITIONS.SpawnHill
	local windmill = config.POSITIONS.Windmill

	-- A. Spawn plaza: beside the walkway to the stairs (not in it), turned
	--    toward the sunset over the windmill.
	local shrine = parent:FindFirstChild("SpawnShrine") or folder
	local plazaTop = ((config.RUNTIME and config.RUNTIME.SpawnPlazaY) or spawnHill.Y) + 0.6
	local benchX, benchZ = spawnHill.X - 10.5, spawnHill.Z - 2.0
	buildDecorBench(shrine, "SpawnSunsetBench", benchX, benchZ, yawToward(benchX, benchZ, windmill.X, windmill.Z), config, 5.0, plazaTop)

	-- B. Spawn hillside: oak swing and a bench looking down the valley
	buildTreeSwing(interactive, "OakTreeSwing", -23, 230, 0, config)
	buildDecorBench(interactive, "BigTreeBench", -42, 224, yawToward(-42, 224, config.POSITIONS.Bridge.X, config.POSITIONS.Bridge.Z), config)

	-- C. Lakeside dock: bench near the end of the pier, facing the lake
	local lakeside = parent:FindFirstChild("LakesideStructures")
	local dock = lakeside and lakeside:FindFirstChild("LakesideDock")
	if dock then
		local dPos = config.POSITIONS.LakesideDock
		local deckTop = dock:GetAttribute("DeckTopY")
		local lake = config.POSITIONS.LakeCenter
		local bx = dPos.X + 22
		buildDecorBench(dock, "DockBench", bx, dPos.Z, yawToward(bx, dPos.Z, lake.X, dPos.Z), config, 5.4, if type(deckTop) == "number" then deckTop else dPos.Y + 0.4)
	end

	-- D. Lakeside pavilion: one bench on each side of the stone table, both
	--    facing the table
	local pavilion = lakeside and lakeside:FindFirstChild("LakesidePavilion")
	if pavilion then
		local pav = config.POSITIONS.LakesidePavilion
		local floorTop = pavilion:GetAttribute("FloorTopY")
		local floorY = if type(floorTop) == "number" then floorTop else pav.Y + 2.0
		for i, dz in ipairs({ -4.5, 4.5 }) do
			buildDecorBench(pavilion, "PavilionBench" .. i, pav.X, pav.Z + dz, yawToward(pav.X, pav.Z + dz, pav.X, pav.Z), config, 5.4, floorY)
		end
	end

	-- E. High vista watchtower: stone bench facing south over the whole island
	local ruins = parent:FindFirstChild("AncientRuins")
	local tower = ruins and ruins:FindFirstChild("RuinedWatchtower")
	if tower then
		local wt = config.POSITIONS.RuinsWatchtower
		local floorTop = tower:GetAttribute("FloorTopY")
		buildStoneBench(tower, "VistaStoneBench", wt.X, wt.Z, math.pi, config, if type(floorTop) == "number" then floorTop else wt.Y + 3.0)
	end

	-- F. Cathedral: two benches on the plinth either side of the portal,
	--    looking west into the sunset (clear of the doorway)
	local cathedral = parent:FindFirstChild("OldCathedral")
	if cathedral then
		local cPos = config.POSITIONS.Cathedral or Vector3.new(270, 38.0, -100)
		local plinthTop = cathedral:GetAttribute("PlinthTopY")
		local frame = CFrame.new(cPos.X, 0, cPos.Z) * CFrame.Angles(0, -math.pi / 2, 0)
		for i, side in ipairs({ -1, 1 }) do
			local p = frame:PointToWorldSpace(Vector3.new(side * 17, 0, 35.5))
			buildDecorBench(cathedral, "CathedralPortalBench" .. i, p.X, p.Z, math.pi / 2, config, 5.0, if type(plinthTop) == "number" then plinthTop else cPos.Y + 3.0)
		end
	end
end

--------------------------------------------------------------------------------
-- 14. NUANSA JAWA KUNO (Ancient Javanese countryside)
-- Joglo / pendopo, gubug, lumbung padi, candi with gapura bentar, sawah,
-- coconut palms and bamboo groves. Replaces the windmill, cathedral, Greek
-- ruins and Chinese pavilion, which did not fit the setting.
--------------------------------------------------------------------------------
local JAVA = {
	Andesite = Color3.fromRGB(98, 96, 92),
	AndesiteDark = Color3.fromRGB(74, 72, 70),
	AndesiteMoss = Color3.fromRGB(92, 104, 82),
	Teak = Color3.fromRGB(120, 76, 42),
	TeakDark = Color3.fromRGB(84, 52, 30),
	Genteng = Color3.fromRGB(146, 70, 46),
	GentengDark = Color3.fromRGB(116, 54, 38),
	Ijuk = Color3.fromRGB(70, 54, 38),
	Thatch = Color3.fromRGB(168, 136, 80),
	Bamboo = Color3.fromRGB(196, 172, 100),
	BambooGreen = Color3.fromRGB(112, 150, 62),
	Rice = Color3.fromRGB(122, 178, 66),
	RiceGold = Color3.fromRGB(196, 186, 86),
	Paddy = Color3.fromRGB(70, 110, 96),
	Pematang = Color3.fromRGB(104, 84, 56),
	Palm = Color3.fromRGB(64, 120, 48),
	PalmTrunk = Color3.fromRGB(128, 104, 78),
	Tikar = Color3.fromRGB(206, 178, 118),
	Brass = Color3.fromRGB(196, 150, 64),
}

local function frameAt(x: number, y: number, z: number, yaw: number): CFrame
	return CFrame.new(x, y, z) * CFrame.Angles(0, yaw, 0)
end

-- Hipped roof made of four sloped panels (tiles overlap at the corners).
local function hipRoof(model: Instance, name: string, base: CFrame, halfX: number, halfZ: number, rise: number, overhang: number, color: Color3, material: Enum.Material)
	local angZ = math.atan2(rise, halfZ)
	local angX = math.atan2(rise, halfX)
	local lenZ = math.sqrt(halfZ * halfZ + rise * rise) + overhang
	local lenX = math.sqrt(halfX * halfX + rise * rise) + overhang
	for _, s in ipairs({ -1, 1 }) do
		createPart(model, name .. "_FB" .. s, Vector3.new(halfX * 2 + overhang * 2, 0.5, lenZ),
			base * CFrame.new(0, rise * 0.5, s * (halfZ * 0.5 + overhang * 0.3)) * CFrame.Angles(s * angZ, 0, 0), material, color)
		createPart(model, name .. "_LR" .. s, Vector3.new(lenX, 0.5, halfZ * 2 + overhang * 2),
			base * CFrame.new(s * (halfX * 0.5 + overhang * 0.3), rise * 0.5, 0) * CFrame.Angles(0, 0, -s * angX), material, color)
	end
end

-- Gable roof (two panels) along local X.
local function gableRoof(model: Instance, name: string, base: CFrame, halfX: number, halfZ: number, rise: number, overhang: number, color: Color3, material: Enum.Material)
	local ang = math.atan2(rise, halfZ)
	local len = math.sqrt(halfZ * halfZ + rise * rise) + overhang
	for _, s in ipairs({ -1, 1 }) do
		createPart(model, name .. "_Slope" .. s, Vector3.new(halfX * 2 + overhang * 2, 0.45, len),
			base * CFrame.new(0, rise * 0.5, s * (halfZ * 0.5 + overhang * 0.3)) * CFrame.Angles(s * ang, 0, 0), material, color)
	end
	createPart(model, name .. "_Ridge", Vector3.new(halfX * 2 + overhang * 2 + 0.4, 0.5, 0.6), base * CFrame.new(0, rise + 0.1, 0), Enum.Material.Wood, JAVA.TeakDark)
end

-- Joglo / pendopo: open hall on stone umpak, 4 soko guru + ring of posts,
-- two-tier joglo roof (wide penanggap + steep brunjung) with a mustaka crown.
local function buildJoglo(parent: Instance, name: string, x: number, z: number, yaw: number, config: any, s: number)
	local model = newPropModel(parent, name)
	local g = footGroundY(x, z, 10 * s, 10 * s, config)
	local floorTop = g + 1.4
	local base = frameAt(x, 0, z, yaw)

	createPart(model, name .. "_Bebatur", Vector3.new(21 * s, 2.4, 21 * s), base * CFrame.new(0, floorTop - 1.2, 0), Enum.Material.Slate, JAVA.Andesite)
	createPart(model, name .. "_Lantai", Vector3.new(20 * s, 0.2, 20 * s), base * CFrame.new(0, floorTop + 0.1, 0), Enum.Material.Wood, Color3.fromRGB(150, 104, 66))
	-- front steps
	for i = 1, 2 do
		createPart(model, name .. "_Undak" .. i, Vector3.new(6 * s, 0.7, 1.2), base * CFrame.new(0, floorTop - 0.35 - (i - 1) * 0.7, 10.5 * s + i * 1.1 - 0.4), Enum.Material.Slate, JAVA.AndesiteDark)
	end

	local postTop = floorTop + 6.5
	local function post(px: number, pz: number, top: number, w: number)
		createPart(model, name .. "_Umpak", Vector3.new(w + 0.7, 0.6, w + 0.7), base * CFrame.new(px, floorTop + 0.5, pz), Enum.Material.Slate, JAVA.AndesiteDark)
		createPart(model, name .. "_Saka", Vector3.new(w, top - floorTop, w), base * CFrame.new(px, (top + floorTop) * 0.5 + 0.4, pz), Enum.Material.Wood, JAVA.Teak)
	end
	local guru = 3.4 * s
	for _, a in ipairs({ -1, 1 }) do
		for _, b in ipairs({ -1, 1 }) do
			post(a * guru, b * guru, floorTop + 10.5, 1.0)
		end
	end
	local outer = 8.8 * s
	for i = -1, 1 do
		for _, sgn in ipairs({ -1, 1 }) do
			post(i * outer, sgn * outer, postTop, 0.8)
			if i ~= 0 or true then
				post(sgn * outer, i * outer, postTop, 0.8)
			end
		end
	end
	-- beams
	for _, sgn in ipairs({ -1, 1 }) do
		createPart(model, name .. "_Blandar", Vector3.new(outer * 2 + 1, 0.6, 0.7), base * CFrame.new(0, postTop + 0.7, sgn * outer), Enum.Material.Wood, JAVA.TeakDark)
		createPart(model, name .. "_Pengeret", Vector3.new(0.7, 0.6, outer * 2 + 1), base * CFrame.new(sgn * outer, postTop + 0.7, 0), Enum.Material.Wood, JAVA.TeakDark)
	end
	-- tumpang sari (stacked timber ring over the soko guru)
	for k = 0, 2 do
		local w = (guru * 2 + 1.2) + k * 0.9
		createPart(model, name .. "_TumpangSari" .. k, Vector3.new(w, 0.5, w), base * CFrame.new(0, floorTop + 10.9 + k * 0.5, 0), Enum.Material.Wood, if k % 2 == 0 then JAVA.TeakDark else JAVA.Brass)
	end

	-- senthir: brass oil lamps hanging from the tumpang sari, warm at dusk
	for i, off in ipairs({ Vector2.new(0, 0), Vector2.new(-5.6 * s, 5.6 * s), Vector2.new(5.6 * s, 5.6 * s) }) do
		local top = floorTop + (if i == 1 then 10.6 else 6.9)
		local drop = if i == 1 then 3.2 else 1.4
		createPart(model, name .. "_LampuTali" .. i, Vector3.new(0.08, drop, 0.08), base * CFrame.new(off.X, top - drop / 2, off.Y), Enum.Material.Metal, JAVA.Brass, false)
		createCylinder(model, name .. "_LampuTatakan" .. i, 0.12, 0.9, base * CFrame.new(off.X, top - drop - 0.05, off.Y) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Metal, JAVA.Brass, false)
		local flame = createPart(model, name .. "_LampuApi" .. i, Vector3.new(0.32, 0.5, 0.32), base * CFrame.new(off.X, top - drop + 0.25, off.Y), Enum.Material.Neon, Color3.fromRGB(255, 190, 110), false)
		flame.CastShadow = false
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 184, 112)
		light.Brightness = if i == 1 then 1.6 else 1.0
		light.Range = if i == 1 then 20 else 12
		light.Shadows = i == 1
		light.Parent = flame
	end

	-- roof
	hipRoof(model, name .. "_Penanggap", base * CFrame.new(0, postTop + 1.0, 0), outer + 0.6, outer + 0.6, 3.6, 1.8 * s, JAVA.Genteng, Enum.Material.Slate)
	createPart(model, name .. "_Lisplang", Vector3.new(guru * 2 + 2.6, 1.3, guru * 2 + 2.6), base * CFrame.new(0, floorTop + 12.6, 0), Enum.Material.Wood, JAVA.TeakDark)
	hipRoof(model, name .. "_Brunjung", base * CFrame.new(0, floorTop + 13.1, 0), guru + 1.6, guru + 0.4, 6.5, 0.8, JAVA.GentengDark, Enum.Material.Slate)
	createPart(model, name .. "_Wuwung", Vector3.new(guru * 2 + 4.2, 0.7, 0.8), base * CFrame.new(0, floorTop + 19.7, 0), Enum.Material.Slate, JAVA.AndesiteDark)
	createPart(model, name .. "_Mustaka", Vector3.new(0.9, 1.8, 0.9), base * CFrame.new(0, floorTop + 20.8, 0), Enum.Material.Metal, JAVA.Brass)

	-- tikar (mat) for lesehan, gong on a stand, two cushions to sit on
	createPart(model, name .. "_Tikar", Vector3.new(8 * s, 0.08, 6 * s), base * CFrame.new(0, floorTop + 0.24, 1.0), Enum.Material.Fabric, JAVA.Tikar, false)
	local gf = base * CFrame.new(-5.2 * s, floorTop, -5.2 * s)
	for _, sx in ipairs({ -1.6, 1.6 }) do
		createPart(model, name .. "_GayorTiang", Vector3.new(0.4, 5.2, 0.4), gf * CFrame.new(sx, 2.8, 0), Enum.Material.Wood, JAVA.TeakDark)
	end
	createPart(model, name .. "_GayorPalang", Vector3.new(3.8, 0.5, 0.5), gf * CFrame.new(0, 5.4, 0), Enum.Material.Wood, JAVA.Brass)
	createCylinder(model, name .. "_Gong", 0.5, 2.6, gf * CFrame.new(0, 3.5, 0) * CFrame.Angles(0, math.rad(90), 0), Enum.Material.Metal, JAVA.Brass)
	for i, sx in ipairs({ -1.6, 1.6 }) do
		makeSeat(model, name .. "_Lungguh" .. i, Vector3.new(1.8, 0.35, 1.8), base * CFrame.new(sx, floorTop + 0.42, 2.2), Color3.fromRGB(150, 54, 44), Enum.Material.Fabric, "Lesehan")
	end
	return model
end

-- Gubug: small open hut on bamboo posts with a bale-bale and a thatch roof.
local function buildGubug(parent: Instance, name: string, x: number, z: number, yaw: number, config: any)
	local model = newPropModel(parent, name)
	local base = frameAt(x, 0, z, yaw)
	local offs = { Vector2.new(-3, -2.2), Vector2.new(3, -2.2), Vector2.new(-3, 2.2), Vector2.new(3, 2.2) }
	local high = -math.huge
	local grounds = {}
	for i, o in ipairs(offs) do
		local p = base:PointToWorldSpace(Vector3.new(o.X, 0, o.Y))
		grounds[i] = rayGroundY(p.X, p.Z, config)
		high = math.max(high, grounds[i])
	end
	local baleY = high + 1.7
	local top = high + 6.2
	for i, o in ipairs(offs) do
		local bottom = grounds[i] - 0.8
		local p = base:PointToWorldSpace(Vector3.new(o.X, 0, o.Y))
		createCylinder(model, name .. "_Cagak" .. i, top - bottom, 0.5, CFrame.new(p.X, (top + bottom) * 0.5, p.Z) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Wood, JAVA.Bamboo)
	end
	makeSeat(model, name .. "_BaleBale", Vector3.new(6.4, 0.35, 4.6), base * CFrame.new(0, baleY, 0), JAVA.Bamboo, Enum.Material.WoodPlanks, "Bench")
	for _, sz in ipairs({ -2.2, 2.2 }) do
		createCylinder(model, name .. "_Usuk", 6.8, 0.35, base * CFrame.new(0, top, sz), Enum.Material.Wood, JAVA.Bamboo)
	end
	gableRoof(model, name .. "_Atap", base * CFrame.new(0, top, 0), 3.2, 2.4, 2.4, 0.9, JAVA.Thatch, Enum.Material.Grass)
	-- small oil lamp hanging from the ridge
	createPart(model, name .. "_LampuTali", Vector3.new(0.06, 1.2, 0.06), base * CFrame.new(1.8, top - 0.4, 0), Enum.Material.Metal, JAVA.Brass, false)
	local lamp = createPart(model, name .. "_LampuApi", Vector3.new(0.26, 0.4, 0.26), base * CFrame.new(1.8, top - 1.2, 0), Enum.Material.Neon, Color3.fromRGB(255, 190, 110), false)
	lamp.CastShadow = false
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(255, 184, 112)
	glow.Brightness = 0.9
	glow.Range = 11
	glow.Parent = lamp
	local kendi = createCylinder(model, name .. "_Kendi", 0.8, 0.7, base * CFrame.new(2.3, baleY + 0.58, 1.3) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.SmoothPlastic, Color3.fromRGB(170, 92, 60), false)
	kendi.CanCollide = false
	return model
end

-- Lumbung padi: raised rice barn with a steep thatched roof.
local function buildLumbung(parent: Instance, name: string, x: number, z: number, yaw: number, config: any)
	local model = newPropModel(parent, name)
	local base = frameAt(x, 0, z, yaw)
	local g = footGroundY(x, z, 2.2, 2.2, config)
	for _, a in ipairs({ -1.8, 1.8 }) do
		for _, b in ipairs({ -1.8, 1.8 }) do
			createPart(model, name .. "_Umpak", Vector3.new(0.9, 0.5, 0.9), base * CFrame.new(a, g + 0.1, b), Enum.Material.Slate, JAVA.AndesiteDark)
			createPart(model, name .. "_Tiang", Vector3.new(0.5, 3.2, 0.5), base * CFrame.new(a, g + 1.9, b), Enum.Material.Wood, JAVA.TeakDark)
			createCylinder(model, name .. "_Jamur", 0.3, 1.3, base * CFrame.new(a, g + 3.4, b) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Wood, JAVA.Teak)
		end
	end
	createPart(model, name .. "_Badan", Vector3.new(4.6, 3.2, 4.6), base * CFrame.new(0, g + 5.2, 0), Enum.Material.WoodPlanks, JAVA.Teak)
	gableRoof(model, name .. "_Atap", base * CFrame.new(0, g + 6.8, 0), 2.6, 2.6, 5.0, 0.9, JAVA.Ijuk, Enum.Material.Grass)
	-- bamboo ladder
	for i, sx in ipairs({ -0.6, 0.6 }) do
		createPart(model, name .. "_Tangga" .. i, Vector3.new(0.2, 5.0, 0.2), base * CFrame.new(sx, g + 2.4, 3.3) * CFrame.Angles(math.rad(-14), 0, 0), Enum.Material.Wood, JAVA.Bamboo, false)
	end
	return model
end

-- Candi (Hindu-Javanese temple) with stairs, guardian arca and gapura bentar.
local function buildCandi(parent: Instance, name: string, x: number, z: number, yaw: number, config: any)
	local model = newPropModel(parent, name)
	local g = footGroundY(x, z, 9, 9, config) - 0.4
	local base = frameAt(x, g, z, yaw)
	local function block(n: string, size: Vector3, ly: number, lz: number?, color: Color3?)
		createPart(model, name .. "_" .. n, size, base * CFrame.new(0, ly, lz or 0), Enum.Material.Slate, color or JAVA.Andesite)
	end
	-- kaki candi
	block("Batur", Vector3.new(19, 1.6, 19), 0.8, 0, JAVA.AndesiteDark)
	block("Kaki1", Vector3.new(16, 2.2, 16), 2.7)
	block("Pelipit1", Vector3.new(16.6, 0.5, 16.6), 4.05, 0, JAVA.AndesiteDark)
	block("Kaki2", Vector3.new(13, 1.6, 13), 5.1, 0, JAVA.AndesiteMoss)
	-- tubuh candi
	local bodyBottom = 5.9
	block("Tubuh", Vector3.new(9, 7.5, 9), bodyBottom + 3.75)
	block("Pelipit2", Vector3.new(9.8, 0.6, 9.8), bodyBottom + 7.8, 0, JAVA.AndesiteDark)
	block("Gerbang", Vector3.new(2.6, 4.4, 0.4), bodyBottom + 2.2, 4.4, Color3.fromRGB(20, 18, 16))
	block("Kala", Vector3.new(3.6, 1.6, 0.6), bodyBottom + 5.2, 4.5, JAVA.AndesiteMoss)
	for _, sx in ipairs({ -1, 1 }) do
		createPart(model, name .. "_Relief", Vector3.new(1.8, 4.8, 0.3), base * CFrame.new(sx * 3.0, bodyBottom + 3.2, 4.55), Enum.Material.Slate, JAVA.AndesiteMoss)
	end
	-- atap candi: stepped tiers with small ratna on each corner
	local y = bodyBottom + 8.1
	for k, w in ipairs({ 8.6, 7.0, 5.4, 3.8 }) do
		block("Atap" .. k, Vector3.new(w, 1.5, w), y + 0.75)
		for _, a in ipairs({ -1, 1 }) do
			for _, b in ipairs({ -1, 1 }) do
				local r = createPart(model, name .. "_Ratna", Vector3.new(0.8, 0.8, 0.8), base * CFrame.new(a * (w * 0.5 - 0.4), y + 1.9, b * (w * 0.5 - 0.4)), Enum.Material.Slate, JAVA.AndesiteDark)
				r.Shape = Enum.PartType.Ball
			end
		end
		y += 1.5 + 0.4
	end
	local top = createPart(model, name .. "_Kemuncak", Vector3.new(2.6, 2.6, 2.6), base * CFrame.new(0, y + 1.0, 0), Enum.Material.Slate, JAVA.Andesite)
	top.Shape = Enum.PartType.Ball
	block("Puncak", Vector3.new(0.8, 2.4, 0.8), y + 3.2, 0, JAVA.AndesiteDark)

	-- stairs up the front (+Z) with side walls (pipi tangga)
	local stepCount = 8
	for i = 1, stepCount do
		local stepTop = bodyBottom - (i - 1) * (bodyBottom / stepCount)
		local lz = 6.5 + i * 0.95
		createPart(model, name .. "_Undak" .. i, Vector3.new(3.6, stepTop + 0.4, 1.0), base * CFrame.new(0, (stepTop - 0.4) * 0.5, lz), Enum.Material.Slate, JAVA.Andesite)
	end
	for _, sx in ipairs({ -1, 1 }) do
		createPart(model, name .. "_PipiTangga", Vector3.new(0.9, 3.0, 8.6), base * CFrame.new(sx * 2.25, 3.4, 10.6) * CFrame.Angles(math.rad(-32), 0, 0), Enum.Material.Slate, JAVA.AndesiteDark)
		-- arca penjaga (dwarapala)
		local ax = sx * 4.6
		local ag = base:PointToWorldSpace(Vector3.new(ax, 0, 16))
		local agy = rayGroundY(ag.X, ag.Z, config)
		local af = frameAt(ag.X, agy, ag.Z, yaw)
		createPart(model, name .. "_ArcaAlas", Vector3.new(2.2, 1.0, 2.2), af * CFrame.new(0, 0.3, 0), Enum.Material.Slate, JAVA.AndesiteDark)
		createPart(model, name .. "_ArcaBadan", Vector3.new(1.6, 2.6, 1.3), af * CFrame.new(0, 2.1, 0), Enum.Material.Slate, JAVA.AndesiteMoss)
		local head = createPart(model, name .. "_ArcaKepala", Vector3.new(1.3, 1.3, 1.3), af * CFrame.new(0, 3.9, 0), Enum.Material.Slate, JAVA.AndesiteMoss)
		head.Shape = Enum.PartType.Ball
	end

	-- gapura bentar (split gate) further in front
	for _, sx in ipairs({ -1, 1 }) do
		local gp = base:PointToWorldSpace(Vector3.new(sx * 4.2, 0, 23))
		local gy = rayGroundY(gp.X, gp.Z, config) - 0.4
		local gfm = frameAt(gp.X, gy, gp.Z, yaw)
		local h = 0
		for k, w in ipairs({ { 4.2, 3.0 }, { 3.6, 2.4 }, { 3.0, 2.0 }, { 2.2, 1.6 }, { 1.4, 1.2 } }) do
			createPart(model, name .. "_Bentar" .. k, Vector3.new(w[1], w[2], 3.2 - k * 0.3), gfm * CFrame.new(sx * (k - 1) * 0.25, h + w[2] * 0.5, 0), Enum.Material.Brick, if k % 2 == 0 then Color3.fromRGB(150, 72, 50) else JAVA.Andesite)
			h += w[2]
		end
	end
	return model
end

-- Sawah: terraced rice paddies, each plot level on its own ground with a
-- pematang (earth dike) rim and rows of rice.
local function buildSawah(parent: Instance, name: string, x0: number, z0: number, cols: number, rows: number, config: any)
	local model = newPropModel(parent, name)
	local plot = 7
	local water = config.POSITIONS.WaterLevel
	local rng = Random.new(4242)
	for c = 0, cols - 1 do
		for r = 0, rows - 1 do
			local cx, cz = x0 + c * plot, z0 + r * plot
			-- only on dry, fairly level ground (plots used to hang over the lake)
			local lo, hi = math.huge, -math.huge
			for _, o in ipairs({ Vector2.new(-3, -3), Vector2.new(3, -3), Vector2.new(-3, 3), Vector2.new(3, 3), Vector2.zero }) do
				local g = TerrainBuilder.getSurfaceY(cx + o.X, cz + o.Y, config)
				lo = math.min(lo, g)
				hi = math.max(hi, g)
			end
			if lo > water + 1.0 and hi - lo < 2.2 then
				local gy = hi
				-- earth dike sunk into the ground on every side
				createPart(model, name .. "_Pematang", Vector3.new(plot, gy - lo + 1.6, plot), CFrame.new(cx, (gy + lo) * 0.5 - 0.5, cz), Enum.Material.Ground, JAVA.Pematang)
				local pond = createPart(model, name .. "_Air", Vector3.new(plot - 1.0, 0.12, plot - 1.0), CFrame.new(cx, gy + 0.32, cz), Enum.Material.Glass, Color3.fromRGB(86, 120, 104), false)
				pond.Transparency = 0.35
				pond.Reflectance = 0.15
				-- rice hills: each hill is a bundle of thin arching blades,
				-- ripening plots get golden grain heads that droop
				local ripe = (c + r) % 3 == 0
				for i = -1, 1 do
					for j = -1, 1 do
						local hx = cx + i * 1.9 + rng:NextNumber(-0.25, 0.25)
						local hz = cz + j * 1.9 + rng:NextNumber(-0.25, 0.25)
						for k = 1, 7 do
							local a = k * 2.39996 + rng:NextNumber(-0.3, 0.3)
							local h = rng:NextNumber(1.3, 2.1)
							local lean = rng:NextNumber(0.12, 0.38)
							local col = if ripe then Color3.fromRGB(176, 170, 74):Lerp(Color3.fromRGB(122, 150, 58), rng:NextNumber(0, 0.4)) else Color3.fromRGB(92, 150, 54):Lerp(Color3.fromRGB(140, 178, 70), rng:NextNumber(0, 1))
							local bladeCF = CFrame.new(hx, gy + 0.3, hz) * CFrame.Angles(0, a, 0) * CFrame.Angles(lean, 0, 0) * CFrame.new(0, h / 2, 0)
							local blade = Instance.new("WedgePart")
							blade.Name = "PadiDaun"
							blade.Size = Vector3.new(0.05, h, 0.12)
							blade.CFrame = bladeCF
							blade.Material = Enum.Material.Grass
							blade.Color = col
							blade.Anchored = true
							blade.CanCollide = false
							blade.CanQuery = false
							blade.CanTouch = false
							blade.CastShadow = false
							blade.Parent = model
							if ripe and k % 2 == 0 then
								local tip = bladeCF * CFrame.new(0, h / 2, 0)
								local grain = createPart(model, "PadiBulir", Vector3.new(0.16, 0.16, 0.6), tip * CFrame.Angles(math.rad(55), 0, 0) * CFrame.new(0, 0, -0.25), Enum.Material.Sand, Color3.fromRGB(214, 176, 82), false)
								grain.CanQuery = false
								grain.CastShadow = false
							end
						end
					end
				end
			end
		end
	end
	return model
end

-- Coconut palm with a curved trunk and drooping fronds.
local function buildKelapa(parent: Instance, name: string, x: number, z: number, lean: number, config: any)
	local model = newPropModel(parent, name)
	local g = rayGroundY(x, z, config) - 0.4
	local dir = Vector3.new(math.cos(lean), 0, math.sin(lean))
	local p = Vector3.new(x, g, z)
	for i = 1, 6 do
		local bend = 0.05 + i * 0.045
		local step = (Vector3.new(0, 1, 0) + dir * bend).Unit * 3.0
		local q = p + step
		local mid = (p + q) * 0.5
		createCylinder(model, name .. "_Batang" .. i, 3.2, 1.0 - i * 0.06, CFrame.lookAt(mid, q) * CFrame.Angles(0, math.rad(90), 0), Enum.Material.Wood, JAVA.PalmTrunk)
		p = q
	end
	for k = 0, 8 do
		local a = k * (math.pi * 2 / 9)
		local frond = CFrame.new(p) * CFrame.Angles(0, a, 0) * CFrame.Angles(math.rad(-28), 0, 0) * CFrame.new(0, 0, -3.6)
		local f = createPart(model, name .. "_Blarak" .. k, Vector3.new(1.6, 0.15, 7.4), frond, Enum.Material.Grass, JAVA.Palm, false)
		f.CastShadow = true
	end
	for k = 0, 2 do
		local nut = createPart(model, name .. "_Kelapa" .. k, Vector3.new(0.8, 0.8, 0.8), CFrame.new(p + Vector3.new(math.cos(k * 2.1) * 0.7, -0.6, math.sin(k * 2.1) * 0.7)), Enum.Material.SmoothPlastic, Color3.fromRGB(96, 118, 46), false)
		nut.Shape = Enum.PartType.Ball
	end
	return model
end

-- Bamboo grove (rumpun bambu)
local function buildBambu(parent: Instance, name: string, x: number, z: number, config: any, seed: number)
	local model = newPropModel(parent, name)
	local rng = Random.new(seed)
	for i = 1, 9 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(0, 2.2)
		local bx, bz = x + math.cos(a) * r, z + math.sin(a) * r
		local g = rayGroundY(bx, bz, config) - 0.5
		local h = rng:NextNumber(16, 25)
		local lean = Vector3.new(math.cos(a), 0, math.sin(a)) * rng:NextNumber(0.08, 0.2)
		local topP = Vector3.new(bx, g + h, bz) + lean * h
		local mid = (Vector3.new(bx, g, bz) + topP) * 0.5
		createCylinder(model, name .. "_Batang" .. i, h, 0.45, CFrame.lookAt(mid, topP) * CFrame.Angles(0, math.rad(90), 0), Enum.Material.Wood, if i % 3 == 0 then JAVA.Bamboo else JAVA.BambooGreen)
		local leaf = createPart(model, name .. "_Daun" .. i, Vector3.new(4.5, 2.2, 4.5), CFrame.new(topP - lean * 2) * CFrame.Angles(0, a, 0.2), Enum.Material.LeafyGrass, Color3.fromRGB(104, 150, 58), false)
		leaf.Shape = Enum.PartType.Ball
		leaf.CanQuery = false
	end
	return model
end

local function buildJavaneseWorld(parent: Instance, config: any)
	local folder = Instance.new("Folder")
	folder.Name = "JawaKuno"
	folder.Parent = parent
	local pos = config.POSITIONS

	-- Rumah joglo on the old cathedral terrace, pendopo by the lake
	buildJoglo(folder, "RumahJoglo", pos.Cathedral.X, pos.Cathedral.Z, -math.pi / 2, config, 1.15)
	buildJoglo(folder, "PendopoTelaga", pos.LakesidePavilion.X, pos.LakesidePavilion.Z, math.pi, config, 0.9)

	-- Candi on the highland where the Greek ruins stood
	buildCandi(folder, "CandiArgo", pos.Ruins.X, pos.Ruins.Z, 0, config)

	-- Village farm on the windmill knoll: lumbung + gubug
	buildLumbung(folder, "LumbungPadi", pos.Windmill.X + 1, pos.Windmill.Z - 1, 0.2, config)
	buildGubug(folder, "GubugTegal", -229, 64, -0.3, config)

	-- Gubugs at the lake beach, the highland lookout and the old watchtower
	buildGubug(folder, "GubugTelaga", 124, 162, math.pi / 2, config)
	buildGubug(folder, "GubugPandang", pos.RuinsWatchtower.X, pos.RuinsWatchtower.Z, math.pi, config)

	-- Sawah in the meadow east of the spawn trail
	buildSawah(folder, "Sawah", -112, 150, 4, 3, config)
	buildGubug(folder, "GubugSawah", -76, 164, -math.pi / 2, config)

	-- Coconut palms around the lake shore
	local lake = pos.LakeCenter
	for i = 1, 18 do
		local a = (i / 18) * math.pi * 2
		local kx = lake.X + math.cos(a) * pos.LakeRadiusX * 1.17
		local kz = lake.Z + math.sin(a) * pos.LakeRadiusZ * 1.17
		local clear = (Vector2.new(kx, kz) - Vector2.new(pos.LakesideDock.X + 10, pos.LakesideDock.Z)).Magnitude > 26
			and (Vector2.new(kx, kz) - Vector2.new(pos.LakesidePavilion.X, pos.LakesidePavilion.Z)).Magnitude > 22
			and (Vector2.new(kx, kz) - Vector2.new(128, 165)).Magnitude > 14
			and TerrainBuilder.getCoastDistance(kx, kz, config) > 70
		if clear and TerrainBuilder.getSurfaceY(kx, kz, config) > pos.WaterLevel + 0.8 then
			buildKelapa(folder, "PohonKelapa" .. i, kx, kz, a + math.pi, config)
		end
	end

	-- Bamboo groves
	for i, p in ipairs({ Vector2.new(-95, 125), Vector2.new(-160, 15), Vector2.new(62, -62), Vector2.new(205, -205), Vector2.new(-300, 105), Vector2.new(335, 245), Vector2.new(-60, -150) }) do
		buildBambu(folder, "RumpunBambu" .. i, p.X, p.Y, config, 700 + i)
	end
	return folder
end

--------------------------------------------------------------------------------
-- 15. GRAND PIANO STAGE (full 88 keys, A0 - C8)
-- Concert grand on a carved andesite stage beside the joglo, the pianist
-- facing west into the sunset. Built like a real grand:
--   * piano-black gloss case following a true grand outline (straight bass
--     side, S-curved bentside, round tail) with the lid propped open on the
--     treble side, golden cast-iron plate, spruce soundboard and strings
--   * 52 ivory + 36 ebony keys in the real 2-3 layout (layout rewritten
--     from the Papiano keyboard model), key slip, cheek blocks, fallboard,
--     music desk, three tapered legs with brass casters, lyre + 3 pedals
--   * an upholstered bench whose seat opens the on-screen 88-key keyboard
-- Every key is a playable part (ClickDetector + Note attribute) driven by
-- Main.server.luau; the sound comes from PianoNotes.resolve.
--------------------------------------------------------------------------------
local PianoNotesModule = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("PianoNotes"))

local GLOSS = Color3.fromRGB(14, 14, 16)
-- Case colour: deep walnut-rosewood with a gloss finish (warm under the golden-hour sun)
local CASE = Color3.fromRGB(70, 34, 24)
local IVORY = Color3.fromRGB(246, 240, 226)
local EBONY = Color3.fromRGB(20, 18, 18)
local BRASS = Color3.fromRGB(206, 164, 78)
local PLATE = Color3.fromRGB(176, 136, 60)
local SPRUCE = Color3.fromRGB(214, 176, 118)
local STRING = Color3.fromRGB(200, 196, 188)

local function gloss(p: BasePart): BasePart
	p.Reflectance = 0.14
	return p
end

local function buildGrandPiano(parent: Instance, origin: CFrame)
	-- Real-world proportions at Roblox scale (an avatar is ~5 studs tall):
	-- keyboard 52 x 0.16 = 8.3 studs wide, case ~9 x 10.5 studs, key tops at
	-- 2.7 studs so a seated avatar's hands are at key height. Local frame:
	-- the pianist sits at -Z facing +Z, bass (low notes) on their left = +X.
	local piano = Instance.new("Model")
	piano.Name = "GrandPiano"
	piano.Parent = parent
	local function at(x: number, y: number, z: number): CFrame
		return origin * CFrame.new(x, y, z)
	end

	local KW = 0.16
	local KEYS_W = PianoNotesModule.WhiteCount * KW
	local CHEEK = 0.32
	local W = KEYS_W + CHEEK * 2
	local L = 10.5
	local RIM_BOTTOM, RIM_TOP = 2.05, 3.0
	local KEY_TOP = 2.72
	local TAIL_R = 1.6
	local STRAIGHT = 2.2

	-- grand outline in plan view (x = treble -> bass after the mirror below)
	local function bentX(t: number): number
		return W / 2 - (W - TAIL_R * 2) * (0.5 - 0.5 * math.cos(math.pi * t))
	end
	local outline: { Vector2 } = { Vector2.new(W / 2, 0), Vector2.new(W / 2, STRAIGHT) }
	for i = 1, 18 do
		local t = i / 18
		table.insert(outline, Vector2.new(bentX(t), STRAIGHT + t * (L - STRAIGHT - TAIL_R)))
	end
	local tc = Vector2.new(-W / 2 + TAIL_R, L - TAIL_R)
	for i = 1, 10 do
		local ang = (i / 10) * math.pi
		table.insert(outline, tc + Vector2.new(math.cos(ang) * TAIL_R, math.sin(ang) * TAIL_R))
	end
	table.insert(outline, Vector2.new(-W / 2, 0))
	for i, v in ipairs(outline) do
		outline[i] = Vector2.new(-v.X, v.Y) -- straight long side on the bass (+X) side
	end
	local function backZ(xm: number): number
		local x = -xm
		if x <= -W / 2 + TAIL_R * 2 then
			return L - TAIL_R + math.sqrt(math.max(0, TAIL_R ^ 2 - (x - tc.X) ^ 2))
		end
		local u = math.clamp(1 - 2 * (W / 2 - x) / (W - TAIL_R * 2), -1, 1)
		return STRAIGHT + (math.acos(u) / math.pi) * (L - STRAIGHT - TAIL_R)
	end

	-- rim + brass moulding
	for i = 1, #outline - 1 do
		local p, q = outline[i], outline[i + 1]
		local seg = (q - p).Magnitude
		if seg > 0.01 then
			local mid = (p + q) / 2
			local look = CFrame.lookAt(Vector3.new(mid.X, 0, mid.Y), Vector3.new(q.X, 0, q.Y))
			gloss(createPart(piano, "Rim", Vector3.new(0.12, RIM_TOP - RIM_BOTTOM, seg + 0.04), origin * look * CFrame.new(0, (RIM_TOP + RIM_BOTTOM) / 2, 0), Enum.Material.SmoothPlastic, CASE))
			createPart(piano, "RimLine", Vector3.new(0.13, 0.04, seg + 0.04), origin * look * CFrame.new(0, RIM_BOTTOM + 0.05, 0), Enum.Material.Metal, BRASS, false)
		end
	end
	-- bottom, soundboard, plate, strings (strips across x)
	local strip = 0.3
	for x = -W / 2 + strip / 2, W / 2 - strip / 2, strip do
		local z1 = backZ(x) - 0.05
		gloss(createPart(piano, "Bottom", Vector3.new(strip + 0.01, 0.1, z1), at(x, RIM_BOTTOM + 0.05, z1 / 2), Enum.Material.SmoothPlastic, CASE))
		createPart(piano, "Soundboard", Vector3.new(strip + 0.01, 0.04, math.max(z1 - 1.15, 0.1)), at(x, 2.62, 1.15 + (z1 - 1.15) / 2), Enum.Material.Wood, SPRUCE, false)
	end
	createPart(piano, "PlateFront", Vector3.new(W - 0.3, 0.1, 0.8), at(0, 2.76, 0.7), Enum.Material.Metal, PLATE, false)
	for i, xs in ipairs({ -0.36, -0.1, 0.12, 0.3 }) do
		local x0 = -xs * W
		local z1 = backZ(x0) - 0.4
		createPart(piano, "PlateStrut" .. i, Vector3.new(0.16, 0.08, z1 - 1.1), at(x0, 2.74, 1.1 + (z1 - 1.1) / 2), Enum.Material.Metal, PLATE, false)
	end
	for x = -W / 2 + 0.3, W / 2 - 0.3, 0.12 do
		local z1 = backZ(x) - 0.3
		if z1 > 1.6 then
			local st = createPart(piano, "String", Vector3.new(0.015, 0.015, z1 - 1.05), at(x, 2.69, 1.05 + (z1 - 1.05) / 2), Enum.Material.Metal, STRING, false)
			st.CastShadow = false
			st.CanQuery = false
		end
	end

	-- lid on the bass-side hinge, propped open on the treble side
	local hinge = origin * CFrame.new(W / 2, RIM_TOP + 0.02, 0) * CFrame.Angles(0, 0, -math.rad(32))
	for x = -W / 2 + strip / 2, W / 2 - strip / 2, strip do
		local z0, z1 = 0.95, backZ(x)
		gloss(createPart(piano, "Lid", Vector3.new(strip + 0.01, 0.06, z1 - z0), hinge * CFrame.new(x - W / 2, 0, z0 + (z1 - z0) / 2), Enum.Material.SmoothPlastic, CASE))
	end
	local propBase = at(-(W / 2 - 1.2), RIM_TOP, 4.6).Position
	local propTop = (hinge * CFrame.new(-(W / 2 - 1.2) - W / 2 + 0.4, -0.04, 4.6)).Position
	createPart(piano, "LidProp", Vector3.new(0.06, 0.06, (propTop - propBase).Magnitude), CFrame.lookAt((propBase + propTop) / 2, propTop), Enum.Material.SmoothPlastic, CASE, false)
	gloss(createPart(piano, "LidFront", Vector3.new(W, 0.06, 0.95), at(0, RIM_TOP + 0.03, 0.48), Enum.Material.SmoothPlastic, CASE))
	gloss(createPart(piano, "MusicDesk", Vector3.new(3.4, 0.85, 0.05), at(0, RIM_TOP + 0.45, 0.5) * CFrame.Angles(math.rad(-14), 0, 0), Enum.Material.SmoothPlastic, CASE))
	createPart(piano, "MusicLedge", Vector3.new(3.4, 0.05, 0.14), at(0, RIM_TOP + 0.08, 0.42), Enum.Material.Metal, BRASS, false)

	-- keybed, slip, cheeks, fallboard, felt
	gloss(createPart(piano, "Keybed", Vector3.new(W, 0.14, 1.6), at(0, KEY_TOP - 0.26, -0.75), Enum.Material.SmoothPlastic, CASE))
	gloss(createPart(piano, "KeySlip", Vector3.new(KEYS_W + 0.02, 0.18, 0.05), at(0, KEY_TOP - 0.16, -1.55), Enum.Material.SmoothPlastic, CASE))
	for _, side in ipairs({ -1, 1 }) do
		gloss(createPart(piano, "CheekBlock", Vector3.new(CHEEK, 0.36, 1.6), at(side * (KEYS_W / 2 + CHEEK / 2), KEY_TOP - 0.02, -0.75), Enum.Material.SmoothPlastic, CASE))
	end
	gloss(createPart(piano, "Fallboard", Vector3.new(KEYS_W, 0.32, 0.05), at(0, KEY_TOP + 0.2, 0.08) * CFrame.Angles(math.rad(-12), 0, 0), Enum.Material.SmoothPlastic, CASE))
	createPart(piano, "Nameplate", Vector3.new(0.8, 0.05, 0.02), at(0, KEY_TOP + 0.18, 0.04) * CFrame.Angles(math.rad(-12), 0, 0), Enum.Material.Metal, BRASS, false)
	createPart(piano, "KeyFelt", Vector3.new(KEYS_W, 0.04, 0.08), at(0, KEY_TOP - 0.03, 0.02), Enum.Material.Fabric, Color3.fromRGB(128, 30, 36), false)

	-- the 88 keys (white 0.145 x 1.45, black 0.09 x 0.9, real proportions)
	local keyFolder = Instance.new("Folder")
	keyFolder.Name = "Keys"
	keyFolder.Parent = piano
	local left = -KEYS_W / 2
	for _, key in ipairs(PianoNotesModule.Keys) do
		local part: BasePart
		if key.Black then
			local x = -(left + key.WhiteIndex * KW + key.Shift * KW)
			part = gloss(createPart(keyFolder, "PlayableKey_" .. key.Name, Vector3.new(0.092, 0.12, 0.9), at(x, KEY_TOP + 0.04, -0.35), Enum.Material.SmoothPlastic, EBONY))
		else
			local x = -(left + (key.WhiteIndex - 0.5) * KW)
			part = createPart(keyFolder, "PlayableKey_" .. key.Name, Vector3.new(KW - 0.012, 0.11, 1.45), at(x, KEY_TOP - 0.055, -0.78), Enum.Material.SmoothPlastic, IVORY)
		end
		part:SetAttribute("Note", key.Name)
		part:SetAttribute("Black", key.Black)
		part.CanQuery = true
		local click = Instance.new("ClickDetector")
		click.MaxActivationDistance = 18
		click.Parent = part
	end

	-- legs, casters, lyre, pedals
	for i, p in ipairs({ Vector2.new(W / 2 - 0.45, 0.8), Vector2.new(-W / 2 + 0.45, 0.8), Vector2.new(W / 2 - 1.8, L - 2.0) }) do
		gloss(createPart(piano, "LegBlock" .. i, Vector3.new(0.5, 0.18, 0.5), at(p.X, RIM_BOTTOM - 0.09, p.Y), Enum.Material.SmoothPlastic, CASE))
		gloss(createCylinder(piano, "Leg" .. i, RIM_BOTTOM - 0.35, 0.38, at(p.X, (RIM_BOTTOM - 0.18) / 2 + 0.12, p.Y) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.SmoothPlastic, CASE))
		createCylinder(piano, "Cuff" .. i, 0.1, 0.32, at(p.X, 0.16, p.Y) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Metal, BRASS)
		local caster = createPart(piano, "Caster" .. i, Vector3.new(0.18, 0.18, 0.18), at(p.X, 0.09, p.Y), Enum.Material.Metal, BRASS)
		caster.Shape = Enum.PartType.Ball
	end
	for _, sx in ipairs({ -0.2, 0.2 }) do
		gloss(createPart(piano, "LyreBar", Vector3.new(0.07, 1.55, 0.1), at(sx, 1.15, 1.0), Enum.Material.SmoothPlastic, CASE))
	end
	gloss(createPart(piano, "LyreBox", Vector3.new(0.75, 0.2, 0.3), at(0, 0.28, 1.0), Enum.Material.SmoothPlastic, CASE))
	for i, px in ipairs({ -0.2, 0, 0.2 }) do
		createPart(piano, "Pedal" .. i, Vector3.new(0.09, 0.03, 0.32), at(px, 0.26, 0.72), Enum.Material.Metal, BRASS)
	end

	-- bench at seat height for an avatar
	local benchZ = -2.7
	gloss(createPart(piano, "BenchBase", Vector3.new(3.0, 0.22, 1.2), at(0, 1.45, benchZ), Enum.Material.SmoothPlastic, CASE))
	for _, bx in ipairs({ -1.3, 1.3 }) do
		for _, bz in ipairs({ -0.45, 0.45 }) do
			gloss(createPart(piano, "BenchLeg", Vector3.new(0.14, 1.36, 0.14), at(bx, 0.68, benchZ + bz), Enum.Material.SmoothPlastic, CASE))
		end
	end
	local seat = Instance.new("Seat")
	seat.Name = "PianoBench_Seat"
	seat.Size = Vector3.new(2.9, 0.22, 1.1)
	seat.CFrame = at(0, 1.66, benchZ) * CFrame.Angles(0, math.pi, 0)
	seat.Material = Enum.Material.Fabric
	seat.Color = Color3.fromRGB(46, 34, 30)
	seat.Anchored = true
	seat.Parent = piano
	seat:SetAttribute("SeatingType", "PianoBench")

	-- 3D voice pool
	local pool = Instance.new("Folder")
	pool.Name = "NoteSoundPool"
	pool.Parent = piano
	local emitter = createPart(piano, "SoundEmitter", Vector3.new(0.5, 0.5, 0.5), at(0, 2.9, 3.5), Enum.Material.SmoothPlastic, CASE, false)
	emitter.Transparency = 1
	emitter.CanQuery = false
	for i = 1, 24 do
		local snd = Instance.new("Sound")
		snd.Name = "Voice" .. i
		snd.RollOffMode = Enum.RollOffMode.InverseTapered
		snd.RollOffMinDistance = 14
		snd.RollOffMaxDistance = 140
		snd.Parent = emitter
		local ref = Instance.new("ObjectValue")
		ref.Name = "Voice" .. i
		ref.Value = snd
		ref.Parent = pool
	end
	local reverb = Instance.new("ReverbSoundEffect")
	reverb.DecayTime = 2.0
	reverb.WetLevel = -8
	reverb.Parent = emitter
	return piano
end

local function buildPianoStage(parent: Instance, config: any)
	local stage = Instance.new("Model")
	stage.Name = "PianoStage"
	stage.Parent = parent
	local cath = config.POSITIONS.Cathedral
	local sx, sz = cath.X, cath.Z - 33
	local radius = 10
	local g = footGroundY(sx, sz, radius * 0.7, radius * 0.7, config)
	local hi = -math.huge
	local lo = math.huge
	for k = 0, 11 do
		local a = k / 12 * math.pi * 2
		local y = rayGroundY(sx + math.cos(a) * radius, sz + math.sin(a) * radius, config)
		hi = math.max(hi, y)
		lo = math.min(lo, y)
	end
	local top = math.max(g, hi) + 1.2
	local depth = top - (lo - 1.5)
	-- cut any terrain that would poke through the stage
	workspace.Terrain:FillBlock(CFrame.new(sx, top + 6, sz), Vector3.new(radius * 2 + 4, 12, radius * 2 + 4), Enum.Material.Air)

	createCylinder(stage, "Undak", depth - 0.8, (radius + 1.8) * 2, CFrame.new(sx, top - 0.8 - (depth - 0.8) / 2, sz) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Slate, JAVA.AndesiteDark)
	createCylinder(stage, "Panggung", depth, radius * 2, CFrame.new(sx, top - depth / 2, sz) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Slate, JAVA.Andesite)
	createCylinder(stage, "Lis", 0.35, radius * 2 + 0.3, CFrame.new(sx, top - 0.55, sz) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Brick, Color3.fromRGB(150, 72, 50))
	createCylinder(stage, "Lantai", 0.06, radius * 2 - 3, CFrame.new(sx, top + 0.03, sz) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Wood, Color3.fromRGB(120, 82, 52))

	-- stone lanterns (dian) around the rim, leaving the west view open
	for k = 0, 5 do
		local a = math.rad(70 + k * 44)
		local lx, lz = sx + math.cos(a) * (radius - 1.1), sz + math.sin(a) * (radius - 1.1)
		local f = CFrame.new(lx, top, lz)
		createPart(stage, "DianAlas", Vector3.new(1.6, 0.6, 1.6), f * CFrame.new(0, 0.3, 0), Enum.Material.Slate, JAVA.AndesiteDark)
		createPart(stage, "DianTiang", Vector3.new(0.8, 2.6, 0.8), f * CFrame.new(0, 1.9, 0), Enum.Material.Slate, JAVA.Andesite)
		local glow = createPart(stage, "DianApi", Vector3.new(1.0, 0.9, 1.0), f * CFrame.new(0, 3.65, 0), Enum.Material.Neon, JAVA.Brass, false)
		glow.Color = Color3.fromRGB(255, 196, 120)
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 188, 110)
		light.Brightness = 1.4
		light.Range = 16
		light.Parent = glow
		createPart(stage, "DianAtap", Vector3.new(1.7, 0.5, 1.7), f * CFrame.new(0, 4.35, 0), Enum.Material.Slate, JAVA.AndesiteDark)
	end

	-- pianist faces west (into the sunset); piano body extends away from them
	local yaw = -math.pi / 2
	local forward = Vector3.new(-1, 0, 0)
	local originPos = Vector3.new(sx, top + 0.06, sz) - forward * 4.6
	buildGrandPiano(stage, CFrame.new(originPos) * CFrame.Angles(0, yaw, 0))
	return stage
end

local function buildDecorProps(parent: Instance, config: any)
	local folder = Instance.new("Folder")
	folder.Name = "DecorProps"
	folder.Parent = parent

	local interactive = parent:FindFirstChild("InteractiveLandmarks")
	if not interactive then
		interactive = Instance.new("Folder")
		interactive.Name = "InteractiveLandmarks"
		interactive.Parent = parent
	end

	-- Grand piano stage (built before props so they keep clear of it)
	buildPianoStage(interactive, config)


	-- Props must stand on the terrain, never on a prop grounded before them
	-- (a stacked hay bale would otherwise raycast the bale below it).
	decorRayParams.FilterType = Enum.RaycastFilterType.Exclude
	decorRayParams.FilterDescendantsInstances = { folder, interactive }

	-- A. Windmill farmstead --------------------------------------------------
	buildWell(folder, "FarmWell", -248, 44.5, config)
	buildPicnicTable(folder, "FarmPicnic", -236, 44.2, 0.06, config)
	buildDecorBench(folder, "FarmBench", -253, 49.5, math.pi / 2, config, 5.8)
	buildHayBale(folder, "FarmHayA", -253.4, 53.6, 0.16, config)
	buildHayBale(folder, "FarmHayB", -254.5, 56, -0.1, config)
	buildHayBale(folder, "FarmHayTop", -253.95, 54.8, 1.48, config, 1.58)
	buildBarrel(folder, "FarmBarrelA", -256.2, 52.9, config)
	buildBarrel(folder, "FarmBarrelB", -257.4, 55.1, config)
	buildCrate(folder, "FarmCrate", -256.5, 58.5, 0.18, config)
	buildScarecrow(folder, "FarmScarecrow", -224, 52, math.rad(-28), config)
	buildCampfire(folder, "FarmFire", -248, 75.5, config)
	buildDecorBench(folder, "FarmFireBench", -252.5, 69.5, math.pi, config)
	buildLanternPost(folder, "FarmLanternW", -244.5, 72.5, 0, config, true)
	buildLanternPost(folder, "FarmLanternE", -235, 73.5, math.pi, config, true)
	buildCrate(folder, "FarmCrateDoor", -243, 76, -0.34, config)

	-- B. Highland vista rest stop -------------------------------------------
	buildGubug(folder, "VistaGubug", 50, -306, 0.06, config)
	-- faces south over the island like the rest of the vista stop (it faced the north edge)
	buildTreeSwing(interactive, "VistaSwing", 26, -296, math.pi + 0.04, config)
	buildBirdhouse(folder, "VistaBirdhouse", 18, -308, 0.5, config)
	buildDecorBench(folder, "VistaBench", 32, -323, math.pi, config)
	buildLanternPost(folder, "VistaLantern", 44, -300, math.rad(120), config, true)
	buildPlanter(folder, "VistaPlanter", 54, -316, 0.2, config)

	-- C. Lakeside beach lounge ----------------------------------------------
	buildBeachBlanket(folder, "BeachBlanket", 121, 172, 0.12, config)
	buildDecorBench(folder, "BeachBench", 139, 171, -math.pi / 2, config)
	buildLanternPost(folder, "BeachLantern", 143, 163, math.rad(-30), config, true)

	-- D. Pavilion garden ----------------------------------------------------
	buildDecorBench(folder, "PavBenchA", 241, 35, math.pi, config)
	buildDecorBench(folder, "PavBenchB", 244, 44, math.pi, config)
	buildPlanter(folder, "PavPlanterA", 238, 26, -0.3, config)
	buildPlanter(folder, "PavPlanterB", 238, 44, 1.2, config)
	buildLanternPost(folder, "PavLantern", 234, 35, math.rad(90), config, true)

	-- E. Ancient ruins courtyard --------------------------------------------
	buildDecorBench(folder, "RuinsBenchA", 146, -296, math.pi / 2, config)
	buildDecorBench(folder, "RuinsBenchB", 100, -296, -math.pi / 2, config)
	buildDecorBench(folder, "RuinsBenchC", 120, -308, math.pi, config) -- faces the altar, not away from it
	buildBrazier(folder, "RuinsBrazier", 146, -290, config)
	buildLanternPost(folder, "RuinsLantern", 136, -296, math.rad(-60), config, true)
	buildAncientUrn(folder, "RuinsUrnA", 100, -310, 0.4, config)
	buildAncientUrn(folder, "RuinsUrnB", 142, -306, 1.1, config)

	-- F. Cathedral overlook -------------------------------------------------
	buildDecorBench(folder, "CathedralBenchA", 256, -72, math.pi, config)
	buildDecorBench(folder, "CathedralBenchB", 284, -72, math.pi, config)
	buildLanternPost(folder, "CathedralLanternA", 266, -72, math.rad(20), config, true)
	buildLanternPost(folder, "CathedralLanternB", 274, -72, math.rad(160), config, true)
	buildPlanter(folder, "CathedralPlanter", 270, -68.5, 0, config)

	-- G. Seats on the landmarks themselves --------------------------------
	buildLandmarkSeating(parent, folder, interactive, config)

	return folder
end

--------------------------------------------------------------------------------
-- 13. TIDY-UP: path stepping stones that ended up under a building (e.g. the
--     stone that sat inside the cathedral footprint) are removed.
--------------------------------------------------------------------------------
local NON_BLOCKING = { FloatingSkyIslands = true, DistantMountains = true, WhiteDwarfSun = true }

local function removeCoveredPathStones(worldFolder: Instance, structFolder: Instance)
	local details = worldFolder:FindFirstChild("TerrainDetails")
	local paths = details and details:FindFirstChild("StonePaths")
	if not paths then
		return
	end
	local blockers = {}
	for _, child in ipairs(structFolder:GetChildren()) do
		if not NON_BLOCKING[child.Name] then
			table.insert(blockers, child)
		end
	end
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = blockers
	task.wait() -- let the new structure parts register for spatial queries
	for _, stone in ipairs(paths:GetChildren()) do
		if stone:IsA("BasePart") and string.sub(stone.Name, 1, 14) == "SteppingStone_" then
			local probeSize = Vector3.new(stone.Size.X + 1.0, stone.Size.Y * 0.7, stone.Size.Z * 0.7)
			if #workspace:GetPartBoundsInBox(stone.CFrame, probeSize, params) > 0 then
				stone:Destroy()
			end
		end
	end
end
--------------------------------------------------------------------------------
-- MASTER BUILD METHOD
--------------------------------------------------------------------------------
function Structures.build(worldFolder: Instance, config: any)
	local structFolder = Instance.new("Folder")
	structFolder.Name = "Structures"
	structFolder.Parent = worldFolder

	-- Ancient Javanese setting: windmill, cathedral, Greek ruins and the
	-- Chinese pavilion are no longer built (see buildJavaneseWorld).
	buildSpawnShrine(structFolder, config)
	buildWoodenBridge(structFolder, config)
	buildLakesideStructures(structFolder, config)
	-- Floating sky islands and the ring of distant mountain wedges were removed
	-- on owner request (they stood in the sea / hung in the sky out of place).
	buildWhiteDwarfSun(structFolder, config)
	buildJavaneseWorld(structFolder, config)
	buildDecorProps(structFolder, config)
	removeCoveredPathStones(worldFolder, structFolder)
end

return Structures
