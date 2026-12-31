--!strict
-- Builds the whole blocky valley from code. Returns circles that dinos must walk around.
-- "Solid" blocks throws on the server; "Decor" is the pretty stuff.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local MapBuilder = {}
export type Obstacle = { pos: Vector3, radius: number }

local rgb = Color3.fromRGB
local v3 = Vector3.new
local PI = math.pi
local WOOD, DARKWOOD, PALEWOOD = rgb(176, 120, 72), rgb(120, 78, 48), rgb(214, 164, 108)
local GRASS, GRASS2 = rgb(112, 200, 84), rgb(124, 212, 94)
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local CREAM, RED, GOLD = rgb(245, 235, 215), rgb(215, 70, 62), rgb(255, 205, 60)
local NEON = Enum.Material.Neon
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

local function hill(rng: Random, base: Vector3, w: number, layers: number, a: number)
	for j = 0, layers - 1 do
		local lw = w * (1 - j * 0.15)
		local cf = CFrame.new(base + v3(0, j * 15, 0)) * CFrame.Angles(0, a + j * 0.12, 0)
		local snow = j == layers - 1 and layers >= 5
		local stone = rgb(152, 118, 86):Lerp(rgb(140, 146, 168), j * 0.2)
		part(solid, v3(lw, 12, lw), cf * CFrame.new(0, 6, 0), stone)
		part(decor, v3(lw + 0.6, 1.6, lw + 0.6), cf * CFrame.new(0, 4.5, 0), stone:Lerp(BLACK, 0.1)) -- strata
		local cap = if snow then rgb(250, 252, 255) else GRASS:Lerp(rgb(80, 160, 100), j * 0.16)
		part(solid, v3(lw + 3, 3.4, lw + 3), cf * CFrame.new(0, 13.4, 0), cap)
		for k = 0, 3 do -- grass dripping over the edge
			local side = CFrame.Angles(0, k * PI / 2, 0) * CFrame.new(rng:NextNumber(-0.3, 0.3) * lw, 10.6, lw / 2 + 0.7)
			part(decor, v3(lw * 0.24, 4, 1.4), cf * side, cap:Lerp(BLACK, 0.05))
		end
	end
	if layers <= 4 then -- little trees on top
		local topY = layers * 15
		for k = -1, 1, 2 do
			pine(rng, CFrame.new(base + v3(k * w * 0.18, topY, k * w * 0.1)), 1.1)
		end
	end
end

-- ------------------------------------------------------------------ lookout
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

