--!strict
-- Keeps the world wiggling: trees, flowers, flags, windmill, drifting clouds and butterflies.
local CollectionService = game:GetService("CollectionService")

local Ambient = {}
type Swayer = { part: BasePart, base: CFrame, amount: number, seed: number }

local swayers: { Swayer } = {}
local flags: { { part: BasePart, base: CFrame, index: number } } = {}
local blades: { { part: BasePart, hub: CFrame, rel: CFrame } } = {}
local clouds: { { part: BasePart, offset: Vector3, group: any } } = {}
local flies: { any } = {}
local parts: { BasePart } = {}
local cframes: { CFrame } = {}
local folder = Instance.new("Folder")
local frame = 0

local function each(tag: string, fn: (BasePart) -> ())
	for _, inst in CollectionService:GetTagged(tag) do
		fn(inst :: BasePart)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(function(inst)
		fn(inst :: BasePart)
	end)
end

local function block(size: Vector3, color: Color3): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = folder
	return p
end

function Ambient.start()
	folder.Name = "Ambient"
	folder.Parent = workspace
	each("Sway", function(p)
		table.insert(swayers, { part = p, base = p.CFrame, amount = p:GetAttribute("Sway") :: number, seed = p.Position.X * 0.05 + p.Position.Z * 0.03 })
	end)
	each("Flag", function(p)
		table.insert(flags, { part = p, base = p.CFrame, index = p:GetAttribute("FlagIndex") :: number })
	end)
	each("Windmill", function(p)
		local hub = p:GetAttribute("Hub") :: CFrame
		table.insert(blades, { part = p, hub = hub, rel = hub:ToObjectSpace(p.CFrame) })
	end)
	for _ = 1, 14 do
		local group = { x = math.random(-450, 450), y = math.random(135, 200), z = math.random(-700, 300), speed = math.random(4, 9), seed = math.random() * 9 }
		for j = 1, math.random(3, 5) do
			local s = math.random(24, 48)
			table.insert(clouds, { part = block(Vector3.new(s, s * 0.4, s * 0.7), Color3.fromRGB(255, 255, 255)),
				offset = Vector3.new((j - 2.5) * 20, math.random(-4, 6), math.random(-10, 10)), group = group })
		end
	end
	local colors = { Color3.fromRGB(255, 150, 60), Color3.fromRGB(110, 190, 255), Color3.fromRGB(255, 120, 200), Color3.fromRGB(255, 235, 110) }
	for i = 1, 12 do
		local c = colors[i % 4 + 1]
		table.insert(flies, {
			home = Vector3.new(math.random(-60, 60), 22, math.random(135, 220)),
			l = block(Vector3.new(0.6, 0.06, 0.55), c), r = block(Vector3.new(0.6, 0.06, 0.55), c), seed = i * 3.7,
		})
	end
end

local function push(p: BasePart, cf: CFrame)
	table.insert(parts, p)
	table.insert(cframes, cf)
end

function Ambient.step()
	local t = os.clock()
	table.clear(parts)
	table.clear(cframes)
	-- plants take turns: a third of them each frame
	frame += 1
	for i = frame % 3 + 1, #swayers, 3 do
		local s = swayers[i]
		local a = math.sin(t * 1.6 + s.seed) * s.amount + math.sin(t * 3.7 + s.seed * 2) * s.amount * 0.3
		push(s.part, s.base * CFrame.new(a * 6, 0, 0) * CFrame.Angles(a * 0.6, 0, -a))
	end
	for _, f in flags do
		push(f.part, f.base * CFrame.new(0, 0, math.sin(t * 5 - f.index * 0.9) * 0.22 * (f.index + 0.5)) * CFrame.Angles(0, math.cos(t * 5 - f.index * 0.9) * 0.3, 0))
	end
	for _, b in blades do
		push(b.part, b.hub * CFrame.Angles(0, 0, -t * 0.8) * b.rel)
	end
	for _, c in clouds do
		local g = c.group
		local x = (g.x + t * g.speed + 500) % 1000 - 500
		push(c.part, CFrame.new(Vector3.new(x, g.y + math.sin(t * 0.4 + g.seed) * 3, g.z) + c.offset))
	end
	for _, f in flies do
		local s = t * 0.7 + f.seed
		local pos = f.home + Vector3.new(math.sin(s) * 7, math.sin(s * 2.3) * 1.6, math.cos(s * 1.3) * 6)
		local cf = CFrame.new(pos) * CFrame.Angles(0, s * 1.5, 0)
		local flap = math.sin(t * 18 + f.seed) * 0.9
		push(f.l, cf * CFrame.Angles(0, 0, -flap) * CFrame.new(-0.3, 0, 0))
		push(f.r, cf * CFrame.Angles(0, 0, flap) * CFrame.new(0.3, 0, 0))
	end
	workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
end

return Ambient
