--!strict
-- Ties the client together: input, shooting, camera, bullet cam and the per-frame update.
if not game:IsLoaded() then
	game.Loaded:Wait()
end
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = ReplicatedStorage:WaitForChild("Remotes") :: any
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local AnimalView = require(script.Parent.AnimalView)
local Ambient = require(script.Parent.Ambient)
local Effects = require(script.Parent.Effects)
local Hud = require(script.Parent.Hud)
local Sound = require(script.Parent.Sound)
local Viewmodel = require(script.Parent.Viewmodel)

local player = Players.LocalPlayer
local views: { [string]: any } = {}

local rifle: Config.Rifle = Config.Rifles[1]
local ammo = 0
local readyAt = 0 -- when we may shoot again
local reloadUntil: number? = nil
local wantScope, holdBreath = false, false
local scope = 0
local swayPrev = Vector2.zero
local recoil, recoilPrev = 0, 0
local lastScan = 0
local wasFalling = false

type BulletCam = {
	part: Part, view: any, from: Vector3, start: number, travel: number, hitAt: number?,
	saved: CFrame, side: number, lastCenter: Vector3, puff: number, camPos: Vector3,
}
local bulletCam: BulletCam? = nil
local nextBulletCam = 0

local BASE_FOV = 70

local function humanoid(): Humanoid?
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid") or nil
end

local function alive(): boolean
	local h = humanoid()
	return h ~= nil and h.Health > 0
end

-- ------------------------------------------------------------------ rifle
local function equip()
	rifle = Config.RifleById[player:GetAttribute("Rifle") :: string or "Popper"] or Config.Rifles[1]
	ammo = rifle.mag
	reloadUntil = nil
	readyAt = os.clock() + 0.5
	local skin = Color3.fromRGB(255, 204, 153)
	local character = player.Character
	local colors = character and character:FindFirstChildOfClass("BodyColors")
	if colors then
		skin = colors.RightArmColor3
	end
	Viewmodel.equip(rifle, skin)
	Hud.setAmmo(ammo, rifle, false)
end

local function reload()
	if reloadUntil or ammo >= rifle.mag or bulletCam or not alive() then
		return
	end
	reloadUntil = os.clock() + rifle.reloadTime
	Remotes.Reload:FireServer()
	Viewmodel.reload()
	Hud.setAmmo(ammo, rifle, true)
end

local function cast(origin: Vector3, dir: Vector3): (any?, Vector3)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { AnimalView.folder, (workspace :: any).Map }
	local hit = workspace:Raycast(origin, dir * 1200, params)
	local info = hit and AnimalView.partInfo[hit.Instance :: BasePart]
	if not info then
		-- be kind: a near miss still counts
		local fat = workspace:Spherecast(origin, 0.8, dir * 1000, params)
		local fatInfo = fat and AnimalView.partInfo[fat.Instance :: BasePart]
		if fat and fatInfo then
			return fatInfo, fat.Position
		end
	end
	return info, if hit then hit.Position else origin + dir * 700
end

local function endBulletCam()
	local cam = bulletCam
	if not cam then
		return
	end
	bulletCam = nil
	cam.part:Destroy()
	cam.view.holdDeath = 0
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Custom
	camera.CFrame = cam.saved
	Hud.cinema(false)
end

local function fire()
	if bulletCam then
		if bulletCam.hitAt then
			endBulletCam() -- click to skip
		end
		return
	end
	local now = os.clock()
	if Hud.shopOpen or not alive() or now < readyAt or reloadUntil then
		return
	end
	if ammo <= 0 then
		Sound.play("empty")
		reload()
		return
	end
	ammo -= 1
	readyAt = now + rifle.fireTime
	Hud.setAmmo(ammo, rifle, false)

	local camera = workspace.CurrentCamera
	local origin, dir = camera.CFrame.Position, camera.CFrame.LookVector
	local info, point = cast(origin, dir)
	local view: any = info and info.view
	if view and (view.deadAt or view.state == "Dead") then
		view = nil
	end
	Remotes.Shoot:FireServer(origin, dir, view and view.id or nil, view and info.head or false)

	local muzzle = Viewmodel.muzzle()
	local from = if scope > 0.8 then origin + dir * 4 - camera.CFrame.UpVector * 0.6 else muzzle
	Sound.play("shoot", 1.1 / math.sqrt(rifle.damage) + 0.2)
	Viewmodel.fire()
	recoil += 0.028
	Effects.shake(0.35)
	if scope < 0.8 then
		-- blocky muzzle flash
		for _ = 1, 7 do
			Effects.piece(muzzle, dir * math.random(8, 22) + Vector3.new(math.random(-5, 5), math.random(-3, 6), math.random(-5, 5)),
				Vector3.one * 0.22, rifle.tracer, 0.18, { gravity = 0, neon = true, floor = false })
		end
	end

	if view then
		local hp = view.inst:GetAttribute("HP") :: number
		local damage = rifle.damage * (if info.head then Config.HeadshotDamage else 1)
		local kill = hp <= damage
		local dist = (point - origin).Magnitude
		local special = info.head or view.golden or view.def.rarity == "Mythic" or view.def.rarity == "Boss"
		if kill and special and scope > 0.8 and dist > 60 and now > nextBulletCam then
			-- BULLET CAM!
			nextBulletCam = now + 12
			local bullet = Instance.new("Part")
			bullet.Anchored = true
			bullet.CanCollide = false
			bullet.CanQuery = false
			bullet.CanTouch = false
			bullet.Size = Vector3.new(0.5, 0.5, 1.5)
			bullet.Color = rifle.tracer
			bullet.Material = Enum.Material.Neon
			bullet.CFrame = CFrame.lookAt(from, point)
			bullet.Parent = workspace
			local travel = math.clamp(dist / 260, 0.8, 1.5)
			local cam: any = { part = bullet, view = view, from = from, start = now, travel = travel, hitAt = nil, saved = camera.CFrame,
				side = if math.random() < 0.5 then -1 else 1, lastCenter = view:center(), puff = 0, camPos = origin }
			bulletCam = cam
			view.holdDeath = now + travel
			camera.CameraType = Enum.CameraType.Scriptable
			Hud.cinema(true)
			Sound.play("whoosh", 0.6)
			return
		end
		if kill then
			view.holdDeath = now + dist / 900
		end
	end
	local color = rifle.tracer
	Effects.tracer(from, point, color, 900, function()
		if view then
			Effects.confetti(point, 6, 14, 0.4, { color, Color3.new(1, 1, 1) })
		else
			Effects.puff(point, 5, 0.7)
		end
	end)
