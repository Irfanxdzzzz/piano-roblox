--!strict
--[[
	TerrainBuilder.luau
	Revision 2: Smooth 3D Terrain & HD Realistic Water
	- Generates Roblox SMOOTH TERRAIN (Workspace.Terrain voxels) at resolution 4
	  via chunked WriteVoxels from the continuous multi-scale heightfield.
	- Replaces stacked part blocks with native smooth voxel terrain.
	- Assigns terrain materials by height, slope, moisture, and path proximity:
	  * Grass on gentle lowlands and rolling hills (Terrain.Decoration = true)
	  * Sand on lakebed, riverbed, and shorelines
	  * Rock / Slate on steep slopes, cliffs, and high ridges
	  * Ground along worn footpaths
	  * Water filling the carved lake basin and river channel up to WaterLevel
	- Smooth terrain blends material edges natively (Color & Material Blending).
	- Tunes Workspace.Terrain water properties for a realistic golden-hour look:
	  high WaterReflectance (~0.88), moderate waves, warm sunset-tinted WaterColor.
]]

local Workspace = game:GetService("Workspace")

local TerrainBuilder = {}

-- Utility: smooth hermite interpolation (smoothstep)
local function smoothstep(edge0: number, edge1: number, x: number): number
	local t = math.clamp((x - edge0) / (edge1 - edge0), 0, 1)
	return t * t * (3 - 2 * t)
end

-- Helper to instantiate anchored parts for decorative shoreline rocks / stepping stones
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

local function createDisc(
	parent: Instance,
	name: string,
	radius: number,
	height: number,
	position: Vector3,
	material: Enum.Material,
	color: Color3
): Part
	local disc = Instance.new("Part")
	disc.Name = name
	disc.Shape = Enum.PartType.Cylinder
	disc.Size = Vector3.new(height, radius * 2, radius * 2)
	disc.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90))
	disc.Material = material
	disc.Color = color
	disc.Anchored = true
	disc.CanCollide = true
	disc.CanTouch = false
	disc.TopSurface = Enum.SurfaceType.Smooth
	disc.BottomSurface = Enum.SurfaceType.Smooth
	disc.Parent = parent
	return disc
end

--------------------------------------------------------------------------------
-- 1. RIVER WAYPOINTS & DISTANCE FUNCTION
--------------------------------------------------------------------------------
local RIVER_WAYPOINTS = {
	Vector3.new(120, 8.0, 70),   -- Lake outlet
	Vector3.new(70, 8.0, 30),
	Vector3.new(20, 8.0, 0),
	Vector3.new(-40, 8.0, -15),  -- Under the Wooden Bridge!
	Vector3.new(-110, 8.0, -30),
	Vector3.new(-190, 8.0, -25),
	Vector3.new(-280, 8.0, -38),
	Vector3.new(-380, 8.0, -30),
	Vector3.new(-490, 8.0, -42), -- Western valley exit
}

-- Computes minimum distance from (x, z) to the piecewise river center line
local function getDistanceToRiver(x: number, z: number): number
	local minDistSq = math.huge
	local p = Vector2.new(x, z)

	for i = 1, #RIVER_WAYPOINTS - 1 do
		local p1 = Vector2.new(RIVER_WAYPOINTS[i].X, RIVER_WAYPOINTS[i].Z)
		local p2 = Vector2.new(RIVER_WAYPOINTS[i + 1].X, RIVER_WAYPOINTS[i + 1].Z)
		local seg = p2 - p1
		local lenSq = seg:Dot(seg)
		local t = if lenSq > 0 then math.clamp((p - p1):Dot(seg) / lenSq, 0, 1) else 0
		local proj = p1 + seg * t
		local distSq = (p - proj):Dot(p - proj)
		if distSq < minDistSq then
			minDistSq = distSq
		end
	end

	return math.sqrt(minDistSq)
end

-- Computes distance to lake center and normalized radial distance
local function getLakeInfo(x: number, z: number, config: any): (number, number)
	local lPos = config.POSITIONS.LakeCenter
	local rx = config.POSITIONS.LakeRadiusX
	local rz = config.POSITIONS.LakeRadiusZ

	local dx = (x - lPos.X) / rx
	local dz = (z - lPos.Z) / rz
	local normDist = math.sqrt(dx * dx + dz * dz)
	local euclideanDist = math.sqrt((x - lPos.X) ^ 2 + (z - lPos.Z) ^ 2)
	return normDist, euclideanDist
end

