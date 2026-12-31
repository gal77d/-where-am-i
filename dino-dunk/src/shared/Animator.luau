--!strict
-- The animation library. Every clip is a little function that adds rotation/position to bones,
-- so clips can be blended together by weight (walk -> run -> scared -> dance ...).
local Rig = require(script.Parent.Rig)
local Util = require(script.Parent.Util)

local Animator = {}

local sin, cos, abs, pi = math.sin, math.cos, math.abs, math.pi
local keys = Util.keys

local function newChannel(): { number }
	return { 0, 0, 0, 0, 0, 0 }
end
local still: { number } = newChannel()

export type Add = (bone: string, rx: number?, ry: number?, rz: number?, px: number?, py: number?, pz: number?) -> ()
-- t = seconds, p = stride phase (radians, only advances while moving), s = model scale
export type Clip = (add: Add, t: number, p: number, s: number) -> ()

local Clips: { [string]: Clip } = {}
Animator.Clips = Clips

-- "Feet" is not a real bone: moving it lifts all the feet off the ground together.

-- ---------------------------------------------------------------- standing around
function Clips.Idle(add, t, _, s)
	-- slow breathing, weight shifting from leg to leg, tail swaying behind
	local breath = sin(t * 1.7)
	add("Body", breath * 0.012, sin(t * 0.43) * 0.03, sin(t * 0.55) * 0.022, sin(t * 0.55) * 0.09 * s, (breath * 0.035 - 0.05) * s, 0)
	add("Head", sin(t * 0.9 + 0.6) * 0.07 - breath * 0.02, sin(t * 0.47) * 0.3 + sin(t * 1.31) * 0.08, sin(t * 0.7) * 0.05)
	add("Jaw", -0.03 - math.max(0, breath) * 0.05)
	add("Tail", 0.03 + breath * 0.02, sin(t * 0.8) * 0.2)
	add("Tail2", 0, sin(t * 0.8 - 0.8) * 0.28)
	add("Tail3", 0, sin(t * 0.8 - 1.6) * 0.36)
	add("WingL", sin(t * 1.7 + 0.5) * 0.06, 0, 0.03)
	add("WingR", sin(t * 1.7) * 0.06, 0, -0.03)
	add("WingL2", 0.1 + sin(t * 1.1) * 0.1)
	add("WingR2", 0.1 + sin(t * 1.3) * 0.1)
end

function Clips.Graze(add, t, p, s)
	-- head down, sniffing and chewing, now and then a look up
	local up = keys(t % 7, { { 0, 0 }, { 4.8, 0 }, { 5.3, 1 }, { 6.3, 1 }, { 7, 0 } })
	local chew = sin(t * 7)
	add("Body", -0.1 * (1 - up), 0, sin(t * 0.6) * 0.02, 0, (-0.16 + up * 0.12) * s, 0)
	add("Head", -0.95 * (1 - up) + 0.15 * up + sin(t * 2.1) * 0.05, sin(t * 0.6) * 0.3, 0)
	add("Jaw", -0.12 + chew * 0.1)
	add("Tail", 0.12, sin(t * 0.9) * 0.22)
	add("Tail2", 0, sin(t * 0.9 - 0.8) * 0.3)
	add("Tail3", 0, sin(t * 0.9 - 1.6) * 0.35)
end

function Clips.Look(add, t, p, s)
	Clips.Idle(add, t, p, s)
	-- alert: head high, quick bird-like turns, then a curious tilt
	local c = t % 4.2
	add("Head", 0.16, keys(c, { { 0, 0 }, { 0.22, 0.75 }, { 1.3, 0.8 }, { 1.55, -0.7 }, { 2.7, -0.75 }, { 2.95, 0 }, { 4.2, 0 } }),
		keys(c, { { 2.9, 0 }, { 3.1, 0.3 }, { 3.8, 0.3 }, { 4.05, 0 } }))
	add("Body", 0.04, keys(c, { { 0, 0 }, { 0.4, 0.12 }, { 1.3, 0.12 }, { 1.8, -0.12 }, { 2.7, -0.12 }, { 3.2, 0 } }))
