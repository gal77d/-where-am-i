--!strict
-- Builds the whole blocky canyon, the plaza and the pens from code. Returns circles that dinos must walk around.
-- "Solid" blocks throws on the server; "Decor" is the pretty stuff.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local MapBuilder = {}
export type Plot = { index: number, center: Vector3, fence: { BasePart }, title: TextLabel, income: TextLabel, face: ImageLabel }
MapBuilder.plots = {} :: { Plot }
MapBuilder.board = nil :: TextLabel?
export type Obstacle = { pos: Vector3, radius: number }

local rgb = Color3.fromRGB
local v3 = Vector3.new
local PI = math.pi
local WOOD, DARKWOOD, PALEWOOD = rgb(176, 120, 72), rgb(120, 78, 48), rgb(214, 164, 108)
local GRASS = rgb(112, 200, 84)
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local CREAM, RED, GOLD = rgb(245, 235, 215), rgb(215, 70, 62), rgb(255, 205, 60)
local NEON = Enum.Material.Neon
local RAINBOW = { rgb(255, 90, 90), rgb(255, 170, 60), rgb(255, 235, 90), rgb(100, 225, 120), rgb(90, 180, 255), rgb(190, 110, 255) }
local WEDGE, TUBE = Enum.PartType.Wedge, Enum.PartType.Cylinder
local UPRIGHT = CFrame.Angles(0, 0, PI / 2) -- stands a cylinder up

local solid: Folder
local decor: Folder
local obstacles: { Obstacle } = {}

local function part(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	if shape then
		p.Shape = shape
	end
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Decoration that feet and balls pass through.
local function ghost(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?): Part
	local p = part(decor, size, cf, color, material, shape)
	p.CanCollide = false
	p.CanQuery = false
	p.CastShadow = false
	return p
end

-- Box with stepped edges and a lighter top, same trick as the dinos.
local function soft(parent: Instance, size: Vector3, cf: CFrame, color: Color3, bevel: number): { Part }
	local b = bevel * 2
	return {
		part(parent, size - v3(0, b, b), cf, color),
		part(parent, size - v3(b, 0, b), cf, color:Lerp(WHITE, 0.13)),
		part(parent, size - v3(b, b, 0), cf, color),
	}
end

local function sway(p: BasePart, amount: number)
	p:SetAttribute("Sway", amount)
	CollectionService:AddTag(p, "Sway")
end

local function swayAll(parts: { Part }, amount: number)
	for _, p in parts do
		sway(p, amount)
	end
end

local function free(pos: Vector3, radius: number): boolean
	for _, o in obstacles do
		if ((o.pos - pos) * v3(1, 0, 1)).Magnitude < o.radius + radius then
			return false
		end
	end
	return true
end

-- ------------------------------------------------------------------ nature
local function trunk(yaw: CFrame, s: number, height: number, color: Color3)
	part(solid, v3(2.1, height, 2.1) * s, yaw * CFrame.new(0, height / 2 * s, 0), color)
	part(solid, v3(2.7, height * 0.3, 2.7) * s, yaw * CFrame.new(0, height * 0.15 * s, 0), color:Lerp(BLACK, 0.08))
	for i = 0, 3 do -- roots
		part(decor, v3(0.9, 0.9, 1.8) * s, yaw * CFrame.Angles(0, i * PI / 2 + 0.4, 0) * CFrame.new(0, 0.3 * s, 1.7 * s) * CFrame.Angles(0.3, 0, 0), color:Lerp(BLACK, 0.12))
	end
end

local function pine(rng: Random, yaw: CFrame, s: number)
	trunk(yaw, s, 6, DARKWOOD)
	local green = rgb(46, 132 + rng:NextInteger(0, 28), 78)
	local snowy = rng:NextNumber() < 0.3
	for i = 0, 4 do
		local w = (11.5 - i * 2.2) * s
		local tint = green:Lerp(rgb(190, 255, 150), i * 0.07)
		local cf = yaw * CFrame.new(0, (5.6 + i * 2.35) * s, 0) * CFrame.Angles(0, i * 0.4, 0)
		sway(part(decor, v3(w, 1.5 * s, w), cf, tint:Lerp(BLACK, 0.1)), 0.018 + i * 0.01)
		sway(part(decor, v3(w * 0.8, 1.5 * s, w * 0.8), cf * CFrame.new(0, 1.2 * s, 0), if snowy then rgb(245, 250, 255) else tint), 0.018 + i * 0.01)
	end
	sway(part(decor, v3(1.4, 2.6, 1.4) * s, yaw * CFrame.new(0, 18 * s, 0), if snowy then WHITE else green:Lerp(WHITE, 0.25)), 0.07)
end

local function leafy(rng: Random, yaw: CFrame, s: number)
	trunk(yaw, s, 9, rgb(132, 88, 56))
	part(solid, v3(0.9, 4, 0.9) * s, yaw * CFrame.new(1.9 * s, 7.2 * s, 0.4 * s) * CFrame.Angles(0, 0, -0.8), rgb(132, 88, 56))
	local palette = { rgb(85, 185, 70), rgb(105, 200, 75), rgb(255, 165, 200), rgb(250, 175, 70) }
	local kind = if rng:NextNumber() < 0.72 then rng:NextInteger(1, 2) else rng:NextInteger(3, 4)
	local c = palette[kind]
	swayAll(soft(decor, v3(9.4, 6, 9.4) * s, yaw * CFrame.new(0, 10.8 * s, 0), c, 0.8 * s), 0.024)
	sway(part(decor, v3(6.4, 4.4, 6.4) * s, yaw * CFrame.new(0.6 * s, 14.8 * s, 0) * CFrame.Angles(0, 0.5, 0), c:Lerp(WHITE, 0.15)), 0.04)
	sway(part(decor, v3(3.6, 2.2, 3.6) * s, yaw * CFrame.new(-0.4 * s, 17.4 * s, 0.4 * s) * CFrame.Angles(0, 0.9, 0), c:Lerp(WHITE, 0.25)), 0.055)
	sway(part(decor, v3(4.6, 3.8, 4.6) * s, yaw * CFrame.new(4.6 * s, 9.4 * s, 2 * s) * CFrame.Angles(0, 0.3, 0), c:Lerp(BLACK, 0.08)), 0.034)
	sway(part(decor, v3(4, 3.2, 4) * s, yaw * CFrame.new(-4 * s, 9 * s, -2.6 * s) * CFrame.Angles(0, 0.7, 0), c:Lerp(BLACK, 0.05)), 0.034)
	if kind <= 2 and rng:NextNumber() < 0.45 then -- apples
		for i = 0, 5 do
			local a = i * 1.05
			sway(ghost(v3(0.9, 0.9, 0.9) * s, yaw * CFrame.new(math.cos(a) * 4.8 * s, (9.4 + (i % 3) * 1.3) * s, math.sin(a) * 4.8 * s), rgb(235, 60, 60)), 0.03)
		end
	elseif kind >= 3 then -- fallen petals
		for i = 0, 5 do
			ghost(v3(0.6, 0.06, 0.5) * s, yaw * CFrame.new(math.cos(i * 2.1) * (3 + i) * s, 0.06, math.sin(i * 2.1) * (3 + i) * s) * CFrame.Angles(0, i, 0), c:Lerp(WHITE, 0.2))
		end
	end
end

local function rock(rng: Random, pos: Vector3, s: number)
	local cf = CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, 6), 0)
	local grey = rgb(150, 155, 170)
	soft(solid, v3(s * 1.4, s, s * 1.1), cf * CFrame.new(0, s * 0.42, 0), grey, s * 0.13)
	part(solid, v3(s * 0.75, s * 0.7, s * 0.75), cf * CFrame.new(s * 0.72, s * 0.28, s * 0.42) * CFrame.Angles(0, 0.6, 0), rgb(130, 135, 152))
	part(solid, v3(s * 0.5, s * 0.4, s * 0.5), cf * CFrame.new(-s * 0.75, s * 0.16, s * 0.35) * CFrame.Angles(0, 0.3, 0), rgb(166, 170, 184))
	part(decor, v3(s * 0.8, s * 0.12, s * 0.6), cf * CFrame.new(-s * 0.1, s * 0.94, 0), rgb(98, 178, 76)) -- moss
	part(decor, v3(s * 0.3, s * 0.45, s * 0.12), cf * CFrame.new(-s * 0.2, s * 0.72, s * 0.52), rgb(98, 178, 76))
