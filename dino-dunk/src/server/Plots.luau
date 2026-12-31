--!strict
-- Pens: gives every player a plot and lets their caught dinos wander around in it.
-- Like the wild ones, penned dinos are only attributes here. Clients draw them.
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Dinos = require(Shared.Dinos)
local Motion = require(Shared.Motion)
local Util = require(Shared.Util)
local MapBuilder = require(script.Parent.MapBuilder)

local Plots = {}
export type Pet = { species: string, mutation: string }
type Live = { pet: Pet, inst: Configuration, nextAt: number, state: string }

local folder = workspace:WaitForChild("Pets")
local rng = Random.new()
local owned: { [Player]: { plot: MapBuilder.Plot, live: { Live } } } = {}
local COLORS = { Color3.fromRGB(104, 72, 138), Color3.fromRGB(158, 66, 70), Color3.fromRGB(62, 96, 142), Color3.fromRGB(182, 112, 48), Color3.fromRGB(52, 122, 112), Color3.fromRGB(150, 84, 124) }

function Plots.income(pet: Pet): number
	local m = Config.MutationById[pet.mutation]
	return Dinos.Species[pet.species].income * (if m then m.mult else 1)
end

local function paint(plot: MapBuilder.Plot, color: Color3)
	for _, p in plot.fence do
		p.Color = color
	end
end

local function anywhere(plot: MapBuilder.Plot, pet: Pet): Vector3
	local def = Dinos.Species[pet.species]
	local pad = math.min(Dinos.radius(pet.species) * 0.75, 13) + 1
	local w, l = Config.PlotSize.X / 2 - pad, Config.PlotSize.Z / 2 - pad
	return plot.center + Vector3.new(rng:NextNumber(-w, w), if def.fly then rng:NextNumber(7, 14) else 0.1, rng:NextNumber(-l, l))
end

-- Tries a few places and takes the one with the most room around it.
local function spot(plot: MapBuilder.Plot, pet: Pet, others: { Live }): Vector3
	local best, bestRoom = anywhere(plot, pet), -math.huge
	for _ = 1, 16 do
		local at = anywhere(plot, pet)
		local room = math.huge
		for _, other in others do
			if other.pet ~= pet then
				local gap = at - (other.inst:GetAttribute("To") :: Vector3)
				room = math.min(room, gap.Magnitude - Dinos.radius(other.pet.species) * 0.7)
			end
		end
		if room > bestRoom then
			best, bestRoom = at, room
		end
	end
	return best
end

local function setState(live: Live, state: string, seconds: number)
	local now = workspace:GetServerTimeNow()
	live.state = state
	live.nextAt = now + seconds
	live.inst:SetAttribute("StateAt", now)
	live.inst:SetAttribute("State", state)
end

local function add(player: Player, plot: MapBuilder.Plot, pet: Pet, others: { Live }): Live
	local now = workspace:GetServerTimeNow()
	local at = spot(plot, pet, others)
	local inst = Instance.new("Configuration")
	inst.Name = HttpService:GenerateGUID(false)
	inst:SetAttribute("Owner", player.UserId)
	inst:SetAttribute("Species", pet.species)
	inst:SetAttribute("Mutation", pet.mutation)
	inst:SetAttribute("Income", Plots.income(pet))
	inst:SetAttribute("HP", 1)
	inst:SetAttribute("MaxHP", 1)
	inst:SetAttribute("SpawnAt", now)
	inst:SetAttribute("Yaw", rng:NextNumber(0, 6.28))
	Motion.set(inst, at, at, now, 0)
	local live: Live = { pet = pet, inst = inst, nextAt = 0, state = "Dance" }
	setState(live, if Dinos.Species[pet.species].fly then "Idle" else "Dance", rng:NextNumber(2, 4))
	inst.Parent = folder
	return live
end

function Plots.claim(player: Player)
	local used = {}
	for _, o in owned do
		used[o.plot.index] = true
	end
	for _, plot in MapBuilder.plots do
		if not used[plot.index] then
			owned[player] = { plot = plot, live = {} }
			player:SetAttribute("Plot", plot.index)
			paint(plot, COLORS[(plot.index - 1) % #COLORS + 1])
			plot.title.Text = player.DisplayName
			plot.face.Image = "rbxthumb://type=AvatarHeadShot&id=" .. player.UserId .. "&w=150&h=150"
			return
		end
	end
end

function Plots.release(player: Player)
	local o = owned[player]
	if not o then
		return
	end
	owned[player] = nil
	for _, live in o.live do
		live.inst:Destroy()
	end
	paint(o.plot, Color3.fromRGB(170, 134, 96))
	o.plot.title.Text, o.plot.income.Text, o.plot.face.Image = "FREE PEN", "", ""
end

-- Makes the pen match the player's list. Pets are compared by table, so untouched ones stay put.
function Plots.sync(player: Player, pets: { Pet }, perSecond: number)
	local o = owned[player]
	if not o then
		return
	end
	for i = #o.live, 1, -1 do
		if not table.find(pets, o.live[i].pet) then
			o.live[i].inst:Destroy()
			table.remove(o.live, i)
		end
	end
	for _, pet in pets do
		local found = false
		for _, live in o.live do
			if live.pet == pet then
				found = true
				break
			end
		end
		if not found then
			table.insert(o.live, add(player, o.plot, pet, o.live))
		end
	end
	o.plot.income.Text = "$" .. Util.short(perSecond) .. "/s"
end

local function think(plot: MapBuilder.Plot, live: Live, others: { Live })
	local def = Dinos.Species[live.pet.species]
	local now = workspace:GetServerTimeNow()
	local pos = Motion.position(live.inst, now)
	local roll = rng:NextNumber()
	if def.fly or (live.state ~= "Move" and roll < 0.6) then
		local to = spot(plot, live.pet, others)
		local time = math.max((to - pos).Magnitude / (def.walk * (if def.fly then 0.35 else 0.7)), 0.5)
		Motion.set(live.inst, pos, to, now, time)
		setState(live, "Move", time)
		return
	end
	Motion.set(live.inst, pos, pos, now, 0)
	setState(live, if roll < 0.3 then "Dance" elseif roll < 0.5 then "Sleep" elseif roll < 0.75 then "Look" else "Idle", rng:NextNumber(3, 7))
end

function Plots.start()
	task.spawn(function()
		while true do
			task.wait(0.3)
			local now = workspace:GetServerTimeNow()
			for _, o in owned do
				for _, live in o.live do
					if now >= live.nextAt then
						think(o.plot, live, o.live)
					end
				end
			end
		end
	end)
end

return Plots
