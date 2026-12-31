--!strict
-- All the critters: stats plus the blocks they are built from.
local Rig = require(script.Parent.Rig)

local rgb = Color3.fromRGB
local v3 = Vector3.new
local WHITE = rgb(250, 250, 250)
local BLACK = rgb(28, 28, 34)
local PINK = rgb(255, 160, 180)
local GOLD = rgb(255, 205, 50)

local Animals = {}

export type Species = {
	name: string, rarity: string, weight: number, coins: number, hp: number,
	gait: string, walk: number, run: number, scale: number, fly: boolean?, look: any,
}

-- gait: walk | hop | waddle | fly
Animals.Species = {
	Bunny = { name = "Bunny", rarity = "Common", weight = 16, coins = 10, hp = 1, gait = "hop", walk = 9, run = 24, scale = 1.1,
		look = { kind = "quad", body = v3(1.6, 1.5, 2), leg = 0.6, legW = 0.55, head = v3(1.5, 1.4, 1.4), neck = 0.7,
			color = rgb(240, 235, 230), belly = WHITE, ears = "long", tail = "puff", nose = PINK } },
	Chicken = { name = "Chicken", rarity = "Common", weight = 16, coins = 10, hp = 1, gait = "waddle", walk = 6, run = 20, scale = 1.1,
		look = { kind = "bird", body = v3(1.7, 1.6, 2), leg = 0.8, head = v3(1.1, 1.3, 1.1), color = WHITE, wing = rgb(235, 230, 220),
			beak = rgb(255, 170, 40), comb = rgb(230, 50, 50) } },
	Pig = { name = "Pig", rarity = "Common", weight = 14, coins = 14, hp = 1, gait = "walk", walk = 6, run = 18, scale = 1.15,
		look = { kind = "quad", body = v3(2.2, 2, 3), leg = 0.8, legW = 0.7, head = v3(1.8, 1.7, 1.5), neck = 0.2,
			color = rgb(255, 170, 190), ears = "flop", tail = "curl", snout = rgb(240, 130, 160) } },
	Sheep = { name = "Sheep", rarity = "Common", weight = 13, coins = 14, hp = 1, gait = "walk", walk = 5, run = 17, scale = 1.15,
		look = { kind = "quad", body = v3(2.4, 2.2, 3), leg = 1, legW = 0.55, head = v3(1.3, 1.4, 1.4), neck = 0.6,
			color = rgb(245, 245, 240), headColor = rgb(70, 62, 66), legColor = rgb(70, 62, 66), ears = "side", tail = "puff", wool = true } },
	Cow = { name = "Cow", rarity = "Common", weight = 10, coins = 18, hp = 2, gait = "walk", walk = 5, run = 16, scale = 1.3,
		look = { kind = "quad", body = v3(2.4, 2.3, 3.6), leg = 1.3, legW = 0.7, head = v3(1.6, 1.6, 1.6), neck = 0.7,
			color = WHITE, ears = "side", tail = "rope", snout = PINK, horns = rgb(225, 215, 190), spots = BLACK } },
	Frog = { name = "Frog", rarity = "Uncommon", weight = 9, coins = 25, hp = 1, gait = "hop", walk = 12, run = 28, scale = 1,
		look = { kind = "quad", body = v3(2, 1.1, 2), leg = 0.5, legW = 0.6, head = v3(2, 1, 1.2), neck = 0.4,
			color = rgb(90, 205, 80), belly = rgb(215, 245, 150), ears = "frog", tail = "none" } },
	Penguin = { name = "Lost Penguin", rarity = "Uncommon", weight = 8, coins = 28, hp = 1, gait = "waddle", walk = 5, run = 16, scale = 1.15,
		look = { kind = "bird", body = v3(1.8, 2.4, 1.6), leg = 0.35, head = v3(1.5, 1.3, 1.3), color = rgb(45, 50, 70), wing = rgb(45, 50, 70),
			beak = rgb(255, 160, 40), front = WHITE, scarf = rgb(230, 60, 60) } },
	Fox = { name = "Fox", rarity = "Uncommon", weight = 9, coins = 30, hp = 1, gait = "walk", walk = 9, run = 30, scale = 1.05,
		look = { kind = "quad", body = v3(1.5, 1.4, 2.8), leg = 1.1, legW = 0.45, head = v3(1.5, 1.3, 1.3), neck = 0.7,
			color = rgb(245, 130, 50), belly = WHITE, legColor = rgb(80, 50, 45), ears = "pointy", tail = "bushy", snout = WHITE } },
	Duck = { name = "Duck", rarity = "Uncommon", weight = 9, coins = 35, hp = 1, gait = "fly", walk = 24, run = 40, scale = 1.2, fly = true,
		look = { kind = "bird", body = v3(1.5, 1.2, 2.4), leg = 0.3, head = v3(1.1, 1.1, 1.1), color = rgb(150, 110, 80), wing = rgb(120, 88, 66),
			headColor = rgb(35, 140, 80), beak = rgb(255, 200, 50), bigWings = true } },
	Deer = { name = "Deer", rarity = "Rare", weight = 6, coins = 60, hp = 2, gait = "walk", walk = 8, run = 34, scale = 1.25,
		look = { kind = "quad", body = v3(1.7, 1.7, 3.1), leg = 2.1, legW = 0.45, head = v3(1.2, 1.2, 1.5), neck = 1.6,
			color = rgb(190, 125, 75), belly = rgb(240, 215, 180), ears = "side", tail = "puff", snout = rgb(120, 80, 55), antlers = rgb(110, 80, 60) } },
	Bear = { name = "Bear", rarity = "Rare", weight = 5, coins = 75, hp = 4, gait = "walk", walk = 6, run = 24, scale = 1.6,
		look = { kind = "quad", body = v3(2.6, 2.4, 3.6), leg = 1.2, legW = 0.95, head = v3(1.9, 1.7, 1.6), neck = 0.8,
			color = rgb(125, 82, 55), ears = "round", tail = "puff", snout = rgb(205, 165, 125) } },
	Parrot = { name = "Parrot", rarity = "Rare", weight = 5, coins = 80, hp = 1, gait = "fly", walk = 30, run = 46, scale = 1.25, fly = true,
		look = { kind = "bird", body = v3(1.3, 1.3, 2.2), leg = 0.3, head = v3(1.1, 1.2, 1.1), color = rgb(235, 55, 60), wing = rgb(40, 120, 240),
			beak = rgb(50, 50, 60), bigWings = true, tailColor = rgb(255, 210, 50), wingTip = rgb(255, 210, 50) } },
	Giraffe = { name = "Giraffe", rarity = "Epic", weight = 3, coins = 150, hp = 4, gait = "walk", walk = 8, run = 26, scale = 1.5,
		look = { kind = "quad", body = v3(2, 2, 3.2), leg = 3.2, legW = 0.55, head = v3(1.3, 1.2, 1.8), neck = 5,
			color = rgb(255, 210, 100), ears = "side", tail = "rope", snout = rgb(255, 235, 180), ossicones = true, spots = rgb(175, 105, 50) } },
	Elephant = { name = "Elephant", rarity = "Epic", weight = 3, coins = 170, hp = 6, gait = "walk", walk = 5, run = 20, scale = 1.9,
		look = { kind = "quad", body = v3(3, 2.8, 4), leg = 1.6, legW = 1.1, head = v3(2.2, 2.1, 1.8), neck = 0.9,
			color = rgb(150, 165, 190), ears = "huge", tail = "rope", trunk = true, tusks = true } },
	Unicorn = { name = "Unicorn", rarity = "Mythic", weight = 1.3, coins = 500, hp = 4, gait = "walk", walk = 12, run = 44, scale = 1.4,
		look = { kind = "quad", body = v3(1.8, 1.8, 3.2), leg = 2, legW = 0.55, head = v3(1.2, 1.3, 1.8), neck = 1.6,
			color = rgb(255, 245, 255), ears = "pointy", tail = "rainbow", mane = true, horn = true, hoof = rgb(255, 150, 220) } },
	Dragon = { name = "Baby Dragon", rarity = "Mythic", weight = 1.2, coins = 600, hp = 5, gait = "fly", walk = 26, run = 42, scale = 1.8, fly = true,
		look = { kind = "quad", body = v3(1.8, 1.7, 3), leg = 0.8, legW = 0.6, head = v3(1.7, 1.5, 1.7), neck = 1,
			color = rgb(150, 80, 230), belly = rgb(255, 220, 120), ears = "none", tail = "dragon", horns = rgb(255, 220, 120), spikes = true, wings = true } },
	MegaChicken = { name = "MEGA CHICKEN", rarity = "Boss", weight = 0, coins = 600, hp = 30, gait = "waddle", walk = 14, run = 20, scale = 9,
		look = { kind = "bird", body = v3(1.9, 1.7, 2.1), leg = 1, head = v3(1.2, 1.3, 1.1), color = rgb(255, 235, 200), wing = rgb(230, 110, 60),
			beak = rgb(255, 170, 40), comb = rgb(230, 40, 50), crown = true, angry = true } },
} :: { [string]: Species }

