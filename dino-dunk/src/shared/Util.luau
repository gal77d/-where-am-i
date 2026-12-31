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

local SUFFIX = { "K", "M", "B", "T", "Qa", "Qi" }
-- 1234 -> 1.23K
function Util.short(n: number): string
	if n < 1000 then
		return if n % 1 > 0.04 and n < 100 then string.format("%.1f", n) else tostring(math.floor(n))
	end
	local i = 0
	while n >= 1000 and i < #SUFFIX do
		n /= 1000
		i += 1
	end
	local digits = if n < 10 then 2 elseif n < 100 then 1 else 0
	local cut = 10 ^ digits
	local str = string.format("%." .. digits .. "f", math.floor(n * cut) / cut)
	if digits > 0 then
		str = string.gsub(string.gsub(str, "0+$", ""), "%.$", "")
	end
	return str .. SUFFIX[i]
end

function Util.clock(seconds: number): string
	seconds = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

return Util
