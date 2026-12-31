--!strict
-- Builds the whole canyon, the plaza and the pens from code. Returns circles that dinos must walk around.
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
local WOOD, DARKWOOD, PALEWOOD = rgb(134, 96, 62), rgb(86, 60, 42), rgb(170, 134, 96)
local STONE, STONE2 = rgb(126, 122, 114), rgb(104, 100, 94)
local LEAVES = { rgb(70, 98, 42), rgb(84, 110, 48), rgb(62, 88, 44), rgb(102, 118, 54) }
local M = Enum.Material
local GRASS = rgb(86, 108, 52)
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local CREAM, RED, GOLD = rgb(226, 214, 190), rgb(150, 48, 42), rgb(232, 180, 70)
local NEON = Enum.Material.Neon
local RAINBOW = { rgb(255, 90, 90), rgb(255, 170, 60), rgb(255, 235, 90), rgb(100, 225, 120), rgb(90, 180, 255), rgb(190, 110, 255) }
local WEDGE, TUBE = Enum.PartType.Wedge, Enum.PartType.Cylinder
local UPRIGHT = CFrame.Angles(0, 0, PI / 2) -- stands a cylinder up

-- what the ground and the cliffs of each zone are made of: floor, patches, cliff, cliff top
local GROUND: { [string]: { Enum.Material } } = {
	grass = { M.Grass, M.LeafyGrass, M.Rock, M.Grass },
	meadow = { M.LeafyGrass, M.Grass, M.Rock, M.LeafyGrass },
	desert = { M.Sand, M.Sand, M.Sandstone, M.Sand },
	swamp = { M.Mud, M.Grass, M.Rock, M.LeafyGrass },
	bones = { M.Sandstone, M.Ground, M.Sandstone, M.Sandstone },
	ice = { M.Snow, M.Glacier, M.Glacier, M.Snow },
	lava = { M.Basalt, M.CrackedLava, M.Basalt, M.Basalt },
	cosmic = { M.Slate, M.Basalt, M.Slate, M.Slate },
}
-- things made of these colours get the matching material without having to say so
local MADE_OF: { { any } } = {
	{ WOOD, M.WoodPlanks }, { PALEWOOD, M.WoodPlanks }, { DARKWOOD, M.Wood }, { CREAM, M.WoodPlanks }, { RED, M.WoodPlanks },
	{ STONE, M.Rock }, { STONE2, M.Slate }, { GOLD, M.Metal },
}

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
	if material then
		p.Material = material
	else
		p.Material = M.SmoothPlastic
		for _, pair in MADE_OF do
			if pair[1] == color then
				p.Material = pair[2]
				break
			end
		end
	end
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

-- Box with stepped edges.
local function soft(parent: Instance, size: Vector3, cf: CFrame, color: Color3, bevel: number, material: Enum.Material?): { Part }
	local b = bevel * 2
	return {
		part(parent, size - v3(0, b, b), cf, color, material),
		part(parent, size - v3(b, 0, b), cf, color, material),
		part(parent, size - v3(b, b, 0), cf, color, material),
	}
end

local function sway(p: BasePart, amount: number)
	p:SetAttribute("Sway", amount)
	CollectionService:AddTag(p, "Sway")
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
local BARK = rgb(92, 72, 54)

local function clump(cf: CFrame, r: number, color: Color3, amount: number)
	sway(part(decor, Vector3.one * r * 2, cf, color, M.LeafyGrass, Enum.PartType.Ball), amount)
end

-- Trunk with a slight bend. Returns where the crown starts.
local function trunk(rng: Random, yaw: CFrame, s: number, height: number, r: number, color: Color3): CFrame
	local cf = yaw
	for i = 0, 2 do
		local h = height / 3 * s
		local w = (r - i * r * 0.2) * 2 * s
		part(solid, v3(h * 1.08, w, w), cf * CFrame.new(0, h / 2, 0) * UPRIGHT, color:Lerp(BLACK, 0.1 - i * 0.05), M.Wood, TUBE)
		cf *= CFrame.new(0, h, 0) * CFrame.Angles(rng:NextNumber(-0.1, 0.1), 0, rng:NextNumber(-0.1, 0.1))
	end
	for i = 0, 4 do -- roots spreading over the ground
		local turn = yaw * CFrame.Angles(0, i * 1.26 + rng:NextNumber(0, 0.6), 0) * CFrame.Angles(0.38, 0, 0)
		part(decor, v3(0.55 * r, 0.8 * r, 2.6 * r) * s, turn * CFrame.new(0, 0.1 * s, 1.5 * r * s), color:Lerp(BLACK, 0.15), M.Wood)
	end
	return cf
end

-- Conifer: many flat skirts of needles that shrink towards the top.
local function pine(rng: Random, yaw: CFrame, s: number)
	trunk(rng, yaw, s, 9, 0.8, BARK)
	local green = rgb(48, 72, 46):Lerp(rgb(66, 88, 50), rng:NextNumber())
	local snowy = rng:NextNumber() < 0.3
	for i = 0, 8 do
		local w = (9.4 - i * 1.02) * s
		local cf = yaw * CFrame.new(rng:NextNumber(-0.25, 0.25) * s, (3.6 + i * 1.75) * s, rng:NextNumber(-0.25, 0.25) * s) * CFrame.Angles(rng:NextNumber(-0.06, 0.06), i, rng:NextNumber(-0.06, 0.06))
		sway(part(decor, v3(1.15 * s, w, w), cf * UPRIGHT, green:Lerp(BLACK, 0.12 * (i % 2)), M.LeafyGrass, TUBE), 0.01 + i * 0.004)
		sway(part(decor, v3(1.1 * s, w * 0.68, w * 0.68), cf * CFrame.new(0, 0.85 * s, 0) * UPRIGHT, if snowy then rgb(226, 232, 238) else green, if snowy then M.Snow else M.LeafyGrass, TUBE), 0.01 + i * 0.004)
	end
	clump(yaw * CFrame.new(0, 19.2 * s, 0), 0.75 * s, green, 0.05)
