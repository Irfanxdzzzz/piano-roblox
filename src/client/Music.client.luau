--!strict
--[[
	Music.client.luau — compact music player
	Collapsed: a slim bar beside the Roblox topbar buttons (chat / mic) showing the current title.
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
local BG = Color3.fromRGB(18, 16, 14)
local SURFACE = Color3.fromRGB(58, 52, 46)
local TEXT = Color3.fromRGB(244, 238, 228)
local MUTED = Color3.fromRGB(156, 146, 134)
local ACCENT = Color3.fromRGB(232, 172, 90)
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

-- UI ---------------------------------------------------------------------------
local Icons = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Icons"))
local FONT = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium)
local FONT_BOLD = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold)

local function new(class: string, props: { [string]: any }, parent: Instance?): any
	local inst = Instance.new(class)
	for k, v in pairs(props) do (inst :: any)[k] = v end
	inst.Parent = parent
	return inst
end
local function round(inst: Instance, r: number)
	new("UICorner", { CornerRadius = UDim.new(0, r) }, inst)
end
local function label(parent: Instance, props: { [string]: any }): TextLabel
	local base = { BackgroundTransparency = 1, FontFace = FONT, TextColor3 = TEXT, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }
	for k, v in pairs(props) do base[k] = v end
	return new("TextLabel", base, parent)
end
local function pressable(b: GuiButton)
	local sc = new("UIScale", {}, b)
	b.MouseButton1Down:Connect(function() TweenService:Create(sc, FAST, { Scale = 0.88 }):Play() end)
	b.MouseButton1Up:Connect(function() TweenService:Create(sc, FAST, { Scale = 1 }):Play() end)
	b.MouseLeave:Connect(function() TweenService:Create(sc, FAST, { Scale = 1 }):Play() end)
end
local function iconButton(parent: Instance, size: number, filled: boolean): TextButton
	local b = new("TextButton", {
		Size = UDim2.fromOffset(size, size), AutoButtonColor = false, Text = "",
		BackgroundColor3 = if filled then TEXT else SURFACE, BackgroundTransparency = if filled then 0 else 1,
	}, parent)
	round(b, size)
	pressable(b)
	return b
end
local function setIcon(b: Instance, build: (Instance, Color3) -> Instance, color: Color3)
	for _, c in ipairs(b:GetChildren()) do
		if c:IsA("Frame") and string.sub(c.Name, 1, 4) == "Icon" then c:Destroy() end
	end
	local inner = new("Frame", { Name = "IconBox", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.62, 0.62) }, nil)
	inner.Name = "IconBox"
	for _, c in ipairs(b:GetChildren()) do
		if c.Name == "IconBox" then c:Destroy() end
	end
	inner.Parent = b
	build(inner, color)
end
local function fmt(t: number): string
	t = math.max(0, math.floor(t))
	return string.format("%d:%02d", t // 60, t % 60)
end

local gui = new("ScreenGui", { Name = "MusicPlayer", ResetOnSpawn = false, DisplayOrder = 6, ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets }, player:WaitForChild("PlayerGui"))

-- Top-centre bar: title + compact controls, expands downward for seek & volume
local bar = new("Frame", {
	-- With TopbarSafeInsets, X = 0 is right after Roblox's own top-left
	-- buttons (menu, chat and the mic once voice is on), so the player always
	-- sits beside them, never on top of them.
	AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 5), Size = UDim2.fromOffset(230, 44),
	BackgroundColor3 = BG, BackgroundTransparency = 0.18, ClipsDescendants = true,
}, gui)
round(bar, 14)
new("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 0.88, Thickness = 1 }, bar)

-- thin live progress line along the bottom edge of the collapsed bar
local miniRail = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 0, 43), Size = UDim2.new(1, -28, 0, 2), BackgroundColor3 = SURFACE, BorderSizePixel = 0 }, bar)
round(miniRail, 1)
local miniFill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = ACCENT, BorderSizePixel = 0 }, miniRail)
round(miniFill, 1)

-- equaliser bars (animated while playing)
local eq = new("Frame", { Position = UDim2.fromOffset(14, 13), Size = UDim2.fromOffset(16, 16), BackgroundTransparency = 1 }, bar)
local eqBars = {}
for i = 1, 3 do
	local b = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new((i - 1) * 0.37, 0, 1, 0), Size = UDim2.new(0, 3, 0.5, 0), BackgroundColor3 = ACCENT, BorderSizePixel = 0 }, eq)
	round(b, 1)
	eqBars[i] = b
