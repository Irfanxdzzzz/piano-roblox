--!strict
--[[
	WorldGenerator.luau
	Master orchestrator for generating the Golden Hour exploration place:
	- Configures warm golden-hour lighting & atmosphere
	- Generates 3-Zone landscape with multi-scale noise & continuous color blending
	- Constructs windmill, ancient ruins, shrine, bridge, lakeside dock & pavilion, floating islands, mountains
	- Scatters hundreds of stylized trees, bushes, grass tufts, reeds, flowers, and fireflies
	- Ensures SpawnLocation is aligned on the elevated hilltop viewpoint
]]

local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local LightingSetup = require(script.Parent:WaitForChild("LightingSetup"))
local TerrainBuilder = require(script.Parent:WaitForChild("TerrainBuilder"))
local Structures = require(script.Parent:WaitForChild("Structures"))
local Foliage = require(script.Parent:WaitForChild("Foliage"))

local WorldGenerator = {}

function WorldGenerator.generate(): (number, number, number)
	local startTime = os.clock()

	local function runStep(name: string, fn: () -> ())
		local ok, err = pcall(fn)
		if not ok then
			print(string.format("[GoldenHour] STEP FAILED: %s: %s", name, tostring(err)))
		end
	end

	-- 1. Initialize Lighting & Post-Processing
	runStep("LightingSetup.init", function()
		LightingSetup.init(Config)
	end)

	-- 2. Prepare World root container
	local existingWorld = Workspace:FindFirstChild("World")
	if existingWorld then
		existingWorld:Destroy()
	end

	local worldFolder = Instance.new("Folder")
	worldFolder.Name = "World"
	worldFolder.Parent = Workspace

	-- Seeded deterministic random number generator
	local rng = Random.new(Config.SEED)

	-- 3. Build Landscape (3 zones, rolling hills, lake basin, river channel, steps & paths)
	runStep("TerrainBuilder.build", function()
		TerrainBuilder.build(worldFolder, Config, rng)
	end)

	-- 4. Construct Landmarks (Windmill, Shrine, Bridge, Dock, Pavilion, Ruins, Watchtower, Sky Islands, Mountains)
	runStep("Structures.build", function()
		Structures.build(worldFolder, Config)
	end)

	-- 5. Scatter Nature (Hundreds of Trees, Bushes, Tufts, Reeds, Lilies, Wildflowers, Fireflies)
	runStep("Foliage.build", function()
		Foliage.build(worldFolder, Config, rng)
	end)

	-- 5b. Lamp balance. Point lights were authored at 2-3.2 brightness with
	-- 16-28 stud range, which at high graphics quality turned any character
	-- standing near a lantern into a glowing white blob. Every lamp is brought
	-- down to a natural level: soft warm light that falls off within a few
	-- metres, casting shadows so it does not leak through walls and bodies.
	runStep("LampBalance", function()
		local count = 0
		for _, d in ipairs(worldFolder:GetDescendants()) do
			if d:IsA("PointLight") or d:IsA("SpotLight") or d:IsA("SurfaceLight") then
				local light = d :: any
				light.Brightness = math.clamp(light.Brightness * 0.32, 0.25, 0.75)
				light.Range = math.clamp(light.Range * 0.6, 6, 12)
				light.Shadows = true
				count += 1
			elseif d:IsA("BasePart") and d.Material == Enum.Material.Neon then
				-- flames and glass keep a gentle glow without flooding the bloom
				local c = d.Color
				d.Color = Color3.new(c.R * 0.82, c.G * 0.82, c.B * 0.82)
			end
		end
		print(string.format("[GoldenHour] Lamp balance applied to %d lights", count))
	end)

	-- 6. Setup SpawnLocation on the Elevated Hilltop Viewpoint
	local spawnLoc = Workspace:FindFirstChild("SpawnLocation")
	if not spawnLoc or not spawnLoc:IsA("SpawnLocation") then
		spawnLoc = Instance.new("SpawnLocation")
		spawnLoc.Name = "SpawnLocation"
		spawnLoc.Parent = Workspace
	end

	-- The plaza may have been raised to meet the real ground (TerrainBuilder)
	local hill = Config.POSITIONS.SpawnHill
	local plazaY = Config.RUNTIME.SpawnPlazaY or hill.Y
	local spawnPos = Vector3.new(hill.X, plazaY + 0.6, hill.Z)
	local spawnTarget = Config.POSITIONS.Bridge -- Look toward the central valley & bridge
	spawnLoc.CFrame = CFrame.lookAt(spawnPos, Vector3.new(spawnTarget.X, spawnPos.Y, spawnTarget.Z))
	spawnLoc.Size = Vector3.new(14, 1, 14)
	spawnLoc.Anchored = true
	spawnLoc.CanCollide = true
	spawnLoc.Transparency = 1 -- Invisible so stone terrace is visible
	spawnLoc.CastShadow = false
	spawnLoc.Duration = 0

	-- 7. Statistics & verification
	local partCount = 0
	local totalInstances = 0
	for _, inst: any in ipairs(worldFolder:GetDescendants()) do
		totalInstances += 1
		if inst:IsA("BasePart") then
			partCount += 1
		end
	end

	local elapsed = os.clock() - startTime
	print(string.format("[GoldenHour] World generated in %.3f s | BaseParts: %d | Total Instances: %d", elapsed, partCount, totalInstances))

	return partCount, totalInstances, elapsed
end

return WorldGenerator
