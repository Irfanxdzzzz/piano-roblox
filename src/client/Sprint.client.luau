--!strict
--[[
	Sprint.client.luau
	Sprint for mobile and PC. Walk 16 -> sprint 24 studs/s (fast, but not
	too fast for exploring the island).
	- Mobile: round SPRINT button just above-left of the jump button (toggle).
	- PC: hold LeftShift.
	Hidden while seated (bench, swing, piano).
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local WALK_SPEED = 16
local SPRINT_SPEED = 24

local player = Players.LocalPlayer
local sprinting = false
local humanoid: Humanoid? = nil

local gui = Instance.new("ScreenGui")
gui.Name = "SprintGui"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local button = Instance.new("TextButton")
button.Name = "SprintButton"
button.AnchorPoint = Vector2.new(1, 1)
-- Sits up-left of the default mobile jump button (bottom-right corner)
button.Position = UDim2.new(1, -150, 1, -115)
button.Size = UDim2.fromOffset(62, 62)
button.BackgroundColor3 = Color3.fromRGB(30, 26, 22)
button.BackgroundTransparency = 0.35
button.Text = "LARI"
button.TextColor3 = Color3.fromRGB(255, 236, 200)
button.TextScaled = true
button.Font = Enum.Font.GothamBold
button.AutoButtonColor = false
button.Visible = UserInputService.TouchEnabled
button.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(1, 0)
corner.Parent = button
local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(255, 196, 120)
stroke.Thickness = 2
stroke.Transparency = 0.4
stroke.Parent = button
local pad = Instance.new("UIPadding")
pad.PaddingLeft = UDim.new(0, 8)
pad.PaddingRight = UDim.new(0, 8)
pad.Parent = button

local function apply()
	if humanoid then
		local target = if sprinting then SPRINT_SPEED else WALK_SPEED
		TweenService:Create(humanoid, TweenInfo.new(0.25), { WalkSpeed = target }):Play()
	end
	button.BackgroundColor3 = if sprinting then Color3.fromRGB(214, 140, 60) else Color3.fromRGB(30, 26, 22)
	stroke.Transparency = if sprinting then 0 else 0.4
end

local function setSprint(on: boolean)
	if sprinting == on then return end
	sprinting = on
	apply()
end

button.Activated:Connect(function()
	setSprint(not sprinting)
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.LeftShift then setSprint(true) end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.LeftShift then setSprint(false) end
end)

local function bind(character: Model)
	local h = character:WaitForChild("Humanoid", 5)
	if not h or not h:IsA("Humanoid") then return end
	humanoid = h
	sprinting = false
	apply()
	h:GetPropertyChangedSignal("SeatPart"):Connect(function()
		local seated = h.SeatPart ~= nil
		button.Visible = UserInputService.TouchEnabled and not seated
		if seated then setSprint(false) end
	end)
end

if player.Character then task.spawn(bind, player.Character) end
player.CharacterAdded:Connect(bind)
