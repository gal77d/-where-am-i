--!strict
-- First-person hands and ball: idle dribble, sway, bob, throw, grab the next ball, finger spin.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local BallModel = require(Shared.BallModel)
local Rig = require(Shared.Rig)
local Util = require(Shared.Util)
local Sound = require(script.Parent.Sound)

local Viewmodel = {}
local keys = Util.keys
local SCALE = 0.36

local folder = Instance.new("Folder")
folder.Name = "Viewmodel"
folder.Parent = workspace

local rig: Rig.Rig? = nil
local ball: Config.Ball = Config.Balls[1]
local parts: { BasePart } = {}
local cframes: { CFrame } = {}
local hidden = false
local ballShown = true

local timers = { equip = 0, throw = 99, grab = 99, inspect = 99, land = 99 } :: { [string]: number }
local swayX, swayY = 0, 0
local bob, bobAmount = 0, 0
local spin = 0
local dribbleT, dribbleW = 0, 0
local lastLook = Vector3.new(0, 0, -1)
local ballWorld = Vector3.zero

local function setVisible()
	local r = rig
	if not r then
		return
	end
	for i, block in r.blocks do
		local isBall = block.name ~= "Arm"
		parts[i].LocalTransparencyModifier = if hidden or (isBall and not ballShown) then 1 else 0
	end
end

function Viewmodel.equip(newBall: Config.Ball, skin: Color3)
	for _, p in parts do
		p:Destroy()
	end
	table.clear(parts)
	table.clear(cframes)
	ball = newBall
	local r = Rig.scaled(BallModel.build(ball, skin), SCALE)
	rig = r
	for i, block in r.blocks do
		local p = Rig.makePart(block)
		p.CastShadow = false
		p.Parent = folder
		parts[i] = p
	end
	timers.equip = 0
	timers.throw, timers.grab, timers.inspect = 99, 99, 99
	ballShown = true
	setVisible()
	Sound.play("whoosh")
end

function Viewmodel.throw()
	timers.throw = 0
	timers.inspect = 99
end

function Viewmodel.grab()
	timers.grab = 0
	timers.inspect = 99
end

function Viewmodel.inspect()
	if timers.grab > ball.reloadTime and timers.throw > ball.throwTime and timers.inspect > 2.4 then
		timers.inspect = 0
		Sound.play("whoosh", 1.3)
	end
end

function Viewmodel.land()
	timers.land = 0
end

function Viewmodel.ballPosition(): Vector3
	return ballWorld
end

function Viewmodel.setHidden(value: boolean)
	if value ~= hidden then
		hidden = value
		setVisible()
	end
end

