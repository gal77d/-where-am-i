--!strict
-- Draws one dino: fetches its sculpted body, mixes animation clips, plants its feet and plays reactions.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Shared = ReplicatedStorage.Shared
local Dinos = require(Shared.Dinos)
local Animator = require(Shared.Animator)
local Config = require(Shared.Config)
local Motion = require(Shared.Motion)
local Rig = require(Shared.Rig)
local Util = require(Shared.Util)
local Effects = require(script.Parent.Effects)
local Sculpt = require(script.Parent.Sculpt)
local Sound = require(script.Parent.Sound)

local DinoView = {}
DinoView.__index = DinoView

type Layer = { clip: string, weight: number, start: number }

local folder = Instance.new("Folder")
folder.Name = "DinoVisuals"
folder.Parent = workspace
DinoView.folder = folder

-- part -> { view, isHead }
DinoView.partInfo = {} :: { [BasePart]: { view: any, head: boolean } }

local WHITE = Color3.new(1, 1, 1)
local HEAD_BONES = { Head = true, Jaw = true, SideHeadL = true, SideHeadR = true, SideJawL = true, SideJawR = true }
local RAINBOW = {
	Color3.fromRGB(255, 90, 90), Color3.fromRGB(255, 170, 60), Color3.fromRGB(255, 235, 90),
	Color3.fromRGB(100, 225, 120), Color3.fromRGB(90, 180, 255), Color3.fromRGB(190, 110, 255),
}

function DinoView.new(inst: Instance)
	local species = inst:GetAttribute("Species") :: string
	local def = Dinos.Species[species]
	local rig = Dinos.rig(species)
	local self = setmetatable({}, DinoView)
	self.inst = inst
	self.id = inst.Name
	self.def = def
	self.rig = rig
	self.mutation = inst:GetAttribute("Mutation") :: string or ""
	self.pet = inst:GetAttribute("Owner") ~= nil
	self.shiny = Config.MutationById[self.mutation]
	self.parts = {} :: { BasePart }
	self.cframes = {} :: { CFrame }
	self.bones = {} :: { CFrame }
	self.pose = Animator.newPose()
	self.layers = {} :: { Layer }
	self.phase = math.random() * 6
	self.offsetT = math.random() * 20 -- so the herd doesn't breathe in sync
	self.yaw = inst:GetAttribute("Yaw") :: number
	self.lean = 0
	self.pos = inst:GetAttribute("To") :: Vector3
	self.stateKey = -1
	self.state = "Idle"
	self.hp = inst:GetAttribute("HP") :: number
	self.flinch = 1
	self.nextBlink = 1 + math.random() * 3
	self.emitAt = 0
	self.moves = {} :: { CFrame }
	self.moving, self.running, self.turn = 0, 0, 0
	self.shut = 0 -- eyelids
	self.fade = 1 -- 1 = invisible, dinos fade in
	self.shownFade = -1
	self.deadAt = nil :: number?
	self.holdDeath = 0
	self.leaveAt = nil :: number?
	self.finished = false
	self.flash = 0
	self.ballW = { 1, 0, 0 } -- dribbling, resting, spinning
	self.ballT = math.random() * 5
	self.bar = nil :: any

	local model = Instance.new("Model")
	model.Name = species
	self.model = model
	for i, block in rig.blocks do
		local p = Rig.makePart(block)
		if block.tag == "ball" then
			p.CastShadow = block.shape == Enum.PartType.Ball
		else
			-- invisible boxes for the basketballs to hit
			p.CastShadow = false
			if not self.pet then
				p.CanQuery = true
				DinoView.partInfo[p] = { view = self, head = HEAD_BONES[rig.bones[block.bone].name] == true }
			end
		end
		p.Parent = model
		self.parts[i] = p
	end
	model.Parent = folder
	if self.pet then
		self:petTag()
	end
	task.spawn(function()
		local mesh = Sculpt.get(species, self.mutation)
		if self.finished then
			if mesh then
				mesh:Destroy()
			end
			return
		end
		if mesh then
			self:wear(mesh)
		else
			for i, block in rig.blocks do
				if block.tag == "hit" then
					Sculpt.simple(rig, block, self.parts[i] :: Part)
				end
			end
			self.simple = true
		end
		self.shownFade = -1
		self.readyAt = os.clock()
	end)
	return self
