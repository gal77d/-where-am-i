--!strict
-- The basketballs. Each one is fancier than the last: more parts, more glow, more things orbiting it.
-- Bones: Ball (spins), Orbit and Orbit2 (rings and moons), HandR / HandL (first person only).
local Rig = require(script.Parent.Rig)
local Config = require(script.Parent.Config)

local BallModel = {}
local v3, rgb, pi = Vector3.new, Color3.fromRGB, math.pi
local NEON, FOIL = Enum.Material.Neon, Enum.Material.Foil
local TUBE, SPHERE = Enum.PartType.Cylinder, Enum.PartType.Ball
local WHITE, BLACK, GOLD = rgb(255, 255, 255), rgb(35, 30, 36), rgb(255, 205, 50)
local RAINBOW = { rgb(255, 90, 90), rgb(255, 170, 60), rgb(255, 235, 90), rgb(100, 225, 120), rgb(90, 180, 255), rgb(190, 110, 255) }

local function sphere(rig: Rig.Rig, r: number, color: Color3, extra: any?)
	local e = extra or {}
	e.shape = SPHERE
	Rig.block(rig, "Ball", Vector3.one * r * 2, e.at or Vector3.zero, color, e)
end

-- Basketball lines: discs a hair wider than the ball, so only their rims show.
local function seams(rig: Rig.Rig, color: Color3, width: number, material: Enum.Material?)
	local function disc(offset: number, turn: CFrame)
		local d = math.sqrt(1 - offset * offset) * 2.035
		Rig.block(rig, "Ball", v3(width, d, d), turn * v3(offset, 0, 0), color, { shape = TUBE, rot = turn, material = material })
	end
	disc(0, CFrame.identity)
	disc(0, CFrame.Angles(0, 0, pi / 2))
	disc(0.55, CFrame.Angles(0, pi / 2, 0))
	disc(-0.55, CFrame.Angles(0, pi / 2, 0))
end

-- Sticks a block onto the surface, pointing outwards.
local function stud(rig: Rig.Rig, bone: string, dir: Vector3, size: Vector3, lift: number, color: Color3, material: Enum.Material?, roll: number?)
	dir = dir.Unit
	local up = if math.abs(dir.Y) > 0.95 then v3(1, 0, 0) else v3(0, 1, 0)
	local x = up:Cross(dir).Unit
	local cf = CFrame.fromMatrix(Vector3.zero, x, dir:Cross(x), dir) * CFrame.Angles(0, 0, roll or 0)
	Rig.block(rig, bone, size, dir * (1 + lift), color, { rot = cf, material = material })
end

-- Evenly spread directions over a sphere.
local function spread(i: number, n: number): Vector3
	local y = 1 - (i + 0.5) / n * 2
	local r = math.sqrt(1 - y * y)
	local a = i * 2.39996
	return v3(math.cos(a) * r, y, math.sin(a) * r)
end

