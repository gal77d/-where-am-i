--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Remotes = (ReplicatedStorage :: any).Remotes
local Config = require(Shared.Config)
local Animals = require(Shared.Animals)
local Motion = require(Shared.Motion)
local Rig = require(Shared.Rig)
local GunModel = require(Shared.GunModel)
local MapBuilder = require(script.Parent.MapBuilder)
local AnimalService = require(script.Parent.AnimalService)
local PlayerData = require(script.Parent.PlayerData)

type Gun = { ammo: number, lastShot: number, reloadDone: number?, combo: number, lastBonk: number }
local guns: { [Player]: Gun } = {}
local rng = Random.new()

-- ------------------------------------------------------------------ player state
local function publish(player: Player)
	local data = PlayerData.get(player)
	if not data then
		return
	end
	local owned = {}
	for id in data.owned do
		table.insert(owned, id)
	end
	player:SetAttribute("Coins", data.coins)
	player:SetAttribute("Rifle", data.rifle)
	player:SetAttribute("Owned", table.concat(owned, ","))
	local q = data.quest
	if q then
		player:SetAttribute("QuestSpecies", q.species)
		player:SetAttribute("QuestGoal", q.goal)
		player:SetAttribute("QuestReward", q.reward)
		player:SetAttribute("QuestProgress", q.progress)
	end
	local stats = player:FindFirstChild("leaderstats")
	if stats then
		(stats:FindFirstChild("Coins") :: IntValue).Value = data.coins;
		(stats:FindFirstChild("Bonks") :: IntValue).Value = data.bonks
	end
end

