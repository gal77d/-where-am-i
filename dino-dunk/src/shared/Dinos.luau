--!strict
-- All the dinosaurs: stats plus the blocks they are built from. Every one of them dribbles.
local Config = require(script.Parent.Config)
local Rig = require(script.Parent.Rig)

local rgb = Color3.fromRGB
local v3 = Vector3.new
local WHITE = rgb(250, 250, 250)
local BLACK = rgb(28, 28, 34)
local GOLD = rgb(255, 205, 50)

local Dinos = {}

export type Species = {
	name: string, rarity: string, zone: number, weight: number, income: number, hp: number,
	gait: string, walk: number, run: number, scale: number, fly: boolean?, look: any,
}

-- gait: biped | walk | fly
Dinos.Species = {
	Compy = { name = "Compy", rarity = "Common", zone = 1, weight = 5, income = 1, hp = 1, gait = "biped", walk = 8, run = 24, scale = 0.9,
		look = { kind = "biped", body = v3(1.1, 1.1, 1.7), leg = 1.2, legW = 0.4, head = v3(1.1, 1, 0.9), snout = v3(0.75, 0.42, 0.6), neck = 0.5, tail = 1.7,
			color = rgb(120, 210, 90), belly = rgb(235, 250, 170), stripe = rgb(60, 150, 70), kit = rgb(255, 90, 90) } },
	Raptor = { name = "Raptor", rarity = "Common", zone = 1, weight = 4, income = 2, hp = 1, gait = "biped", walk = 9, run = 30, scale = 1.05,
		look = { kind = "biped", body = v3(1.4, 1.4, 2.3), leg = 1.7, legW = 0.5, head = v3(1.2, 1.1, 1.1), snout = v3(0.85, 0.5, 1), neck = 0.7, tail = 2.4,
			color = rgb(60, 165, 200), belly = rgb(220, 245, 250), stripe = rgb(30, 90, 140), kit = rgb(255, 150, 40), number = 3 } },
	Gallimimus = { name = "Gallimimus", rarity = "Common", zone = 2, weight = 5, income = 5, hp = 2, gait = "biped", walk = 10, run = 36, scale = 1.05,
		look = { kind = "biped", body = v3(1.4, 1.4, 2.1), leg = 2.4, legW = 0.42, head = v3(1, 0.9, 0.9), snout = v3(0.6, 0.35, 0.8), neck = 1.9, tail = 2.1, beak = rgb(255, 180, 60),
			color = rgb(245, 175, 95), belly = rgb(255, 240, 210), stripe = rgb(200, 105, 60), kit = rgb(90, 200, 255) } },
	Protoceratops = { name = "Protoceratops", rarity = "Common", zone = 1, weight = 3, income = 3, hp = 2, gait = "walk", walk = 6, run = 18, scale = 1,
		look = { kind = "quad", body = v3(1.9, 1.6, 2.4), leg = 0.8, legW = 0.6, head = v3(1.5, 1.4, 1.3), neck = 0.5, blush = true,
			color = rgb(240, 150, 120), belly = rgb(255, 225, 195), stripe = rgb(205, 100, 85), tail = "dino", kit = rgb(110, 120, 255) } },
	Parasaur = { name = "Parasaurolophus", rarity = "Common", zone = 2, weight = 4, income = 7, hp = 3, gait = "biped", walk = 7, run = 22, scale = 1.25,
		look = { kind = "biped", body = v3(1.7, 1.7, 2.5), leg = 1.7, legW = 0.6, head = v3(1.2, 1.1, 1.1), snout = v3(0.95, 0.5, 0.9), neck = 0.9, tail = 2.4, beak = rgb(235, 205, 130),
			color = rgb(95, 185, 165), belly = rgb(225, 250, 225), stripe = rgb(240, 110, 120), kit = rgb(255, 215, 70) } },
	Pachy = { name = "Pachycephalosaurus", rarity = "Uncommon", zone = 3, weight = 5, income = 12, hp = 5, gait = "biped", walk = 8, run = 26, scale = 1.15,
		look = { kind = "biped", body = v3(1.6, 1.6, 2.2), leg = 1.5, legW = 0.6, head = v3(1.4, 1.1, 1.2), snout = v3(0.9, 0.5, 0.7), neck = 0.6, tail = 2,
			color = rgb(190, 130, 220), belly = rgb(245, 225, 255), stripe = rgb(130, 75, 175), kit = rgb(90, 230, 150), noBand = true } },
	Stego = { name = "Stegosaurus", rarity = "Uncommon", zone = 4, weight = 4, income = 28, hp = 8, gait = "walk", walk = 5, run = 16, scale = 1.35,
		look = { kind = "quad", body = v3(2.1, 2.1, 3.6), leg = 1.2, legW = 0.75, head = v3(1.2, 1.1, 1.3), neck = 0.2,
			color = rgb(125, 190, 95), belly = rgb(235, 245, 180), stripe = rgb(85, 145, 70), tail = "dino", kit = rgb(255, 120, 60) } },
	Dilo = { name = "Dilophosaurus", rarity = "Uncommon", zone = 3, weight = 4, income = 15, hp = 5, gait = "biped", walk = 9, run = 28, scale = 1.2,
		look = { kind = "biped", body = v3(1.5, 1.5, 2.4), leg = 1.8, legW = 0.52, head = v3(1.2, 1.1, 1.1), snout = v3(0.85, 0.5, 0.95), neck = 0.9, tail = 2.5,
			color = rgb(85, 110, 90), belly = rgb(220, 230, 170), stripe = rgb(50, 70, 62), kit = rgb(255, 70, 150), number = 7 } },
	Ptero = { name = "Pterodactyl", rarity = "Uncommon", zone = 4, weight = 4, income = 22, hp = 5, gait = "fly", walk = 24, run = 40, scale = 1.2, fly = true,
		look = { kind = "flyer", body = v3(1.3, 1.2, 2), leg = 0.6, head = v3(1.1, 1, 1), color = rgb(240, 120, 85), belly = rgb(255, 225, 180),
			membrane = rgb(255, 180, 110), beak = rgb(255, 215, 90), stripe = rgb(200, 80, 60), kit = rgb(80, 170, 255) } },
	Trike = { name = "Triceratops", rarity = "Rare", zone = 5, weight = 4, income = 55, hp = 14, gait = "walk", walk = 6, run = 26, scale = 1.5,
		look = { kind = "quad", body = v3(2.3, 2.1, 3.4), leg = 1.2, legW = 0.8, head = v3(1.7, 1.6, 1.5), neck = 0.4,
			color = rgb(90, 140, 215), belly = rgb(215, 235, 255), stripe = rgb(60, 95, 170), tail = "dino", kit = rgb(255, 220, 70) } },
	Ankylo = { name = "Ankylosaurus", rarity = "Rare", zone = 5, weight = 4, income = 45, hp = 16, gait = "walk", walk = 5, run = 16, scale = 1.45,
		look = { kind = "quad", body = v3(2.8, 1.7, 3.6), leg = 0.9, legW = 0.8, head = v3(1.6, 1.2, 1.3), neck = 0.4,
			color = rgb(200, 160, 105), belly = rgb(245, 225, 180), stripe = rgb(140, 100, 65), tail = "dino", kit = rgb(255, 80, 80) } },
	Quetzal = { name = "Quetzalcoatlus", rarity = "Rare", zone = 6, weight = 4, income = 100, hp = 14, gait = "fly", walk = 28, run = 44, scale = 1.9, fly = true,
		look = { kind = "flyer", body = v3(1.3, 1.2, 2), leg = 0.8, head = v3(1, 1, 1), color = rgb(95, 80, 170), belly = rgb(235, 215, 255),
			membrane = rgb(255, 120, 190), beak = rgb(120, 235, 235), stripe = rgb(65, 50, 130), kit = rgb(255, 235, 90) } },
	Carno = { name = "Carnotaurus", rarity = "Rare", zone = 5, weight = 3, income = 70, hp = 16, gait = "biped", walk = 9, run = 34, scale = 1.55,
		look = { kind = "biped", body = v3(1.8, 1.8, 2.7), leg = 1.9, legW = 0.65, head = v3(1.5, 1.4, 1.2), snout = v3(1.1, 0.6, 0.8), neck = 0.6, tail = 2.6, teeth = true,
			color = rgb(205, 70, 60), belly = rgb(255, 210, 170), stripe = rgb(135, 35, 45), kit = rgb(50, 50, 65), number = 9 } },
	Spino = { name = "Spinosaurus", rarity = "Epic", zone = 7, weight = 4, income = 260, hp = 40, gait = "biped", walk = 8, run = 28, scale = 1.8,
		look = { kind = "biped", body = v3(1.8, 1.8, 3), leg = 1.7, legW = 0.65, head = v3(1.3, 1.2, 1.1), snout = v3(0.85, 0.55, 1.7), neck = 0.8, tail = 2.9, teeth = true,
			color = rgb(65, 125, 120), belly = rgb(235, 225, 165), stripe = rgb(240, 110, 60), kit = rgb(160, 90, 255) } },
	Rex = { name = "T-Rex", rarity = "Epic", zone = 7, weight = 3, income = 320, hp = 45, gait = "biped", walk = 8, run = 26, scale = 2,
		look = { kind = "biped", body = v3(2, 2, 2.9), leg = 1.9, legW = 0.8, head = v3(1.9, 1.7, 1.5), snout = v3(1.5, 0.75, 1.3), neck = 0.6, tail = 2.9, teeth = true, tinyArms = true,
			color = rgb(120, 170, 70), belly = rgb(245, 235, 180), stripe = rgb(75, 115, 50), kit = rgb(235, 50, 60), number = 1 } },
	Brachio = { name = "Brachiosaurus", rarity = "Epic", zone = 6, weight = 4, income = 140, hp = 30, gait = "walk", walk = 6, run = 18, scale = 1.9,
		look = { kind = "quad", body = v3(2.6, 2.4, 3.6), leg = 2, legW = 0.85, head = v3(1.4, 1.2, 1.4), neck = 5.4,
			color = rgb(110, 165, 215), belly = rgb(225, 245, 255), stripe = rgb(75, 120, 185), spots = rgb(75, 120, 185), tail = "dino", kit = rgb(255, 160, 60) } },
	Cyber = { name = "Cyber Raptor", rarity = "Mythic", zone = 8, weight = 4, income = 900, hp = 50, gait = "biped", walk = 14, run = 46, scale = 1.5,
		look = { kind = "biped", body = v3(1.4, 1.4, 2.4), leg = 1.8, legW = 0.5, head = v3(1.25, 1.1, 1.1), snout = v3(0.9, 0.5, 1), neck = 0.7, tail = 2.6, blush = false,
			color = rgb(42, 44, 60), belly = rgb(90, 96, 120), stripe = rgb(0, 240, 255), glow = true, kit = rgb(255, 60, 200), number = 0 } },
	RainbowRex = { name = "Rainbow Rex", rarity = "Mythic", zone = 8, weight = 3, income = 1300, hp = 80, gait = "biped", walk = 10, run = 34, scale = 2,
		look = { kind = "biped", body = v3(2, 2, 2.9), leg = 1.9, legW = 0.8, head = v3(1.9, 1.7, 1.5), snout = v3(1.5, 0.75, 1.3), neck = 0.6, tail = 2.9, teeth = true, tinyArms = true,
			color = rgb(255, 245, 250), belly = rgb(255, 215, 235), rainbow = true, stripe = rgb(255, 120, 200), kit = rgb(150, 90, 255) } },
	Therizino = { name = "Therizinosaurus", rarity = "Epic", zone = 6, weight = 2, income = 170, hp = 26, gait = "biped", walk = 7, run = 22, scale = 1.75,
		look = { kind = "biped", body = v3(1.9, 2, 2.3), leg = 1.8, legW = 0.7, head = v3(1.1, 1, 1), snout = v3(0.7, 0.42, 0.7), neck = 2, tail = 1.9, beak = rgb(255, 225, 150),
			color = rgb(90, 200, 215), belly = rgb(245, 250, 255), stripe = rgb(255, 255, 255), kit = rgb(255, 110, 90) } },
	MagmaTrike = { name = "Magma Trike", rarity = "Mythic", zone = 7, weight = 1, income = 600, hp = 60, gait = "walk", walk = 7, run = 28, scale = 1.95,
		look = { kind = "quad", body = v3(2.4, 2.1, 3.4), leg = 1.2, legW = 0.85, head = v3(1.7, 1.6, 1.5), neck = 0.4, blush = false,
			color = rgb(66, 50, 58), belly = rgb(255, 150, 50), stripe = rgb(255, 110, 35), glow = true, tail = "dino", kit = rgb(255, 80, 40) } },
	FrostRex = { name = "Frost Rex", rarity = "Mythic", zone = 6, weight = 1, income = 380, hp = 45, gait = "biped", walk = 8, run = 26, scale = 1.95,
		look = { kind = "biped", body = v3(2, 2, 2.9), leg = 1.9, legW = 0.8, head = v3(1.9, 1.7, 1.5), snout = v3(1.5, 0.75, 1.3), neck = 0.6, tail = 2.9, teeth = true, tinyArms = true,
			color = rgb(130, 205, 245), belly = rgb(240, 250, 255), stripe = rgb(60, 130, 220), kit = rgb(70, 90, 230) } },
	HydraRex = { name = "Triple Hydra Rex", rarity = "Secret", zone = 8, weight = 0.7, income = 4000, hp = 130, gait = "biped", walk = 8, run = 26, scale = 2.4,
		look = { kind = "biped", body = v3(2.6, 2.1, 3), leg = 1.8, legW = 0.9, head = v3(1.5, 1.35, 1.3), snout = v3(1.1, 0.62, 1.2), neck = 1.7, tail = 3.4, teeth = true, tinyArms = true, angry = true, blush = false, noBand = true,
			color = rgb(35, 190, 215), belly = rgb(255, 215, 70), stripe = rgb(255, 60, 150), kit = rgb(255, 60, 150) } },
	MegaRex = { name = "MEGA REX", rarity = "Boss", zone = 3, weight = 0, income = 0, hp = 400, gait = "biped", walk = 14, run = 20, scale = 7,
		look = { kind = "biped", body = v3(2, 2, 2.9), leg = 1.9, legW = 0.85, head = v3(2, 1.8, 1.5), snout = v3(1.6, 0.8, 1.3), neck = 0.6, tail = 2.9, teeth = true, tinyArms = true, blush = false,
			color = rgb(75, 60, 95), belly = rgb(235, 190, 120), stripe = rgb(255, 90, 60), glow = true, kit = rgb(255, 190, 40), crown = true, angry = true, number = 1 } },
} :: { [string]: Species }