end

function Clips.Sleep(add, t, _, s)
	-- lying down with folded legs, slow deep breaths, tail curled round
	local breath = sin(t * 1.1)
	add("Body", 0, 0, 0.03, 0, (-1.15 + breath * 0.05) * s, 0)
	add("Head", -0.62 + breath * 0.03, 0.55, 0.12)
	add("Tail", -0.22, 0.5)
	add("Tail2", 0, 0.6)
	add("Tail3", 0.08, 0.6)
	add("Jaw", -0.02 - math.max(0, breath) * 0.06)
end

function Clips.Dance(add, t, p, s)
	-- four-legged groove: weight side to side, stamping, head tossing
	local b = t * 5
	add("Body", sin(b * 2) * 0.03, sin(b) * 0.09, sin(b) * 0.07, sin(b) * 0.22 * s, (-0.12 - abs(sin(b)) * 0.12) * s, 0)
	add("Head", 0.12 + sin(b * 2) * 0.18, sin(b) * 0.25, -sin(b) * 0.2)
	add("Jaw", -0.12 - math.max(0, sin(b * 2)) * 0.15)
	add("Tail", 0.18, sin(b) * 0.4)
	add("Tail2", 0, sin(b - 0.8) * 0.5)
	add("Tail3", 0, sin(b - 1.6) * 0.5)
end

-- ---------------------------------------------------------------- getting around
-- The legs are handled by Animator.plant, so the feet really stay where they step.
function Clips.Walk(add, t, p, s)
	add("Body", sin(p * 2 + 0.4) * 0.018, sin(p) * 0.035, sin(p + 0.5) * 0.035, sin(p + 0.5) * 0.06 * s, (-0.1 + cos(p * 2) * 0.05) * s, 0)
	add("Head", sin(p * 2 + 1.2) * 0.055, -sin(p) * 0.05, -sin(p + 0.5) * 0.03)
	add("Tail", 0.06 + sin(p * 2) * 0.02, -sin(p) * 0.2)
	add("Tail2", 0, -sin(p - 0.7) * 0.27)
	add("Tail3", 0, -sin(p - 1.4) * 0.3)
end

function Clips.Run(add, t, p, s)
	add("Body", sin(p * 2 + 0.6) * 0.05, sin(p) * 0.05, sin(p) * 0.04, 0, (-0.16 + abs(cos(p)) * 0.22) * s, 0)
	add("Head", 0.06 - sin(p * 2 + 0.9) * 0.09, -sin(p) * 0.05)
	add("Jaw", -0.16 - sin(p * 2) * 0.05)
	add("Tail", 0.3 + sin(p * 2) * 0.06, -sin(p) * 0.16)
	add("Tail2", 0.06 + sin(p * 2 - 0.8) * 0.08, -sin(p - 0.7) * 0.22)
	add("Tail3", sin(p * 2 - 1.6) * 0.1, -sin(p - 1.4) * 0.25)
end

function Clips.Strut(add, t, p, s)
	-- two-legged walk: hips swing, head steadies itself like a bird's, tail counterbalances
	add("Body", 0.01 + sin(p * 2) * 0.02, sin(p) * 0.075, sin(p + 0.4) * 0.045, sin(p + 0.4) * 0.1 * s, (-0.13 + cos(p * 2) * 0.07) * s, 0)
	add("Head", 0.02 - sin(p * 2) * 0.05, -sin(p) * 0.085, -sin(p + 0.4) * 0.05, 0, 0, sin(p * 2 + 0.6) * 0.07 * s)
	add("WingL", 0.12 + sin(p) * 0.14)
	add("WingR", 0.12 - sin(p) * 0.14)
	add("Tail", 0.04, -sin(p) * 0.2)
	add("Tail2", 0, -sin(p - 0.7) * 0.28)
	add("Tail3", 0, -sin(p - 1.4) * 0.34)