local function buildDeck()
	local y, z = Config.DeckY, Config.DeckZ
	for i = 0, 17 do -- planks with nails
		local x = -42.5 + i * 5
		part(solid, v3(4.9, 1.4, 44), CFrame.new(x, y - 0.7, z), if i % 3 == 0 then WOOD elseif i % 3 == 1 then WOOD:Lerp(DARKWOOD, 0.2) else WOOD:Lerp(PALEWOOD, 0.3))
		for dz = -20, 20, 40 do
			ghost(v3(0.4, 0.06, 0.4), CFrame.new(x, y + 0.01, z + dz), rgb(90, 88, 100))
		end
	end
	part(solid, v3(91, 2.4, 1.4), CFrame.new(0, y - 1.6, z - 22), DARKWOOD)
	part(solid, v3(91, 2.4, 1.4), CFrame.new(0, y - 1.6, z + 21.4), DARKWOOD)
	-- stilts, feet and cross braces
	for x = -40, 40, 20 do
		for dz = -19, 19, 38 do
			part(solid, v3(3, y - 1, 3), CFrame.new(x, (y - 1) / 2, z + dz), DARKWOOD)
			part(solid, v3(4.6, 2.4, 4.6), CFrame.new(x, 1.2, z + dz), rgb(150, 155, 170))
			part(decor, v3(3.4, 1, 3.4), CFrame.new(x, y * 0.6, z + dz), PALEWOOD)
			if x < 40 then
				for r = -1, 1, 2 do
					part(decor, v3(27, 1.2, 0.8), CFrame.new(x + 10, y / 2, z + dz + r * 0.5) * CFrame.Angles(0, 0, r * 0.82), WOOD)
				end
			end
		end
	end
	-- railing: low, so nobody's throw gets blocked
	local function rail(a: Vector3, b: Vector3)
		local mid, len = (a + b) / 2, (a - b).Magnitude
		part(solid, v3(1, 0.5, len), CFrame.lookAt(mid + v3(0, 1.4, 0), b + v3(0, 1.4, 0)), PALEWOOD)
		part(solid, v3(0.5, 0.4, len), CFrame.lookAt(mid + v3(0, 0.7, 0), b + v3(0, 0.7, 0)), DARKWOOD)
		local n = math.floor(len / 8)
		for i = 0, n do
			local p = a:Lerp(b, i / n)
			part(solid, v3(1.1, 1.7, 1.1), CFrame.new(p + v3(0, 0.85, 0)), DARKWOOD)
			part(solid, v3(1.4, 0.3, 1.4), CFrame.new(p + v3(0, 1.8, 0)), RED)
		end
	end
	rail(v3(-44, y, z - 21.5), v3(44, y, z - 21.5))
	rail(v3(-44, y, z + 21.5), v3(30, y, z + 21.5))
	rail(v3(-44, y, z - 21.5), v3(-44, y, z + 21.5))
	rail(v3(44, y, z - 21.5), v3(44, y, z + 21.5))
	-- ramp down the back, with treads
	local len = 70
	local drop = math.asin(y / len)
	local run = len * math.cos(drop)
	local ramp = CFrame.new(37, y / 2 - 0.6, z + 22 + run / 2) * CFrame.Angles(drop, 0, 0)
	part(solid, v3(13, 1.2, len + 1), ramp, WOOD)
	for i = -8, 8 do
		ghost(v3(12, 0.25, 0.7), ramp * CFrame.new(0, 0.65, i * 4), DARKWOOD)
	end
	for side = -1, 1, 2 do
		part(solid, v3(0.8, 0.6, len), ramp * CFrame.new(side * 6.4, 2.6, 0), PALEWOOD)
		for i = -4, 4 do
			part(solid, v3(0.8, 2.6, 0.8), ramp * CFrame.new(side * 6.4, 1.3, i * 8), DARKWOOD)
		end
	end

	-- huts at both ends with striped tile roofs
	for side = -1, 1, 2 do
		local cx = side * 33
		for dx = -8, 8, 16 do
			for dz = 0, 14, 14 do
				if not (side == 1 and dz == 14) then
					part(solid, v3(1.3, 12, 1.3), CFrame.new(cx + dx, y + 6, z + dz), DARKWOOD)
					part(solid, v3(2, 1, 2), CFrame.new(cx + dx, y + 0.5, z + dz), PALEWOOD)
				end
			end
		end
		part(solid, v3(20, 1.2, 18), CFrame.new(cx, y + 12.2, z + 7), DARKWOOD)
		for i = 0, 4 do
			local color = if i % 2 == 0 then RED else CREAM
			part(solid, v3(23 - i * 4.4, 1.5, 21 - i * 3.8), CFrame.new(cx, y + 13.4 + i * 1.5, z + 7), color)
		end
		for i = -3, 3 do -- awning flaps
			part(decor, v3(3, 1.8, 0.4), CFrame.new(cx + i * 3.2, y + 12.1, z - 3.2) * CFrame.Angles(0.15, 0, 0), if i % 2 == 0 then RED else CREAM)
		end
		lantern(v3(cx, y + 9.4, z + 2))
		-- flag
		part(solid, v3(14, 0.7, 0.7), CFrame.new(cx, y + 26, z + 7) * UPRIGHT, rgb(230, 230, 235), nil, TUBE)
		part(solid, v3(1.3, 1.3, 1.3), CFrame.new(cx, y + 33.4, z + 7), GOLD)
		for i = 0, 4 do
			local f = ghost(v3(1.6, 4, 0.3), CFrame.new(cx + 1.1 + i * 1.6, y + 30.6, z + 7), if i % 2 == 0 then GOLD else rgb(255, 120, 60))
			f:SetAttribute("FlagIndex", i)
			CollectionService:AddTag(f, "Flag")
		end
	end
	-- crates with frames
	for _, c in { v3(-14, 0, 12), v3(-9, 0, 15), v3(16, 0, 14) } do
		local cf = CFrame.new(c.X, y + 2, z + c.Z) * CFrame.Angles(0, c.X, 0)
		part(solid, v3(3.8, 3.8, 3.8), cf, PALEWOOD)
		for sx = -1, 1, 2 do
			for sz = -1, 1, 2 do
				part(decor, v3(0.7, 4.1, 0.7), cf * CFrame.new(sx * 1.75, 0, sz * 1.75), DARKWOOD)
			end
			part(decor, v3(4.1, 0.7, 4.1), cf * CFrame.new(0, sx * 1.72, 0), WOOD)
			part(decor, v3(4.6, 0.5, 0.3), cf * CFrame.new(0, 0, sx * 1.85) * CFrame.Angles(0, 0, sx * 0.7), WOOD)
		end
	end
	-- barrels of spare basketballs
	for side = -1, 1, 2 do
		local barrel = CFrame.new(side * 20, y + 1.9, z + 13)
		part(solid, v3(3.8, 3.2, 3.2), barrel * UPRIGHT, WOOD, nil, TUBE)
		for i = -1, 1, 2 do
			part(decor, v3(0.35, 3.4, 3.4), barrel * CFrame.new(0, i * 1.1, 0) * UPRIGHT, rgb(90, 92, 105), nil, TUBE)
		end
		for i = 0, 3 do
			local top = if i == 3 then v3(0, 3, 0) else v3(math.cos(i * 2.1) * 0.85, 2.1, math.sin(i * 2.1) * 0.85)
			spareBall(barrel * CFrame.new(top) * CFrame.Angles(i, i * 2, 0), 0.8, if i == 1 then rgb(90, 180, 255) elseif i == 2 then rgb(255, 115, 185) else BALL)
		end
	end
	-- painted court: centre circle, half line and keys
	for i = 0, 27 do
		local a = i / 28 * 2 * PI
		ghost(v3(2.1, 0.06, 0.45), CFrame.new(math.cos(a) * 9, y + 0.03, z - 12 + math.sin(a) * 9) * CFrame.Angles(0, -a + PI / 2, 0), WHITE)
	end
	for side = -1, 1, 2 do
		ghost(v3(15, 0.06, 0.45), CFrame.new(side * 17, y + 0.03, z - 12), WHITE)
	end

	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Size = v3(12, 0.4, 12)
	spawn.CFrame = CFrame.new(0, y + 0.2, z - 12)
	spawn.Color = GOLD
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.Parent = solid
	-- three-toed dino footprint on the spawn
	local foot = CFrame.new(0, y + 0.45, z - 12)
	ghost(v3(3, 0.1, 2.8), foot * CFrame.new(0, 0, 1.6), CREAM)
	for i = -1, 1 do
		local toe = foot * CFrame.new(i * 1.5, 0, 0.6) * CFrame.Angles(0, -i * 0.45, 0)
		ghost(v3(1.2, 0.1, 3.4), toe * CFrame.new(0, 0, -1.6), CREAM)
		ghost(v3(0.6, 0.12, 0.8), toe * CFrame.new(0, 0, -3.6), rgb(120, 78, 48))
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

