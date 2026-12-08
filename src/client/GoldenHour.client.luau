--!strict
--[[
	GoldenHour.client.luau — living golden-hour sky
	- Time drifts slowly between late afternoon and sunset (16.9 -> 18.0 h)
	  and back, so the light keeps shifting warm without ever going dark.
	- Weather cycles every few minutes: Cerah (clear) -> Berawan (light
	  clouds, haze) -> Gerimis Senja (sunlit drizzle) -> Cerah. Clouds,
	  atmosphere, sun rays, bloom and fog blend smoothly between states.
	- Warm dust motes and drifting leaves around the player; god-ray glare
	  strengthens when the sun is low.
	Purely client-side visuals, no network traffic.
]]

local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera

local function ensure(class: string, name: string, parent: Instance): any
	local inst = parent:FindFirstChild(name)
	if not inst or not inst:IsA(class) then
		inst = Instance.new(class)
		inst.Name = name
		inst.Parent = parent
	end
	return inst
end

local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or ensure("Atmosphere", "Atmosphere", Lighting)
local sunRays = Lighting:FindFirstChildOfClass("SunRaysEffect") or ensure("SunRaysEffect", "SunRays", Lighting)
local bloom = Lighting:FindFirstChildOfClass("BloomEffect") or ensure("BloomEffect", "Bloom", Lighting)
local grade = ensure("ColorCorrectionEffect", "GoldenGrade", Lighting)
local depth = ensure("DepthOfFieldEffect", "GoldenDepth", Lighting)
depth.FarIntensity = 0.12
depth.FocusDistance = 120
depth.InFocusRadius = 160
depth.NearIntensity = 0

local sky = Lighting:FindFirstChildOfClass("Sky")
if sky then
	sky.SunAngularSize = 14
	sky.SunTextureId = sky.SunTextureId -- keep default sun disc
end

local clouds = Workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
clouds.Parent = Workspace.Terrain

-- the white "sun" sphere built by the server is replaced by the real sky sun
task.spawn(function()
	local world = Workspace:WaitForChild("World", 20)
	local structures = world and world:WaitForChild("Structures", 20)
	local fake = structures and structures:FindFirstChild("WhiteDwarfSun")
	if fake then fake:Destroy() end
end)

type State = {
	Cover: number, Density: number, CloudColor: Color3,
	Haze: number, AtmoDensity: number, Glare: number,
	Rays: number, Bloom: number, Tint: Color3, Saturation: number,
	Brightness: number, Rain: number,
}
local STATES: { [string]: State } = {
	Cerah = {
		Cover = 0.42, Density = 0.38, CloudColor = Color3.fromRGB(255, 214, 172),
		Haze = 0.9, AtmoDensity = 0.3, Glare = 0.8,
		Rays = 0.22, Bloom = 0.55, Tint = Color3.fromRGB(255, 232, 206), Saturation = 0.16,
		Brightness = 3.1, Rain = 0,
	},
	Berawan = {
		Cover = 0.68, Density = 0.55, CloudColor = Color3.fromRGB(246, 186, 150),
		Haze = 2.4, AtmoDensity = 0.36, Glare = 0.5,
		Rays = 0.34, Bloom = 0.7, Tint = Color3.fromRGB(255, 220, 196), Saturation = 0.1,
		Brightness = 2.6, Rain = 0,
	},
	Gerimis = {
		Cover = 0.8, Density = 0.7, CloudColor = Color3.fromRGB(214, 160, 140),
		Haze = 3.0, AtmoDensity = 0.42, Glare = 0.35,
		Rays = 0.4, Bloom = 0.8, Tint = Color3.fromRGB(250, 214, 196), Saturation = 0.04,
		Brightness = 2.3, Rain = 1,
	},
}
local CYCLE = { "Cerah" } -- owner prefers the clear golden-hour sky only
local HOLD = 120 -- seconds per weather state
local BLEND = 40 -- seconds to blend into the next one

local function lerpN(a: number, b: number, t: number): number return a + (b - a) * t end
local function mix(a: State, b: State, t: number): State
	return {
		Cover = lerpN(a.Cover, b.Cover, t), Density = lerpN(a.Density, b.Density, t),
		CloudColor = a.CloudColor:Lerp(b.CloudColor, t),
		Haze = lerpN(a.Haze, b.Haze, t), AtmoDensity = lerpN(a.AtmoDensity, b.AtmoDensity, t),
		Glare = lerpN(a.Glare, b.Glare, t), Rays = lerpN(a.Rays, b.Rays, t), Bloom = lerpN(a.Bloom, b.Bloom, t),
		Tint = a.Tint:Lerp(b.Tint, t), Saturation = lerpN(a.Saturation, b.Saturation, t),
		Brightness = lerpN(a.Brightness, b.Brightness, t), Rain = lerpN(a.Rain, b.Rain, t),
	}
end

-- particles around the camera --------------------------------------------------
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