-- Signed distance (studs) from (x, z) to the island shoreline band: large
-- inland, ~0 at the outer coast, negative out at sea. Rounded corners plus a
-- little noise keep the coast from looking like a rectangle.
local function getCoastDistance(x: number, z: number, config: any): number
	local b = config.BOUNDS
	local island = config.ISLAND
	local ex = math.min(x - b.MinX, b.MaxX - x)
	local ez = math.min(z - b.MinZ, b.MaxZ - z)
	if not island then
		return math.min(ex, ez)
	end
	local r = island.CornerRadius
	local edge: number
	if ex < r and ez < r then
		edge = r - math.sqrt((r - ex) ^ 2 + (r - ez) ^ 2)
	else
		edge = math.min(ex, ez)
	end
	return edge + math.noise(x * 0.011, z * 0.011, 13.7) * island.CoastNoise
end

--------------------------------------------------------------------------------
-- 2. PATH NODES & DISTANCE TO PATHS
--------------------------------------------------------------------------------
local PATH_NODES = {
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
	-- Stepping Path up to Old Cathedral Terrace
	Vector3.new(235, 18.0, 10),
	Vector3.new(250, 26.0, -30),
	Vector3.new(260, 33.0, -65),
	Vector3.new(266, 38.0, -90),
	-- Connecting trail from Highland Ridge to Cathedral
	Vector3.new(120, 28.0, -135),
	Vector3.new(180, 32.0, -120),
	Vector3.new(230, 36.0, -110),
	Vector3.new(-10, 12.5, -45),
	Vector3.new(25, 16.0, -90),
	Vector3.new(50, 24.0, -150),
	Vector3.new(80, 36.0, -210),
	Vector3.new(110, 48.0, -260),
}

-- Footpaths follow ROUTES (chains of PATH_NODES) as continuous lines, so the
-- worn-earth trail actually links spawn, bridge, village, lake, joglo and
-- candi instead of appearing as separate blotches around each node.
local BRIDGE_NORTH = Vector3.new(-40, 11, -38)
local ROUTES: { { Vector3 } } = {}
do
	local function route(...: any)
		local pts = {}
		for _, v in ipairs({ ... }) do
			table.insert(pts, if typeof(v) == "Vector3" then v else PATH_NODES[v])
		end
		table.insert(ROUTES, pts)
	end
	route(1, 2, 3, 4) -- spawn trail down to the bridge
	route(4, 5, 6, 7, 8) -- bridge to the village farm on the knoll
	route(3, 9, 10, 11, 12) -- meadow to the lakeside dock
	route(12, 13, 14) -- along the shore to the pendopo
	route(14, 15, 16, 17, 18) -- up to the joglo terrace
	route(18, 21, 20, 19) -- joglo along the highland ridge
	route(BRIDGE_NORTH, 22, 23, 24, 25, 26) -- across the bridge up to the candi
	route(24, 19) -- link between the two highland trails
end

local function getDistanceToPaths(x: number, z: number): number
	local best = math.huge
	for _, pts in ipairs(ROUTES) do
		for i = 1, #pts - 1 do
			local ax, az = pts[i].X, pts[i].Z
			local bx, bz = pts[i + 1].X, pts[i + 1].Z
			local dx, dz = bx - ax, bz - az
			local lenSq = dx * dx + dz * dz
			local t = if lenSq > 0 then math.clamp(((x - ax) * dx + (z - az) * dz) / lenSq, 0, 1) else 0
			local px, pz = ax + dx * t, az + dz * t
			local dSq = (x - px) ^ 2 + (z - pz) ^ 2
			if dSq < best then
				best = dSq
			end
		end
	end
	-- a little noise so the trail edge meanders instead of being ruler-straight
	return math.sqrt(best) + math.noise(x * 0.09, z * 0.09, 2.2) * 1.1
end