end

local title = label(bar, { Position = UDim2.fromOffset(40, 6), Size = UDim2.new(1, -118, 0, 16), FontFace = FONT_BOLD, TextSize = 13 })
local artist = label(bar, { Position = UDim2.fromOffset(40, 22), Size = UDim2.new(1, -118, 0, 14), TextSize = 11, TextColor3 = MUTED })

local controls = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 4), Size = UDim2.fromOffset(72, 36), BackgroundTransparency = 1 }, bar)
new("UISizeConstraint", { MaxSize = Vector2.new(106, 36) }, controls)
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 2) }, controls)
local playBtn = iconButton(controls, 32, true)
playBtn.LayoutOrder = 1
local nextBtn = iconButton(controls, 32, false)
nextBtn.LayoutOrder = 2
local moreBtn = iconButton(controls, 32, false)
moreBtn.LayoutOrder = 3
setIcon(nextBtn, function(p, c) return Icons.skip(p, c, false) end, TEXT)
setIcon(moreBtn, Icons.chevronDown, MUTED)

-- expanded section
local panel = new("Frame", { Position = UDim2.fromOffset(14, 52), Size = UDim2.new(1, -28, 0, 92), BackgroundTransparency = 1 }, bar)

local seekHit = new("TextButton", { Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, panel)
local rail = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = SURFACE, BorderSizePixel = 0 }, seekHit)
round(rail, 2)
local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = TEXT, BorderSizePixel = 0 }, rail)
round(fill, 2)
local elapsed = label(panel, { Position = UDim2.fromOffset(0, 20), Size = UDim2.fromOffset(60, 12), TextSize = 10, TextColor3 = MUTED })
local total = label(panel, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 20), Size = UDim2.fromOffset(60, 12), TextSize = 10, TextColor3 = MUTED, TextXAlignment = Enum.TextXAlignment.Right })

local row = new("Frame", { Position = UDim2.fromOffset(0, 44), Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1 }, panel)
local prevBtn = iconButton(row, 32, false)
prevBtn.Position = UDim2.fromOffset(0, 2)
local repeatBtn = iconButton(row, 32, false)
repeatBtn.Position = UDim2.fromOffset(34, 2)
repeatBtn.Visible = false
local muteBtn = iconButton(row, 32, false)
muteBtn.Position = UDim2.fromOffset(40, 2)
setIcon(prevBtn, function(p, c) return Icons.skip(p, c, true) end, TEXT)

local volHit = new("TextButton", { Position = UDim2.fromOffset(82, 0), Size = UDim2.new(1, -120, 1, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, row)
local volRail = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = SURFACE, BorderSizePixel = 0 }, volHit)
round(volRail, 2)
local volFill = new("Frame", { Size = UDim2.fromScale(volume, 1), BackgroundColor3 = ACCENT, BorderSizePixel = 0 }, volRail)
round(volFill, 2)
local knob = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(volume, 0.5), Size = UDim2.fromOffset(12, 12), BackgroundColor3 = TEXT, BorderSizePixel = 0 }, volRail)
round(knob, 6)
local volPct = label(row, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(32, 36), TextSize = 11, TextColor3 = MUTED, TextXAlignment = Enum.TextXAlignment.Right })

-- state -> UI ----------------------------------------------------------------
local function refresh()
	local t = tracks[index]
	title.Text = t.Title
	artist.Text = if t.Artist ~= "" then t.Artist else " "
	setIcon(playBtn, if playing then Icons.pause else Icons.play, BG)
	setIcon(repeatBtn, Icons.repeatLoop, if repeatOne then ACCENT else MUTED)
	setIcon(muteBtn, function(p, c) return Icons.volume(p, c, muted or volume == 0) end, if muted then ACCENT else TEXT)
	volPct.Text = string.format("%d", math.floor(volume * 100 + 0.5))
	volFill.Size = UDim2.fromScale(volume, 1)
	knob.Position = UDim2.fromScale(volume, 0.5)
	nextBtn.Visible = #tracks > 1
	prevBtn.BackgroundTransparency = 1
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

local lastShown = true
local function setPlaying(on: boolean)
	playing = on
	lastShown = on
	if not GENERATED then
		if on then
			if sound.TimePosition > 0 then sound:Resume() else sound:Play() end
		else
			sound:Pause()
		end
	end
	refresh()
end

sound.Looped = #tracks == 1
sound.Ended:Connect(function()
	if not sound.Looped then load(index + 1) end
end)