end

-- Broadleaf tree: bent trunk, branches and a crown of leaf clumps.
local function leafy(rng: Random, yaw: CFrame, s: number)
	local crown = trunk(rng, yaw, s, 9.5, 1, BARK)
	local c = LEAVES[rng:NextInteger(1, 4)]
	for i = 0, 4 do
		local arm = crown * CFrame.Angles(0, i * 1.26 + rng:NextNumber(0, 0.5), 0) * CFrame.Angles(0, 0, -rng:NextNumber(0.75, 1.1))
		local long = rng:NextNumber(4, 5.4) * s
		part(decor, v3(long, 0.65 * s, 0.65 * s), arm * CFrame.new(0, long / 2, 0) * UPRIGHT, BARK, M.Wood, TUBE)
		clump(arm * CFrame.new(0, long, 0), rng:NextNumber(2.5, 3.3) * s, c:Lerp(BLACK, rng:NextNumber(0, 0.18)), 0.022)
		clump(arm * CFrame.new(rng:NextNumber(-1.5, 1.5) * s, long * 0.7, 2.3 * s), rng:NextNumber(1.8, 2.5) * s, c:Lerp(rgb(150, 160, 80), rng:NextNumber(0, 0.25)), 0.026)
	end
	clump(crown * CFrame.new(0, 3.4 * s, 0), 3.9 * s, c, 0.018)
	clump(crown * CFrame.new(1.2 * s, 6 * s, -0.8 * s), 2.7 * s, c:Lerp(rgb(150, 160, 80), 0.2), 0.024)
end

-- Boulder: a few stones tumbled together, half sunk in the ground.
local function rock(rng: Random, pos: Vector3, s: number, color: Color3?, material: Enum.Material?)
	local grey = color or STONE:Lerp(STONE2, rng:NextNumber())
	for i = 0, 3 do
		local k = if i == 0 then 1 else rng:NextNumber(0.35, 0.65)
		local a = i * 2.1 + rng:NextNumber(0, 1)
		local out = if i == 0 then 0 else s * 0.72
		part(solid, v3(s * 1.25, s * 0.95, s) * k, CFrame.new(pos + v3(math.cos(a) * out, s * 0.3 * k, math.sin(a) * out))
			* CFrame.Angles(rng:NextNumber(-0.5, 0.5), rng:NextNumber(0, 6), rng:NextNumber(-0.5, 0.5)), grey:Lerp(BLACK, rng:NextNumber(0, 0.14)), material or M.Rock)
	end
end

-- ------------------------------------------------------------------ props
local function lantern(pos: Vector3)
	part(decor, v3(0.2, 1.4, 0.2), CFrame.new(pos + v3(0, 1.3, 0)), DARKWOOD)
	part(decor, v3(1.3, 0.3, 1.3), CFrame.new(pos + v3(0, 0.75, 0)), rgb(60, 58, 70))
	part(decor, v3(0.9, 1.2, 0.9), CFrame.new(pos), rgb(255, 205, 130), NEON)
	part(decor, v3(1.2, 0.2, 1.2), CFrame.new(pos - v3(0, 0.7, 0)), rgb(60, 58, 70))
end

local BALL = rgb(206, 98, 38)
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
	soft(solid, v3(5, 1.4, 5) * s, base * CFrame.new(0, 0.7 * s, -4 * s), rgb(120, 118, 112), 0.3 * s, M.Concrete)
	part(solid, v3(16, 1.1, 1.1) * s, base * CFrame.new(0, 8 * s, -4 * s) * UPRIGHT, rgb(84, 86, 92), M.Metal, TUBE)
	for i = 0, 3 do
		part(decor, v3(1, 1.3, 1.3) * s, base * CFrame.new(0, (4 + i * 2) * s, -4 * s) * UPRIGHT, if i % 2 == 0 then color else WHITE, nil, TUBE)
	end
	part(solid, v3(0.8, 0.8, 4.4) * s, base * CFrame.new(0, 14.5 * s, -2 * s), rgb(84, 86, 92), M.Metal)
	-- backboard
	soft(solid, v3(11, 7.4, 0.7) * s, base * CFrame.new(0, 15.6 * s, 0), WHITE, 0.15 * s)
	for _, b in { { 0, 3.45, 11.2, 0.5 }, { 0, -3.45, 11.2, 0.5 }, { 5.35, 0, 0.5, 7.4 }, { -5.35, 0, 0.5, 7.4 }, { 0, 0.9, 4.2, 0.35 }, { 0, -1.9, 4.2, 0.35 }, { 1.95, -0.5, 0.35, 3 }, { -1.95, -0.5, 0.35, 3 } } do
		part(decor, v3(b[3], b[4], 0.9) * s, base * CFrame.new(b[1] * s, (15.6 + b[2]) * s, 0), color)
	end
	-- rim and net
	local rim = base * CFrame.new(0, 13.4 * s, 3 * s)
	part(decor, v3(1.4, 0.5, 1.4) * s, rim * CFrame.new(0, 0, -2.4 * s), rgb(214, 84, 36), M.Metal)
	for i = 0, 15 do
		local a = i / 16 * 2 * PI
		local at = rim * CFrame.Angles(0, a, 0)
		part(decor, v3(0.95, 0.42, 0.42) * s, at * CFrame.new(0, 0, -2.2 * s), rgb(214, 84, 36), M.Metal)
		if i % 2 == 0 then
			for k = -1, 1, 2 do
				sway(ghost(v3(0.16, 3.1, 0.16) * s, at * CFrame.new(0, -1.6 * s, -1.85 * s) * CFrame.Angles(-0.22, 0, k * 0.36), WHITE), 0.05)
			end
		end
	end
	table.insert(obstacles, { pos = pos + v3(0, 0, -4 * s), radius = 5 * s })