end

-- Puts on the sculpted body and finds the bones that move it.
function DinoView.wear(self: any, mesh: any)
	local rig = self.rig
	self.mesh = mesh
	self.skin = mesh:FindFirstChildOfClass("SurfaceAppearance")
	self.meshBones = {}
	for i, bone in rig.bones do
		self.meshBones[i] = mesh:FindFirstChild(bone.name, true) or false
	end
	self.meshOffset = CFrame.new(0, (rig.low.Y + rig.high.Y) / 2, (rig.low.Z + rig.high.Z) / 2)
	mesh.CastShadow = true
	mesh.Transparency = self.fade
	self.placed = false
	mesh.CFrame = CFrame.new(self.pos) * self.meshOffset
	mesh.Parent = self.model
	if self.bar then
		self.bar.board.Adornee = mesh
	end
end

local function tagLine(board: Instance, text: string, color: Color3, y: number, h: number)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.Text = text
	label.TextScaled = true
	label.TextColor3 = color
	label.Position = UDim2.fromScale(0, y)
	label.Size = UDim2.fromScale(1, h)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = Color3.fromRGB(38, 34, 52)
	stroke.Parent = label
	label.Parent = board
end

-- Name and earnings floating over a dino in a pen.
function DinoView.petTag(self: any)
	local board = Instance.new("BillboardGui")
	board.Size = UDim2.fromScale(9, 3.6)
	board.MaxDistance = 110
	board.LightInfluence = 0
	board.StudsOffsetWorldSpace = Vector3.new(0, self.rig.height * 0.5 + 3, 0)
	board.ResetOnSpawn = false
	local top = if self.shiny then 0.34 else 0.05
	if self.shiny then
		tagLine(board, string.upper(self.mutation), self.shiny.color, 0, 0.32)
	end
	tagLine(board, self.def.name, Config.RarityColors[self.def.rarity], top, 0.33)
	tagLine(board, "$" .. Util.short(self.inst:GetAttribute("Income") :: number) .. "/s", Color3.fromRGB(120, 255, 130), top + 0.33, 0.33)
	board.Adornee = self.mesh or self.parts[1]
	board.Parent = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	self.bar = { board = board }
end

function DinoView.center(self: any): Vector3
	return self.pos + Vector3.new(0, self.rig.height * 0.55, 0)
end