local function buildCourt(center: Vector3)
	local w, l = 74, 50
	ghost(v3(w + 6, 0.12, l + 6), CFrame.new(center + v3(0, 0.03, 0)), rgb(70, 130, 220))
	for i = 0, 9 do
		ghost(v3(w / 10, 0.12, l), CFrame.new(center + v3((i - 4.5) * w / 10, 0.09, 0)), if i % 2 == 0 then rgb(236, 176, 108) else rgb(226, 162, 94))
	end
	local function line(x: number, z: number, sx: number, sz: number)
		ghost(v3(sx, 0.12, sz), CFrame.new(center + v3(x, 0.15, z)), WHITE)
	end
	line(0, l / 2, w, 0.8)
	line(0, -l / 2, w, 0.8)
	line(w / 2, 0, 0.8, l)
	line(-w / 2, 0, 0.8, l)
	-- key and three-point arc under the hoop
	ghost(v3(18, 0.12, 20), CFrame.new(center + v3(0, 0.13, -l / 2 + 10)), rgb(225, 85, 75))
	line(-9, -l / 2 + 10, 0.7, 20)
	line(9, -l / 2 + 10, 0.7, 20)
	line(0, -l / 2 + 20, 18.7, 0.7)
	for i = 0, 22 do
		local a = i / 22 * PI
		ghost(v3(4.2, 0.12, 0.8), CFrame.new(center + v3(math.cos(a) * 29, 0.17, -l / 2 + 4 + math.sin(a) * 29)) * CFrame.Angles(0, -a + PI / 2, 0), WHITE)
	end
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