--------------------------------------------------------------------------------
-- 3. MULTI-SCALE HEIGHT FUNCTION (Layered Noise + Zone Relief)
--------------------------------------------------------------------------------
function TerrainBuilder.getHeight(x: number, z: number, config: any): number
	-- A. Multi-scale layered noise for natural rolling relief
	local macro = math.noise(x * 0.0035, z * 0.0035, 1.23) * 19.0
	local medium = math.noise(x * 0.012, z * 0.012, 4.56) * 9.5
	local micro = math.noise(x * 0.038, z * 0.038, 7.89) * 2.8

	local h = 13.5 + macro + medium + micro

	-- B. Zone C: Highland Ridge (North / North-East)
	if z < -80 and x > -220 then
		local highlandAlpha = smoothstep(-80, -320, z) * smoothstep(-220, 50, x)
		local highlandRidge = math.abs(math.noise(x * 0.008, z * 0.008, 9.12)) * 14.0
		h = h + highlandAlpha * (30.0 + highlandRidge)
	end

	-- Additional rugged high vista ridge in far northwest
	if z < -240 and x < -80 then
		local nwRidgeAlpha = smoothstep(-240, -380, z) * smoothstep(0, -200, x)
		h = h + nwRidgeAlpha * 24.0
	end

	-- C. Zone A: Landmark Hills
	-- Spawn Viewpoint Ridge (South: around 0, 260)
	local spPos = config.POSITIONS.SpawnHill
	local distSpawn = math.sqrt((x - spPos.X) ^ 2 + (z - spPos.Z) ^ 2)
	if distSpawn < 95 then
		local spAlpha = 1.0 - smoothstep(0, 95, distSpawn)
		h = h + spAlpha * 34.0
	end

	-- Gentle Windmill Knoll (West: around -240, 60)
	local wmPos = config.POSITIONS.Windmill
	local distWindmill = math.sqrt((x - wmPos.X) ^ 2 + (z - wmPos.Z) ^ 2)
	if distWindmill < 80 then
		local wmAlpha = 1.0 - smoothstep(0, 80, distWindmill)
		h = h + wmAlpha * 26.0
	end

	-- Rolling knolls in the southern and western meadows
	local knoll1 = math.max(0, 1 - math.sqrt((x + 130) ^ 2 + (z - 170) ^ 2) / 60)
	local knoll2 = math.max(0, 1 - math.sqrt((x + 320) ^ 2 + (z - 120) ^ 2) / 65)
	local knoll3 = math.max(0, 1 - math.sqrt((x - 140) ^ 2 + (z + 140) ^ 2) / 55)
	h = h + (knoll1 ^ 2) * 14.0 + (knoll2 ^ 2) * 12.0 + (knoll3 ^ 2) * 10.0

	-- D. Zone B: Lake Basin Depression (Carved below water level 8.0)
	local normLakeDist, _ = getLakeInfo(x, z, config)
	if normLakeDist < 1.35 then
		local lakeDepressAlpha = 1.0 - smoothstep(0.75, 1.35, normLakeDist)
		local targetLakeFloor = 2.5 + math.noise(x * 0.02, z * 0.02, 3.21) * 1.5
		h = h * (1.0 - lakeDepressAlpha) + targetLakeFloor * lakeDepressAlpha
	end

	-- E. River Channel Carving (Carved below water level 8.0)
	local distRiver = getDistanceToRiver(x, z)
	if distRiver < 22 and normLakeDist >= 1.0 then
		local riverDepressAlpha = 1.0 - smoothstep(6, 22, distRiver)
		local riverFloor = 3.5 + math.noise(x * 0.03, z * 0.03, 5.43) * 1.0
		h = h * (1.0 - riverDepressAlpha) + riverFloor * riverDepressAlpha
	end

	-- F. Flattening Pads under Key Structures (Smooth hermite pads in the terrain surface itself)
	local pads = {
		-- Spawn Terrace Pad
		{ Pos = Vector2.new(spPos.X, spPos.Z), TargetY = 51.5, InnerR = 18, OuterR = 32 },
		-- Windmill Plaza Pad
		{ Pos = Vector2.new(wmPos.X, wmPos.Z), TargetY = 41.5, InnerR = 16, OuterR = 28 },
		-- Wooden Bridge Approach Pads (North & South)
		{ Pos = Vector2.new(config.POSITIONS.Bridge.X, config.POSITIONS.Bridge.Z + 18), TargetY = 11.2, InnerR = 9, OuterR = 18 },
		{ Pos = Vector2.new(config.POSITIONS.Bridge.X, config.POSITIONS.Bridge.Z - 18), TargetY = 11.2, InnerR = 9, OuterR = 18 },
		-- Ancient Ruins Dais & Courtyard
		{ Pos = Vector2.new(config.POSITIONS.Ruins.X, config.POSITIONS.Ruins.Z), TargetY = 49.5, InnerR = 28, OuterR = 48 },
		-- Ruins Watchtower Vista Terrace
		{ Pos = Vector2.new(config.POSITIONS.RuinsWatchtower.X, config.POSITIONS.RuinsWatchtower.Z), TargetY = 59.5, InnerR = 15, OuterR = 28 },
		-- Lakeside Dock Base
		{ Pos = Vector2.new(config.POSITIONS.LakesideDock.X, config.POSITIONS.LakesideDock.Z), TargetY = 8.8, InnerR = 12, OuterR = 22 },
		-- Lakeside Pavilion Bluff
		{ Pos = Vector2.new(config.POSITIONS.LakesidePavilion.X, config.POSITIONS.LakesidePavilion.Z), TargetY = 12.2, InnerR = 15, OuterR = 26 },
		-- Old Cathedral Scenic Terrace (East Highland edge overlooking Lake)
		{ Pos = Vector2.new(config.POSITIONS.Cathedral.X, config.POSITIONS.Cathedral.Z), TargetY = 38.0, InnerR = 36, OuterR = 56 },
	}

	for _, pad in ipairs(pads) do
		local d = math.sqrt((x - pad.Pos.X) ^ 2 + (z - pad.Pos.Y) ^ 2)
		if d < pad.OuterR then
			local blend = 1.0 - smoothstep(pad.InnerR, pad.OuterR, d)
			h = h * (1.0 - blend) + pad.TargetY * blend
		end
	end

	-- G. Island coastline: the land slopes down into the surrounding sea over
	-- the outer CoastWidth studs (beaches on low ground, sea cliffs below the
	-- highlands) instead of ending in a vertical cut at the map bounds.
	local island = config.ISLAND
	if island then
		local coast = getCoastDistance(x, z, config)
		if coast < island.CoastWidth then
			local landAlpha = smoothstep(0, island.CoastWidth, coast)
			h = island.SeabedY + (h - island.SeabedY) * landAlpha
		end
	end

	return h
