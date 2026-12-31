--!native
--!strict
-- Turns the sculpted dinosaurs (src/shared/Sculpts) into real skinned meshes with their own skin.
-- Needs "Allow Mesh / Image APIs" switched on in Game Settings > Security once the game is published.
-- If Roblox refuses, Sculpt.failed becomes true and dinos are drawn from smooth simple shapes instead.
local AssetService = game:GetService("AssetService") :: any
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Dinos = require(Shared.Dinos)
local Rig = require(Shared.Rig)

local Sculpt = {}
Sculpt.failed = false -- true when Roblox does not let this game make meshes at all

local TEX = 512
local BUMP = 3.4 -- how deep the scales look
local GLOWS: { [string]: Color3 } = { Cyber = Color3.fromRGB(60, 225, 255), MagmaTrike = Color3.fromRGB(255, 120, 40) }

-- Long jobs take little breaks so the game never freezes while skins are painted.
local started = os.clock()
local sliceEnd = 0
local function breathe()
	if os.clock() > sliceEnd then
		task.wait()
		sliceEnd = os.clock() + (if os.clock() < started + 25 then 0.012 else 0.005)
	end
end

-- ---------------------------------------------------------------- unpacking
local DIGIT = table.create(256, 0)
for i = 1, 64 do
	DIGIT[string.byte("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", i) + 1] = i - 1
end