local RAINBOW = { rgb(255, 90, 90), rgb(255, 170, 60), rgb(255, 235, 90), rgb(100, 225, 120), rgb(90, 180, 255), rgb(190, 110, 255) }

local function face(rig: Rig.Rig, size: Vector3, center: Vector3, angry: boolean?)
	-- Big blocky eyes that sit on the front of the head, plus hidden X eyes for bonked critters.
	local front = center.Z - size.Z / 2
	local e = math.clamp(size.X * 0.24, 0.26, 0.5)
	for side = -1, 1, 2 do
		local x = side * size.X * 0.27
		local y = center.Y + size.Y * 0.12
		Rig.block(rig, "Head", v3(e, e * 1.35, 0.1), v3(x, y, front - 0.02), BLACK, { tag = "eye" })
		Rig.block(rig, "Head", v3(e * 0.45, e * 0.45, 0.06), v3(x - e * 0.18, y + e * 0.32, front - 0.07), WHITE, { tag = "eye" })
		for r = -1, 1, 2 do
			Rig.block(rig, "Head", v3(e * 1.6, e * 0.32, 0.1), v3(x, y, front - 0.04), BLACK,
				{ tag = "dead", transparency = 1, rot = CFrame.Angles(0, 0, r * math.pi / 4) })
		end
		if angry then
			Rig.block(rig, "Head", v3(e * 1.7, e * 0.45, 0.14), v3(x, y + e * 0.85, front - 0.06), BLACK,
				{ rot = CFrame.Angles(0, 0, side * 0.45) })
		end
	end
