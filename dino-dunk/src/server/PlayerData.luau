--!strict
-- Saves coins, balls and quest progress. If loading fails we play on but never overwrite the save.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local PlayerData = {}
export type Data = {
	coins: number, dunks: number, ball: string, owned: { [string]: boolean },
	quest: { species: string, goal: number, progress: number, reward: number }?, questsDone: number,
	pets: { { species: string, mutation: string } }, index: { [string]: boolean }, rebirths: number, chestAt: number,
}

local store: DataStore? = nil
pcall(function()
	store = DataStoreService:GetDataStore("DinoDunk_v2")
end)

local sessions: { [Player]: { data: Data, canSave: boolean } } = {}

local function fresh(): Data
	return { coins = 0, dunks = 0, ball = "Street", owned = { Street = true }, quest = nil, questsDone = 0,
		pets = {}, index = {}, rebirths = 0, chestAt = 0 }
end

function PlayerData.load(player: Player): Data
	local data = fresh()
	local canSave = false
	if store then
		local ok, saved = pcall(function()
			return (store :: DataStore):GetAsync("p" .. player.UserId)
		end)
		canSave = ok
		if ok and type(saved) == "table" then
			for key, value in saved do
				(data :: any)[key] = value
			end
			data.owned.Street = true
		elseif not ok then
			warn("[DinoDunk] Could not load save, playing without saving:", saved)
		end
	end
	sessions[player] = { data = data, canSave = canSave }
	return data
end

function PlayerData.get(player: Player): Data?
	local s = sessions[player]
	return if s then s.data else nil
end

function PlayerData.save(player: Player)
	local s = sessions[player]
	if not s or not s.canSave or not store then
		return
	end
	local ok, err = pcall(function()
		(store :: DataStore):SetAsync("p" .. player.UserId, s.data)
	end)
	if not ok then
		warn("[DinoDunk] Save failed:", err)
	end
end

function PlayerData.release(player: Player)
	PlayerData.save(player)
	sessions[player] = nil
end

function PlayerData.start()
	task.spawn(function()
		while true do
			task.wait(120)
			for _, player in Players:GetPlayers() do
				PlayerData.save(player)
			end
		end
	end)
	game:BindToClose(function()
		local pending = 0
		for player in sessions do
			pending += 1
			task.spawn(function()
				PlayerData.save(player)
				pending -= 1
			end)
		end
		while pending > 0 do
			task.wait()
		end
	end)
end

return PlayerData