local RAINBOW = { rgb(255, 90, 90), rgb(255, 170, 60), rgb(255, 235, 90), rgb(100, 225, 120), rgb(90, 180, 255), rgb(190, 110, 255) }
local NEON = { material = Enum.Material.Neon }
local SIDES = { -1, 1 }

local function shade(c: Color3, amount: number): Color3
	return if amount >= 0 then c:Lerp(WHITE, amount) else c:Lerp(BLACK, -amount)
end

local function rot(x: number, y: number, z: number): any
	return { rot = CFrame.Angles(x, y, z) }
end

-- A chunky box with stepped, "bevelled" edges and a lighter top. This is what makes things look soft.
local function soft(rig: Rig.Rig, bone: string, size: Vector3, center: Vector3, color: Color3, bevel: number?, rotation: CFrame?)
	local b = (bevel or math.min(size.X, size.Y, size.Z) * 0.1) * 2
	local e = { rot = rotation }
	Rig.block(rig, bone, size - v3(0, b, b), center, color, e)
	Rig.block(rig, bone, size - v3(b, 0, b), center, shade(color, 0.09), e)
	Rig.block(rig, bone, size - v3(b, b, 0), center, color, e)
end

local WEDGE = Enum.PartType.Wedge
-- Slopes make things look sculpted. Unrotated: tall at the back (+z), sloping down to the front.
local function wedge(rig: Rig.Rig, bone: string, size: Vector3, center: Vector3, color: Color3, rotation: CFrame?, material: Enum.Material?)
	Rig.block(rig, bone, size, center, color, { shape = WEDGE, rot = rotation, material = material })
end
local BACKWARDS = CFrame.Angles(0, math.pi, 0)
local FLIPPED = CFrame.Angles(0, 0, math.pi)

type Ctx = {
	l: any, b: Vector3, h: Vector3, hc: Vector3, front: number, top: number, -- head
	midY: number, topY: number, frontZ: number, backZ: number, leg: number,
}

local function eye(rig: Rig.Rig, bone: string, pos: Vector3, e: number, side: number, rim: boolean, deadColor: Color3)
	if rim then
		Rig.block(rig, bone, v3(e * 1.45, e * 1.75, 0.08), pos + v3(0, 0, 0.02), WHITE, { tag = "eye" })
	end
	Rig.block(rig, bone, v3(e, e * 1.4, 0.1), pos, BLACK, { tag = "eye" })
	Rig.block(rig, bone, v3(e * 0.46, e * 0.5, 0.06), pos + v3(-e * 0.18, e * 0.32, -0.05), WHITE, { tag = "eye" })
	Rig.block(rig, bone, v3(e * 0.24, e * 0.24, 0.06), pos + v3(e * 0.22, -e * 0.35, -0.05), rgb(190, 205, 235), { tag = "eye" })
	for r = -1, 1, 2 do
		Rig.block(rig, bone, v3(e * 1.7, e * 0.34, 0.1), pos + v3(0, 0, -0.02 * r), deadColor,
			{ tag = "dead", transparency = 1, rot = CFrame.Angles(0, 0, r * math.pi / 4) })
	end
end

local function face(rig: Rig.Rig, c: Ctx, headColor: Color3)
	local l, h, hc = c.l, c.h, c.hc
	local e = math.clamp(h.X * 0.25, 0.28, 0.52)
	local isDark = headColor.R + headColor.G + headColor.B < 1.1 and not l.front
	for _, side in SIDES do
		local x, y = side * h.X * 0.27, hc.Y + h.Y * 0.12
		eye(rig, "Head", v3(x, y, c.front - 0.03), e, side, isDark, if isDark then WHITE else BLACK)
		if l.blush ~= false then
			Rig.block(rig, "Head", v3(e * 0.75, e * 0.4, 0.06), v3(side * h.X * 0.34, hc.Y - h.Y * 0.14, c.front - 0.01), headColor:Lerp(rgb(255, 110, 130), 0.5))
		end
		if l.angry then
			Rig.block(rig, "Head", v3(e * 1.9, e * 0.5, 0.2), v3(x, y + e * 0.95, c.front - 0.06), rgb(150, 60, 40), rot(0, 0, side * 0.45))
		elseif l.brows then
			Rig.block(rig, "Head", v3(e * 1.1, e * 0.28, 0.1), v3(x, y + e * 1.05, c.front - 0.03), l.brows, rot(0, 0, -side * 0.15))
		end
	end
