--!strict
-- The first-person gun and blocky arms, fully animated: equip, sway, bob, kick, bolt, reload, inspect.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local GunModel = require(Shared.GunModel)
local Rig = require(Shared.Rig)
local Util = require(Shared.Util)
local Sound = require(script.Parent.Sound)

local Viewmodel = {}
local keys = Util.keys
local SCALE = 0.42

local folder = Instance.new("Folder")
folder.Name = "Viewmodel"
folder.Parent = workspace

local rig: Rig.Rig? = nil
local rifle: Config.Rifle = Config.Rifles[1]
local parts: { BasePart } = {}
local cframes: { CFrame } = {}
local hidden = false

local timers = { equip = 0, fire = 99, reload = 99, inspect = 99, land = 99 } :: { [string]: number }
local cues: { { any } } = {}
local swayX, swayY = 0, 0
local kick, kickV = 0, 0
local bob, bobAmount = 0, 0
local lastLook = Vector3.new(0, 0, -1)
local root = CFrame.identity

function Viewmodel.equip(newRifle: Config.Rifle, skin: Color3)
	for _, p in parts do
		p:Destroy()
	end
	table.clear(parts)
	table.clear(cframes)
	table.clear(cues)
	rifle = newRifle
	local r = Rig.scaled(GunModel.build(rifle, skin), SCALE)
	rig = r
	for i, block in r.blocks do
		local p = Rig.makePart(block)
		p.CastShadow = false
		p.Parent = folder
		parts[i] = p
	end
	timers.equip = 0
	timers.fire, timers.reload, timers.inspect = 99, 99, 99
	Sound.play("whoosh")
end

local function cue(delayTime: number, sound: string)
	table.insert(cues, { delayTime, sound })
end

function Viewmodel.fire()
	timers.fire = 0
	timers.inspect = 99
	kickV += 9
	cue(rifle.fireTime * 0.35, "bolt")
	cue(rifle.fireTime * 0.6, "bolt")
end

function Viewmodel.reload()
	timers.reload = 0
	timers.inspect = 99
	cue(rifle.reloadTime * 0.22, "magOut")
	cue(rifle.reloadTime * 0.62, "magIn")
	cue(rifle.reloadTime * 0.8, "bolt")
end

function Viewmodel.inspect()
	if timers.reload > rifle.reloadTime and timers.fire > rifle.fireTime and timers.inspect > 2.2 then
		timers.inspect = 0
		Sound.play("whoosh", 1.3)
	end
end

function Viewmodel.land()
	timers.land = 0
end

function Viewmodel.muzzle(): Vector3
	return root * (GunModel.Muzzle * SCALE)
end

function Viewmodel.setHidden(value: boolean)
	if value ~= hidden then
		hidden = value
		for i, p in parts do
			p.LocalTransparencyModifier = if value then 1 else 0
		end
	end
end