-- Watchdog: the icon always matches what is really heard. If the track
-- stopped by itself while we think it is playing, restart it; if Roblox
-- paused it (e.g. audio interruption), show the play icon.
local stalled = 0
RunService.Heartbeat:Connect(function(dt)
	if GENERATED then return end
	if playing and not sound.IsPlaying and sound.IsLoaded then
		stalled += dt
		if stalled > 0.6 then
			stalled = 0
			sound.TimePosition = 0
			sound:Play()
		end
	else
		stalled = 0
	end
	local audible = playing and (sound.IsPlaying or not sound.IsLoaded)
	if audible ~= lastShown then
		lastShown = audible
		setIcon(playBtn, if audible then Icons.pause else Icons.play, BG)
	end
end)

playBtn.Activated:Connect(function() setPlaying(not playing) end)
nextBtn.Activated:Connect(function() if #tracks > 1 then load(index + 1) end end)
prevBtn.Activated:Connect(function()
	if not GENERATED and sound.TimePosition > 3 then sound.TimePosition = 0 elseif #tracks > 1 then load(index - 1) end
end)
repeatBtn.Activated:Connect(function() repeatOne = not repeatOne refresh() end)
muteBtn.Activated:Connect(function() muted = not muted applyVolume() refresh() end)

-- dragging (volume + seek), touch and mouse
local dragging: string? = nil
local function setFromX(kind: string, x: number)
	if kind == "vol" then
		volume = math.clamp((x - volRail.AbsolutePosition.X) / volRail.AbsoluteSize.X, 0, 1)
		muted = false
		applyVolume()
		refresh()
	elseif kind == "seek" and not GENERATED and sound.TimeLength > 0 then
		sound.TimePosition = math.clamp((x - rail.AbsolutePosition.X) / rail.AbsoluteSize.X, 0, 1) * sound.TimeLength
	end
end
local function beginDrag(kind: string, target: GuiObject)
	target.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = kind
			setFromX(kind, input.Position.X)
			if kind == "vol" then TweenService:Create(knob, FAST, { Size = UDim2.fromOffset(16, 16) }):Play() end
		end
	end)
end
beginDrag("vol", volHit)
beginDrag("seek", seekHit)
UserInputService.InputChanged:Connect(function(input)
	if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		setFromX(dragging, input.Position.X)
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		if dragging == "vol" then TweenService:Create(knob, FAST, { Size = UDim2.fromOffset(12, 12) }):Play() end
		dragging = nil
	end
end)

-- expand / collapse
local open = false
local SLOW = TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
moreBtn.Activated:Connect(function()
	open = not open
	-- vertically centred on the topbar row when closed; grows downward when open
	local top = bar.AbsolutePosition.Y - gui.AbsolutePosition.Y
	bar.AnchorPoint = Vector2.new(0, 0)
	bar.Position = UDim2.new(0, 10, 0, top)
	if not open then
		task.delay(0.3, function()
			if not open then
				bar.AnchorPoint = Vector2.new(0, 0.5)
				bar.Position = UDim2.new(0, 10, 0.5, 5)
			end
		end)
	end
	TweenService:Create(bar, SLOW, { Size = UDim2.fromOffset(if open then 300 else 230, if open then 148 else 44) }):Play()
	TweenService:Create(miniRail, SLOW, { BackgroundTransparency = if open then 1 else 0 }):Play()
	TweenService:Create(miniFill, SLOW, { BackgroundTransparency = if open then 1 else 0 }):Play()
	local box = moreBtn:FindFirstChild("IconBox")
	if box then TweenService:Create(box, SLOW, { Rotation = if open then 180 else 0 }):Play() end
end)

-- ticker: progress + equaliser
RunService.RenderStepped:Connect(function()
	local now = os.clock()
	for i, b in ipairs(eqBars) do
		local hgt = if playing then 0.3 + 0.7 * math.abs(math.sin(now * (3 + i * 1.3) + i)) else 0.25
		b.Size = UDim2.new(0, 3, hgt, 0)
	end
	local a = 0
	if GENERATED then
		a = 1
		elapsed.Text = "LIVE"
		total.Text = ""
	else
		local len = sound.TimeLength
		a = if len > 0 then sound.TimePosition / len else 0
		elapsed.Text = fmt(sound.TimePosition)
		total.Text = if len > 0 then fmt(len) else "--:--"
	end
	fill.Size = UDim2.fromScale(a, 1)
	miniFill.Size = UDim2.fromScale(a, 1)
end)

load(1)