local function fence(a: Vector3, b: Vector3)
	local len = (b - a).Magnitude
	local n = math.floor(len / 7)
	for i = 0, n do
		local p = a:Lerp(b, i / n)
		part(decor, v3(0.9, 4, 0.9), CFrame.new(p + v3(0, 2, 0)), CREAM)
		part(decor, v3(1.2, 0.4, 1.2), CFrame.new(p + v3(0, 4.1, 0)), WHITE)
	end
	for _, h in { 1.5, 3 } do
		part(decor, v3(0.45, 0.7, len), CFrame.lookAt((a + b) / 2 + v3(0, h, 0), b + v3(0, h, 0)), CREAM)
	end
end

local function buildPond(pond: Vector3)
	local function disc(w: number, y: number, color: Color3, offset: Vector3?)
		local d = part(decor, v3(0.2, w, w), CFrame.new(pond + v3(0, y, 0) + (offset or Vector3.zero)) * UPRIGHT, color, nil, TUBE)
		d.CanCollide = false
		d.CastShadow = false
	end
	disc(62, 0.06, rgb(225, 200, 130))
	disc(58, 0.12, rgb(242, 222, 155))
	disc(53, 0.18, rgb(95, 200, 250))
	disc(42, 0.24, rgb(72, 180, 242), v3(1, 0, -1))
	disc(26, 0.3, rgb(56, 160, 230), v3(2, 0, -2))
	for i = 1, 7 do
		local a = i * 0.95
		local cf = CFrame.new(pond + v3(math.cos(a) * (11 + i % 3 * 4), 0.48, math.sin(a) * (11 + i % 3 * 4))) * CFrame.Angles(0, a, 0)
		ghost(v3(0.2, 4.4, 4.4), cf * UPRIGHT, rgb(70, 175, 80), nil, TUBE)
		if i % 2 == 0 then
			for r = 0, 1 do
				ghost(v3(1.7, 0.5, 1.7), cf * CFrame.new(0, 0.3 + r * 0.03, 0) * CFrame.Angles(0, r * PI / 4, 0), rgb(255, 160, 205))
			end
			ghost(v3(0.7, 0.8, 0.7), cf * CFrame.new(0, 0.5, 0), GOLD)
		end
	end
	for i = 0, 15 do -- reeds and shore stones
		local a = i / 16 * PI * 2 + (i % 3) * 0.08
		local p = pond + v3(math.cos(a) * 28, 0, math.sin(a) * 28)
		if i % 2 == 0 then
			for k = 0, 2 do
				local hgt = 4 + k * 1.1
				local r = p + v3(k * 0.7 - 0.7, 0, (k % 2) * 0.8)
				sway(ghost(v3(0.3, hgt, 0.3), CFrame.new(r + v3(0, hgt / 2, 0)), rgb(90, 165, 75)), 0.06)
				sway(ghost(v3(0.65, 1.5, 0.65), CFrame.new(r + v3(0, hgt, 0)), rgb(125, 78, 48)), 0.06)
			end
		else
			part(decor, v3(2.4, 1.6, 2), CFrame.new(p + v3(0, 0.6, 0)) * CFrame.Angles(0, i, 0), rgb(160, 165, 180))
		end
	end
	-- little fishing pier
	local pier = CFrame.new(pond) * CFrame.Angles(0, 0.5, 0) * CFrame.new(0, 0, 22)
	for i = 0, 7 do
		part(decor, v3(6, 0.5, 1.8), pier * CFrame.new(0, 1.6, 6 - i * 2), if i % 2 == 0 then WOOD else PALEWOOD)
	end
	for sx = -1, 1, 2 do
		for sz = 0, 1 do
			part(decor, v3(0.9, 3.4, 0.9), pier * CFrame.new(sx * 2.8, 1.3, 5 - sz * 12), DARKWOOD)
		end
	end
	table.insert(obstacles, { pos = pond, radius = 36 })