function Viewmodel.step(dt: number, camera: CFrame, focus: number, moveSpeed: number, ammo: number)
	local r = rig
	if not r then
		return
	end
	for name in timers do
		timers[name] += dt
	end
	local t = os.clock()
	-- hands lag behind the mouse
	local look = camera:VectorToObjectSpace(lastLook)
	lastLook = camera.LookVector
	swayX = Util.lerp(swayX, math.clamp(look.X * 2.2, -0.25, 0.25), Util.damp(12, dt))
	swayY = Util.lerp(swayY, math.clamp(look.Y * 2.2, -0.2, 0.2), Util.damp(12, dt))
	bobAmount = Util.lerp(bobAmount, math.clamp(moveSpeed / 18, 0, 1), Util.damp(8, dt))
	bob += dt * 11
	local bx = math.sin(bob) * 0.05 * bobAmount
	local by = -math.abs(math.cos(bob)) * 0.06 * bobAmount
	local steady = 1 - focus * 0.7

	-- hip: held low on the right. focus: raised in front, ready to shoot.
	local hip = CFrame.new(0.5, -0.78, -1.7)
	local aim = CFrame.new(0.3, -0.88, -1.75) * CFrame.Angles(0.15, 0, 0)
	local cf = hip:Lerp(aim, Util.smooth(focus))
	cf *= CFrame.new((bx + math.sin(t * 1.1) * 0.012 + swayX) * steady, (by + math.sin(t * 2.2) * 0.014 + swayY) * steady, 0)
		* CFrame.Angles(swayY * 0.6 * steady, swayX * 0.8 * steady, (-swayX * 1.2 + bx) * steady)
	if timers.land < 0.45 then
		cf *= CFrame.new(0, keys(timers.land, { { 0, 0 }, { 0.1, -0.16 }, { 0.28, 0.03 }, { 0.45, 0 } }), 0)
	end

	local pose: Rig.Pose = {}
	local throwU = timers.throw / ball.throwTime
	local grabU = timers.grab / ball.reloadTime
	local idle = throwU > 1 and grabU > 1 and timers.inspect > 2.4 and timers.equip > 0.9 and focus < 0.2
	spin += dt * (if idle then 2 else 0.6)
	BallModel.pose(pose, t, spin)
	-- offsets in studs from the camera's point of view
	local function move(bone: string, rx: number, ry: number, rz: number, px: number, py: number, pz: number)
		local ch = pose[bone] or { 0, 0, 0, 0, 0, 0 }
		ch[1] += rx
		ch[2] += ry
		ch[3] += rz
		ch[4] += px
		ch[5] += py
		ch[6] += pz
		pose[bone] = ch
	end
	local function moveBall(px: number, py: number, pz: number)
		for _, bone in { "Ball", "Orbit", "Orbit2" } do
			move(bone, 0, 0, 0, px, py, pz)
		end
	end

	-- idle: dribble it! The ball drops out of view and comes back to the right hand.
	dribbleW = Util.lerp(dribbleW, if idle and moveSpeed < 30 then 1 else 0, Util.damp(if idle then 5 else 16, dt))
	if dribbleW > 0.01 then
		local before = dribbleT % 1
		dribbleT += dt * (1.45 + bobAmount * 0.5)
		local u = dribbleT % 1
		if before < 0.5 and u >= 0.5 then
			Sound.play("dribble", 1, 0.5 * dribbleW)
		end
		local drop = 4 * u * (1 - u) -- 0 in hand, 1 on the floor
		moveBall(0, -drop * 2.3 * dribbleW, 0)
		local push = math.min(drop, 0.3) * dribbleW
		move("HandR", -push * 0.9, 0, dribbleW * 0.95, -0.12 * dribbleW, (0.42 - push * 1.1) * dribbleW, 0)
		move("HandL", 0, 0, 0, -0.35 * dribbleW, -0.7 * dribbleW, 0.2 * dribbleW)
	end

	-- equip: toss it up and catch it
	if timers.equip < 0.9 then
		local up = keys(timers.equip, { { 0, -1.4 }, { 0.3, 0 }, { 0.55, 0.42 }, { 0.8, 0 }, { 0.86, -0.06 }, { 0.9, 0 } })
		local hands = keys(timers.equip, { { 0, -1.4 }, { 0.28, 0.06 }, { 0.4, 0 }, { 0.8, 0 }, { 0.86, -0.06 }, { 0.9, 0 } })
		moveBall(0, up, 0)
		move("HandR", 0, 0, 0, 0, hands, 0)
		move("HandL", 0, 0, 0, 0, hands, 0)
	end

	-- throw: wind back, push, flick the wrist, then bring up another ball
	local show = true
	if throwU < 1 and grabU > 1 then
		local push = keys(throwU, { { 0, 0 }, { 0.12, 1 }, { 0.3, 0.9 }, { 0.5, 0 } })
		local dip = keys(throwU, { { 0.28, 0 }, { 0.5, 1 }, { 0.58, 1 }, { 0.85, 0 } })
		move("HandR", push * 1.0 - dip * 0.3, 0, 0, -0.16 * push, push * 0.5 - dip * 1.1, -push * 0.75)
		move("HandL", push * 0.35, 0, push * 0.3, -0.2 * push, push * 0.12 - dip * 1.1, -push * 0.2)
		show = throwU > 0.55 and ammo > 0
		moveBall(0, -dip * 1.1, 0)
	end
	-- out of balls: both hands dive into the bag and come back with a spinning one
	if grabU < 1 then
		local down = keys(grabU, { { 0, 0 }, { 0.2, 1 }, { 0.5, 1 }, { 0.68, 0 } })
		local rummage = if grabU > 0.2 and grabU < 0.5 then math.sin(grabU * 90) * 0.06 else 0
		local toss = keys(grabU, { { 0.66, 0 }, { 0.8, 0.34 }, { 0.94, 0 } })
		move("HandR", -down * 0.5, 0, 0, rummage, -down * 1.1, 0)
		move("HandL", -down * 0.5, 0, 0, -rummage, -down * 1.1, 0)
		moveBall(0, -down * 1.2 + toss, 0)
		move("Ball", -toss * 14, 0, 0, 0, 0, 0)
		show = grabU > 0.35
	elseif ammo <= 0 and throwU >= 1 then
		show = false
	end
	-- show off: spin it on one finger
	local n = timers.inspect
	if n < 2.4 then
		local up = keys(n, { { 0, 0 }, { 0.35, 1 }, { 2, 1 }, { 2.35, 0 } })
		moveBall(0.02 * up, 0.46 * up + math.sin(n * 9) * 0.015 * up, 0)
		move("Ball", 0, n * 16 * math.min(up * 2, 1), 0, 0, 0, 0)
		move("HandR", 0.9 * up, 0, 0.5 * up, -0.34 * up, -0.02 * up, -0.05 * up)
		move("HandL", 0, 0, 0, -0.4 * up, -0.6 * up, 0)
	end
	if show ~= ballShown then
		ballShown = show
		setVisible()
	end

	local root = camera * cf
	ballWorld = root.Position
	Rig.solve(r, root, pose, Vector3.one, cframes)
	workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
end

return Viewmodel
