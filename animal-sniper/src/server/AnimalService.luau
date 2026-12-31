--!strict
-- Spawns animals and decides what they do. Animals have no parts on the server: each one is a
-- Configuration in workspace.Animals with attributes, and every client draws and animates it.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Animals = require(Shared.Animals)
local Motion = require(Shared.Motion)
local MapBuilder = require(script.Parent.MapBuilder)

local AnimalService = {}

export type Animal = {
	id: string, inst: Configuration, species: string, def: Animals.Species, golden: boolean,
	hp: number, nextAt: number, state: string, dead: boolean, leaveAt: number?,
	damage: { [Player]: number },
}

AnimalService.animals = {} :: { [string]: Animal }
local obstacles: { MapBuilder.Obstacle } = {}
local folder = workspace:WaitForChild("Animals")
local rng = Random.new()
local FLAT = Vector3.new(1, 0, 1)

function AnimalService.now(): number
	return workspace:GetServerTimeNow()
end

local function clearPath(a: Vector3, b: Vector3, pad: number): boolean
	local ab = (b - a) * FLAT
	local len2 = math.max(ab:Dot(ab), 0.001)
	for _, o in obstacles do
		local ao = (o.pos - a) * FLAT
		local t = math.clamp(ao:Dot(ab) / len2, 0, 1)
		if (ao - ab * t).Magnitude < o.radius + pad then
			return false
		end
	end
	return true
end

local function randomSpot(def: Animals.Species): Vector3
	local f = Config.Field
	local y = if def.fly then rng:NextNumber(24, 52) else 0
	for _ = 1, 30 do
		local p = Vector3.new(rng:NextNumber(f.minX, f.maxX), y, rng:NextNumber(f.minZ, f.maxZ))
		if def.fly or clearPath(p, p, 4) then
			return p
		end
	end
	return Vector3.new(0, y, 0)
end

local function setState(a: Animal, state: string, duration: number)
	a.state = state
	a.nextAt = AnimalService.now() + duration
	a.inst:SetAttribute("StateAt", AnimalService.now())
	a.inst:SetAttribute("State", state)
end

local function moveTo(a: Animal, target: Vector3, speed: number, state: string)
	local now = AnimalService.now()
	local from = Motion.position(a.inst, now)
	local duration = math.max((target - from).Magnitude / speed, 0.1)
	Motion.set(a.inst, from, target, now, duration)
	setState(a, state, duration)
end

local function halt(a: Animal)
	local now = AnimalService.now()
	local pos = Motion.position(a.inst, now)
	Motion.set(a.inst, pos, pos, now, 0)
end

local function wander(a: Animal, run: boolean, awayFrom: Vector3?)
	local def = a.def
	local f = Config.Field
	local pos = Motion.position(a.inst, AnimalService.now())
	for _ = 1, 14 do
		local angle = rng:NextNumber(0, math.pi * 2)
		if awayFrom then
			local d = pos - awayFrom
			angle = math.atan2(d.Z, d.X) + rng:NextNumber(-1.1, 1.1)
		end
		local dist = if run then rng:NextNumber(55, 100) elseif def.fly then rng:NextNumber(60, 160) else rng:NextNumber(14, 50)
		local y = if def.fly then rng:NextNumber(24, 52) else 0
		local target = Vector3.new(
			math.clamp(pos.X + math.cos(angle) * dist, f.minX, f.maxX), y,
			math.clamp(pos.Z + math.sin(angle) * dist, f.minZ, f.maxZ))
		if (target - pos).Magnitude > 8 and (def.fly or def.rarity == "Boss" or clearPath(pos, target, 2.5)) then
			moveTo(a, target, if run then def.run else def.walk, if run then "Run" else "Move")
			return
		end
		awayFrom = nil
	end
	halt(a)
	setState(a, "Look", 1.5)
end

local function think(a: Animal)
	if a.def.rarity == "Boss" then
		if a.state == "Move" then
			halt(a)
			setState(a, "Roar", 2.5)
		else
			wander(a, false)
		end
		return
	end
	if a.state == "Scared" then
		wander(a, true, a.inst:GetAttribute("ScaredBy") :: Vector3?)
		return
	end
	if a.def.fly then
		wander(a, false)
		return
	end
	local roll = rng:NextNumber()
	if a.state ~= "Move" and roll < 0.7 then
		wander(a, false)
		return
	end
	halt(a)
	if roll < 0.4 then
		setState(a, "Graze", rng:NextNumber(4, 8))
	elseif roll < 0.62 then
		setState(a, "Look", 3.2)
	elseif roll < 0.76 then
		setState(a, "Sleep", rng:NextNumber(7, 13))
	elseif roll < 0.88 then
		setState(a, "Dance", rng:NextNumber(4, 7))
	else
		setState(a, "Idle", rng:NextNumber(2, 5))
	end
