--!strict
--[[
	Music.client.luau — compact music player
	Collapsed: a small pill (top-right) showing the current title.
	Expanded: title/artist, seekable progress bar, prev / play / next,
	repeat toggle, draggable volume slider with mute. Settings are kept per
	player for the session. With no tracks in Config.MUSIC.Tracks it plays the
	built-in gamelan loop ("Gamelan Senja").
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local player = Players.LocalPlayer
local settings = Config.MUSIC or { Tracks = {}, Volume = 0.35 }

-- palette: one accent, everything else neutral
local BG = Color3.fromRGB(20, 18, 16)
local SURFACE = Color3.fromRGB(34, 31, 28)
local TEXT = Color3.fromRGB(240, 234, 224)
local MUTED = Color3.fromRGB(150, 142, 132)
local ACCENT = Color3.fromRGB(222, 170, 92)
local FAST = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

-- audio ---------------------------------------------------------------------
local group = Instance.new("SoundGroup")
group.Name = "BackgroundMusic"
group.Parent = SoundService

local volume = settings.Volume
local muted = false
local repeatOne = false
local function applyVolume()
	group.Volume = if muted then 0 else volume
end
applyVolume()

type Track = { Id: string?, Title: string, Artist: string }
local tracks: { Track } = {}
for _, t in ipairs(settings.Tracks) do
	if type(t) == "string" then
		table.insert(tracks, { Id = t, Title = "Track " .. (#tracks + 1), Artist = "" })
	else
		table.insert(tracks, { Id = t.Id, Title = t.Title or ("Track " .. (#tracks + 1)), Artist = t.Artist or "" })
	end
end
local GENERATED = #tracks == 0
if GENERATED then
	tracks = { { Id = nil, Title = "Gamelan Senja", Artist = "Pelog · live" } }
end

local sound = Instance.new("Sound")
sound.SoundGroup = group
sound.Parent = SoundService

local index = 1
local playing = true

-- built-in gamelan loop
local noteIds = {}
for _, n in ipairs(Config.PIANO_NOTES) do noteIds[n.Name] = n.SoundId end
local voices = {}
for i = 1, 8 do
	local v = Instance.new("Sound")
	v.SoundGroup = group
	v.Parent = SoundService
	voices[i] = v
end
local voice = 1
local function strike(note: string, pitch: number, vol: number)
	local v = voices[voice]
	voice = voice % #voices + 1
	v.SoundId = noteIds[note] or ""
	v.PlaybackSpeed = pitch
	v.Volume = vol
	v.TimePosition = 0
	v:Play()
end
if GENERATED then
	task.spawn(function()
		local scale = { "C4", "C#4", "D#4", "G4", "G#4", "C5" }
		local phrases = { { 1, 3, 4, 3, 1, 2, 3, 0 }, { 4, 5, 4, 3, 2, 3, 1, 0 }, { 3, 4, 6, 5, 4, 3, 2, 0 }, { 2, 3, 1, 2, 3, 4, 3, 0 } }
		local bar = 0
		task.wait(2)
		while true do
			if playing then
				strike("C4", 0.25, 0.9)
				for i, step in ipairs(phrases[bar % #phrases + 1]) do
					if not playing then break end
					if step > 0 then
						strike(scale[step], 0.5, 0.55)
						if i % 2 == 1 then strike(scale[step], 1.0, 0.18) end
					end
					if i == 4 then strike("G4", 0.25, 0.35) end
					task.wait(0.75)
				end
				bar += 1
			else
				task.wait(0.2)
			end
		end
	end)
end

-- UI helpers ------------------------------------------------------------------
local function new(class: string, props: { [string]: any }, parent: Instance?): any
	local inst = Instance.new(class)
	for k, v in pairs(props) do (inst :: any)[k] = v end
	inst.Parent = parent
	return inst
end
local function round(inst: Instance, r: number)
	new("UICorner", { CornerRadius = UDim.new(0, r) }, inst)
end
local function text(parent: Instance, props: { [string]: any }): TextLabel
	local base = { BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextColor3 = TEXT, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }
	for k, v in pairs(props) do base[k] = v end
	return new("TextLabel", base, parent)
end
local function iconButton(parent: Instance, glyph: string, size: number, filled: boolean): TextButton
	local b = new("TextButton", {
		Size = UDim2.fromOffset(size, size), AutoButtonColor = false, Text = glyph,
		Font = Enum.Font.GothamBold, TextSize = math.floor(size * 0.42),
		TextColor3 = if filled then BG else TEXT,
		BackgroundColor3 = if filled then ACCENT else SURFACE,
		BackgroundTransparency = if filled then 0 else 1,
	}, parent)
	round(b, size)
	local sc = new("UIScale", {}, b)
	b.MouseButton1Down:Connect(function() TweenService:Create(sc, FAST, { Scale = 0.9 }):Play() end)
	b.MouseButton1Up:Connect(function() TweenService:Create(sc, FAST, { Scale = 1 }):Play() end)
	b.MouseLeave:Connect(function() TweenService:Create(sc, FAST, { Scale = 1 }):Play() end)
	return b
end
local function fmt(t: number): string
	t = math.max(0, math.floor(t))
	return string.format("%d:%02d", t // 60, t % 60)
end

local gui = new("ScreenGui", { Name = "MusicPlayer", ResetOnSpawn = false, DisplayOrder = 6, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))

-- collapsed pill
local pill = new("TextButton", {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 12), Size = UDim2.fromOffset(150, 36),
	BackgroundColor3 = BG, BackgroundTransparency = 0.12, AutoButtonColor = false, Text = "",
}, gui)
round(pill, 18)
new("UIStroke", { Color = Color3.fromRGB(255, 255, 255), Transparency = 0.9, Thickness = 1 }, pill)
local pillDot = new("Frame", { Size = UDim2.fromOffset(8, 8), Position = UDim2.fromOffset(14, 14), BackgroundColor3 = ACCENT }, pill)
round(pillDot, 4)
local pillText = text(pill, { Position = UDim2.fromOffset(30, 0), Size = UDim2.new(1, -40, 1, 0), TextSize = 13, Font = Enum.Font.GothamMedium })

-- expanded card
local card = new("Frame", {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 56), Size = UDim2.fromOffset(270, 196),
	BackgroundColor3 = BG, BackgroundTransparency = 0.06, Visible = false,
}, gui)
round(card, 16)
new("UIStroke", { Color = Color3.fromRGB(255, 255, 255), Transparency = 0.9, Thickness = 1 }, card)
new("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16), PaddingTop = UDim.new(0, 14), PaddingBottom = UDim.new(0, 14) }, card)
local cardScale = new("UIScale", { Scale = 0.96 }, card)

local title = text(card, { Size = UDim2.new(1, -30, 0, 18), Font = Enum.Font.GothamBold, TextSize = 15 })
local artist = text(card, { Position = UDim2.fromOffset(0, 20), Size = UDim2.new(1, -30, 0, 14), TextSize = 12, TextColor3 = MUTED })
local close = iconButton(card, "×", 26, false)
close.AnchorPoint = Vector2.new(1, 0)
close.Position = UDim2.new(1, 6, 0, -4)
close.TextColor3 = MUTED

-- progress
local track = new("TextButton", { Position = UDim2.fromOffset(0, 50), Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, card)
local rail = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = SURFACE }, track)
round(rail, 2)
local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = TEXT }, rail)
round(fill, 2)
local elapsed = text(card, { Position = UDim2.fromOffset(0, 68), Size = UDim2.fromOffset(60, 12), TextSize = 11, TextColor3 = MUTED, Font = Enum.Font.GothamMedium })
local total = text(card, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 68), Size = UDim2.fromOffset(60, 12), TextSize = 11, TextColor3 = MUTED, TextXAlignment = Enum.TextXAlignment.Right, Font = Enum.Font.GothamMedium })

-- transport
local row = new("Frame", { Position = UDim2.fromOffset(0, 88), Size = UDim2.new(1, 0, 0, 48), BackgroundTransparency = 1 }, card)
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 14) }, row)
local repeatBtn = iconButton(row, "↻", 32, false)
local prevBtn = iconButton(row, "⏮", 38, false)
local playBtn = iconButton(row, "❚❚", 48, true)
local nextBtn = iconButton(row, "⏭", 38, false)
local muteBtn = iconButton(row, "♪", 32, false)

-- volume
local volRow = new("Frame", { Position = UDim2.fromOffset(0, 148), Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1 }, card)
text(volRow, { Size = UDim2.fromOffset(34, 20), Text = "VOL", TextSize = 11, TextColor3 = MUTED, Font = Enum.Font.GothamBold })
local volHit = new("TextButton", { Position = UDim2.fromOffset(40, 0), Size = UDim2.new(1, -78, 1, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, volRow)
local volRail = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = SURFACE }, volHit)
round(volRail, 2)
local volFill = new("Frame", { Size = UDim2.fromScale(volume, 1), BackgroundColor3 = ACCENT }, volRail)
round(volFill, 2)
local knob = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(volume, 0.5), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = TEXT }, volRail)
round(knob, 7)
local volPct = text(volRow, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(32, 20), TextSize = 11, TextColor3 = MUTED, TextXAlignment = Enum.TextXAlignment.Right, Font = Enum.Font.GothamMedium })