end

local function buildVolcano(rng: Random, base: Vector3)
	local layers, high = 24, 5
	local function width(i: number): number
		return 190 * (1 - i / layers) ^ 1.35 + 46
	end
	for i = 0, layers - 1 do
		local w = width(i)
		part(solid, v3(high + 1, w, w), CFrame.new(base + v3(rng:NextNumber(-1, 1), i * high + high / 2, rng:NextNumber(-1, 1))) * CFrame.Angles(0, i, 0) * UPRIGHT, rgb(72, 64, 62):Lerp(rgb(94, 82, 76), rng:NextNumber()), M.Basalt, TUBE)
		for k = 0, 8 do -- rubble hides the steps
			local a = k / 9 * 2 * PI + rng:NextNumber(0, 0.7)
			local r = rng:NextNumber(5, 10)
			part(decor, v3(r * 1.6, r, r * 1.2), CFrame.new(base + v3(math.cos(a) * w * 0.49, i * high + rng:NextNumber(1, 5), math.sin(a) * w * 0.49))
				* CFrame.Angles(rng:NextNumber(-0.7, 0.7), rng:NextNumber(0, 6), rng:NextNumber(-0.7, 0.7)), rgb(66, 58, 58):Lerp(rgb(104, 90, 82), rng:NextNumber()), M.Basalt)
		end
	end
	local top = layers * high
	part(decor, v3(1.4, 38, 38), CFrame.new(base + v3(0, top + 0.4, 0)) * UPRIGHT, rgb(255, 130, 40), NEON, TUBE)
	-- lava running down the front in thin streams
	for _, r in { { -12, 13, 5 }, { 3, 19, 7 }, { 16, 9, 4 } } do
		local last: Vector3? = nil
		for i = layers, layers - r[2], -1 do
			local a = r[1] * 0.045 + math.sin(i * 0.9 + r[1]) * 0.05
			local w = width(math.min(i, layers - 1)) * 0.5 + 1.4
			local at = base + v3(math.sin(a) * w, i * high, math.cos(a) * w)
			if last then
				local long = (at - last).Magnitude
				part(decor, v3(r[3], 1.6, long + 1), CFrame.lookAt((at + last) / 2, at), rgb(255, 108, 30), M.CrackedLava)
				ghost(v3(r[3] * 0.4, 1.9, long + 1), CFrame.lookAt((at + last) / 2, at), rgb(255, 176, 70), NEON)
			end
			last = at
		end
	end
	-- a real plume of smoke
	local vent = part(decor, v3(24, 1, 24), CFrame.new(base + v3(0, top + 2, 0)), BLACK)
	vent.Transparency = 1
	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Rate = 5
	smoke.Lifetime = NumberRange.new(16, 22)
	smoke.Speed = NumberRange.new(9, 13)
	smoke.SpreadAngle = Vector2.new(9, 9)
	smoke.Rotation = NumberRange.new(0, 360)
	smoke.RotSpeed = NumberRange.new(-8, 8)
	smoke.Acceleration = v3(0.7, 0, 0)
	smoke.Color = ColorSequence.new(rgb(74, 68, 68), rgb(150, 146, 146))
	smoke.Size = NumberSequence.new(20, 90)
	smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.1, 0.35), NumberSequenceKeypoint.new(1, 1) })
	smoke.LightInfluence = 1
	smoke.Parent = vent
end

local function palm(rng: Random, yaw: CFrame, s: number)
	local cf = yaw
	local lean = rng:NextNumber(0.05, 0.12)
	for i = 0, 6 do
		cf *= CFrame.Angles(lean, 0, 0)
		part(solid, v3(2.3, 1.7 - i * 0.13, 1.7 - i * 0.13) * s, cf * CFrame.new(0, 1.05 * s, 0) * UPRIGHT, if i % 2 == 0 then rgb(122, 98, 72) else rgb(106, 84, 62), M.Wood, TUBE)
		cf *= CFrame.new(0, 2 * s, 0)
	end
	for i = 0, 10 do
		local leaf = cf * CFrame.Angles(0, i * 0.5712, 0) * CFrame.Angles(if i % 2 == 0 then 0.55 else 0.1, 0, 0)
		for k = 0, 2 do
			local p = part(decor, v3(1.5 - k * 0.42, 0.14, 3.1) * s, leaf * CFrame.new(0, 0, -1.5 * s), rgb(74, 100, 46):Lerp(rgb(128, 136, 66), k * 0.25 + (i % 2) * 0.12), M.LeafyGrass)
			sway(p, 0.07)
			leaf *= CFrame.new(0, 0, -2.9 * s) * CFrame.Angles(-0.42, 0, 0)
		end
	end
	for i = 0, 2 do
		part(decor, Vector3.one * 1.2 * s, cf * CFrame.Angles(0, i * 2.1, 0) * CFrame.new(0, -0.7 * s, -0.95 * s), rgb(92, 66, 44), M.Wood, Enum.PartType.Ball)
	end