end

--------------------------------------------------------------------------------
-- 3b. REAL VOXEL SURFACE HEIGHT
-- The rendered smooth-terrain surface does not sit exactly on the analytic
-- heightfield (it was measured ~2 studs higher), which is why benches, steps
-- and stones placed with getHeight ended up sunk into the ground. Everything
-- that must stand ON the ground uses this terrain-only raycast instead.
-- Only valid after TerrainBuilder.build has written the voxels.
--------------------------------------------------------------------------------
local surfaceRayParams = RaycastParams.new()
surfaceRayParams.FilterType = Enum.RaycastFilterType.Include
surfaceRayParams.IgnoreWater = true
local surfaceRayReady = false

function TerrainBuilder.getSurfaceY(x: number, z: number, config: any): number
	if not surfaceRayReady then
		surfaceRayParams.FilterDescendantsInstances = { Workspace.Terrain }
		surfaceRayReady = true
	end
	local analytic = TerrainBuilder.getHeight(x, z, config)
	local hit = Workspace:Raycast(Vector3.new(x, analytic + 30, z), Vector3.new(0, -70, 0), surfaceRayParams)
	if hit then
		return hit.Position.Y
	end
	return analytic
end

--------------------------------------------------------------------------------
-- 4. TERRAIN MATERIAL ASSIGNMENT (Height, Slope, Moisture, Paths)
--------------------------------------------------------------------------------
function TerrainBuilder.getTerrainMaterial(
	x: number,
	z: number,
	height: number,
	config: any
): Enum.Material
	local waterLevel = config.POSITIONS.WaterLevel

	-- Estimate local slope from discrete directional derivatives
	local delta = 4.0
	local hX1 = TerrainBuilder.getHeight(x + delta, z, config)
	local hX0 = TerrainBuilder.getHeight(x - delta, z, config)
	local hZ1 = TerrainBuilder.getHeight(x, z + delta, config)
	local hZ0 = TerrainBuilder.getHeight(x, z - delta, config)

	local dhx = (hX1 - hX0) / (2 * delta)
	local dhz = (hZ1 - hZ0) / (2 * delta)
	local slope = math.sqrt(dhx * dhx + dhz * dhz)

	-- Distance to nearest water body (river or lake edge)
	local distRiver = getDistanceToRiver(x, z)
	local normLakeDist, _ = getLakeInfo(x, z, config)
	local distLakeEdge = math.abs(normLakeDist - 1.0) * 100.0
	if normLakeDist < 1.0 then
		distLakeEdge = 0
	end
	local distWater = math.min(distRiver, distLakeEdge)
	local hAboveWater = height - waterLevel

	-- 1. Shoreline & Submerged lake/river bed: Sand material
	if hAboveWater <= 0.0 then
		return Enum.Material.Sand
	elseif hAboveWater <= 2.8 and distWater <= 20.0 then
		return Enum.Material.Sand
	end

	-- 1b. Sea beaches along the island coast (steep coast stays rock below)
	if config.ISLAND and hAboveWater <= 3.5 and slope <= 0.5 and getCoastDistance(x, z, config) < config.ISLAND.CoastWidth + 12 then
		return Enum.Material.Sand
	end

	-- 2. Steep slopes and cliff precipices: Slate & Rock
	if slope > 0.65 then
		return Enum.Material.Slate
	elseif slope > 0.36 then
		return Enum.Material.Rock
	end

	-- 3. High elevation highland rocky peaks & crags
	if height > 52.0 and slope > 0.20 then
		return Enum.Material.Rock
	elseif height > 46.0 and slope > 0.16 then
		return Enum.Material.Slate
	end

	-- 4. Path proximity: Worn Ground blending into meadow
	local distPath = getDistanceToPaths(x, z)
	if distPath <= 3.4 and slope <= 0.42 and hAboveWater > 2.0 then
		return Enum.Material.Ground
	end

	-- 5. Gentle lowlands and rolling hills: Lush Grass
	-- (Terrain.Decoration = true grows procedural 3D animated grass blades natively)
	return Enum.Material.Grass