local dust = emitter({
	Rate = 14, Lifetime = NumberRange.new(6, 10), Speed = NumberRange.new(0.3, 0.9),
	SpreadAngle = Vector2.new(180, 180), EmissionDirection = Enum.NormalId.Bottom,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.14), NumberSequenceKeypoint.new(1, 0) }),
	Color = ColorSequence.new(Color3.fromRGB(255, 226, 160), Color3.fromRGB(255, 188, 110)),
	LightEmission = 1, LightInfluence = 0, Brightness = 2,
	Transparency = NumberSequence.new(0.25),
})

local leaves = emitter({
	Rate = 1.5, Lifetime = NumberRange.new(7, 11), Speed = NumberRange.new(1, 2.5),
	EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.new(40, 40),
	Acceleration = Vector3.new(2.5, -0.8, 1.2), RotSpeed = NumberRange.new(-90, 90), Rotation = NumberRange.new(0, 360),
	Size = NumberSequence.new(0.35), Squash = NumberSequence.new(-0.5),
	Color = ColorSequence.new(Color3.fromRGB(214, 150, 60), Color3.fromRGB(176, 110, 46)),
	LightInfluence = 0.8, Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
})

local rain = emitter({
	Rate = 0, Lifetime = NumberRange.new(0.9, 1.2), Speed = NumberRange.new(70, 85),
	EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.new(4, 4),
	Size = NumberSequence.new(0.07), Squash = NumberSequence.new(3.5),
	Orientation = Enum.ParticleOrientation.FacingCameraWorldUp,
	-- sunlit drizzle: droplets catch the low sun and glow amber
	Color = ColorSequence.new(Color3.fromRGB(255, 226, 180)), LightEmission = 0.6, LightInfluence = 0.5,
	Transparency = NumberSequence.new(0.45),
})

local rainSound = Instance.new("Sound")
rainSound.SoundId = "rbxasset://sounds/action_swim.mp3"
rainSound.Looped = true
rainSound.Volume = 0
rainSound.PlaybackSpeed = 0.55
rainSound.Parent = anchor
rainSound:Play()

-- main loop ------------------------------------------------------------------
local start = os.clock()
RunService.RenderStepped:Connect(function()
	local t = os.clock() - start

	-- slow sun drift: 16.9h -> 18.0h -> 16.9h over ~14 minutes
	local sun = 0.5 - 0.5 * math.cos(t / 840 * math.pi * 2)
	Lighting.ClockTime = 16.9 + sun * 1.1
	local lowSun = sun -- 0 = afternoon, 1 = right at sunset

	-- weather blend
	local period = HOLD + BLEND
	local step = math.floor(t / period)
	local within = t - step * period
	local a = STATES[CYCLE[step % #CYCLE + 1]]
	local b = STATES[CYCLE[(step + 1) % #CYCLE + 1]]
	local k = if within < HOLD then 0 else (within - HOLD) / BLEND
	k = k * k * (3 - 2 * k)
	local w = mix(a, b, k)

	clouds.Cover = w.Cover
	clouds.Density = w.Density
	clouds.Color = w.CloudColor:Lerp(Color3.fromRGB(255, 150, 110), lowSun * 0.35)

	atmosphere.Density = w.AtmoDensity
	atmosphere.Haze = w.Haze
	atmosphere.Glare = w.Glare + lowSun * 0.6
	-- Colour = side facing the sun (warm), Decay = side away from it. The old
	-- brown decay made a muddy olive band on the horizon under a blue sky;
	-- a soft dusty-blue/lilac blends rationally into the blue upper sky.
	atmosphere.Color = Color3.fromRGB(255, 204, 158):Lerp(Color3.fromRGB(255, 176, 128), lowSun)
	atmosphere.Decay = Color3.fromRGB(150, 170, 196):Lerp(Color3.fromRGB(176, 156, 186), lowSun)
	atmosphere.Offset = 0.12

	sunRays.Intensity = w.Rays + lowSun * 0.12
	sunRays.Spread = 0.85
	bloom.Intensity = w.Bloom
	bloom.Threshold = 0.95
	bloom.Size = 30

	Lighting.Brightness = w.Brightness - lowSun * 0.4
	Lighting.OutdoorAmbient = Color3.fromRGB(214, 166, 125):Lerp(Color3.fromRGB(196, 136, 118), lowSun)
	Lighting.FogColor = Color3.fromRGB(244, 182, 128):Lerp(Color3.fromRGB(236, 150, 118), lowSun)

	grade.TintColor = w.Tint:Lerp(Color3.fromRGB(255, 214, 190), lowSun * 0.5)
	grade.Saturation = w.Saturation
	grade.Contrast = 0.12
	grade.Brightness = 0.03

	rain.Rate = w.Rain * 900
	rainSound.Volume = w.Rain * 0.35
	leaves.Rate = 1.5 + (1 - w.Rain) * 1.5
	dust.Rate = 14 * (1 - w.Rain * 0.8)

	-- keep the effects centred above the player
	local focus = camera and camera.CFrame.Position or Vector3.zero
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then focus = root.Position end
	anchor.CFrame = CFrame.new(focus + Vector3.new(0, 24, 0))
end)