end

local function nest(pos: Vector3, s: number, spots: Color3)
	for i = 0, 13 do
		local a = i / 14 * 2 * PI
		part(decor, v3(2.6, 0.8, 0.8) * s, CFrame.new(pos + v3(math.cos(a) * 3.1, 0.5 + (i % 2) * 0.45, math.sin(a) * 3.1) * s) * CFrame.Angles(0, -a + PI / 2, (i % 3 - 1) * 0.2), if i % 2 == 0 then WOOD else DARKWOOD, M.Wood)
	end
	for i = 0, 2 do
		local cf = CFrame.new(pos + v3(math.cos(i * 2.1) * 1.2, 1.5, math.sin(i * 2.1) * 1.2) * s) * CFrame.Angles(0.15, i, 0.1 * (i - 1))
		for k = -1, 1 do -- three overlapping balls make an egg
			part(decor, Vector3.one * (2 - math.abs(k) * 0.35) * s, cf * CFrame.new(0, k * 0.36 * s, 0), CREAM:Lerp(spots, 0.12), M.Plaster, Enum.PartType.Ball)
		end
	end
	table.insert(obstacles, { pos = pos, radius = 5 * s })
end

local function fern(cf: CFrame, s: number)
	for i = 0, 7 do
		local leaf = cf * CFrame.Angles(0, i * PI / 4, 0) * CFrame.Angles(if i % 2 == 0 then 0.9 else 0.55, 0, 0)
		for k = 0, 2 do
			sway(ghost(v3(0.75 - k * 0.22, 0.08, 1.3) * s, leaf * CFrame.new(0, 0, -0.62 * s), rgb(62, 92, 42):Lerp(rgb(116, 134, 62), k * 0.4), M.LeafyGrass), 0.1)
			leaf *= CFrame.new(0, 0, -1.2 * s) * CFrame.Angles(-0.5, 0, 0)
		end
	end
end

-- ------------------------------------------------------------------ farm
local function buildWindmill(pos: Vector3)
	local at = CFrame.new(pos)
	part(solid, v3(24, 3, 24), at * CFrame.new(0, 1.5, 0), STONE2)
	for i = 0, 5 do -- eight-sided tapering tower
		local w = 18 - i * 1.6
		local c = if i % 2 == 0 then CREAM else rgb(214, 202, 178)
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
			part(solid, v3(w, 1.9, w), at * CFrame.new(0, 41.4 + i * 1.8 + r * 0.05, 0) * CFrame.Angles(0, r * PI / 4, 0), if i % 2 == 0 then RED else rgb(166, 62, 52))
		end
	end
	part(solid, v3(1.2, 3, 1.2), at * CFrame.new(0, 51.4, 0), GOLD)
	-- door, step and windows
	part(solid, v3(6.4, 9.4, 1), at * CFrame.new(0, 7.5, 9.1), DARKWOOD)
	part(decor, v3(4.8, 8, 1), at * CFrame.new(0, 7, 9.35), WOOD)
	part(decor, v3(0.6, 0.6, 0.5), at * CFrame.new(1.6, 7, 10), GOLD)
	part(solid, v3(8, 1.6, 4), at * CFrame.new(0, 3.2, 12), STONE2)
	for i = 0, 1 do
		local wz = 7.8 - i * 1.6
		part(decor, v3(3.8, 4.4, 0.8), at * CFrame.new(0, 20 + i * 8, wz), DARKWOOD)
		part(decor, v3(2.8, 3.4, 0.8), at * CFrame.new(0, 20 + i * 8, wz + 0.2), rgb(255, 225, 140), NEON)
		part(decor, v3(0.4, 3.4, 0.9), at * CFrame.new(0, 20 + i * 8, wz + 0.3), DARKWOOD)
	end
	-- sails: spar plus lattice
	local hub = at * CFrame.new(0, 37, 8.5)
	part(decor, v3(3, 3, 5), hub * CFrame.new(0, 0, -1), DARKWOOD)
	local function blade(size: Vector3, rel: CFrame, color: Color3, material: Enum.Material?)
		local b = ghost(size, hub * rel, color, material)
		b.CastShadow = true
		b:SetAttribute("Hub", hub)
		CollectionService:AddTag(b, "Windmill")
	end
	blade(v3(2, 2, 1.4), CFrame.new(0, 0, 2) * CFrame.Angles(0, 0, PI / 4), GOLD)
	for i = 0, 3 do
		local spin = CFrame.Angles(0, 0, i * PI / 2)
		blade(v3(0.9, 22, 0.7), spin * CFrame.new(0, 11, 1.4), DARKWOOD)
		blade(v3(4.2, 16, 0.25), spin * CFrame.new(2.3, 13, 1.3), rgb(222, 212, 190), M.Fabric)
		blade(v3(0.4, 16.4, 0.45), spin * CFrame.new(4.5, 13, 1.35), WOOD)
		for k = 0, 4 do
			blade(v3(4.4, 0.4, 0.45), spin * CFrame.new(2.3, 5.2 + k * 3.9, 1.4), WOOD)
		end
		blade(v3(4.2, 3.4, 0.3), spin * CFrame.new(2.3, 19, 1.33), RED)
	end
	table.insert(obstacles, { pos = pos, radius = 18 })
end

