--!strict
--[[
	PianoKeyboard.client.luau — on-screen 88-key keyboard
	Shown only while seated on the grand piano bench.
	- Full A0..C8 keyboard in a horizontally scrollable strip (2-finger
	  friendly: each key is a real button, glissando by sliding a finger
	  across keys), with octave labels on every C.
	- Range bar on top shows where you are on the full keyboard; drag it or
	  tap the arrows to jump an octave.
	- Multi-touch: several fingers play chords.
	- Pressed keys light up locally at once (no waiting for the server) and
	  the world key dips; other players' notes animate the world keys too.
	- PC: keys A W S E D F T G Y H U J K play one octave from the visible
	  start, Z / X shift octave.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local PianoNotes = require(Shared:WaitForChild("PianoNotes"))
local noteEvent = ReplicatedStorage:WaitForChild("PianoNote") :: RemoteEvent

local IVORY = Color3.fromRGB(246, 242, 232)
local EBONY = Color3.fromRGB(22, 20, 20)
local LIT = Color3.fromRGB(240, 186, 104)
-- Pressed-key / falling-note colour per pitch class (warm sunset spectrum)
local NOTE_COLORS = {
	Color3.fromRGB(255, 120, 96), Color3.fromRGB(255, 146, 84), Color3.fromRGB(255, 176, 76),
	Color3.fromRGB(255, 206, 86), Color3.fromRGB(226, 220, 96), Color3.fromRGB(150, 214, 120),
	Color3.fromRGB(96, 206, 170), Color3.fromRGB(90, 190, 230), Color3.fromRGB(110, 156, 246),
	Color3.fromRGB(150, 128, 246), Color3.fromRGB(198, 118, 236), Color3.fromRGB(240, 112, 176),
}
local function noteColor(name: string): Color3
	local k = PianoNotes.ByName[name]
	return if k then NOTE_COLORS[k.Midi % 12 + 1] else LIT
end
local PANEL = Color3.fromRGB(16, 14, 12)
local MUTED = Color3.fromRGB(150, 140, 128)

local gui = Instance.new("ScreenGui")
gui.Name = "PianoKeyboardGui"
gui.ResetOnSpawn = false
gui.Enabled = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 8
gui.Parent = player:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(0.5, 1)
panel.Position = UDim2.new(0.5, 0, 1, -6)
panel.Size = UDim2.new(1, -12, 0.62, 0)
panel.BackgroundColor3 = PANEL
panel.BackgroundTransparency = 0.12
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 14)
local stroke = Instance.new("UIStroke")
stroke.Color = Color3.new(1, 1, 1)
stroke.Transparency = 0.9
stroke.Parent = panel

-- range bar (mini map of all 88 keys)
local mini = Instance.new("Frame")
mini.Position = UDim2.new(0, 44, 0, 8)
mini.Size = UDim2.new(1, -88, 0, 14)
mini.BackgroundColor3 = Color3.fromRGB(44, 40, 36)
mini.Parent = panel
Instance.new("UICorner", mini).CornerRadius = UDim.new(0, 4)
local window = Instance.new("Frame")
window.BackgroundColor3 = LIT
window.BackgroundTransparency = 0.55
window.Size = UDim2.new(0.3, 0, 1, 0)
window.Parent = mini
Instance.new("UICorner", window).CornerRadius = UDim.new(0, 4)
local windowStroke = Instance.new("UIStroke")
windowStroke.Color = LIT
windowStroke.Thickness = 1.5
windowStroke.Parent = window

local function arrow(x: number, dir: number): TextButton
	local b = Instance.new("TextButton")
	b.AnchorPoint = Vector2.new(if dir < 0 then 0 else 1, 0)
	b.Position = UDim2.new(x, if dir < 0 then 8 else -8, 0, 4)
	b.Size = UDim2.fromOffset(30, 22)
	b.BackgroundColor3 = Color3.fromRGB(44, 40, 36)
	b.AutoButtonColor = false
	b.Text = ""
	b.Parent = panel
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
	-- chevron drawn with two bars
	for _, s in ipairs({ -1, 1 }) do
		local bar = Instance.new("Frame")
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Position = UDim2.fromScale(0.5, 0.5 + s * 0.13)
		bar.Size = UDim2.fromOffset(9, 2)
		bar.Rotation = s * dir * -40
		bar.BackgroundColor3 = Color3.fromRGB(236, 228, 214)
		bar.BorderSizePixel = 0
		bar.Parent = b
	end
	return b
end
local leftBtn = arrow(0, -1)
local rightBtn = arrow(1, 1)

local scroller = Instance.new("ScrollingFrame")
scroller.AnchorPoint = Vector2.new(0, 1)
scroller.Position = UDim2.new(0, 8, 1, -8)
scroller.Size = UDim2.new(1, -16, 0.5, -8)
scroller.BackgroundTransparency = 1
scroller.BorderSizePixel = 0
scroller.ScrollBarThickness = 0
scroller.ScrollingDirection = Enum.ScrollingDirection.X
scroller.ScrollingEnabled = false -- moved with the range bar, so fingers play instead of scroll
scroller.ElasticBehavior = Enum.ElasticBehavior.Never
scroller.Parent = panel

-- Falling-notes lane: each played note rises from its key as a glowing bar
-- (held longer = longer bar), the way the Papiano visualizer draws them.
local lane = Instance.new("Frame")
lane.Name = "NoteLane"
lane.AnchorPoint = Vector2.new(0, 1)
lane.Position = UDim2.new(0, 8, 0.5, 2)
lane.Size = UDim2.new(1, -16, 0.5, -34)
lane.BackgroundColor3 = Color3.fromRGB(10, 9, 8)
lane.BackgroundTransparency = 0.35
lane.ClipsDescendants = true
lane.Parent = panel
Instance.new("UICorner", lane).CornerRadius = UDim.new(0, 8)
local laneGrad = Instance.new("UIGradient")
laneGrad.Rotation = 90
laneGrad.Transparency = NumberSequence.new(0.6, 0)
laneGrad.Parent = lane

local strip = Instance.new("Frame")
strip.BackgroundTransparency = 1
strip.Parent = scroller

local WHITE_W = 38
local buttons: { [string]: GuiButton } = {}
local baseColor: { [string]: Color3 } = {}

local function layout()
	local h = scroller.AbsoluteSize.Y
	local total = PianoNotes.WhiteCount * WHITE_W
	strip.Size = UDim2.fromOffset(total, h)
	scroller.CanvasSize = UDim2.fromOffset(total, h)
	for _, key in ipairs(PianoNotes.Keys) do
		local b = buttons[key.Name]
		if key.Black then
			local w = WHITE_W * 0.6
			b.Size = UDim2.fromOffset(w, h * 0.6)
			b.Position = UDim2.fromOffset(key.WhiteIndex * WHITE_W + key.Shift * WHITE_W - w / 2, 0)
		else
			b.Size = UDim2.fromOffset(WHITE_W - 2, h)
			b.Position = UDim2.fromOffset((key.WhiteIndex - 1) * WHITE_W + 1, 0)
		end
	end
end

for _, key in ipairs(PianoNotes.Keys) do
	local b = Instance.new("TextButton")
	b.Name = key.Name
	b.AutoButtonColor = false
	b.Text = ""
	b.BorderSizePixel = 0
	b.BackgroundColor3 = if key.Black then EBONY else IVORY
	b.ZIndex = if key.Black then 3 else 2
	b.Parent = strip
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, if key.Black then 4 else 6)
	c.Parent = b
	if key.Black then
		local sheen = Instance.new("UIGradient")
		sheen.Rotation = 90
		sheen.Color = ColorSequence.new(Color3.fromRGB(70, 66, 64), Color3.fromRGB(255, 255, 255))
		sheen.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(0.25, 0), NumberSequenceKeypoint.new(1, 0) })
		sheen.Parent = b
	end
	if string.sub(key.Name, 1, 1) == "C" and not key.Black then
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.AnchorPoint = Vector2.new(0.5, 1)
		l.Position = UDim2.new(0.5, 0, 1, -6)
		l.Size = UDim2.new(1, 0, 0, 14)
		l.Text = key.Name
		l.TextSize = 11
		l.Font = Enum.Font.GothamMedium
		l.TextColor3 = MUTED
		l.ZIndex = 2
		l.Parent = b
	end
	buttons[key.Name] = b
	baseColor[key.Name] = b.BackgroundColor3