end

function Clips.Sprint(add, t, p, s)
	-- low and stretched out, tail stiff, mouth open
	add("Body", -0.1 + sin(p * 2) * 0.03, sin(p) * 0.07, sin(p) * 0.04, 0, (-0.3 + abs(cos(p)) * 0.26) * s, 0)
	add("Head", 0.16 - sin(p * 2) * 0.05, -sin(p) * 0.08)
	add("Jaw", -0.24 - sin(p * 2) * 0.06)
	add("WingL", 0.35 + sin(p) * 0.18)
	add("WingR", 0.35 - sin(p) * 0.18)
	add("WingL2", 0.4)
	add("WingR2", 0.4)
	add("Tail", 0.14, -sin(p) * 0.14)
	add("Tail2", 0.03, -sin(p - 0.7) * 0.2)
	add("Tail3", 0, -sin(p - 1.4) * 0.26)
end

function Clips.BallerDance(add, t, _, s)
	-- balances the ball on its snout: neck up, tiny corrections, tail working to keep steady
	local b = t * 3.4
	add("Body", 0.1, sin(b * 0.5) * 0.12, sin(b) * 0.05, sin(b) * 0.2 * s, (-0.2 + sin(b * 2) * 0.09) * s, 0)
	add("Head", 0.34 + sin(b * 2 + 0.5) * 0.05, sin(b * 0.5 + 1) * 0.16, -sin(b) * 0.09)
	add("Jaw", -0.04)
	add("WingL", 0.35 + sin(b * 2) * 0.25, 0, -0.25)
	add("WingR", 0.35 - sin(b * 2) * 0.25, 0, 0.25)
	add("Tail", 0.05, -sin(b) * 0.4)
	add("Tail2", 0, -sin(b - 0.8) * 0.45)
	add("Tail3", 0, -sin(b - 1.6) * 0.5)
end

function Clips.BipedSleep(add, t, _, s)
	-- sits down on folded legs and tucks its head to the side, like a big bird
	local breath = sin(t * 1.1)
	add("Body", 0.03, 0, 0.02, 0, (-1.3 + breath * 0.045) * s, 0)
	add("Head", -0.72 + breath * 0.03, 0.75, 0.14)
	add("WingL", 0.25)
	add("WingR", 0.25)
	add("Tail", -0.14, 0.5)
	add("Tail2", 0.05, 0.65)
	add("Tail3", 0.08, 0.65)
	add("Jaw", -0.02 - math.max(0, breath) * 0.05)
end

function Clips.Fly(add, t, p, s)
	-- a few deep strokes, then a glide
	local cycle = t % 5.2
	local power = keys(cycle, { { 0, 1 }, { 2.8, 1 }, { 3.4, 0.12 }, { 4.7, 0.12 }, { 5.2, 1 } })
	local f = t * 6.5
	local up = sin(f)
	add("Body", 0.05 * power, 0, sin(t * 0.9) * 0.1, 0, (-up * 0.32 * power + sin(t * 1.1) * 0.35) * s, 0)
	add("WingL", 0.05, 0, -up * 0.62 * power - 0.1)
	add("WingR", 0.05, 0, up * 0.62 * power + 0.1)
	add("WingL2", 0, 0, -sin(f - 1.1) * 0.6 * power + 0.05)
	add("WingR2", 0, 0, sin(f - 1.1) * 0.6 * power - 0.05)
	add("LegFL", -0.5 + sin(t * 1.6) * 0.07)
	add("LegFR", -0.5 - sin(t * 1.6) * 0.07)
	add("Head", 0.05 + sin(f - 0.5) * 0.04 * power, sin(t * 0.6) * 0.25)
	add("Tail", 0.05, sin(t * 1.4) * 0.12)
end

