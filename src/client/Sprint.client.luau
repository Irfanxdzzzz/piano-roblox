--!strict
--[[
	Sprint.client.luau
	Walk 16 -> sprint 24 studs/s.
	- Mobile: round "LARI" button sitting right above the jump button
	  (follows the jump button's real position/size on every screen), toggle.
	- PC: hold LeftShift.
	Hidden while seated.
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local WALK_SPEED = 16
local SPRINT_SPEED = 24

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local sprinting = false
local seated = false
local humanoid: Humanoid? = nil

local gui = Instance.new("ScreenGui")
gui.Name = "SprintGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 5
gui.Parent = playerGui

-- outer ring
local button = Instance.new("ImageButton")
button.Name = "SprintButton"
button.AnchorPoint = Vector2.new(0.5, 0.5)
button.BackgroundColor3 = Color3.fromRGB(28, 22, 16)
button.BackgroundTransparency = 0.25
button.AutoButtonColor = false
button.Image = ""
button.Size = UDim2.fromOffset(70, 70)
button.Position = UDim2.new(1, -95, 1, -170)
button.Visible = UserInputService.TouchEnabled
button.Parent = gui
Instance.new("UICorner", button).CornerRadius = UDim.new(1, 0)

local gradient = Instance.new("UIGradient")
gradient.Rotation = 90
gradient.Color = ColorSequence.new(Color3.fromRGB(70, 52, 34), Color3.fromRGB(24, 18, 12))
gradient.Parent = button

local ring = Instance.new("UIStroke")
ring.Thickness = 3
ring.Color = Color3.fromRGB(214, 170, 92) -- brass
ring.Transparency = 0.15
ring.Parent = button

-- inner ornament ring
local inner = Instance.new("Frame")
inner.AnchorPoint = Vector2.new(0.5, 0.5)
inner.Position = UDim2.fromScale(0.5, 0.5)
inner.Size = UDim2.fromScale(0.78, 0.78)
inner.BackgroundTransparency = 1
inner.Parent = button
Instance.new("UICorner", inner).CornerRadius = UDim.new(1, 0)
local innerStroke = Instance.new("UIStroke")
innerStroke.Thickness = 1
innerStroke.Color = Color3.fromRGB(214, 170, 92)
innerStroke.Transparency = 0.55
innerStroke.Parent = inner

local icon = Instance.new("TextLabel")
icon.BackgroundTransparency = 1
icon.AnchorPoint = Vector2.new(0.5, 0.5)
icon.Position = UDim2.fromScale(0.5, 0.4)
icon.Size = UDim2.fromScale(0.6, 0.38)
icon.Font = Enum.Font.GothamBlack
icon.Text = "»"
icon.TextScaled = true
icon.TextColor3 = Color3.fromRGB(255, 232, 190)
icon.Parent = button

local label = Instance.new("TextLabel")
label.BackgroundTransparency = 1
label.AnchorPoint = Vector2.new(0.5, 0.5)
label.Position = UDim2.fromScale(0.5, 0.72)
label.Size = UDim2.fromScale(0.62, 0.2)
label.Font = Enum.Font.GothamBold
label.Text = "LARI"
label.TextScaled = true
label.TextColor3 = Color3.fromRGB(255, 232, 190)
label.Parent = button

local scale = Instance.new("UIScale")
scale.Parent = button

-- Keep the button centred right above the Roblox jump button.
local function placeAboveJump()
	local touchGui = playerGui:FindFirstChild("TouchGui")
	local frame = touchGui and touchGui:FindFirstChild("TouchControlFrame")
	local jump = frame and frame:FindFirstChild("JumpButton")
	if jump and jump:IsA("GuiObject") and jump.AbsoluteSize.X > 0 then
		local size = math.floor(jump.AbsoluteSize.X * 0.68)
		local inset = gui.AbsolutePosition.Y
		local centre = jump.AbsolutePosition + jump.AbsoluteSize * 0.5
		button.Size = UDim2.fromOffset(size, size)
		button.Position = UDim2.fromOffset(centre.X, centre.Y - jump.AbsoluteSize.Y * 0.5 - size * 0.5 - 10 - inset)
	end
end

local function refresh()
	button.Visible = UserInputService.TouchEnabled and not seated
	local on = sprinting
	TweenService:Create(button, TweenInfo.new(0.18), { BackgroundTransparency = if on then 0.05 else 0.25 }):Play()
	gradient.Color = if on
		then ColorSequence.new(Color3.fromRGB(232, 150, 62), Color3.fromRGB(150, 76, 30))
		else ColorSequence.new(Color3.fromRGB(70, 52, 34), Color3.fromRGB(24, 18, 12))
	ring.Color = if on then Color3.fromRGB(255, 220, 140) else Color3.fromRGB(214, 170, 92)
	if humanoid then
		TweenService:Create(humanoid, TweenInfo.new(0.25), { WalkSpeed = if on then SPRINT_SPEED else WALK_SPEED }):Play()
	end
end

local function setSprint(on: boolean)
	if sprinting == on then return end
	sprinting = on
	refresh()
end

button.MouseButton1Down:Connect(function()
	TweenService:Create(scale, TweenInfo.new(0.06), { Scale = 0.9 }):Play()
end)
button.MouseButton1Up:Connect(function()
	TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end)
button.Activated:Connect(function()
	setSprint(not sprinting)
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.LeftShift then setSprint(true) end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.LeftShift then setSprint(false) end
end)

local function bind(character: Model)
	local h = character:WaitForChild("Humanoid", 5)
	if not h or not h:IsA("Humanoid") then return end
	humanoid = h
	sprinting = false
	seated = false
	refresh()
	h:GetPropertyChangedSignal("SeatPart"):Connect(function()
		seated = h.SeatPart ~= nil
		if seated then sprinting = false end
		refresh()
	end)
end

if player.Character then task.spawn(bind, player.Character) end
player.CharacterAdded:Connect(bind)

-- re-anchor when the screen rotates / the touch controls load
local last = 0
RunService.Heartbeat:Connect(function()
	local now = os.clock()
	if now - last > 1 then
		last = now
		placeAboveJump()
	end
end)