end

function AnimalService.spawn(species: string): Animal
	local def = Animals.Species[species]
	local boss = def.rarity == "Boss"
	local pos = if boss then Vector3.new(0, 0, -120) else randomSpot(def)
	local golden = not boss and rng:NextNumber() < Config.GoldenChance
	local id = HttpService:GenerateGUID(false)
	local inst = Instance.new("Configuration")
	inst.Name = id
	local now = AnimalService.now()
	inst:SetAttribute("Species", species)
	inst:SetAttribute("Golden", golden)
	inst:SetAttribute("HP", def.hp)
	inst:SetAttribute("MaxHP", def.hp)
	inst:SetAttribute("SpawnAt", now)
	inst:SetAttribute("Yaw", rng:NextNumber(0, math.pi * 2))
	Motion.set(inst, pos, pos, now, 0)
	local a: Animal = {
		id = id, inst = inst, species = species, def = def, golden = golden, hp = def.hp,
		nextAt = now, state = "Idle", dead = false, damage = {},
		leaveAt = if boss then now + Config.BossStay else nil,
	}
	setState(a, if boss then "Roar" else "Idle", if boss then 2.5 else rng:NextNumber(1, 3))
	inst.Parent = folder
	AnimalService.animals[id] = a
	return a
end

local function randomSpecies(): string
	local total = 0
	for _, def in Animals.Species do
		total += def.weight
	end
	local roll = rng:NextNumber(0, total)
	for id, def in Animals.Species do
		roll -= def.weight
		if roll <= 0 and def.weight > 0 then
			return id
		end
	end
	return "Bunny"
end

function AnimalService.scare(a: Animal, from: Vector3)
	if a.dead or a.def.rarity == "Boss" or a.state == "Scared" or a.state == "Run" then
		return
	end
	halt(a)
	a.inst:SetAttribute("ScaredBy", from)
	setState(a, "Scared", 0.55)
end

function AnimalService.scareNear(pos: Vector3, radius: number)
	for _, a in AnimalService.animals do
		if (Motion.position(a.inst, AnimalService.now()) - pos).Magnitude < radius then
			AnimalService.scare(a, pos)
		end
	end
end

local function remove(a: Animal, delayTime: number)
	a.dead = true
	AnimalService.animals[a.id] = nil
	task.delay(delayTime, function()
		a.inst:Destroy()
	end)
end

-- Returns true if this hit bonked it.
function AnimalService.hurt(a: Animal, player: Player, damage: number, direction: Vector3): boolean
	a.damage[player] = (a.damage[player] or 0) + math.min(damage, a.hp)
	a.hp -= damage
	a.inst:SetAttribute("HP", math.max(a.hp, 0))
	if a.hp > 0 then
		AnimalService.scare(a, Motion.position(a.inst, AnimalService.now()) - direction * 20)
		return false
	end
	halt(a)
	a.inst:SetAttribute("Killer", player.UserId)
	setState(a, "Dead", 99)
	remove(a, 5)
	return true
end

function AnimalService.boss(): Animal?
	for _, a in AnimalService.animals do
		if a.def.rarity == "Boss" then
			return a
		end
	end
	return nil
end

function AnimalService.start(mapObstacles: { MapBuilder.Obstacle })
	obstacles = mapObstacles
	for _ = 1, Config.AnimalCount do
		AnimalService.spawn(randomSpecies())
	end
	task.spawn(function()
		while true do
			task.wait(0.15)
			local now = AnimalService.now()
			local count = 0
			for _, a in AnimalService.animals do
				if a.leaveAt and now > a.leaveAt then
					a.inst:SetAttribute("State", "Leave")
					remove(a, 1.5)
					continue
				end
				if a.def.rarity ~= "Boss" then
					count += 1
				end
				if now >= a.nextAt then
					think(a)
				end
			end
			for _, player in Players:GetPlayers() do
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if root then
					AnimalService.scareNear(root.Position, Config.PlayerScareRadius)
				end
			end
			-- refill gradually so new animals keep popping in
			if count < Config.AnimalCount and rng:NextNumber() < 0.2 then
				AnimalService.spawn(randomSpecies())
			end
		end
	end)
end

return AnimalService
