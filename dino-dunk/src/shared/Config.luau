--!strict
-- Every number you might want to tweak lives here.
local Config = {}

-- zoom = field of view while focusing (smaller sees further), mag = balls before you grab more
export type Ball = {
	id: string, name: string, blurb: string, price: number,
	damage: number, mag: number, throwTime: number, reloadTime: number, zoom: number,
	body: Color3, accent: Color3, tracer: Color3, trail: { Color3 }, sparks: number,
}

local rgb = Color3.fromRGB

Config.Balls = {
	{ id = "Street", name = "Street Ball", blurb = "Old, scuffed, reliable", price = 0,
		damage = 1, mag = 5, throwTime = 1.1, reloadTime = 1.8, zoom = 24,
		body = rgb(240, 125, 45), accent = rgb(60, 36, 30), tracer = rgb(255, 160, 80), trail = { rgb(255, 190, 120) }, sparks = 6 },
	{ id = "Candy", name = "Bubblegum Bouncer", blurb = "Sweet stars and sprinkles", price = 400,
		damage = 1, mag = 7, throwTime = 0.85, reloadTime = 1.7, zoom = 22,
		body = rgb(255, 115, 185), accent = rgb(110, 215, 255), tracer = rgb(255, 140, 215), trail = { rgb(255, 140, 215), rgb(130, 225, 255), rgb(255, 240, 110) }, sparks = 10 },
	{ id = "Frost", name = "Frostbite", blurb = "Glowing core, real icicles", price = 1500,
		damage = 2, mag = 6, throwTime = 0.95, reloadTime = 1.7, zoom = 19,
		body = rgb(200, 240, 255), accent = rgb(60, 170, 255), tracer = rgb(130, 235, 255), trail = { rgb(255, 255, 255), rgb(130, 235, 255) }, sparks = 14 },
	{ id = "Magma", name = "Magma Slam", blurb = "Wears its own flames", price = 4000,
		damage = 3, mag = 6, throwTime = 0.9, reloadTime = 1.6, zoom = 16,
		body = rgb(52, 42, 46), accent = rgb(255, 95, 30), tracer = rgb(255, 130, 40), trail = { rgb(255, 70, 30), rgb(255, 150, 40), rgb(255, 235, 100) }, sparks = 20 },
	{ id = "Galaxy", name = "Galaxy Orb", blurb = "A whole planet with moons", price = 10000,
		damage = 4, mag = 7, throwTime = 0.8, reloadTime = 1.5, zoom = 14,
		body = rgb(48, 26, 105), accent = rgb(255, 120, 225), tracer = rgb(200, 120, 255), trail = { rgb(255, 120, 225), rgb(130, 120, 255), rgb(255, 255, 255) }, sparks = 28 },
	{ id = "Cyber", name = "Cyber Gyro", blurb = "Hologram rings from 3025", price = 25000,
		damage = 5, mag = 8, throwTime = 0.7, reloadTime = 1.4, zoom = 12,
		body = rgb(38, 40, 58), accent = rgb(0, 240, 255), tracer = rgb(255, 50, 210), trail = { rgb(0, 240, 255), rgb(255, 50, 210) }, sparks = 36 },
	{ id = "King", name = "The Rex King", blurb = "Crown, wings, halo. Bow down", price = 60000,
		damage = 8, mag = 10, throwTime = 0.6, reloadTime = 1.2, zoom = 10,
		body = rgb(255, 200, 45), accent = rgb(150, 70, 255), tracer = rgb(255, 225, 90),
		trail = { rgb(255, 90, 90), rgb(255, 170, 60), rgb(255, 235, 90), rgb(100, 225, 120), rgb(90, 180, 255), rgb(190, 110, 255) }, sparks = 50 },
} :: { Ball }

Config.BallById = {} :: { [string]: Ball }
for _, ball in Config.Balls do
	Config.BallById[ball.id] = ball
end

Config.RarityColors = {
	Common = rgb(235, 235, 235),
	Uncommon = rgb(110, 230, 110),
	Rare = rgb(80, 170, 255),
	Epic = rgb(200, 100, 255),
	Mythic = rgb(255, 90, 160),
	Boss = rgb(255, 70, 60),
} :: { [string]: Color3 }

Config.DinoCount = 24
Config.GoldenChance = 0.05
Config.GoldenMultiplier = 5
Config.HeadshotDamage = 2 -- damage multiplier
Config.HeadshotBonus = 1.5 -- coin multiplier
Config.LongShotStuds = 260 -- shots further than this pay LongShotBonus
Config.LongShotBonus = 1.25
Config.ComboWindow = 9 -- seconds between dunks to keep the combo alive
Config.ComboStep = 0.1 -- +10% coins for each combo step...
Config.ComboMax = 10 -- ...up to this many steps
Config.ScareRadius = 45 -- a ball landing this close spooks dinos
Config.PlayerScareRadius = 26 -- walking this close spooks dinos

Config.BossEvery = 150 -- seconds between boss visits
Config.BossStay = 100 -- seconds before the boss gets bored

Config.QuestRewardBase = 60

-- Where dinos live (the valley) and where players stand.
Config.Field = { minX = -210, maxX = 210, minZ = -250, maxZ = 110 }
Config.DeckY = 34
Config.DeckZ = 205

-- These ship inside the Roblox client. Swap in any rbxassetid:// you like.
Config.BallSpeed = 330 -- studs per second

-- How long a throw takes to arrive. The server waits this long before counting the hit.
function Config.flight(distance: number): number
	return math.clamp(distance / Config.BallSpeed, 0.12, 1.5)
end

Config.Sounds = {
	throw = { "rbxasset://sounds/swoosh.wav", 0.7, 1.3 },
	dribble = { "rbxasset://sounds/collide.wav", 0.35, 0.8 },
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