end

--------------------------------------------------------------------------------
-- 5. MASTER TERRAIN BUILDER METHOD
--------------------------------------------------------------------------------
function TerrainBuilder.build(worldFolder: Instance, config: any, rng: Random)
	local startTime = os.clock()

	local terrain = Workspace:FindFirstChildOfClass("Terrain")
	if not terrain then
		terrain = Workspace.Terrain
	end

	-- 1. Configure Terrain properties for Golden Hour & HD Water
	pcall(function()
		terrain.WaterColor = config.TERRAIN.WaterColor
		terrain.WaterReflectance = config.TERRAIN.WaterReflectance
		terrain.WaterTransparency = config.TERRAIN.WaterTransparency
		terrain.WaterWaveSize = config.TERRAIN.WaterWaveSize
		terrain.WaterWaveSpeed = config.TERRAIN.WaterWaveSpeed
	end)

	-- Clear any pre-existing terrain voxels for clean deterministic build
	terrain:Clear()

	----------------------------------------------------------------------------
	-- 2. PROCEDURAL SMOOTH TERRAIN GENERATION (Chunked WriteVoxels)
	----------------------------------------------------------------------------
	local bounds = config.BOUNDS
	local waterLevel = config.POSITIONS.WaterLevel
	local minY = config.TERRAIN.MinY
	local maxY = config.TERRAIN.MaxY
	local chunkSize = config.TERRAIN.ChunkSize -- 64 studs = 16 voxels
	local numY = math.floor((maxY - minY) / 4)  -- 24 voxels

	local chunksX = math.floor((bounds.MaxX - bounds.MinX) / chunkSize)
	local chunksZ = math.floor((bounds.MaxZ - bounds.MinZ) / chunkSize)
	local totalChunks = chunksX * chunksZ

	print(string.format("[Terrain] Generating smooth 3D terrain: %d chunks (%d voxels high)...", totalChunks, numY))

	-- Pre-allocate reusable 16x24x16 voxel buffers (zero per-chunk garbage collection)
	local sizeX, sizeY, sizeZ = 16, numY, 16
	local materials = table.create(sizeX)
	local occupancy = table.create(sizeX)
	for x = 1, sizeX do
		local matX = table.create(sizeY)
		local occX = table.create(sizeY)
		for y = 1, sizeY do
			matX[y] = table.create(sizeZ, Enum.Material.Air)
			occX[y] = table.create(sizeZ, 0)
		end
		materials[x] = matX
		occupancy[x] = occX
	end

	local chunkCount = 0
	local yieldInterval = 32

	for cx = 0, chunksX - 1 do
		local cMinX = bounds.MinX + cx * chunkSize
		local cMaxX = cMinX + chunkSize

		for cz = 0, chunksZ - 1 do
			local cMinZ = bounds.MinZ + cz * chunkSize
			local cMaxZ = cMinZ + chunkSize
			chunkCount += 1

			local region = Region3.new(
				Vector3.new(cMinX, minY, cMinZ),
				Vector3.new(cMaxX, maxY, cMaxZ)
			)

			-- Fill the 16x16 column grid within this chunk
			for vx = 1, sizeX do
				local worldX = cMinX + (vx - 0.5) * 4
				for vz = 1, sizeZ do
					local worldZ = cMinZ + (vz - 0.5) * 4

					local groundH = TerrainBuilder.getHeight(worldX, worldZ, config)
					local colMat = TerrainBuilder.getTerrainMaterial(worldX, worldZ, groundH, config)

					for vy = 1, numY do
						local voxelBottom = minY + (vy - 1) * 4
						local voxelTop = minY + vy * 4

						if groundH >= voxelTop then
							-- Fully solid subterranean voxel
							occupancy[vx][vy][vz] = 1.0
							materials[vx][vy][vz] = if vy <= 2 then Enum.Material.Rock else colMat
						elseif groundH > voxelBottom then
							-- Ground surface boundary voxel (marching cubes smooth isosurface)
							local frac = math.clamp((groundH - voxelBottom) / 4.0, 0.05, 1.0)
							if groundH < waterLevel - 0.8 then
								-- Submerged bed beneath water
								materials[vx][vy][vz] = Enum.Material.Sand
								occupancy[vx][vy][vz] = 1.0
							else
								-- Dry land surface. Right at the water line the land is
								-- raised just above the water instead of leaving a thin
								-- film of water over sand (feet flickered between
								-- swimming and walking there).
								if groundH < waterLevel + 0.6 and voxelTop > waterLevel then
									frac = math.max(frac, math.clamp((waterLevel + 0.6 - voxelBottom) / 4.0, 0.05, 1.0))
									materials[vx][vy][vz] = Enum.Material.Sand
								else
									materials[vx][vy][vz] = colMat
								end
								occupancy[vx][vy][vz] = frac
							end
						else
							-- Above ground: check if within water volume or open air
							if groundH < waterLevel - 0.8 and voxelBottom < waterLevel then
								-- HD Realistic Terrain Water voxel
								materials[vx][vy][vz] = Enum.Material.Water
								if waterLevel >= voxelTop then
									occupancy[vx][vy][vz] = 1.0
								else
									occupancy[vx][vy][vz] = math.clamp((waterLevel - voxelBottom) / 4.0, 0.05, 1.0)
								end
							else
								-- Open air above land/water
								materials[vx][vy][vz] = Enum.Material.Air
								occupancy[vx][vy][vz] = 0.0
							end
						end
					end
				end
			end

			-- Commit voxels to Roblox engine
			terrain:WriteVoxels(region, 4, materials, occupancy)

			-- Periodic chunk yielding to guarantee zero server freeze and responsiveness
			if chunkCount % yieldInterval == 0 or chunkCount == totalChunks then
				local pct = (chunkCount / totalChunks) * 100
				print(string.format("[Terrain] Voxel generation progress: %d/%d chunks (%.0f%%)...", chunkCount, totalChunks, pct))
				task.wait()
			end
		end
	end

	local terrainElapsed = os.clock() - startTime
	print(string.format("[Terrain] Smooth terrain voxels & HD water generated in %.3f s!", terrainElapsed))

	----------------------------------------------------------------------------
	-- 2b. SURROUNDING SEA (the island now sits in water out to the mountain ring)
	----------------------------------------------------------------------------
	TerrainBuilder.buildOcean(terrain, config, worldFolder)

	----------------------------------------------------------------------------
	-- 3. SHORELINE ROCKS & CONNECTING STEPS (Sitting on Terrain)
	----------------------------------------------------------------------------
	local terrainFolder = Instance.new("Folder")
	terrainFolder.Name = "TerrainDetails"
	terrainFolder.Parent = worldFolder

	local palettes = config.PALETTES
	local lPos = config.POSITIONS.LakeCenter
	local rx = config.POSITIONS.LakeRadiusX
	local rz = config.POSITIONS.LakeRadiusZ

	-- Shoreline Rocks along Lake & Riverbanks
	local pebblesFolder = Instance.new("Folder")
	pebblesFolder.Name = "ShorelineRocks"
	pebblesFolder.Parent = terrainFolder

	local numLakeRocks = 28
	for i = 1, numLakeRocks do
		local angle = (i / numLakeRocks) * (math.pi * 2) + rng:NextNumber(-0.15, 0.15)
		local distR = rng:NextNumber(0.92, 1.08)
		local rockX = lPos.X + math.cos(angle) * (rx * distR)
		local rockZ = lPos.Z + math.sin(angle) * (rz * distR)
		local rockH = TerrainBuilder.getSurfaceY(rockX, rockZ, config)

		local rSize = Vector3.new(
			rng:NextNumber(2.5, 5.0),
			rng:NextNumber(1.2, 2.8),
			rng:NextNumber(2.5, 5.0)
		)
		local rock = createPart(
			pebblesFolder,
			"LakeRock_" .. i,
			rSize,
			CFrame.new(rockX, rockH + rSize.Y * 0.3, rockZ) * CFrame.Angles(rng:NextNumber(-0.2, 0.2), rng:NextNumber(0, math.pi), rng:NextNumber(-0.2, 0.2)),
			Enum.Material.Slate,
			if rng:NextNumber(0, 1) > 0.5 then palettes.RiverPebble else palettes.StoneAncient,
			true
		)
		rock.CastShadow = false
	end

	-- Riverbank pebbles
	local riverWidth = 24.0
	for i = 1, #RIVER_WAYPOINTS - 1 do
		local wp = RIVER_WAYPOINTS[i]
		for side = -1, 1, 2 do
			for k = 1, 2 do
				local rockX = wp.X + rng:NextNumber(-8, 8)
				local rockZ = wp.Z + side * (riverWidth / 2 + rng:NextNumber(1.5, 6.0))
				local rockH = TerrainBuilder.getSurfaceY(rockX, rockZ, config)
				local rSize = Vector3.new(
					rng:NextNumber(2.0, 4.0),
					rng:NextNumber(1.0, 2.2),
					rng:NextNumber(2.0, 4.0)
				)
				local rock = createPart(
					pebblesFolder,
					string.format("RiverRock_%d_%d", i, k),
					rSize,
					CFrame.new(rockX, rockH + rSize.Y * 0.3, rockZ) * CFrame.Angles(rng:NextNumber(-0.2, 0.2), rng:NextNumber(0, math.pi), rng:NextNumber(-0.2, 0.2)),
					Enum.Material.Slate,
					palettes.RiverPebble,
					true
				)
				rock.CastShadow = false
			end
		end
	end

	-- Connecting Steps & Pathways
	local pathsFolder = Instance.new("Folder")
	pathsFolder.Name = "StonePaths"
	pathsFolder.Parent = terrainFolder

	-- Cascading Stone Steps from the Spawn Terrace down into the Meadow Valley.
	-- The flight used to be a straight line between two analytic heights, so
	-- wherever the hill bulged above that line whole steps vanished inside the
	-- terrain, and where it dipped the steps floated. Now every tread is fitted
	-- to the real voxel surface:
	--   * a tread is never lower than the ground under it; if the hill bulges
	--     over the stair line the terrain is cut back into a clean notch,
	--   * every block reaches below the lowest ground under it (nothing floats),
	--   * risers stay <= 0.85 stud and the flight runs on until it meets the
	--     meadow, instead of stopping at a fixed point.
	local stepsFolder = Instance.new("Folder")
	stepsFolder.Name = "SpawnLookoutSteps"
	stepsFolder.Parent = pathsFolder

	local spPos = config.POSITIONS.SpawnHill
	-- The shrine plaza is raised if the real ground under it is higher than
	-- authored, so the terrace never ends up buried (Structures reads this).
	local plazaY = math.max(spPos.Y, TerrainBuilder.getSurfaceY(spPos.X, spPos.Z, config) - 0.35)
	config.RUNTIME = config.RUNTIME or {}
	config.RUNTIME.SpawnPlazaY = plazaY

	local stairTop = plazaY + 0.6 -- top face of the shrine OverlookTerrace disc
	local stairStartZ = spPos.Z - 15.0 -- just inside the terrace rim (radius 16)
	local curveLength = 74.0
	local tread = 2.2
	local maxRise = 0.85
	local stairWidth = 13.0
	local treadSamples = {
		Vector3.new(0, 0, 0),
		Vector3.new(-6.2, 0, -1.0),
		Vector3.new(6.2, 0, -1.0),
		Vector3.new(-6.2, 0, 1.0),
		Vector3.new(6.2, 0, 1.0),
	}

	local function stairCentre(dist: number): Vector3
		local a = math.clamp(dist / curveLength, 0, 1)
		return Vector3.new(spPos.X + math.sin(a * math.pi * 1.5) * 8.0, 0, stairStartZ - dist)
	end

	local stepCentres: { Vector3 } = {}
	local prevTop = stairTop
	local travelled = 0.0
	for i = 1, 60 do
		travelled += tread
		local centre = stairCentre(travelled)
		local heading = stairCentre(travelled + 0.5) - stairCentre(travelled - 0.5)
		local flatCF = CFrame.lookAt(centre, centre + heading)

		local highG, lowG = -math.huge, math.huge
		for _, offset in ipairs(treadSamples) do
			local p = flatCF:PointToWorldSpace(offset)
			local g = TerrainBuilder.getSurfaceY(p.X, p.Z, config)
			highG = math.max(highG, g)
			lowG = math.min(lowG, g)
		end

		local desired = highG + 0.25
		local top = math.clamp(desired, prevTop - maxRise, prevTop)
		if desired > top + 0.05 then
			-- The hill bulges over the stair line: cut a notch so the tread shows.
			local cutHeight = (desired - top) + 3.0
			terrain:FillBlock(
				flatCF + Vector3.new(0, top + cutHeight * 0.5, 0),
				Vector3.new(stairWidth + 3.0, cutHeight, tread + 0.4),
				Enum.Material.Air
			)
		end

		local bottom = lowG - 1.0
		local height = math.max(top - bottom, 1.2)
		createPart(
			stepsFolder,
			"Step_" .. i,
			Vector3.new(stairWidth, height, tread + 0.25),
			flatCF + Vector3.new(0, top - height * 0.5, 0),
			Enum.Material.Cobblestone,
			if i % 2 == 0 then palettes.StoneAncient else palettes.StoneWeathered,
			true
		)

		-- Decorative side curb stones, standing on the same foundation
		if i % 2 == 1 then
			for side = -1, 1, 2 do
				local curbHeight = height + 0.8
				createPart(
					stepsFolder,
					(if side < 0 then "CurbL_" else "CurbR_") .. i,
					Vector3.new(1.4, curbHeight, tread + 0.25),
					flatCF * CFrame.new(side * 7.0, 0, 0) + Vector3.new(0, top + 0.8 - curbHeight * 0.5, 0),
					Enum.Material.Slate,
					palettes.StoneDark,
					true
				)
			end
		end

		table.insert(stepCentres, centre)
		prevTop = top

		-- Done once the tread rests on the meadow and the ground ahead is gentle
		if travelled >= 40 and desired >= top - 0.05 then
			local ahead = stairCentre(travelled + 6.0)
			if TerrainBuilder.getSurfaceY(ahead.X, ahead.Z, config) >= top - 1.0 then
				break
			end
		end
	end

	-- Valley Stepping Path connecting Spawn Trailhead to Bridge, Windmill, and Lake.
	-- Stones sit on the real surface (they were buried ~2 studs before) and a
	-- stone that would overlap the stair flight is left out.
	for idx, node in ipairs(PATH_NODES) do
		local radius = rng:NextNumber(3.5, 4.8)
		local onStairs = false
		for _, c in ipairs(stepCentres) do
			if (c.X - node.X) ^ 2 + (c.Z - node.Z) ^ 2 < 81 then
				onStairs = true
				break
			end
		end
		if not onStairs then
			local surfaceY = TerrainBuilder.getSurfaceY(node.X, node.Z, config)
			local steppingStone = createDisc(
				pathsFolder,
				"SteppingStone_" .. idx,
				radius,
				0.8,
				Vector3.new(node.X, surfaceY + 0.2, node.Z),
				Enum.Material.Cobblestone,
				palettes.StoneAncient
			)
			steppingStone.CastShadow = false
		end
	end