function Clips.FlyFast(add, t, p, s)
	local f = t * 11
	local up = sin(f)
	add("Body", -0.12, 0, sin(t * 1.3) * 0.08, 0, -up * 0.3 * s, 0)
	add("WingL", 0, 0, -up * 0.72)
	add("WingR", 0, 0, up * 0.72)
	add("WingL2", 0, 0, -sin(f - 1.1) * 0.7)
	add("WingR2", 0, 0, sin(f - 1.1) * 0.7)
	add("LegFL", -0.65)
	add("LegFR", -0.65)
	add("Head", 0.16)
	add("Jaw", -0.32)
end

-- ---------------------------------------------------------------- reactions
function Clips.Scared(add, t, _, s)
	-- t counts from the fright: a startled hop, then head up, tense, breathing fast
	local crouch = keys(t, { { 0, 0 }, { 0.09, 1 }, { 0.18, 0 } })
	local jump = math.max(0, sin(math.clamp((t - 0.14) / 0.36, 0, 1) * pi))
	local land = keys(t, { { 0.48, 0 }, { 0.56, 1 }, { 0.8, 0 } })
	local tense = keys(t, { { 0, 0 }, { 0.2, 1 } })
	add("Body", 0.06 * tense, 0, sin(t * 34) * 0.006, 0, (jump * 1.1 - crouch * 0.3 - land * 0.35 - 0.12) * s, 0)
	add("Feet", 0, 0, 0, 0, jump * 0.95 * s, 0)
	add("Head", 0.34 * tense, sin(t * 5) * 0.12 * tense, 0)
	add("Jaw", -0.3 * tense - sin(t * 14) * 0.03)
	add("Tail", 0.34 * tense, sin(t * 9) * 0.08)
	add("Tail2", 0.1, sin(t * 9 - 0.8) * 0.12)
	add("WingL", 0.45 * tense, 0, -0.35 * tense)
	add("WingR", 0.45 * tense, 0, 0.35 * tense)
end

function Clips.Roar(add, t, _, s)
	-- breathes in, throws the head forward and ROARS with the whole body, then a stomp
	local wind = keys(t, { { 0, 0 }, { 0.5, 1 }, { 0.72, 0 } })
	local yell = keys(t, { { 0.5, 0 }, { 0.75, 1 }, { 1.85, 1 }, { 2.2, 0 } })
	local shake = sin(t * 38) * 0.022 * yell
	add("Body", wind * 0.13 - yell * 0.1, shake, 0, 0, (wind * 0.12 - yell * 0.3) * s, 0)
	add("Head", wind * 0.3 + yell * 0.16, shake * 1.8 + sin(t * 2.3) * 0.22 * yell, 0)
	add("Jaw", -yell * 0.62 - sin(t * 29) * 0.03 * yell)
	add("WingL", 0.2 * wind + yell * 0.4, 0, -yell * 0.3)
	add("WingR", 0.2 * wind + yell * 0.4, 0, yell * 0.3)
	add("Tail", yell * 0.16, sin(t * 4) * 0.2)
	add("Tail2", 0.05, sin(t * 4 - 0.8) * 0.28)
	add("Tail3", 0, sin(t * 4 - 1.6) * 0.3)
	add("Body", 0, 0, 0, 0, -keys(t, { { 2.1, 0 }, { 2.3, 0.25 }, { 2.55, 0 } }) * s, 0)
end

function Clips.Limp(add, t)
	-- knocked out: everything relaxes
	local k = keys(t, { { 0, 0 }, { 0.35, 1 } })
	for i, name in { "LegFL", "LegFR", "LegBL", "LegBR" } do
		add(name, (0.25 + 0.12 * (i % 2)) * k + sin(t * 5 + i) * 0.05, 0, 0)
		add(name .. "2", -0.35 * k)
		add(name .. "3", 0.35 * k)
	end
	add("Head", -0.3 * k, 0.15 * k, 0.2 * k)
	add("WingL", 0.2 * k, 0, 0.25 * k)
	add("WingR", 0.2 * k, 0, -0.25 * k)
	add("Tail", -0.12 * k, 0.15 * k)
	add("Tail2", -0.05 * k, 0.2 * k)
	add("Jaw", -0.32 * k)
