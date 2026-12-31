--!strict
-- Ties the client together: input, throwing, camera, ball cam and the per-frame update.
if not game:IsLoaded() then
	game.Loaded:Wait()
end
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = ReplicatedStorage:WaitForChild("Remotes") :: any
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local DinoView = require(script.Parent.DinoView)
local Ambient = require(script.Parent.Ambient)
local Effects = require(script.Parent.Effects)
local Sculpt = require(script.Parent.Sculpt)
local Hud = require(script.Parent.Hud)
local Sound = require(script.Parent.Sound)
local Viewmodel = require(script.Parent.Viewmodel)

local player = Players.LocalPlayer
local views: { [string]: any } = {}

local ball: Config.Ball = Config.Balls[1]
local ammo = 0
local readyAt = 0 -- when we may throw again
local reloadUntil: number? = nil
local wantFocus, holdBreath = false, false
local focus = 0
local swayPrev = Vector2.zero
local lastScan = 0
local wasFalling = false
local overhead = false

type BallCam = {
	throw: Effects.Throw, view: any, hitAt: number?, saved: CFrame, side: number, lastCenter: Vector3, camPos: Vector3, dir: Vector3,
}
local ballCam: BallCam? = nil
local nextBallCam = 0

local BASE_FOV = 70

local function humanoid(): Humanoid?
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid") or nil
end

local function alive(): boolean
	local h = humanoid()
	return h ~= nil and h.Health > 0
end

-- ------------------------------------------------------------------ ball
local function equip()
	ball = Config.BallById[player:GetAttribute("Ball") :: string or "Street"] or Config.Balls[1]
	ammo = ball.mag
	reloadUntil = nil
	readyAt = os.clock() + 0.5
	local skin = Color3.fromRGB(255, 204, 153)
	local character = player.Character
	local colors = character and character:FindFirstChildOfClass("BodyColors")
	if colors then
		skin = colors.RightArmColor3
	end
	Viewmodel.equip(ball, skin)
	Hud.setAmmo(ammo, ball, false)
end

local function reload()
	if reloadUntil or ammo >= ball.mag or ballCam or not alive() then
		return
	end
	reloadUntil = os.clock() + ball.reloadTime
	Remotes.Reload:FireServer()
	Viewmodel.grab()
	Hud.setAmmo(ammo, ball, true)
end

local function cast(origin: Vector3, dir: Vector3): (any?, Vector3)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { DinoView.folder, (workspace :: any).Map }
	local hit = workspace:Raycast(origin, dir * 1200, params)
	local info = hit and DinoView.partInfo[hit.Instance :: BasePart]
	if not info then
		-- be kind: a near miss still counts
		local fat = workspace:Spherecast(origin, 0.8, dir * 1000, params)
		local fatInfo = fat and DinoView.partInfo[fat.Instance :: BasePart]
		if fat and fatInfo then
			return fatInfo, fat.Position
		end
	end
	return info, if hit then hit.Position else origin + dir * 700
end

local function endBallCam()
	local cam = ballCam
	if not cam then
		return
	end
	ballCam = nil
	cam.view.holdDeath = 0
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Custom
	camera.CFrame = cam.saved
	Hud.cinema(false)
end

-- Third person shows off your pen. Throwing always jumps back to first person.
local function setOverhead(on: boolean)
	if on == overhead or ballCam then
		return
	end
	overhead = on
	Hud.overhead = on
	wantFocus = false
	if on then
		player.CameraMaxZoomDistance = 70
		player.CameraMode = Enum.CameraMode.Classic
		player.CameraMinZoomDistance = 26
	else
		player.CameraMinZoomDistance = 0.5
		player.CameraMode = Enum.CameraMode.LockFirstPerson
	end
	local tool = player.Character and player.Character:FindFirstChild("DinoDunk")
	if tool then
		for _, d in tool:GetDescendants() do
			if d:IsA("BasePart") then
				d.LocalTransparencyModifier = if on then 0 else 1
			end
		end
	end
	Sound.play("whoosh")
end