local function hayBale(cf: CFrame)
	part(solid, v3(5, 5.6, 5.6), cf, rgb(196, 164, 92), M.Grass, TUBE)
	for i = -1, 1, 2 do
		part(decor, v3(0.4, 5.75, 5.75), cf * CFrame.new(i * 1.3, 0, 0), rgb(120, 92, 60), M.Fabric, TUBE)
		part(decor, v3(0.2, 3.4, 3.4), cf * CFrame.new(i * 2.5, 0, 0), rgb(178, 146, 78), M.Grass, TUBE)
	end
end

local function buildBarn(pos: Vector3)
	local at = CFrame.new(pos)
	local red, dark, roof = RED, rgb(122, 40, 36), rgb(74, 70, 70)
	part(solid, v3(35, 2, 27), at * CFrame.new(0, 1, 0), STONE2)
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
		part(solid, v3(23.4, 1.6, 31), slab, roof, M.RoofShingles)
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
	part(solid, v3(30, 13, 13), silo * CFrame.new(0, 15, 0) * UPRIGHT, rgb(158, 160, 162), M.CorrodedMetal, TUBE)
	for i = 0, 4 do
		part(decor, v3(0.7, 13.4, 13.4), silo * CFrame.new(0, 3 + i * 6, 0) * UPRIGHT, rgb(124, 126, 128), M.Metal, TUBE)
	end
	for i = 0, 2 do
		part(solid, v3(2, 12.4 - i * 3.6, 12.4 - i * 3.6), silo * CFrame.new(0, 31 + i * 1.9, 0) * UPRIGHT, if i % 2 == 0 then RED else rgb(166, 62, 52), nil, TUBE)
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
	local green = rgb(84, 112, 70)
	local function limb(at: CFrame, long: number, r: number)
		part(solid, v3(long, r * 2, r * 2) * s, at * CFrame.new(0, long / 2 * s, 0) * UPRIGHT, green, M.Plaster, TUBE)
		part(solid, Vector3.one * r * 2 * s, at * CFrame.new(0, long * s, 0), green, M.Plaster, Enum.PartType.Ball)
		for i = 0, 7 do -- ribs
			ghost(v3(0.12, long, 0.16) * s, at * CFrame.Angles(0, i * PI / 4, 0) * CFrame.new(0, long / 2 * s, r * s), green:Lerp(rgb(190, 196, 140), 0.45), M.Plaster)
		end
	end
	limb(cf, 8.5, 0.95)
	for side = -1, 1, 2 do
		local y = 4 + side * 0.8
		part(solid, v3(2, 1.2, 1.2) * s, cf * CFrame.new(side * 1.5 * s, y * s, 0), green, M.Plaster, TUBE)
		part(solid, Vector3.one * 1.2 * s, cf * CFrame.new(side * 2.5 * s, y * s, 0), green, M.Plaster, Enum.PartType.Ball)
		limb(cf * CFrame.new(side * 2.5 * s, y * s, 0), 2.8, 0.6)
	end
end

local function ribs(cf: CFrame, s: number)
	local bone = rgb(216, 204, 176)
	part(solid, v3(15, 1.1, 1.1) * s, cf * CFrame.new(0, 0.7 * s, 0) * CFrame.Angles(0, PI / 2, 0), bone, M.Limestone, TUBE)
	for i = 0, 5 do
		local r = (1 - math.abs(i - 2.5) * 0.12) * s
		for side = -1, 1, 2 do
			local at = cf * CFrame.new(side * 0.6 * s, 0.8 * s, (-6 + i * 2.4) * s)
			part(decor, v3(0.7, 5 * r / s, 0.8) * s, at * CFrame.new(side * 2.4 * r, 2.2 * r, 0) * CFrame.Angles(0, 0, -side * 0.75), bone, M.Limestone)
			part(decor, v3(0.6, 3.6 * r / s, 0.7) * s, at * CFrame.new(side * 3.5 * r, 5.2 * r, 0) * CFrame.Angles(0, 0, side * 0.35), bone, M.Limestone)
		end
	end
	-- skull
	local skull = cf * CFrame.new(0, 1.6 * s, -9.4 * s)
	soft(solid, v3(3.4, 2.8, 3) * s, skull, bone, 0.35 * s, M.Limestone)
	part(decor, v3(2.4, 1.4, 2.4) * s, skull * CFrame.new(0, -0.5 * s, -2.4 * s), bone, M.Limestone)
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
		part(solid, v3(1.5 * s, tall, 1.5 * s), cf * lean * CFrame.new(0, tall * 0.42, 0) * CFrame.Angles(0, 0.8, 0), c, if neon then NEON else M.Glass)
		part(decor, v3(0.95 * s, tall * 0.34, 0.95 * s), cf * lean * CFrame.new(0, tall * 0.98, 0) * CFrame.Angles(0, 0.8, 0), c:Lerp(WHITE, 0.45), if neon then NEON else M.Glass)
	end
end

local function flower(cf: CFrame, petal: Color3)
	ghost(v3(0.12, 1.3, 0.12), cf * CFrame.new(0, 0.65, 0), rgb(76, 100, 48))
	for i = 0, 4 do
		ghost(v3(0.32, 0.05, 0.42), cf * CFrame.new(0, 1.3, 0) * CFrame.Angles(0.2, i * 1.257, 0) * CFrame.new(0, 0, 0.26), petal)
	end
	ghost(Vector3.one * 0.26, cf * CFrame.new(0, 1.33, 0), rgb(214, 168, 60), nil, Enum.PartType.Ball)
	for i = 0, 3 do -- grass blades around it
		sway(ghost(v3(0.12, 1.1 + i * 0.2, 0.05), cf * CFrame.Angles(0, i * 1.7, 0) * CFrame.new(0.5, 0.5, 0) * CFrame.Angles(0.25, 0, -0.3), rgb(96, 118, 56)), 0.08)
	end