end

function Clips.Dazed(add, t, _, s)
	-- just took a basketball to the head: sways on wobbly knees
	local k = keys(t, { { 0, 0 }, { 0.08, 1 }, { 0.5, 0.8 } })
	local w = sin(t * 9)
	add("Body", -0.05 * k, w * 0.05, w * 0.1 * k, w * 0.25 * s, (-0.25 - 0.35 * math.min(t, 1)) * k * s, 0)
	add("Head", keys(t, { { 0, 0 }, { 0.07, 0.5 }, { 0.3, 0.05 }, { 0.8, -0.35 } }), sin(t * 7) * 0.3, sin(t * 8 + 1) * 0.22)
	add("Jaw", -0.3)
	add("Tail", -0.1, sin(t * 8) * 0.25)
	add("Tail2", 0, sin(t * 8 - 0.8) * 0.3)
end

-- ---------------------------------------------------------------- mixing
function Animator.newPose(): Rig.Pose
	return {}
end

-- Builds a pose from weighted clips. `states` = { {clipName, weight, time} }
function Animator.mix(pose: Rig.Pose, states: { { any } }, phase: number, scale: number)
	for _, ch in pose do
		table.clear(ch)
		ch[1], ch[2], ch[3], ch[4], ch[5], ch[6] = 0, 0, 0, 0, 0, 0
	end
	for _, state in states do
		local w = state[2]
		if w > 0.001 then
			local function add(bone: string, rx: number?, ry: number?, rz: number?, px: number?, py: number?, pz: number?)
				local ch = pose[bone]
				if not ch then
					ch = { 0, 0, 0, 0, 0, 0 }
					pose[bone] = ch
				end
				-- tails point backwards, so flip them: positive always means "up"
				local flip = if string.sub(bone, 1, 4) == "Tail" then -1 else 1
				ch[1] += (rx or 0) * w * flip
				ch[2] += (ry or 0) * w
				ch[3] += (rz or 0) * w
				ch[4] += (px or 0) * w
				ch[5] += (py or 0) * w
				ch[6] += (pz or 0) * w
			end
			Clips[state[1]](add, state[3], phase, scale)
		end
	end
end

-- ---------------------------------------------------------------- feet
-- Which part of the step each foot is in. A walk always keeps feet down; a run has moments in the air.
local WALK: { [string]: number } = { LegBL = 0, LegFL = 0.25, LegBR = 0.5, LegFR = 0.75 }
local TROT: { [string]: number } = { LegBL = 0, LegFL = 0.5, LegBR = 0.5, LegFR = 1 }

-- How fast the step cycle has to turn so feet don't slide at this speed, plus the length of one step.
function Animator.stride(hip: number, speed: number, run: number): (number, number)
	local duty = Util.lerp(0.62, 0.42, run)
	local step = hip * Util.lerp(0.72, 1.05, run)
	local rate = 2 * pi * duty * speed / step
	local top = 30
	if rate > top then
		step *= math.min(rate / top, 1.3)
		rate = top
	end
	return rate, step
end

local function angle(v: Vector3): number
	return math.atan2(-v.Z, -v.Y) -- 0 = straight down, positive = forwards
end

export type Feet = { phase: number, step: number, move: number, run: number, weight: number, kick: number }