end

-- ---- basketball gear
local function headband(rig: Rig.Rig, c: Ctx)
	if c.l.noBand or c.l.crown then
		return
	end
	local y = c.top - c.h.Y * 0.1
	Rig.block(rig, "Head", v3(c.h.X + 0.1, c.h.Y * 0.16, c.h.Z + 0.1), v3(0, y, c.hc.Z), c.l.kit)
	Rig.block(rig, "Head", v3(c.h.X * 0.24, c.h.Y * 0.11, 0.06), v3(0, y, c.front - 0.07), WHITE)
	-- knot at the back
	Rig.block(rig, "Head", v3(0.18, 0.4, 0.12), v3(0.12, y - 0.16, c.hc.Z + c.h.Z / 2 + 0.1), c.l.kit, rot(0.3, 0, 0.35))
	Rig.block(rig, "Head", v3(0.18, 0.4, 0.12), v3(-0.12, y - 0.16, c.hc.Z + c.h.Z / 2 + 0.1), c.l.kit, rot(0.3, 0, -0.35))
end

local function sneaker(rig: Rig.Rig, bone: string, x: number, z: number, w: number, kit: Color3)
	local h = w * 0.62
	Rig.block(rig, bone, v3(w * 1.3, h * 0.36, w * 1.9), v3(x, h * 0.18, z - w * 0.28), WHITE)
	Rig.block(rig, bone, v3(w * 1.2, h * 0.7, w * 1.7), v3(x, h * 0.65, z - w * 0.24), kit)
	Rig.block(rig, bone, v3(w * 1.24, h * 0.8, w * 0.95), v3(x, h * 1.1, z + w * 0.1), shade(kit, -0.12))
	Rig.block(rig, bone, v3(w * 0.7, 0.05, w * 0.55), v3(x, h * 1.02, z - w * 0.66), WHITE) -- laces
end

local DIGITS = { [0] = "abcdef", [1] = "bc", [3] = "abcdg", [7] = "abc", [9] = "abcdfg" }
local SEGMENTS: { [string]: { number } } = { a = { 0, 1, 1 }, b = { 1, 0.5, 0 }, c = { 1, -0.5, 0 }, d = { 0, -1, 1 }, e = { -1, -0.5, 0 }, f = { -1, 0.5, 0 }, g = { 0, 0, 1 } }

local function jersey(rig: Rig.Rig, l: any, b: Vector3, midY: number, z: number)
	local len = b.Z * 0.5
	Rig.block(rig, "Body", v3(b.X + 0.2, b.Y * 0.94, len), v3(0, midY, z), l.kit)
	for _, s in SIDES do
		Rig.block(rig, "Body", v3(b.X + 0.24, b.Y * 0.96, 0.14), v3(0, midY, z + s * len / 2), WHITE)
		-- chunky number on each side
		local u = b.Y * 0.13
		for seg in string.gmatch(DIGITS[l.number], ".") do
			local g = SEGMENTS[seg :: string]
			Rig.block(rig, "Body", if g[3] == 1 then v3(0.08, u * 0.5, u * 2) else v3(0.08, u * 1.3, u * 0.5),
				v3(s * (b.X / 2 + 0.12), midY + b.Y * 0.17 + g[2] * u * 1.15, z - s * g[1] * u * 0.75), WHITE, if l.glow then NEON else nil)
		end
	end
end

-- Round part with seams. Thin discs a hair bigger than the ball make the black lines.
local function addBall(rig: Rig.Rig, l: any, x: number, z: number, top: number, kind: string)
	local r = 0.62
	local at = v3(x, r, z)
	Rig.bone(rig, "Ball", nil, at)
	local mythic = l.glow or l.rainbow
	Rig.block(rig, "Ball", v3(r * 2, r * 2, r * 2), at, if mythic then l.kit else rgb(240, 125, 45), { tag = "ball", shape = Enum.PartType.Ball })
	local seam = { tag = "ball", shape = Enum.PartType.Cylinder, material = if mythic then Enum.Material.Neon else nil }
	local color = if mythic then l.stripe else rgb(60, 36, 30)
	for i, cf in { CFrame.identity, CFrame.Angles(0, math.pi / 2, 0), CFrame.Angles(0, 0, math.pi / 2) } do
		local e = table.clone(seam) :: any
		e.rot = cf
		Rig.block(rig, "Ball", v3(0.07, r * 2.03, r * 2.03), at, color, e)
	end
	rig.dribble = { top = top, radius = r, kind = kind, x = x, spinY = 0 }
end

local function stripes(rig: Rig.Rig, l: any, b: Vector3, midY: number)
	for i = 0, 3 do
		local c = if l.rainbow then RAINBOW[i + 1] else l.stripe
		Rig.block(rig, "Body", v3(b.X * 0.7, 0.1, b.Z * 0.1), v3(0, midY + b.Y / 2 + 0.02, b.Z * (-0.32 + 0.21 * i)), c, if l.glow then NEON else nil)
		for _, s in if l.number then {} else SIDES do
			Rig.block(rig, "Body", v3(0.1, b.Y * (0.3 + (i % 2) * 0.12), b.Z * 0.1), v3(s * (b.X / 2 + 0.05), midY + b.Y * 0.27, b.Z * (-0.32 + 0.21 * i)), c, if l.glow then NEON else nil)
		end
	end
end

-- Three-part tail that whips, thick at the base and thin at the tip.
local function dinoTail(rig: Rig.Rig, l: any, at: Vector3, w: number, h: number, length: number)
	local parent = "Body"
	local z = at.Z
	for i, name in { "Tail", "Tail2", "Tail3" } do
		local k = 1 - (i - 1) * 0.27
		local len = length / 3
		Rig.bone(rig, name, parent, v3(0, at.Y, z))
		soft(rig, name, v3(w * k * 1.35, h * k * 1.25, len + 0.3), v3(0, at.Y, z + len / 2), if l.rainbow then RAINBOW[i + 3] else l.color, 0.07)
		Rig.block(rig, name, v3(w * k * 0.9, 0.1, len * 0.4), v3(0, at.Y + h * k * 0.63, z + len / 2), l.stripe, if l.glow then NEON else nil)
		parent = name
		z += len
	end
	-- pointy tip and a row of scutes
	wedge(rig, "Tail3", v3(w * 0.5, h * 0.44, 0.8), v3(0, at.Y, z + 0.35), l.stripe, BACKWARDS)
	if l.kind ~= "flyer" then
		for i, name in { "Tail", "Tail2", "Tail3" } do
			local k = 1 - (i - 1) * 0.27
			local mid = at.Z + (i - 0.5) * length / 3
			wedge(rig, name, v3(w * 0.22 * k, h * 0.34 * k, length * 0.17), v3(0, at.Y + h * k * 0.76, mid), shade(l.stripe, 0.1), nil, if l.glow then Enum.Material.Neon else nil)
			Rig.block(rig, name, v3(w * k * 1.0, h * 0.1, length / 3 * 0.9), v3(0, at.Y - h * k * 0.63, mid), l.belly)
		end
	end
end

-- Extra touches that make each species itself.
local Details: { [string]: (rig: Rig.Rig, c: Ctx) -> () } = {}

local function spike(rig: Rig.Rig, bone: string, at: Vector3, size: number, color: Color3, x: number, z: number)
	Rig.block(rig, bone, v3(size * 0.5, size * 0.6, size * 0.5), at, color, rot(x, 0, z))
	Rig.block(rig, bone, v3(size * 0.3, size * 0.55, size * 0.3), at + CFrame.Angles(x, 0, z):VectorToWorldSpace(v3(0, size * 0.5, 0)), shade(color, 0.3), rot(x, 0, z))
end

local IVORY = rgb(255, 245, 220)

function Details.Compy(rig, c)
	for i = 0, 2 do
		Rig.block(rig, "Head", v3(0.14, 0.5 - i * 0.08, 0.2), v3(0, c.top + 0.2, c.hc.Z - 0.1 + i * 0.25), c.l.stripe, rot(0.5, 0, 0))
	end
end

function Details.Raptor(rig, c)
	-- feather mohawk and arm feathers
	for i = 0, 3 do
		Rig.block(rig, "Head", v3(0.16, 0.7 - i * 0.1, 0.24), v3(0, c.top + 0.22 - i * 0.12, c.hc.Z + i * 0.26), if i % 2 == 0 then rgb(255, 110, 70) else rgb(255, 190, 60), rot(0.6 + i * 0.12, 0, 0))
	end
	for name, s in { WingL = -1, WingR = 1 } :: { [string]: any } do
		local p = rig.pivots[name]
		for i = 0, 2 do
			Rig.block(rig, name, v3(0.1, 0.24, 0.7 - i * 0.14), v3(p.X + s * 0.2, p.Y - 0.15 - i * 0.22, p.Z + 0.4), if i % 2 == 0 then rgb(255, 110, 70) else rgb(255, 190, 60), rot(0.3, 0, 0))
		end
	end