end

local function mushroom(pos: Vector3, s: number, cap: Color3)
	part(solid, v3(1.5, 5, 1.5) * s, CFrame.new(pos + v3(0, 2.5 * s, 0)), rgb(250, 240, 220))
	part(decor, v3(2.1, 1.2, 2.1) * s, CFrame.new(pos + v3(0, 0.6 * s, 0)), rgb(238, 226, 202))
	sway(part(decor, v3(2.6, 0.4, 2.6) * s, CFrame.new(pos + v3(0, 3.7 * s, 0)), WHITE), 0.02)
	sway(part(decor, v3(5.6, 0.5, 5.6) * s, CFrame.new(pos + v3(0, 4.7 * s, 0)), rgb(245, 215, 190)), 0.04)
	swayAll(soft(decor, v3(7, 1.8, 7) * s, CFrame.new(pos + v3(0, 5.7 * s, 0)), cap, 0.5 * s), 0.04)
	sway(part(decor, v3(4.8, 1.2, 4.8) * s, CFrame.new(pos + v3(0, 7.1 * s, 0)), cap:Lerp(WHITE, 0.06)), 0.04)
	sway(part(decor, v3(2.6, 0.8, 2.6) * s, CFrame.new(pos + v3(0, 8 * s, 0)), cap:Lerp(WHITE, 0.14)), 0.04)
	for d = 0, 3 do
		local a = d * PI / 2
		sway(ghost(v3(1.2, 0.2, 1.2) * s, CFrame.new(pos + v3(math.cos(a) * 1.7, 7.75, math.sin(a) * 1.7) * s), WHITE), 0.04)
		sway(ghost(v3(1.4, 1, 0.2) * s, CFrame.new(pos + v3(0, 5.75 * s, 0)) * CFrame.Angles(0, a, 0) * CFrame.new((d % 2 - 0.5) * 2 * s, 0, 3.5 * s), WHITE), 0.04)
	end
end

-- ------------------------------------------------------------------ props
local function lantern(pos: Vector3)
	part(decor, v3(0.2, 1.4, 0.2), CFrame.new(pos + v3(0, 1.3, 0)), DARKWOOD)
	part(decor, v3(1.3, 0.3, 1.3), CFrame.new(pos + v3(0, 0.75, 0)), rgb(60, 58, 70))
	part(decor, v3(0.9, 1.2, 0.9), CFrame.new(pos), rgb(255, 215, 120), NEON)
	part(decor, v3(1.2, 0.2, 1.2), CFrame.new(pos - v3(0, 0.7, 0)), rgb(60, 58, 70))
end

local BALL = rgb(240, 125, 45)
local function spareBall(cf: CFrame, r: number, color: Color3)
	part(decor, Vector3.one * r * 2, cf, color, nil, Enum.PartType.Ball)
	for _, turn in { CFrame.identity, UPRIGHT } do
		part(decor, v3(0.09, r * 2.04, r * 2.04), cf * turn, rgb(60, 36, 30), nil, TUBE)
	end
end

-- ------------------------------------------------------------------ dino land
-- A giant basketball hoop facing the lookout.
local function buildHoop(pos: Vector3, s: number, color: Color3)
	local base = CFrame.new(pos)
	soft(solid, v3(5, 1.4, 5) * s, base * CFrame.new(0, 0.7 * s, -4 * s), rgb(110, 112, 130), 0.3 * s)
	part(solid, v3(16, 1.1, 1.1) * s, base * CFrame.new(0, 8 * s, -4 * s) * UPRIGHT, rgb(80, 84, 105), nil, TUBE)
	for i = 0, 3 do
		part(decor, v3(1, 1.3, 1.3) * s, base * CFrame.new(0, (4 + i * 2) * s, -4 * s) * UPRIGHT, if i % 2 == 0 then color else WHITE, nil, TUBE)
	end
	part(solid, v3(0.8, 0.8, 4.4) * s, base * CFrame.new(0, 14.5 * s, -2 * s), rgb(80, 84, 105))
	-- backboard
	soft(solid, v3(11, 7.4, 0.7) * s, base * CFrame.new(0, 15.6 * s, 0), WHITE, 0.15 * s)
	for _, b in { { 0, 3.45, 11.2, 0.5 }, { 0, -3.45, 11.2, 0.5 }, { 5.35, 0, 0.5, 7.4 }, { -5.35, 0, 0.5, 7.4 }, { 0, 0.9, 4.2, 0.35 }, { 0, -1.9, 4.2, 0.35 }, { 1.95, -0.5, 0.35, 3 }, { -1.95, -0.5, 0.35, 3 } } do
		part(decor, v3(b[3], b[4], 0.9) * s, base * CFrame.new(b[1] * s, (15.6 + b[2]) * s, 0), color)
	end
	-- rim and net
	local rim = base * CFrame.new(0, 13.4 * s, 3 * s)
	part(decor, v3(1.4, 0.5, 1.4) * s, rim * CFrame.new(0, 0, -2.4 * s), rgb(255, 95, 40))
	for i = 0, 15 do
		local a = i / 16 * 2 * PI
		local at = rim * CFrame.Angles(0, a, 0)
		part(decor, v3(0.95, 0.42, 0.42) * s, at * CFrame.new(0, 0, -2.2 * s), rgb(255, 95, 40))
		if i % 2 == 0 then
			for k = -1, 1, 2 do
				sway(ghost(v3(0.16, 3.1, 0.16) * s, at * CFrame.new(0, -1.6 * s, -1.85 * s) * CFrame.Angles(-0.22, 0, k * 0.36), WHITE), 0.05)
			end
		end
	end
	table.insert(obstacles, { pos = pos + v3(0, 0, -4 * s), radius = 5 * s })
end

