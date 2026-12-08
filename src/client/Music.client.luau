--!strict
--[[
	Music.client.luau
	Background music with an on/off button (top-right).
	- Config.MUSIC.Tracks filled: plays those tracks in a loop.
	- Empty: plays a slow gamelan-style melody (pelog-like scale) made from the
	  map's own piano notes, pitched down for a soft gong/bonang feel.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local player = Players.LocalPlayer
local settings = Config.MUSIC or { Tracks = {}, Volume = 0.35 }

local group = Instance.new("SoundGroup")
group.Name = "BackgroundMusic"
group.Volume = settings.Volume
group.Parent = SoundService
local reverb = Instance.new("ReverbSoundEffect")
reverb.DecayTime = 2.6
reverb.WetLevel = -4
reverb.Parent = group

local enabled = true

-- UI ---------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "MusicGui"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local button = Instance.new("TextButton")
button.AnchorPoint = Vector2.new(1, 0)
button.Position = UDim2.new(1, -12, 0, 12)
button.Size = UDim2.fromOffset(46, 46)
button.BackgroundColor3 = Color3.fromRGB(28, 22, 16)
button.BackgroundTransparency = 0.25
button.Font = Enum.Font.GothamBold
button.Text = "♪"
button.TextScaled = true
button.TextColor3 = Color3.fromRGB(255, 232, 190)
button.AutoButtonColor = false
button.Parent = gui
Instance.new("UICorner", button).CornerRadius = UDim.new(1, 0)
local stroke = Instance.new("UIStroke")
stroke.Thickness = 2
stroke.Color = Color3.fromRGB(214, 170, 92)
stroke.Parent = button

button.Activated:Connect(function()
	enabled = not enabled
	TweenService:Create(group, TweenInfo.new(0.6), { Volume = if enabled then settings.Volume else 0 }):Play()
	button.TextTransparency = if enabled then 0 else 0.6
	stroke.Transparency = if enabled then 0 else 0.6
end)

-- Your own tracks ----------------------------------------------------------
if #settings.Tracks > 0 then
	local sound = Instance.new("Sound")
	sound.SoundGroup = group
	sound.Parent = SoundService
	local index = 1
	while true do
		sound.SoundId = settings.Tracks[index]
		sound:Play()
		sound.Ended:Wait()
		index = (index % #settings.Tracks) + 1
	end
end

-- Generated gamelan-style melody ---------------------------------------------
local ids = {}
for _, n in ipairs(Config.PIANO_NOTES) do
	ids[n.Name] = n.SoundId
end

local pool = {}
for i = 1, 8 do
	local s = Instance.new("Sound")
	s.SoundGroup = group
	s.Parent = SoundService
	pool[i] = s
end
local nextVoice = 1
local function strike(note: string, pitch: number, volume: number)
	local id = ids[note]
	if not id then return end
	local s = pool[nextVoice]
	nextVoice = (nextVoice % #pool) + 1
	s.SoundId = id
	s.PlaybackSpeed = pitch
	s.Volume = volume
	s.TimePosition = 0
	s:Play()
end

-- pelog-like five tone set
local scale = { "C4", "C#4", "D#4", "G4", "G#4", "C5" }
local phrases = {
	{ 1, 3, 4, 3, 1, 2, 3, 0 },
	{ 4, 5, 4, 3, 2, 3, 1, 0 },
	{ 3, 4, 6, 5, 4, 3, 2, 0 },
	{ 2, 3, 1, 2, 3, 4, 3, 0 },
}
local beat = 0.75

task.wait(3)
local bar = 0
while true do
	local phrase = phrases[(bar % #phrases) + 1]
	-- gong ageng on the first beat of every phrase (very low, soft)
	strike("C4", 0.25, 0.9)
	for i, step in ipairs(phrase) do
		if step > 0 then
			strike(scale[step], 0.5, 0.55) -- saron/bonang voice
			if i % 2 == 1 then
				strike(scale[step], 1.0, 0.18) -- light upper ornament
			end
		end
		if i == 4 then
			strike("G4", 0.25, 0.35) -- kempul
		end
		task.wait(beat)
	end
	bar += 1
	if bar % 8 == 0 then
		task.wait(beat * 6) -- short rest so it never feels repetitive
	end
end
