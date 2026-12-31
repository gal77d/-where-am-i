--!strict
-- Builds the whole blocky valley from code. Returns circles that animals must walk around.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local MapBuilder = {}
export type Obstacle = { pos: Vector3, radius: number }

local rgb = Color3.fromRGB
local v3 = Vector3.new
local WOOD, DARKWOOD = rgb(176, 120, 72), rgb(120, 78, 48)
local GRASS, GRASS2 = rgb(112, 200, 84), rgb(124, 212, 94)

local solid: Folder
local decor: Folder
local obstacles: { Obstacle } = {}

local function part(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function sway(p: BasePart, amount: number)
	p:SetAttribute("Sway", amount)
	CollectionService:AddTag(p, "Sway")
end

local function tree(rng: Random, pos: Vector3, s: number)
	local yaw = CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
	part(solid, v3(2.2, 9, 2.2) * s, yaw * CFrame.new(0, 4.5 * s, 0), DARKWOOD)
	if rng:NextNumber() < 0.5 then
		-- pine: stacked shrinking slabs
		local green = rgb(50, 140 + rng:NextInteger(0, 25), 80)
		for i = 0, 3 do
			local w = (11 - i * 2.6) * s
			sway(part(decor, v3(w, 3 * s, w), yaw * CFrame.new(0, (7 + i * 2.9) * s, 0) * CFrame.Angles(0, i * 0.35, 0),
				green:Lerp(rgb(190, 255, 150), i * 0.09)), 0.02 + i * 0.012)
		end
	else
		-- round-ish tree: three chubby cubes
		local palette = { rgb(85, 185, 70), rgb(105, 200, 75), rgb(255, 165, 200), rgb(250, 180, 70) }
		local c = palette[if rng:NextNumber() < 0.75 then rng:NextInteger(1, 2) else rng:NextInteger(3, 4)]
		sway(part(decor, v3(9, 6, 9) * s, yaw * CFrame.new(0, 10.5 * s, 0), c), 0.025)
		sway(part(decor, v3(6.5, 4.5, 6.5) * s, yaw * CFrame.new(0.6 * s, 14.6 * s, 0) * CFrame.Angles(0, 0.5, 0), c:Lerp(Color3.new(1, 1, 1), 0.12)), 0.04)
		sway(part(decor, v3(4.5, 4, 4.5) * s, yaw * CFrame.new(4.6 * s, 9.5 * s, 2 * s) * CFrame.Angles(0, 0.3, 0), c:Lerp(Color3.new(0, 0, 0), 0.08)), 0.035)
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

local function buildDeck()
	local y, z = Config.DeckY, Config.DeckZ
	-- planks
	for i = 0, 17 do
		part(solid, v3(4.9, 1.4, 44), CFrame.new(-42.5 + i * 5, y - 0.7, z), if i % 2 == 0 then WOOD else WOOD:Lerp(DARKWOOD, 0.18))
	end
	-- stilts
	for x = -40, 40, 20 do
		for dz = -19, 19, 38 do
			part(solid, v3(3, y - 1, 3), CFrame.new(x, (y - 1) / 2, z + dz), DARKWOOD)
		end
	end
	-- railing: posts and one low bar so nobody's shot gets blocked
	local function rail(a: Vector3, b: Vector3)
		local mid, len = (a + b) / 2, (a - b).Magnitude
		part(solid, v3(0.8, 0.8, len), CFrame.lookAt(mid + v3(0, 1.3, 0), b + v3(0, 1.3, 0)), DARKWOOD)
		local n = math.floor(len / 8)
		for i = 0, n do
			part(solid, v3(1, 1.8, 1), CFrame.new(a:Lerp(b, i / n) + v3(0, 0.9, 0)), DARKWOOD)
		end
	end
	rail(v3(-44, y, z - 21.5), v3(44, y, z - 21.5))
	rail(v3(-44, y, z + 21.5), v3(30, y, z + 21.5))
	rail(v3(-44, y, z - 21.5), v3(-44, y, z + 21.5))
	rail(v3(44, y, z - 21.5), v3(44, y, z + 21.5))
	-- ramp down the back
	local len = 70
	local drop = math.asin(y / len)
	local run = len * math.cos(drop)
	part(solid, v3(13, 1.2, len + 1), CFrame.new(37, y / 2 - 0.6, z + 22 + run / 2) * CFrame.Angles(drop, 0, 0), WOOD)

	-- roofed huts at both ends
	for side = -1, 1, 2 do
		local cx = side * 33
		for dx = -8, 8, 16 do
			for dz = 0, 14, 14 do
				if not (side == 1 and dz == 14) then
					part(solid, v3(1.2, 12, 1.2), CFrame.new(cx + dx, y + 6, z + dz), DARKWOOD)
				end
			end
		end
		for i = 0, 3 do
			part(solid, v3(21 - i * 5, 1.5, 19 - i * 4), CFrame.new(cx, y + 12.7 + i * 1.5, z + 7), if i % 2 == 0 then rgb(225, 75, 65) else rgb(245, 245, 240))
		end
		-- flag
		part(solid, v3(0.6, 14, 0.6), CFrame.new(cx, y + 24, z + 7), rgb(230, 230, 235))
		for i = 0, 4 do
			local f = part(decor, v3(1.6, 4, 0.3), CFrame.new(cx + 1.1 + i * 1.6, y + 28.5, z + 7), if i % 2 == 0 then rgb(255, 205, 60) else rgb(255, 120, 60))
			f:SetAttribute("FlagIndex", i)
			f.CanCollide = false
			CollectionService:AddTag(f, "Flag")
		end
	end
	-- crates to sit on
	for _, c in { v3(-14, 0, 12), v3(-10, 0, 15), v3(16, 0, 14) } do
		part(solid, v3(4, 4, 4), CFrame.new(c.X, y + 2, z + c.Z) * CFrame.Angles(0, c.X, 0), WOOD)
		part(decor, v3(4.2, 0.7, 4.2), CFrame.new(c.X, y + 2, z + c.Z) * CFrame.Angles(0, c.X, 0), DARKWOOD)
	end

	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Size = v3(12, 0.4, 12)
	spawn.CFrame = CFrame.new(0, y + 0.2, z - 12)
	spawn.Color = rgb(255, 205, 60)
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.Parent = solid
end

local function buildWindmill(pos: Vector3)
	for i = 0, 5 do
		local w = 18 - i * 1.7
		part(solid, v3(w, 7, w), CFrame.new(pos + v3(0, 3.5 + i * 7, 0)), if i % 2 == 0 then rgb(245, 235, 215) else rgb(230, 215, 190))
	end
	for i = 0, 2 do
		part(solid, v3(13 - i * 4, 2.5, 13 - i * 4), CFrame.new(pos + v3(0, 43 + i * 2.5, 0)), rgb(210, 80, 70))
	end
	part(solid, v3(5, 9, 0.6), CFrame.new(pos + v3(0, 4.5, 9)), DARKWOOD)
	local hub = CFrame.new(pos + v3(0, 36, 8))
	part(decor, v3(3, 3, 3), hub, DARKWOOD)
	for i = 0, 3 do
		local spin = CFrame.Angles(0, 0, i * math.pi / 2)
		for _, spec in { { v3(1, 20, 0.6), CFrame.new(0, 10, 1), DARKWOOD }, { v3(4, 15, 0.3), CFrame.new(2.2, 12, 1), rgb(250, 250, 245) } } do
			local blade = part(decor, spec[1] :: any, hub * spin * (spec[2] :: any), spec[3] :: any)
			blade.CanCollide = false
			blade:SetAttribute("Hub", hub)
			CollectionService:AddTag(blade, "Windmill")
		end
	end
	table.insert(obstacles, { pos = pos, radius = 16 })
end

local function buildBarn(pos: Vector3)
	local red, white = rgb(205, 60, 55), rgb(245, 240, 235)
	part(solid, v3(34, 18, 26), CFrame.new(pos + v3(0, 9, 0)), red)
	for i = 0, 4 do
		part(solid, v3(36 - i * 7, 3, 28), CFrame.new(pos + v3(0, 19.5 + i * 3, 0)), if i == 4 then white else rgb(95, 75, 80))
	end
	part(solid, v3(12, 13, 0.8), CFrame.new(pos + v3(0, 6.5, 13.2)), white)
	for _, r in { -1, 1 } do
		part(decor, v3(1.4, 16, 0.4), CFrame.new(pos + v3(0, 6.5, 13.8)) * CFrame.Angles(0, 0, r * 0.75), red)
	end
	for i = 0, 2 do
		part(solid, v3(5, 5, 7), CFrame.new(pos + v3(25 + (i % 2) * 6, 2.5 + (if i == 2 then 5 else 0), 4 - i * 3)), rgb(240, 200, 85))
	end
	table.insert(obstacles, { pos = pos, radius = 34 })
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

	-- pond
	local pond = v3(-70, 0, -40)
	for i, r in { 60, 52 } do
		local disc = part(decor, v3(0.2, r, r), CFrame.new(pond + v3(0, 0.02 + i * 0.06, 0)) * CFrame.Angles(0, 0, math.pi / 2),
			if i == 1 then rgb(240, 220, 150) else rgb(75, 185, 245))
		disc.Shape = Enum.PartType.Cylinder
		disc.CanCollide = false
	end
	for i = 1, 6 do
		local a = i * 1.1
		local lily = part(decor, v3(4, 0.2, 4), CFrame.new(pond + v3(math.cos(a) * 15, 0.3, math.sin(a) * 15)) * CFrame.Angles(0, a, 0), rgb(70, 175, 80))
		lily.CanCollide = false
	end
	table.insert(obstacles, { pos = pond, radius = 34 })

	-- stepped hills all around the valley
	for i = 0, 43 do
		local a = i / 44 * math.pi * 2
		local r = 350 + rng:NextNumber(-12, 25)
		local base = v3(math.cos(a) * r, 0, math.sin(a) * r + 20)
		local w = rng:NextNumber(60, 95)
		local layers = rng:NextInteger(3, 6)
		for j = 0, layers - 1 do
			local lw = w * (1 - j * 0.15)
			local c = if j == layers - 1 and layers >= 5 then rgb(250, 252, 255) else GRASS:Lerp(rgb(120, 125, 150), j * 0.16)
			part(solid, v3(lw, 15, lw), CFrame.new(base + v3(0, 7.5 + j * 15, 0)) * CFrame.Angles(0, a + j * 0.12, 0), c)
		end
	end

	-- trees, rocks, giant mushrooms
	for _ = 1, 75 do
		local pos = v3(rng:NextNumber(f.minX - 40, f.maxX + 40), 0, rng:NextNumber(f.minZ - 25, f.maxZ + 20))
		if free(pos, 9) then
			tree(rng, pos, rng:NextNumber(0.8, 1.35))
			table.insert(obstacles, { pos = pos, radius = 5 })
		end
	end
	for _ = 1, 26 do
		local pos = v3(rng:NextNumber(f.minX, f.maxX), 0, rng:NextNumber(f.minZ, f.maxZ))
		if free(pos, 8) then
			local s = rng:NextNumber(3, 6.5)
			local cf = CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, 6), 0)
			part(solid, v3(s * 1.3, s * 0.9, s), cf * CFrame.new(0, s * 0.4, 0), rgb(150, 155, 170))
			part(solid, v3(s * 0.7, s * 0.6, s * 0.7), cf * CFrame.new(s * 0.7, s * 0.25, s * 0.4) * CFrame.Angles(0, 0.6, 0), rgb(130, 135, 152))
			table.insert(obstacles, { pos = pos, radius = s })
		end
	end
	for _ = 1, 12 do
		local pos = v3(rng:NextNumber(f.minX, f.maxX), 0, rng:NextNumber(f.minZ, f.maxZ))
		if free(pos, 6) then
			local s = rng:NextNumber(0.8, 1.6)
			part(solid, v3(1.6, 5, 1.6) * s, CFrame.new(pos + v3(0, 2.5 * s, 0)), rgb(250, 240, 220))
			sway(part(decor, v3(6.5, 2, 6.5) * s, CFrame.new(pos + v3(0, 5.6 * s, 0)), rgb(235, 65, 70)), 0.04)
			sway(part(decor, v3(4.4, 1.4, 4.4) * s, CFrame.new(pos + v3(0, 7.2 * s, 0)), rgb(235, 65, 70)), 0.04)
			for d = 0, 3 do
				sway(part(decor, v3(1.2, 0.2, 1.2) * s, CFrame.new(pos + v3(math.cos(d * 1.57) * 2.65, 6.65, math.sin(d * 1.57) * 2.65) * s), rgb(255, 255, 255)), 0.04)
			end
			table.insert(obstacles, { pos = pos, radius = 4 })
		end
	end
	-- flowers and tufts (purely pretty, bullets and feet pass through)
	local petals = { rgb(255, 110, 130), rgb(255, 215, 80), rgb(255, 255, 255), rgb(170, 130, 255) }
	for i = 1, 150 do
		local pos = v3(rng:NextNumber(f.minX, f.maxX), 0, rng:NextNumber(f.minZ, 170))
		local flower = i % 3 ~= 0
		local p = part(decor, if flower then v3(0.25, 1.6, 0.25) else v3(1.6, 1.4, 0.3),
			CFrame.new(pos + v3(0, 0.7, 0)) * CFrame.Angles(0, i, 0), rgb(75, 165, 65))
		p.CanCollide = false
		p.CanQuery = false
		p.CastShadow = false
		if flower then
			local head = part(decor, v3(0.9, 0.5, 0.9), CFrame.new(pos + v3(0, 1.6, 0)) * CFrame.Angles(0, i, 0), petals[i % 4 + 1])
			head.CanCollide = false
			head.CanQuery = false
			head.CastShadow = false
			sway(head, 0.15)
		end
	end

	-- invisible walls
	for _, w in { { v3(4, 200, 700), v3(-300, 100, 20) }, { v3(4, 200, 700), v3(300, 100, 20) }, { v3(640, 200, 4), v3(0, 100, -300) }, { v3(640, 200, 4), v3(0, 100, 318) } } do
		local wall = part(map, w[1], CFrame.new(w[2]), rgb(255, 255, 255))
		wall.Name = "Wall"
		wall.Transparency = 1
		wall.CanQuery = false
	end

	solid.Parent = map
	decor.Parent = map
	return obstacles
end

return MapBuilder