local function ring(rig: Rig.Rig, bone: string, count: number, radius: number, size: Vector3, turn: CFrame, colors: { Color3 }, material: Enum.Material?)
	for i = 0, count - 1 do
		local cf = turn * CFrame.Angles(0, i / count * 2 * pi, 0)
		Rig.block(rig, bone, size, (cf * CFrame.new(0, 0, -radius)).Position, colors[i % #colors + 1], { rot = cf.Rotation, material = material })
	end
end

local Style: { [string]: (rig: Rig.Rig, ball: Config.Ball) -> () } = {}

function Style.Street(rig, ball)
	-- well-loved playground ball: scuffs and a plaster
	sphere(rig, 1, ball.body)
	seams(rig, ball.accent, 0.07)
	for i = 0, 4 do
		stud(rig, "Ball", spread(i * 2 + 1, 12), v3(0.24, 0.16, 0.03), 0, ball.body:Lerp(BLACK, 0.18), nil, i)
	end
	stud(rig, "Ball", v3(0.55, 0.45, 0.7), v3(0.5, 0.17, 0.04), 0.005, rgb(250, 210, 170), nil, 0.5)
	stud(rig, "Ball", v3(0.55, 0.45, 0.7), v3(0.16, 0.18, 0.05), 0.01, rgb(235, 180, 140), nil, 0.5)
end

function Style.Candy(rig, ball)
	-- two-tone bubblegum with stars and sprinkles
	sphere(rig, 0.995, ball.body, { at = v3(0.03, 0, 0) })
	sphere(rig, 0.995, ball.accent, { at = v3(-0.03, 0, 0) })
	seams(rig, WHITE, 0.1)
	for i = 0, 9 do
		local dir = spread(i, 10)
		stud(rig, "Ball", dir, v3(0.27, 0.27, 0.05), 0, rgb(255, 240, 110), nil, 0)
		stud(rig, "Ball", dir, v3(0.27, 0.27, 0.06), 0, rgb(255, 240, 110), nil, pi / 4)
	end
	for i = 0, 17 do
		stud(rig, "Ball", spread(i, 18) + v3(0.2, 0.1, 0), v3(0.05, 0.17, 0.05), 0, RAINBOW[i % 6 + 1], nil, i)
	end
end

function Style.Frost(rig, ball)
	-- glowing core inside clear ice, crystals bursting out
	sphere(rig, 0.72, ball.accent, { material = NEON })
	sphere(rig, 1, ball.body, { transparency = 0.45, material = Enum.Material.Glass })
	seams(rig, ball.tracer, 0.08, NEON)
	for i = 0, 11 do
		local dir = spread(i, 12)
		local long = 0.34 + (i % 3) * 0.16
		stud(rig, "Ball", dir, v3(0.2, 0.2, long), long * 0.35, if i % 2 == 0 then ball.tracer else rgb(215, 245, 255), NEON, i)
		stud(rig, "Ball", dir, v3(0.11, 0.11, long), long * 0.8, WHITE, NEON, i)
	end
	for i = 0, 5 do -- orbiting snowflakes
		local a = i * pi / 3
		for k = 0, 2 do
			Rig.block(rig, "Orbit", v3(0.05, 0.3, 0.05), v3(math.cos(a) * 1.65, (i % 2 - 0.5) * 0.4, math.sin(a) * 1.65), WHITE, { rot = CFrame.Angles(0, -a, 0) * CFrame.Angles(k * pi / 3, 0, 0), material = NEON })
		end
	end
end

function Style.Magma(rig, ball)
	-- cracked rock over lava, crowned with flames
	sphere(rig, 0.985, ball.accent, { material = NEON })
	for i = 0, 25 do
		stud(rig, "Ball", spread(i, 26), v3(0.56, 0.5, 0.1), 0, ball.body:Lerp(rgb(95, 70, 70), (i % 3) * 0.2), nil, i * 0.7)
	end
	seams(rig, rgb(255, 200, 60), 0.09, NEON)
	for i = 0, 8 do -- flames
		local a = i / 9 * 2 * pi
		local h = 0.6 + (i % 3) * 0.22
		for k, c in { rgb(255, 80, 30), rgb(255, 150, 40), rgb(255, 230, 90) } do
			local s = 1 - (k - 1) * 0.28
			Rig.block(rig, "Orbit", v3(0.3 * s, h * s, 0.14 * s), v3(math.cos(a) * (1.12 + k * 0.03), 0.45 + h * 0.4 * k * 0.7, math.sin(a) * (1.12 + k * 0.03)), c, { rot = CFrame.Angles(0, -a + pi / 2, 0) * CFrame.Angles(0.25, 0, 0), material = NEON })
		end
	end
	for i = 0, 4 do
		local a = i * 2 * pi / 5
		Rig.block(rig, "Orbit2", Vector3.one * (0.16 + (i % 2) * 0.09), v3(math.cos(a) * 1.75, math.sin(a * 2) * 0.4, math.sin(a) * 1.75), if i % 2 == 0 then ball.body else ball.accent, { rot = CFrame.Angles(a, a, 0), material = if i % 2 == 0 then nil else NEON })
	end
end

function Style.Galaxy(rig, ball)
	-- a tiny planet: nebula clouds, stars, a two-tone ring and moons
	sphere(rig, 1, ball.body)
	for i = 0, 6 do
		stud(rig, "Ball", spread(i, 7), v3(0.75 - (i % 3) * 0.15, 0.42, 0.06), -0.01, if i % 2 == 0 then rgb(150, 60, 220) else rgb(60, 90, 230), nil, i * 1.1)
		stud(rig, "Ball", spread(i, 7) + v3(0.12, 0.1, 0), v3(0.42, 0.24, 0.07), -0.005, rgb(235, 90, 210), nil, i * 1.1)
	end
	seams(rig, ball.accent, 0.07, NEON)
	for i = 0, 23 do
		stud(rig, "Ball", spread(i, 24), Vector3.one * (0.06 + (i % 3) * 0.035), 0.02, if i % 4 == 0 then rgb(255, 235, 130) else WHITE, NEON, pi / 4)
	end
	local tilt = CFrame.Angles(0.4, 0, 0.25)
	ring(rig, "Orbit", 28, 1.62, v3(0.42, 0.05, 0.28), tilt, { rgb(255, 120, 220), rgb(200, 100, 255) }, NEON)
	ring(rig, "Orbit", 28, 1.95, v3(0.48, 0.05, 0.18), tilt, { rgb(110, 210, 255), rgb(90, 140, 255) }, NEON)
	Rig.block(rig, "Orbit2", Vector3.one * 0.44, v3(2.3, 0.3, 0), rgb(255, 190, 110), { shape = SPHERE })
	Rig.block(rig, "Orbit2", Vector3.one * 0.3, v3(-2.1, -0.4, 0.8), rgb(140, 240, 220), { shape = SPHERE })
	Rig.block(rig, "Orbit2", Vector3.one * 0.18, v3(-0.4, 0.8, -2.2), WHITE, { shape = SPHERE, material = NEON })
end

function Style.Cyber(rig, ball)
	-- hologram tech: armour plates, light grid and gyroscope rings
	local cyan, pink = ball.accent, ball.tracer
	sphere(rig, 0.97, cyan, { material = NEON })
	for i = 0, 31 do
		stud(rig, "Ball", spread(i, 32), v3(0.46, 0.46, 0.1), 0.005, if i % 5 == 0 then rgb(75, 80, 110) else ball.body, Enum.Material.Metal, i)
		if i % 4 == 0 then
			stud(rig, "Ball", spread(i, 32), v3(0.2, 0.2, 0.06), 0.06, pink, NEON, pi / 4)
		end
	end
	seams(rig, cyan, 0.08, NEON)
	ring(rig, "Orbit", 20, 1.5, v3(0.38, 0.12, 0.06), CFrame.Angles(pi / 2, 0, 0), { cyan, rgb(20, 120, 180) }, NEON)
	ring(rig, "Orbit", 4, 1.62, v3(0.34, 0.34, 0.2), CFrame.Angles(pi / 2, 0, 0), { rgb(225, 230, 245) }, Enum.Material.Metal)
	ring(rig, "Orbit2", 24, 1.85, v3(0.38, 0.12, 0.06), CFrame.Angles(0.5, 0, 0.5), { pink, rgb(150, 30, 160) }, NEON)
	ring(rig, "Orbit2", 3, 1.98, v3(0.3, 0.3, 0.3), CFrame.Angles(0.5, 0, 0.5), { cyan }, NEON)
end

function Style.King(rig, ball)
	-- the Rex King: gold, jewels, crown, wings, rainbow halo and orbiting stars
	sphere(rig, 1, ball.body, { material = FOIL })
	seams(rig, WHITE, 0.09, NEON)
	for i = 0, 15 do
		local dir = spread(i, 16)
		stud(rig, "Ball", dir, v3(0.32, 0.32, 0.08), 0.01, rgb(255, 240, 160), nil, pi / 4)
		stud(rig, "Ball", dir, v3(0.21, 0.21, 0.16), 0.05, RAINBOW[i % 6 + 1], NEON, pi / 4)
	end
	-- crown (sits on the slow orbit bone so it stays upright)
	ring(rig, "Orbit", 12, 0.62, v3(0.36, 0.26, 0.12), CFrame.new(0, 0.98, 0), { GOLD, rgb(255, 230, 120) }, NEON)
	for i = 0, 5 do
		local a = i * pi / 3
		local p = v3(math.cos(a) * 0.62, 1.26, math.sin(a) * 0.62)
		Rig.block(rig, "Orbit", v3(0.16, 0.5, 0.16), p, GOLD, { material = NEON })
		Rig.block(rig, "Orbit", Vector3.one * 0.17, p + v3(0, 0.33, 0), RAINBOW[i + 1], { material = NEON, rot = CFrame.Angles(0.6, 0.6, 0) })
	end
	-- wings
	for side = -1, 1, 2 do
		for i = 0, 4 do
			local len = 1.5 - i * 0.2
			local tilt = 0.85 - i * 0.32
			Rig.block(rig, "Orbit", v3(len, 0.24, 0.1), v3(side * (1 + math.cos(tilt) * len * 0.5), 0.35 - i * 0.2 + math.sin(tilt) * len * 0.5, 0.12 + i * 0.03),
				if i % 2 == 0 then WHITE else rgb(255, 235, 170), { rot = CFrame.Angles(0, 0, side * tilt), material = if i == 0 then NEON else nil })
		end
	end
	ring(rig, "Orbit2", 30, 1.8, v3(0.32, 0.1, 0.14), CFrame.Angles(0.2, 0, 0.15), RAINBOW, NEON)
	for i = 0, 5 do
		local a = i * pi / 3
		for r = 0, 1 do
			Rig.block(rig, "Orbit2", v3(0.26, 0.26, 0.08), v3(math.cos(a) * 2.15, math.sin(a * 2) * 0.3, math.sin(a) * 2.15), rgb(255, 245, 170), { rot = CFrame.Angles(0, -a + pi / 2, 0) * CFrame.Angles(0, 0, r * pi / 4), material = NEON })
		end
	end
end

-- Radius is 1; scale it with Rig.scaled.
function BallModel.build(ball: Config.Ball, skin: Color3?): Rig.Rig
	local rig = Rig.new()
	Rig.bone(rig, "Ball", nil, Vector3.zero)
	Rig.bone(rig, "Orbit", nil, Vector3.zero)
	Rig.bone(rig, "Orbit2", nil, Vector3.zero)
	Style[ball.id](rig, ball)

	if skin then
		local band = ball.accent
		for name, side in { HandR = 1, HandL = -1 } :: { [string]: any } do
			-- square Roblox hands gripping the ball from the side, forearm heading back to the camera
			Rig.bone(rig, name, nil, v3(side * 0.95, -0.35, 0.3))
			local tilt = CFrame.Angles(0.45, side * 0.35, 0)
			local function box(size: Vector3, pos: Vector3, color: Color3, material: Enum.Material?)
				local p = v3(side * 1.12, -0.55, 0.55) + tilt * v3(side * pos.X, pos.Y, pos.Z)
				Rig.block(rig, name, size, p, color, { rot = tilt, material = material, name = "Arm" })
			end
			box(v3(0.42, 0.78, 0.8), v3(0, 0, 0), skin)
			for i = 0, 3 do
				box(v3(0.2, 0.17, 0.62), v3(-0.04, 0.33 - i * 0.2, -0.62), skin:Lerp(WHITE, 0.06))
			end
			box(v3(0.18, 0.45, 0.24), v3(-0.14, 0.5, -0.05), skin:Lerp(WHITE, 0.06))
			box(v3(0.74, 0.86, 0.42), v3(0.04, -0.02, 0.62), WHITE)
			box(v3(0.78, 0.3, 0.44), v3(0.04, -0.02, 0.62), band)
			box(v3(0.66, 0.78, 3), v3(0.04, -0.02, 2.2), skin:Lerp(BLACK, 0.04))
		end
	end
	rig.height = 2
	return rig
end

-- Spin the ball and let its rings orbit.
function BallModel.pose(pose: Rig.Pose, t: number, spin: number)
	pose.Ball = { -spin, 0, 0, 0, 0, 0 }
	pose.Orbit = { math.sin(t * 1.3) * 0.12, t * 1.5, 0, 0, 0, 0 }
	pose.Orbit2 = { 0, -t * 2.2, math.sin(t * 0.9) * 0.2, 0, 0, 0 }
end

return BallModel