end

-- scrolling via range bar ---------------------------------------------------
local function maxScroll(): number
	return math.max(0, strip.AbsoluteSize.X - scroller.AbsoluteSize.X)
end
local function setScroll(x: number)
	x = math.clamp(x, 0, maxScroll())
	scroller.CanvasPosition = Vector2.new(x, 0)
	local total = math.max(strip.AbsoluteSize.X, 1)
	window.Size = UDim2.new(math.clamp(scroller.AbsoluteSize.X / total, 0.05, 1), 0, 1, 0)
	window.Position = UDim2.new(x / total, 0, 0, 0)
end
local function scrollToNote(name: string)
	local k = PianoNotes.ByName[name]
	if k then setScroll((k.WhiteIndex - 1) * WHITE_W) end
end
leftBtn.Activated:Connect(function() setScroll(scroller.CanvasPosition.X - 7 * WHITE_W) end)
rightBtn.Activated:Connect(function() setScroll(scroller.CanvasPosition.X + 7 * WHITE_W) end)

local draggingMini = false
mini.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		draggingMini = true
	end
end)

-- playing ------------------------------------------------------------------------
local activePiano: Instance? = nil
local held: { [any]: string } = {} -- input object -> note it is holding

local function light(name: string, on: boolean)
	local b = buttons[name]
	if not b then return end
	TweenService:Create(b, TweenInfo.new(if on then 0.03 else 0.25), { BackgroundColor3 = if on then noteColor(name) else baseColor[name] }):Play()
