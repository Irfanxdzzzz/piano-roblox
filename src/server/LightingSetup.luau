--!strict
--[[
	LightingSetup.luau
	Configures golden-hour lighting, atmosphere, post-processing,
	and sky elements to evoke Genshin Impact's Mondstadt countryside at sunset.
]]

local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local LightingSetup = {}

function LightingSetup.init(config: any)
	-- Set core Lighting properties
	Lighting.ClockTime = config.LIGHTING.ClockTime
	Lighting.GeographicLatitude = config.LIGHTING.GeographicLatitude
	Lighting.Brightness = config.LIGHTING.Brightness
	Lighting.GlobalShadows = config.LIGHTING.GlobalShadows
	Lighting.Ambient = config.LIGHTING.Ambient
	Lighting.OutdoorAmbient = config.LIGHTING.OutdoorAmbient
	Lighting.ColorShift_Top = config.LIGHTING.ColorShift_Top
	Lighting.ColorShift_Bottom = config.LIGHTING.ColorShift_Bottom
	Lighting.FogColor = config.LIGHTING.FogColor
	Lighting.FogStart = config.LIGHTING.FogStart
	Lighting.FogEnd = config.LIGHTING.FogEnd
	Lighting.EnvironmentDiffuseScale = config.LIGHTING.EnvironmentDiffuseScale
	Lighting.EnvironmentSpecularScale = config.LIGHTING.EnvironmentSpecularScale
	Lighting.ExposureCompensation = config.LIGHTING.ExposureCompensation

	-- Atmosphere: warm low sun, orange-amber haze, soft distant falloff
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if not atmosphere then
		atmosphere = Instance.new("Atmosphere")
		atmosphere.Name = "Atmosphere"
		atmosphere.Parent = Lighting
	end
	atmosphere.Density = config.ATMOSPHERE.Density
	atmosphere.Offset = config.ATMOSPHERE.Offset
	atmosphere.Color = config.ATMOSPHERE.Color
	atmosphere.Decay = config.ATMOSPHERE.Decay
	atmosphere.Glare = config.ATMOSPHERE.Glare
	atmosphere.Haze = config.ATMOSPHERE.Haze

	-- Bloom and rays provide the sun glow without adding physical shell geometry.
	local bloom = Lighting:FindFirstChildOfClass("BloomEffect")
	if not bloom then
		bloom = Instance.new("BloomEffect")
		bloom.Name = "Bloom"
		bloom.Parent = Lighting
	end
	bloom.Intensity = config.BLOOM.Intensity
	bloom.Size = config.BLOOM.Size
	bloom.Threshold = config.BLOOM.Threshold

	-- SunRays: warm god-rays radiating from the setting sun
	local sunRays = Lighting:FindFirstChildOfClass("SunRaysEffect")
	if not sunRays then
		sunRays = Instance.new("SunRaysEffect")
		sunRays.Name = "SunRays"
		sunRays.Parent = Lighting
	end
	sunRays.Intensity = config.SUN_RAYS.Intensity
	sunRays.Spread = config.SUN_RAYS.Spread

	-- ColorCorrection: golden hour warmth, rich contrast, slight saturation boost
	local colorCorrection = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	if not colorCorrection then
		colorCorrection = Instance.new("ColorCorrectionEffect")
		colorCorrection.Name = "ColorCorrection"
		colorCorrection.Parent = Lighting
	end
	colorCorrection.Brightness = config.COLOR_CORRECTION.Brightness
	colorCorrection.Contrast = config.COLOR_CORRECTION.Contrast
	colorCorrection.Saturation = config.COLOR_CORRECTION.Saturation
	colorCorrection.TintColor = config.COLOR_CORRECTION.TintColor

	-- Sky instance for gradient celestial dome (Revision 3: CelestialBodiesShown = false for White Dwarf Sun)
	local sky = Lighting:FindFirstChildOfClass("Sky")
	if not sky then
		sky = Instance.new("Sky")
		sky.Name = "GoldenHourSky"
		sky.Parent = Lighting
	end
	sky.CelestialBodiesShown = false
	sky.StarCount = 1200

	-- Configure realistic golden-hour water properties
	local terrain = Workspace:FindFirstChildOfClass("Terrain")
	if terrain and config.TERRAIN then
		pcall(function()
			terrain.WaterColor = config.TERRAIN.WaterColor
			terrain.WaterReflectance = config.TERRAIN.WaterReflectance
			terrain.WaterTransparency = config.TERRAIN.WaterTransparency
			terrain.WaterWaveSize = config.TERRAIN.WaterWaveSize
			terrain.WaterWaveSpeed = config.TERRAIN.WaterWaveSpeed
		end)

		local clouds = terrain:FindFirstChildOfClass("Clouds")
		if not clouds then
			pcall(function()
				local newClouds = Instance.new("Clouds")
				newClouds.Name = "GoldenClouds"
				newClouds.Cover = 0.52
				newClouds.Density = 0.38
				newClouds.Color = Color3.fromRGB(255, 228, 205)
				newClouds.Parent = terrain
			end)
		end
	end
end

return LightingSetup
