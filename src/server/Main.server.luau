--!strict
--[[
	Main.server.luau
	Server entry point: builds the world and runs the 88-key grand piano.
	- Keys can be clicked/tapped in the world (ClickDetector) or played from
	  the on-screen keyboard while seated at the bench (RemoteEvent).
	- Every note is validated (real key, player close to this piano) and
	  rate-limited per player, then played on the piano's own 3D voices so
	  everyone nearby hears it, and broadcast so clients animate the key.
]]

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldGenerator = require(script.Parent:WaitForChild("WorldGenerator"))
WorldGenerator.generate()

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local PianoNotes = require(Shared:WaitForChild("PianoNotes"))

local landmarks = Workspace:WaitForChild("World"):WaitForChild("Structures"):WaitForChild("InteractiveLandmarks")

local noteEvent = Instance.new("RemoteEvent")
noteEvent.Name = "PianoNote"
noteEvent.Parent = ReplicatedStorage

local MAX_NOTES_PER_SECOND = 24
local MAX_DISTANCE = 30
local budget: { [Player]: { Tokens: number, Time: number } } = {}

local function allow(player: Player): boolean
	local now = os.clock()
	local b = budget[player]
	if not b then
		b = { Tokens = MAX_NOTES_PER_SECOND, Time = now }
		budget[player] = b
	end
	b.Tokens = math.min(MAX_NOTES_PER_SECOND, b.Tokens + (now - b.Time) * MAX_NOTES_PER_SECOND)
	b.Time = now
	if b.Tokens < 1 then
		return false
	end
	b.Tokens -= 1
	return true
end
Players.PlayerRemoving:Connect(function(p)
	budget[p] = nil
end)

local voiceIndex: { [Instance]: number } = {}
local function voices(piano: Instance): { Sound }
	local list = {}
	local pool = piano:FindFirstChild("NoteSoundPool")
	if pool then
		for _, v in ipairs(pool:GetChildren()) do
			if v:IsA("ObjectValue") and v.Value and v.Value:IsA("Sound") then
				table.insert(list, v.Value :: Sound)
			elseif v:IsA("Sound") then
				table.insert(list, v)
			end
		end
	end
	return list
end

local function triggerNote(player: Player, key: BasePart, velocity: number?)
	local piano = key:FindFirstAncestor("GrandPiano")
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not piano or not root or not root:IsA("BasePart") then return end
	if (root.Position - key.Position).Magnitude > MAX_DISTANCE then return end
	local note = key:GetAttribute("Note")
	if type(note) ~= "string" then return end
	if not allow(player) then return end

	local id, speed, volume = PianoNotes.resolve(Config, note)
	local list = voices(piano)
	if id and #list > 0 then
		-- round-robin, steal the oldest voice when all are busy
		local i = (voiceIndex[piano] or 0) % #list + 1
		voiceIndex[piano] = i
		local s = list[i]
		s:Stop()
		s.SoundId = id
		s.PlaybackSpeed = speed
		s.Volume = volume * math.clamp(velocity or 1, 0.3, 1)
		s.TimePosition = 0
		s:Play()
	end
	noteEvent:FireAllClients(key)
end

local function bindPiano(piano: Instance)
	for _, item in ipairs(piano:GetDescendants()) do
		if item:IsA("ClickDetector") and item.Parent and item.Parent:IsA("BasePart") then
			local key = item.Parent :: BasePart
			item.MouseClick:Connect(function(player: Player)
				triggerNote(player, key, 1)
			end)
		end
	end
end
for _, d in ipairs(landmarks:GetDescendants()) do
	if d:IsA("Model") and d.Name == "GrandPiano" then
		bindPiano(d)
	end
end

noteEvent.OnServerEvent:Connect(function(player: Player, note: any, piano: any, velocity: any)
	if type(note) ~= "string" or #note > 4 or not PianoNotes.ByName[note] then return end
	if typeof(piano) ~= "Instance" or not piano:IsDescendantOf(landmarks) or piano.Name ~= "GrandPiano" then return end
	local keys = piano:FindFirstChild("Keys")
	local key = keys and keys:FindFirstChild("PlayableKey_" .. note)
	if key and key:IsA("BasePart") then
		triggerNote(player, key, if type(velocity) == "number" then velocity else 1)
	end
end)
