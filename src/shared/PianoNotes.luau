--!strict
--[[
	PianoNotes.luau — the 88 keys of a full piano (A0 .. C8, MIDI 21-108).
	Key layout rewritten from the Papiano app keyboard model: 52 white keys,
	36 black keys in the 2-3 pattern, each black key centred on the gap
	between its white neighbours and nudged the way a real action is built
	(C#/F# lean left, D#/A# lean right, G# centred).

	Sound: until the dedicated soundfont is added every key plays the
	nearest recorded sample in Config.PIANO_NOTES, re-pitched with
	PlaybackSpeed (never more than 6 semitones away). Fill
	Config.PIANO_SAMPLES with per-key / per-zone samples later and nothing
	else has to change.
]]

local PianoNotes = {}

local NAMES = { "C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B" }
local BLACK_SHIFT = { [1] = -0.12, [3] = 0.12, [6] = -0.14, [8] = 0, [10] = 0.14 }

export type Key = { Name: string, Midi: number, Black: boolean, WhiteIndex: number, Shift: number }

PianoNotes.Keys = {} :: { Key }
PianoNotes.ByName = {} :: { [string]: Key }

local white = 0
for midi = 21, 108 do
	local pc = midi % 12
	local octave = midi // 12 - 1
	local black = BLACK_SHIFT[pc] ~= nil
	if not black then
		white += 1
	end
	local key: Key = {
		Name = NAMES[pc + 1] .. octave,
		Midi = midi,
		Black = black,
		WhiteIndex = white, -- for a black key: the white key on its left
		Shift = BLACK_SHIFT[pc] or 0,
	}
	table.insert(PianoNotes.Keys, key)
	PianoNotes.ByName[key.Name] = key
end
PianoNotes.WhiteCount = white -- 52

local cache: { [string]: { any } } = {}

-- (SoundId, PlaybackSpeed, Volume) for a key name, from the best sample.
function PianoNotes.resolve(config: any, name: string): (string?, number, number)
	local hit = cache[name]
	if hit then
		return hit[1], hit[2], hit[3]
	end
	local key = PianoNotes.ByName[name]
	if not key then
		return nil, 1, 0
	end
	local samples = config.PIANO_SAMPLES or config.PIANO_NOTES
	local bestMidi, bestId = nil :: number?, nil :: string?
	for _, s in ipairs(samples) do
		local k = PianoNotes.ByName[s.Name]
		if k and (bestMidi == nil or math.abs(k.Midi - key.Midi) < math.abs((bestMidi :: number) - key.Midi)) then
			bestMidi, bestId = k.Midi, s.SoundId
		end
	end
	if not bestMidi then
		return nil, 1, 0
	end
	local speed = 2 ^ ((key.Midi - bestMidi) / 12)
	-- very low/high transposed notes get a little quieter so they stay musical
	local distance = math.abs(key.Midi - 64)
	local volume = math.clamp(0.75 - math.max(0, distance - 24) * 0.008, 0.45, 0.75)
	cache[name] = { bestId, speed, volume }
	return bestId, speed, volume
end

return PianoNotes