-- state -> UI ----------------------------------------------------------------
local function refresh()
	local t = tracks[index]
	title.Text = t.Title
	artist.Text = if t.Artist ~= "" then t.Artist else " "
	pillText.Text = (if playing then "" else "Jeda · ") .. t.Title
	playBtn.Text = if playing then "❚❚" else "▶"
	repeatBtn.TextColor3 = if repeatOne then ACCENT else MUTED
	muteBtn.Text = if muted or volume == 0 then "×" else "♪"
	muteBtn.TextColor3 = if muted then ACCENT else TEXT
	volPct.Text = string.format("%d%%", math.floor(volume * 100 + 0.5))
	volFill.Size = UDim2.fromScale(volume, 1)
	knob.Position = UDim2.fromScale(volume, 0.5)
	prevBtn.TextTransparency = if #tracks > 1 then 0 else 0.6
	nextBtn.TextTransparency = if #tracks > 1 then 0 else 0.6
	TweenService:Create(pillDot, FAST, { BackgroundTransparency = if playing then 0 else 0.7 }):Play()
end

local function load(i: number)
	index = (i - 1) % #tracks + 1
	local t = tracks[index]
	if t.Id then
		sound.SoundId = t.Id
		sound.TimePosition = 0
		if playing then sound:Play() end
	end
	refresh()
