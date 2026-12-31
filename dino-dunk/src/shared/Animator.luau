--!strict
-- The animation library. Every clip is a little function that adds rotation/position to bones,
-- so clips can be blended together by weight (walk -> run -> scared -> dance ...).
local Rig = require(script.Parent.Rig)
local Util = require(script.Parent.Util)

local Animator = {}

local sin, cos, abs, pi = math.sin, math.cos, math.abs, math.pi
local keys = Util.keys

export type Add = (bone: string, rx: number?, ry: number?, rz: number?, px: number?, py: number?, pz: number?) -> ()
-- t = seconds, p = stride phase (radians, only advances while moving), s = model scale
export type Clip = (add: Add, t: number, p: number, s: number) -> ()

local Clips: { [string]: Clip } = {}
Animator.Clips = Clips

-- ---------------------------------------------------------------- standing around
function Clips.Idle(add, t, _, s)
	add("Body", 0, 0, sin(t * 1.3) * 0.02, 0, sin(t * 2.6) * 0.05 * s, 0)
	add("Head", sin(t * 2.6 + 0.6) * 0.05, sin(t * 0.7) * 0.22, 0)
	add("Tail", 0, sin(t * 5) * 0.35, 0)
	add("Tail2", 0, sin(t * 5 - 0.8) * 0.4, 0)
	add("WingL", 0, 0, 0.05 * sin(t * 2.6))
	add("WingR", 0, 0, -0.05 * sin(t * 2.6))
end

function Clips.Graze(add, t, p, s)
	Clips.Idle(add, t, p, s)
	local chew = sin(t * 9)
	add("Head", -0.95 + chew * 0.07, sin(t * 0.8) * 0.25, 0)
	add("Body", -0.07, 0, 0)
	add("Jaw", -0.2 + chew * 0.2)
end

function Clips.Look(add, t, p, s)
	Clips.Idle(add, t, p, s)
	-- snappy cartoon head turns: left ... right ... tilt?
	local c = t % 3.2
	add("Head", 0.12, keys(c, { { 0, 0 }, { 0.18, 0.9 }, { 1, 0.9 }, { 1.2, -0.9 }, { 2, -0.9 }, { 2.2, 0 }, { 3.2, 0 } }),
		keys(c, { { 2.2, 0 }, { 2.35, 0.45 }, { 2.9, 0.45 }, { 3.1, 0 } }))
end

function Clips.Sleep(add, t, _, s)
	local breathe = sin(t * 1.5)
	add("Body", 0, 0, 0.06, 0, (-0.42 + breathe * 0.07) * s, 0)
	add("Head", -0.6 + breathe * 0.06, 0.25, 0.2, 0, -0.1 * s, 0)
	add("LegFL", 1.25, 0, 0, 0, 0.35 * s, 0)
	add("LegFR", 1.25, 0, 0, 0, 0.35 * s, 0)
	add("LegBL", -1.25, 0, 0, 0, 0.35 * s, 0)
	add("LegBR", -1.25, 0, 0, 0, 0.35 * s, 0)
	add("Tail", -0.4, 0.5)
	add("Jaw", -0.12 - breathe * 0.12)
end

function Clips.Dance(add, t, _, s)
	-- 2-legged victory boogie
	local b = t * 8
	add("Body", 0.95 + sin(b * 2) * 0.08, sin(b * 0.5) * 0.7, sin(b) * 0.22, sin(b) * 0.35 * s, (0.55 + abs(sin(b)) * 0.55) * s, 0)
	add("Head", -0.8 + sin(b * 2) * 0.2, 0, -sin(b) * 0.4)
	add("LegFL", 0.4 + sin(b) * 1.1, 0, -0.4)
	add("LegFR", 0.4 - sin(b) * 1.1, 0, 0.4)
	add("LegBL", -0.95 + math.max(0, sin(b)) * 0.7)
	add("LegBR", -0.95 + math.max(0, -sin(b)) * 0.7)
	add("Tail", 0, sin(b * 2) * 0.8)
	add("WingL", 0, 0, -1 - sin(b) * 0.7)
	add("WingR", 0, 0, 1 - sin(b) * 0.7)
end

-- ---------------------------------------------------------------- getting around
function Clips.Walk(add, t, p, s)
	add("LegFL", sin(p) * 0.65)
	add("LegBR", sin(p) * 0.65)
	add("LegFR", -sin(p) * 0.65)
	add("LegBL", -sin(p) * 0.65)
	add("Body", 0, 0, sin(p) * 0.05, 0, abs(sin(p)) * 0.14 * s, 0)
	add("Head", sin(p * 2) * 0.09, 0, -sin(p) * 0.06)
	add("Tail", 0.1, sin(p) * 0.45)
	add("Tail2", 0, sin(p - 0.8) * 0.5)
