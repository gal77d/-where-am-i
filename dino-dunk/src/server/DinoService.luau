--!strict
-- Spawns dinos and decides what they do. Dinos have no parts on the server: each one is a
-- Configuration in workspace.Dinos with attributes, and every client draws and animates it.
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Dinos = require(Shared.Dinos)
local Motion = require(Shared.Motion)
local MapBuilder = require(script.Parent.MapBuilder)

local DinoService = {}

export type Dino = {
	id: string, inst: Configuration, species: string, def: Dinos.Species, mutation: string,
	hp: number, nextAt: number, state: string, dead: boolean, leaveAt: number?,
	damage: { [Player]: number },
}

DinoService.dinos = {} :: { [string]: Dino }
local obstacles: { MapBuilder.Obstacle } = {}
local folder = workspace:WaitForChild("Dinos")
local rng = Random.new()
local FLAT = Vector3.new(1, 0, 1)

function DinoService.now(): number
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

-- True if walking from a to b would push this dino through another one.
local function crowded(me: Dino?, species: string, a: Vector3, b: Vector3): boolean
	local size = Dinos.radius(species)
	local ab = (b - a) * FLAT
	local len2 = math.max(ab:Dot(ab), 0.001)
	for _, other in DinoService.dinos do
		if other ~= me and not other.def.fly and other.def.rarity ~= "Boss" then
			local room = (size + Dinos.radius(other.species)) * 0.62
			for _, p in { Motion.position(other.inst, DinoService.now()), other.inst:GetAttribute("To") :: Vector3 } do
				local ao = (p - a) * FLAT
				local t = math.clamp(ao:Dot(ab) / len2, 0, 1)
				-- if they already stand close, walking apart is fine
				if (len2 <= 0.001 or t > 0.15) and (ao - ab * t).Magnitude < room then
					return true
				end
			end
		end
	end
	return false
end

local function flightHeight(ground: number): number
	return ground + rng:NextNumber(14, 26)
end

local function randomSpot(species: string, def: Dinos.Species): Vector3
	local near, far, ground = Config.zone(def.zone)
	local wide = Config.LaneHalf - 7
	for try = 1, 40 do
		local p = Vector3.new(rng:NextNumber(-wide, wide), if def.fly then flightHeight(ground) else ground, rng:NextNumber(far + 8, near - 8))
		if def.fly or (clearPath(p, p, 4) and (try > 30 or not crowded(nil, species, p, p))) then
			return p
		end
	end
	return Vector3.new(0, ground, (near + far) / 2)
end

local function setState(a: Dino, state: string, duration: number)
	a.state = state
	a.nextAt = DinoService.now() + duration
	a.inst:SetAttribute("StateAt", DinoService.now())
	a.inst:SetAttribute("State", state)
end

local function moveTo(a: Dino, target: Vector3, speed: number, state: string)
	local now = DinoService.now()
	local from = Motion.position(a.inst, now)
	local duration = math.max((target - from).Magnitude / speed, 0.1)
	Motion.set(a.inst, from, target, now, duration)
	setState(a, state, duration)
end

local function halt(a: Dino)
	local now = DinoService.now()
	local pos = Motion.position(a.inst, now)
	Motion.set(a.inst, pos, pos, now, 0)
end

local function wander(a: Dino, run: boolean, awayFrom: Vector3?)
	local def = a.def
	local near, far, ground = Config.zone(def.zone)
	local wide = Config.LaneHalf - 7
	local pos = Motion.position(a.inst, DinoService.now())
	local pad = if def.fly then 0 else math.clamp(Dinos.rig(a.species).high.X, 2.5, 6)
	for try = 1, 24 do
		local angle = rng:NextNumber(0, math.pi * 2)
		if awayFrom then
			local d = pos - awayFrom
			angle = math.atan2(d.Z, d.X) + rng:NextNumber(-1.1, 1.1)
		end
		local dist = if run then rng:NextNumber(35, 70) elseif def.fly then rng:NextNumber(40, 90) else rng:NextNumber(14, 45)
		local y = if def.fly then flightHeight(ground) else ground
		local target = Vector3.new(
			math.clamp(pos.X + math.cos(angle) * dist, -wide, wide), y,
			math.clamp(pos.Z + math.sin(angle) * dist, far + 8, near - 8))
		if (target - pos).Magnitude > 8 and (def.fly or def.rarity == "Boss" or (clearPath(pos, target, if try > 16 then 2 else pad) and (run or try > 20 or not crowded(a, a.species, pos, target)))) then
			moveTo(a, target, if run then def.run else def.walk, if run then "Run" else "Move")
			return
		end
		awayFrom = nil
	end
	halt(a)
	setState(a, "Look", 1.5)