-- Bends hips, knees and ankles so every foot lands exactly where the step cycle wants it.
function Animator.plant(rig: Rig.Rig, pose: Rig.Pose, f: Feet)
	if #rig.legs == 0 or f.weight <= 0 then
		return
	end
	local bodyAt = rig.pivots.Body
	local b: { number } = (pose :: any).Body or still
	local body = CFrame.new(bodyAt + Vector3.new(b[4], b[5], b[6])) * CFrame.fromEulerAnglesYXZ(b[1], b[2], b[3])
	local air = ((pose :: any).Feet or still)[5]
	local duty = Util.lerp(0.62, 0.42, f.run)
	for _, leg in rig.legs do
		local H, K, A, T = leg.joints[1], leg.joints[2], leg.joints[3], leg.joints[4]
		local offset = if #rig.legs == 2 then (if leg.side < 0 then 0 else 0.5) else Util.lerp(WALK[leg.name], TROT[leg.name], f.run)
		local u = (f.phase / (2 * pi) + offset) % 1
		local ahead, lift, heel, toe = 0, 0, 0, 0
		if u < duty then
			local k = u / duty
			ahead = 0.5 - k
			heel = -math.max(0, k - 0.62) * 1.5
		else
			local k = (u - duty) / (1 - duty)
			local e = k * k * (3 - 2 * k)
			ahead = e - 0.5
			lift = sin(k * pi) * Util.lerp(0.13, 0.24, f.run)
			heel = -0.57 * (1 - k) ^ 1.5 - sin(k * pi) * 0.35
			toe = -sin(math.min(k * 1.5, 1) * pi) * 0.75 + sin(math.max(0, k - 0.6) / 0.4 * pi) * 0.22
		end
		local kick = if leg.name == "LegFR" then f.kick else 0
		local m = f.move
		heel, toe = heel * m, toe * m - kick * 0.4
		local target = T + Vector3.new(0, (lift * m + kick * 0.2) * rig.size + air, -ahead * f.step * m - kick * 0.16 * rig.size)
		-- the ankle rides above the foot, tilted by the heel
		local foot = A - T
		local ankle = target + CFrame.Angles(heel, 0, 0) * foot
		local v = body:PointToObjectSpace(ankle) + bodyAt - H
		local thigh, shin = K - H, A - K
		local l1, l2 = Vector2.new(thigh.Y, thigh.Z).Magnitude, Vector2.new(shin.Y, shin.Z).Magnitude
		local flat = Vector2.new(v.Y, v.Z).Magnitude
		local d = math.clamp(flat, math.abs(l1 - l2) + 0.02 * l1, (l1 + l2) * 0.992)
		local bend = math.acos(math.clamp((l1 * l1 + d * d - l2 * l2) / (2 * l1 * d), -1, 1))
		if angle(thigh) < angle(A - H) then
			bend = -bend -- elbows point backwards
		end
		local a1 = angle(v) + bend
		local knee = Vector3.new(0, -math.cos(a1) * l1, -math.sin(a1) * l1)
		local reach = Vector3.new(0, v.Y, v.Z) * (d / math.max(flat, 0.001))
		local a2 = angle(reach - knee)
		local r1 = a1 - angle(thigh)
		local r2 = a2 - angle(shin) - r1
		local lean = math.atan2(v.X, d) - math.atan2(A.X - H.X, Vector2.new(A.Y - H.Y, A.Z - H.Z).Magnitude)
		-- shortest way round, so nothing ever spins a full turn
		r1 = (r1 + pi) % (2 * pi) - pi
		r2 = (r2 + pi) % (2 * pi) - pi
		local r3 = heel - r1 - r2 - b[1]
		local w = f.weight
		local names = leg.bones
		local function set(name: string, rx: number, rz: number)
			local ch: { number } = (pose :: any)[name] or newChannel()
			ch[1], ch[3] = Util.lerp(ch[1], rx, w), Util.lerp(ch[3], rz, w)
			pose[name] = ch
		end
		set(names[1], r1, lean)
		set(names[2], r2, 0)
		if names[4] then
			set(names[3], r3, -lean - b[3])
			set(names[4], toe - heel, 0)
		else
			set(names[3], r3 + toe, -lean - b[3])
		end
	end
end

function Animator.blink(pose: Rig.Pose, closed: number)
	pose.LidR = { 0, 0, -closed * 1.45, 0, 0, 0 }
	pose.LidL = { 0, 0, closed * 1.45, 0, 0, 0 }
end

