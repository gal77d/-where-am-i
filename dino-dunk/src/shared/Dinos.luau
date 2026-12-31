--!strict
-- All the dinosaurs: stats here, sculpted bodies in the Sculpts folder. Every one of them dribbles.
local Rig = require(script.Parent.Rig)
local Sculpts = script.Parent:WaitForChild("Sculpts")

local v3 = Vector3.new

local Dinos = {}

export type Species = {
	name: string, rarity: string, zone: number, weight: number, income: number, hp: number,
	gait: string, walk: number, run: number, scale: number, fly: boolean?,
}

-- gait: biped | walk | fly
Dinos.Species = {
	Compy = { name = "Compy", rarity = "Common", zone = 1, weight = 5, income = 1, hp = 1, gait = "biped", walk = 8, run = 24, scale = 0.9 },
	Raptor = { name = "Raptor", rarity = "Common", zone = 1, weight = 4, income = 2, hp = 1, gait = "biped", walk = 9, run = 30, scale = 1.05 },
	Gallimimus = { name = "Gallimimus", rarity = "Common", zone = 2, weight = 5, income = 5, hp = 2, gait = "biped", walk = 10, run = 36, scale = 1.05 },
	Protoceratops = { name = "Protoceratops", rarity = "Common", zone = 1, weight = 3, income = 3, hp = 2, gait = "walk", walk = 6, run = 18, scale = 1 },
	Parasaur = { name = "Parasaurolophus", rarity = "Common", zone = 2, weight = 4, income = 7, hp = 3, gait = "biped", walk = 7, run = 22, scale = 1.25 },
	Pachy = { name = "Pachycephalosaurus", rarity = "Uncommon", zone = 3, weight = 5, income = 12, hp = 5, gait = "biped", walk = 8, run = 26, scale = 1.15 },
	Stego = { name = "Stegosaurus", rarity = "Uncommon", zone = 4, weight = 4, income = 28, hp = 8, gait = "walk", walk = 5, run = 16, scale = 1.35 },
	Dilo = { name = "Dilophosaurus", rarity = "Uncommon", zone = 3, weight = 4, income = 15, hp = 5, gait = "biped", walk = 9, run = 28, scale = 1.2 },
	Ptero = { name = "Pterodactyl", rarity = "Uncommon", zone = 4, weight = 4, income = 22, hp = 5, gait = "fly", walk = 24, run = 40, scale = 1.2, fly = true },
	Trike = { name = "Triceratops", rarity = "Rare", zone = 5, weight = 4, income = 55, hp = 14, gait = "walk", walk = 6, run = 26, scale = 1.5 },
	Ankylo = { name = "Ankylosaurus", rarity = "Rare", zone = 5, weight = 4, income = 45, hp = 16, gait = "walk", walk = 5, run = 16, scale = 1.45 },
	Quetzal = { name = "Quetzalcoatlus", rarity = "Rare", zone = 6, weight = 4, income = 100, hp = 14, gait = "fly", walk = 28, run = 44, scale = 1.9, fly = true },
	Carno = { name = "Carnotaurus", rarity = "Rare", zone = 5, weight = 3, income = 70, hp = 16, gait = "biped", walk = 9, run = 34, scale = 1.55 },
	Spino = { name = "Spinosaurus", rarity = "Epic", zone = 7, weight = 4, income = 260, hp = 40, gait = "biped", walk = 8, run = 28, scale = 1.8 },
	Rex = { name = "T-Rex", rarity = "Epic", zone = 7, weight = 3, income = 320, hp = 45, gait = "biped", walk = 8, run = 26, scale = 2 },
	Brachio = { name = "Brachiosaurus", rarity = "Epic", zone = 6, weight = 4, income = 140, hp = 30, gait = "walk", walk = 6, run = 18, scale = 1.9 },
	Cyber = { name = "Cyber Raptor", rarity = "Mythic", zone = 8, weight = 4, income = 900, hp = 50, gait = "biped", walk = 14, run = 46, scale = 1.5 },
	RainbowRex = { name = "Rainbow Rex", rarity = "Mythic", zone = 8, weight = 3, income = 1300, hp = 80, gait = "biped", walk = 10, run = 34, scale = 2 },
	Therizino = { name = "Therizinosaurus", rarity = "Epic", zone = 6, weight = 2, income = 170, hp = 26, gait = "biped", walk = 7, run = 22, scale = 1.75 },
	MagmaTrike = { name = "Magma Trike", rarity = "Mythic", zone = 7, weight = 1, income = 600, hp = 60, gait = "walk", walk = 7, run = 28, scale = 1.95 },
	FrostRex = { name = "Frost Rex", rarity = "Mythic", zone = 6, weight = 1, income = 380, hp = 45, gait = "biped", walk = 8, run = 26, scale = 1.95 },
	HydraRex = { name = "Triple Hydra Rex", rarity = "Secret", zone = 8, weight = 0.7, income = 4000, hp = 130, gait = "biped", walk = 8, run = 26, scale = 2.4 },
	MegaRex = { name = "MEGA REX", rarity = "Boss", zone = 3, weight = 0, income = 0, hp = 400, gait = "biped", walk = 14, run = 20, scale = 7 },
} :: { [string]: Species }