local function openChest()
	if (player:GetAttribute("ChestAt") :: number? or 0) > workspace:GetServerTimeNow() then
		Hud.banner("The chest is still filling up!", Color3.fromRGB(255, 190, 90))
	else
		Remotes.Chest:FireServer()
	end
end

local function throwBall()
	if overhead then
		setOverhead(false)
		readyAt = math.max(readyAt, os.clock() + 0.35)
		return
	end
	if ballCam then
		if ballCam.hitAt then
			endBallCam() -- click to skip
		end
		return
	end
	local now = os.clock()
	if Hud.shopOpen or not alive() or now < readyAt or reloadUntil then
		return
	end
	if ammo <= 0 then
		reload()
		return
	end
	ammo -= 1
	readyAt = now + ball.throwTime
	Hud.setAmmo(ammo, ball, false)

	-- Whatever is under the crosshair now is what the ball will home in on.
	local camera = workspace.CurrentCamera
	local origin, dir = camera.CFrame.Position, camera.CFrame.LookVector
	local info, point = cast(origin, dir)
	local view: any = info and info.view
	if view and (view.deadAt or view.state == "Dead") then
		view = nil
	end
	Remotes.Shoot:FireServer(origin, dir, view and view.id or nil, view and info.head or false)
	Sound.play("throw", 1.15 - ball.damage * 0.04)
	Viewmodel.throw()
	Effects.shake(0.12)

	local dist = (point - origin).Magnitude
	local travel = Config.flight(dist)
	local offset = if view then point - view:center() else Vector3.zero
	local lastTarget = point
	local function target(): Vector3
		if view and not view.finished then
			lastTarget = view:center() + offset
		end
		return lastTarget
	end

	local cinematic = false
	if view then
		local hp = view.inst:GetAttribute("HP") :: number
		local kill = hp <= ball.damage * (if info.head then Config.HeadshotDamage else 1)
		local special = info.head or view.shiny or view.def.rarity == "Mythic" or view.def.rarity == "Secret" or view.def.rarity == "Boss"
		cinematic = kill and special and focus > 0.8 and dist > 60 and now > nextBallCam
		if cinematic then
			travel = math.clamp(dist / 230, 0.9, 1.5)
		end
		if kill then
			view.holdDeath = now + travel
		end
	end

	local thrown = ball
	local throw = Effects.throw(thrown, Viewmodel.ballPosition(), target, travel, function()
		if view then
			Effects.confetti(lastTarget, thrown.sparks, 12 + thrown.sparks * 0.3, 0.45, thrown.trail)
		else
			Effects.puff(point, 5, 0.7)
			Sound.play("dribble", 0.9)
		end
	end)
	if cinematic then
		-- BALL CAM!
		nextBallCam = now + 12
		ballCam = { throw = throw, view = view, hitAt = nil, saved = camera.CFrame, side = if math.random() < 0.5 then -1 else 1,
			lastCenter = view:center(), camPos = origin, dir = dir }
		camera.CameraType = Enum.CameraType.Scriptable
		Hud.cinema(true)
		Sound.play("whoosh", 0.6)
	end
end

-- Chases the ball through the air, then circles the dino while it gets dunked on.
local function stepBallCam(cam: BallCam, dt: number, now: number)
	local camera = workspace.CurrentCamera
	if not cam.view.finished then
		cam.lastCenter = cam.view:center()
	end
	local target = cam.lastCenter
	local size = cam.view.rig.size * 1.15 + 3
	if not cam.hitAt then
		local pos, u = cam.throw.pos, cam.throw.u
		if cam.throw.vel.Magnitude > 1 then
			cam.dir = cam.throw.vel.Unit
		end
		local aim = CFrame.lookAt(pos, pos + cam.dir)
		cam.camPos = (aim * CFrame.new(cam.side * ((1 - u) * 2.6 + 1.6), 1.1, 7.5 - u * 2)).Position
		camera.CFrame = CFrame.lookAt(cam.camPos, pos + cam.dir * 5)
		camera.FieldOfView = 70 + u * 16
		if cam.throw.landed then
			cam.hitAt = now
			local flat = (cam.dir * Vector3.new(1, 0, 1) + Vector3.new(0, 0, 0.001)).Unit
			local right = flat:Cross(Vector3.yAxis)
			cam.camPos = target - flat * size * 1.6 + right * cam.side * size * 0.7 + Vector3.new(0, size * 0.35, 0)
			Effects.shake(0.8)
		end
	else
		local held = now - cam.hitAt
		local orbit = CFrame.new(target) * CFrame.Angles(0, dt * 0.5 * cam.side, 0) * CFrame.new(-target)
		cam.camPos = orbit * cam.camPos
		camera.CFrame = camera.CFrame:Lerp(CFrame.lookAt(cam.camPos, target), Util.damp(14, dt))
		camera.FieldOfView = Util.lerp(camera.FieldOfView, 58, Util.damp(8, dt))
		if held > 2.3 then
			endBallCam()
		end
	end
