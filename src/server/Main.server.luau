--!strict
--[[
	Main.server.luau
	Server-side entry point for Golden Hour (Revision 1).
	Initializes world generation and maintains server-side synchronization.
]]

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldGenerator = require(script.Parent:WaitForChild("WorldGenerator"))

-- Generate the world deterministically
WorldGenerator.generate()

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local pianoFolder = Workspace:WaitForChild("World"):WaitForChild("Structures"):WaitForChild("InteractiveLandmarks")
local noteEvent = Instance.new("RemoteEvent")
noteEvent.Name = "PianoNote"
noteEvent.Parent = ReplicatedStorage

local noteIds = {}
for _, note in ipairs(Config.PIANO_NOTES) do
	 noteIds[note.Name] = note.SoundId
end

local function triggerNote(player: Player, key: BasePart)
	local piano = key:FindFirstAncestor("GrandPiano")
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not piano or not root or not root:IsA("BasePart") or (root.Position - key.Position).Magnitude > 24 then return end
	local note = key:GetAttribute("Note")
	if type(note) ~= "string" or not noteIds[note] then return end
	local pool = piano:FindFirstChild("NoteSoundPool")
	local sound: Sound? = nil
	if pool then
		for _, candidate in ipairs(pool:GetChildren()) do
			if candidate:IsA("Sound") and not candidate.IsPlaying then
				sound = candidate
				break
			end
		end
	end
	if sound then
		sound.SoundId = noteIds[note]
		pcall(function() sound:Play() end)
	end
	noteEvent:FireAllClients(key)
end

for _, item in ipairs(pianoFolder:GetDescendants()) do
	if item:IsA("ClickDetector") and item.Parent and item.Parent:IsA("BasePart") then
		item.MouseClick:Connect(function(player: Player)
			triggerNote(player, item.Parent :: BasePart)
		end)
	end
end

noteEvent.OnServerEvent:Connect(function(player: Player, note: any, piano: any)
if type(note) ~= "string" or typeof(piano) ~= "Instance" or not piano:IsDescendantOf(pianoFolder) then return end
	local key = piano:FindFirstChild("PlayableKey_" .. note, true)
	if key and key:IsA("BasePart") then triggerNote(player, key) end
end)

-- Locate windmill blades for server-side state maintenance
task.defer(function()
	local world = Workspace:WaitForChild("World")
	local structures = world:WaitForChild("Structures")
	local windmill = structures:WaitForChild("Windmill")
	local bladesModel = windmill:WaitForChild("WindmillBlades") :: Model

	local rotSpeed = bladesModel:GetAttribute("RotationSpeed") or 0.35

	-- Server-side fallback rotation update (modest interval to minimize network overhead)
	local lastTime = os.clock()
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		local dt = now - lastTime
		if dt >= 0.05 then
			lastTime = now
			local currentPivot = bladesModel:GetPivot()
			bladesModel:PivotTo(currentPivot * CFrame.Angles(dt * rotSpeed, 0, 0))
		end
	end)
end)
