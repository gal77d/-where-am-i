--!strict
local Util = {}

function Util.lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

function Util.smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- Frame-rate independent "move towards" factor.
function Util.damp(speed: number, dt: number): number
	return 1 - math.exp(-speed * dt)
end

function Util.backOut(t: number): number
	t = math.clamp(t, 0, 1) - 1
	return 1 + 2.7 * t * t * t + 1.7 * t * t
end

function Util.elasticOut(t: number): number
	if t <= 0 then
		return 0
	elseif t >= 1 then
		return 1
	end
	return 2 ^ (-9 * t) * math.sin((t * 8 - 0.75) * 2.0944) + 1
end

-- Keyframe track: { {time, value}, ... } with smooth interpolation.
function Util.keys(t: number, track: { { number } }): number
	if t <= track[1][1] then
		return track[1][2]
	end
	for i = 2, #track do
		local b = track[i]
		if t < b[1] then
			local a = track[i - 1]
			return Util.lerp(a[2], b[2], Util.smooth((t - a[1]) / (b[1] - a[1])))
		end
	end
	return track[#track][2]
end

function Util.commas(n: number): string
	local s = tostring(math.floor(n))
	local k = 1
	while k > 0 do
		s, k = string.gsub(s, "^(-?%d+)(%d%d%d)", "%1,%2")
	end
	return s
end

return Util
