--!strict
--[[
	Birds.client.luau — living birds (client-side, no network traffic)

	Species (each with its own build, colours and behaviour):
	  * Kuntul (white egret)    long neck & legs, slow deep wingbeats, lands on
	                             the lake / river shore and wades
	  * Burung Pipit (munia)    small brown flocks, quick flutter-and-glide,
	                             land together on grass and rice paddies, hop
	                             and peck
	  * Kutilang (bulbul)       olive-brown with yellow vent and dark cap,
	                             perches on roofs and fences, flicks its tail
	  * Elang Jawa (hawk-eagle) large, soars in wide thermals high above the
	                             island, rarely flaps, sometimes lands on the
	                             candi or a tall roof

	Behaviour loop: Fly -> pick a landing spot (shore, ground, roof ridges and
	gubug/joglo roofs found in the world) -> glide in with flared wings ->
	land, fold wings, idle (peck / look around / tail flick) -> take off
	again after a while or immediately when a player walks close.
	Wings are two-segment (inner + primaries) and bend as they beat; the body
	bobs with each stroke.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local rng = Random.new()

local folder = Instance.new("Folder")
folder.Name = "Birds"
folder.Parent = Workspace

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.FilterDescendantsInstances = { folder }
rayParams.IgnoreWater = false

-- species ----------------------------------------------------------------------
type Spec = {
	Name: string, Scale: number, Count: number, Flock: number,
	Back: Color3, Belly: Color3, Wing: Color3, Tip: Color3, Head: Color3,
	Beak: Color3, Leg: Color3, Accent: Color3?,
	Neck: number, LegLen: number, TailLen: number, Span: number,
	Speed: number, FlapHz: number, Glide: number, Altitude: NumberRange,
	Perch: { string }, Soar: boolean,
}

local SPECIES: { Spec } = {
	{
		Name = "Kuntul", Scale = 1.15, Count = 5, Flock = 1,
		Back = Color3.fromRGB(246, 244, 238), Belly = Color3.fromRGB(252, 250, 246), Wing = Color3.fromRGB(240, 238, 232),
		Tip = Color3.fromRGB(226, 222, 214), Head = Color3.fromRGB(250, 248, 244),
		Beak = Color3.fromRGB(226, 182, 54), Leg = Color3.fromRGB(34, 32, 30), Accent = nil,
		Neck = 1.0, LegLen = 1.0, TailLen = 0.5, Span = 2.4,
		Speed = 14, FlapHz = 2.2, Glide = 0.35, Altitude = NumberRange.new(14, 30),
		Perch = { "shore" }, Soar = false,
	},
	{
		Name = "Pipit", Scale = 0.42, Count = 14, Flock = 7,
		Back = Color3.fromRGB(122, 84, 54), Belly = Color3.fromRGB(214, 190, 156), Wing = Color3.fromRGB(104, 72, 46),
		Tip = Color3.fromRGB(66, 48, 34), Head = Color3.fromRGB(78, 52, 36),
		Beak = Color3.fromRGB(70, 74, 86), Leg = Color3.fromRGB(150, 120, 100), Accent = Color3.fromRGB(240, 236, 226),
		Neck = 0.1, LegLen = 0.35, TailLen = 0.55, Span = 1.3,
		Speed = 18, FlapHz = 9, Glide = 0.45, Altitude = NumberRange.new(6, 16),
		Perch = { "ground", "roof" }, Soar = false,
	},
	{
		Name = "Kutilang", Scale = 0.5, Count = 6, Flock = 2,
		Back = Color3.fromRGB(118, 104, 74), Belly = Color3.fromRGB(206, 198, 172), Wing = Color3.fromRGB(96, 86, 62),
		Tip = Color3.fromRGB(70, 62, 48), Head = Color3.fromRGB(46, 40, 34),
		Beak = Color3.fromRGB(30, 28, 26), Leg = Color3.fromRGB(60, 54, 48), Accent = Color3.fromRGB(240, 196, 48),
		Neck = 0.15, LegLen = 0.4, TailLen = 0.9, Span = 1.4,
		Speed = 16, FlapHz = 7, Glide = 0.3, Altitude = NumberRange.new(8, 20),
		Perch = { "roof", "ground" }, Soar = false,
	},
	{
		Name = "ElangJawa", Scale = 1.7, Count = 2, Flock = 1,
		Back = Color3.fromRGB(96, 66, 42), Belly = Color3.fromRGB(214, 192, 158), Wing = Color3.fromRGB(84, 58, 38),
		Tip = Color3.fromRGB(40, 30, 24), Head = Color3.fromRGB(150, 104, 62),
		Beak = Color3.fromRGB(50, 48, 52), Leg = Color3.fromRGB(226, 196, 90), Accent = Color3.fromRGB(46, 34, 28),
		Neck = 0.3, LegLen = 0.45, TailLen = 0.9, Span = 3.6,
		Speed = 20, FlapHz = 1.6, Glide = 0.85, Altitude = NumberRange.new(55, 95),
		Perch = { "high" }, Soar = true,
	},
}

-- model ------------------------------------------------------------------------
type PartDef = { Part: BasePart, Offset: CFrame, Kind: string, Side: number }

local function part(name: string, size: Vector3, color: Color3, shape: Enum.PartType?, material: Enum.Material?): BasePart
	local p: BasePart
	if shape == Enum.PartType.Wedge then
		p = Instance.new("WedgePart")
	else
		local pp = Instance.new("Part")
		pp.Shape = shape or Enum.PartType.Block
		p = pp
	end
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = true
	p.Parent = folder
	return p
end

-- Builds a bird facing -Z, origin at the feet line. Returns its parts with
-- rest offsets; wings are tagged so they can be animated around the shoulder.
local function buildBird(spec: Spec): { PartDef }
	local s = spec.Scale
	local defs: { PartDef } = {}
	local function add(p: BasePart, off: CFrame, kind: string?, side: number?)
		table.insert(defs, { Part = p, Offset = off, Kind = kind or "body", Side = side or 0 })
	end
	local bodyY = (0.55 + spec.LegLen) * s
	local ball = Enum.PartType.Ball
	-- body: back (darker) over belly (lighter) gives a two-tone feathered read
	add(part("Belly", Vector3.new(0.95, 0.85, 1.7) * s, spec.Belly, ball), CFrame.new(0, bodyY - 0.08 * s, 0))
	add(part("Back", Vector3.new(0.9, 0.7, 1.75) * s, spec.Back, ball), CFrame.new(0, bodyY + 0.12 * s, 0.05 * s))
	if spec.Accent and spec.Name == "Kutilang" then
		add(part("Vent", Vector3.new(0.45, 0.35, 0.5) * s, spec.Accent, ball), CFrame.new(0, bodyY - 0.25 * s, 0.6 * s))
	end
	-- neck + head
	local neckLen = spec.Neck * s
	local headPos = Vector3.new(0, bodyY + 0.35 * s + neckLen * 0.9, -0.75 * s - neckLen * 0.35)
	if neckLen > 0.3 then
		local n0 = Vector3.new(0, bodyY + 0.2 * s, -0.6 * s)
		local mid = (n0 + headPos) / 2
		add(part("Neck", Vector3.new(0.32 * s, 0.32 * s, (headPos - n0).Magnitude + 0.2 * s), spec.Head, Enum.PartType.Cylinder), CFrame.lookAt(mid, headPos) * CFrame.Angles(0, math.rad(90), 0))
	end
	add(part("Head", Vector3.new(0.6, 0.58, 0.68) * s, spec.Head, ball), CFrame.new(headPos))
	if spec.Name == "Pipit" and spec.Accent then
		add(part("Cheek", Vector3.new(0.62, 0.3, 0.4) * s, spec.Accent, ball), CFrame.new(headPos + Vector3.new(0, -0.1 * s, -0.08 * s)))
	end
	if spec.Name == "ElangJawa" and spec.Accent then
		add(part("Crest", Vector3.new(0.12, 0.5, 0.25) * s, spec.Accent, Enum.PartType.Wedge), CFrame.new(headPos + Vector3.new(0, 0.38 * s, 0.12 * s)) * CFrame.Angles(0, math.pi, 0))
	end
	-- eyes
	for _, side in ipairs({ -1, 1 }) do
		add(part("Eye", Vector3.new(0.12, 0.12, 0.12) * s, Color3.fromRGB(18, 14, 12), ball, Enum.Material.Glass), CFrame.new(headPos + Vector3.new(side * 0.27 * s, 0.07 * s, -0.16 * s)))
	end
	-- beak (long for egret, hooked for eagle, short cone otherwise)
	local beakLen = (if spec.Name == "Kuntul" then 0.95 elseif spec.Name == "ElangJawa" then 0.42 else 0.3) * s
	add(part("Beak", Vector3.new(0.16 * s, 0.16 * s, beakLen), spec.Beak, Enum.PartType.Wedge), CFrame.new(headPos + Vector3.new(0, -0.03 * s, -0.3 * s - beakLen / 2)) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(0, 0, 0))
	-- tail fan: three overlapping feathers
	for k = -1, 1 do
		add(part("Tail", Vector3.new(0.3 * s, 0.06 * s, spec.TailLen * s), if k == 0 then spec.Back else spec.Tip),
			CFrame.new(k * 0.13 * s, bodyY + 0.05 * s, 0.85 * s + spec.TailLen * s * 0.45) * CFrame.Angles(math.rad(-8), k * 0.18, 0), "tail")
	end
	-- legs
	for _, side in ipairs({ -1, 1 }) do
		local legLen = spec.LegLen * s + 0.3 * s
		add(part("Leg", Vector3.new(0.07, legLen, 0.07) * Vector3.new(s, 1, s), spec.Leg), CFrame.new(side * 0.2 * s, legLen / 2, 0.05 * s), "leg")
		add(part("Foot", Vector3.new(0.14 * s, 0.04 * s, 0.4 * s), spec.Leg), CFrame.new(side * 0.2 * s, 0.02, -0.08 * s), "leg")
	end
	-- wings: inner (covert) + outer (primaries) per side, pivoting at the shoulder
	local span = spec.Span * s
	for _, side in ipairs({ -1, 1 }) do
		add(part("WingInner", Vector3.new(span * 0.45, 0.07 * s, 0.95 * s), spec.Wing), CFrame.new(0, bodyY + 0.2 * s, -0.1 * s), "wingIn", side)
		add(part("WingOuter", Vector3.new(span * 0.55, 0.05 * s, 0.75 * s), spec.Tip), CFrame.new(0, bodyY + 0.2 * s, 0.0), "wingOut", side)
	end
	return defs
end

-- landing spots -------------------------------------------------------------------
type Spot = { Pos: Vector3, Kind: string }
local spots: { [string]: { Spot } } = { shore = {}, ground = {}, roof = {}, high = {} }

local function addSpot(kind: string, p: Vector3)
	table.insert(spots[kind], { Pos = p, Kind = kind })
end

local function surfaceAt(x: number, z: number): RaycastResult?
	return Workspace:Raycast(Vector3.new(x, 260, z), Vector3.new(0, -400, 0), rayParams)
end

local function collectSpots()
	for _, k in pairs(spots) do table.clear(k) end
	local world = Workspace:FindFirstChild("World")
	-- roofs, ridges, fences and the candi from the Javanese buildings
	local jawa = world and world:FindFirstChild("Structures") and world.Structures:FindFirstChild("JawaKuno")
	if jawa then
		for _, d in ipairs(jawa:GetDescendants()) do
			if d:IsA("BasePart") then
				local n = d.Name
				if string.find(n, "Wuwung") or string.find(n, "_Ridge") or string.find(n, "Mustaka") or string.find(n, "Kemuncak") or string.find(n, "Puncak") then
					addSpot("high", d.Position + Vector3.new(0, d.Size.Y / 2, 0))
					addSpot("roof", d.Position + Vector3.new(0, d.Size.Y / 2, 0))
				elseif string.find(n, "Blandar") or string.find(n, "BaleBale") or string.find(n, "Pematang") then
					addSpot("roof", d.Position + Vector3.new(rng:NextNumber(-1, 1), d.Size.Y / 2, rng:NextNumber(-1, 1)))
				end
			end
		end
	end
	-- ground and shore samples across the island
	for _ = 1, 260 do
		local x, z = rng:NextNumber(-430, 500), rng:NextNumber(-400, 400)
		local hit = surfaceAt(x, z)
		if hit then
			if hit.Material == Enum.Material.Water then
				-- find the dry edge next to the water
				for _, o in ipairs({ Vector2.new(5, 0), Vector2.new(-5, 0), Vector2.new(0, 5), Vector2.new(0, -5) }) do
					local h2 = surfaceAt(x + o.X, z + o.Y)
					if h2 and h2.Material == Enum.Material.Sand then
						addSpot("shore", h2.Position)
						break
					end
				end
			elseif hit.Instance == Workspace.Terrain and (hit.Material == Enum.Material.Grass or hit.Material == Enum.Material.Ground) and hit.Normal.Y > 0.85 then
				addSpot("ground", hit.Position)
			elseif hit.Instance == Workspace.Terrain and hit.Material == Enum.Material.Sand and hit.Position.Y < 12 then
				addSpot("shore", hit.Position)
			end
		end
	end
	if #spots.shore == 0 then
		for _, g in ipairs(spots.ground) do addSpot("shore", g.Pos) if #spots.shore > 8 then break end end
	end
	if #spots.high == 0 then spots.high = spots.roof end
	if #spots.roof == 0 then spots.roof = spots.ground end
end

-- birds ------------------------------------------------------------------------
type Bird = {
	Spec: Spec, Defs: { PartDef }, Parts: { BasePart },
	Pos: Vector3, Vel: Vector3, Yaw: number, Bank: number,
	State: string, Timer: number, Target: Vector3?, Phase: number,
	Leader: Bird?, Offset: Vector3, Orbit: Vector3?, OrbitR: number, Hop: number, Peck: number,
}
local birds: { Bird } = {}

local function pickSpot(spec: Spec): Vector3?
	local kind = spec.Perch[rng:NextInteger(1, #spec.Perch)]
	local list = spots[kind]
	if not list or #list == 0 then return nil end
	return list[rng:NextInteger(1, #list)].Pos
end

local function spawnBird(spec: Spec, leader: Bird?): Bird
	local defs = buildBird(spec)
	local parts = {}
	for i, d in ipairs(defs) do parts[i] = d.Part end
	local start = Vector3.new(rng:NextNumber(-300, 350), rng:NextNumber(spec.Altitude.Min, spec.Altitude.Max) + 20, rng:NextNumber(-300, 300))
	local b: Bird = {
		Spec = spec, Defs = defs, Parts = parts,
		Pos = if leader then leader.Pos + Vector3.new(rng:NextNumber(-6, 6), rng:NextNumber(-2, 2), rng:NextNumber(-6, 6)) else start,
		Vel = Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)).Unit * spec.Speed,
		Yaw = 0, Bank = 0, State = "Fly", Timer = rng:NextNumber(6, 14), Target = nil, Phase = rng:NextNumber(0, 6),
		Leader = leader, Offset = Vector3.new(rng:NextNumber(-5, 5), rng:NextNumber(-1.5, 1.5), rng:NextNumber(-5, 5)),
		Orbit = nil, OrbitR = rng:NextNumber(60, 110), Hop = 0, Peck = 0,
	}
	if spec.Soar then
		b.Orbit = Vector3.new(rng:NextNumber(-150, 250), rng:NextNumber(spec.Altitude.Min, spec.Altitude.Max), rng:NextNumber(-250, 200))
	end
	table.insert(birds, b)
	return b
end

local function playerNear(pos: Vector3, r: number): boolean
	for _, plr in ipairs(Players:GetPlayers()) do
		local c = plr.Character
		local root = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and (root.Position - pos).Magnitude < r then return true end
	end
	return false
end

local function steer(b: Bird, desired: Vector3, dt: number, agility: number)
	b.Vel = b.Vel:Lerp(desired, math.clamp(dt * agility, 0, 1))
end

local function update(b: Bird, dt: number, now: number)
	local spec = b.Spec
	local flap = 0 -- 0..1 wing beat amount
	local fold = 0 -- 1 = wings folded on the body

	if b.State == "Fly" then
		b.Timer -= dt
		local desired: Vector3
		if b.Leader and b.Leader.State ~= "Fly" and b.Leader.Target then
			-- flock follows the leader down to the same spot
			b.Target = b.Leader.Target + Vector3.new(b.Offset.X * 0.5, 0, b.Offset.Z * 0.5)
			b.State = "Approach"
			return
		elseif b.Leader then
			desired = ((b.Leader.Pos + b.Offset) - b.Pos) * 1.2 + b.Leader.Vel
		elseif b.Orbit then
			-- thermal soaring: wide slow circles that drift
			local a = now * (spec.Speed / b.OrbitR) * 0.6 + b.Phase
			local goal = b.Orbit + Vector3.new(math.cos(a) * b.OrbitR, math.sin(now * 0.2 + b.Phase) * 6, math.sin(a) * b.OrbitR)
			desired = (goal - b.Pos).Unit * spec.Speed
			b.Orbit += Vector3.new(math.sin(now * 0.05 + b.Phase), 0, math.cos(now * 0.04)) * dt * 2
		else
			-- wander, keep altitude band above the ground
			local ground = surfaceAt(b.Pos.X, b.Pos.Z)
			local gy = if ground then ground.Position.Y else 8
			local alt = b.Pos.Y - gy
			local climb = if alt < spec.Altitude.Min then 4 elseif alt > spec.Altitude.Max then -3 else math.sin(now * 0.7 + b.Phase) * 1.2
			local heading = b.Vel.Unit
			local turn = math.noise(now * 0.15, b.Phase) * 1.6
			heading = (CFrame.Angles(0, turn * dt, 0) * heading)
			-- stay over the island
			local home = Vector3.new(30, b.Pos.Y, 0) - b.Pos
			if home.Magnitude > 380 then heading = heading:Lerp(home.Unit, 0.05) end
			desired = Vector3.new(heading.X, 0, heading.Z).Unit * spec.Speed + Vector3.new(0, climb, 0)
		end
		steer(b, desired, dt, if spec.Soar then 0.6 else 1.6)
		if b.Timer <= 0 and not b.Leader then
			local t = pickSpot(spec)
			if t and not playerNear(t, 18) then
				b.Target = t
				b.State = "Approach"
			else
				b.Timer = rng:NextNumber(4, 9)
			end
		end
		local glideCycle = math.sin(now * 0.9 + b.Phase)
		flap = if glideCycle > (spec.Glide * 2 - 1) then 1 else 0.1

	elseif b.State == "Approach" then
		local t = b.Target :: Vector3
		local to = t - b.Pos
		local dist = to.Magnitude
		local speed = math.clamp(dist * 0.9, 3, spec.Speed)
		steer(b, to.Unit * speed, dt, 2.5)
		flap = if dist < 6 then 1 else 0.35 -- flare and beat hard just before touchdown
		if dist < 0.6 then
			b.Pos = t
			b.Vel = Vector3.zero
			b.State = "Perch"
			b.Timer = rng:NextNumber(8, 22)
		end

	elseif b.State == "Perch" then
		fold = 1
		b.Timer -= dt
		-- idle life: pecking, hopping, head turns
		if b.Spec.Name ~= "ElangJawa" and rng:NextNumber() < dt * 0.6 then b.Peck = 0.35 end
		if (b.Spec.Name == "Pipit" or b.Spec.Name == "Kutilang") and rng:NextNumber() < dt * 0.35 then
			b.Hop = 0.25
			b.Yaw += rng:NextNumber(-0.9, 0.9)
		end
		if b.Spec.Name == "Kuntul" and rng:NextNumber() < dt * 0.15 then
			b.Pos += Vector3.new(-math.sin(b.Yaw), 0, -math.cos(b.Yaw)) * 0.6 -- slow wading step
		end
		b.Peck = math.max(0, b.Peck - dt)
		b.Hop = math.max(0, b.Hop - dt)
		local scared = playerNear(b.Pos, if spec.Name == "ElangJawa" then 26 else 14)
		if b.Timer <= 0 or scared then
			b.State = "Fly"
			b.Target = nil
			b.Timer = rng:NextNumber(10, 22)
			local away = Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)).Unit
			b.Vel = away * spec.Speed * 0.7 + Vector3.new(0, spec.Speed * 0.6, 0)
			-- the flock leaves together
			for _, o in ipairs(birds) do
				if o.Leader == b and o.State == "Perch" then
					o.State = "Fly"
					o.Vel = b.Vel + Vector3.new(rng:NextNumber(-2, 2), rng:NextNumber(0, 2), rng:NextNumber(-2, 2))
				end
			end
			if b.Leader and b.Leader.State == "Perch" then b.Leader.Timer = 0 end
		end
	end

	if b.State ~= "Perch" then
		b.Pos += b.Vel * dt
		local flat = Vector3.new(b.Vel.X, 0, b.Vel.Z)
		if flat.Magnitude > 0.3 then
			local newYaw = math.atan2(-flat.X, -flat.Z)
			local dy = (newYaw - b.Yaw + math.pi) % (2 * math.pi) - math.pi
			b.Bank = b.Bank + (math.clamp(-dy * 6, -0.7, 0.7) - b.Bank) * math.clamp(dt * 3, 0, 1)
			b.Yaw += dy * math.clamp(dt * 4, 0, 1)
		end
	else
		b.Bank *= 0.9
	end

	-- pose --------------------------------------------------------------------
	b.Phase += dt * spec.FlapHz * (0.6 + flap * 0.8) * math.pi * 2
	local beat = math.sin(b.Phase) * flap
	local pitch = if b.State == "Perch" then 0 else math.clamp(-b.Vel.Y / (spec.Speed + 0.1), -0.5, 0.5)
	local hopY = if b.Hop > 0 then math.sin(b.Hop / 0.25 * math.pi) * 0.4 * spec.Scale else 0
	local bob = beat * 0.12 * spec.Scale
	local root = CFrame.new(b.Pos + Vector3.new(0, hopY - bob, 0)) * CFrame.Angles(0, b.Yaw, 0) * CFrame.Angles(pitch, 0, b.Bank)
	if b.State ~= "Perch" then root *= CFrame.new(0, -(0.55 + spec.LegLen) * spec.Scale * 0.6, 0) end

	local s = spec.Scale
	local span = spec.Span * s
	local cfs = table.create(#b.Defs)
	for i, d in ipairs(b.Defs) do
		local off = d.Offset
		if d.Kind == "wingIn" or d.Kind == "wingOut" then
			local side = d.Side
			local shoulder = Vector3.new(side * 0.35 * s, off.Position.Y, off.Position.Z)
			local up = if fold > 0.5 then 0 else (beat * 0.95 + 0.12)
			local sweep = if fold > 0.5 then 1.35 else 0
			local inner = CFrame.new(shoulder) * CFrame.Angles(0, side * sweep, side * up)
			if d.Kind == "wingIn" then
				cfs[i] = root * inner * CFrame.new(side * span * 0.225, 0, 0)
			else
				local elbow = inner * CFrame.new(side * span * 0.45, 0, 0)
				local tipBend = if fold > 0.5 then side * 0.2 else side * (beat * 0.45)
				cfs[i] = root * elbow * CFrame.Angles(0, if fold > 0.5 then side * 1.4 else 0, tipBend) * CFrame.new(side * span * 0.275, 0, 0.12 * s)
			end
			if fold > 0.5 then cfs[i] = cfs[i] * CFrame.new(0, 0.05 * s, 0) end
		elseif d.Kind == "tail" then
			local flick = if b.State == "Perch" and spec.Name == "Kutilang" then math.max(0, math.sin(os.clock() * 3 + b.Phase)) * 0.4 else 0
			cfs[i] = root * off * CFrame.Angles(flick, 0, 0)
		elseif d.Kind == "leg" then
			-- legs tuck back in flight
			cfs[i] = if b.State == "Perch" then root * off else root * CFrame.new(0, (0.55 + spec.LegLen) * s * 0.55, 0.45 * s) * CFrame.Angles(math.rad(70), 0, 0) * CFrame.new(off.Position.X, 0, 0) * CFrame.new(0, 0, 0) * (off - off.Position)
		elseif d.Part.Name == "Head" or d.Part.Name == "Eye" or d.Part.Name == "Beak" or d.Part.Name == "Crest" or d.Part.Name == "Cheek" then
			local peck = if b.Peck > 0 then math.sin(b.Peck / 0.35 * math.pi) else 0
			local look = math.noise(os.clock() * 0.6, b.Phase) * (if b.State == "Perch" then 1.2 else 0.2)
			local pivot = Vector3.new(0, (0.55 + spec.LegLen) * s + 0.2 * s, -0.55 * s)
			cfs[i] = root * CFrame.new(pivot) * CFrame.Angles(peck * 0.9, look, 0) * CFrame.new(-pivot) * off
		else
			cfs[i] = root * off
		end
	end
	Workspace:BulkMoveTo(b.Parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end

-- start --------------------------------------------------------------------------
task.spawn(function()
	local world = Workspace:WaitForChild("World", 30)
	if world then
		world:WaitForChild("Foliage", 60)
	end
	task.wait(2)
	collectSpots()
	for _, spec in ipairs(SPECIES) do
		local made = 0
		while made < spec.Count do
			local leader = spawnBird(spec, nil)
			made += 1
			for _ = 2, spec.Flock do
				if made >= spec.Count then break end
				spawnBird(spec, leader)
				made += 1
			end
		end
	end

	local cam = Workspace.CurrentCamera
	RunService.Heartbeat:Connect(function(dt)
		dt = math.min(dt, 0.1)
		local now = os.clock()
		local camPos = if cam then cam.CFrame.Position else Vector3.zero
		for _, b in ipairs(birds) do
			-- far birds update less often (cheap on phones)
			local far = (b.Pos - camPos).Magnitude > 260
			if not far or (now * 10) % 3 < 1 then
				update(b, if far then dt * 3 else dt, now)
			end
		end
	end)

	-- refresh landing spots occasionally (structures stream in on big maps)
	while true do
		task.wait(90)
		collectSpots()
	end
end)