end

local function think(a: Dino)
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

-- Rolls a rare version. Everyone's luck is multiplied during lucky time.
local function rollMutation(): string
	local luck = if (workspace:GetAttribute("LuckUntil") :: number? or 0) > DinoService.now() then Config.LuckPower else 1
	for _, m in Config.Mutations do
		if rng:NextNumber() < m.chance * luck then
			return m.id
		end
	end
	return ""
end

function DinoService.spawn(species: string, forced: string?): Dino
	local def = Dinos.Species[species]
	local boss = def.rarity == "Boss"
	local pos = randomSpot(species, def)
	local mutation = forced or if boss then "" else rollMutation()
	local id = HttpService:GenerateGUID(false)
	local inst = Instance.new("Configuration")
	inst.Name = id
	local now = DinoService.now()
	inst:SetAttribute("Species", species)
	inst:SetAttribute("Mutation", mutation)
	inst:SetAttribute("HP", def.hp)
	inst:SetAttribute("MaxHP", def.hp)
	inst:SetAttribute("SpawnAt", now)
	inst:SetAttribute("Yaw", rng:NextNumber(0, math.pi * 2))
	Motion.set(inst, pos, pos, now, 0)
	local a: Dino = {
		id = id, inst = inst, species = species, def = def, mutation = mutation, hp = def.hp,
		nextAt = now, state = "Idle", dead = false, damage = {},
		leaveAt = if boss then now + Config.BossStay else nil,
	}
	setState(a, if boss then "Roar" else "Idle", if boss then 2.5 else rng:NextNumber(1, 3))
	inst.Parent = folder
	DinoService.dinos[id] = a
	return a
end

local function randomSpecies(zone: number): string
	local total = 0
	for _, def in Dinos.Species do
		if def.zone == zone then
			total += def.weight
		end
	end
	local roll = rng:NextNumber(0, total)
	local last = "Compy"
	for id, def in Dinos.Species do
		if def.zone == zone and def.weight > 0 then
			last = id
			roll -= def.weight
			if roll <= 0 then
				break
			end
		end
	end
	return last
end

function DinoService.scare(a: Dino, from: Vector3)
	if a.dead or a.def.rarity == "Boss" or a.state == "Scared" or a.state == "Run" then
		return
	end
	halt(a)
	a.inst:SetAttribute("ScaredBy", from)
	setState(a, "Scared", 0.55)
end

function DinoService.scareNear(pos: Vector3, radius: number)
	for _, a in DinoService.dinos do
		if (Motion.position(a.inst, DinoService.now()) - pos).Magnitude < radius then
			DinoService.scare(a, pos)
		end
	end
end

local function remove(a: Dino, delayTime: number)
	a.dead = true
	DinoService.dinos[a.id] = nil
	task.delay(delayTime, function()
		a.inst:Destroy()
	end)
end

-- Returns true if this hit knocked it out.
function DinoService.hurt(a: Dino, player: Player, damage: number, direction: Vector3): boolean
	a.damage[player] = (a.damage[player] or 0) + math.min(damage, a.hp)
	a.hp -= damage
	a.inst:SetAttribute("HP", math.max(a.hp, 0))
	if a.hp > 0 then
		DinoService.scare(a, Motion.position(a.inst, DinoService.now()) - direction * 20)
		return false
	end
	halt(a)
	a.inst:SetAttribute("Killer", player.UserId)
	setState(a, "Dead", 99)
	remove(a, 5)
	return true
end

function DinoService.boss(): Dino?
	for _, a in DinoService.dinos do
		if a.def.rarity == "Boss" then
			return a
		end
	end
	return nil
end

function DinoService.start(mapObstacles: { MapBuilder.Obstacle })
	obstacles = mapObstacles
	for zone in Config.Zones do
		for _ = 1, Config.PerZone do
			DinoService.spawn(randomSpecies(zone))
		end
	end
	task.spawn(function()
		while true do
			task.wait(0.15)
			local now = DinoService.now()
			local count = table.create(#Config.Zones, 0)
			for _, a in DinoService.dinos do
				if a.leaveAt and now > a.leaveAt then
					a.inst:SetAttribute("State", "Leave")
					remove(a, 1.5)
					continue
				end
				if a.def.rarity ~= "Boss" then
					count[a.def.zone] += 1
				end
				if now >= a.nextAt then
					think(a)
				end
			end
			-- refill gradually so new dinos keep popping in
			for zone, alive in count do
				if alive < Config.PerZone and rng:NextNumber() < 0.09 then
					DinoService.spawn(randomSpecies(zone))
				end
			end
		end
	end)
end

return DinoService