local function unpack64(text: string): buffer
	local n = #text
	local pad = if string.sub(text, -2) == "==" then 2 elseif string.sub(text, -1) == "=" then 1 else 0
	local out = buffer.create(n // 4 * 3 + 1)
	local at = 0
	for i = 1, n, 4 do
		local a, b, c, d = string.byte(text, i, i + 3)
		-- writes 4 bytes at a time; the extra one is overwritten by the next step
		local v = DIGIT[a + 1] * 262144 + DIGIT[b + 1] * 4096 + DIGIT[c + 1] * 64 + DIGIT[d + 1]
		buffer.writeu8(out, at, v // 65536)
		buffer.writeu8(out, at + 1, v // 256 % 256)
		buffer.writeu8(out, at + 2, v % 256)
		at += 3
		if i % 16384 == 1 then
			breathe()
		end
	end
	local exact = buffer.create(at - pad)
	buffer.copy(exact, 0, out, 0, at - pad)
	return exact
end

local function data(species: string, part: string): buffer
	return unpack64((require :: any)((Shared :: any).Sculpts[species][part]))
end

export type Shape = {
	positions: { Vector3 }, normals: { Vector3 }, uvs: { Vector2 }, faces: { { number } },
	bones: { { number } }, weights: { { number } }, center: Vector3,
}

-- Only the right half is stored. The left half is its mirror image.
function Sculpt.shape(species: string): Shape
	local b = data(species, "Mesh")
	local rig = Dinos.rig(species)
	local nv, nf = buffer.readu16(b, 0), buffer.readu16(b, 2)
	local lx, ly, lz = buffer.readf32(b, 4), buffer.readf32(b, 8), buffer.readf32(b, 12)
	local hx, hy, hz = buffer.readf32(b, 16), buffer.readf32(b, 20), buffer.readf32(b, 24)
	local center = Vector3.new(0, (ly + hy) / 2, (lz + hz) / 2)
	local P, N, U, B, W = 28, 28 + nv * 6, 28 + nv * 9, 28 + nv * 13, 28 + nv * 17
	local F = 28 + nv * 21
	local right, left = rig.meshRight, rig.meshLeft
	local s: Shape = { positions = {}, normals = {}, uvs = {}, faces = {}, bones = {}, weights = {}, center = center }
	local twin = table.create(nv, 0)
	local function vertex(i: number, flip: number, names: { number })
		local x = lx + buffer.readu16(b, P + i * 6) / 65535 * (hx - lx)
		local y = ly + buffer.readu16(b, P + i * 6 + 2) / 65535 * (hy - ly)
		local z = lz + buffer.readu16(b, P + i * 6 + 4) / 65535 * (hz - lz)
		table.insert(s.positions, Vector3.new(x * flip, y, z) - center)
		table.insert(s.normals, Vector3.new(buffer.readi8(b, N + i * 3) * flip, buffer.readi8(b, N + i * 3 + 1), buffer.readi8(b, N + i * 3 + 2)).Unit)
		table.insert(s.uvs, Vector2.new(buffer.readu16(b, U + i * 4) / 65535, buffer.readu16(b, U + i * 4 + 2) / 65535))
		local bones, weights = {}, {}
		for k = 0, 3 do
			local w = buffer.readu8(b, W + i * 4 + k)
			if w > 0 then
				table.insert(bones, names[buffer.readu8(b, B + i * 4 + k) + 1])
				table.insert(weights, w / 255)
			end
		end
		table.insert(s.bones, bones)
		table.insert(s.weights, weights)
	end
	for i = 0, nv - 1 do
		vertex(i, 1, right)
	end
	breathe()
	local seam = 0.0005 * (hx - lx)
	for i = 0, nv - 1 do
		if s.positions[i + 1].X <= seam then
			twin[i + 1] = i + 1 -- on the middle line both halves share the vertex
		else
			vertex(i, -1, left)
			twin[i + 1] = #s.positions
		end
	end
	for i = 0, nf - 1 do
		local v1, v2, v3 = buffer.readu16(b, F + i * 6) + 1, buffer.readu16(b, F + i * 6 + 2) + 1, buffer.readu16(b, F + i * 6 + 4) + 1
		table.insert(s.faces, { v1, v2, v3 })
		local t1, t2, t3 = twin[v1], twin[v2], twin[v3]
		if t1 ~= v1 or t2 ~= v2 or t3 ~= v3 then
			table.insert(s.faces, { t1, t3, t2 })
		end
	end
	return s
end

local function recolor(mutation: string, r: number, g: number, b: number): (number, number, number)
	if mutation == "" then
		return r, g, b
	end
	local light = (r * 0.35 + g * 0.5 + b * 0.15) / 255
	if mutation == "Rainbow" then
		local v = math.clamp(70 + light * 330, 0, 255) -- pale; the shimmer is added on top as a moving tint
		return v, v, v
	end
	local c = Config.MutationById[mutation].color
	local k = 0.22 + light * 1.75
	local white = math.max(0, k - 0.95) * 0.9
	return math.min(255, (c.R * math.min(k, 1) + white) * 255), math.min(255, (c.G * math.min(k, 1) + white) * 255), math.min(255, (c.B * math.min(k, 1) + white) * 255)
end

-- Skin colours as RGBA pixels. Also returns a glow mask for the few that light up.
function Sculpt.colorPixels(species: string, mutation: string): (buffer, buffer?)
	local src = data(species, "Color")
	local out = buffer.create(TEX * TEX * 4)
	local glow = if GLOWS[species] then buffer.create(TEX * TEX * 4) else nil
	local pal = table.create(4, 0)
	local lit = table.create(4, 0)
	local at = 0
	for by = 0, TEX - 1, 4 do
		for bx = 0, TEX - 1, 4 do
			local c0, c1, bits = buffer.readu16(src, at), buffer.readu16(src, at + 2), buffer.readu32(src, at + 4)
			at += 8
			local r0, g0, b0 = recolor(mutation, (c0 // 2048) * 255 / 31, (c0 // 32 % 64) * 255 / 63, (c0 % 32) * 255 / 31)
			local r1, g1, b1 = recolor(mutation, (c1 // 2048) * 255 / 31, (c1 // 32 % 64) * 255 / 63, (c1 % 32) * 255 / 31)
			for i = 0, 3 do
				local t = if i == 0 then 0 elseif i == 1 then 1 elseif i == 2 then 1 / 3 else 2 / 3
				local r, g, b = r0 + (r1 - r0) * t, g0 + (g1 - g0) * t, b0 + (b1 - b0) * t
				pal[i + 1] = r // 1 + (g // 1) * 256 + (b // 1) * 65536 + 4278190080
				if glow then
					local top = math.max(r, g, b)
					local v = math.clamp((top - math.min(r, g, b) - 95) * 2.6, 0, 255) // 1
					lit[i + 1] = (if top > 150 then v else 0) * 65793 + 4278190080
				end
			end
			for y = by, by + 3 do
				local row = (y * TEX + bx) * 4
				for x = 0, 12, 4 do
					local i = bits % 4 + 1
					bits //= 4
					buffer.writeu32(out, row + x, pal[i])
					if glow then
						buffer.writeu32(glow, row + x, lit[i])
					end
				end
			end
		end
		breathe()
	end
	return out, glow
end

-- Turns the height of every scale into a normal map, so light catches the edges.
function Sculpt.normalPixels(species: string): buffer
	local src = data(species, "Bump")
	local h = buffer.create(TEX * TEX)
	local at = 0
	for by = 0, TEX - 1, 4 do
		for bx = 0, TEX - 1, 4 do
			local lo, hi = buffer.readu8(src, at), buffer.readu8(src, at + 1)
			local bitsA = buffer.readu8(src, at + 2) + buffer.readu16(src, at + 3) * 256
			local bitsB = buffer.readu8(src, at + 5) + buffer.readu16(src, at + 6) * 256
			at += 8
			for y = 0, 3 do
				local bits = if y < 2 then bitsA else bitsB
				if y % 2 == 1 then
					bits //= 4096
				end
				local row = (by + y) * TEX + bx
				for x = 0, 3 do
					buffer.writeu8(h, row + x, lo + (hi - lo) * (bits % 8) / 7)
					bits //= 8
				end
			end
		end
		breathe()
	end
	local out = buffer.create(TEX * TEX * 4)
	local k = BUMP / 255
	for y = 0, TEX - 1 do
		local up, down = math.max(y - 1, 0) * TEX, math.min(y + 1, TEX - 1) * TEX
		local row = y * TEX
		for x = 0, TEX - 1 do
			local dx = (buffer.readu8(h, row + math.min(x + 1, TEX - 1)) - buffer.readu8(h, row + math.max(x - 1, 0))) * k
			local dy = (buffer.readu8(h, down + x) - buffer.readu8(h, up + x)) * k
			local inv = 127 / math.sqrt(dx * dx + dy * dy + 1)
			buffer.writeu32(out, (row + x) * 4, (127.5 - dx * inv) // 1 + ((127.5 + dy * inv) // 1) * 256 + ((127.5 + inv) // 1) * 65536 + 4278190080)
		end
		if y % 8 == 0 then
			breathe()
		end
	end
	return out
end

-- ---------------------------------------------------------------- handing it to Roblox
local ContentOf = (Content :: any)

local function picture(pixels: buffer, size: number): any
	local image = AssetService:CreateEditableImage({ Size = Vector2.new(size, size) })
	assert(image, "out of image memory")
	image:WritePixelsBuffer(Vector2.zero, Vector2.new(size, size), pixels)
	local content = ContentOf.fromObject(image)
	-- a finished picture can be stored in a much smaller form
	local ok, _, small = pcall(function()
		return AssetService:CreateDataModelContentAsync(content)
	end)
	if ok and small and small.SourceType == (Enum :: any).ContentSourceType.Opaque then
		image:Destroy()
		return small
	end
	return content
end

local function plain(value: number): any
	local pixels = buffer.create(8 * 8 * 4)
	for i = 0, 63 do
		buffer.writeu32(pixels, i * 4, value * 65793 + 4278190080)
	end
	return picture(pixels, 8)
end

local flats: { [number]: any } = {}
local function flat(value: number): any
	flats[value] = flats[value] or plain(value)
	return flats[value]
end

local bodies: { [string]: any } = {} -- species -> MeshPart with bones, no skin yet
local normals: { [string]: any } = {}
local finished: { [string]: any } = {} -- "species:mutation" -> ready to clone

local function buildBody(species: string): any
	local rig = Dinos.rig(species)
	local s = Sculpt.shape(species)
	local mesh = AssetService:CreateEditableMesh()
	assert(mesh, "out of mesh memory")
	local Attr = (Enum :: any).MeshAttribute
	local vertexIds = mesh:BatchAdd(Attr.Vertex, s.positions)
	local normalIds = mesh:BatchAdd(Attr.Normal, s.normals)
	local uvIds = mesh:BatchAdd(Attr.UV, s.uvs)
	breathe()
	local function pick(ids: { number }): { { number } }
		local out: { { number } } = {}
		for _, f in s.faces do
			table.insert(out, { ids[f[1]], ids[f[2]], ids[f[3]] })
		end
		return out
	end
	local faceIds = mesh:BatchAdd(Attr.Face, pick(vertexIds))
	mesh:BatchSetFaceAttributes(faceIds, pick(normalIds))
	mesh:BatchSetFaceAttributes(faceIds, pick(uvIds))
	breathe()
	local boneIds = {}
	for i, bone in rig.bones do
		if bone.name ~= "Ball" then
			boneIds[i] = mesh:AddBone({
				Name = bone.name, ParentId = if bone.parent > 0 then boneIds[bone.parent] else nil,
				CFrame = CFrame.new(rig.pivots[bone.name] - s.center), Virtual = false,
			})
		end
	end
	for i, id in vertexIds do
		local list = {}
		for k, b in s.bones[i] do
			list[k] = boneIds[b]
		end
		mesh:SetVertexBones(id, list)
		mesh:SetVertexBoneWeights(id, s.weights[i])
		if i % 200 == 0 then
			breathe()
		end
	end
	-- Keep the editable mesh as it is: storing it in the smaller form can lose the bones.
	local part = AssetService:CreateMeshPartAsync(ContentOf.fromObject(mesh), { CollisionFidelity = Enum.CollisionFidelity.Box })
	part.Name = "Body"
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
	part.Color = Color3.new(1, 1, 1)
	part.Material = Enum.Material.SmoothPlastic
	local made: { [number]: Instance } = {}
	for i, bone in rig.bones do
		if bone.name ~= "Ball" then
			local b = part:FindFirstChild(bone.name, true)
			if not b then
				b = Instance.new("Bone")
				b.Name = bone.name
				b.CFrame = CFrame.new(if bone.parent > 0 then bone.offset else bone.offset - s.center)
				b.Parent = if bone.parent > 0 then made[bone.parent] else part
			end
			made[i] = b
		end
	end
	return part
end

local function dress(species: string, mutation: string): any
	bodies[species] = bodies[species] or buildBody(species)
	normals[species] = normals[species] or picture(Sculpt.normalPixels(species), TEX)
	local pixels, glowPixels = Sculpt.colorPixels(species, mutation)
	local color = picture(pixels, TEX)
	local part = bodies[species]:Clone()
	local metal = mutation == "Silver" or mutation == "Golden"
	local gem = mutation == "Ruby" or mutation == "Diamond"
	local maps = {
		ColorMap = color, NormalMap = normals[species],
		RoughnessMap = flat(if metal then 70 elseif gem then 30 else 168),
		MetalnessMap = flat(if metal then 235 else 0),
		EmissiveMask = if glowPixels then picture(glowPixels, TEX) else nil,
	}
	local ok, skin = pcall(function()
		return AssetService:CreateSurfaceAppearanceAsync(maps)
	end)
	if not ok and maps.EmissiveMask then
		maps.EmissiveMask = nil
		ok, skin = pcall(function()
			return AssetService:CreateSurfaceAppearanceAsync(maps)
		end)
	end
	if ok then
		if maps.EmissiveMask then
			pcall(function()
				skin.EmissiveStrength = 3
				skin.EmissiveTint = GLOWS[species]
			end)
		end
		skin.Name = "Skin"
		skin.Parent = part
	end
	-- plain texture underneath, for places that don't draw the fancy skin
	pcall(function()
		part.TextureContent = color
	end)
	return part
end

local broken: { [string]: boolean } = {}
local waiting: { [string]: { thread } } = {}

-- Returns a fresh mesh for this dino, or nil if this device can't make them. May take a moment the first time.
function Sculpt.get(species: string, mutation: string): any
	local key = species .. ":" .. mutation
	if not finished[key] and not broken[key] and not Sculpt.failed then
		if waiting[key] then
			table.insert(waiting[key], coroutine.running())
			coroutine.yield()
		else
			waiting[key] = {}
			Sculpt.lock()
			local ok, result = false, nil :: any
			if not Sculpt.failed then
				ok, result = pcall(dress, species, mutation)
			end
			Sculpt.unlock()
			if ok then
				finished[key] = result
			elseif next(finished) then
				-- meshes do work here, this one just didn't fit in memory
				broken[key] = true
				warn("Dino Dunk: could not build " .. key .. ": " .. tostring(result))
			elseif not Sculpt.failed then
				Sculpt.failed = true
				warn("Dino Dunk: the detailed dinosaurs could not be built, using simple ones. If the game is published, turn on "
					.. "Game Settings > Security > Allow Mesh / Image APIs. Roblox said: " .. tostring(result))
			end
			local queue = waiting[key]
			waiting[key] = nil :: any
			for _, thread in queue do
				task.spawn(thread)
			end
		end
	end
	-- no memory for a special colour? the normal one is better than nothing
	local template = finished[key] or finished[species .. ":"]
	return if template then template:Clone() else nil
end

-- One at a time: two jobs must not build the same body twice.
local busy = false
local line: { thread } = {}
function Sculpt.lock()
	if busy then
		table.insert(line, coroutine.running())
		coroutine.yield()
	end
	busy = true
end
function Sculpt.unlock()
	local nextUp = table.remove(line, 1)
	if nextUp then
		task.defer(nextUp)
	else
		busy = false
	end
end

-- Simple stand-in made of smooth ovals, one per hit box.
function Sculpt.simple(rig: Rig.Rig, block: Rig.Block, part: Part)
	part.Transparency = 0
	part.Color = if block.index % 2 == 0 then rig.tint else rig.dark
	local round = Instance.new("SpecialMesh")
	round.MeshType = Enum.MeshType.Sphere
	round.Scale = Vector3.new(1.35, 1.35, 1.35)
	round.Parent = part
end

return Sculpt