end

-- One themed thing that dinos have to walk around.
local function prop(rng: Random, theme: string, pos: Vector3)
	local yaw = CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
	local s = rng:NextNumber(0.75, 1.05)
	local dice = rng:NextNumber()
	if theme == "grass" then
		if dice < 0.65 then leafy(rng, yaw, s) else rock(rng, pos, 4 * s) end
	elseif theme == "meadow" then
		if dice < 0.5 then leafy(rng, yaw, s * 0.9) elseif dice < 0.8 then pine(rng, yaw, s) else rock(rng, pos, 4.5 * s) end
	elseif theme == "desert" then
		if dice < 0.5 then cactus(yaw, s) elseif dice < 0.75 then palm(rng, yaw, s) else rock(rng, pos, 4.5 * s, rgb(176, 138, 96), M.Sandstone) end
	elseif theme == "swamp" then
		if dice < 0.6 then palm(rng, yaw, s) else fern(yaw, s * 3) end
	elseif theme == "bones" then
		if dice < 0.45 then ribs(yaw, s * 0.8) else rock(rng, pos, 5 * s, rgb(166, 112, 76), M.Sandstone) end
	elseif theme == "ice" then
		if dice < 0.45 then pine(rng, yaw, s) else crystals(rng, yaw, s, { rgb(178, 214, 230), rgb(205, 230, 240), rgb(150, 196, 220) }, false) end
	elseif theme == "lava" then
		if dice < 0.5 then rock(rng, pos, 5 * s, rgb(66, 58, 58), M.Basalt) else crystals(rng, yaw, s, { rgb(255, 104, 34), rgb(60, 48, 50), rgb(255, 150, 50) }, true) end
	else
		crystals(rng, yaw, s * 1.1, { rgb(196, 90, 200), rgb(90, 180, 220), rgb(140, 100, 214) }, true)
	end
end