end

local RISE_SPEED = 150 -- px per second
local bars: { { Frame: Frame, Name: string, Holding: boolean, Len: number, Y: number } } = {}

local function spawnBar(name: string, holding: boolean)
	local b = buttons[name]
	if not b then return end
	local key = PianoNotes.ByName[name]
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.BackgroundColor3 = noteColor(name)
	local w = b.AbsoluteSize.X * (if key and key.Black then 0.9 else 0.72)
	local x = b.AbsolutePosition.X + b.AbsoluteSize.X / 2 - lane.AbsolutePosition.X
	f.Size = UDim2.fromOffset(w, 4)
	f.AnchorPoint = Vector2.new(0.5, 1)
	f.Position = UDim2.fromOffset(x, lane.AbsoluteSize.Y)
	f.ZIndex = 4
	f.Parent = lane
	Instance.new("UICorner", f).CornerRadius = UDim.new(0, 3)
	local glow = Instance.new("UIStroke")
	glow.Color = f.BackgroundColor3
	glow.Thickness = 2
	glow.Transparency = 0.5
	glow.Parent = f
	local g = Instance.new("UIGradient")
	g.Rotation = -90
	g.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 200, 200))
	g.Parent = f
	table.insert(bars, { Frame = f, Name = name, Holding = holding, Len = 4, Y = 0 })
end

local function release(name: string)
	for _, bar in ipairs(bars) do
		if bar.Name == name and bar.Holding then
			bar.Holding = false
		end
	end
end

game:GetService("RunService").RenderStepped:Connect(function(dt)
	if not gui.Enabled then return end
	local h = lane.AbsoluteSize.Y
	for i = #bars, 1, -1 do
		local bar = bars[i]
		if bar.Holding then
			bar.Len += RISE_SPEED * dt
		else
			bar.Y += RISE_SPEED * dt
		end
		bar.Frame.Size = UDim2.fromOffset(bar.Frame.Size.X.Offset, math.max(4, bar.Len))
		bar.Frame.Position = UDim2.fromOffset(bar.Frame.Position.X.Offset, h - bar.Y)
		if h - bar.Y - bar.Len < -10 then
			bar.Frame:Destroy()
			table.remove(bars, i)
		end
	end
end)

local function play(name: string)
	if not activePiano then return end
	light(name, true)
	spawnBar(name, true)
	noteEvent:FireServer(name, activePiano, 1)
end

local function keyAt(pos: Vector2): string?
	-- black keys are on top, test them first
	local best: string? = nil
	for _, key in ipairs(PianoNotes.Keys) do
		local b = buttons[key.Name]
		local p, s = b.AbsolutePosition, b.AbsoluteSize
		if pos.X >= p.X and pos.X <= p.X + s.X and pos.Y >= p.Y and pos.Y <= p.Y + s.Y then
			if key.Black then return key.Name end
			best = key.Name
		end
	end
	return best
end

local function inPanel(pos: Vector2): boolean
	local p, s = scroller.AbsolutePosition, scroller.AbsoluteSize
	return pos.X >= p.X and pos.X <= p.X + s.X and pos.Y >= p.Y and pos.Y <= p.Y + s.Y
end

local function screenPos(input: InputObject): Vector2
	return Vector2.new(input.Position.X, input.Position.Y)
end