end
function Details.Cyber(rig, c)
	local cyan, pink = c.l.stripe, c.l.kit
	-- visor, antennae and jet pack
	Rig.block(rig, "Head", v3(c.h.X + 0.16, c.h.Y * 0.3, 0.3), v3(0, c.hc.Y + c.h.Y * 0.14, c.front - 0.05), cyan, { material = Enum.Material.Neon, transparency = 0.45 })
	for _, s in SIDES do
		Rig.block(rig, "Head", v3(0.1, 0.8, 0.1), v3(s * 0.4, c.top + 0.4, c.hc.Z + 0.3), rgb(120, 126, 150), rot(0.4, 0, -s * 0.2))
		Rig.block(rig, "Head", v3(0.24, 0.24, 0.24), v3(s * 0.48, c.top + 0.8, c.hc.Z + 0.46), pink, NEON)
		soft(rig, "Body", v3(0.55, 0.6, 1.2), v3(s * 0.4, c.topY + 0.3, 0.4), rgb(120, 126, 150), 0.08)
		Rig.block(rig, "Body", v3(0.36, 0.36, 0.4), v3(s * 0.4, c.topY + 0.3, 1.1), pink, NEON)
		Rig.block(rig, "Body", v3(0.12, 0.12, c.b.Z), v3(s * (c.b.X / 2 + 0.14), c.midY - 0.35, 0), cyan, NEON)
	end
end

function Details.Gallimimus(rig, c)
	for i = 0, 2 do
		Rig.block(rig, "Tail3", v3(0.22, 0.14, 1), rig.pivots.Tail3 + v3((i - 1) * 0.25, 0.1, 1.1), if i == 1 then rgb(255, 120, 90) else rgb(255, 225, 150), rot(0.2, (i - 1) * 0.3, 0))
	end
end

local function frill(rig: Rig.Rig, c: Ctx, size: number, color: Color3, rim: Color3, points: number)
	local z = c.hc.Z + c.h.Z * 0.42
	local y = c.hc.Y + c.h.Y * 0.32
	soft(rig, "Head", v3(size * 1.25, size, 0.26), v3(0, y + size * 0.12, z), color, 0.07, CFrame.Angles(-0.3, 0, 0))
	soft(rig, "Head", v3(size * 0.86, size * 1.25, 0.22), v3(0, y + size * 0.14, z + 0.02), color, 0.07, CFrame.Angles(-0.3, 0, 0))
	Rig.block(rig, "Head", v3(size * 0.8, size * 0.6, 0.1), v3(0, y + size * 0.34, z - 0.1), rim, rot(-0.3, 0, 0))
	for i = 0, points - 1 do
		local a = math.pi * (0.04 + 0.92 * i / (points - 1))
		Rig.block(rig, "Head", v3(0.3, 0.3, 0.24), v3(math.cos(a) * size * 0.68, y + size * 0.1 + math.sin(a) * size * 0.66, z + math.sin(a) * 0.18), IVORY, rot(0, 0, a + math.pi / 4))
	end
end

local function parrotBeak(rig: Rig.Rig, c: Ctx, color: Color3)
	soft(rig, "Head", v3(c.h.X * 0.6, c.h.Y * 0.42, 0.55), v3(0, c.hc.Y - c.h.Y * 0.24, c.front - 0.2), color, 0.06)
	Rig.block(rig, "Head", v3(c.h.X * 0.36, c.h.Y * 0.36, 0.3), v3(0, c.hc.Y - c.h.Y * 0.32, c.front - 0.52), shade(color, -0.1))
	for _, s in SIDES do
		Rig.block(rig, "Head", v3(0.12, 0.12, 0.06), v3(s * 0.2, c.hc.Y - c.h.Y * 0.14, c.front - 0.49), rgb(90, 60, 50))
	end
end

function Details.Protoceratops(rig, c)
	frill(rig, c, 1.5, c.l.color, rgb(255, 205, 120), 5)
	parrotBeak(rig, c, rgb(250, 215, 150))
end

function Details.Trike(rig, c)
	frill(rig, c, 2.3, c.l.color, rgb(255, 150, 90), 9)
	parrotBeak(rig, c, rgb(250, 225, 170))
	for _, s in SIDES do
		spike(rig, "Head", v3(s * c.h.X * 0.3, c.top + 0.15, c.front + 0.15), 1.2, IVORY, -0.95, 0)
	end
	spike(rig, "Head", v3(0, c.hc.Y - 0.02, c.front - 0.4), 0.7, IVORY, -0.6, 0)
end

function Details.Stego(rig, c)
	parrotBeak(rig, c, rgb(235, 225, 150))
	for i = 0, 4 do -- alternating diamond plates
		local s = 1.25 - math.abs(i - 2) * 0.24
		local side = if i % 2 == 0 then 0.24 else -0.24
		local z = c.frontZ + 0.3 + i * 0.78
		Rig.block(rig, "Body", v3(0.2, s, s), v3(side, c.topY + s * 0.42, z), rgb(255, 130, 70), rot(math.pi / 4, 0, 0))
		Rig.block(rig, "Body", v3(0.26, s * 0.55, s * 0.55), v3(side, c.topY + s * 0.45, z), rgb(255, 205, 90), rot(math.pi / 4, 0, 0))
	end
	local t = rig.pivots.Tail3
	for _, s in SIDES do
		for i = 0, 1 do
			spike(rig, "Tail3", t + v3(s * 0.4, 0.2, 0.35 + i * 0.45), 0.7, IVORY, 0.4, -s * 1)
		end
	end
end

function Details.Ankylo(rig, c)
	-- armoured shell with studs, side spikes and a wrecking-ball tail
	soft(rig, "Body", v3(c.b.X + 0.3, 0.8, c.b.Z * 0.96), v3(0, c.topY, 0.05), c.l.stripe, 0.16)
	for i = 0, 3 do
		for k = -1, 1 do
			local z = c.frontZ + 0.5 + i * 0.85
			Rig.block(rig, "Body", v3(0.42, 0.42, 0.42), v3(k * 0.82, c.topY + 0.42, z), rgb(235, 205, 150), rot(0, math.pi / 4, 0))
		end
		for _, s in SIDES do
			spike(rig, "Body", v3(s * (c.b.X / 2 + 0.25), c.topY - 0.25, c.frontZ + 0.5 + i * 0.85), 0.6, IVORY, 0, -s * 1.4)
		end
	end
	soft(rig, "Tail3", v3(1.5, 0.95, 1.1), rig.pivots.Tail3 + v3(0, 0, 1.05), c.l.stripe, 0.16)
	parrotBeak(rig, c, rgb(250, 225, 170))
	for _, s in SIDES do
		spike(rig, "Head", v3(s * c.h.X * 0.5, c.top - 0.05, c.hc.Z + 0.4), 0.6, IVORY, 0.4, -s * 0.9)
	end
end

function Details.Brachio(rig, c)
	soft(rig, "Head", v3(0.8, 0.5, 0.7), v3(0, c.top + 0.12, c.hc.Z + 0.1), c.l.color, 0.1)
	soft(rig, "Head", v3(1.1, 0.55, 0.7), v3(0, c.hc.Y - 0.28, c.front - 0.25), shade(c.l.color, 0.12), 0.08)
	for _, s in SIDES do
		Rig.block(rig, "Head", v3(0.13, 0.15, 0.06), v3(s * 0.22, c.hc.Y - 0.16, c.front - 0.61), rgb(50, 75, 120))
	end
	for i = 0, 1 do -- neck sweatbands
		Rig.block(rig, "Head", v3(1.36, 0.4, 1.36), v3(0, c.topY + 1.1 + i * 0.6, c.frontZ + 0.2), if i == 0 then c.l.kit else WHITE)
	end
end

function Details.Parasaur(rig, c)
	for i = 0, 3 do -- swept-back crest
		soft(rig, "Head", v3(0.5 - i * 0.05, 0.5 - i * 0.03, 0.62), v3(0, c.top + 0.1 + i * 0.32, c.hc.Z + 0.35 + i * 0.44), if i % 2 == 0 then c.l.stripe else rgb(255, 205, 110), 0.05, CFrame.Angles(-0.62, 0, 0))
	end
end

function Details.Pachy(rig, c)
	-- bowling-ball dome with a ring of studs
	soft(rig, "Head", v3(1.3, 0.75, 1.15), v3(0, c.top + 0.22, c.hc.Z + 0.05), rgb(255, 215, 130), 0.18)
	Rig.block(rig, "Head", v3(0.8, 0.3, 0.7), v3(0, c.top + 0.62, c.hc.Z + 0.05), rgb(255, 230, 165))
	for i = 0, 7 do
		local a = i * math.pi / 4
		Rig.block(rig, "Head", v3(0.24, 0.24, 0.24), v3(math.cos(a) * 0.76, c.top - 0.02, c.hc.Z + 0.05 + math.sin(a) * 0.68), c.l.stripe, rot(0, a, math.pi / 4))
	end
end