end

function MapBuilder.build(): { Obstacle }
	local map = workspace:WaitForChild("Map")
	solid = Instance.new("Folder")
	solid.Name = "Solid"
	decor = Instance.new("Folder")
	decor.Name = "Decor"
	local rng = Random.new(2024)
	local f = Config.Field

	-- checkerboard baseplate, because Roblox
	part(solid, v3(900, 8, 900), CFrame.new(0, -4.05, 0), GRASS)
	for x = -11, 11 do
		for z = -11, 11 do
			if (x + z) % 2 == 0 then
				local tile = part(decor, v3(40, 0.1, 40), CFrame.new(x * 40, -0.05, z * 40), GRASS2)
				tile.CastShadow = false
			end
		end
	end

	buildDeck()
	buildBarn(v3(-140, 0, -170))
	buildWindmill(v3(150, 0, -190))
	buildPond(v3(-70, 0, -40))
	buildVolcano(rng, v3(20, 0, -430))
	buildCourt(v3(62, 0, 5))
	buildHoop(v3(62, 0, -22), 1.25, rgb(225, 70, 70))
	buildHoop(v3(-20, 0, -150), 1.7, rgb(80, 130, 235))
	buildHoop(v3(-165, 0, 40), 1.3, rgb(160, 90, 225))
	buildHoop(v3(185, 0, -70), 1.4, rgb(60, 180, 110))
	table.insert(obstacles, { pos = v3(62, 0, 5), radius = 46 })
	nest(v3(-35, 0, 60), 1.3, rgb(120, 200, 110))
	nest(v3(130, 0, 70), 1.2, rgb(255, 140, 90))
	nest(v3(-120, 0, -85), 1.5, rgb(130, 140, 255))
	nest(v3(70, 0, -150), 1.6, rgb(240, 110, 180))
	-- dirt path winding from the lookout to the barn
	for i = 0, 26 do
		local t = i / 26
		local p = v3(10, 0, 175):Lerp(v3(-138, 0, -138), t) + v3(math.sin(t * 7) * 26 * (1 - t * 0.5), 0, 0)
		ghost(v3(9 - i % 3, 0.12, 11), CFrame.new(p + v3(0, 0.04 + (i % 2) * 0.03, 0)) * CFrame.Angles(0, t * 5, 0), if i % 2 == 0 then rgb(215, 178, 122) else rgb(204, 166, 110))
	end
	fence(v3(-185, 0, -140), v3(-160, 0, -118))
	fence(v3(-116, 0, -122), v3(-88, 0, -146))
	fence(v3(118, 0, -160), v3(136, 0, -148))
	fence(v3(164, 0, -148), v3(186, 0, -162))

	-- stepped hills all around the valley
	for i = 0, 43 do
		local a = i / 44 * PI * 2
		local r = 355 + rng:NextNumber(-10, 25)
		hill(rng, v3(math.cos(a) * r, 0, math.sin(a) * r + 20), rng:NextNumber(60, 92), rng:NextInteger(3, 6), a)
	end

	for _ = 1, 75 do
		local pos = v3(rng:NextNumber(f.minX - 40, f.maxX + 40), 0, rng:NextNumber(f.minZ - 25, f.maxZ + 20))
		if free(pos, 9) then
			local yaw = CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
			local s = rng:NextNumber(0.8, 1.35)
			local kind = rng:NextNumber()
			if kind < 0.4 then
				palm(rng, yaw, s)
			elseif kind < 0.65 then
				pine(rng, yaw, s)
			else
				leafy(rng, yaw, s)
			end
			table.insert(obstacles, { pos = pos, radius = 5 })
		end
	end
	for _ = 1, 26 do
		local pos = v3(rng:NextNumber(f.minX, f.maxX), 0, rng:NextNumber(f.minZ, f.maxZ))
		if free(pos, 8) then
			local s = rng:NextNumber(3, 6.5)
			rock(rng, pos, s)
			table.insert(obstacles, { pos = pos, radius = s * 1.1 })
		end
	end
	local caps = { rgb(235, 65, 70), rgb(160, 95, 230), rgb(70, 150, 240) }
	for i = 1, 14 do
		local pos = v3(rng:NextNumber(f.minX, f.maxX), 0, rng:NextNumber(f.minZ, f.maxZ))
		if free(pos, 6) then
			mushroom(pos, rng:NextNumber(0.8, 1.6), caps[if i % 4 == 0 then 2 elseif i % 7 == 0 then 3 else 1])
			table.insert(obstacles, { pos = pos, radius = 4 })
		end
	end
	-- flowers, tufts and bushes
	local petals = { rgb(255, 110, 130), rgb(255, 215, 80), rgb(255, 255, 255), rgb(170, 130, 255) }
	for i = 1, 130 do
		local pos = v3(rng:NextNumber(f.minX, f.maxX), 0, rng:NextNumber(f.minZ, 170))
		local cf = CFrame.new(pos) * CFrame.Angles(0, i, 0)
		if i % 5 == 0 then
			fern(cf, 1.3 + (i % 4) * 0.35)
		elseif i % 3 ~= 0 then
			ghost(v3(0.25, 1.6, 0.25), cf * CFrame.new(0, 0.8, 0), rgb(75, 165, 65))
			ghost(v3(0.9, 0.12, 0.35), cf * CFrame.new(0.3, 0.5, 0) * CFrame.Angles(0, 0, 0.4), rgb(90, 185, 75))
			local top = cf * CFrame.new(0, 1.65, 0) * CFrame.Angles(0.35, 0, 0)
			sway(ghost(v3(1.3, 0.22, 0.5), top, petals[i % 4 + 1]), 0.12)
			sway(ghost(v3(0.5, 0.22, 1.3), top, petals[i % 4 + 1]), 0.12)
			sway(ghost(v3(0.5, 0.42, 0.5), top, if i % 4 == 1 then rgb(255, 150, 60) else GOLD), 0.12)
		else
			for k = -1, 1 do
				ghost(v3(0.35, 1.7 - math.abs(k) * 0.5, 0.35), cf * CFrame.new(k * 0.45, 0.7, 0) * CFrame.Angles(0, 0, -k * 0.35), GRASS:Lerp(rgb(50, 140, 50), 0.35 + k * 0.12))
			end
		end
	end

	-- dinos may play on the court, it only had to stay clear of trees
	for i, o in obstacles do
		if o.radius == 46 then
			table.remove(obstacles, i)
			break
		end
	end

	-- invisible walls
	for _, w in { { v3(4, 200, 700), v3(-300, 100, 20) }, { v3(4, 200, 700), v3(300, 100, 20) }, { v3(640, 200, 4), v3(0, 100, -300) }, { v3(640, 200, 4), v3(0, 100, 318) } } do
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
