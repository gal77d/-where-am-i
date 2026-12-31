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
local Plots = require(script.Parent.Plots)
local Util = require(Shared.Util)

type Hand = { ammo: number, lastThrow: number, reloadDone: number?, combo: number, lastDunk: number }
local hands: { [Player]: Hand } = {}
local rng = Random.new()

-- ------------------------------------------------------------------ player state
local function boost(data: PlayerData.Data): number
	return 1 + data.rebirths * Config.RebirthBonus
end

local function perSecond(data: PlayerData.Data): number
	local total = 0
	for _, pet in data.pets do
		total += Plots.income(pet)
	end
	return total * boost(data)
end

local function publishCoins(player: Player, data: PlayerData.Data)
	player:SetAttribute("Coins", math.floor(data.coins))
	local stats = player:FindFirstChild("leaderstats")
	if stats then
		(stats:FindFirstChild("Coins") :: StringValue).Value = Util.short(data.coins);
		(stats:FindFirstChild("Dunks") :: IntValue).Value = data.dunks
	end
end

local function publish(player: Player)
	local data = PlayerData.get(player)
	if not data then
		return
	end
	local owned = {}
	for id in data.owned do
		table.insert(owned, id)
	end
	local pets, index = {}, {}
	for _, pet in data.pets do
		table.insert(pets, pet.species .. ":" .. pet.mutation)
	end
	for id in data.index do
		table.insert(index, id)
	end
	local income = perSecond(data)
	player:SetAttribute("Pets", table.concat(pets, ","))
	player:SetAttribute("Index", table.concat(index, ","))
	player:SetAttribute("Income", income)
	player:SetAttribute("Boost", boost(data))
	player:SetAttribute("Rebirths", data.rebirths)
	player:SetAttribute("ChestAt", data.chestAt)
	Plots.sync(player, data.pets, income)
	player:SetAttribute("Ball", data.ball)
	player:SetAttribute("Owned", table.concat(owned, ","))
	local q = data.quest
	if q then
		player:SetAttribute("QuestSpecies", q.species)
		player:SetAttribute("QuestGoal", q.goal)
		player:SetAttribute("QuestReward", q.reward)
		player:SetAttribute("QuestProgress", q.progress)
	end
	publishCoins(player, data)
end