function Details.Dilo(rig, c)
	for _, s in SIDES do -- double crest
		Rig.block(rig, "Head", v3(0.12, 0.75, 0.95), v3(s * 0.3, c.top + 0.3, c.hc.Z), rgb(255, 90, 90), rot(0, 0, -s * 0.2))
		Rig.block(rig, "Head", v3(0.14, 0.4, 0.6), v3(s * 0.32, c.top + 0.36, c.hc.Z), rgb(255, 200, 80), rot(0, 0, -s * 0.2))
	end
	for i = 0, 6 do -- neck frill fan
		local a = math.pi * (-0.1 + 1.2 * i / 6)
		Rig.block(rig, "Head", v3(0.5, 1.2, 0.1), v3(math.cos(a) * 0.95, c.hc.Y - 0.15 + math.sin(a) * 0.95, c.hc.Z + 0.55), if i % 2 == 0 then rgb(255, 140, 60) else rgb(255, 215, 90), rot(0, 0, a - math.pi / 2))
	end
end

function Details.Carno(rig, c)
	for _, s in SIDES do
		spike(rig, "Head", v3(s * c.h.X * 0.42, c.top + 0.2, c.front + 0.4), 0.85, rgb(70, 45, 45), 0, -s * 0.6)
	end
	for i = 0, 3 do
		Rig.block(rig, "Body", v3(0.3, 0.3, 0.3), v3(0, c.topY + 0.1, c.frontZ + 0.5 + i * 0.6), c.l.stripe, rot(math.pi / 4, 0, 0))
	end
end

function Details.Spino(rig, c)
	-- giant sail
	for i = 0, 6 do
		local h = 2.6 - math.abs(i - 3) ^ 1.6 * 0.3
		local z = c.frontZ + 0.2 + i * 0.43
		Rig.block(rig, "Body", v3(0.14, h, 0.45), v3(0, c.topY + h / 2 - 0.1, z), if i % 2 == 0 then c.l.stripe else rgb(255, 185, 80))
		Rig.block(rig, "Body", v3(0.24, h + 0.25, 0.12), v3(0, c.topY + h / 2, z), rgb(45, 90, 88))
	end
end

function Details.Rex(rig, c)
	for i = 0, 4 do
		local s = 0.5 - math.abs(i - 2) * 0.07
		Rig.block(rig, "Body", v3(0.26, s, s), v3(0, c.topY + 0.1, c.frontZ + 0.4 + i * 0.55), c.l.stripe, rot(math.pi / 4, 0, 0))
	end
	for _, s in SIDES do
		Rig.block(rig, "Head", v3(0.5, 0.2, 0.4), v3(s * 0.55, c.hc.Y + c.h.Y * 0.42, c.front + 0.05), c.l.stripe, rot(0, 0, s * 0.2))
	end
end

function Details.RainbowRex(rig, c)
	for i, col in RAINBOW do -- glowing plates and a star pendant
		local s = 0.75 - math.abs(i - 3.5) * 0.08
		Rig.block(rig, "Body", v3(0.26, s, s), v3(0, c.topY + 0.18, c.frontZ + 0.15 + i * 0.42), col, { material = Enum.Material.Neon, rot = CFrame.Angles(math.pi / 4, 0, 0) })
	end
	for i, col in RAINBOW do
		Rig.block(rig, "Head", v3(0.3, 0.75 - (i % 2) * 0.15, 0.3), v3(0, c.top + 0.45 - i * 0.14, c.front + i * 0.3), col, rot(0.5 + i * 0.1, 0, 0))
	end
	for r = 0, 1 do
		Rig.block(rig, "Body", v3(0.55, 0.55, 0.14), v3(0, c.midY + 0.3, c.frontZ - 0.35 - r * 0.01), GOLD, { material = Enum.Material.Neon, rot = CFrame.Angles(0, 0, r * math.pi / 4) })
	end
end