end

-- Moves the camera while the bullet flies and the animal gets bonked.
local function stepBulletCam(cam: BulletCam, dt: number, now: number)
	local camera = workspace.CurrentCamera
	if not cam.view.finished then
		cam.lastCenter = cam.view:center()
	end
	local target = cam.lastCenter
	local size = cam.view.def.scale * 3 + 3
	if not cam.hitAt then
		local u = math.min((now - cam.start) / cam.travel, 1)
		local eased = u * u * 0.55 + u * 0.45
		local pos = cam.from:Lerp(target, eased)
		local aim = CFrame.lookAt(pos, target + (target - cam.from).Unit)
		cam.part.CFrame = aim * CFrame.Angles(0, 0, now * 25)
		-- spiral trail
		if now > cam.puff then
			cam.puff = now + 0.02
			local a = now * 22
			Effects.piece(pos + aim.RightVector * math.cos(a) * 0.7 + aim.UpVector * math.sin(a) * 0.7, Vector3.zero,
				Vector3.one * 0.28, rifle.tracer, 0.5, { gravity = 0, neon = true, floor = false })
		end
		local swing = (1 - u) * 2.6 + 1.2
		cam.camPos = (aim * CFrame.new(cam.side * swing, 0.9, 5.5 - u * 1.5)).Position
		camera.CFrame = CFrame.lookAt(cam.camPos, pos + aim.LookVector * 6)
		camera.FieldOfView = 70 + u * 18
		if u >= 1 then
			cam.hitAt = now
			cam.part.Transparency = 1
			cam.camPos = target - aim.LookVector * size * 1.6 + aim.RightVector * cam.side * size * 0.7 + Vector3.new(0, size * 0.35, 0)
			Effects.shake(0.8)
		end
	else
		local held = now - cam.hitAt
		local orbit = CFrame.new(target) * CFrame.Angles(0, dt * 0.5 * cam.side, 0) * CFrame.new(-target)
		cam.camPos = orbit * cam.camPos
		camera.CFrame = camera.CFrame:Lerp(CFrame.lookAt(cam.camPos, target), Util.damp(14, dt))
		camera.FieldOfView = Util.lerp(camera.FieldOfView, 58, Util.damp(8, dt))
		if held > 1.9 then
			endBulletCam()
		end
	end
end

-- ------------------------------------------------------------------ animals
local animals = workspace:WaitForChild("Animals")
local function addAnimal(inst: Instance)
	if inst:GetAttribute("Species") and inst:GetAttribute("State") ~= "Dead" then
		local view = AnimalView.new(inst)
		views[inst.Name] = view
		Effects.puff(view.pos, 5, view.def.scale * 0.7)
	end
end
animals.ChildAdded:Connect(addAnimal)
animals.ChildRemoved:Connect(function(inst)
	local view = views[inst.Name]
	if view then
		views[inst.Name] = nil
		view:destroy()
	end
end)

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
				Effects.text(view:center(), if r.head then "HEAD!" else "ouch", Color3.new(1, 1, 1), 26, 0.7)
			end
			return
		end
		Hud.hitmarker(Color3.fromRGB(255, 80, 70), true)
		Hud.feed("+" .. Util.commas(r.coins), 40, Color3.fromRGB(255, 215, 70))
		local extras = {}
		if r.head then
			table.insert(extras, "HEADSHOT")
		end
		if r.golden then
			table.insert(extras, "GOLDEN x" .. Config.GoldenMultiplier)
		end
		if r.dist > Config.LongShotStuds then
			table.insert(extras, "LONG SHOT")
		end
		Hud.feed(r.name .. (if #extras > 0 then "  -  " .. table.concat(extras, " + ") else ""), 24, Config.RarityColors[r.rarity])
		Hud.combo(r.combo)
	end)
end)