end

--------------------------------------------------------------------------------
-- 6. SURROUNDING SEA & WORLD BOUNDARY
-- Terrain water (with a sand seabed) fills everything around the island out
-- to Config.OCEAN.Extent, so the coast, the distant mountain ring and the sky
-- islands all stand over the same sea instead of empty void. Filled in 32-stud
-- rows (BOUNDS are 32-aligned) so no FillBlock overlaps the island voxels.
--------------------------------------------------------------------------------
function TerrainBuilder.buildOcean(terrain: Terrain, config: any, worldFolder: Instance)
	local ocean = config.OCEAN
	if not ocean then
		return
	end
	local b = config.BOUNDS
	local extent = ocean.Extent
	local floorBottom = config.TERRAIN.MinY
	local floorTop = ocean.FloorTop
	local waterTop = config.POSITIONS.WaterLevel
	local row = 32

	local function fillSpan(x0: number, x1: number, z0: number)
		if x1 - x0 <= 0 then
			return
		end
		local cx = (x0 + x1) * 0.5
		local cz = z0 + row * 0.5
		terrain:FillBlock(
			CFrame.new(cx, (floorBottom + floorTop) * 0.5, cz),
			Vector3.new(x1 - x0, floorTop - floorBottom, row),
			Enum.Material.Sand
		)
		terrain:FillBlock(
			CFrame.new(cx, (floorTop + waterTop) * 0.5, cz),
			Vector3.new(x1 - x0, waterTop - floorTop, row),
			Enum.Material.Water
		)
	end

	local rows = 0
	local z0 = -extent
	while z0 < extent do
		if z0 >= b.MinZ and z0 < b.MaxZ then
			fillSpan(-extent, b.MinX, z0)
			fillSpan(b.MaxX, extent, z0)
		else
			fillSpan(-extent, extent, z0)
		end
		z0 += row
		rows += 1
		if rows % 12 == 0 then
			task.wait()
		end
	end

	-- Invisible walls just inside the sea edge keep swimmers in the world.
	local inset = ocean.BoundaryInset or 16
	local wallFolder = Instance.new("Folder")
	wallFolder.Name = "WorldBoundary"
	wallFolder.Parent = worldFolder
	local wallHeight = 600
	local edge = extent - inset
	local span = edge * 2
	local wallY = wallHeight * 0.5 - 40
	local walls = {
		{ CF = CFrame.new(0, wallY, -edge), Size = Vector3.new(span, wallHeight, 4) },
		{ CF = CFrame.new(0, wallY, edge), Size = Vector3.new(span, wallHeight, 4) },
		{ CF = CFrame.new(-edge, wallY, 0), Size = Vector3.new(4, wallHeight, span) },
		{ CF = CFrame.new(edge, wallY, 0), Size = Vector3.new(4, wallHeight, span) },
	}
	for i, w in ipairs(walls) do
		local wall = Instance.new("Part")
		wall.Name = "SeaBoundary_" .. i
		wall.Anchored = true
		wall.CanCollide = true
		wall.CanQuery = false
		wall.CanTouch = false
		wall.CastShadow = false
		wall.Transparency = 1
		wall.CFrame = w.CF
		wall.Size = w.Size
		wall.Parent = wallFolder
	end
	print(string.format("[Terrain] Sea filled around the island (%d rows, extent %d)", rows, extent))
end

TerrainBuilder.getLakeInfo = getLakeInfo
TerrainBuilder.getCoastDistance = getCoastDistance
TerrainBuilder.getDistanceToPaths = getDistanceToPaths
TerrainBuilder.PATH_NODES = PATH_NODES

return TerrainBuilder