local function buildZone(rng: Random, i: number)
	local zone = Config.Zones[i]
	local near, far, y = Config.zone(i)
	local len, mid, half = Config.ZoneLength, (near + far) / 2, Config.LaneHalf
	local made = GROUND[zone.theme]
	-- floor: a thick slab with irregular patches of a second material
	part(solid, v3(half * 2 + 4, 14, len), CFrame.new(0, y - 7.06, mid), zone.floor, made[1])
	for n = 0, 10 do
		local r = rng:NextNumber(7, 17)
		local pos = v3(rng:NextNumber(-half + 8, half - 8), y - 0.08 + n * 0.004, near - rng:NextNumber(0.12, 0.88) * len)
		ghost(v3(0.1, r, r * rng:NextNumber(0.6, 1)), CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, 6), 0) * UPRIGHT, zone.floor:Lerp(zone.floor2, 0.4), made[2], TUBE)
	end
	for n = 0, 15 do -- a rough edge of stones where the ground steps up
		local w = rng:NextNumber(4, 9)
		part(decor, v3(w, 2.6, 2.6), CFrame.new(-half + (n + 0.5) * half / 8, y - 1.25 + rng:NextNumber(-0.25, 0.15), near + rng:NextNumber(-0.7, 0.5)) * CFrame.Angles(0, rng:NextNumber(-0.25, 0.25), rng:NextNumber(-0.05, 0.05)), zone.floor:Lerp(BLACK, rng:NextNumber(0.1, 0.25)), made[3])
	end
	-- basketball markings: a chalk free-throw circle in the middle of every zone
	for k = 0, 35 do
		local a = k / 36 * 2 * PI
		local line = ghost(v3(1.95, 0.08, 0.45), CFrame.new(math.cos(a) * 11, y + 0.07, mid + math.sin(a) * 11) * CFrame.Angles(0, -a + PI / 2, 0), rgb(236, 232, 222), M.Concrete)
		line.Transparency = 0.25
	end

	-- cliffs up both sides, in uneven ledges
	for side = -1, 1, 2 do
		for k = 0, 5 do
			local wide = if k == 5 then 74 else 15
			local x = side * (half + 2 + k * 15 + wide / 2)
			local top = y + 9 + k * 10
			local grass = zone.wall:Lerp(GRASS, math.clamp(k * 0.2 - 0.1, 0, 0.7))
			for t = 0, 3 do
				local jut, up = rng:NextNumber(-1.2, 2.2), rng:NextNumber(-1.6, 1.2)
				local z = near - (t + 0.5) * len / 4
				local cliff = zone.rock:Lerp(BLACK, rng:NextNumber(0, 0.18))
				part(solid, v3(wide + jut * 2, top + up + 14, len / 4 + 0.1), CFrame.new(x, (top + up - 14) / 2 - 1, z), cliff, made[3])
				part(solid, v3(wide + jut * 2 + 0.8, 1.7, len / 4 + 0.12), CFrame.new(x, top + up - 0.85, z), grass, made[4])
				-- broken rock along the lip and at the foot of the ledge
				for q = 0, 1 do
					local r = rng:NextNumber(3, 6.5)
					local low = q == 0
					part(decor, v3(r, r * rng:NextNumber(0.8, 1.5), r * 1.3), CFrame.new(x - side * (wide / 2 + jut + rng:NextNumber(-0.4, 0.9)), if low then top - 10.5 + rng:NextNumber(-0.5, 2) else top + up - rng:NextNumber(2, 6), z + rng:NextNumber(-9, 9))
						* CFrame.Angles(rng:NextNumber(-0.6, 0.6), rng:NextNumber(0, 6), rng:NextNumber(-0.6, 0.6)), cliff:Lerp(WHITE, rng:NextNumber(0, 0.12)), made[3])
				end
			end
			if k >= 1 then
				for _ = 1, if k == 5 then 5 else 1 do
					local at = v3(x + side * (if k == 5 then rng:NextNumber(-30, 26) else 1), top - 1.6, near - rng:NextNumber(0.1, 0.9) * len)
					local yaw = CFrame.new(at) * CFrame.Angles(0, rng:NextNumber(0, 6), 0)
					local dice = rng:NextNumber()
					if zone.theme == "ice" then
						pine(rng, yaw, rng:NextNumber(0.8, 1.2))
					elseif zone.theme == "cosmic" or zone.theme == "lava" then
						prop(rng, zone.theme, at)
					elseif zone.theme == "desert" or zone.theme == "bones" then
						if dice < 0.4 then palm(rng, yaw, rng:NextNumber(0.8, 1.1)) else rock(rng, at + v3(0, 1, 0), rng:NextNumber(4, 7), zone.rock, made[3]) end
					elseif dice < 0.4 then
						pine(rng, yaw, rng:NextNumber(0.9, 1.35))
					elseif dice < 0.5 then
						palm(rng, yaw, rng:NextNumber(0.8, 1.1))
					else
						leafy(rng, yaw, rng:NextNumber(0.8, 1.25))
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
			ghost(v3(0.12, 19, 19), CFrame.new(n * 26, y + 0.05, mid + n * 14) * UPRIGHT, rgb(62, 84, 78), M.Glass, TUBE)
			for q = 0, 3 do
				ghost(v3(0.16, 3, 3), CFrame.new(n * 26 + math.cos(q * 1.7) * 5, y + 0.1, mid + n * 14 + math.sin(q * 1.7) * 5) * UPRIGHT, rgb(88, 116, 56), M.LeafyGrass, TUBE)
			end
		end
	elseif zone.theme == "lava" then -- glowing cracks
		for _ = 1, 9 do
			local at = v3(rng:NextNumber(-42, 42), y + 0.04, near - rng:NextNumber(0.1, 0.9) * len)
			local turn = rng:NextNumber(0, 6)
			for q = 1, 6 do
				turn += rng:NextNumber(-0.8, 0.8)
				local step = v3(math.cos(turn), 0, math.sin(turn)) * rng:NextNumber(1.6, 3)
				if math.abs(at.X + step.X) < half and at.Z + step.Z < near - 1 and at.Z + step.Z > far + 1 then
					local wide = 0.62 - math.abs(q - 3.5) * 0.14
					local cf = CFrame.lookAt(at + step / 2, at + step)
					ghost(v3(wide * 2.4, 0.08, step.Magnitude + 0.3), cf, rgb(150, 52, 24), M.CrackedLava)
					ghost(v3(wide, 0.12, step.Magnitude + 0.2), cf, rgb(255, 120, 36), NEON)
					at += step
				end
			end
		end
	elseif zone.theme == "cosmic" then -- star tiles
		for q = 0, 25 do
			ghost(v3(1.1, 0.12, 1.1), CFrame.new(rng:NextNumber(-44, 44), y + 0.05, near - rng:NextNumber(0.03, 0.97) * len) * CFrame.Angles(0, q, 0), rgb(150, 130, 230):Lerp(rgb(120, 200, 230), q % 3 / 2), NEON)
		end
	end
	local petals = { rgb(196, 92, 110), rgb(236, 232, 222), rgb(140, 116, 186), rgb(222, 160, 70) }
	for n = 1, 16 do
		local cf = CFrame.new(rng:NextNumber(-44, 44), y, near - rng:NextNumber(0.05, 0.95) * len) * CFrame.Angles(0, n, 0)
		if zone.theme == "grass" or zone.theme == "meadow" then
			flower(cf, petals[n % 4 + 1])
		elseif zone.theme == "swamp" then
			fern(cf, 1.3)
		elseif n % 3 == 0 then
			ghost(v3(1.6, 0.9, 1.2) * rng:NextNumber(0.6, 1.4), cf * CFrame.new(0, 0.15, 0) * CFrame.Angles(rng:NextNumber(-0.4, 0.4), 0, rng:NextNumber(-0.4, 0.4)), zone.rock, made[3])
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
		local c = if i % 2 == 0 then color:Lerp(rgb(90, 80, 70), 0.3) else CREAM
		part(decor, v3(2.2, 0.6, 9), cf * CFrame.new((i - 3) * 2.2, 9.7, -0.3) * CFrame.Angles(-0.2, 0, 0), c, M.Fabric)
		part(decor, v3(2.2, 1.7, 0.4), cf * CFrame.new((i - 3) * 2.2, 8, -4.75), c, M.Fabric)
	end
	local sign = board(cf * CFrame.new(0, 13, -2), 15, 4, color:Lerp(rgb(30, 24, 50), 0.4), GOLD)
	write(sign, title, WHITE, UDim2.fromScale(0.04, 0.1), UDim2.fromScale(0.92, 0.8))
	prompt(counter, "Open", title, opens)
end