function Details.MegaRex(rig, c)
	Details.Rex(rig, c)
	-- champion's crown, chain and trophy-gold spikes
	local y = c.top + 0.2
	Rig.block(rig, "Head", v3(1.7, 0.34, 1.3), v3(0, y, c.hc.Z), GOLD, NEON)
	for i = 0, 7 do
		local a = i * math.pi / 4
		Rig.block(rig, "Head", v3(0.26, if i % 2 == 0 then 0.75 else 0.42, 0.26), v3(math.cos(a) * 0.74, y + 0.34, c.hc.Z + math.sin(a) * 0.54), GOLD, NEON)
		if i % 2 == 0 then
			Rig.block(rig, "Head", v3(0.24, 0.24, 0.24), v3(math.cos(a) * 0.88, y, c.hc.Z + math.sin(a) * 0.68), RAINBOW[i // 2 + 1], NEON)
		end
	end
	for i = -3, 3 do
		Rig.block(rig, "Body", v3(0.28, 0.28, 0.2), v3(i * 0.24, c.topY - 0.25 - (3 - math.abs(i)) * 0.22, c.frontZ - 0.42), GOLD, rot(0, 0, i * 0.3))
	end
	soft(rig, "Body", v3(0.75, 0.75, 0.24), v3(0, c.topY - 1.2, c.frontZ - 0.42), rgb(240, 125, 45), 0.12)
end

function Details.Therizino(rig, c)
	-- feather cape and enormous claws
	for _, side in SIDES do
		local p = rig.pivots[if side < 0 then "WingL2" else "WingR2"]
		local name = if side < 0 then "WingL2" else "WingR2"
		for i = -1, 1 do
			local at = p + v3(i * 0.2, -0.05, -1.5)
			Rig.block(rig, name, v3(0.13, 0.2, 1.1), at, IVORY, rot(0.12, i * 0.12, 0))
			wedge(rig, name, v3(0.12, 0.18, 0.9), at + v3(i * -0.1, -0.14, -0.9), shade(IVORY, 0.4), CFrame.Angles(-0.25, i * 0.12, 0))
		end
		for i = 0, 3 do
			Rig.block(rig, "Body", v3(0.14, 0.9 - i * 0.1, 0.34), v3(side * (c.b.X / 2 + 0.12), c.midY + 0.3 - i * 0.05, c.frontZ + 0.5 + i * 0.42), if i % 2 == 0 then rgb(255, 255, 255) else rgb(255, 170, 130), rot(0.35, 0, side * 0.2))
		end
	end
	for i = 0, 3 do
		Rig.block(rig, "Head", v3(0.14, 0.75 - i * 0.1, 0.24), v3(0, c.top + 0.25 - i * 0.1, c.hc.Z - 0.05 + i * 0.26), if i % 2 == 0 then rgb(255, 255, 255) else rgb(255, 130, 110), rot(0.6, 0, 0))
	end
end

function Details.FrostRex(rig, c)
	-- ice crystals all down the back, frosty horns and an icicle beard
	for i = 0, 8 do
		local size = 1.1 - math.abs(i - 4) * 0.12
		local x = (i % 3 - 1) * 0.42
		local at = v3(x, c.topY + size * 0.42, c.frontZ + 0.3 + i * 0.3)
		Rig.block(rig, "Body", v3(0.34, size, 0.34), at, if i % 2 == 0 then rgb(190, 240, 255) else rgb(110, 200, 255), { rot = CFrame.Angles(0.35, i, -x * 0.7), material = Enum.Material.Neon, transparency = 0.12 })
	end
	for _, s in SIDES do
		spike(rig, "Head", v3(s * c.h.X * 0.45, c.top + 0.2, c.hc.Z + 0.1), 0.95, rgb(170, 230, 255), -0.3, -s * 0.5)
		for i = 0, 2 do
			wedge(rig, "Jaw", v3(0.16, 0.5 - i * 0.08, 0.16), rig.pivots.Jaw + v3(s * 0.4, -0.55, -0.2 - i * 0.35), rgb(225, 248, 255), FLIPPED)
		end
	end
end

function Details.MagmaTrike(rig, c)
	Details.Trike(rig, c)
	local lava, hot = rgb(255, 110, 35), rgb(255, 215, 80)
	for i = 0, 7 do -- molten cracks and volcano vents
		for _, s in SIDES do
			Rig.block(rig, "Body", v3(0.08, 0.6 + (i % 3) * 0.2, 0.14), v3(s * (c.b.X / 2 + 0.1), c.midY - 0.1 + (i % 2) * 0.3, c.frontZ + 0.3 + i * 0.4), if i % 3 == 0 then hot else lava, { material = Enum.Material.Neon, rot = CFrame.Angles((i % 3 - 1) * 0.6, 0, 0) })
		end
	end
	for i = 0, 2 do
		local size = 1 - math.abs(i - 1) * 0.2
		local z = c.frontZ + 0.7 + i * 0.95
		soft(rig, "Body", v3(1.1, 0.7, 0.85) * size, v3(0, c.topY + 0.35 * size, z), rgb(52, 40, 48), 0.1)
		Rig.block(rig, "Body", v3(0.62, 0.3, 0.5) * size, v3(0, c.topY + 0.75 * size, z), hot, NEON)
		Rig.block(rig, "Body", v3(0.3, 0.55, 0.3) * size, v3(0.1, c.topY + 1.1 * size, z), lava, { material = Enum.Material.Neon, rot = CFrame.Angles(0, 0.7, 0.2) })
	end
end

-- Copies the finished head (and jaw) onto a new bone, turned and moved.
local function extraHead(rig: Rig.Rig, name: string, move: Vector3, turn: CFrame, tint: (Color3) -> Color3)
	local headIndex, jawIndex = rig.index.Head, rig.index.Jaw
	local headPivot = rig.pivots.Head
	local newHead = headPivot + move
	Rig.bone(rig, name, "Body", newHead)
	rig.bones[#rig.bones].copy = "Head"
	Rig.bone(rig, name .. "Jaw", name, newHead + turn:VectorToWorldSpace(rig.pivots.Jaw - headPivot))
	rig.bones[#rig.bones].copy = "Jaw"
	for i = 1, #rig.blocks do
		local block = rig.blocks[i]
		if block.bone == headIndex or block.bone == jawIndex then
			local copy = table.clone(block)
			copy.bone = rig.index[if block.bone == headIndex then name else name .. "Jaw"]
			copy.offset = turn * block.offset
			if not copy.tag then
				copy.color = tint(copy.color)
			end
			table.insert(rig.blocks, copy)
		end
	end
end

function Details.HydraRex(rig, c)
	-- horns and a frill first, so every head gets them
	for _, s in SIDES do
		spike(rig, "Head", v3(s * c.h.X * 0.42, c.top + 0.2, c.hc.Z + 0.35), 1, rgb(240, 250, 255), 0.7, -s * 0.35)
		spike(rig, "Head", v3(s * c.h.X * 0.55, c.hc.Y + 0.1, c.hc.Z + 0.5), 0.7, rgb(240, 250, 255), 0.6, -s * 1.1)
	end
	for i = 0, 3 do
		wedge(rig, "Head", v3(0.2, 0.6 - i * 0.06, 0.5), v3(0, c.top + 0.1 - i * 0.55, c.hc.Z + 0.3 + i * 0.28), c.l.stripe, nil, Enum.Material.Neon)
	end
	extraHead(rig, "HeadA", v3(-1.5, -0.45, 0.35), CFrame.Angles(0, 0.55, 0.55), function(col)
		return col:Lerp(rgb(255, 60, 150), 0.68)
	end)
	extraHead(rig, "HeadB", v3(1.5, -0.45, 0.35), CFrame.Angles(0, -0.55, -0.55), function(col)
		return col:Lerp(rgb(255, 205, 40), 0.72)
	end)
	for i = 0, 4 do -- crystal plates
		for _, s in SIDES do
			local size = 1 - math.abs(i - 2) * 0.14
			Rig.block(rig, "Body", v3(0.22, size, size), v3(s * 0.55, c.topY + size * 0.4, c.frontZ + 0.4 + i * 0.56), RAINBOW[(i + (if s > 0 then 1 else 3)) % 6 + 1], { material = Enum.Material.Neon, rot = CFrame.Angles(math.pi / 4, 0, 0) * CFrame.Angles(0, 0, -s * 0.2) })
		end
	end
	for i = 0, 3 do -- fan tail
		wedge(rig, "Tail3", v3(0.16, 0.9, 1.1), rig.pivots.Tail3 + v3((i - 1.5) * 0.4, 0.2, 1.7), if i % 2 == 0 then c.l.stripe else rgb(255, 215, 70), CFrame.Angles(0.5, (i - 1.5) * 0.4, 0) * BACKWARDS)
	end
end

local function finishRig(rig: Rig.Rig, c: Ctx)
	if Details[c.l.id] then
		Details[c.l.id](rig, c)
	end
	rig.headPos = c.hc
	rig.headRadius = math.max(c.h.X, c.h.Y) * 0.65
	rig.height = math.max(c.top, c.topY)
	if rig.dribble then
		rig.dribble.spinY = c.top + 1.3
	end
	return rig
end

local function buildLeg(rig: Rig.Rig, name: string, x: number, z: number, height: number, w: number, color: Color3, l: any)
	-- upper leg, then a knee so it bends properly
	local jointed = height > 0.95
	local lower = name
	Rig.bone(rig, name, "Body", v3(x, height, z))
	if jointed then
		local knee = height * 0.52
		lower = name .. "2"
		soft(rig, name, v3(w * 1.16, height - knee + 0.2, w * 1.3), v3(x, (height + knee) / 2, z), shade(color, 0.05), w * 0.12)
		Rig.bone(rig, lower, name, v3(x, knee, z))
		Rig.block(rig, lower, v3(w * 0.9, knee, w * 0.9), v3(x, knee / 2, z), shade(color, -0.06))
		Rig.block(rig, lower, v3(w * 1.0, knee * 0.22, w * 1.0), v3(x, knee * 0.72, z), WHITE) -- sock
	else
		Rig.block(rig, name, v3(w, height, w), v3(x, height / 2, z), color)
	end
	sneaker(rig, lower, x, z, w, l.kit)
end

local function buildQuad(l: any): Rig.Rig
	local rig = Rig.new()
	local b, h, leg, w = l.body, l.head, l.leg, l.legW
	local color = l.color
	local headColor = l.headColor or color
	local legColor = l.legColor or color
	local midY, topY = leg + b.Y / 2, leg + b.Y
	local frontZ, backZ = -b.Z / 2, b.Z / 2

	Rig.bone(rig, "Body", nil, v3(0, midY, 0))
	soft(rig, "Body", b, v3(0, midY, 0), color, math.min(b.X, b.Y) * 0.09)
	-- hips and shoulders give the body some shape
	if b.Z > 2.4 then
		soft(rig, "Body", v3(b.X + 0.14, b.Y * 0.72, b.Z * 0.3), v3(0, midY + b.Y * 0.06, backZ - b.Z * 0.2), color, 0.12)
		soft(rig, "Body", v3(b.X + 0.12, b.Y * 0.7, b.Z * 0.28), v3(0, midY + b.Y * 0.08, frontZ + b.Z * 0.19), color, 0.12)
	end
	-- arched back, chest and rump slopes
	Rig.block(rig, "Body", v3(b.X * 0.62, b.Y * 0.14, b.Z * 0.66), v3(0, topY + b.Y * 0.05, 0), shade(color, 0.12))
	wedge(rig, "Body", v3(b.X * 0.86, b.Y * 0.5, b.Z * 0.14), v3(0, midY + b.Y * 0.1, backZ + b.Z * 0.06), color, BACKWARDS)
	wedge(rig, "Body", v3(b.X * 0.8, b.Y * 0.62, b.Z * 0.12), v3(0, midY - b.Y * 0.06, frontZ - b.Z * 0.05), shade(color, 0.05), FLIPPED)
	-- darker flanks with little scale marks
	for _, side in SIDES do
		for i = 0, 5 do
			local r = b.Y * (0.09 + (i % 3) * 0.02)
			Rig.block(rig, "Body", v3(0.08, r, r), v3(side * (b.X / 2 + 0.075), midY - b.Y * (0.02 + (i % 2) * 0.16), b.Z * (-0.36 + i * 0.145)), shade(color, if i % 2 == 0 then -0.14 else 0.16), rot(math.pi / 4, 0, 0))
		end
	end
	if l.belly then
		Rig.block(rig, "Body", v3(b.X * 0.78, b.Y * 0.3, b.Z * 0.84), v3(0, leg + b.Y * 0.12, 0), l.belly)
	end
	if l.spots then
		for i, s in { v3(1, 0.22, -0.3), v3(-1, 0.1, 0.2), v3(1, -0.14, 0.1), v3(-1, 0.18, -0.32), v3(1, 0.2, 0.36), v3(-1, -0.2, -0.06) } do
			local r = b.Y * (0.3 + (i % 3) * 0.06)
			Rig.block(rig, "Body", v3(0.1, r, r * 1.2), v3(s.X * (b.X / 2 + 0.06), midY + s.Y * b.Y, s.Z * b.Z), l.spots)
			Rig.block(rig, "Body", v3(0.08, r * 0.6, r * 0.6), v3(s.X * (b.X / 2 + 0.06), midY + s.Y * b.Y - r * 0.4, s.Z * b.Z + r * 0.55), l.spots)
		end
		Rig.block(rig, "Body", v3(b.X * 0.5, 0.1, b.Z * 0.26), v3(b.X * 0.12, topY + 0.01, b.Z * 0.12), l.spots)
		Rig.block(rig, "Body", v3(b.X * 0.32, 0.1, b.Z * 0.18), v3(-b.X * 0.2, topY + 0.01, -b.Z * 0.2), l.spots)
	end
	for name, s in { LegFL = v3(-1, 0, -1), LegFR = v3(1, 0, -1), LegBL = v3(-1, 0, 1), LegBR = v3(1, 0, 1) } :: { [string]: any } do
		buildLeg(rig, name, s.X * (b.X / 2 - w / 2), s.Z * (b.Z / 2 - w / 2 - 0.05), leg + 0.15, w, legColor, l)
	end

	-- Head & neck
	local neckBase = v3(0, topY - 0.4, frontZ + 0.3)
	local hc = v3(0, topY - 0.4 + l.neck + h.Y / 2 - 0.3, frontZ - h.Z / 2 + 0.35)
	local front, top = hc.Z - h.Z / 2, hc.Y + h.Y / 2
	local c: Ctx = { l = l, b = b, h = h, hc = hc, front = front, top = top, midY = midY, topY = topY, frontZ = frontZ, backZ = backZ, leg = leg }
	Rig.bone(rig, "Head", "Body", neckBase)
	if l.neck > 1.2 then
		local nw = b.X * 0.46
		Rig.block(rig, "Head", v3(nw, l.neck + 0.4, nw), v3(0, neckBase.Y + l.neck / 2, frontZ + 0.2), color)
		soft(rig, "Head", v3(nw * 1.35, 0.9, nw * 1.35), v3(0, neckBase.Y + 0.25, frontZ + 0.2), color, 0.12)
		if l.spots then
			for i = 0, 5 do
				local y = neckBase.Y + l.neck * (0.24 + 0.13 * i)
				local side = if i % 2 == 0 then 1 else -1
				Rig.block(rig, "Head", v3(0.08, l.neck * 0.09, nw * 0.5), v3(side * nw / 2, y, frontZ + 0.2 + side * nw * 0.12), l.spots)
				Rig.block(rig, "Head", v3(nw * 0.42, l.neck * 0.08, 0.08), v3(side * nw * 0.18, y + 0.2, frontZ + 0.2 - nw / 2), l.spots)
			end
		end
	end
	soft(rig, "Head", h, hc, headColor, math.min(h.X, h.Y, h.Z) * 0.09)
	face(rig, c, headColor)
	headband(rig, c)
	dinoTail(rig, l, v3(0, topY - b.Y * 0.38, backZ - 0.1), b.X * 0.5, b.Y * 0.5, 2.6)
	stripes(rig, l, b, midY)
	-- ball bounces beside the front right foot
	addBall(rig, l, b.X / 2 + 0.75, frontZ - 0.35, math.max(leg * 1.15, 1.7), "leg")
	return finishRig(rig, c)
end

local function buildBiped(l: any): Rig.Rig
	local rig = Rig.new()
	local b, h, sn, leg, w = l.body, l.head, l.snout, l.leg, l.legW
	local color = l.color
	local midY, topY = leg + b.Y / 2, leg + b.Y
	local frontZ, backZ = -b.Z / 2, b.Z / 2
	Rig.bone(rig, "Body", nil, v3(0, midY, 0))
	soft(rig, "Body", b, v3(0, midY, 0), color, b.X * 0.1)
	soft(rig, "Body", v3(b.X * 0.94, b.Y * 0.9, b.Z * 0.42), v3(0, midY + b.Y * 0.14, frontZ + b.Z * 0.14), color, b.X * 0.1)
	Rig.block(rig, "Body", v3(b.X * 0.7, b.Y * 0.8, 0.16), v3(0, midY + b.Y * 0.05, frontZ - b.Z * 0.075), l.belly)
	for i = 0, 2 do
		Rig.block(rig, "Body", v3(b.X * 0.72, 0.07, 0.18), v3(0, midY + b.Y * (0.28 - i * 0.22), frontZ - b.Z * 0.08), shade(l.belly, -0.1))
	end
	Rig.block(rig, "Body", v3(b.X * 0.74, b.Y * 0.2, b.Z * 0.8), v3(0, leg + b.Y * 0.07, 0), l.belly)
	-- hip hump, rump slope, chest slope and scale freckles
	Rig.block(rig, "Body", v3(b.X * 0.6, b.Y * 0.14, b.Z * 0.62), v3(0, topY + b.Y * 0.04, 0.05), shade(color, 0.14))
	wedge(rig, "Body", v3(b.X * 0.84, b.Y * 0.62, b.Z * 0.16), v3(0, midY + b.Y * 0.05, backZ + b.Z * 0.07), color, BACKWARDS)
	wedge(rig, "Body", v3(b.X * 0.72, b.Y * 0.5, b.Z * 0.14), v3(0, topY - b.Y * 0.12, frontZ - b.Z * 0.1), shade(color, 0.07))
	for _, side in SIDES do
		for i = 0, 4 do
			local r = b.Y * (0.1 + (i % 3) * 0.02)
			Rig.block(rig, "Body", v3(0.07, r, r), v3(side * (b.X / 2 + 0.045), midY - b.Y * (0.08 + (i % 2) * 0.16), b.Z * (0.44 - i * 0.18)), shade(color, if i % 2 == 0 then -0.15 else 0.18), rot(math.pi / 4, 0, 0))
		end
	end
	if not (l.id == "Spino" or l.id == "RainbowRex" or l.id == "Rex" or l.id == "MegaRex") then
		for i = 0, 3 do -- spine ridge
			wedge(rig, "Body", v3(0.2, 0.34 + (i % 2) * 0.1, 0.42), v3(0, topY + b.Y * 0.12 + 0.12, frontZ + b.Z * (0.18 + i * 0.22)), shade(l.stripe, 0.12), nil, if l.glow then Enum.Material.Neon else nil)
		end
	end
	stripes(rig, l, b, midY)
	if l.number then
		jersey(rig, l, b, midY, 0)
	end

	-- big drumstick legs with sneakers
	for name, s in { LegFL = -1, LegFR = 1 } :: { [string]: any } do
		local x, hip, knee = s * (b.X / 2 - w * 0.1), leg + b.Y * 0.3, leg * 0.55
		Rig.bone(rig, name, "Body", v3(x, hip, 0.1))
		soft(rig, name, v3(w * 1.25, hip - knee + 0.25, w * 2), v3(x, (hip + knee) / 2, 0.1), shade(color, 0.05), w * 0.13)
		Rig.bone(rig, name .. "2", name, v3(x, knee, 0.1))
		Rig.block(rig, name .. "2", v3(w * 0.8, knee, w * 0.85), v3(x, knee / 2, 0.15), shade(color, -0.06))
		Rig.block(rig, name .. "2", v3(w * 0.92, knee * 0.25, w * 0.97), v3(x, knee * 0.66, 0.15), WHITE) -- sock
		sneaker(rig, name .. "2", x, 0.1, w, l.kit)
	end

	-- arms with sweatbands and little claws
	local armLen = if l.tinyArms then b.Y * 0.42 else b.Y * 0.62
	local aw = math.max(b.X * 0.2, 0.26)
	local shoulder = v3(b.X / 2 + aw * 0.3, midY + b.Y * 0.16, frontZ + b.Z * 0.08)
	for name, s in { WingL = -1, WingR = 1 } :: { [string]: any } do
		local p = v3(s * shoulder.X, shoulder.Y, shoulder.Z)
		Rig.bone(rig, name, "Body", p)
		Rig.block(rig, name, v3(aw * 1.15, armLen * 0.62, aw * 1.15), p - v3(0, armLen * 0.26, 0), shade(color, 0.05))
		local elbow = p - v3(0, armLen * 0.52, 0)
		Rig.bone(rig, name .. "2", name, elbow)
		Rig.block(rig, name .. "2", v3(aw, aw, armLen * 0.75), elbow - v3(0, 0, armLen * 0.36), color)
		Rig.block(rig, name .. "2", v3(aw * 1.25, aw * 1.25, armLen * 0.2), elbow - v3(0, 0, armLen * 0.5), l.kit)
		for i = -1, 1 do
			Rig.block(rig, name .. "2", v3(aw * 0.26, aw * 0.3, 0.26), elbow - v3(i * aw * 0.36, 0, armLen * 0.75 + 0.1), IVORY)
		end
	end

	-- neck, head, snout and a jaw that opens
	local neckBase = v3(0, topY - 0.35, frontZ + 0.25)
	local hc = v3(0, topY + l.neck + h.Y / 2 - 0.3, frontZ - h.Z * 0.2)
	local front, top = hc.Z - h.Z / 2, hc.Y + h.Y / 2
	local c: Ctx = { l = l, b = b, h = h, hc = hc, front = front, top = top, midY = midY, topY = topY, frontZ = frontZ, backZ = backZ, leg = leg }
	Rig.bone(rig, "Head", "Body", neckBase)
	soft(rig, "Head", v3(h.X * 0.66, l.neck + 0.9, h.Z * 0.7), v3(0, neckBase.Y + l.neck / 2 + 0.1, frontZ + 0.1), if l.rainbow then RAINBOW[2] else color, 0.08)
	Rig.block(rig, "Head", v3(h.X * 0.46, l.neck + 0.6, 0.1), v3(0, neckBase.Y + l.neck / 2 + 0.1, frontZ + 0.1 - h.Z * 0.36), l.belly)
	soft(rig, "Head", h, hc, color, h.X * 0.09)
	face(rig, c, color)
	headband(rig, c)
	local upperY = hc.Y - h.Y * 0.24
	local snoutColor = l.beak or shade(color, 0.08)
	soft(rig, "Head", v3(sn.X, sn.Y * 0.72, sn.Z), v3(0, upperY, front - sn.Z / 2 + 0.1), snoutColor, 0.05)
	for _, s in SIDES do
		Rig.block(rig, "Head", v3(0.12, 0.12, 0.08), v3(s * sn.X * 0.24, upperY + sn.Y * 0.14, front - sn.Z + 0.07), shade(color, -0.5))
	end
	-- sloped nose bridge, brow ridges and cheeks
	wedge(rig, "Head", v3(sn.X * 0.72, h.Y * 0.26, sn.Z * 0.8), v3(0, upperY + sn.Y * 0.36 + h.Y * 0.1, front - sn.Z * 0.34), shade(snoutColor, 0.06))
	wedge(rig, "Head", v3(h.X * 0.9, h.Y * 0.24, h.Z * 0.5), v3(0, top + h.Y * 0.09, hc.Z + h.Z * 0.2), shade(color, 0.1))
	for _, s in SIDES do
		Rig.block(rig, "Head", v3(h.X * 0.32, h.Y * 0.1, 0.2), v3(s * h.X * 0.29, hc.Y + h.Y * 0.4, front - 0.05), shade(color, -0.18), rot(0, 0, s * 0.12))
		Rig.block(rig, "Head", v3(0.12, h.Y * 0.34, h.Z * 0.4), v3(s * h.X * 0.53, hc.Y - h.Y * 0.2, hc.Z + h.Z * 0.12), shade(color, 0.16))
		Rig.block(rig, "Head", v3(0.08, h.Y * 0.16, h.Z * 0.16), v3(s * h.X * 0.55, hc.Y + h.Y * 0.08, hc.Z + h.Z * 0.2), shade(color, -0.45)) -- ear
	end
	local jawY = upperY - sn.Y * 0.36
	Rig.bone(rig, "Jaw", "Head", v3(0, jawY, front + 0.1))
	Rig.block(rig, "Jaw", v3(sn.X * 0.88, sn.Y * 0.36, sn.Z * 0.92), v3(0, jawY - sn.Y * 0.18, front - sn.Z / 2 + 0.12), if l.beak then shade(l.beak, -0.12) else l.belly)
	Rig.block(rig, "Jaw", v3(sn.X * 0.5, 0.06, sn.Z * 0.7), v3(0, jawY + 0.02, front - sn.Z / 2 + 0.15), rgb(255, 120, 140)) -- tongue
	if l.teeth then
		for _, s in SIDES do
			for i = 0, 2 do
				Rig.block(rig, "Head", v3(0.1, 0.24, 0.16), v3(s * sn.X * 0.47, upperY - sn.Y * 0.4, front - sn.Z * (0.2 + i * 0.32)), WHITE)
			end
			Rig.block(rig, "Head", v3(0.18, 0.24, 0.1), v3(s * sn.X * 0.24, upperY - sn.Y * 0.4, front - sn.Z + 0.1), WHITE)
			Rig.block(rig, "Jaw", v3(0.14, 0.2, 0.1), v3(s * sn.X * 0.36, jawY + 0.06, front - sn.Z * 0.86), WHITE)
		end
	end
	dinoTail(rig, l, v3(0, midY + b.Y * 0.1, backZ - 0.15), b.X * 0.52, b.Y * 0.5, l.tail)
	addBall(rig, l, shoulder.X + 0.35, shoulder.Z - armLen * 0.9 - 0.25, shoulder.Y - armLen * 0.35, "arm")
	return finishRig(rig, c)
end

local function buildFlyer(l: any): Rig.Rig
	local rig = Rig.new()
	local b, h, leg = l.body, l.head, l.leg
	local color = l.color
	local midY, topY = leg + b.Y / 2, leg + b.Y
	local frontZ, backZ = -b.Z / 2, b.Z / 2
	Rig.bone(rig, "Body", nil, v3(0, midY, 0))
	soft(rig, "Body", b, v3(0, midY, 0), color, 0.13)
	Rig.block(rig, "Body", v3(b.X * 0.7, 0.2, b.Z * 0.85), v3(0, leg + 0.02, 0), l.belly)
	Rig.block(rig, "Body", v3(b.X * 0.7, b.Y * 0.75, 0.14), v3(0, midY, frontZ - 0.03), l.belly)
	for name, s in { LegFL = -1, LegFR = 1 } :: { [string]: any } do
		Rig.bone(rig, name, "Body", v3(s * 0.38, leg + 0.1, 0.5))
		Rig.block(rig, name, v3(0.26, leg, 0.26), v3(s * 0.38, leg / 2 + 0.1, 0.5), shade(color, -0.1))
		sneaker(rig, name, s * 0.38, 0.5, 0.36, l.kit)
	end
	for name, s in { WingL = -1, WingR = 1 } :: { [string]: any } do
		local x0, y = b.X * 0.42, topY - 0.2
		local skin = l.membrane
		Rig.bone(rig, name, "Body", v3(s * x0, y, -0.2))
		Rig.block(rig, name, v3(2, 0.3, 0.34), v3(s * (x0 + 1), y + 0.03, -0.8), color)
		Rig.block(rig, name, v3(1.95, 0.1, 1.9), v3(s * (x0 + 0.97), y, 0.2), skin)
		Rig.block(rig, name, v3(0.12, 0.16, 1.9), v3(s * (x0 + 1), y + 0.03, 0.2), shade(skin, -0.18))
		for i = -1, 1 do -- wing fingers
			Rig.block(rig, name, v3(0.12, 0.14, 0.4), v3(s * (x0 + 1.9) + i * 0.16, y + 0.1, -1.1), IVORY)
		end
		Rig.bone(rig, name .. "2", name, v3(s * (x0 + 1.95), y, -0.2))
		Rig.block(rig, name .. "2", v3(2.2, 0.24, 0.28), v3(s * (x0 + 3), y + 0.03, -0.72), color, rot(0, s * -0.12, 0))
		Rig.block(rig, name .. "2", v3(0.95, 0.09, 1.55), v3(s * (x0 + 2.4), y, 0.05), skin)
		Rig.block(rig, name .. "2", v3(0.75, 0.09, 1.05), v3(s * (x0 + 3.2), y, -0.15), shade(skin, 0.15))
		Rig.block(rig, name .. "2", v3(0.55, 0.09, 0.6), v3(s * (x0 + 3.8), y, -0.35), shade(skin, 0.3))
	end
	local hc = v3(0, topY + h.Y * 0.4, frontZ - h.Z * 0.35)
	local front, top = hc.Z - h.Z / 2, hc.Y + h.Y / 2
	local c: Ctx = { l = l, b = b, h = h, hc = hc, front = front, top = top, midY = midY, topY = topY, frontZ = frontZ, backZ = backZ, leg = leg }
	Rig.bone(rig, "Head", "Body", v3(0, topY - 0.3, frontZ + 0.2))
	soft(rig, "Head", v3(0.6, 0.8, 0.7), v3(0, topY - 0.05, frontZ), color, 0.08)
	soft(rig, "Head", h, hc, color, 0.1)
	face(rig, c, color)
	headband(rig, c)
	for i = 0, 2 do -- crest sweeping back
		Rig.block(rig, "Head", v3(0.2, 0.55 - i * 0.12, 0.75), v3(0, top + 0.1 + i * 0.22, hc.Z + 0.4 + i * 0.5), if i % 2 == 0 then l.kit else l.membrane, rot(-0.4, 0, 0))
	end
	for i = 0, 1 do
		Rig.block(rig, "Head", v3(0.5 - i * 0.16, 0.26 - i * 0.05, 0.9), v3(0, hc.Y - 0.14, front - 0.35 - i * 0.75), shade(l.beak, i * 0.18))
	end
	Rig.bone(rig, "Jaw", "Head", v3(0, hc.Y - 0.3, front))
	Rig.block(rig, "Jaw", v3(0.4, 0.16, 1.4), v3(0, hc.Y - 0.36, front - 0.6), shade(l.beak, -0.15))
	dinoTail(rig, l, v3(0, midY + 0.1, backZ - 0.1), 0.4, 0.4, 1.2)
	addBall(rig, l, 0, 0.3, 2.6, "air")
	return finishRig(rig, c)
end

-- Colour and material of a block for a rare version. `t` animates the rainbow.
function Dinos.paint(block: Rig.Block, mutation: string?, index: number, t: number): (Color3, Enum.Material)
	local m = mutation and Config.MutationById[mutation]
	if not m then
		return block.color, block.material
	end
	local c = block.color
	local light = c.R * 0.35 + c.G * 0.5 + c.B * 0.15
	if m.id == "Rainbow" then
		local hue = (index * 0.013 + t) % 1
		return Color3.fromHSV(hue, 0.75 - light * 0.35, 0.65 + light * 0.35), block.material
	end
	-- keep the light and dark parts readable, just in the new colour
	local tinted = m.color:Lerp(BLACK, math.clamp(0.62 - light * 0.75, 0, 0.6)):Lerp(WHITE, math.clamp(light * 0.75 - 0.4, 0, 0.45))
	return tinted, if block.material == Enum.Material.Neon then block.material elseif m.id == "Silver" then Enum.Material.Metal elseif m.id == "Diamond" then Enum.Material.Glass else Enum.Material.Foil
end

local cache: { [string]: Rig.Rig } = {}
function Dinos.rig(id: string): Rig.Rig
	if not cache[id] then
		local def = Dinos.Species[id]
		def.look.id = id
		local rig = if def.look.kind == "quad" then buildQuad(def.look) elseif def.look.kind == "flyer" then buildFlyer(def.look) else buildBiped(def.look)
		cache[id] = Rig.scaled(rig, def.scale)
	end
	return cache[id]
end

-- Rough bounding radius, used by the server to sanity-check hits.
function Dinos.radius(id: string): number
	local def = Dinos.Species[id]
	local body = def.look.body
	return math.max(Dinos.rig(id).height / 2, body.Z / 2 + def.look.head.Z * 0.7) * 1.1 + 0.5
end

return Dinos