local function newQuest(data: PlayerData.Data)
	-- pick from zones this player's ball can handle
	local reach = 1
	for i, ball in Config.Balls do
		if ball.id == data.ball then
			reach = math.min(i + 1, #Config.Zones)
		end
	end
	local pool = {}
	for id, def in Dinos.Species do
		if def.zone <= reach and def.zone >= reach - 2 and def.weight >= 3 then
			table.insert(pool, id)
		end
	end
	local species = pool[rng:NextInteger(1, #pool)]
	local goal = rng:NextInteger(2, 4)
	data.quest = { species = species, goal = goal, progress = 0,
		reward = math.floor(40 + goal * Dinos.Species[species].income * Config.QuestSeconds * boost(data)) }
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
	-- drop anything from an older save that no longer exists
	for i = #data.pets, 1, -1 do
		if not Dinos.Species[data.pets[i].species] then
			table.remove(data.pets, i)
		end
	end
	Plots.claim(player)
	if not data.quest or not Dinos.Species[data.quest.species] then
		newQuest(data)
	end
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	for _, name in { "Coins", "Dunks" } do
		local v: any = Instance.new(if name == "Coins" then "StringValue" else "IntValue")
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
	local boss = a.def.rarity == "Boss"
	local pet = { species = a.species, mutation = a.mutation }
	local worth = Plots.income(pet)
	local coins = if boss then math.max(500, perSecond(data) * 90) * share else math.max(worth * Config.DunkSeconds, 3) * boost(data)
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

	-- It joins your pen. When the pen is full, the weakest dino is sold to make room.
	local kept, sold = false, 0
	local isNew = not boss and not data.index[a.species]
	if not boss then
		data.index[a.species] = true
		local weakest, least = 0, math.huge
		for i, p in data.pets do
			local w = Plots.income(p)
			if w < least then
				weakest, least = i, w
			end
		end
		if #data.pets < Config.PenSlots then
			table.insert(data.pets, pet)
			kept = true
		elseif worth > least then
			sold = least
			table.remove(data.pets, weakest)
			table.insert(data.pets, pet)
			kept = true
		else
			sold = worth
		end
		sold = math.floor(sold * Config.SellSeconds * boost(data))
		data.coins += sold
	end

	local q = data.quest
	if q and q.species == a.species then
		q.progress += 1
		if q.progress >= q.goal then
			data.coins += q.reward
			data.questsDone += 1
			Remotes.Announce:FireClient(player, "quest", "QUEST DONE!  +$" .. Util.short(q.reward), Color3.fromRGB(120, 255, 140))
			newQuest(data)
		end
	end
	Remotes.ShotResult:FireClient(player, {
		id = a.id, killed = true, head = head, coins = coins, mutation = a.mutation, combo = hand.combo, dist = math.floor(dist),
		name = a.def.name, rarity = a.def.rarity, kept = kept, sold = sold, income = worth * boost(data), isNew = isNew,
	})
	publish(player)
	if a.mutation == "Ruby" or a.mutation == "Diamond" or a.mutation == "Rainbow" or a.def.rarity == "Mythic" or a.def.rarity == "Secret" then
		local m = Config.MutationById[a.mutation]
		Remotes.Announce:FireAllClients("rare",
			player.DisplayName .. " got a " .. (if m then string.upper(m.id) .. " " else "") .. a.def.name .. "!",
			if m then m.color else Config.RarityColors[a.def.rarity])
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
		workspace:SetAttribute("LuckUntil", workspace:GetServerTimeNow() + Config.LuckTime)
		Remotes.Announce:FireAllClients("boss", "MEGA REX DOWN!  5x LUCK FOR EVERYONE!", Color3.fromRGB(255, 215, 70))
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

Remotes.Chest.OnServerEvent:Connect(function(player: Player)
	local data = PlayerData.get(player)
	local now = workspace:GetServerTimeNow()
	if not data or now < data.chestAt then
		return
	end
	local prize = math.floor(100 + perSecond(data) * Config.ChestSeconds)
	data.chestAt = now + Config.ChestEvery
	data.coins += prize
	Remotes.Announce:FireClient(player, "quest", "FREE CHEST!  +$" .. Util.short(prize), Color3.fromRGB(255, 215, 70))
	publish(player)
end)

Remotes.Rebirth.OnServerEvent:Connect(function(player: Player)
	local data = PlayerData.get(player)
	if not data or data.coins < Config.rebirthCost(data.rebirths) then
		return
	end
	data.rebirths += 1
	data.coins = 0
	data.pets = {}
	data.ball = "Street"
	data.owned = { Street = true }
	newQuest(data)
	refill(player)
	publish(player)
	giveTool(player)
	Remotes.Announce:FireAllClients("rare", player.DisplayName .. " REBIRTHED!  x" .. boost(data) .. " money", Color3.fromRGB(200, 130, 255))
end)

-- ------------------------------------------------------------------ go!
local obstacles = MapBuilder.build()
DinoService.start(obstacles)
PlayerData.start()
Plots.start()

Players.PlayerAdded:Connect(onJoin)
Players.PlayerRemoving:Connect(function(player)
	PlayerData.release(player)
	Plots.release(player)
	hands[player] = nil
end)
for _, player in Players:GetPlayers() do
	task.spawn(onJoin, player)
end

-- pay day, every second
task.spawn(function()
	local tick = 0
	while true do
		task.wait(1)
		tick += 1
		local rows: { { name: string, income: number, dunks: number } } = {}
		for _, player in Players:GetPlayers() do
			local data = PlayerData.get(player)
			if data then
				local income = perSecond(data)
				data.coins += income
				publishCoins(player, data)
				table.insert(rows, { name = player.DisplayName, income = income, dunks = data.dunks })
			end
		end
		local list = MapBuilder.board
		if list and tick % 5 == 1 then
			table.sort(rows, function(x: any, y: any)
				return x.income > y.income
			end)
			local lines = {}
			for i = 1, 6 do
				local row = rows[i]
				lines[i] = if row then string.format("%d. %s   $%s/s   %d dunks", i, row.name, Util.short(row.income), row.dunks) else " "
			end
			list.Text = table.concat(lines, "\n")
		end
	end
end)

task.spawn(function()
	while true do
		workspace:SetAttribute("BossAt", workspace:GetServerTimeNow() + Config.BossEvery)
		task.wait(Config.BossEvery)
		if #Players:GetPlayers() > 0 and not DinoService.boss() then
			Remotes.Announce:FireAllClients("boss", "!! MEGA REX IS COMING !!", Color3.fromRGB(255, 90, 80))
			task.wait(3)
			DinoService.spawn("MegaRex")
		end
	end
end)