end

function Clips.Run(add, t, p, s)
	-- bouncy gallop: front pair and back pair swing together
	add("LegFL", sin(p) * 1.15)
	add("LegFR", sin(p - 0.5) * 1.15)
	add("LegBL", -sin(p + 0.2) * 1.15)
	add("LegBR", -sin(p - 0.3) * 1.15)
	add("Body", sin(p + 0.6) * 0.2, 0, 0, 0, (0.15 + math.max(0, cos(p)) * 0.75) * s, 0)
	add("Head", -sin(p + 0.3) * 0.25)
	add("Tail", 0.7 + sin(p) * 0.35, sin(p * 2) * 0.2)
	add("Tail2", 0.2 + sin(p - 0.8) * 0.4)
end

function Clips.Strut(add, t, p, s)
	-- cool two-legged walk with a head bob
	add("LegFL", sin(p) * 0.75)
	add("LegFR", -sin(p) * 0.75)
	add("Body", 0.04, sin(p) * 0.1, sin(p) * 0.09, 0, abs(cos(p)) * 0.2 * s, 0)
	add("Head", sin(p * 2) * 0.06, -sin(p) * 0.1, -sin(p) * 0.08, 0, 0, sin(p * 2) * 0.13 * s)
	add("WingL", 0.35 - sin(p) * 0.5)
	add("WingR", 0.35 + sin(p) * 0.5)
	add("Tail", 0.08, -sin(p) * 0.35)
	add("Tail2", 0, -sin(p - 0.8) * 0.4)
end

function Clips.Sprint(add, t, p, s)
	-- head down, tail up, tiny arms flailing
	add("LegFL", sin(p) * 1.25)
	add("LegFR", -sin(p) * 1.25)
	add("Body", -0.24, sin(p) * 0.08, 0, 0, abs(cos(p)) * 0.55 * s, 0)
	add("Head", 0.3 + sin(p * 2) * 0.1, 0, sin(p) * 0.08)
	add("Jaw", -0.5 + sin(t * 24) * 0.15)
	add("WingL", 0.6 + sin(t * 26) * 0.6, 0, -0.5)
	add("WingR", 0.6 - sin(t * 26) * 0.6, 0, 0.5)
	add("Tail", 0.3, sin(p) * 0.3)
	add("Tail2", 0.1, sin(p - 0.8) * 0.45)
end

function Clips.BallerDance(add, t, _, s)
	-- spin the ball on one claw and groove
	local b = t * 7
	add("Body", 0.12, sin(b * 0.5) * 0.5, sin(b) * 0.16, sin(b) * 0.18 * s, abs(sin(b)) * 0.45 * s, 0)
	add("Head", 0.3 + sin(b * 2) * 0.15, 0, -sin(b) * 0.25)
	add("LegFL", math.max(0, sin(b)) * 0.9)
	add("LegFR", math.max(0, -sin(b)) * 0.9)
	add("WingL", 0.6 + sin(b * 2) * 0.6, 0, -0.9)
	add("WingR", 2.4, 0, 0.3)
	add("Tail", 0.1, sin(b * 2) * 0.6)
	add("Tail2", 0, sin(b * 2 - 0.8) * 0.6)
	add("Jaw", -0.25 - sin(b * 2) * 0.2)
end

function Clips.BipedSleep(add, t, _, s)
	local breathe = sin(t * 1.5)
	add("Body", 0.05, 0, 0.05, 0, (-0.75 + breathe * 0.05) * s, 0)
	add("Head", -0.55 + breathe * 0.06, 0.3, 0.18)
	add("LegFL", 1.35, 0, -0.15)
	add("LegFR", 1.35, 0, 0.15)
	add("WingL", 0.3)
	add("WingR", 0.3)
	add("Tail", -0.25, 0.6)
	add("Tail2", 0, 0.6)
	add("Jaw", -0.12 - breathe * 0.12)
end

function Clips.Fly(add, t, p, s)
	local f = t * 11
	local up = sin(f)
	add("Body", 0.05, 0, sin(t * 1.3) * 0.12, 0, (-up * 0.28 + sin(t * 1.7) * 0.4) * s, 0)
	add("WingL", 0, 0, -up * 0.85)
	add("WingR", 0, 0, up * 0.85)
	add("WingL2", 0, 0, -sin(f - 1) * 0.7)
	add("WingR2", 0, 0, sin(f - 1) * 0.7)
	for _, leg in { "LegFL", "LegFR", "LegBL", "LegBR" } do
		add(leg, -1.05 + sin(t * 3) * 0.15)
	end
	add("Head", sin(f - 0.5) * 0.08, sin(t * 0.9) * 0.3)
	add("Tail", sin(f - 1) * 0.2, sin(t * 2) * 0.2)
	add("Tail2", sin(f - 1.8) * 0.25, sin(t * 2 - 0.8) * 0.3)