end

local function buildQuad(l: any): Rig.Rig
	local rig = Rig.new()
	local b, h, leg, w = l.body, l.head, l.leg, l.legW
	local color = l.color
	local headColor = l.headColor or color
	local legColor = l.legColor or color
	local midY = leg + b.Y / 2
	local topY = leg + b.Y
	local frontZ, backZ = -b.Z / 2, b.Z / 2

	Rig.bone(rig, "Body", nil, v3(0, midY, 0))
	Rig.block(rig, "Body", b, v3(0, midY, 0), color)
	if l.belly then
		Rig.block(rig, "Body", v3(b.X * 0.8, b.Y * 0.4, b.Z * 0.9), v3(0, leg + b.Y * 0.17, 0), l.belly)
	end
	if l.wool then
		Rig.block(rig, "Body", v3(b.X + 0.35, b.Y * 0.65, b.Z * 0.75), v3(0, midY + 0.15, 0), color)
		Rig.block(rig, "Body", v3(b.X * 0.8, b.Y + 0.35, b.Z * 0.8), v3(0, midY + 0.1, 0), color)
	end
	if l.spots then
		for i, s in { v3(1, 0.25, -0.25), v3(-1, 0.1, 0.2), v3(1, -0.15, 0.28), v3(-1, 0.2, -0.3) } do
			Rig.block(rig, "Body", v3(0.1, b.Y * 0.36, b.Z * (0.2 + 0.04 * i)),
				v3(s.X * b.X / 2, midY + s.Y * b.Y, s.Z * b.Z), l.spots)
		end
		Rig.block(rig, "Body", v3(b.X * 0.5, 0.1, b.Z * 0.3), v3(b.X * 0.1, topY, b.Z * 0.1), l.spots)
	end
	if l.spikes then
		for i = 0, 3 do
			Rig.block(rig, "Body", v3(0.25, 0.5, 0.5), v3(0, topY + 0.1, frontZ + b.Z * (0.15 + 0.23 * i)), l.belly,
				{ rot = CFrame.Angles(math.pi / 4, 0, 0) })
		end
	end

	-- Legs
	for name, s in { LegFL = v3(-1, 0, -1), LegFR = v3(1, 0, -1), LegBL = v3(-1, 0, 1), LegBR = v3(1, 0, 1) } :: { [string]: any } do
		local x = s.X * (b.X / 2 - w / 2)
		local z = s.Z * (b.Z / 2 - w / 2)
		Rig.bone(rig, name, "Body", v3(x, leg + 0.15, z))
		Rig.block(rig, name, v3(w, leg + 0.15, w), v3(x, (leg + 0.15) / 2, z), legColor)
		if l.hoof then
			Rig.block(rig, name, v3(w + 0.08, 0.35, w + 0.08), v3(x, 0.18, z), l.hoof)
		end
	end

	-- Head & neck
	local neckBase = v3(0, topY - 0.4, frontZ + 0.3)
	local hc = v3(0, topY - 0.4 + l.neck + h.Y / 2 - 0.3, frontZ - h.Z / 2 + 0.35)
	Rig.bone(rig, "Head", "Body", neckBase)
	if l.neck > 1.2 then
		local nw = b.X * 0.48
		Rig.block(rig, "Head", v3(nw, l.neck + 0.4, nw), v3(0, neckBase.Y + l.neck / 2, frontZ + 0.2), color)
		if l.spots then
			for i = 1, 4 do
				Rig.block(rig, "Head", v3(nw + 0.08, l.neck * 0.1, nw * 0.5),
					v3(0, neckBase.Y + l.neck * (0.16 + 0.19 * i), frontZ + 0.2 + (i % 2 - 0.5) * nw * 0.4), l.spots)
			end
		end
	end
	Rig.block(rig, "Head", h, hc, headColor, { name = "HeadBlock" })
	face(rig, h, hc)
	local front = hc.Z - h.Z / 2
	if l.snout then
		local sn = v3(h.X * 0.6, h.Y * 0.4, 0.45)
		local sc = v3(0, hc.Y - h.Y * 0.24, front - 0.2)
		Rig.block(rig, "Head", sn, sc, l.snout)
		if l.tail == "curl" or l.horns then
			for side = -1, 1, 2 do
				Rig.block(rig, "Head", v3(0.18, 0.26, 0.06), v3(side * sn.X * 0.24, sc.Y, sc.Z - 0.23), rgb(150, 60, 90))
			end
		else
			Rig.block(rig, "Head", v3(sn.X * 0.5, 0.25, 0.15), v3(0, sc.Y + sn.Y / 2 - 0.08, sc.Z - 0.2), BLACK)
		end
	elseif l.nose then
		Rig.block(rig, "Head", v3(0.3, 0.22, 0.14), v3(0, hc.Y - h.Y * 0.14, front - 0.04), l.nose)
		Rig.block(rig, "Head", v3(0.42, 0.34, 0.08), v3(0, hc.Y - h.Y * 0.38, front - 0.03), WHITE)
	elseif l.ears == "frog" then
		Rig.block(rig, "Head", v3(h.X * 0.7, 0.1, 0.06), v3(0, hc.Y - h.Y * 0.28, front - 0.02), rgb(50, 110, 50))
	end
	if l.trunk then
		Rig.bone(rig, "Trunk", "Head", v3(0, hc.Y - 0.2, front))
		Rig.block(rig, "Trunk", v3(0.75, 1.3, 0.75), v3(0, hc.Y - 0.75, front - 0.25), color)
		Rig.bone(rig, "Trunk2", "Trunk", v3(0, hc.Y - 1.35, front - 0.25))
		Rig.block(rig, "Trunk2", v3(0.6, 1.2, 0.6), v3(0, hc.Y - 1.85, front - 0.3), color)
	end
	if l.tusks then
		for side = -1, 1, 2 do
			Rig.block(rig, "Head", v3(0.28, 0.28, 1.1), v3(side * 0.75, hc.Y - 0.7, front - 0.4), WHITE, { rot = CFrame.Angles(0.35, 0, 0) })
		end
	end
	if l.horns then
		for side = -1, 1, 2 do
			Rig.block(rig, "Head", v3(0.28, 0.75, 0.28), v3(side * h.X * 0.36, hc.Y + h.Y / 2 + 0.25, hc.Z), l.horns,
				{ rot = CFrame.Angles(0, 0, -side * 0.35) })
		end
	end
	if l.ossicones then
		for side = -1, 1, 2 do
			Rig.block(rig, "Head", v3(0.18, 0.6, 0.18), v3(side * 0.3, hc.Y + h.Y / 2 + 0.25, hc.Z + 0.3), color)
			Rig.block(rig, "Head", v3(0.32, 0.28, 0.32), v3(side * 0.3, hc.Y + h.Y / 2 + 0.6, hc.Z + 0.3), l.spots)
		end
	end
	if l.antlers then
		for side = -1, 1, 2 do
			local top = hc.Y + h.Y / 2
			Rig.block(rig, "Head", v3(0.2, 1.5, 0.2), v3(side * 0.65, top + 0.6, hc.Z + 0.2), l.antlers, { rot = CFrame.Angles(0, 0, -side * 0.5) })
			Rig.block(rig, "Head", v3(0.18, 0.8, 0.18), v3(side * 0.75, top + 1, hc.Z - 0.1), l.antlers, { rot = CFrame.Angles(-0.4, 0, side * 0.4) })
			Rig.block(rig, "Head", v3(0.18, 0.7, 0.18), v3(side * 1.15, top + 1.3, hc.Z + 0.2), l.antlers, { rot = CFrame.Angles(0, 0, -side * 1.1) })
		end
	end
	if l.horn then
		for i = 0, 3 do
			local s = 0.42 - i * 0.09
			Rig.block(rig, "Head", v3(s, 0.4, s), v3(0, hc.Y + h.Y / 2 + 0.15 + i * 0.36, front + 0.4 - i * 0.1),
				if i % 2 == 0 then GOLD else rgb(255, 235, 150), { material = Enum.Material.Neon })
		end
	end
	if l.mane then
		for i, c in RAINBOW do
			Rig.block(rig, "Head", v3(0.4, 0.5, 0.55), v3(0, hc.Y + h.Y / 2 + 0.15 - (i - 1) * 0.42, hc.Z + 0.35 + math.min(i, 3) * 0.24), c)
		end
	end

	-- Ears
	local earTop = hc.Y + h.Y / 2
	for name, side in { EarL = -1, EarR = 1 } :: { [string]: any } do
		local kind = l.ears
		if kind == "none" then
			continue
		end
		local x = side * h.X * 0.3
		Rig.bone(rig, name, "Head", v3(if kind == "side" or kind == "huge" then side * h.X / 2 else x, earTop - 0.1, hc.Z + 0.1))
		if kind == "long" then
			Rig.block(rig, name, v3(0.42, 1.7, 0.28), v3(x, earTop + 0.75, hc.Z + 0.1), headColor)
			Rig.block(rig, name, v3(0.22, 1.3, 0.1), v3(x, earTop + 0.75, hc.Z - 0.04), PINK)
		elseif kind == "flop" then
			Rig.block(rig, name, v3(0.55, 0.65, 0.2), v3(side * h.X * 0.36, earTop + 0.05, front + 0.15), l.snout, { rot = CFrame.Angles(-0.5, 0, side * 0.2) })
		elseif kind == "side" then
			Rig.block(rig, name, v3(0.75, 0.38, 0.25), v3(side * (h.X / 2 + 0.3), earTop - 0.3, hc.Z + 0.1), headColor, { rot = CFrame.Angles(0, 0, -side * 0.25) })
		elseif kind == "huge" then
			Rig.block(rig, name, v3(1.7, 2, 0.22), v3(side * (h.X / 2 + 0.75), hc.Y + 0.1, hc.Z + 0.3), headColor)
			Rig.block(rig, name, v3(1.2, 1.45, 0.1), v3(side * (h.X / 2 + 0.75), hc.Y + 0.1, hc.Z + 0.17), rgb(235, 170, 190))
		elseif kind == "round" then
			Rig.block(rig, name, v3(0.6, 0.6, 0.3), v3(side * h.X * 0.4, earTop + 0.15, hc.Z + 0.1), headColor)
			Rig.block(rig, name, v3(0.35, 0.35, 0.1), v3(side * h.X * 0.4, earTop + 0.15, hc.Z - 0.06), l.snout or PINK)
		elseif kind == "frog" then
			Rig.block(rig, name, v3(0.65, 0.65, 0.65), v3(side * h.X * 0.3, earTop + 0.2, hc.Z), headColor)
			Rig.block(rig, name, v3(0.42, 0.42, 0.1), v3(side * h.X * 0.3, earTop + 0.24, hc.Z - 0.33), WHITE)
			Rig.block(rig, name, v3(0.22, 0.28, 0.1), v3(side * h.X * 0.3, earTop + 0.24, hc.Z - 0.37), BLACK)
		else -- pointy
			Rig.block(rig, name, v3(0.45, 0.5, 0.25), v3(x, earTop + 0.15, hc.Z + 0.1), headColor)
			Rig.block(rig, name, v3(0.25, 0.4, 0.22), v3(x, earTop + 0.5, hc.Z + 0.1), legColor)
		end
	end

	-- Tail
	if l.tail ~= "none" then
		local ty = topY - 0.35
		Rig.bone(rig, "Tail", "Body", v3(0, ty, backZ))
		if l.tail == "puff" then
			Rig.block(rig, "Tail", v3(0.65, 0.65, 0.5), v3(0, ty, backZ + 0.2), l.belly or color)
		elseif l.tail == "curl" then
			Rig.block(rig, "Tail", v3(0.2, 0.2, 0.45), v3(0, ty, backZ + 0.2), l.snout)
			Rig.block(rig, "Tail", v3(0.2, 0.45, 0.2), v3(0, ty + 0.2, backZ + 0.42), l.snout)
			Rig.block(rig, "Tail", v3(0.4, 0.2, 0.2), v3(0.12, ty + 0.4, backZ + 0.42), l.snout)
		elseif l.tail == "rope" then
			Rig.block(rig, "Tail", v3(0.2, 1.4, 0.2), v3(0, ty - 0.6, backZ + 0.15), color)
			Rig.block(rig, "Tail", v3(0.38, 0.45, 0.38), v3(0, ty - 1.4, backZ + 0.15), l.spots or legColor)
		elseif l.tail == "bushy" then
			Rig.block(rig, "Tail", v3(0.75, 0.75, 1.5), v3(0, ty + 0.1, backZ + 0.75), color)
			Rig.block(rig, "Tail", v3(0.6, 0.6, 0.55), v3(0, ty + 0.1, backZ + 1.7), WHITE)
		elseif l.tail == "rainbow" then
			for i, c in RAINBOW do
				Rig.block(rig, "Tail", v3(0.5, 0.42, 0.5), v3(0, ty + 0.3 - i * 0.34, backZ + 0.25 + math.sin(i) * 0.12), c)
			end
		elseif l.tail == "dragon" then
			Rig.block(rig, "Tail", v3(0.9, 0.8, 1.2), v3(0, ty - 0.2, backZ + 0.5), color)
			Rig.bone(rig, "Tail2", "Tail", v3(0, ty - 0.2, backZ + 1))
			Rig.block(rig, "Tail2", v3(0.6, 0.55, 1.3), v3(0, ty - 0.2, backZ + 1.6), color)
			Rig.block(rig, "Tail2", v3(0.9, 0.3, 0.9), v3(0, ty - 0.2, backZ + 2.4), l.belly, { rot = CFrame.Angles(0, math.pi / 4, 0) })
		end
	end

	if l.wings then
		for name, side in { WingL = -1, WingR = 1 } :: { [string]: any } do
			Rig.bone(rig, name, "Body", v3(side * b.X * 0.4, topY - 0.1, -0.3))
			Rig.block(rig, name, v3(1.8, 0.2, 1.7), v3(side * (b.X * 0.4 + 0.9), topY - 0.1, -0.2), color)
			Rig.bone(rig, name .. "2", name, v3(side * (b.X * 0.4 + 1.8), topY - 0.1, -0.2))
			Rig.block(rig, name .. "2", v3(1.6, 0.16, 1.2), v3(side * (b.X * 0.4 + 2.55), topY - 0.1, 0), l.belly)
		end
	end

	rig.headPos = hc
	rig.headRadius = math.max(h.X, h.Y) * 0.62
	rig.height = math.max(earTop, topY)
	return rig