UserInputService.InputBegan:Connect(function(input)
	if not gui.Enabled then return end
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		local pos = screenPos(input)
		if inPanel(pos) then
			local n = keyAt(pos)
			if n then
				held[input] = n
				play(n)
			end
		end
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if not gui.Enabled then return end
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement then
		local pos = screenPos(input)
		if draggingMini then
			local a = (pos.X - mini.AbsolutePosition.X) / math.max(mini.AbsoluteSize.X, 1)
			setScroll(a * strip.AbsoluteSize.X - scroller.AbsoluteSize.X / 2)
			return
		end
		local prev = held[input]
		if prev then
			-- glissando: sliding onto a new key plays it
			local n = if inPanel(pos) then keyAt(pos) else nil
			if n and n ~= prev then
				light(prev, false)
				release(prev)
				held[input] = n
				play(n)
			end
		end
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		draggingMini = false
		local n = held[input]
		if n then
			light(n, false)
			release(n)
			held[input] = nil
		end
	end
end)

-- PC keys: one octave starting at the first visible C
local QWERTY = { A = 0, W = 1, S = 2, E = 3, D = 4, F = 5, T = 6, G = 7, Y = 8, H = 9, U = 10, J = 11, K = 12 }
local baseOctave = 4
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or not gui.Enabled or input.UserInputType ~= Enum.UserInputType.Keyboard then return end
	local k = input.KeyCode.Name
	if k == "Z" then baseOctave = math.max(1, baseOctave - 1) scrollToNote("C" .. baseOctave) return end
	if k == "X" then baseOctave = math.min(7, baseOctave + 1) scrollToNote("C" .. baseOctave) return end
	local off = QWERTY[k]
	if off then
		local midi = 12 * (baseOctave + 1) + off
		for _, key in ipairs(PianoNotes.Keys) do
			if key.Midi == midi then
				held[input] = key.Name
				play(key.Name)
				break
			end
		end
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Keyboard and held[input] then
		release(held[input])
		light(held[input], false)
		held[input] = nil
	end
end)

-- world key animation (everyone's notes) ----------------------------------------------
local resting: { [BasePart]: CFrame } = {}
noteEvent.OnClientEvent:Connect(function(key: Instance)
	if not key:IsA("BasePart") then return end
	local rest = resting[key] or key.CFrame
	resting[key] = rest
	-- keys pivot at their back edge like a real action
	local back = rest * CFrame.new(0, 0, key.Size.Z / 2)
	local down = back * CFrame.Angles(math.rad(-3.6), 0, 0) * CFrame.new(0, 0, -key.Size.Z / 2)
	key.CFrame = down
	TweenService:Create(key, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = rest }):Play()
	local name = key:GetAttribute("Note")
	-- world key glows in the note colour while it dips
	if type(name) == "string" then
		local base = if key:GetAttribute("Black") then Color3.fromRGB(20, 18, 18) else Color3.fromRGB(246, 240, 226)
		key.Color = noteColor(name)
		key.Material = Enum.Material.Neon
		task.delay(0.16, function()
			key.Material = Enum.Material.SmoothPlastic
			TweenService:Create(key, TweenInfo.new(0.3), { Color = base }):Play()
		end)
	end
	if type(name) == "string" and gui.Enabled then
		local mine = false
		for _, n in pairs(held) do if n == name then mine = true end end
		if not mine then
			light(name, true)
			spawnBar(name, false)
			task.delay(0.14, function() light(name, false) end)
		end
	end
end)

-- seat binding ---------------------------------------------------------------------
local function setSeated(seat: Instance?)
	if seat and seat:IsA("Seat") and seat.Name == "PianoBench_Seat" then
		activePiano = seat:FindFirstAncestor("GrandPiano")
	else
		activePiano = nil
	end
	gui.Enabled = activePiano ~= nil
	if gui.Enabled then
		task.defer(function()
			layout()
			scrollToNote("C3")
		end)
	else
		for input, n in pairs(held) do
			light(n, false)
			held[input] = nil
		end
	end
end

local function bind(character: Model)
	local h = character:WaitForChild("Humanoid", 5)
	if h and h:IsA("Humanoid") then
		h:GetPropertyChangedSignal("SeatPart"):Connect(function() setSeated(h.SeatPart) end)
		setSeated(h.SeatPart)
	end
end
if player.Character then task.spawn(bind, player.Character) end
player.CharacterAdded:Connect(bind)
scroller:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	if gui.Enabled then layout() setScroll(scroller.CanvasPosition.X) end
end)
