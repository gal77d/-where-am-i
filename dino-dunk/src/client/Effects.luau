--!strict
-- Confetti, coins, dust, thrown balls, pop-up text and camera shake. Everything is made of blocks.
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local BallModel = require(Shared.BallModel)
local Config = require(Shared.Config)
local Rig = require(Shared.Rig)

local Effects = {}

type Piece = {
	part: Part, pos: Vector3, vel: Vector3, spin: Vector3, rot: CFrame, size: Vector3,
	age: number, life: number, gravity: number, homing: boolean, floor: boolean, onDone: (() -> ())?,
}
export type Throw = {
	parts: { BasePart }, cframes: { CFrame }, rig: Rig.Rig, ball: Config.Ball, pose: Rig.Pose,
	from: Vector3, target: () -> Vector3, arc: number, time: number, age: number, u: number,
	pos: Vector3, vel: Vector3, landed: boolean, trailAt: number, done: (() -> ())?,
}

local folder = Instance.new("Folder")
folder.Name = "Effects"
folder.Parent = workspace

local pool: { Part } = {}
local pieces: { Piece } = {}
local throws: { Throw } = {}
local rng = Random.new()
local shake = 0
local MAX_PIECES = 320
local FAR = CFrame.new(0, -400, 0)

local function take(color: Color3, size: Vector3, neon: boolean?, round: boolean?): Part
	local p = table.remove(pool) :: Part
	if not p then
		p = Instance.new("Part") :: Part
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = folder
	end
	p.Shape = if round then Enum.PartType.Ball else Enum.PartType.Block
	p.Color = color
	p.Size = size
	p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	return p
end

local function give(p: Part)
	p.CFrame = FAR
	table.insert(pool, p)
end

function Effects.piece(pos: Vector3, vel: Vector3, size: Vector3, color: Color3, life: number, opts: any?): Piece?
	if #pieces >= MAX_PIECES then
		return nil
	end
	local o = opts or {}
	local piece: Piece = {
		part = take(color, size, o.neon, o.ball), pos = pos, vel = vel, size = size,
		spin = o.spin or Vector3.new(rng:NextNumber(-9, 9), rng:NextNumber(-9, 9), rng:NextNumber(-9, 9)),
		rot = CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0),
		age = 0, life = life, gravity = o.gravity or 60, homing = o.homing or false,
		floor = o.floor ~= false, onDone = o.onDone,
	}
	piece.part.CFrame = CFrame.new(pos)
	table.insert(pieces, piece)
	return piece
end

local PARTY = {
	Color3.fromRGB(255, 90, 90), Color3.fromRGB(255, 205, 60), Color3.fromRGB(100, 225, 120),
	Color3.fromRGB(90, 180, 255), Color3.fromRGB(200, 110, 255), Color3.fromRGB(255, 255, 255),
}