function DinoView.setLayer(self: any, clip: string, clock: number, restart: boolean)
	for _, layer in self.layers do
		if layer.clip == clip then
			if restart then
				layer.start = clock
			end
			self.current = layer
			return
		end
	end
	local layer = { clip = clip, weight = if #self.layers == 0 then 1 else 0, start = clock }
	table.insert(self.layers, layer)
	self.current = layer
end

local function say(self: any, text: string, color: Color3, size: number, life: number?)
	Effects.text(self.pos + Vector3.new(0, self.rig.height + 1.5, 0), text, color, size, life)
end

function DinoView.onState(self: any, state: string, clock: number)
	self.state = state
	if state == "Dead" then
		return
	elseif state == "Leave" then
		self.leaveAt = clock
		return
	end
	self:setLayer(Animator.clipFor(state, self.def.gait), clock, state == "Scared" or state == "Roar")
	if state == "Scared" then
		say(self, "!", Color3.fromRGB(255, 80, 70), 46, 0.8)
		Effects.puff(self.pos, 4, 0.6)
	elseif state == "Roar" then
		task.delay(0.7, function()
			if not self.finished and self.state == "Roar" then
				say(self, "RAAAWR!!", Color3.fromRGB(255, 220, 80), 52, 1.4)
				Effects.shake(0.9)
				Sound.play("stomp", 0.8)
			end
		end)
	end
end

function DinoView.updateBar(self: any)
	local maxHP = self.inst:GetAttribute("MaxHP") :: number
	if maxHP <= 1 or self.def.rarity == "Boss" then
		return
	end
	if not self.bar then
		local board = Instance.new("BillboardGui")
		board.Size = UDim2.fromOffset(74, 12)
		board.AlwaysOnTop = true
		board.LightInfluence = 0
		board.StudsOffsetWorldSpace = Vector3.new(0, self.rig.height * 0.5 + 2, 0)
		board.ResetOnSpawn = false
		local back = Instance.new("Frame")
		back.Size = UDim2.fromScale(1, 1)
		back.BackgroundColor3 = Color3.fromRGB(35, 32, 45)
		back.BorderSizePixel = 0
		back.Parent = board
		local fill = Instance.new("Frame")
		fill.Position = UDim2.fromOffset(2, 2)
		fill.Size = UDim2.new(1, -4, 1, -4)
		fill.BackgroundColor3 = Color3.fromRGB(110, 230, 100)
		fill.BorderSizePixel = 0
		fill.Parent = back
		board.Adornee = self.parts[1]
		board.Parent = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		self.bar = { board = board, fill = fill }
	end
	local f = math.clamp(self.hp / maxHP, 0, 1)
	self.bar.fill:TweenSize(UDim2.new(f, if f > 0 then -4 else 0, 1, -4), Enum.EasingDirection.Out, Enum.EasingStyle.Back, 0.25, true)
	self.bar.fill.BackgroundColor3 = if f > 0.5 then Color3.fromRGB(110, 230, 100) else Color3.fromRGB(255, 130, 70)
end

-- Ambient little extras while a dino goes about its day.
local function emit(self: any, clock: number, speed: number)
	if clock < self.emitAt then
		return
	end
	local state = self.state
	local s = self.def.scale
	self.emitAt = clock + 0.3
	if state == "Sleep" then
		say(self, if math.random() < 0.5 then "Z" else "z", Color3.fromRGB(190, 215, 255), 24, 1.6)
		self.emitAt = clock + 1.1
	elseif state == "Dance" and self.def.gait ~= "fly" then
		say(self, if math.random() < 0.5 then "♪" else "♫", RAINBOW[math.random(1, 6)], 30, 1)
		self.emitAt = clock + 0.55
	elseif state == "Run" and not self.def.fly then
		Effects.puff(self.pos, 1, 0.45 * s)
		self.emitAt = clock + 0.14
	end
	if self.inst:GetAttribute("Species") == "RainbowRex" and speed > 1 then
		for i, c in RAINBOW do
			Effects.piece(self.pos + Vector3.new(0, self.rig.height * (0.75 - i * 0.06), 0), Vector3.zero, Vector3.one * 0.3 * s, c, 0.7, { gravity = 0, neon = true, spin = Vector3.zero })
		end
		self.emitAt = clock + 0.12
	elseif self.shiny or self.def.rarity == "Mythic" or self.def.rarity == "Secret" then
		Effects.piece(self:center() + Random.new():NextUnitVector() * 2.5 * s, Vector3.new(0, 3, 0), Vector3.one * 0.35,
			if self.shiny and self.mutation ~= "Rainbow" then self.shiny.color:Lerp(WHITE, 0.4) else RAINBOW[math.random(1, 6)], 0.7, { gravity = 0, neon = true })
		self.emitAt = math.min(self.emitAt, clock + 0.25)
	end
end

function DinoView.finish(self: any)
	-- the big finish: POP!
	local s = self.def.scale
	local boss = self.def.rarity == "Boss"
	local center = self:center()
	local colors = if self.mutation == "Rainbow" then RAINBOW elseif self.shiny then { self.shiny.color, WHITE } else nil
	Effects.confetti(center, if boss then 110 else 26, if boss then 70 else 26 + s * 6, if boss then 2.4 else 0.55 + s * 0.35, colors)
	Effects.puff(center, 6, if boss then 5 else s)
	Sound.play("pop", if boss then 0.5 else 1.3 / math.max(s, 0.8) + 0.3)
	if boss then
		Effects.shake(1.2)
	end
	if self.mine or boss then
		Effects.coins(center, if boss then 30 elseif self.shiny then 16 else 4 + self.def.zone, function()
			Sound.play("coin", 1, 0.5)
		end)
	end
	self:destroy()
end

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
local function groundBelow(pos: Vector3): number
	groundParams.FilterDescendantsInstances = { (workspace :: any).Map }
	local hit = workspace:Raycast(pos, Vector3.new(0, -120, 0), groundParams)
	return if hit then hit.Position.Y else pos.Y
end

function DinoView.startDeath(self: any, clock: number)
	self.deadAt = clock
	self.mine = self.inst:GetAttribute("Killer") == Players.LocalPlayer.UserId
	local kinds = if self.def.rarity == "Boss" then { "FallLeft" }
		elseif self.def.fly then { "Tumble" }
		else Animator.DeathKinds
	local hash = 0
	for i = 1, #self.id do
		hash = (hash * 31 + string.byte(self.id, i)) % 100003
	end
	self.deathKind = kinds[hash % #kinds + 1]
	self.deathPos = self.pos
	self.floor = groundBelow(self.pos)
	self.thud = false
	-- they fumble their own ball
	for i, block in self.rig.blocks do
		if block.tag == "ball" then
			self.parts[i].Transparency = 1
		end
	end
	local r = (self.rig.dribble :: Rig.Dribble).radius
	Effects.piece(self:center(), Vector3.new(math.random(-14, 14), 30, math.random(-14, 14)), Vector3.one * r * 2, Color3.fromRGB(240, 125, 45), 1.6, { ball = true })
	Sound.play("bonk", 1.2 / math.sqrt(self.def.scale), if self.mine then 1 else 0.4)
	Effects.text(self:center(), ({ "DUNKED!", "KNOCKOUT!", "SLAM!", "SWISH!", "BONK!" })[math.random(1, 5)], Color3.fromRGB(255, 225, 80), if self.mine then 54 else 30, 0.9)
	Effects.ring(self.pos + Vector3.new(0, 1, 0), 12, 26, 0.6, WHITE)
	if self.bar then
		self.bar.board:Destroy()
		self.bar = nil
	end
end

function DinoView.update(self: any, dt: number, now: number, clock: number, outParts: { BasePart }, outCF: { CFrame })
	if self.finished then
		return
	end
	local inst, def, rig = self.inst, self.def, self.rig
	local scale = def.scale
	local key = inst:GetAttribute("StateAt") :: number
	local state = inst:GetAttribute("State") :: string
	if key ~= self.stateKey or state ~= self.state then
		self.stateKey = key
		self:onState(state, clock)
	end

	local hp = inst:GetAttribute("HP") :: number
	if hp < self.hp then
		self.hp = hp
		self.flinch = 0
		self.flash = 1
		self:updateBar()
	end

	local root: CFrame
	local feet = 1
	local kick = 0
	local speed = 0

	if state == "Dead" and not self.deadAt and clock >= self.holdDeath then
		self:startDeath(clock)
	end

	if self.deadAt then
		local t = clock - self.deadAt
		local offset, clip, planted, fadeAt, popAt = Animator.death(self.deathKind, t, rig.height, rig.high.X)
		if self.deathKind == "Tumble" then
			-- stop at the ground below
			offset = CFrame.new(0, math.max(offset.Position.Y, self.floor - self.deathPos.Y), 0) * offset.Rotation
		end
		if t >= popAt then
			self:finish()
			return
		end
		root = CFrame.new(self.deathPos) * CFrame.Angles(0, self.yaw, 0) * offset
		self.pos = self.deathPos + Vector3.new(0, offset.Position.Y, 0)
		if not self.thud and t > (if self.deathKind == "Tumble" then 0.9 else 1.03) then
			self.thud = true
			Effects.puff(self.deathPos * Vector3.new(1, 0, 1) + Vector3.new(0, root.Position.Y, 0), 8, scale * 0.9)
			Sound.play("stomp", 1.4 / math.sqrt(scale), if self.mine then 0.8 else 0.3)
			local eye = workspace.CurrentCamera.CFrame.Position
			Effects.shake(math.clamp(scale * 6 / math.max((eye - self.pos).Magnitude, 1), 0, 0.6))
		end
		Animator.mix(self.pose, { { clip, 1, t } }, self.phase, rig.size * 0.4)
		feet = planted
		self.moving, self.running = 0, 0
		self.shut = math.clamp((t - 0.5) * 3, 0, 1)
		self.fade = math.clamp((t - fadeAt) / (popAt - fadeAt), 0, 1)
	else
		-- where are we, and which way are we going?
		local pos = Motion.position(inst, now)
		local from, to = inst:GetAttribute("From") :: Vector3, inst:GetAttribute("To") :: Vector3
		local move = to - from
		local dur = inst:GetAttribute("Dur") :: number
		local target = self.yaw
		if move.Magnitude > 0.5 and dur > 0 then
			target = math.atan2(-move.X, -move.Z)
			speed = move.Magnitude / dur
		elseif state == "Scared" and inst:GetAttribute("ScaredBy") then
			local d = (inst:GetAttribute("ScaredBy") :: Vector3) - pos
			target = math.atan2(-d.X, -d.Z)
		end
		local diff = (target - self.yaw + math.pi) % (2 * math.pi) - math.pi
		self.yaw += diff * Util.damp(if state == "Run" then 9 else 5, dt)
		self.lean = Util.lerp(self.lean, math.clamp(diff, -1, 1) * (if def.fly then 0.7 else 0.1), Util.damp(5, dt))
		self.turn = Util.lerp(self.turn, math.clamp(diff, -1, 1), Util.damp(4, dt))
		-- smooth over the tiny jumps when the server changes its mind
		self.pos = if (pos - self.pos).Magnitude > 25 then pos else self.pos:Lerp(pos, Util.damp(18, dt))

		-- the step cycle follows the real speed, so feet grip the ground
		self.moving = Util.lerp(self.moving, if speed > 0.5 then 1 else 0, Util.damp(8, dt))
		self.running = Util.lerp(self.running, if state == "Run" then 1 else 0, Util.damp(6, dt))
		local rate, step = Animator.stride(rig.size, speed, self.running)
		if speed > 0.5 then
			self.step = step
		end
		local oldPhase = self.phase
		self.phase += rate * dt
		if def.rarity == "Boss" and speed > 0 and math.floor(self.phase / math.pi) ~= math.floor(oldPhase / math.pi) then
			local eye = workspace.CurrentCamera.CFrame.Position
			Effects.shake(math.clamp(70 / math.max((eye - self.pos).Magnitude, 1), 0.1, 0.5))
			Effects.puff(self.pos, 5, 2.4)
			Sound.play("stomp", 0.9, 0.4)
		end

		-- blend clips
		local states = {}
		for i = #self.layers, 1, -1 do
			local layer = self.layers[i]
			local goal = if layer == self.current then 1 else 0
			layer.weight += (goal - layer.weight) * Util.damp(if state == "Scared" then 25 else 9, dt)
			if goal == 0 and layer.weight < 0.01 then
				table.remove(self.layers, i)
			else
				local timed = layer.clip == "Scared" or layer.clip == "Roar"
				table.insert(states, { layer.clip, layer.weight, if timed then clock - layer.start else clock + self.offsetT })
			end
		end
		Animator.mix(self.pose, states, self.phase, rig.size * 0.4)
		local d = rig.dribble :: Rig.Dribble
		local mode = if state == "Sleep" then 2 elseif state == "Dance" and not def.fly then 3 else 1
		for i = 1, 3 do
			self.ballW[i] += ((if i == mode then 1 else 0) - self.ballW[i]) * Util.damp(7, dt)
		end
		self.ballT += dt
		kick = Animator.dribble(self.pose, d, self.ballT, self.ballW, state == "Move" or state == "Run", scale)
		-- the neck leads into a turn and the tail swings out behind
		local pose = self.pose
		if pose.Head then
			pose.Head[2] += self.turn * 0.55
		end
		for i, name in { "Tail", "Tail2", "Tail3" } do
			if pose[name] then
				pose[name][2] += -self.turn * (0.25 + i * 0.1)
			end
		end

		-- fade in, fade away
		self.fade = math.max(0, 1 - (now - (inst:GetAttribute("SpawnAt") :: number)) / 0.7)
		if self.leaveAt then
			self.fade = math.clamp((clock - self.leaveAt) / 1.1, 0, 1)
		end
		-- stay hidden until the body is ready
		self.fade = if self.readyAt then math.max(self.fade, 1 - (clock - self.readyAt) / 0.5) else 1
		if self.flinch < 1 then
			self.flinch = math.min(self.flinch + dt * 2.6, 1)
			local w = math.sin(self.flinch * math.pi) * (1 - self.flinch) -- head snaps back from the hit
			pose.Head[1] += w * 1.1
			pose.Head[3] += w * 0.5
			pose.Body[3] += w * 0.16
			pose.Body[5] -= w * 0.12 * rig.size
			pose.Jaw = pose.Jaw or { 0, 0, 0, 0, 0, 0 }
			pose.Jaw[1] -= w * 0.8
		end
		if self.flash > 0 then
			self.flash = math.max(0, self.flash - dt * 5)
		end
		root = CFrame.new(self.pos) * CFrame.Angles(0, self.yaw, self.lean)
		emit(self, clock, speed)

		-- blink
		local shut = 0
		if state == "Sleep" then
			shut = 1
		elseif state == "Scared" then
			shut = 0
		elseif clock > self.nextBlink then
			shut = 1
			if clock > self.nextBlink + 0.11 then
				self.nextBlink = clock + 1.8 + math.random() * 4.5
			end
		end
		self.shut += (shut - self.shut) * Util.damp(if state == "Sleep" then 3 else 38, dt)
	end

	-- Save work: skip dinos behind the camera, and move far ones less often unless zoomed in.
	local camera = workspace.CurrentCamera
	local toDino = root.Position - camera.CFrame.Position
	local dist = toDino.Magnitude
	self.tick = (self.tick or 0) + 1
	if self.placed and dist > 60 and not self.deadAt then
		local halfView = math.rad(camera.FieldOfView) * 1.1 + rig.height / dist
		if toDino.Unit:Dot(camera.CFrame.LookVector) < math.cos(math.min(halfView, math.pi)) then
			return
		end
		if camera.FieldOfView > 45 and dist > 170 and def.rarity ~= "Boss" and self.tick % (if dist > 400 then 5 elseif dist > 280 then 3 else 2) ~= 0 then
			return
		end
	end

	self.placed = true
	Animator.blink(self.pose, self.shut)
	Animator.plant(rig, self.pose, { phase = self.phase, step = self.step or 0, move = self.moving, run = self.running, weight = if def.fly then 0 else feet, kick = kick })
	Rig.solve(rig, root, self.pose, self.cframes, self.bones, self.moves)

	local mesh = self.mesh
	if mesh then
		for i, bone in self.meshBones do
			if bone then
				bone.Transform = self.moves[i]
			end
		end
		table.insert(outParts, mesh)
		table.insert(outCF, root * self.meshOffset)
		if self.mutation == "Rainbow" and clock > (self.nextHue or 0) then
			self.nextHue = clock + 0.08
			local tint = Color3.fromHSV((clock * 0.12 + self.offsetT) % 1, 0.62, 1)
			mesh.Color = tint
			if self.skin then
				self.skin.Color = tint
			end
		end
	end
	if self.fade ~= self.shownFade then
		self.shownFade = self.fade
		if mesh then
			mesh.Transparency = self.fade
		end
		for i, block in rig.blocks do
			if block.tag == "ball" then
				self.parts[i].Transparency = if self.deadAt then 1 else self.fade
			elseif self.simple then
				self.parts[i].Transparency = self.fade
			end
		end
	end
	-- a quick bright flash when hit
	if self.flash > 0.02 then
		if not self.glow then
			self.glow = Instance.new("Highlight")
			self.glow.OutlineTransparency = 1
			self.glow.FillColor = WHITE
			self.glow.DepthMode = Enum.HighlightDepthMode.Occluded
			self.glow.Parent = self.model
		end
		self.glow.FillTransparency = 1 - self.flash * 0.65
	elseif self.glow then
		self.glow:Destroy()
		self.glow = nil
	end
	local boxes = not self.pet or not mesh
	for i, block in rig.blocks do
		if boxes or block.tag == "ball" then
			table.insert(outParts, self.parts[i])
			table.insert(outCF, self.cframes[i])
		end
	end
end

function DinoView.destroy(self: any)
	if self.finished then
		return
	end
	self.finished = true
	for _, p in self.parts do
		DinoView.partInfo[p] = nil
		p:Destroy()
	end
	self.model:Destroy()
	if self.bar then
		self.bar.board:Destroy()
	end
end

function DinoView.label(self: any): (string, Color3)
	local color = if self.shiny then self.shiny.color else Config.RarityColors[self.def.rarity]
	return (if self.shiny then string.upper(self.mutation) .. " " else "") .. self.def.name, color
end

return DinoView
