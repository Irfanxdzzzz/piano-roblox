--!strict
--[[
	Icons.luau — vector icons drawn with plain GUI shapes (no emoji, no text
	glyphs, no image assets to upload). Every icon fills its parent frame and
	scales with it; colour is passed in.
]]
local Icons = {}

local function frame(parent: Instance, color: Color3, pos: UDim2, size: UDim2, rot: number?, radius: number?): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = pos
	f.Size = size
	f.Rotation = rot or 0
	f.BorderSizePixel = 0
	f.BackgroundColor3 = color
	f.Parent = parent
	if radius then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(radius, 0)
		c.Parent = f
	end
	return f
end

local function holder(parent: Instance, name: string): Frame
	local h = Instance.new("Frame")
	h.Name = name
	h.BackgroundTransparency = 1
	h.AnchorPoint = Vector2.new(0.5, 0.5)
	h.Position = UDim2.fromScale(0.5, 0.5)
	h.Size = UDim2.fromScale(1, 1)
	h.Parent = parent
	local ar = Instance.new("UIAspectRatioConstraint")
	ar.Parent = h
	return h
end

-- right-pointing triangle built from thin stacked bars (crisp at any size)
local function triangle(parent: Instance, color: Color3, cx: number, cy: number, w: number, h: number, flip: boolean?)
	local rows = 14
	for i = 0, rows - 1 do
		local t = (i + 0.5) / rows
		local width = w * (1 - math.abs(t - 0.5) * 2)
		local x = if flip then cx + w / 2 - width / 2 else cx - w / 2 + width / 2
		frame(parent, color, UDim2.fromScale(x, cy - h / 2 + t * h), UDim2.fromScale(math.max(width, 0.02), h / rows + 0.004))
	end
end

function Icons.play(parent: Instance, color: Color3): Frame
	local h = holder(parent, "IconPlay")
	triangle(h, color, 0.54, 0.5, 0.5, 0.58)
	return h
end

function Icons.pause(parent: Instance, color: Color3): Frame
	local h = holder(parent, "IconPause")
	frame(h, color, UDim2.fromScale(0.38, 0.5), UDim2.fromScale(0.13, 0.54), 0, 0.3)
	frame(h, color, UDim2.fromScale(0.62, 0.5), UDim2.fromScale(0.13, 0.54), 0, 0.3)
	return h
end

function Icons.skip(parent: Instance, color: Color3, back: boolean): Frame
	local h = holder(parent, if back then "IconPrev" else "IconNext")
	triangle(h, color, if back then 0.55 else 0.45, 0.5, 0.36, 0.48, back)
	frame(h, color, UDim2.fromScale(if back then 0.3 else 0.7, 0.5), UDim2.fromScale(0.08, 0.48), 0, 0.3)
	return h
end

function Icons.repeatLoop(parent: Instance, color: Color3): Frame
	local h = holder(parent, "IconRepeat")
	local ring = frame(h, color, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.56, 0.56), 0, 1)
	ring.BackgroundTransparency = 1
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = 2
	s.Parent = ring
	-- arrow head on the ring
	frame(h, color, UDim2.fromScale(0.74, 0.3), UDim2.fromScale(0.16, 0.05), 35, 0.5)
	frame(h, color, UDim2.fromScale(0.8, 0.4), UDim2.fromScale(0.16, 0.05), -55, 0.5)
	return h
end

function Icons.volume(parent: Instance, color: Color3, mutedState: boolean): Frame
	local h = holder(parent, "IconVolume")
	frame(h, color, UDim2.fromScale(0.27, 0.5), UDim2.fromScale(0.14, 0.24), 0, 0.15)
	triangle(h, color, 0.4, 0.5, 0.2, 0.5, true)
	if mutedState then
		frame(h, color, UDim2.fromScale(0.7, 0.5), UDim2.fromScale(0.3, 0.06), 45, 0.5)
		frame(h, color, UDim2.fromScale(0.7, 0.5), UDim2.fromScale(0.3, 0.06), -45, 0.5)
	else
		for i, hh in ipairs({ 0.18, 0.32, 0.46 }) do
			frame(h, color, UDim2.fromScale(0.54 + i * 0.09, 0.5), UDim2.fromScale(0.05, hh), 0, 0.5)
		end
	end
	return h
end

function Icons.chevronDown(parent: Instance, color: Color3): Frame
	local h = holder(parent, "IconChevron")
	frame(h, color, UDim2.fromScale(0.41, 0.5), UDim2.fromScale(0.3, 0.08), 40, 0.5)
	frame(h, color, UDim2.fromScale(0.59, 0.5), UDim2.fromScale(0.3, 0.08), -40, 0.5)
	return h
end

-- running figure: head + torso + bent arms and legs, mid-stride
function Icons.runner(parent: Instance, color: Color3): Frame
	local h = holder(parent, "IconRunner")
	local limb = UDim2.fromScale(0.09, 0.27)
	frame(h, color, UDim2.fromScale(0.6, 0.17), UDim2.fromScale(0.17, 0.17), 0, 1) -- head
	frame(h, color, UDim2.fromScale(0.52, 0.41), UDim2.fromScale(0.11, 0.3), 22, 0.5) -- torso
	-- arms
	frame(h, color, UDim2.fromScale(0.66, 0.38), UDim2.fromScale(0.08, 0.2), -60, 0.5)
	frame(h, color, UDim2.fromScale(0.75, 0.3), UDim2.fromScale(0.08, 0.14), 10, 0.5)
	frame(h, color, UDim2.fromScale(0.39, 0.38), UDim2.fromScale(0.08, 0.2), 70, 0.5)
	frame(h, color, UDim2.fromScale(0.3, 0.45), UDim2.fromScale(0.08, 0.14), 10, 0.5)
	-- front leg
	frame(h, color, UDim2.fromScale(0.55, 0.65), limb, -40, 0.5)
	frame(h, color, UDim2.fromScale(0.66, 0.82), UDim2.fromScale(0.09, 0.22), 8, 0.5)
	-- back leg
	frame(h, color, UDim2.fromScale(0.38, 0.66), limb, 35, 0.5)
	frame(h, color, UDim2.fromScale(0.24, 0.73), UDim2.fromScale(0.09, 0.2), -75, 0.5)
	return h
end

function Icons.recolor(icon: Instance, color: Color3)
	for _, d in ipairs(icon:GetDescendants()) do
		if d:IsA("Frame") and d.BackgroundTransparency < 1 then
			d.BackgroundColor3 = color
		elseif d:IsA("UIStroke") then
			d.Color = color
		end
	end
end

return Icons