local function buildVolcano(rng: Random, base: Vector3)
	local rockA, rockB = rgb(104, 82, 88), rgb(86, 68, 78)
	local layers, high = 9, 13
	local function width(i: number): number
		return math.min(190 - i * 17, 150)
	end
	for i = 0, layers - 1 do
		local w = width(i)
		for k = 0, 1 do
			soft(solid, v3(w, high + 0.5, w), CFrame.new(base + v3(0, i * high + high / 2, 0)) * CFrame.Angles(0, k * PI / 4 + i * 0.09, 0), if i % 2 == 0 then rockA else rockB, 1.6)
		end
	end
	-- lava pool and rivers running down the front
	local top = layers * high
	part(decor, v3(1.4, 50, 50), CFrame.new(base + v3(0, top + 0.4, 0)) * UPRIGHT, rgb(255, 190, 60), NEON, TUBE)
	for i = 0, 9 do
		local a = i / 10 * 2 * PI
		soft(solid, v3(16, rng:NextNumber(8, 13), 9), CFrame.new(base + v3(math.cos(a) * 26, top + 2, math.sin(a) * 26)) * CFrame.Angles(0, -a + PI / 2, 0), rockB, 1.2)
	end
	for _, r in { { -16, 7, 9 }, { 6, 9, 13 }, { 27, 5, 7 } } do
		for i = layers - 1, layers - r[2], -1 do
			local z = width(i) / 2 * 1.12
			local x = r[1] + math.sin(i * 1.3 + r[1]) * 5
			part(decor, v3(r[3], high + 1.5, 24), CFrame.new(base + v3(x, i * high + high / 2 + 1.6, z - 10)), if i % 2 == 0 then rgb(255, 120, 40) else rgb(255, 150, 50), NEON)
			ghost(v3(r[3] * 0.45, high + 1.6, 24.6), CFrame.new(base + v3(x, i * high + high / 2 + 1.6, z - 10)), rgb(255, 215, 90), NEON)
		end
	end
	-- cartoon smoke
	for i = 0, 6 do
		local s = 15 + i * 6
		local p = ghost(v3(s * 1.5, s, s * 1.3), CFrame.new(base + v3(math.sin(i * 1.4) * 9 + i * 7, top + 14 + i * 17, 0)) * CFrame.Angles(0, i, 0.1), rgb(120, 112, 128):Lerp(WHITE, i * 0.09))
		p.Transparency = 0.1 + i * 0.07
		sway(p, 0.06)
	end
end

local function palm(rng: Random, yaw: CFrame, s: number)
	local cf = yaw
	local lean = rng:NextNumber(0.05, 0.12)
	for i = 0, 6 do
		cf *= CFrame.Angles(lean, 0, 0)
		part(solid, v3(1.9 - i * 0.13, 2.3, 1.9 - i * 0.13) * s, cf * CFrame.new(0, 1.05 * s, 0), if i % 2 == 0 then rgb(186, 134, 84) else rgb(164, 114, 70))
		cf *= CFrame.new(0, 2 * s, 0)
	end
	for i = 0, 7 do
		local leaf = cf * CFrame.Angles(0, i * PI / 4, 0) * CFrame.Angles(if i % 2 == 0 then 0.3 else 0.05, 0, 0)
		for k = 0, 2 do
			local p = part(decor, v3(2.3 - k * 0.55, 0.32, 3.1) * s, leaf * CFrame.new(0, 0, -1.7 * s), rgb(70, 178, 78):Lerp(rgb(150, 220, 90), k * 0.3 + (i % 2) * 0.12))
			sway(p, 0.07)
			leaf *= CFrame.new(0, 0, -2.9 * s) * CFrame.Angles(-0.42, 0, 0)
		end
	end
	for i = 0, 2 do
		part(decor, Vector3.one * 1.2 * s, cf * CFrame.Angles(0, i * 2.1, 0) * CFrame.new(0, -0.7 * s, -0.95 * s), rgb(124, 80, 48), nil, Enum.PartType.Ball)
	end
end

local function nest(pos: Vector3, s: number, spots: Color3)
	for i = 0, 13 do
		local a = i / 14 * 2 * PI
		part(decor, v3(2.6, 0.8, 0.8) * s, CFrame.new(pos + v3(math.cos(a) * 3.1, 0.5 + (i % 2) * 0.45, math.sin(a) * 3.1) * s) * CFrame.Angles(0, -a + PI / 2, (i % 3 - 1) * 0.2), if i % 2 == 0 then WOOD else DARKWOOD)
	end
	for i = 0, 2 do
		local cf = CFrame.new(pos + v3(math.cos(i * 2.1) * 1.2, 1.5, math.sin(i * 2.1) * 1.2) * s) * CFrame.Angles(0.15, i, 0.1 * (i - 1))
		part(decor, v3(1.7, 1.8, 1.7) * s, cf, CREAM)
		part(decor, v3(1.3, 2.5, 1.3) * s, cf, rgb(255, 250, 238))
		for k = 0, 3 do
			part(decor, v3(0.5, 0.5, 0.12) * s, cf * CFrame.Angles(0, k * PI / 2, 0) * CFrame.new((k % 2 - 0.5) * 0.6 * s, (k - 1.5) * 0.35 * s, -0.83 * s), spots)
		end
	end
	table.insert(obstacles, { pos = pos, radius = 5 * s })
end

local function fern(cf: CFrame, s: number)
	for i = 0, 5 do
		local leaf = cf * CFrame.Angles(0, i * PI / 3, 0) * CFrame.Angles(0.9, 0, 0)
		for k = 0, 1 do
			sway(ghost(v3(0.8 - k * 0.3, 0.14, 1.7) * s, leaf * CFrame.new(0, 0, -0.85 * s), rgb(58, 158, 72):Lerp(rgb(130, 215, 90), k * 0.6)), 0.1)
			leaf *= CFrame.new(0, 0, -1.6 * s) * CFrame.Angles(-0.7, 0, 0)
		end
	end
end

-- ------------------------------------------------------------------ farm
local function buildWindmill(pos: Vector3)
	local at = CFrame.new(pos)
	part(solid, v3(24, 3, 24), at * CFrame.new(0, 1.5, 0), rgb(150, 155, 170))
	for i = 0, 5 do -- eight-sided tapering tower
		local w = 18 - i * 1.6
		local c = if i % 2 == 0 then CREAM else rgb(232, 218, 194)
		part(solid, v3(w, 6.4, w), at * CFrame.new(0, 6 + i * 6.3, 0), c)
		part(solid, v3(w, 6.2, w), at * CFrame.new(0, 6 + i * 6.3, 0) * CFrame.Angles(0, PI / 4, 0), c:Lerp(BLACK, 0.04))
	end
	for i = 0, 1 do -- timber rings
		local w = 17.4 - i * 5
		for r = 0, 1 do
			part(decor, v3(w, 1, w), at * CFrame.new(0, 15.6 + i * 18.8 + r * 0.05, 0) * CFrame.Angles(0, r * PI / 4, 0), DARKWOOD)
		end
	end
	for i = 0, 4 do -- cap
		local w = 13.5 - i * 2.5
		for r = 0, 1 do
			part(solid, v3(w, 1.9, w), at * CFrame.new(0, 41.4 + i * 1.8 + r * 0.05, 0) * CFrame.Angles(0, r * PI / 4, 0), if i % 2 == 0 then RED else rgb(235, 100, 85))
		end
	end
	part(solid, v3(1.2, 3, 1.2), at * CFrame.new(0, 51.4, 0), GOLD)
	-- door, step and windows
	part(solid, v3(6.4, 9.4, 1), at * CFrame.new(0, 7.5, 9.1), DARKWOOD)
	part(decor, v3(4.8, 8, 1), at * CFrame.new(0, 7, 9.35), WOOD)
	part(decor, v3(0.6, 0.6, 0.5), at * CFrame.new(1.6, 7, 10), GOLD)
	part(solid, v3(8, 1.6, 4), at * CFrame.new(0, 3.2, 12), rgb(166, 170, 184))
	for i = 0, 1 do
		local wz = 7.8 - i * 1.6
		part(decor, v3(3.8, 4.4, 0.8), at * CFrame.new(0, 20 + i * 8, wz), DARKWOOD)
		part(decor, v3(2.8, 3.4, 0.8), at * CFrame.new(0, 20 + i * 8, wz + 0.2), rgb(255, 225, 140), NEON)
		part(decor, v3(0.4, 3.4, 0.9), at * CFrame.new(0, 20 + i * 8, wz + 0.3), DARKWOOD)
	end
	-- sails: spar plus lattice
	local hub = at * CFrame.new(0, 37, 8.5)
	part(decor, v3(3, 3, 5), hub * CFrame.new(0, 0, -1), DARKWOOD)
	local function blade(size: Vector3, rel: CFrame, color: Color3)
		local b = ghost(size, hub * rel, color)
		b.CastShadow = true
		b:SetAttribute("Hub", hub)
		CollectionService:AddTag(b, "Windmill")
	end
	blade(v3(2, 2, 1.4), CFrame.new(0, 0, 2) * CFrame.Angles(0, 0, PI / 4), GOLD)
	for i = 0, 3 do
		local spin = CFrame.Angles(0, 0, i * PI / 2)
		blade(v3(0.9, 22, 0.7), spin * CFrame.new(0, 11, 1.4), DARKWOOD)
		blade(v3(4.2, 16, 0.25), spin * CFrame.new(2.3, 13, 1.3), rgb(252, 250, 244))
		blade(v3(0.4, 16.4, 0.45), spin * CFrame.new(4.5, 13, 1.35), WOOD)
		for k = 0, 4 do
			blade(v3(4.4, 0.4, 0.45), spin * CFrame.new(2.3, 5.2 + k * 3.9, 1.4), WOOD)
		end
		blade(v3(4.2, 3.4, 0.3), spin * CFrame.new(2.3, 19, 1.33), RED)
	end
	table.insert(obstacles, { pos = pos, radius = 18 })