end

local function setPlaying(on: boolean)
	playing = on
	if not GENERATED then
		if on then sound:Resume() else sound:Pause() end
		if on and not sound.IsPlaying then sound:Play() end
	end
	refresh()
end

sound.Ended:Connect(function()
	if repeatOne then load(index) else load(index + 1) end
end)

playBtn.Activated:Connect(function() setPlaying(not playing) end)
nextBtn.Activated:Connect(function() if #tracks > 1 then load(index + 1) end end)
prevBtn.Activated:Connect(function()
	if not GENERATED and sound.TimePosition > 3 then sound.TimePosition = 0 elseif #tracks > 1 then load(index - 1) end
end)
repeatBtn.Activated:Connect(function() repeatOne = not repeatOne refresh() end)
muteBtn.Activated:Connect(function() muted = not muted applyVolume() refresh() end)

-- dragging (volume + seek) works with touch and mouse
local dragging: string? = nil
local function setFromX(kind: string, x: number)
	if kind == "vol" then
		local a = math.clamp((x - volRail.AbsolutePosition.X) / volRail.AbsoluteSize.X, 0, 1)
		volume = a
		muted = false
		applyVolume()
		refresh()
	elseif kind == "seek" and not GENERATED and sound.TimeLength > 0 then
		local a = math.clamp((x - rail.AbsolutePosition.X) / rail.AbsoluteSize.X, 0, 1)
		sound.TimePosition = a * sound.TimeLength
	end
end
local function beginDrag(kind: string, target: GuiObject)
	target.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = kind
			setFromX(kind, input.Position.X)
			if kind == "vol" then TweenService:Create(knob, FAST, { Size = UDim2.fromOffset(18, 18) }):Play() end
		end
	end)
end
beginDrag("vol", volHit)
beginDrag("seek", track)
UserInputService.InputChanged:Connect(function(input)
	if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		setFromX(dragging, input.Position.X)
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		if dragging == "vol" then TweenService:Create(knob, FAST, { Size = UDim2.fromOffset(14, 14) }):Play() end
		dragging = nil
	end
end)

-- open / close
local open = false
local function setOpen(on: boolean)
	open = on
	if on then
		card.Visible = true
		cardScale.Scale = 0.96
		card.BackgroundTransparency = 0.4
		TweenService:Create(cardScale, FAST, { Scale = 1 }):Play()
		TweenService:Create(card, FAST, { BackgroundTransparency = 0.06 }):Play()
	else
		local tw = TweenService:Create(cardScale, FAST, { Scale = 0.96 })
		tw:Play()
		tw.Completed:Once(function() if not open then card.Visible = false end end)
	end
end
pill.Activated:Connect(function() setOpen(not open) end)
close.Activated:Connect(function() setOpen(false) end)

-- progress ticker
RunService.RenderStepped:Connect(function()
	if not open then return end
	if GENERATED then
		fill.Size = UDim2.fromScale(1, 1)
		fill.BackgroundTransparency = 0.7
		elapsed.Text = "LIVE"
		total.Text = ""
	else
		local len = sound.TimeLength
		fill.Size = UDim2.fromScale(if len > 0 then sound.TimePosition / len else 0, 1)
		elapsed.Text = fmt(sound.TimePosition)
		total.Text = if len > 0 then fmt(len) else "--:--"
	end
end)

load(1)
