--!strict
--[[
	VibeController.client.luau
	Client-side visual polish and immersion controller:
	- Silky-smooth client-side windmill blade rotation (RenderStepped)
	- Cinematic camera vista FOV (70 deg)
	- Drifting golden-hour dust & dandelion motes attached to the player character
	- Smooth exploration walk settings (WalkSpeed = 16, MaxStepHeight = 3.0 for natural slope traversal)
	- REVISION 8: Butterflies removed on owner request
	- REVISION 9: Tree Highlight outlines removed (leaves no longer glow)
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local function animateLivingWorld(world: Instance)
	local particles = world:FindFirstChild("Foliage") and world.Foliage:FindFirstChild("AtmosphereParticles")
	local fireflies = particles and particles:FindFirstChild("Fireflies")
	local motes = {}
	-- Every swing landmark (OakTreeSwing plus any decor swing such as
	-- VistaSwing) sways its own seat from a captured rest pose.
	local swings = {}
	local interactive = world:FindFirstChild("Structures") and world.Structures:FindFirstChild("InteractiveLandmarks")
	if interactive then
		for _, model in ipairs(interactive:GetChildren()) do
			if model:IsA("Model") and model:GetAttribute("IsSwing") then
				local candidate = model:FindFirstChild("SwingSeat")
				if candidate and candidate:IsA("Seat") then
					table.insert(swings, { Seat = candidate, Origin = candidate.CFrame, Phase = #swings * 1.9 })
				end
			end
		end
	end
	if fireflies then
		for _, item in ipairs(fireflies:GetChildren()) do
			if item:IsA("BasePart") then
				table.insert(motes, { Part = item, Origin = item.Position, Phase = #motes * 1.7 })
			end
		end
	end

	local visualFolder = world:FindFirstChild("ClientVisuals")
	if not visualFolder then
		visualFolder = Instance.new("Folder")
		visualFolder.Name = "ClientVisuals"
		visualFolder.Parent = world
	end

	local interactiveVisual = world:FindFirstChild("Structures") and world.Structures:FindFirstChild("InteractiveLandmarks")
	local piano = interactiveVisual and interactiveVisual:FindFirstChild("PianoStage") and interactiveVisual.PianoStage:FindFirstChild("GrandPiano")
	local cathedral = world:FindFirstChild("Structures") and world.Structures:FindFirstChild("OldCathedral")
	for _, target in ipairs({ piano, cathedral }) do
		if target then
			local rim = Instance.new("Highlight")
			rim.Name = "GoldenRim"
			rim.Adornee = target
			rim.FillTransparency = 1
			rim.OutlineTransparency = 0.45
			rim.OutlineColor = Color3.fromRGB(255, 188, 104)
			rim.DepthMode = Enum.HighlightDepthMode.Occluded
			rim.Parent = visualFolder
		end
	end

	local waterSparkles = Instance.new("Part")
	waterSparkles.Name = "WaterSparkleAnchor"
	waterSparkles.Size = Vector3.new(1, 1, 1)
	waterSparkles.Position = Vector3.new(250, 8.4, 160)
	waterSparkles.Transparency = 1
	waterSparkles.Anchored = true
	waterSparkles.CanCollide = false
	waterSparkles.CanTouch = false
	waterSparkles.CanQuery = false
	waterSparkles.Parent = particles or visualFolder
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "WaterHighlights"
	emitter.Rate = 3
	emitter.Lifetime = NumberRange.new(0.7, 1.4)
	emitter.Speed = NumberRange.new(0.1, 0.35)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Size = NumberSequence.new(0.18)
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.35, 0.15), NumberSequenceKeypoint.new(1, 1) })
	emitter.Color = ColorSequence.new(Color3.fromRGB(255, 238, 174))
	emitter.LightEmission = 1
	emitter.Parent = waterSparkles

	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		for _, mote in ipairs(motes) do
			if mote.Part.Parent then
				local phase = now * 0.65 + mote.Phase
				mote.Part.Position = mote.Origin + Vector3.new(math.sin(phase) * 1.8, math.sin(phase * 1.7) * 1.2, math.cos(phase * 0.8) * 1.5)
			end
		end
		for _, swing in ipairs(swings) do
			if swing.Seat.Parent then
				swing.Seat.CFrame = swing.Origin * CFrame.Angles(math.sin(now * 1.3 + swing.Phase) * math.rad(4), 0, 0)
			end
		end
	end)
end

-- 1. Camera Vista Configuration
if camera then
	camera.FieldOfView = 70
end

-- 2. Smooth Client Windmill Rotation
task.spawn(function()
	local world = Workspace:WaitForChild("World", 15)
	if not world then return end
	animateLivingWorld(world)
	
	local structures = world:WaitForChild("Structures", 10)
	if not structures then return end
	local windmill = structures:WaitForChild("Windmill", 10)
	if not windmill then return end
	local bladesModel = windmill:WaitForChild("WindmillBlades", 10) :: Model?
	if not bladesModel then return end

	local rotSpeed = bladesModel:GetAttribute("RotationSpeed") or 0.35

	RunService.RenderStepped:Connect(function(dt: number)
		if bladesModel and bladesModel.Parent then
			local currentPivot = bladesModel:GetPivot()
			-- Note: blades rotate in the windmill's local face plane (around local X axis)
			bladesModel:PivotTo(currentPivot * CFrame.Angles(dt * rotSpeed, 0, 0))
		end
	end)
end)

-- 3. Ambient Golden Particle Aura & Exploration Walk Settings for Local Character
local function attachAmbientMotes(character: Model)
	local hrp = character:WaitForChild("HumanoidRootPart", 5) :: BasePart?
	if not hrp then return end

	-- Check if emitter already exists
	if not hrp:FindFirstChild("TravelerGoldenMotes") then
		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = "TravelerGoldenMotes"
		emitter.EmissionDirection = Enum.NormalId.Top
		emitter.Lifetime = NumberRange.new(3, 5)
		emitter.Rate = 2.5
		emitter.Speed = NumberRange.new(0.6, 1.4)
		emitter.SpreadAngle = Vector2.new(60, 60)
		emitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.1),
			NumberSequenceKeypoint.new(0.5, 0.25),
			NumberSequenceKeypoint.new(1, 0.05),
		})
		emitter.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.2, 0.3),
			NumberSequenceKeypoint.new(0.8, 0.3),
			NumberSequenceKeypoint.new(1, 1),
		})
		emitter.Color = ColorSequence.new(
			Color3.fromRGB(255, 235, 160),
			Color3.fromRGB(255, 190, 110)
		)
		emitter.LightEmission = 0.9
		emitter.LightInfluence = 0.1
		emitter.Parent = hrp
	end

	-- Configure humanoid for fluid, natural exploration over rolling hills
	local humanoid = character:WaitForChild("Humanoid", 5) :: Humanoid?
	if humanoid then
		humanoid.WalkSpeed = 16
		humanoid.MaxStepHeight = 3.0 -- Allows effortless traversal over gentle stepped contour layers
		humanoid.MaxSlopeAngle = 60  -- Allows climbing natural hill slopes
	end
end

if player.Character then
	attachAmbientMotes(player.Character)
end
player.CharacterAdded:Connect(attachAmbientMotes)

-- (The piano keyboard UI and key animation now live in PianoKeyboard.client.luau.)