end

local function hayBale(cf: CFrame)
	part(solid, v3(5, 5.6, 5.6), cf, rgb(240, 200, 85), nil, TUBE)
	for i = -1, 1, 2 do
		part(decor, v3(0.4, 5.75, 5.75), cf * CFrame.new(i * 1.3, 0, 0), rgb(200, 120, 60), nil, TUBE)
		part(decor, v3(0.2, 3.4, 3.4), cf * CFrame.new(i * 2.5, 0, 0), rgb(222, 178, 66), nil, TUBE)
	end
end

local function buildBarn(pos: Vector3)
	local at = CFrame.new(pos)
	local red, dark, roof = rgb(205, 60, 55), rgb(178, 48, 46), rgb(95, 78, 88)
	part(solid, v3(35, 2, 27), at * CFrame.new(0, 1, 0), rgb(150, 155, 170))
	part(solid, v3(34, 18, 26), at * CFrame.new(0, 9.5, 0), red)
	for i = -5, 5 do -- vertical boards
		part(decor, v3(0.5, 16.4, 0.3), at * CFrame.new(i * 3.1, 10.2, 13), dark)
		part(decor, v3(0.3, 16.4, 0.5), at * CFrame.new(17, 10.2, i * 2.3), dark)
	end
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			part(decor, v3(1.4, 18, 1.4), at * CFrame.new(sx * 16.8, 9.6, sz * 12.8), CREAM)
		end
		-- gable: two wedges meeting in the middle, then sloped roof slabs with tiles
		part(solid, v3(26, 11, 17), at * CFrame.new(sx * 8.5, 24, 0) * CFrame.Angles(0, -sx * PI / 2, 0), red, nil, WEDGE)
		local slope = math.atan(11 / 17)
		local slab = at * CFrame.new(sx * 9.4, 24.5, 0) * CFrame.Angles(0, 0, -sx * slope)
		part(solid, v3(23.4, 1.6, 31), slab, roof)
		for k = -3, 3 do
			part(decor, v3(1.1, 0.5, 31.6), slab * CFrame.new(k * 3.2, 0.9, 0), roof:Lerp(WHITE, 0.14))
		end
		part(decor, v3(23.4, 1.9, 1), slab * CFrame.new(0, 0, 15.4), CREAM)
	end
	part(solid, v3(2.6, 1.8, 32), at * CFrame.new(0, 30.7, 0), roof:Lerp(WHITE, 0.2))
	-- big doors with X braces
	part(solid, v3(14.4, 14.4, 0.8), at * CFrame.new(0, 8, 13.3), CREAM)
	for side = -1, 1, 2 do
		local door = at * CFrame.new(side * 3.3, 7.6, 13.7)
		part(decor, v3(6.2, 12.8, 0.6), door, red)
		for r = -1, 1, 2 do
			part(decor, v3(0.9, 13.4, 0.3), door * CFrame.new(0, 0, 0.35) * CFrame.Angles(0, 0, r * 0.42), CREAM)
			part(decor, v3(6.2, 0.9, 0.35), door * CFrame.new(0, r * 6, 0.35), CREAM)
		end
	end
	-- hay loft
	part(decor, v3(6.6, 6.6, 0.8), at * CFrame.new(0, 22.4, 13.1), CREAM)
	part(decor, v3(5.2, 5.2, 0.8), at * CFrame.new(0, 22.4, 13.3), rgb(70, 45, 40))
	part(decor, v3(4.8, 2.2, 1.4), at * CFrame.new(0, 20.9, 13.4), rgb(240, 200, 85))
	-- weather vane chicken
	part(decor, v3(0.5, 4, 0.5), at * CFrame.new(0, 33, 8), rgb(60, 58, 70))
	part(decor, v3(0.5, 1.8, 2.4), at * CFrame.new(0, 35.6, 8), GOLD)
	part(decor, v3(0.5, 1.5, 1), at * CFrame.new(0, 36.9, 9), GOLD)
	part(decor, v3(0.5, 0.5, 0.6), at * CFrame.new(0, 37.9, 9), RED)
	-- silo
	local silo = at * CFrame.new(-25, 0, -3)
	part(solid, v3(30, 13, 13), silo * CFrame.new(0, 15, 0) * UPRIGHT, rgb(205, 212, 224), nil, TUBE)
	for i = 0, 4 do
		part(decor, v3(0.7, 13.4, 13.4), silo * CFrame.new(0, 3 + i * 6, 0) * UPRIGHT, rgb(165, 172, 188), nil, TUBE)
	end
	for i = 0, 2 do
		part(solid, v3(2, 12.4 - i * 3.6, 12.4 - i * 3.6), silo * CFrame.new(0, 31 + i * 1.9, 0) * UPRIGHT, if i % 2 == 0 then RED else rgb(235, 100, 85), nil, TUBE)
	end
	-- hay
	hayBale(at * CFrame.new(25, 2.8, 5))
	hayBale(at * CFrame.new(25, 2.8, -1.5))
	hayBale(at * CFrame.new(25, 7.5, 1.8))
	hayBale(at * CFrame.new(23, 2.8, 14) * CFrame.Angles(0, 0.9, 0))
	-- scarecrow
	local sc = at * CFrame.new(14, 0, 25)
	part(decor, v3(0.7, 8, 0.7), sc * CFrame.new(0, 4, 0), DARKWOOD)
	part(decor, v3(7, 0.6, 0.6), sc * CFrame.new(0, 5.8, 0), DARKWOOD)
	soft(decor, v3(2.6, 3, 1.6), sc * CFrame.new(0, 5.2, 0), rgb(80, 130, 215), 0.15)
	soft(decor, v3(2, 2, 2), sc * CFrame.new(0, 7.8, 0), rgb(240, 210, 140), 0.18)
	for side = -1, 1, 2 do
		part(decor, v3(0.4, 0.55, 0.1), sc * CFrame.new(side * 0.42, 7.95, 1.02), rgb(40, 36, 44))
		part(decor, v3(1.6, 1.1, 1.1), sc * CFrame.new(side * 2, 5.8, 0), rgb(80, 130, 215))
		part(decor, v3(0.9, 0.7, 0.7), sc * CFrame.new(side * 3.2, 5.8, 0), rgb(240, 200, 85))
	end
	part(decor, v3(3.4, 0.4, 3.4), sc * CFrame.new(0, 8.9, 0), rgb(150, 100, 55))
	part(decor, v3(1.8, 1.4, 1.8), sc * CFrame.new(0, 9.7, 0), rgb(150, 100, 55))
	table.insert(obstacles, { pos = pos, radius = 36 })
