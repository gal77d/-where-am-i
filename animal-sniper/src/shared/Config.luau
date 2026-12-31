--!strict
-- Every number you might want to tweak lives here.
local Config = {}

export type Rifle = {
	id: string, name: string, blurb: string, price: number,
	damage: number, mag: number, fireTime: number, reloadTime: number, zoom: number,
	body: Color3, accent: Color3, tracer: Color3, neon: boolean,
}

local rgb = Color3.fromRGB

Config.Rifles = {
	{ id = "Popper", name = "Wooden Popper", blurb = "Grandpa's trusty bonker", price = 0,
		damage = 1, mag = 5, fireTime = 1.3, reloadTime = 2.2, zoom = 20,
		body = rgb(150, 92, 52), accent = rgb(70, 74, 82), tracer = rgb(255, 240, 170), neon = false },
	{ id = "Bubble", name = "Bubble Blaster", blurb = "Fast, pink and rude", price = 400,
		damage = 1, mag = 8, fireTime = 0.9, reloadTime = 2.0, zoom = 18,
		body = rgb(255, 120, 190), accent = rgb(120, 220, 255), tracer = rgb(255, 150, 220), neon = false },
	{ id = "Frost", name = "Frostbite 3000", blurb = "Ice cold. Double damage", price = 1500,
		damage = 2, mag = 6, fireTime = 1.2, reloadTime = 2.0, zoom = 14,
		body = rgb(225, 245, 255), accent = rgb(60, 170, 255), tracer = rgb(120, 230, 255), neon = true },
	{ id = "Lava", name = "Lava Llama", blurb = "Spicy. Triple damage", price = 5000,
		damage = 3, mag = 6, fireTime = 1.05, reloadTime = 1.8, zoom = 12,
		body = rgb(50, 44, 52), accent = rgb(255, 95, 30), tracer = rgb(255, 130, 40), neon = true },
	{ id = "Royal", name = "The Golden Bonk", blurb = "For sniping royalty", price = 15000,
		damage = 5, mag = 10, fireTime = 0.8, reloadTime = 1.5, zoom = 9,
		body = rgb(255, 200, 50), accent = rgb(150, 70, 255), tracer = rgb(255, 225, 90), neon = true },
} :: { Rifle }

Config.RifleById = {} :: { [string]: Rifle }
for _, rifle in Config.Rifles do
	Config.RifleById[rifle.id] = rifle
end

Config.RarityColors = {
	Common = rgb(235, 235, 235),
	Uncommon = rgb(110, 230, 110),
	Rare = rgb(80, 170, 255),
	Epic = rgb(200, 100, 255),
	Mythic = rgb(255, 90, 160),
	Boss = rgb(255, 70, 60),
} :: { [string]: Color3 }

Config.AnimalCount = 28
Config.GoldenChance = 0.05
Config.GoldenMultiplier = 5
Config.HeadshotDamage = 2 -- damage multiplier
Config.HeadshotBonus = 1.5 -- coin multiplier
Config.LongShotStuds = 260 -- shots further than this pay LongShotBonus
Config.LongShotBonus = 1.25
Config.ComboWindow = 9 -- seconds between bonks to keep the combo alive
Config.ComboStep = 0.1 -- +10% coins for each combo step...
Config.ComboMax = 10 -- ...up to this many steps
Config.ScareRadius = 45 -- a bullet landing this close spooks animals
Config.PlayerScareRadius = 26 -- walking this close spooks animals

Config.BossEvery = 150 -- seconds between boss visits
Config.BossStay = 100 -- seconds before the boss gets bored

Config.QuestRewardBase = 60

-- Where animals live (the hunting valley) and where hunters stand.
Config.Field = { minX = -210, maxX = 210, minZ = -250, maxZ = 110 }
Config.DeckY = 34
Config.DeckZ = 205

-- These ship inside the Roblox client. Swap in any rbxassetid:// you like.
Config.Sounds = {
	shoot = { "rbxasset://sounds/Rocket shot.wav", 0.5, 1.6 },
	bolt = { "rbxasset://sounds/snap.mp3", 0.5, 1.2 },
	magOut = { "rbxasset://sounds/switch.wav", 0.5, 0.9 },
	magIn = { "rbxasset://sounds/snap.mp3", 0.6, 0.8 },
	empty = { "rbxasset://sounds/clickfast.wav", 0.6, 1 },
	click = { "rbxasset://sounds/clickfast.wav", 0.5, 1.2 },
	hit = { "rbxasset://sounds/hit.wav", 0.7, 1 },
	bonk = { "rbxasset://sounds/bass.wav", 0.8, 1.5 },
	pop = { "rbxasset://sounds/splat.wav", 0.7, 1.1 },
	coin = { "rbxasset://sounds/electronicpingshort.wav", 0.4, 1.5 },
	win = { "rbxasset://sounds/victory.wav", 0.5, 1 },
	stomp = { "rbxasset://sounds/collide.wav", 0.7, 0.5 },
	whoosh = { "rbxasset://sounds/swoosh.wav", 0.5, 0.8 },
} :: { [string]: { any } }

return Config
