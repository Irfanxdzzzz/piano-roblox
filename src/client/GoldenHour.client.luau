--!strict
--[[
	GoldenHour.client.luau — fixed golden-hour sky (client-side)
	One constant look, nothing cycles:
	  * the sun is held at 17.55 h (it used to drift 16.9 -> 18.0 h, which
	    changed the light, clouds and haze and looked like the weather was
	    changing), and the old rain / overcast states are gone completely
	  * clear warm sky: light clouds, soft haze, peach sun side, dusty-blue
	    far side so the horizon blends into the blue upper sky
	  * light balance: bloom only catches real glow sources (neon flames),
	    not skin lit by a lamp, so characters near lamps look normally lit
	  * warm dust motes and a few drifting leaves around the player
]]

local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera

local function ensure(class: string, name: string, parent: Instance): any
	local inst = parent:FindFirstChildOfClass(class)
	if not inst then
		inst = Instance.new(class)
		inst.Name = name
		inst.Parent = parent
	end
	return inst
end

local atmosphere = ensure("Atmosphere", "Atmosphere", Lighting)
local sunRays = ensure("SunRaysEffect", "SunRays", Lighting)
local bloom = ensure("BloomEffect", "Bloom", Lighting)
local grade = Lighting:FindFirstChild("GoldenGrade") or Instance.new("ColorCorrectionEffect")
grade.Name = "GoldenGrade"
grade.Parent = Lighting
local depth = Lighting:FindFirstChild("GoldenDepth") or Instance.new("DepthOfFieldEffect")
depth.Name = "GoldenDepth"
depth.Parent = Lighting

local clouds = Workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
clouds.Parent = Workspace.Terrain

local function apply()
	Lighting.ClockTime = 17.55
	Lighting.GeographicLatitude = 38
	Lighting.Brightness = 2.6
	Lighting.ExposureCompensation = 0.1
	Lighting.EnvironmentDiffuseScale = 0.55
	Lighting.EnvironmentSpecularScale = 0.5
	Lighting.Ambient = Color3.fromRGB(104, 90, 84)
	Lighting.OutdoorAmbient = Color3.fromRGB(206, 160, 124)
	Lighting.FogColor = Color3.fromRGB(242, 178, 128)
	Lighting.FogStart = 300
	Lighting.FogEnd = 2400

	clouds.Cover = 0.42
	clouds.Density = 0.38
	clouds.Color = Color3.fromRGB(255, 206, 166)

	atmosphere.Density = 0.3
	atmosphere.Offset = 0.12
	atmosphere.Haze = 0.9
	atmosphere.Glare = 1.1
	atmosphere.Color = Color3.fromRGB(255, 196, 150)
	atmosphere.Decay = Color3.fromRGB(156, 168, 196)

	sunRays.Intensity = 0.26
	sunRays.Spread = 0.85

	-- Threshold above 1 = only things brighter than white (neon, the sun)
	-- bloom. At 0.95 a character lit by a lamp at high graphics bloomed into
	-- a glowing blob.
	bloom.Intensity = 0.45
	bloom.Size = 24
	bloom.Threshold = 1.6

	grade.TintColor = Color3.fromRGB(255, 230, 206)
	grade.Saturation = 0.12
	grade.Contrast = 0.1
	grade.Brightness = 0.02

	depth.FarIntensity = 0.1
	depth.FocusDistance = 120
	depth.InFocusRadius = 180
	depth.NearIntensity = 0
end
apply()
-- keep it fixed even if anything else (server LightingSetup, other scripts)
-- touches the clock later
Lighting:GetPropertyChangedSignal("ClockTime"):Connect(function()
	if math.abs(Lighting.ClockTime - 17.55) > 0.01 then
		Lighting.ClockTime = 17.55
	end
end)

-- the white "sun" sphere built by the server is replaced by the real sky sun
task.spawn(function()
	local world = Workspace:WaitForChild("World", 20)
	local structures = world and world:WaitForChild("Structures", 20)
	local fake = structures and structures:FindFirstChild("WhiteDwarfSun")
	if fake then fake:Destroy() end
end)

-- particles around the player ------------------------------------------------
local anchor = Instance.new("Part")
anchor.Name = "GoldenHourFX"
anchor.Anchored = true
anchor.CanCollide = false
anchor.CanQuery = false
anchor.CanTouch = false
anchor.Transparency = 1
anchor.Size = Vector3.new(90, 1, 90)
anchor.Parent = Workspace

local function emitter(props: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	for k, v in pairs(props) do (e :: any)[k] = v end
	e.Parent = anchor
	return e
end

emitter({
	Rate = 12, Lifetime = NumberRange.new(6, 10), Speed = NumberRange.new(0.3, 0.9),
	SpreadAngle = Vector2.new(180, 180), EmissionDirection = Enum.NormalId.Bottom,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.12), NumberSequenceKeypoint.new(1, 0) }),
	Color = ColorSequence.new(Color3.fromRGB(255, 226, 160), Color3.fromRGB(255, 188, 110)),
	LightEmission = 0.6, LightInfluence = 0.3,
	Transparency = NumberSequence.new(0.35),
})
emitter({
	Rate = 2, Lifetime = NumberRange.new(7, 11), Speed = NumberRange.new(1, 2.5),
	EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.new(40, 40),
	Acceleration = Vector3.new(2.5, -0.8, 1.2), RotSpeed = NumberRange.new(-90, 90), Rotation = NumberRange.new(0, 360),
	Size = NumberSequence.new(0.35), Squash = NumberSequence.new(-0.5),
	Color = ColorSequence.new(Color3.fromRGB(214, 150, 60), Color3.fromRGB(176, 110, 46)),
	LightInfluence = 0.8, Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
})

RunService.RenderStepped:Connect(function()
	local focus = if camera then camera.CFrame.Position else Vector3.zero
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then focus = root.Position end
	anchor.CFrame = CFrame.new(focus + Vector3.new(0, 24, 0))
end)