function Effects.confetti(pos: Vector3, count: number, power: number, size: number, colors: { Color3 }?)
	local palette = colors or PARTY
	for i = 1, count do
		local dir = rng:NextUnitVector()
		dir = Vector3.new(dir.X, math.abs(dir.Y) * 1.3, dir.Z)
		Effects.piece(pos, dir * power * rng:NextNumber(0.5, 1), Vector3.one * size * rng:NextNumber(0.5, 1),
			palette[i % #palette + 1], rng:NextNumber(0.8, 1.6), { neon = i % 4 == 0 })
	end
end

function Effects.puff(pos: Vector3, count: number, size: number, color: Color3?)
	for _ = 1, count do
		Effects.piece(pos, Vector3.new(rng:NextNumber(-5, 5), rng:NextNumber(2, 7), rng:NextNumber(-5, 5)) * size,
			Vector3.one * size * rng:NextNumber(0.6, 1.2), color or Color3.fromRGB(245, 240, 225), rng:NextNumber(0.35, 0.65),
			{ gravity = 4, floor = false, spin = Vector3.new(2, 3, 1) })
	end
end

-- Shockwave made of little blocks sliding outwards.
function Effects.ring(pos: Vector3, count: number, speed: number, size: number, color: Color3)
	for i = 1, count do
		local a = i / count * math.pi * 2
		Effects.piece(pos, Vector3.new(math.cos(a), 0.05, math.sin(a)) * speed, Vector3.one * size, color, 0.5, { gravity = 0 })
	end
end

-- Coins burst up, then fly into your face (and your wallet).
function Effects.coins(pos: Vector3, count: number, onCoin: () -> ())
	for i = 1, count do
		Effects.piece(pos, Vector3.new(rng:NextNumber(-14, 14), rng:NextNumber(18, 34), rng:NextNumber(-14, 14)),
			Vector3.new(1, 1, 0.3), Color3.fromRGB(255, 205, 50), 0.95 + i * 0.05,
			{ neon = true, homing = true, onDone = onCoin, spin = Vector3.new(0, 14, 0) })
	end
end

local ballRigs: { [string]: Rig.Rig } = {}

-- Throws a real ball in an arc. `target` is asked every frame so the ball curves onto moving dinos.
function Effects.throw(ball: Config.Ball, from: Vector3, target: () -> Vector3, time: number, done: (() -> ())?): Throw
	if not ballRigs[ball.id] then
		ballRigs[ball.id] = Rig.scaled(BallModel.build(ball), 0.95)
	end
	local rig = ballRigs[ball.id]
	local parts: { BasePart } = {}
	for i, block in rig.blocks do
		local p = Rig.makePart(block)
		p.CastShadow = i <= 3
		p.CFrame = CFrame.new(from)
		p.Parent = folder
		parts[i] = p
	end
	local throw: Throw = {
		parts = parts, cframes = {}, rig = rig, ball = ball, pose = {}, from = from, target = target,
		arc = math.clamp((target() - from).Magnitude * 0.07, 1, 22), time = time, age = 0, u = 0,
		pos = from, vel = Vector3.zero, landed = false, trailAt = 0, done = done,
	}
	table.insert(throws, throw)
	return throw
end

local function stepThrow(th: Throw, dt: number): boolean
	th.age += dt
	local squash = Vector3.one
	if not th.landed then
		th.u = math.min(th.age / th.time, 1)
		local u = th.u
		local last = th.pos
		th.pos = th.from:Lerp(th.target(), u) + Vector3.new(0, 4 * u * (1 - u) * th.arc, 0)
		if dt > 0 then
			th.vel = (th.pos - last) / dt
		end
		if th.age >= th.trailAt then
			th.trailAt = th.age + 0.025
			local trail = th.ball.trail
			local size = 0.3 + th.ball.sparks * 0.007
			for k = 1, 1 + th.ball.sparks // 18 do
				Effects.piece(th.pos + rng:NextUnitVector() * 0.6, Vector3.zero, Vector3.one * size, trail[(math.floor(th.age * 40) + k) % #trail + 1], 0.55,
					{ gravity = -3, neon = true, floor = false })
			end
		end
		if u >= 1 then
			th.landed = true
			th.age = 0
			-- bounce off whatever we hit
			local flat = Vector3.new(th.vel.X, 0, th.vel.Z)
			local back = if flat.Magnitude > 1 then flat.Unit * -9 else Vector3.zero
			th.vel = back + Vector3.new(rng:NextNumber(-6, 6), 24, rng:NextNumber(-6, 6))
			if th.done then
				th.done()
			end
		end
	else
		if th.age > 1.3 then
			Effects.puff(th.pos, 4, 0.5, th.ball.tracer)
			for _, p in th.parts do
				p:Destroy()
			end
			return false
		end
		th.vel -= Vector3.new(0, 70 * dt, 0)
		th.pos += th.vel * dt
		if th.pos.Y < 0.95 and th.vel.Y < 0 then
			th.pos = Vector3.new(th.pos.X, 0.95, th.pos.Z)
			th.vel = Vector3.new(th.vel.X * 0.8, -th.vel.Y * 0.68, th.vel.Z * 0.8)
		end
		squash = Vector3.one * math.clamp((1.3 - th.age) / 0.25, 0.05, 1)
	end
	local t = os.clock()
	BallModel.pose(th.pose, t * 2.5, t * 15)
	local facing = if Vector3.new(th.vel.X, 0, th.vel.Z).Magnitude > 0.5 then math.atan2(-th.vel.X, -th.vel.Z) else 0
	Rig.solve(th.rig, CFrame.new(th.pos) * CFrame.Angles(0, facing, 0), th.pose, th.cframes)
	if squash.X < 1 then
		for i, block in th.rig.blocks do
			th.cframes[i] = th.cframes[i].Rotation + th.pos:Lerp(th.cframes[i].Position, squash.X)
			th.parts[i].Size = block.size * squash.X
		end
	end
	workspace:BulkMoveTo(th.parts, th.cframes, Enum.BulkMoveMode.FireCFrameChanged)
	return true
end

function Effects.text(pos: Vector3, text: string, color: Color3, size: number, life: number?, rise: number?): ()
	local gui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not gui then
		return
	end
	local anchor = Instance.new("Attachment")
	anchor.Position = pos
	anchor.Parent = workspace.Terrain
	local board = Instance.new("BillboardGui")
	board.Size = UDim2.fromOffset(400, 80)
	board.AlwaysOnTop = true
	board.LightInfluence = 0
	board.MaxDistance = 2000
	board.Adornee = anchor
	board.ResetOnSpawn = false
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.FredokaOne
	label.Text = text
	label.TextColor3 = color
	label.TextSize = size
	label.Rotation = rng:NextNumber(-12, 12)
	label.Parent = board
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = math.max(2, size / 12)
	stroke.Color = Color3.fromRGB(30, 28, 40)
	stroke.Parent = label
	local scale = Instance.new("UIScale")
	scale.Scale = 0
	scale.Parent = label
	board.Parent = gui
	local t = life or 0.9
	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	TweenService:Create(board, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ StudsOffsetWorldSpace = Vector3.new(0, rise or 4, 0) }):Play()
	task.delay(t * 0.7, function()
		TweenService:Create(scale, TweenInfo.new(t * 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0 }):Play()
	end)
	task.delay(t + 0.05, function()
		board:Destroy()
		anchor:Destroy()
	end)
end

function Effects.shake(amount: number)
	shake = math.min(shake + amount, 1.5)
end

-- Called every frame; returns a camera shake offset.
function Effects.step(dt: number, eye: Vector3): CFrame
	for i = #pieces, 1, -1 do
		local p = pieces[i]
		p.age += dt
		if p.age >= p.life then
			give(p.part)
			pieces[i] = pieces[#pieces]
			pieces[#pieces] = nil
			if p.onDone then
				p.onDone()
			end
			continue
		end
		local u = p.age / p.life
		p.vel -= Vector3.new(0, p.gravity * dt, 0)
		p.pos += p.vel * dt
		if p.floor and p.pos.Y < p.size.Y / 2 and p.vel.Y < 0 then
			p.pos = Vector3.new(p.pos.X, p.size.Y / 2, p.pos.Z)
			p.vel = Vector3.new(p.vel.X * 0.6, -p.vel.Y * 0.45, p.vel.Z * 0.6)
		end
		local pos = p.pos
		if p.homing and u > 0.45 then
			local k = (u - 0.45) / 0.55
			pos = pos:Lerp(eye - Vector3.new(0, 1.2, 0), k * k)
		end
		p.part.CFrame = CFrame.new(pos) * CFrame.Angles(p.spin.X * p.age, p.spin.Y * p.age, p.spin.Z * p.age) * p.rot
		if u > 0.6 then
			p.part.Size = p.size * math.max((1 - u) / 0.4, 0.05)
		end
	end
	for i = #throws, 1, -1 do
		if not stepThrow(throws[i], dt) then
			table.remove(throws, i)
		end
	end
	shake = math.max(0, shake - dt * 2.2)
	local s = shake * shake * 0.05
	local t = os.clock()
	return CFrame.Angles(math.noise(t * 22, 1) * s * 2, math.noise(t * 22, 2) * s * 2, 0)
end

return Effects