end

function Clips.FlyFast(add, t, p, s)
	Clips.Fly(add, t * 1.8, p, s)
	add("Body", -0.25)
	add("Head", 0.25)
	add("Jaw", -0.4)
end

-- ---------------------------------------------------------------- reactions
function Clips.Scared(add, t, _, s)
	-- t counts from the fright: jump straight up, limbs out, shiver
	local jump = math.max(0, sin(math.clamp(t / 0.45, 0, 1) * pi))
	local shake = sin(t * 60) * 0.06
	add("Body", 0.1, shake, 0, shake * s, jump * 2.2 * s, 0)
	add("Head", 0.4, 0, shake * 2)
	add("LegFL", 0.7 * jump, 0, -0.6 * jump)
	add("LegFR", 0.7 * jump, 0, 0.6 * jump)
	add("LegBL", -0.7 * jump, 0, -0.6 * jump)
	add("LegBR", -0.7 * jump, 0, 0.6 * jump)
	add("Tail", 1.1)
	add("Jaw", -0.6)
	add("WingL", 0, 0, -1.4)
	add("WingR", 0, 0, 1.4)
end

function Clips.Roar(add, t, _, s)
	-- boss: wind up, SCREECH, stomp
	local wind = keys(t, { { 0, 0 }, { 0.5, 1 }, { 0.7, 0 } })
	local yell = keys(t, { { 0.5, 0 }, { 0.7, 1 }, { 1.8, 1 }, { 2.1, 0 } })
	local shake = sin(t * 45) * 0.05 * yell
	add("Body", wind * 0.35 - yell * 0.2, shake, 0, 0, -wind * 0.25 * s, 0)
	add("Head", -wind * 0.6 + yell * 0.5, shake * 2, 0)
	add("Jaw", -yell * 0.7)
	add("WingL", 0, 0, -wind * 0.4 - yell * (1.7 + sin(t * 30) * 0.4))
	add("WingR", 0, 0, wind * 0.4 + yell * (1.7 + sin(t * 30) * 0.4))
	local stomp = keys(t, { { 2, 0 }, { 2.25, 1 }, { 2.4, 0 } })
	add("LegFL", stomp * 1.2)
	add("Body", 0, 0, stomp * 0.2)
end

function Clips.Limp(add, t)
	-- all limbs flail: used while bonked dinos fly through the air
	for i, name in { "LegFL", "LegFR", "LegBL", "LegBR" } do
		add(name, sin(t * 22 + i * 1.7) * 1.1, 0, cos(t * 18 + i) * 0.4)
	end
	add("Head", 0.35, sin(t * 20) * 0.35, sin(t * 16) * 0.3)
	add("WingL", 0, 0, -1 + sin(t * 24))
	add("WingR", 0, 0, 1 - cos(t * 24))
	add("Tail", 0, sin(t * 26) * 0.9)
	add("Jaw", -0.6)
end

function Clips.Stiff(add)
	add("LegFL", 0.15, 0, -0.2)
	add("LegFR", 0.15, 0, 0.2)
	add("LegBL", -0.15, 0, -0.2)
	add("LegBR", -0.15, 0, 0.2)
	add("Head", 0.4)
	add("Jaw", -0.6)
	add("Tail", 0.9)
	add("WingL", 0, 0, -1.3)
	add("WingR", 0, 0, 1.3)
end

-- ---------------------------------------------------------------- mixing
function Animator.newPose(): Rig.Pose
	return {}
end