local function newQuest(data: PlayerData.Data)
	local pool = {}
	for id, def in Animals.Species do
		if def.weight >= 5 then
			table.insert(pool, id)
		end
	end
	local species = pool[rng:NextInteger(1, #pool)]
	local def = Animals.Species[species]
	local goal = if def.weight >= 13 then rng:NextInteger(3, 5) else rng:NextInteger(1, 3)
	data.quest = { species = species, goal = goal, progress = 0,
		reward = Config.QuestRewardBase + goal * def.coins * 2 }
end

local function refill(player: Player)
	local data = PlayerData.get(player)
	local gun = guns[player]
	if data and gun then
		gun.ammo = Config.RifleById[data.rifle].mag
		gun.reloadDone = nil
	end
end

local function giveTool(player: Player)
	local data = PlayerData.get(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not data or not character or not humanoid then
		return
	end
	local old = character:FindFirstChild("Sniper")
	if old then
		old:Destroy()
	end
	-- What everyone else sees in your hands.
	local tool = Instance.new("Tool")
	tool.Name = "Sniper"
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.Grip = CFrame.new(0, -0.1, 0.1)
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.2, 0.2, 0.2)
	handle.Transparency = 1
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = tool
	local rig = GunModel.build(Config.RifleById[data.rifle])
	local cframes: { CFrame } = {}
	Rig.solve(rig, handle.CFrame, {}, Vector3.one, cframes)
	for i, block in rig.blocks do
		local p = Rig.makePart(block)
		p.Anchored = false
		p.Massless = true
		p.CFrame = cframes[i]
		local weld = Instance.new("Weld")
		weld.Part0 = handle
		weld.Part1 = p
		weld.C0 = handle.CFrame:ToObjectSpace(cframes[i])
		weld.Parent = p
		p.Parent = tool
	end
	tool.Parent = character
end

local function onCharacter(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	character:WaitForChild("HumanoidRootPart")
	refill(player)
	giveTool(player)
	humanoid.Died:Once(function()
		task.wait(2)
		if player.Parent then
			player:LoadCharacterAsync()
		end
	end)
end

local function onJoin(player: Player)
	if guns[player] then
		return
	end
	guns[player] = { ammo = 0, lastShot = 0, reloadDone = nil, combo = 0, lastBonk = 0 }
	local data = PlayerData.load(player)
	if not player.Parent then
		PlayerData.release(player)
		guns[player] = nil
		return
	end
	if not Config.RifleById[data.rifle] then
		data.rifle = "Popper"
	end
	if not data.quest or not Animals.Species[data.quest.species] then
		newQuest(data)
	end
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	for _, name in { "Coins", "Bonks" } do
		local v = Instance.new("IntValue")
		v.Name = name
		v.Parent = stats
	end
	stats.Parent = player
	publish(player)
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	player:LoadCharacterAsync()
end

-- ------------------------------------------------------------------ shooting
local function finite(v: any): boolean
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z and v.Magnitude < 1e5
end

local function reward(player: Player, a: AnimalService.Animal, head: boolean, dist: number, share: number)
	local data, gun = PlayerData.get(player), guns[player]
	if not data or not gun then
		return
	end
	local now = os.clock()
	gun.combo = if now - gun.lastBonk <= Config.ComboWindow then gun.combo + 1 else 1
	gun.lastBonk = now
	local coins = a.def.coins * share
	if a.golden then
		coins *= Config.GoldenMultiplier
	end
	if head then
		coins *= Config.HeadshotBonus
	end
	if dist > Config.LongShotStuds then
		coins *= Config.LongShotBonus
	end
	coins *= 1 + math.min(gun.combo - 1, Config.ComboMax) * Config.ComboStep
	coins = math.max(1, math.floor(coins + 0.5))
	data.coins += coins
	data.bonks += 1

	local q = data.quest
	if q and q.species == a.species then
		q.progress += 1
		if q.progress >= q.goal then
			data.coins += q.reward
			data.questsDone += 1
			Remotes.Announce:FireClient(player, "quest", "QUEST DONE!  +" .. q.reward, Color3.fromRGB(120, 255, 140))
			newQuest(data)
		end
	end
	Remotes.ShotResult:FireClient(player, {
		id = a.id, killed = true, head = head, coins = coins, golden = a.golden, combo = gun.combo,
		dist = math.floor(dist), name = a.def.name, rarity = a.def.rarity,
	})
	publish(player)
	if a.golden or a.def.rarity == "Mythic" then
		Remotes.Announce:FireAllClients("rare",
			player.DisplayName .. " bonked a " .. (if a.golden then "GOLDEN " else "") .. a.def.name .. "!",
			if a.golden then Color3.fromRGB(255, 215, 70) else Config.RarityColors[a.def.rarity])
	end
end

Remotes.Shoot.OnServerEvent:Connect(function(player: Player, origin: any, direction: any, targetId: any, headClaim: any)
	local data, gun = PlayerData.get(player), guns[player]
	if not data or not gun or not finite(origin) or not finite(direction) or direction.Magnitude < 0.5 then
		return
	end
	local character = player.Character
	local headPart = character and character:FindFirstChild("Head") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not headPart or not humanoid or humanoid.Health <= 0 or (headPart.Position - origin).Magnitude > 14 then
		return
	end
	local rifle = Config.RifleById[data.rifle]
	local clock = os.clock()
	if gun.reloadDone then
		if clock < gun.reloadDone then
			return
		end
		refill(player)
	end
	if gun.ammo <= 0 or clock - gun.lastShot < rifle.fireTime * 0.75 then
		return
	end
	gun.ammo -= 1
	gun.lastShot = clock

	local dir = direction.Unit
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { (workspace :: any).Map.Solid }
	local wall = workspace:Raycast(origin, dir * 1200, params)
	local wallDist = if wall then wall.Distance else 1200
	local endPoint = origin + dir * math.min(wallDist, 600)

	local a = if type(targetId) == "string" then AnimalService.animals[targetId] else nil
	if a and not a.dead then
		-- Does the claimed hit make sense? Give a little slack for lag on moving animals.
		local rig = Animals.rig(a.species)
		local base = Motion.position(a.inst, AnimalService.now())
		local center = base + Vector3.new(0, rig.height / 2, 0)
		local along = (center - origin):Dot(dir)
		local off = (center - (origin + dir * along)).Magnitude
		local moving = a.state == "Move" or a.state == "Run"
		local slack = if moving then a.def.run * 0.3 else 1.5
		local radius = Animals.radius(a.species)
		if along > 0 and off < radius + slack and along < wallDist + radius + 4 then
			-- The client saw which block it hit; we only accept "head" if the shot passed at head height.
			local hitY = origin.Y + dir.Y * along
			local head = headClaim == true
				and math.abs(hitY - (base.Y + rig.headPos.Y)) < rig.headRadius * 2 + a.def.scale * 2.2
			endPoint = center
			local killed = AnimalService.hurt(a, player, rifle.damage * (if head then Config.HeadshotDamage else 1), dir)
			local dist = (center - origin).Magnitude
			if not killed then
				Remotes.ShotResult:FireClient(player, { id = a.id, killed = false, head = head, dist = math.floor(dist) })
			elseif a.def.rarity == "Boss" then
				for helper, dealt in a.damage do
					if helper.Parent then
						reward(helper, a, helper == player and head, 0, math.max(0.25, dealt / a.def.hp))
					end
				end
				Remotes.Announce:FireAllClients("boss", "MEGA CHICKEN GOT BONKED!", Color3.fromRGB(255, 215, 70))
			else
				reward(player, a, head, dist, 1)
			end
		end
	end
	AnimalService.scareNear(endPoint, Config.ScareRadius)
	for _, other in Players:GetPlayers() do
		if other ~= player then
			Remotes.ShotFX:FireClient(other, player, endPoint, rifle.id)
		end
	end
end)

Remotes.Reload.OnServerEvent:Connect(function(player: Player)
	local data, gun = PlayerData.get(player), guns[player]
	if data and gun and not gun.reloadDone then
		gun.reloadDone = os.clock() + Config.RifleById[data.rifle].reloadTime - 0.35
	end
end)

Remotes.Shop.OnServerEvent:Connect(function(player: Player, rifleId: any)
	local data = PlayerData.get(player)
	local rifle = if type(rifleId) == "string" then Config.RifleById[rifleId] else nil
	if not data or not rifle or data.rifle == rifleId then
		return
	end
	if not data.owned[rifleId] then
		if data.coins < rifle.price then
			return
		end
		data.coins -= rifle.price
		data.owned[rifleId] = true
		Remotes.Announce:FireClient(player, "quest", "NEW RIFLE:  " .. rifle.name, rifle.tracer)
	end
	data.rifle = rifleId
	refill(player)
	publish(player)
	giveTool(player)
end)

-- ------------------------------------------------------------------ go!
local obstacles = MapBuilder.build()
AnimalService.start(obstacles)
PlayerData.start()

Players.PlayerAdded:Connect(onJoin)
Players.PlayerRemoving:Connect(function(player)
	PlayerData.release(player)
	guns[player] = nil
end)
for _, player in Players:GetPlayers() do
	task.spawn(onJoin, player)
end

task.spawn(function()
	while true do
		task.wait(Config.BossEvery)
		if #Players:GetPlayers() > 0 and not AnimalService.boss() then
			Remotes.Announce:FireAllClients("boss", "!! MEGA CHICKEN IS COMING !!", Color3.fromRGB(255, 90, 80))
			task.wait(3)
			AnimalService.spawn("MegaChicken")
		end
	end
end)