end

local function buildBird(l: any): Rig.Rig
	local rig = Rig.new()
	local b, h, leg = l.body, l.head, l.leg
	local midY = leg + b.Y / 2
	local topY = leg + b.Y
	Rig.bone(rig, "Body", nil, v3(0, midY, 0))
	Rig.block(rig, "Body", b, v3(0, midY, 0), l.color)
	if l.front then
		Rig.block(rig, "Body", v3(b.X * 0.75, b.Y * 0.8, 0.12), v3(0, midY - b.Y * 0.06, -b.Z / 2 - 0.02), l.front)
	end

	for name, side in { LegFL = -1, LegFR = 1 } :: { [string]: any } do
		local x = side * b.X * 0.25
		Rig.bone(rig, name, "Body", v3(x, leg + 0.1, 0))
		Rig.block(rig, name, v3(0.22, leg + 0.1, 0.22), v3(x, (leg + 0.1) / 2, 0), l.beak)
		Rig.block(rig, name, v3(0.55, 0.16, 0.7), v3(x, 0.08, -0.2), l.beak)
	end

	for name, side in { WingL = -1, WingR = 1 } :: { [string]: any } do
		if l.bigWings then
			local px = side * b.X * 0.45
			Rig.bone(rig, name, "Body", v3(px, topY - 0.25, -0.1))
			Rig.block(rig, name, v3(1.5, 0.2, 1.4), v3(px + side * 0.75, topY - 0.25, 0), l.wing)
			Rig.bone(rig, name .. "2", name, v3(px + side * 1.5, topY - 0.25, 0))
			Rig.block(rig, name .. "2", v3(1.2, 0.16, 1), v3(px + side * 2.05, topY - 0.25, 0.1), l.wingTip or l.color)
		else
			Rig.bone(rig, name, "Body", v3(side * b.X / 2, topY - 0.25, 0))
			Rig.block(rig, name, v3(0.26, b.Y * 0.68, b.Z * 0.62), v3(side * (b.X / 2 + 0.12), topY - 0.25 - b.Y * 0.32, 0.08), l.wing)
		end
	end

	local base = v3(0, topY - 0.25, -b.Z / 2 + 0.35)
	local hc = v3(0, topY + h.Y / 2 - 0.15, -b.Z / 2 + 0.05)
	local front = hc.Z - h.Z / 2
	local headColor = l.headColor or l.color
	Rig.bone(rig, "Head", "Body", base)
	Rig.block(rig, "Head", h, hc, headColor, { name = "HeadBlock" })
	if l.front then
		Rig.block(rig, "Head", v3(h.X * 0.8, h.Y * 0.6, 0.06), v3(0, hc.Y - h.Y * 0.05, front - 0.01), l.front)
	end
	face(rig, h, hc, l.angry)
	Rig.block(rig, "Head", v3(0.5, 0.2, 0.55), v3(0, hc.Y - 0.12, front - 0.25), l.beak)
	Rig.bone(rig, "Jaw", "Head", v3(0, hc.Y - 0.25, front))
	Rig.block(rig, "Jaw", v3(0.42, 0.14, 0.42), v3(0, hc.Y - 0.3, front - 0.2), l.beak:Lerp(BLACK, 0.15))
	if l.comb then
		for i = 0, 2 do
			Rig.block(rig, "Head", v3(0.24, 0.45 - math.abs(i - 1) * 0.12, 0.32), v3(0, hc.Y + h.Y / 2 + 0.15, hc.Z - 0.3 + i * 0.32), l.comb)
		end
		Rig.block(rig, "Jaw", v3(0.26, 0.4, 0.16), v3(0, hc.Y - 0.52, front - 0.1), l.comb)
	end
	if l.scarf then
		Rig.block(rig, "Head", v3(h.X + 0.25, 0.35, h.Z + 0.3), v3(0, topY - 0.05, hc.Z), l.scarf)
		Rig.block(rig, "Head", v3(0.35, 0.9, 0.16), v3(0.4, topY - 0.55, front - 0.18), l.scarf)
	end
	if l.crown then
		local y = hc.Y + h.Y / 2 + 0.42
		Rig.block(rig, "Head", v3(0.8, 0.22, 0.8), v3(0, y, hc.Z), GOLD, { material = Enum.Material.Neon })
		for i = 0, 3 do
			local a = i * math.pi / 2 + math.pi / 4
			Rig.block(rig, "Head", v3(0.18, 0.35, 0.18), v3(math.cos(a) * 0.45, y + 0.25, hc.Z + math.sin(a) * 0.45), GOLD, { material = Enum.Material.Neon })
		end
	end

	local ty = topY - 0.3
	Rig.bone(rig, "Tail", "Body", v3(0, ty, b.Z / 2))
	for i = -1, 1 do
		Rig.block(rig, "Tail", v3(0.36, 0.2, if l.tailColor then 1.4 else 0.75), v3(i * 0.33, ty + 0.15, b.Z / 2 + (if l.tailColor then 0.6 else 0.25)),
			l.tailColor or l.wing, { rot = CFrame.Angles(0.45, -i * 0.25, 0) })
	end

	rig.headPos = hc
	rig.headRadius = math.max(h.X, h.Y) * 0.65
	rig.height = hc.Y + h.Y / 2
	return rig
end

local cache: { [string]: Rig.Rig } = {}
function Animals.rig(id: string): Rig.Rig
	if not cache[id] then
		local def = Animals.Species[id]
		local rig = if def.look.kind == "quad" then buildQuad(def.look) else buildBird(def.look)
		cache[id] = Rig.scaled(rig, def.scale)
	end
	return cache[id]
end

-- Rough bounding radius, used by the server to sanity-check hits.
function Animals.radius(id: string): number
	local def = Animals.Species[id]
	local body = def.look.body
	return math.max(Animals.rig(id).height / 2, body.Z / 2 + def.look.head.Z * 0.7) * 1.1 + 0.5
end

return Animals