function Viewmodel.step(dt: number, camera: CFrame, scope: number, moveSpeed: number)
	local r = rig
	if not r then
		return
	end
	for name in timers do
		timers[name] += dt
	end
	for i = #cues, 1, -1 do
		cues[i][1] -= dt
		if cues[i][1] <= 0 then
			Sound.play(cues[i][2])
			table.remove(cues, i)
		end
	end

	local t = os.clock()
	-- gun lags behind the mouse
	local look = camera:VectorToObjectSpace(lastLook)
	lastLook = camera.LookVector
	swayX = Util.lerp(swayX, math.clamp(look.X * 2.2, -0.25, 0.25), Util.damp(12, dt))
	swayY = Util.lerp(swayY, math.clamp(look.Y * 2.2, -0.2, 0.2), Util.damp(12, dt))
	-- recoil spring
	local sdt = math.min(dt, 1 / 30)
	kickV += (-kick * 170 - kickV * 15) * sdt
	kick += kickV * sdt
	-- footsteps
	bobAmount = Util.lerp(bobAmount, math.clamp(moveSpeed / 18, 0, 1), Util.damp(8, dt))
	bob += dt * 11
	local bx = math.sin(bob * 0.5 * 2) * 0.05 * bobAmount
	local by = -math.abs(math.cos(bob)) * 0.06 * bobAmount
	local steady = 1 - scope * 0.85

	local hip = CFrame.new(0.62, -0.58, -1.15) * CFrame.Angles(0.02, 0.06, 0)
	local aim = CFrame.new(0, -0.32, -0.75)
	local cf = hip:Lerp(aim, Util.smooth(scope))
	cf *= CFrame.new((bx + math.sin(t * 1.1) * 0.012 + swayX) * steady, (by + math.sin(t * 2.2) * 0.014 + swayY) * steady, kick * 0.6)
		* CFrame.Angles(kick * 0.35 + swayY * 0.6 * steady, swayX * 0.8 * steady, (-swayX * 1.4 + bx * 1.5) * steady)

	-- equip: swing up from below with a little overshoot
	if timers.equip < 0.55 then
		local e = Util.backOut(timers.equip / 0.55)
		cf *= CFrame.new(0, (e - 1) * 1.6, 0) * CFrame.Angles((e - 1) * 1.1, (1 - e) * 0.6, 0)
	end
	-- landing dip
	if timers.land < 0.45 then
		cf *= CFrame.new(0, keys(timers.land, { { 0, 0 }, { 0.1, -0.16 }, { 0.28, 0.03 }, { 0.45, 0 } }), 0)
	end

	local pose: Rig.Pose = {}
	local function set(bone: string, rx: number, ry: number, rz: number, px: number, py: number, pz: number)
		pose[bone] = { rx, ry, rz, px * SCALE, py * SCALE, pz * SCALE }
	end

	-- bolt action after each shot
	local b = timers.fire / rifle.fireTime
	if b < 1 and timers.reload > rifle.reloadTime then
		local lift = keys(b, { { 0.22, 0 }, { 0.32, 1 }, { 0.68, 1 }, { 0.78, 0 } })
		local back = keys(b, { { 0.34, 0 }, { 0.46, 1 }, { 0.54, 1 }, { 0.66, 0 } })
		local grab = keys(b, { { 0.12, 0 }, { 0.24, 1 }, { 0.78, 1 }, { 0.92, 0 } })
		set("Bolt", 0, 0, lift * 0.9, 0, 0, back * 0.55)
		set("HandR", 0.2 * grab, 0, 0.3 * grab, 0.42 * grab, (0.62 + lift * 0.2) * grab, back * 0.55 * grab)
		cf *= CFrame.Angles(back * 0.06, 0, -lift * 0.12)
	end
	-- reload: tip, yank mag, new mag, smack it, rack it
	local u = timers.reload / rifle.reloadTime
	if u < 1 then
		local tip = keys(u, { { 0, 0 }, { 0.14, 1 }, { 0.74, 1 }, { 0.92, 0 } })
		local smack = keys(u, { { 0.58, 0 }, { 0.62, 1 }, { 0.7, 0 } })
		cf *= CFrame.new(-0.12 * tip, 0.1 * tip + smack * 0.07, 0.1 * tip) * CFrame.Angles(0.35 * tip + smack * 0.12, 0.25 * tip, -0.5 * tip)
		local drop = keys(u, { { 0.2, 0 }, { 0.34, 1 }, { 0.42, 1 }, { 0.6, 0 } })
		set("Mag", drop * 0.5, 0, 0, -drop * 0.6, -drop * 3.2, 0)
		local reach = keys(u, { { 0.06, 0 }, { 0.18, 1 }, { 0.66, 1 }, { 0.8, 0 } })
		set("HandL", 0, 0, 0, (0.1 - drop * 0.6) * reach, (-0.35 - drop * 3.2) * reach, 0.55 * reach)
		local rack = keys(u, { { 0.74, 0 }, { 0.81, 1 }, { 0.88, 0 } })
		set("Bolt", 0, 0, math.min(rack * 2, 1) * 0.9, 0, 0, rack * 0.55)
		set("HandR", 0, 0, 0, 0.42 * rack, 0.62 * rack, rack * 0.5)
	end
	-- inspect: show off both sides, then a full cowboy spin
	local n = timers.inspect
	if n < 2.2 then
		local yaw = keys(n, { { 0, 0 }, { 0.35, 0.9 }, { 0.8, 0.9 }, { 1.15, -0.5 }, { 1.4, 0 } })
		local roll = keys(n, { { 0, 0 }, { 0.35, 0.5 }, { 0.8, 0.5 }, { 1.15, -0.6 }, { 1.4, 0 } })
		local spin = keys(n, { { 1.4, 0 }, { 2.05, math.pi * 2 } })
		local up = keys(n, { { 0, 0 }, { 0.35, 1 }, { 1.9, 1 }, { 2.2, 0 } })
		cf *= CFrame.new(-0.1 * up, 0.12 * up, -0.2 * up) * CFrame.Angles(0, yaw, roll)
		set("Gun", spin, 0, 0, 0, 0, 0)
	end

	root = camera * cf
	Rig.solve(r, root, pose, Vector3.one, cframes)
	workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
end

return Viewmodel