end

-- ------------------------------------------------------------------ signs
-- Words on the front (-Z side) of a part.
local function write(on: BasePart, str: string, color: Color3, pos: UDim2, size: UDim2): TextLabel
	local gui = on:FindFirstChildOfClass("SurfaceGui")
	if not gui then
		gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Front
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 30
		gui.LightInfluence = 0
		gui.Parent = on
	end
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.Text = str
	label.TextScaled = true
	label.TextColor3 = color
	label.TextStrokeTransparency = 0
	label.TextStrokeColor3 = rgb(38, 34, 52)
	label.Position = pos
	label.Size = size
	label.Parent = gui
	return label
end

-- A framed wooden board on two posts. cf = centre of the board, front looks along -Z.
local function board(cf: CFrame, w: number, h: number, color: Color3, frame: Color3): Part
	local face = part(decor, v3(w, h, 0.6), cf, color)
	for _, b in { { 0, h / 2, w + 1.6, 1 }, { 0, -h / 2, w + 1.6, 1 }, { w / 2, 0, 1, h }, { -w / 2, 0, 1, h } } do
		part(decor, v3(b[3], b[4], 1.2), cf * CFrame.new(b[1], b[2], 0), frame)
	end
	return face
end

-- ------------------------------------------------------------------ canyon
local function cactus(cf: CFrame, s: number)
	local green = rgb(76, 170, 88)
	soft(solid, v3(2, 8, 2) * s, cf * CFrame.new(0, 4 * s, 0), green, 0.3 * s)
	for side = -1, 1, 2 do
		local y = 4 + side * 0.7
		part(solid, v3(2, 1.3, 1.3) * s, cf * CFrame.new(side * 1.8 * s, y * s, 0), green)
		soft(solid, v3(1.3, 3, 1.3) * s, cf * CFrame.new(side * 2.5 * s, (y + 1.4) * s, 0), green, 0.2 * s)
	end
	for k = 0, 2 do
		ghost(v3(1.2 - k * 0.3, 0.35, 1.2 - k * 0.3) * s, cf * CFrame.new(0, (8.1 + k * 0.3) * s, 0) * CFrame.Angles(0, k * 0.5, 0), if k == 0 then rgb(255, 110, 170) else rgb(255, 170, 205))
	end
	for i = 0, 5 do
		ghost(v3(0.16, 0.5, 0.16) * s, cf * CFrame.Angles(0, i * PI / 3, 0) * CFrame.new(0, (2 + i) * s, -1.05 * s) * CFrame.Angles(1.2, 0, 0), CREAM)
	end
end

local function ribs(cf: CFrame, s: number)
	local bone = rgb(250, 240, 215)
	part(solid, v3(1.2, 1.2, 15) * s, cf * CFrame.new(0, 0.7 * s, 0), bone)
	for i = 0, 5 do
		local r = (1 - math.abs(i - 2.5) * 0.12) * s
		for side = -1, 1, 2 do
			local at = cf * CFrame.new(side * 0.6 * s, 0.8 * s, (-6 + i * 2.4) * s)
			part(decor, v3(0.7, 5 * r / s, 0.8) * s, at * CFrame.new(side * 2.4 * r, 2.2 * r, 0) * CFrame.Angles(0, 0, -side * 0.75), bone)
			part(decor, v3(0.6, 3.6 * r / s, 0.7) * s, at * CFrame.new(side * 3.5 * r, 5.2 * r, 0) * CFrame.Angles(0, 0, side * 0.35), bone:Lerp(WHITE, 0.4))
		end
	end
	-- skull
	local skull = cf * CFrame.new(0, 1.6 * s, -9.4 * s)
	soft(solid, v3(3.4, 2.8, 3) * s, skull, bone, 0.35 * s)
	part(decor, v3(2.4, 1.4, 2.4) * s, skull * CFrame.new(0, -0.5 * s, -2.4 * s), bone:Lerp(WHITE, 0.4))
	for side = -1, 1, 2 do
		part(decor, v3(0.9, 0.9, 0.2) * s, skull * CFrame.new(side * 0.8 * s, 0.4 * s, -1.5 * s), rgb(70, 48, 52))
	end
end

