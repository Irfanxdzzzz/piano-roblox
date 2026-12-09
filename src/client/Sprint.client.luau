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
button.BackgroundColor3 = Color3.fromRGB(46, 30, 20) -- same warm dark glass as the jump button
button.BackgroundTransparency = 0.45
button.AutoButtonColor = false
button.Image = ""
button.Size = UDim2.fromOffset(70, 70)
button.Position = UDim2.new(1, -95, 1, -170)
button.Visible = UserInputService.TouchEnabled
button.Parent = gui
Instance.new("UICorner", button).CornerRadius = UDim.new(1, 0)


local ring = Instance.new("UIStroke")
-- Same look as Roblox's jump button: dark glass disc with a soft light ring
ring.Thickness = 2
ring.Color = Color3.fromRGB(214, 196, 176)
ring.Transparency = 0.25
ring.Parent = button

-- inner ring, like the jump button's double outline
local innerRing = Instance.new("Frame")
innerRing.AnchorPoint = Vector2.new(0.5, 0.5)
innerRing.Position = UDim2.fromScale(0.5, 0.5)
innerRing.Size = UDim2.new(1, -8, 1, -8)
innerRing.BackgroundTransparency = 1
innerRing.Parent = button
Instance.new("UICorner", innerRing).CornerRadius = UDim.new(1, 0)
local innerStroke = Instance.new("UIStroke")
innerStroke.Thickness = 1.5
innerStroke.Color = Color3.fromRGB(214, 196, 176)
innerStroke.Transparency = 0.55
innerStroke.Parent = innerRing

local Icons = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Icons"))
local iconBox = Instance.new("Frame")
iconBox.BackgroundTransparency = 1
iconBox.AnchorPoint = Vector2.new(0.5, 0.5)
iconBox.Position = UDim2.fromScale(0.5, 0.5)
iconBox.Size = UDim2.fromScale(0.62, 0.62)
iconBox.Parent = button
local runner = Icons.runner(iconBox, Color3.fromRGB(222, 206, 188))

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
	-- Active state stays the same dark glass (no white fill): the rings and
	-- the icon just get brighter, and the button grows a touch.
	TweenService:Create(button, TweenInfo.new(0.18), { BackgroundTransparency = if on then 0.3 else 0.45 }):Play()
	TweenService:Create(ring, TweenInfo.new(0.18), { Transparency = if on then 0 else 0.25, Color = if on then Color3.fromRGB(255, 240, 220) else Color3.fromRGB(214, 196, 176) }):Play()
	TweenService:Create(innerStroke, TweenInfo.new(0.18), { Transparency = if on then 0.2 else 0.55 }):Play()
	TweenService:Create(scale, TweenInfo.new(0.18), { Scale = if on then 1.05 else 1 }):Play()
	Icons.recolor(runner, if on then Color3.fromRGB(255, 250, 240) else Color3.fromRGB(222, 206, 188))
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