-- Which clip plays for a server state, given how the dino gets around.
function Animator.clipFor(state: string, gait: string): string
	if gait == "fly" then
		return if state == "Run" or state == "Scared" then "FlyFast" else "Fly"
	elseif state == "Move" then
		return if gait == "biped" then "Strut" else "Walk"
	elseif state == "Run" then
		return if gait == "biped" then "Sprint" else "Run"
	elseif gait == "biped" and state == "Dance" then
		return "BallerDance"
	elseif gait == "biped" and state == "Sleep" then
		return "BipedSleep"
	end
	return state
end

-- ---------------------------------------------------------------- dribbling
-- Runs after the clips. w = how much we are { dribble, resting, balancing } (adds up to 1).
-- Returns how far a four-legged dribbler should lift its front foot.
function Animator.dribble(pose: Rig.Pose, d: Rig.Dribble, t: number, w: { number }, moving: boolean, s: number): number
	local rate = math.clamp(2.6 / math.sqrt(math.max(d.top, 0.5) / 2), 0.9, 2.6) * (if moving then 1.25 else 1)
	local u = (t * rate) % 1
	local h = 4 * u * (1 - u) -- 0 on the floor, 1 in the hand
	local bounce = if d.kind == "air" then (h - 1) * d.top - d.radius else h * math.max(d.top - d.radius * 2, d.radius * 0.6)
	pose.Ball = {
		-t * 7 * w[1], t * 9 * w[3], 0,
		0, bounce * w[1] + (if d.kind == "air" then -d.radius else 0) * w[2], 0,
		w[3],
	}
	if d.kind == "arm" and pose.WingR then
		-- hand rides the ball down, waits, and meets it on the way up
		local arm: { number } = (pose :: any).WingR
		local wrist: { number } = (pose :: any).WingR2 or newChannel()
		arm[1] = Util.lerp(arm[1], -0.12 + h * 0.4, w[1])
		arm[3] = Util.lerp(arm[3], 0.22, w[1])
		wrist[1] = Util.lerp(wrist[1], -0.25 + h * 0.45, w[1])
		pose.WingR2 = wrist
	end
	local head = pose.Head
	if head and not moving then
		head[1] += ((h - 0.5) * 0.05 - 0.06) * w[1] -- keeps an eye on the ball
		head[2] -= 0.12 * w[1]
	end
	return if d.kind == "leg" and not moving then math.max(0, h - 0.35) * 1.5 * w[1] else 0
end

-- ---------------------------------------------------------------- getting knocked out
-- Returns the offset from where it stood, clip, how planted the feet are, when it fades and when it is gone.
Animator.DeathKinds = { "FallLeft", "FallRight", "Faint" }

function Animator.death(kind: string, t: number, height: number, width: number): (CFrame, string, number, number, number)
	if kind == "Tumble" then
		-- flyers fold up and spiral down to the ground
		local y = -math.min(t * t * 34, 60)
		return CFrame.new(0, y, 0) * CFrame.Angles(-math.min(t * 1.3, 1), t * 5, sin(t * 3) * 0.7), "Limp", 0, 0.95, 1.35
	end
	local side = if kind == "FallLeft" then 1 elseif kind == "FallRight" then -1 else 0
	if side == 0 then
		-- knees give way, slumps onto the belly, then rolls over a little
		local down = keys(t, { { 0.45, 0 }, { 1, 1 } })
		return CFrame.new(0, -0.02 * height * down, 0) * CFrame.Angles(-0.05 * down, 0, 0.16 * down), if t < 1 then "Dazed" else "BipedSleep", 1, 1.9, 2.4
	end
	-- wobbles, then keels over sideways and lands with a thud
	local fall = keys(t, { { 0.55, 0 }, { 0.8, 0.3 }, { 1.05, 1 }, { 1.13, 0.955 }, { 1.24, 1 } })
	local lift = fall * width * 0.8
	return CFrame.new(side * -0.18 * height * fall, lift, 0) * CFrame.Angles(0, 0, side * fall * 1.5), if t < 0.55 then "Dazed" else "Limp", 1 - keys(t, { { 0.5, 0 }, { 0.75, 1 } }), 2, 2.5
end

return Animator