-- A cluster of glowing (or icy) crystals.
local function crystals(rng: Random, cf: CFrame, s: number, colors: { Color3 }, neon: boolean)
	for i = 0, 5 do
		local tall = rng:NextNumber(3, 8) * s * (if i == 0 then 1.4 else 0.8)
		local lean = CFrame.Angles(0, i * 1.05, 0) * CFrame.Angles(if i == 0 then 0.05 else 0.45, 0, 0)
		local c = colors[i % #colors + 1]
		part(solid, v3(1.5 * s, tall, 1.5 * s), cf * lean * CFrame.new(0, tall * 0.42, 0) * CFrame.Angles(0, 0.8, 0), c, if neon then NEON else nil)
		part(decor, v3(0.95 * s, tall * 0.34, 0.95 * s), cf * lean * CFrame.new(0, tall * 0.98, 0) * CFrame.Angles(0, 0.8, 0), c:Lerp(WHITE, 0.45), if neon then NEON else nil)
	end
end

local function flower(cf: CFrame, petal: Color3)
	ghost(v3(0.25, 1.6, 0.25), cf * CFrame.new(0, 0.8, 0), rgb(75, 165, 65))
	local top = cf * CFrame.new(0, 1.65, 0) * CFrame.Angles(0.35, 0, 0)
	ghost(v3(1.3, 0.22, 0.5), top, petal)
	ghost(v3(0.5, 0.22, 1.3), top, petal)
	ghost(v3(0.5, 0.42, 0.5), top, GOLD)
end

-- One themed thing that dinos have to walk around.
local function prop(rng: Random, theme: string, pos: Vector3)
	local yaw = CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
	local s = rng:NextNumber(0.75, 1.05)
	local dice = rng:NextNumber()
	if theme == "grass" then
		if dice < 0.65 then leafy(rng, yaw, s * 0.9) else rock(rng, pos, 4 * s) end
	elseif theme == "meadow" then
		if dice < 0.6 then mushroom(pos, s * 1.2, if dice < 0.3 then rgb(235, 65, 70) else rgb(160, 95, 230)) else leafy(rng, yaw, s * 0.8) end
	elseif theme == "desert" then
		if dice < 0.6 then cactus(yaw, s) else palm(rng, yaw, s) end
	elseif theme == "swamp" then
		if dice < 0.5 then palm(rng, yaw, s) else mushroom(pos, s, rgb(70, 150, 240)) end
	elseif theme == "bones" then
		if dice < 0.45 then ribs(yaw, s * 0.8) else rock(rng, pos, 5 * s) end
	elseif theme == "ice" then
		if dice < 0.45 then pine(rng, yaw, s * 0.9) else crystals(rng, yaw, s, { rgb(150, 230, 255), rgb(205, 245, 255), rgb(100, 195, 250) }, true) end
	elseif theme == "lava" then
		crystals(rng, yaw, s, { rgb(255, 110, 40), rgb(70, 50, 58), rgb(255, 170, 50) }, dice < 0.6)
	else
		crystals(rng, yaw, s * 1.1, { rgb(255, 110, 230), rgb(110, 220, 255), rgb(180, 120, 255) }, true)
	end
end

local function buildZone(rng: Random, i: number)
	local zone = Config.Zones[i]
	local near, far, y = Config.zone(i)
	local len, mid, half = Config.ZoneLength, (near + far) / 2, Config.LaneHalf
	-- floor: thick slab, checkerboard on top, coloured lip where it steps up
	part(solid, v3(half * 2 + 4, 14, len), CFrame.new(0, y - 7.06, mid), zone.floor)
	for x = 0, 7 do
		for z = 0, 5 do
			if (x + z) % 2 == 0 then
				ghost(v3(half / 4, 0.1, len / 6), CFrame.new((x - 3.5) * half / 4, y - 0.04, near - (z + 0.5) * len / 6), zone.floor2)
			end
		end
	end
	part(decor, v3(half * 2, 1, 1.6), CFrame.new(0, y - 0.4, near - 0.6), zone.floor:Lerp(WHITE, 0.45))
	-- basketball markings: a free-throw circle in the middle of every zone
	for k = 0, 19 do
		local a = k / 20 * 2 * PI
		ghost(v3(3.6, 0.1, 0.7), CFrame.new(math.cos(a) * 11, y + 0.06, mid + math.sin(a) * 11) * CFrame.Angles(0, -a + PI / 2, 0), zone.floor:Lerp(WHITE, 0.55))
	end

	-- terraces up both sides, like a stadium made of cliffs
	for side = -1, 1, 2 do
		for k = 0, 5 do
			local wide = if k == 5 then 74 else 15
			local x = side * (half + 2 + k * 15 + wide / 2)
			local top = y + 9 + k * 10
			local dirt = rgb(134, 92, 66):Lerp(rgb(98, 66, 56), (k % 2) * 0.5)
			local grass = zone.wall:Lerp(GRASS, math.clamp(k * 0.2 - 0.1, 0, 0.85))
			part(solid, v3(wide, top + 14, len), CFrame.new(x, (top - 14) / 2 - 1, mid), dirt)
			part(solid, v3(wide + 1.4, 2.6, len), CFrame.new(x - side * 0.7, top - 1.3, mid), grass)
			for t = 0, 3 do
				if t % 2 == k % 2 then
					ghost(v3(wide + 1.2, 0.1, len / 4), CFrame.new(x - side * 0.7, top + 0.02, near - (t + 0.5) * len / 4), grass:Lerp(WHITE, 0.12))
				end
				-- grass dripping down the face, plus chunky dirt patches
				part(decor, v3(1.2, rng:NextNumber(1.6, 4.4), len / 9), CFrame.new(x - side * (wide / 2 + 0.75), top - 3.4, near - rng:NextNumber(0.03, 0.97) * len), grass:Lerp(BLACK, 0.06))
				part(decor, v3(0.5, 2.2, 3.4), CFrame.new(x - side * (wide / 2 + 0.1), top - rng:NextNumber(5, 8), near - rng:NextNumber(0.05, 0.95) * len), dirt:Lerp(if t % 2 == 0 then BLACK else WHITE, 0.16))
			end
			if k >= 1 then
				for _ = 1, if k == 5 then 4 else 1 do
					local at = v3(x + side * (if k == 5 then rng:NextNumber(-30, 26) else 1), top, near - rng:NextNumber(0.1, 0.9) * len)
					local yaw = CFrame.new(at) * CFrame.Angles(0, rng:NextNumber(0, 6), 0)
					local dice = rng:NextNumber()
					if zone.theme == "ice" or dice < 0.25 then
						pine(rng, yaw, rng:NextNumber(0.6, 0.9))
					elseif zone.theme == "cosmic" or zone.theme == "lava" then
						prop(rng, zone.theme, at)
					elseif zone.theme == "desert" or dice < 0.45 then
						palm(rng, yaw, rng:NextNumber(0.7, 1))
					else
						leafy(rng, yaw, rng:NextNumber(0.65, 0.95))
					end
				end
			end
		end
		-- zone sign leaning on the cliff, facing the throw line
		local sign = board(CFrame.new(side * (half - 9), y + 9.5, near - 3) * CFrame.Angles(0, PI - side * 0.35, 0), 17, 5.5, zone.floor:Lerp(rgb(30, 24, 50), 0.55), WOOD)
		part(solid, v3(1, 7, 1), CFrame.new(side * (half - 9), y + 3.4, near - 3.4), DARKWOOD)
		write(sign, zone.name, WHITE, UDim2.fromScale(0.05, 0.08), UDim2.fromScale(0.9, 0.52))
		write(sign, "ZONE " .. i, zone.floor:Lerp(WHITE, 0.4), UDim2.fromScale(0.2, 0.6), UDim2.fromScale(0.6, 0.34))
		table.insert(obstacles, { pos = v3(side * (half - 9), 0, near - 3), radius = 4 })
	end

	if i % 2 == 0 then
		buildHoop(v3(if i % 4 == 0 then -24 else 24, y, far + 9), 1.25, zone.floor:Lerp(rgb(255, 60, 60), 0.35))
	end
	for n = 1, 5 do
		local side = if n % 2 == 0 then 1 else -1
		local pos = v3(side * rng:NextNumber(24, half - 6), y, near - rng:NextNumber(0.15, 0.9) * len)
		if free(pos, 8) then
			prop(rng, zone.theme, pos)
			table.insert(obstacles, { pos = pos, radius = 5 })
		end
	end
	if zone.theme == "swamp" then -- puddles with lily pads
		for n = -1, 1, 2 do
			ghost(v3(0.12, 19, 19), CFrame.new(n * 26, y + 0.05, mid + n * 14) * UPRIGHT, rgb(60, 200, 235), nil, TUBE)
			for q = 0, 3 do
				ghost(v3(0.16, 3, 3), CFrame.new(n * 26 + math.cos(q * 1.7) * 5, y + 0.1, mid + n * 14 + math.sin(q * 1.7) * 5) * UPRIGHT, rgb(90, 205, 95), nil, TUBE)
			end
		end
	elseif zone.theme == "lava" then -- glowing cracks
		for q = 0, 13 do
			local cf = CFrame.new(rng:NextNumber(-42, 42), y + 0.05, near - rng:NextNumber(0.05, 0.95) * len) * CFrame.Angles(0, rng:NextNumber(0, 3), 0)
			ghost(v3(rng:NextNumber(6, 12), 0.12, 1.3), cf, rgb(255, 120, 40), NEON)
			ghost(v3(4, 0.14, 0.6), cf * CFrame.new(1, 0.02, 0), rgb(255, 220, 90), NEON)
		end
	elseif zone.theme == "cosmic" then -- star tiles
		for q = 0, 25 do
			ghost(v3(1.1, 0.12, 1.1), CFrame.new(rng:NextNumber(-44, 44), y + 0.05, near - rng:NextNumber(0.03, 0.97) * len) * CFrame.Angles(0, q, 0), RAINBOW[q % 6 + 1]:Lerp(WHITE, 0.4), NEON)
		end
	end
	local petals = { rgb(255, 110, 130), WHITE, rgb(170, 130, 255), rgb(255, 170, 70) }
	for n = 1, 9 do
		local cf = CFrame.new(rng:NextNumber(-44, 44), y, near - rng:NextNumber(0.05, 0.95) * len) * CFrame.Angles(0, n, 0)
		if zone.theme == "grass" or zone.theme == "meadow" then
			flower(cf, petals[n % 4 + 1])
		elseif zone.theme == "swamp" and n % 2 == 0 then
			fern(cf, 1.3)
		elseif n % 3 == 0 then
			ghost(v3(1.6, 0.9, 1.2), cf * CFrame.new(0, 0.3, 0), zone.floor:Lerp(BLACK, 0.18))
		end
	end
end

-- ------------------------------------------------------------------ plaza
local function prompt(on: BasePart, action: string, object: string, opens: string)
	local p = Instance.new("ProximityPrompt")
	p.ActionText = action
	p.ObjectText = object
	p.HoldDuration = 0
	p.MaxActivationDistance = 13
	p.RequiresLineOfSight = false
	p:SetAttribute("Opens", opens)
	p.Parent = on
end

-- Market stall with a striped awning. Faces -Z before turning.
local function stall(cf: CFrame, title: string, color: Color3, opens: string)
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			part(solid, v3(0.9, 9, 0.9), cf * CFrame.new(sx * 6.5, 4.5, sz * 3.4), DARKWOOD)
		end
	end
	local counter = part(solid, v3(13.5, 3.2, 2.6), cf * CFrame.new(0, 1.6, -2.8), WOOD)
	part(decor, v3(14.4, 0.5, 3.4), cf * CFrame.new(0, 3.4, -2.8), PALEWOOD)
	for i = 0, 6 do
		local c = if i % 2 == 0 then color else WHITE
		part(decor, v3(2.2, 0.6, 9), cf * CFrame.new((i - 3) * 2.2, 9.7, -0.3) * CFrame.Angles(-0.2, 0, 0), c)
		part(decor, v3(2.2, 1.7, 0.4), cf * CFrame.new((i - 3) * 2.2, 8, -4.75), c)
	end
	local sign = board(cf * CFrame.new(0, 13, -2), 15, 4, color:Lerp(rgb(30, 24, 50), 0.4), GOLD)
	write(sign, title, WHITE, UDim2.fromScale(0.04, 0.1), UDim2.fromScale(0.92, 0.8))
	prompt(counter, "Open", title, opens)
end

local function buildPlot(index: number, center: Vector3)
	local w, l = Config.PlotSize.X, Config.PlotSize.Z
	local fence: { BasePart } = {}
	for x = 0, 4 do
		for z = 0, 6 do
			if (x + z) % 2 == 0 then
				ghost(v3(w / 5, 0.1, l / 7), CFrame.new(center + v3((x - 2) * w / 5, 0.05, (z - 3) * l / 7)), rgb(104, 226, 92))
			end
		end
	end
	local function rail(a: Vector3, b: Vector3)
		local n = math.floor((b - a).Magnitude / 6.2 + 0.5)
		local dir = (b - a).Unit
		local turn = CFrame.lookAt(Vector3.zero, dir)
		for i = 0, n do
			local at = center + a:Lerp(b, i / n)
			table.insert(fence, part(solid, v3(1, 4, 1), CFrame.new(at + v3(0, 2, 0)), PALEWOOD))
			part(decor, v3(1.3, 0.5, 1.3), CFrame.new(at + v3(0, 4.2, 0)), CREAM)
		end
		for y = 0, 1 do
			table.insert(fence, part(solid, v3(0.45, 0.7, (b - a).Magnitude), CFrame.new(center + (a + b) / 2 + v3(0, 1.5 + y * 1.5, 0)) * turn, PALEWOOD))
		end
	end
	local x, z = w / 2 - 0.6, l / 2 - 0.6
	rail(v3(-x, 0, -z), v3(-x, 0, z))
	rail(v3(x, 0, -z), v3(x, 0, z))
	rail(v3(-x, 0, z), v3(x, 0, z))
	rail(v3(-x, 0, -z), v3(-6, 0, -z))
	rail(v3(6, 0, -z), v3(x, 0, -z))
	-- name board beside the gate
	local sign = board(CFrame.new(center + v3(-12.5, 7.2, -z - 0.6)), 13, 5, rgb(52, 44, 78), PALEWOOD)
	table.insert(fence, sign)
	for side = -1, 1, 2 do
		part(solid, v3(0.9, 5, 0.9), CFrame.new(center + v3(-12.5 + side * 5.4, 2.4, -z - 0.5)), DARKWOOD)
	end
	local title = write(sign, "FREE PEN", WHITE, UDim2.fromScale(0.34, 0.1), UDim2.fromScale(0.62, 0.42))
	local income = write(sign, "", rgb(120, 255, 130), UDim2.fromScale(0.34, 0.54), UDim2.fromScale(0.62, 0.36))
	local face = Instance.new("ImageLabel")
	face.BackgroundTransparency = 1
	face.Position = UDim2.fromScale(0.04, 0.12)
	face.Size = UDim2.fromScale(0.28, 0.76)
	face.Image = ""
	face.Parent = title.Parent
	table.insert(MapBuilder.plots, { index = index, center = center, fence = fence, title = title, income = income, face = face })
end

local function buildPlaza(rng: Random)
	local y, front, back, half = Config.DeckY, Config.LaneStart + 6, Config.PlazaBack, Config.PlazaHalf
	local depth, mid = back - front, (back + front) / 2
	part(solid, v3(half * 2, 44, depth), CFrame.new(0, y - 22 - 2.5, mid), rgb(122, 84, 62))
	part(solid, v3(half * 2, 2.5, depth), CFrame.new(0, y - 1.25, mid), rgb(88, 212, 78))
	for x = -8, 7 do
		for z = 0, 10 do
			if (x + z) % 2 == 0 then
				ghost(v3(half / 8, 0.06, depth / 11), CFrame.new((x + 0.5) * half / 8, y + 0.01, front + (z + 0.5) * depth / 11), rgb(98, 222, 88))
			end
		end
	end
	for i = 0, 13 do -- grass over the front edge
		part(decor, v3(rng:NextNumber(4, 8), rng:NextNumber(2, 6), 1.2), CFrame.new(-46 + i * 7, y - 3, front - 0.4), rgb(78, 196, 70))
	end

	-- the throw line: glowing stripe, court markings and a low curb
	local lane = Config.LaneHalf
	part(decor, v3(lane * 2, 0.2, 2.4), CFrame.new(0, y + 0.08, Config.LineZ - 4.6), rgb(255, 150, 40), NEON)
	ghost(v3(lane * 2, 0.16, 12), CFrame.new(0, y + 0.03, Config.LineZ + 3), rgb(232, 170, 104))
	for i = 0, 11 do
		ghost(v3(0.25, 0.18, 12), CFrame.new(-44 + i * 8, y + 0.03, Config.LineZ + 3), rgb(204, 142, 80))
	end
	for i = 0, 23 do -- candy-striped curb, low enough to see over
		part(solid, v3(4, 0.4, 0.8), CFrame.new(-46 + i * 4, y + 0.2, front + 0.4), if i % 2 == 0 then RED else WHITE)
	end
	for side = -1, 1, 2 do
		for k = 0, 1 do -- racks of spare balls
			local at = CFrame.new(side * (lane + 4), y, Config.LineZ + 1 + k * 7)
			part(solid, v3(3, 1.6, 6), at * CFrame.new(0, 0.8, 0), WOOD)
			for q = -1, 1 do
				spareBall(at * CFrame.new(0, 2.5, q * 1.9) * CFrame.Angles(q, k, 0), 0.95, RAINBOW[(q + k * 3) % 6 + 1]:Lerp(BALL, 0.35))
			end
		end
		lantern(v3(side * (lane + 4), y + 8, front + 3))
		part(solid, v3(0.8, 10, 0.8), CFrame.new(side * (lane + 4), y + 5, front + 4.4), DARKWOOD)
	end

	-- shops either side of the line
	stall(CFrame.new(78, y, front + 15) * CFrame.Angles(0, PI - 0.25, 0), "BALL SHOP", rgb(255, 120, 60), "shop")
	stall(CFrame.new(-78, y, front + 15) * CFrame.Angles(0, PI + 0.25, 0), "DINO INDEX", rgb(70, 140, 255), "index")
	stall(CFrame.new(112, y, front + 32) * CFrame.Angles(0, PI / 2 + 0.3, 0), "REBIRTH", rgb(170, 90, 255), "rebirth")
	-- free chest
	local chest = CFrame.new(-112, y, front + 32) * CFrame.Angles(0, PI / 2 + PI - 0.3, 0)
	part(decor, v3(0.5, 13, 13), chest * CFrame.new(0, 0.25, 0) * UPRIGHT, GOLD, NEON, TUBE)
	local body = part(solid, v3(7, 3.4, 4.6), chest * CFrame.new(0, 2.2, 0), WOOD)
	part(solid, v3(7.2, 1.5, 4.8), chest * CFrame.new(0, 4.6, 0), WOOD:Lerp(DARKWOOD, 0.3))
	part(solid, v3(7.1, 0.8, 3.4), chest * CFrame.new(0, 5.7, 0), WOOD:Lerp(DARKWOOD, 0.3))
	for x = -1, 1 do
		part(decor, v3(0.9, 6.3, 5), chest * CFrame.new(x * 3, 3.2, 0), GOLD, Enum.Material.Foil)
	end
	part(decor, v3(1.4, 1.6, 0.5), chest * CFrame.new(0, 3.9, -2.6), GOLD, NEON)
	prompt(body, "Open", "FREE CHEST", "chest")
	local chestSign = board(chest * CFrame.new(0, 11, 0), 12, 3.4, rgb(80, 50, 30), GOLD)
	write(chestSign, "FREE CHEST", GOLD, UDim2.fromScale(0.05, 0.12), UDim2.fromScale(0.9, 0.76))

	-- leaderboard
	local top = board(CFrame.new(-half + 6, y + 11, front + 78) * CFrame.Angles(0, -PI / 2, 0), 26, 17, rgb(38, 32, 66), GOLD)
	write(top, "TOP DUNKERS", GOLD, UDim2.fromScale(0.05, 0.03), UDim2.fromScale(0.9, 0.17))
	local list = write(top, "", WHITE, UDim2.fromScale(0.06, 0.23), UDim2.fromScale(0.88, 0.72))
	MapBuilder.board = list

	-- pens in a row at the back
	local gap = (half * 2 - 8) / Config.Plots
	for i = 1, Config.Plots do
		buildPlot(i, v3((i - (Config.Plots + 1) / 2) * gap, y, back - 8 - Config.PlotSize.Z / 2))
	end

	-- cliffs hugging the plaza on three sides
	for k = 0, 2 do
		local topY = y + 11 + k * 11
		local dirt = rgb(134, 92, 66):Lerp(rgb(98, 66, 56), (k % 2) * 0.5)
		local grass = GRASS:Lerp(rgb(70, 175, 70), k * 0.2)
		local wide = if k == 2 then 60 else 16
		local function wall(size: Vector3, at: Vector3, inward: Vector3)
			part(solid, size, CFrame.new(at), dirt)
			part(solid, v3(size.X, 2.6, size.Z) + v3(math.abs(inward.X), 0, math.abs(inward.Z)) * 1.4, CFrame.new(at.X + inward.X * 0.7, topY - 1.3, at.Z + inward.Z * 0.7), grass)
			local long = math.max(size.X, size.Z)
			local along = if size.X > size.Z then v3(1, 0, 0) else v3(0, 0, 1)
			for n = 1, math.floor(long / 13) do
				local face = at + inward * (wide / 2 + 0.7) + along * rng:NextNumber(-0.48, 0.48) * long
				part(decor, v3(1.2, rng:NextNumber(2, 5), 1.2) + along * rng:NextNumber(4, 9), CFrame.new(face.X, topY - 3.6, face.Z), grass:Lerp(BLACK, 0.06))
				if n % 2 == 0 then
					local patch = at + inward * (wide / 2 + 0.05) + along * rng:NextNumber(-0.48, 0.48) * long
					part(decor, v3(0.5, 2.4, 0.5) + along * 3, CFrame.new(patch.X, topY - rng:NextNumber(5, 9), patch.Z), dirt:Lerp(if n % 4 == 0 then BLACK else WHITE, 0.16))
				end
				if n % 2 == 1 and k > 0 then
					local spot = at + along * rng:NextNumber(-0.47, 0.47) * long + inward * rng:NextNumber(-0.25, 0.2) * wide
					local yaw = CFrame.new(spot.X, topY, spot.Z) * CFrame.Angles(0, n, 0)
					if n % 3 == 0 then pine(rng, yaw, 0.9) elseif n % 5 == 0 then palm(rng, yaw, 1) else leafy(rng, yaw, rng:NextNumber(0.7, 1)) end
				end
			end
		end
		local off = k * 16 + wide / 2
		local tall = topY + 20
		for side = -1, 1, 2 do
			wall(v3(wide, tall, depth + 10), v3(side * (half + off), topY - tall / 2, mid), v3(-side, 0, 0))
		end
		wall(v3((half + off + wide / 2) * 2, tall, wide), v3(0, topY - tall / 2, back + off), v3(0, 0, -1))
	end

	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Size = v3(9, 0.4, 9)
	spawn.CFrame = CFrame.new(0, y + 0.2, Config.LineZ + 1)
	spawn.Color = GOLD
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.Parent = solid
	-- three-toed dino footprint on the spawn
	local foot = CFrame.new(0, y + 0.45, Config.LineZ + 1.6)
	ghost(v3(3, 0.1, 2.8), foot * CFrame.new(0, 0, 1.6), CREAM)
	for i = -1, 1 do
		local toe = foot * CFrame.new(i * 1.5, 0, 0.6) * CFrame.Angles(0, -i * 0.45, 0)
		ghost(v3(1.2, 0.1, 3.4), toe * CFrame.new(0, 0, -1.6), CREAM)
		ghost(v3(0.6, 0.12, 0.8), toe * CFrame.new(0, 0, -3.6), rgb(120, 78, 48))
	end
	nest(v3(-40, y, front + 42), 1, rgb(120, 200, 110))
	nest(v3(40, y, front + 42), 1, rgb(240, 110, 180))
end

function MapBuilder.build(): { Obstacle }
	local map = workspace:WaitForChild("Map")
	solid = Instance.new("Folder")
	solid.Name = "Solid"
	decor = Instance.new("Folder")
	decor.Name = "Decor"
	local rng = Random.new(2024)

	for i in Config.Zones do
		buildZone(rng, i)
	end
	buildPlaza(rng)
	local _, far, top = Config.zone(#Config.Zones)
	-- the end of the canyon: a wall, then a volcano
	part(solid, v3(330, 60, 30), CFrame.new(0, top - 14, far - 15), rgb(84, 62, 100))
	part(decor, v3(330, 3, 31), CFrame.new(0, top + 16, far - 15), rgb(130, 90, 220))
	buildVolcano(rng, v3(0, top - 20, far - 110))
	buildWindmill(v3(-150, Config.DeckY + 33, 190))
	buildBarn(v3(195, Config.DeckY + 33, 215))

	-- invisible walls around the plaza
	local y, half, front, back = Config.DeckY + 40, Config.PlazaHalf, Config.LaneStart + 6, Config.PlazaBack
	for _, w in { { v3(2, 100, 200), v3(-half - 1, y, (front + back) / 2) }, { v3(2, 100, 200), v3(half + 1, y, (front + back) / 2) }, { v3(280, 100, 2), v3(0, y, front) }, { v3(280, 100, 2), v3(0, y, back + 1) } } do
		local wall = part(map, w[1], CFrame.new(w[2]), WHITE)
		wall.Name = "Wall"
		wall.Transparency = 1
		wall.CanQuery = false
	end

	solid.Parent = map
	decor.Parent = map
	return obstacles
end

return MapBuilder