local MIRROR = v3(-1, 1, 1)

-- Round part with seams. Thin discs a hair bigger than the ball make the black lines.
local function addBall(rig: Rig.Rig, at: Vector3, r: number, top: number, kind: string)
	Rig.bone(rig, "Ball", nil, at)
	Rig.block(rig, "Ball", v3(r * 2, r * 2, r * 2), at, Color3.fromRGB(206, 98, 38), { tag = "ball", shape = Enum.PartType.Ball, material = Enum.Material.Leather })
	for _, cf in { CFrame.identity, CFrame.Angles(0, math.pi / 2, 0), CFrame.Angles(0, 0, math.pi / 2) } do
		Rig.block(rig, "Ball", v3(0.05 * r / 0.6, r * 2.015, r * 2.015), at, Color3.fromRGB(38, 26, 22), { tag = "ball", shape = Enum.PartType.Cylinder, rot = cf })
	end
	rig.dribble = { top = top, radius = r, kind = kind, x = at.X, spinY = 0 }
end

local function build(id: string): Rig.Rig
	local def = Dinos.Species[id]
	local data = (require :: any)(Sculpts:WaitForChild(id))
	local rig = Rig.new()
	local flipped = {}
	-- bones on the right side get a mirrored twin: LegFR -> LegFL
	local function twin(name: string): string
		return (string.gsub(name, "R(%d*)$", "L%1"))
	end
	local function add(b: any, name: string, parent: string?, pivot: Vector3)
		Rig.bone(rig, name, parent, pivot)
		local bone = rig.bones[#rig.bones]
		bone.copy, bone.share, bone.still, bone.rest = b.copy, b.share, b.still, b.rest
	end
	for i, b in data.bones do
		add(b, b.name, b.parent, b.pivot)
		rig.meshRight[i] = #rig.bones
		if b.side then
			flipped[b.name] = twin(b.name)
			add(b, twin(b.name), flipped[b.parent] or b.parent, b.pivot * MIRROR)
		end
		rig.meshLeft[i] = #rig.bones
	end
	-- invisible boxes that the basketballs hit
	for _, h in data.hits do
		Rig.block(rig, h[1], h[3], h[2], data.tint, { tag = "hit", transparency = 1 })
		if h[4] then
			Rig.block(rig, twin(h[1]), h[3], h[2] * MIRROR, data.tint, { tag = "hit", transparency = 1 })
		end
	end
	for _, l in data.legs do
		for side = -1, 1, 2 do
			local name = if side == 1 then l[1] else twin(l[1])
			local joints = {}
			for i = 2, 5 do
				joints[i - 1] = if side == 1 then l[i] else l[i] * MIRROR
			end
			local bones = { name, name .. "2", name .. "3" }
			if rig.index[name .. "4"] then
				table.insert(bones, name .. "4")
			end
			table.insert(rig.legs, { name = name, bones = bones, joints = joints, side = side, front = def.gait == "walk" and string.sub(name, 4, 4) == "F" })
		end
	end
	rig.height, rig.headPos, rig.headRadius, rig.snout, rig.size = data.height, data.headPos, data.headRadius, data.snout, data.size
	rig.low, rig.high, rig.tint, rig.dark = data.low, data.high, data.tint, data.dark
	local size = data.size
	local r = 0.17 * size
	if def.fly then
		addBall(rig, v3(0, r, 0), r, size * 0.9, "air")
	elseif def.gait == "walk" then
		local foot = rig.legs[#rig.legs].joints[4]
		addBall(rig, v3(foot.X + r * 1.9, r, foot.Z - r * 1.2), r, size * 0.72, "leg")
	else
		addBall(rig, v3(math.max(data.hand.X, 0.2 * size) + r * 0.7, r, data.hand.Z - r * 0.4), r, data.hand.Y, "arm")
	end
	return rig
end

local cache: { [string]: Rig.Rig } = {}
function Dinos.rig(id: string): Rig.Rig
	if not cache[id] then
		cache[id] = build(id)
	end
	return cache[id]
end

-- Rough bounding radius, used by the server to sanity-check hits.
function Dinos.radius(id: string): number
	local rig = Dinos.rig(id)
	return math.max(rig.height / 2, rig.high.Z, -rig.low.Z, rig.high.X) * 1.05 + 0.5
end

return Dinos