local function buildPlot(index: number, center: Vector3)
	local w, l = Config.PlotSize.X, Config.PlotSize.Z
	local fence: { BasePart } = {}
	for n = 0, 6 do -- trampled earth
		local r = 7 + n % 3 * 3
		ghost(v3(0.1, r, r * 0.7), CFrame.new(center + v3((n % 3 - 1) * w * 0.27, 0.02 + n * 0.006, (n - 3) * l * 0.12)) * CFrame.Angles(0, n, 0) * UPRIGHT, rgb(112, 110, 66), M.Ground, TUBE)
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
	part(solid, v3(half * 2, 44, depth), CFrame.new(0, y - 22 - 2.5, mid), rgb(112, 98, 82), M.Rock)
	part(solid, v3(half * 2, 2.5, depth), CFrame.new(0, y - 1.25, mid), rgb(98, 122, 60), M.Grass)
	for n = 0, 13 do -- worn paths and longer grass
		local r = rng:NextNumber(12, 30)
		ghost(v3(0.1, r, r * 0.65), CFrame.new(rng:NextNumber(-half + 16, half - 16), y - 0.03 + n * 0.005, front + rng:NextNumber(20, 78)) * CFrame.Angles(0, rng:NextNumber(0, 6), 0) * UPRIGHT,
			if n % 3 == 0 then rgb(114, 112, 68) else rgb(86, 110, 54), if n % 3 == 0 then M.Ground else M.LeafyGrass, TUBE)
	end
	for i = 0, 15 do -- broken rock over the front edge
		part(decor, v3(rng:NextNumber(5, 9), rng:NextNumber(4, 8), 3), CFrame.new(-50 + i * 6.7, y - 4.6, front) * CFrame.Angles(0, 0, rng:NextNumber(-0.15, 0.15)), rgb(112, 98, 82):Lerp(BLACK, rng:NextNumber(0, 0.2)), M.Rock)
	end

	-- the throw line: glowing stripe, court markings and a low curb
	local lane = Config.LaneHalf
	part(decor, v3(lane * 2, 0.2, 2.4), CFrame.new(0, y + 0.08, Config.LineZ - 4.6), rgb(255, 150, 40), NEON)
	ghost(v3(lane * 2, 0.16, 12), CFrame.new(0, y + 0.03, Config.LineZ + 3), rgb(178, 128, 80), M.WoodPlanks)
	for i = 0, 11 do
		ghost(v3(0.25, 0.18, 12), CFrame.new(-44 + i * 8, y + 0.03, Config.LineZ + 3), rgb(140, 98, 60), M.Wood)
	end
	for i = 0, 23 do -- wooden curb, low enough to see over
		part(solid, v3(4, 0.4, 0.8), CFrame.new(-46 + i * 4, y + 0.2, front + 0.4), if i % 2 == 0 then WOOD else DARKWOOD, M.Wood)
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
		local wide = if k == 2 then 60 else 16
		local function wall(size: Vector3, at: Vector3, inward: Vector3)
			local long = math.max(size.X, size.Z)
			local along = if size.X > size.Z then v3(1, 0, 0) else v3(0, 0, 1)
			local thick = v3(1, 1, 1) - along
			local pieces = math.floor(long / 24)
			for n = 0, pieces - 1 do
				local jut, up = rng:NextNumber(-1.2, 2.2), rng:NextNumber(-1.6, 1.2)
				local mid2 = at + along * ((n + 0.5) / pieces - 0.5) * long
				local rockColor = rgb(120, 106, 90):Lerp(BLACK, rng:NextNumber(0, 0.2))
				part(solid, size * thick + along * (long / pieces + 0.1) + v3(math.abs(inward.X), 0, math.abs(inward.Z)) * jut * 2 + v3(0, up, 0), CFrame.new(mid2 + v3(0, up / 2, 0)), rockColor, M.Rock)
				part(solid, size * v3(thick.X, 0, thick.Z) + along * (long / pieces + 0.12) + v3(math.abs(inward.X), 0, math.abs(inward.Z)) * (jut * 2 + 0.8) + v3(0, 1.7, 0), CFrame.new(mid2.X, topY + up - 0.85, mid2.Z), GRASS:Lerp(rgb(104, 122, 62), rng:NextNumber()), M.Grass)
			end
			for n = 1, math.floor(long / 13) do
				local face = at + inward * (wide / 2 + rng:NextNumber(-0.5, 1)) + along * rng:NextNumber(-0.48, 0.48) * long
				local r = rng:NextNumber(3, 7)
				part(decor, v3(r, r * 1.2, r * 1.3), CFrame.new(face.X, topY - rng:NextNumber(3, 11), face.Z) * CFrame.Angles(rng:NextNumber(-0.6, 0.6), n, rng:NextNumber(-0.6, 0.6)), rgb(120, 106, 90):Lerp(WHITE, rng:NextNumber(0, 0.12)), M.Rock)
				if n % 2 == 1 and k > 0 then
					local spot = at + along * rng:NextNumber(-0.47, 0.47) * long + inward * rng:NextNumber(-0.25, 0.2) * wide
					local yaw = CFrame.new(spot.X, topY - 1.5, spot.Z) * CFrame.Angles(0, n, 0)
					if n % 3 == 0 then pine(rng, yaw, rng:NextNumber(0.9, 1.4)) elseif n % 5 == 0 then palm(rng, yaw, 1.1) else leafy(rng, yaw, rng:NextNumber(0.85, 1.25)) end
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
	spawn.Color = STONE
	spawn.Material = M.Slate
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
	part(solid, v3(330, 60, 30), CFrame.new(0, top - 14, far - 15), rgb(66, 60, 72), M.Slate)
	part(decor, v3(330, 3, 31), CFrame.new(0, top + 16, far - 15), rgb(84, 78, 104), M.Slate)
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