Remotes.ShotFX.OnClientEvent:Connect(function(shooter: Player, point: Vector3, rifleId: string)
	local character = shooter.Character
	local hand = character and (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")) :: BasePart?
	local spec = Config.RifleById[rifleId]
	if hand and spec then
		Effects.tracer(hand.Position + (point - hand.Position).Unit * 4, point, spec.tracer, 700, function()
			Effects.puff(point, 3, 0.6)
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
		fire()
	end,
	reload = function()
		reload()
	end,
	scopeToggle = function()
		wantScope = not wantScope
	end,
})
Hud.onShopToggle = function(open)
	if open then
		wantScope = false
	end
end

UserInputService.InputBegan:Connect(function(input, processed)
	local key, kind = input.KeyCode, input.UserInputType
	if UserInputService:GetFocusedTextBox() then
		return
	end
	if key == Enum.KeyCode.B or key == Enum.KeyCode.ButtonY then
		if not bulletCam then
			Hud.toggleShop()
		end
	elseif key == Enum.KeyCode.LeftShift or key == Enum.KeyCode.ButtonL3 then
		holdBreath = true
	elseif processed or Hud.shopOpen then
		return
	elseif kind == Enum.UserInputType.MouseButton1 or key == Enum.KeyCode.ButtonR2 then
		fire()
	elseif kind == Enum.UserInputType.MouseButton2 or key == Enum.KeyCode.ButtonL2 then
		wantScope = true
	elseif key == Enum.KeyCode.R or key == Enum.KeyCode.ButtonX then
		reload()
	elseif key == Enum.KeyCode.F or key == Enum.KeyCode.DPadUp then
		Viewmodel.inspect()
	end
end)
UserInputService.InputEnded:Connect(function(input)
	local key, kind = input.KeyCode, input.UserInputType
	if kind == Enum.UserInputType.MouseButton2 or key == Enum.KeyCode.ButtonL2 then
		wantScope = false
	elseif key == Enum.KeyCode.LeftShift or key == Enum.KeyCode.ButtonL3 then
		holdBreath = false
	end
end)

-- ------------------------------------------------------------------ frame loops
RunService:BindToRenderStep("SniperCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local camera = workspace.CurrentCamera
	local now = os.clock()
	local shakeCF = Effects.step(dt, camera.CFrame.Position)

	if reloadUntil and now >= reloadUntil then
		reloadUntil = nil
		ammo = rifle.mag
		Hud.setAmmo(ammo, rifle, false)
	elseif ammo == 0 and not reloadUntil and now > readyAt then
		reload()
	end

	local scoping = wantScope and not reloadUntil and not Hud.shopOpen and alive()
	scope += ((if scoping then 1 else 0) - scope) * Util.damp(if scoping then 13 else 17, dt)
	if scoping and scope > 0.995 then
		scope = 1
	end

	-- animals (after our own cam maths so bullet cam sees fresh positions)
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

	local cam = bulletCam
	if cam then
		stepBulletCam(cam, dt, now)
		camera.CFrame *= shakeCF
		Viewmodel.setHidden(true)
		Hud.step(dt, 0, 0)
		return
	end

	-- scope zoom, breathing sway and recoil. We add only the change since last frame,
	-- because Roblox's camera script keeps whatever direction we leave it in.
	camera.FieldOfView = Util.lerp(BASE_FOV, rifle.zoom, Util.smooth(scope))
	UserInputService.MouseDeltaSensitivity = math.max(camera.FieldOfView / BASE_FOV, 0.12)
	local swaySize = scope * (if holdBreath then 0.0004 else 0.0028)
	local sway = Vector2.new(math.sin(now * 1.1) + math.sin(now * 2.3) * 0.3, math.sin(now * 1.7 + 1)) * swaySize
	local sx, sy = shakeCF:ToOrientation()
	sway += Vector2.new(sy, sx) * (1 - scope * 0.75)
	recoil *= math.exp(-7 * dt)
	camera.CFrame *= CFrame.Angles(sway.Y - swayPrev.Y + recoil - recoilPrev, sway.X - swayPrev.X, 0)
	swayPrev, recoilPrev = sway, recoil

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
	Viewmodel.setHidden(scope > 0.85 or not alive())
	Viewmodel.step(dt, camera.CFrame, scope, speed)
	Hud.step(dt, scope, recoil * 10)

	if now - lastScan > 0.08 then
		lastScan = now
		local info, point
		if scope > 0.8 then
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

-- Hide the third-person gun for its owner; everyone else still sees it.
local function onCharacter(character: Model)
	local function hide(tool: Instance)
		if tool.Name ~= "Sniper" then
			return
		end
		local function each(d: Instance)
			if d:IsA("BasePart") then
				d.LocalTransparencyModifier = 1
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

player:GetAttributeChangedSignal("Rifle"):Connect(equip)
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
for _, inst in animals:GetChildren() do
	addAnimal(inst)
end
equip()