local KNEES: { [string]: string } = { LegFL = "LegFL2", LegFR = "LegFR2", LegBL = "LegBL2", LegBR = "LegBR2" }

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
				local flip = if bone == "Tail" or bone == "Tail2" then -1 else 1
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
	-- Follow-through: knees fold whenever a leg swings, and the tail tip chases the tail.
	for leg, knee in pairs(KNEES) do
		local ch = pose[leg]
		if ch then
			local k = pose[knee] or { 0, 0, 0, 0, 0, 0 }
			k[1] = -math.min(math.abs(ch[1]) * 0.8, 1.5)
			pose[knee] = k
		end
	end
	local tail = pose.Tail2
	if tail then
		pose.Tail3 = { tail[1] * 1.2, tail[2] * 1.2, tail[3], 0, 0, 0 }
	end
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
-- Runs after the clips. w = how much we are { dribble, resting, spinning } (adds up to 1).
function Animator.dribble(pose: Rig.Pose, d: Rig.Dribble, t: number, w: { number }, moving: boolean, s: number)
	local rate = math.clamp(2.6 / math.sqrt(math.max(d.top, 0.5) / 2), 0.9, 2.6) * (if moving then 1.25 else 1)
	local u = (t * rate) % 1
	local h = 4 * u * (1 - u) -- 0 on the floor, 1 in the hand
	local bounce = if d.kind == "air" then (h - 1) * d.top - d.radius else h * math.max(d.top - d.radius, 0.3)
	local spinX = if d.kind == "arm" then d.radius * 0.6 else -d.x
	pose.Ball = {
		-t * 7 * w[1], t * 16 * w[3], 0,
		spinX * w[3],
		bounce * w[1] + (if d.kind == "air" then -d.radius else 0) * w[2] + (d.spinY - d.radius) * w[3] + sin(t * 7) * 0.12 * s * w[3],
		0,
	}
	local limb = if d.kind == "arm" then pose.WingR elseif d.kind == "leg" and not moving then pose.LegFR else nil
	if limb then
		if d.kind == "arm" then
			-- hand rides the ball down, waits, and meets it on the way up
			limb[1] = Util.lerp(limb[1], 0.25 + h * 0.6, w[1])
			limb[3] = Util.lerp(limb[3], 0.15, w[1])
		else
			limb[1] += math.max(0, h - 0.35) * 0.9 * w[1]
		end
	end
	local head = pose.Head
	if head and not moving then
		head[1] += (h - 0.5) * 0.06 * w[1] -- eyes follow the ball
	end
end

-- ---------------------------------------------------------------- getting bonked
-- Five silly exits. Returns the offset from where it was hit, squash, clip, and when it pops.
Animator.DeathKinds = { "Launch", "Topple", "Balloon", "Tornado", "Pancake" }

function Animator.death(kind: string, t: number, height: number): (CFrame, Vector3, string, number)
	local h = height
	if kind == "Topple" then
		local fall = keys(t, { { 0.25, 0 }, { 0.6, 1 }, { 0.72, 0.9 }, { 0.84, 1 } })
		local wobble = if t < 0.25 then sin(t * 50) * 0.12 else 0
		local side = keys(t, { { 0.25, 0 }, { 0.6, 0.35 * h } })
		local sq = keys(t, { { 0.55, 1 }, { 0.65, 0.8 }, { 0.8, 1.05 }, { 0.95, 1 } })
		return CFrame.new(0, side, 0) * CFrame.Angles(0, 0, wobble + fall * pi / 2), Vector3.new(sq, 1, 1), "Stiff", 1.35
	elseif kind == "Balloon" then
		local grow = keys(t, { { 0, 1 }, { 0.12, 0.8 }, { 0.5, 1.5 }, { 0.6, 1.4 }, { 1.2, 2.1 } })
		local rise = keys(t, { { 0.3, 0 }, { 1.25, 1.3 * h + 4 } })
		return CFrame.new(0, rise, 0) * CFrame.Angles(0, sin(t * 6) * 0.4, sin(t * 7) * 0.25), Vector3.new(grow, grow * 0.9, grow), "Stiff", 1.25
	elseif kind == "Tornado" then
		local spin = t * t * 26
		local rise = keys(t, { { 0, 0 }, { 0.3, -0.05 * h }, { 1.1, 1.6 * h + 3 } })
		local thin = keys(t, { { 0, 1 }, { 1.1, 0.45 } })
		return CFrame.new(0, rise, 0) * CFrame.Angles(0, spin, 0), Vector3.new(thin, 2 - thin, thin), "Limp", 1.15
	elseif kind == "Pancake" then
		local y = keys(t, { { 0, 1 }, { 0.08, 1.35 }, { 0.2, 0.08 }, { 0.9, 0.08 }, { 1.05, 0.35 }, { 1.12, 0.08 } })
		local x = keys(t, { { 0, 1 }, { 0.08, 0.8 }, { 0.2, 1.7 }, { 0.3, 1.5 }, { 1.2, 1.5 } })
		return CFrame.identity, Vector3.new(x, y, x), "Stiff", 1.2
	end
	-- Launch: squash, then rocket away backflipping
	local squash = keys(t, { { 0, 1 }, { 0.1, 0.45 }, { 0.2, 1.35 }, { 0.4, 1 } })
	local wide = keys(t, { { 0, 1 }, { 0.1, 1.45 }, { 0.2, 0.8 }, { 0.4, 1 } })
	local a = math.max(0, t - 0.12)
	local y = a * 34 - a * a * 26
	return CFrame.new(0, y, a * 9) * CFrame.new(0, h / 2, 0) * CFrame.Angles(a * 15, a * 3, 0) * CFrame.new(0, -h / 2, 0),
		Vector3.new(wide, squash, wide), "Limp", 1.2
end

return Animator
