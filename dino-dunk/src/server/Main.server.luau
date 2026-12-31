--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Remotes = (ReplicatedStorage :: any).Remotes
local Config = require(Shared.Config)
local Dinos = require(Shared.Dinos)
local Motion = require(Shared.Motion)
local Rig = require(Shared.Rig)
local BallModel = require(Shared.BallModel)
local MapBuilder = require(script.Parent.MapBuilder)
local DinoService = require(script.Parent.DinoService)
local PlayerData = require(script.Parent.PlayerData)

type Hand = { ammo: number, lastThrow: number, reloadDone: number?, combo: number, lastDunk: number }
local hands: { [Player]: Hand } = {}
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
	player:SetAttribute("Ball", data.ball)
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
		(stats:FindFirstChild("Dunks") :: IntValue).Value = data.dunks
	end
end

local function newQuest(data: PlayerData.Data)
	local pool = {}
	for id, def in Dinos.Species do
		if def.weight >= 5 then
			table.insert(pool, id)
		end
	end
	local species = pool[rng:NextInteger(1, #pool)]
	local def = Dinos.Species[species]
	local goal = if def.weight >= 13 then rng:NextInteger(3, 5) else rng:NextInteger(1, 3)
	data.quest = { species = species, goal = goal, progress = 0,
		reward = Config.QuestRewardBase + goal * def.coins * 2 }
end

local function refill(player: Player)
	local data = PlayerData.get(player)
	local hand = hands[player]
	if data and hand then
		hand.ammo = Config.BallById[data.ball].mag
		hand.reloadDone = nil
	end
end

local function giveTool(player: Player)
	local data = PlayerData.get(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not data or not character or not humanoid then
		return
	end
	local old = character:FindFirstChild("DinoDunk")
	if old then
		old:Destroy()
	end
	-- What everyone else sees in your hand.
	local tool = Instance.new("Tool")
	tool.Name = "DinoDunk"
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
	local rig = Rig.scaled(BallModel.build(Config.BallById[data.ball]), 0.9)
	local cframes: { CFrame } = {}
	Rig.solve(rig, handle.CFrame * CFrame.new(0, 0, -0.9), {}, Vector3.one, cframes)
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
	if hands[player] then
		return
	end
	hands[player] = { ammo = 0, lastThrow = 0, reloadDone = nil, combo = 0, lastDunk = 0 }
	local data = PlayerData.load(player)
	if not player.Parent then
		PlayerData.release(player)
		hands[player] = nil
		return
	end
	if not Config.BallById[data.ball] then
		data.ball = "Street"
	end
	if not data.quest or not Dinos.Species[data.quest.species] then
		newQuest(data)
	end
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	for _, name in { "Coins", "Dunks" } do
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

-- ------------------------------------------------------------------ throwing
local function finite(v: any): boolean
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z and v.Magnitude < 1e5
end

local function reward(player: Player, a: DinoService.Dino, head: boolean, dist: number, share: number)
	local data, hand = PlayerData.get(player), hands[player]
	if not data or not hand then
		return
	end
	local now = os.clock()
	hand.combo = if now - hand.lastDunk <= Config.ComboWindow then hand.combo + 1 else 1
	hand.lastDunk = now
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
	coins *= 1 + math.min(hand.combo - 1, Config.ComboMax) * Config.ComboStep
	coins = math.max(1, math.floor(coins + 0.5))
	data.coins += coins
	data.dunks += 1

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
		id = a.id, killed = true, head = head, coins = coins, golden = a.golden, combo = hand.combo,
		dist = math.floor(dist), name = a.def.name, rarity = a.def.rarity,
	})
	publish(player)
	if a.golden or a.def.rarity == "Mythic" then
		Remotes.Announce:FireAllClients("rare",
			player.DisplayName .. " dunked on a " .. (if a.golden then "GOLDEN " else "") .. a.def.name .. "!",
			if a.golden then Color3.fromRGB(255, 215, 70) else Config.RarityColors[a.def.rarity])
	end
end

local function land(player: Player, a: DinoService.Dino, ball: Config.Ball, head: boolean, dist: number, dir: Vector3)
	local killed = DinoService.hurt(a, player, ball.damage * (if head then Config.HeadshotDamage else 1), dir)
	if not killed then
		Remotes.ShotResult:FireClient(player, { id = a.id, killed = false, head = head, dist = math.floor(dist) })
	elseif a.def.rarity == "Boss" then
		for helper, dealt in a.damage do
			if helper.Parent then
				reward(helper, a, helper == player and head, 0, math.max(0.25, dealt / a.def.hp))
			end
		end
		Remotes.Announce:FireAllClients("boss", "MEGA REX GOT DUNKED ON!", Color3.fromRGB(255, 215, 70))
	else
		reward(player, a, head, dist, 1)
	end
end

Remotes.Shoot.OnServerEvent:Connect(function(player: Player, origin: any, direction: any, targetId: any, headClaim: any)
	local data, hand = PlayerData.get(player), hands[player]
	if not data or not hand or not finite(origin) or not finite(direction) or direction.Magnitude < 0.5 then
		return
	end
	local character = player.Character
	local headPart = character and character:FindFirstChild("Head") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not headPart or not humanoid or humanoid.Health <= 0 or (headPart.Position - origin).Magnitude > 14 then
		return
	end
	local ball = Config.BallById[data.ball]
	local clock = os.clock()
	if hand.reloadDone then
		if clock < hand.reloadDone then
			return
		end
		refill(player)
	end
	if hand.ammo <= 0 or clock - hand.lastThrow < ball.throwTime * 0.75 then
		return
	end
	hand.ammo -= 1
	hand.lastThrow = clock

	local dir = direction.Unit
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { (workspace :: any).Map.Solid }
	local wall = workspace:Raycast(origin, dir * 1200, params)
	local wallDist = if wall then wall.Distance else 1200
	local endPoint = origin + dir * math.min(wallDist, 600)

	local target: DinoService.Dino? = nil
	local hitHead = false
	local a = if type(targetId) == "string" then DinoService.dinos[targetId] else nil
	if a and not a.dead then
		-- Does the claimed hit make sense? Give a little slack for lag on moving dinos.
		local rig = Dinos.rig(a.species)
		local base = Motion.position(a.inst, DinoService.now())
		local center = base + Vector3.new(0, rig.height / 2, 0)
		local along = (center - origin):Dot(dir)
		local off = (center - (origin + dir * along)).Magnitude
		local moving = a.state == "Move" or a.state == "Run"
		local slack = if moving then a.def.run * 0.3 else 1.5
		local radius = Dinos.radius(a.species)
		if along > 0 and off < radius + slack and along < wallDist + radius + 4 then
			-- The client saw which block it hit; we only accept "head" if the throw passed at head height.
			local hitY = origin.Y + dir.Y * along
			local head = headClaim == true
				and math.abs(hitY - (base.Y + rig.headPos.Y)) < rig.headRadius * 2 + a.def.scale * 2.2
			endPoint = center
			hitHead = head
			target = a
		end
	end
	for _, other in Players:GetPlayers() do
		if other ~= player then
			Remotes.ShotFX:FireClient(other, player, endPoint, ball.id)
		end
	end

	-- The throw was fair. Count it when the ball gets there.
	local dist = (endPoint - origin).Magnitude
	task.delay(math.max(0, Config.flight(dist) - 0.1), function()
		if target and not target.dead and target.inst.Parent and player.Parent then
			land(player, target, ball, hitHead, dist, dir)
		end
		DinoService.scareNear(endPoint, Config.ScareRadius)
	end)
end)

Remotes.Reload.OnServerEvent:Connect(function(player: Player)
	local data, hand = PlayerData.get(player), hands[player]
	if data and hand and not hand.reloadDone then
		hand.reloadDone = os.clock() + Config.BallById[data.ball].reloadTime - 0.35
	end
end)

Remotes.Shop.OnServerEvent:Connect(function(player: Player, ballId: any)
	local data = PlayerData.get(player)
	local ball = if type(ballId) == "string" then Config.BallById[ballId] else nil
	if not data or not ball or data.ball == ballId then
		return
	end
	if not data.owned[ballId] then
		if data.coins < ball.price then
			return
		end
		data.coins -= ball.price
		data.owned[ballId] = true
		Remotes.Announce:FireClient(player, "quest", "NEW BALL:  " .. ball.name, ball.tracer)
	end
	data.ball = ballId
	refill(player)
	publish(player)
	giveTool(player)
end)

-- ------------------------------------------------------------------ go!
local obstacles = MapBuilder.build()
DinoService.start(obstacles)
PlayerData.start()

Players.PlayerAdded:Connect(onJoin)
Players.PlayerRemoving:Connect(function(player)
	PlayerData.release(player)
	hands[player] = nil
end)
for _, player in Players:GetPlayers() do
	task.spawn(onJoin, player)
end

task.spawn(function()
	while true do
		task.wait(Config.BossEvery)
		if #Players:GetPlayers() > 0 and not DinoService.boss() then
			Remotes.Announce:FireAllClients("boss", "!! MEGA REX IS COMING !!", Color3.fromRGB(255, 90, 80))
			task.wait(3)
			DinoService.spawn("MegaRex")
		end
	end
end)