end

-- ------------------------------------------------------------------ dinos
local dinos = workspace:WaitForChild("Dinos")
local function addDino(inst: Instance)
	if inst:GetAttribute("Species") and inst:GetAttribute("State") ~= "Dead" then
		local view = DinoView.new(inst)
		views[inst.Name] = view
		Effects.puff(view.pos, 5, view.def.scale * 0.7)
	end
end
local pets = workspace:WaitForChild("Pets")
for _, group in { dinos, pets } do
	group.ChildAdded:Connect(addDino)
	group.ChildRemoved:Connect(function(inst)
		local view = views[inst.Name]
		if view then
			views[inst.Name] = nil
			view:destroy()
		end
	end)
end

-- ------------------------------------------------------------------ remotes
Remotes.ShotResult.OnClientEvent:Connect(function(r: any)
	local view = views[r.id]
	local wait = 0
	if view then
		wait = math.clamp(view.holdDeath - os.clock(), 0, 2)
	end
	task.delay(wait, function()
		if not r.killed then
			Hud.hitmarker(if r.head then Color3.fromRGB(255, 220, 70) else Color3.new(1, 1, 1), false)
			Sound.play("hit")
			if view and not view.finished then
				Effects.text(view:center(), if r.head then "HEAD!" else "boing", Color3.new(1, 1, 1), 26, 0.7)
			end
			return
		end
		Hud.hitmarker(Color3.fromRGB(255, 80, 70), true)
		Hud.feed("+$" .. Util.short(r.coins), 40, Color3.fromRGB(255, 215, 70))
		local extras = {}
		if r.head then
			table.insert(extras, "SLAM DUNK")
		end
		if r.dist > Config.LongShotStuds then
			table.insert(extras, "3-POINTER")
		end
		local mutation = Config.MutationById[r.mutation]
		Hud.feed((if mutation then string.upper(r.mutation) .. " " else "") .. r.name .. (if #extras > 0 then "  -  " .. table.concat(extras, " + ") else ""), 24, if mutation then mutation.color else Config.RarityColors[r.rarity])
		if r.isNew then
			Hud.banner("NEW DINO:  " .. r.name .. "!", Config.RarityColors[r.rarity])
		end
		if r.kept then
			Hud.feed("Joined your pen!  $" .. Util.short(r.income) .. "/s", 20, Color3.fromRGB(130, 255, 140))
		elseif r.sold > 0 then
			Hud.feed("Pen full, sold for $" .. Util.short(r.sold), 20, Color3.fromRGB(255, 225, 130))
		end
		Hud.combo(r.combo)
	end)
end)

Remotes.ShotFX.OnClientEvent:Connect(function(shooter: Player, point: Vector3, ballId: string)
	local character = shooter.Character
	local hand = character and (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")) :: BasePart?
	local spec = Config.BallById[ballId]
	if hand and spec then
		Effects.throw(spec, hand.Position, function()
			return point
		end, Config.flight((point - hand.Position).Magnitude), function()
			Effects.confetti(point, spec.sparks // 2, 12, 0.4, spec.trail)
		end)
	end
end)

Remotes.Announce.OnClientEvent:Connect(function(kind: string, message: string, color: Color3)
	Hud.banner(message, color)
	Sound.play("win", if kind == "boss" then 0.7 else 1)
	if kind == "boss" then
		Effects.shake(0.6)
	end
end)

-- ------------------------------------------------------------------ input
Hud.build({
	fire = function()
		throwBall()
	end,
	reload = function()
		reload()
	end,
	view = function()
		setOverhead(not overhead)
	end,
	focusToggle = function()
		setOverhead(false)
		wantFocus = not wantFocus
	end,
})
Hud.onShopToggle = function(open)
	if open then
		wantFocus = false
	end
end

UserInputService.InputBegan:Connect(function(input, processed)
	local key, kind = input.KeyCode, input.UserInputType
	if UserInputService:GetFocusedTextBox() then
		return
	end
	if key == Enum.KeyCode.B or key == Enum.KeyCode.ButtonY then
		if not ballCam then
			Hud.toggle("shop")
		end
	elseif key == Enum.KeyCode.N or key == Enum.KeyCode.DPadLeft then
		if not ballCam then
			Hud.toggle("index")
		end
	elseif key == Enum.KeyCode.G or key == Enum.KeyCode.DPadRight then
		if not ballCam then
			Hud.toggle("rebirth")
		end
	elseif key == Enum.KeyCode.LeftShift or key == Enum.KeyCode.ButtonL3 then
		holdBreath = true
	elseif processed or Hud.shopOpen then
		return
	elseif kind == Enum.UserInputType.MouseButton1 or key == Enum.KeyCode.ButtonR2 then
		throwBall()
	elseif kind == Enum.UserInputType.MouseButton2 or key == Enum.KeyCode.ButtonL2 then
		if not overhead then -- right-drag turns the camera up there
			wantFocus = true
		end
	elseif key == Enum.KeyCode.V or key == Enum.KeyCode.DPadDown then
		setOverhead(not overhead)
	elseif key == Enum.KeyCode.C then
		openChest()
	elseif key == Enum.KeyCode.R or key == Enum.KeyCode.ButtonX then
		reload()
	elseif key == Enum.KeyCode.F or key == Enum.KeyCode.DPadUp then
		Viewmodel.inspect()
	end
end)
UserInputService.InputEnded:Connect(function(input)
	local key, kind = input.KeyCode, input.UserInputType
	if kind == Enum.UserInputType.MouseButton2 or key == Enum.KeyCode.ButtonL2 then
		wantFocus = false
	elseif key == Enum.KeyCode.LeftShift or key == Enum.KeyCode.ButtonL3 then
		holdBreath = false
	end
end)

-- walk up to a stall and press the prompt
ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local opens = prompt:GetAttribute("Opens")
	if opens == "chest" then
		openChest()
	elseif opens and not ballCam then
		Hud.toggle(opens :: string, true)
	end
end)

-- ------------------------------------------------------------------ frame loops
RunService:BindToRenderStep("DinoDunkCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local camera = workspace.CurrentCamera
	local now = os.clock()
	local shakeCF = Effects.step(dt, camera.CFrame.Position)

	if reloadUntil and now >= reloadUntil then
		reloadUntil = nil
		ammo = ball.mag
		Hud.setAmmo(ammo, ball, false)
	elseif ammo == 0 and not reloadUntil and now > readyAt then
		reload()
	end

	local focusing = wantFocus and not reloadUntil and not Hud.shopOpen and alive()
	focus += ((if focusing then 1 else 0) - focus) * Util.damp(if focusing then 13 else 17, dt)
	if focusing and focus > 0.995 then
		focus = 1
	end

	-- dinos (after our own cam maths so ball cam sees fresh positions)
	local serverNow = workspace:GetServerTimeNow()
	local parts: { BasePart }, cframes: { CFrame } = {}, {}
	local bossFraction: number? = nil
	for _, view in views do
		view:update(dt, serverNow, now, parts, cframes)
		if view.def.rarity == "Boss" and not view.finished and not view.deadAt and not view.leaveAt then
			bossFraction = view.hp / view.def.hp
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end
	Hud.setBoss(bossFraction)
	Ambient.step()

	local cam = ballCam
	if cam then
		stepBallCam(cam, dt, now)
		camera.CFrame *= shakeCF
		Viewmodel.setHidden(true)
		Hud.step(dt, 0)
		return
	end

	if overhead then
		camera.FieldOfView = BASE_FOV
		UserInputService.MouseDeltaSensitivity = 1
		swayPrev = Vector2.zero
		Viewmodel.setHidden(true)
		Hud.step(dt, 0)
		return
	end

	-- focus zoom, breathing sway and shake. We add only the change since last frame,
	-- because Roblox's camera script keeps whatever direction we leave it in.
	camera.FieldOfView = Util.lerp(BASE_FOV, ball.zoom, Util.smooth(focus))
	UserInputService.MouseDeltaSensitivity = math.max(camera.FieldOfView / BASE_FOV, 0.12)
	local swaySize = focus * (if holdBreath then 0.0003 else 0.0018)
	local sway = Vector2.new(math.sin(now * 1.1) + math.sin(now * 2.3) * 0.3, math.sin(now * 1.7 + 1)) * swaySize
	local sx, sy = shakeCF:ToOrientation()
	sway += Vector2.new(sy, sx) * (1 - focus * 0.75)
	camera.CFrame *= CFrame.Angles(sway.Y - swayPrev.Y, sway.X - swayPrev.X, 0)
	swayPrev = sway

	-- landing dip
	local h = humanoid()
	local falling = h ~= nil and h.FloorMaterial == Enum.Material.Air
	if wasFalling and not falling then
		Viewmodel.land()
	end
	wasFalling = falling

	local speed = 0
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root and not falling then
		speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
	end
	Viewmodel.setHidden(not alive())
	Viewmodel.step(dt, camera.CFrame, focus, speed, ammo)
	Hud.step(dt, focus)

	if now - lastScan > 0.08 then
		lastScan = now
		local info, point
		if focus > 0.8 then
			info, point = cast(camera.CFrame.Position, camera.CFrame.LookVector)
		end
		if info and point then
			local name, color = info.view:label()
			Hud.setTarget(name, color, (point - camera.CFrame.Position).Magnitude)
		else
			Hud.setTarget(nil)
		end
	end
end)

-- Hide the third-person ball for its owner; everyone else still sees it.
local function onCharacter(character: Model)
	local function hide(tool: Instance)
		if tool.Name ~= "DinoDunk" then
			return
		end
		local function each(d: Instance)
			if d:IsA("BasePart") then
				d.LocalTransparencyModifier = if overhead then 0 else 1
			end
		end
		for _, d in tool:GetDescendants() do
			each(d)
		end
		tool.DescendantAdded:Connect(each)
	end
	character.ChildAdded:Connect(hide)
	for _, child in character:GetChildren() do
		hide(child)
	end
	task.wait(0.2)
	equip()
end

player:GetAttributeChangedSignal("Ball"):Connect(equip)
player.CharacterAdded:Connect(onCharacter)
if player.Character then
	task.spawn(onCharacter, player.Character)
end

task.spawn(function()
	for _ = 1, 20 do
		if pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
		end) then
			break
		end
		task.wait(0.5)
	end
end)

Ambient.start()
for _, group in { dinos, pets } do
	for _, inst in group:GetChildren() do
		addDino(inst)
	end
end
equip()

-- Realistic dinos need one switch that only the game's owner can turn on, so tell them (and nobody else).
if RunService:IsStudio() or game.CreatorId == player.UserId then
	task.spawn(function()
		while not Sculpt.failed do
			task.wait(2)
		end
		for _ = 1, 4 do
			Hud.banner("Only you see this: turn on Allow Mesh / Image APIs", Color3.fromRGB(255, 190, 90))
			Hud.banner("(Game Settings > Security) for realistic dinos", Color3.fromRGB(255, 190, 90))
			task.wait(6)
		end
	end)
end
