--!strict
local SoundService = game:GetService("SoundService")
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)

local Sound = {}
local cache: { [string]: Sound } = {}

function Sound.play(name: string, pitch: number?, volume: number?)
	local spec = Config.Sounds[name]
	if not cache[name] then
		local s = Instance.new("Sound")
		s.Name = name
		s.SoundId = spec[1]
		s.Parent = SoundService
		cache[name] = s
	end
	local s = cache[name]
	s.Volume = spec[2] * (volume or 1)
	s.PlaybackSpeed = spec[3] * (pitch or 1) * (0.95 + math.random() * 0.1)
	SoundService:PlayLocalSound(s)
end

return Sound
