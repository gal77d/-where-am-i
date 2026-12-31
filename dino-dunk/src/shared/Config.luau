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
	{ id = "Candy", name = "Bubblegum Bouncer", blurb = "Sweet stars and sprinkles", price = 500,
		damage = 2, mag = 7, throwTime = 0.85, reloadTime = 1.7, zoom = 22,
		body = rgb(255, 115, 185), accent = rgb(110, 215, 255), tracer = rgb(255, 140, 215), trail = { rgb(255, 140, 215), rgb(130, 225, 255), rgb(255, 240, 110) }, sparks = 10 },
	{ id = "Frost", name = "Frostbite", blurb = "Glowing core, real icicles", price = 4000,
		damage = 4, mag = 6, throwTime = 0.95, reloadTime = 1.7, zoom = 19,
		body = rgb(200, 240, 255), accent = rgb(60, 170, 255), tracer = rgb(130, 235, 255), trail = { rgb(255, 255, 255), rgb(130, 235, 255) }, sparks = 14 },
	{ id = "Magma", name = "Magma Slam", blurb = "Wears its own flames", price = 25000,
		damage = 7, mag = 6, throwTime = 0.9, reloadTime = 1.6, zoom = 16,
		body = rgb(52, 42, 46), accent = rgb(255, 95, 30), tracer = rgb(255, 130, 40), trail = { rgb(255, 70, 30), rgb(255, 150, 40), rgb(255, 235, 100) }, sparks = 20 },
	{ id = "Galaxy", name = "Galaxy Orb", blurb = "A whole planet with moons", price = 120000,
		damage = 12, mag = 7, throwTime = 0.8, reloadTime = 1.5, zoom = 14,
		body = rgb(48, 26, 105), accent = rgb(255, 120, 225), tracer = rgb(200, 120, 255), trail = { rgb(255, 120, 225), rgb(130, 120, 255), rgb(255, 255, 255) }, sparks = 28 },
	{ id = "Cyber", name = "Cyber Gyro", blurb = "Hologram rings from 3025", price = 600000,
		damage = 20, mag = 8, throwTime = 0.7, reloadTime = 1.4, zoom = 12,
		body = rgb(38, 40, 58), accent = rgb(0, 240, 255), tracer = rgb(255, 50, 210), trail = { rgb(0, 240, 255), rgb(255, 50, 210) }, sparks = 36 },
	{ id = "King", name = "The Rex King", blurb = "Crown, wings, halo. Bow down", price = 3000000,
		damage = 35, mag = 10, throwTime = 0.6, reloadTime = 1.2, zoom = 10,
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
	Secret = rgb(120, 255, 235),
	Boss = rgb(255, 70, 60),
} :: { [string]: Color3 }

-- Rare versions of any dino. They earn much more in your pen.
export type Mutation = { id: string, mult: number, chance: number, color: Color3 }
Config.Mutations = {
	{ id = "Rainbow", mult = 10, chance = 0.004, color = rgb(255, 120, 220) },
	{ id = "Diamond", mult = 5, chance = 0.012, color = rgb(120, 235, 255) },
	{ id = "Ruby", mult = 3, chance = 0.03, color = rgb(255, 50, 85) },
	{ id = "Golden", mult = 2, chance = 0.06, color = rgb(255, 205, 50) },
	{ id = "Silver", mult = 1.5, chance = 0.1, color = rgb(215, 225, 240) },
} :: { Mutation }
Config.MutationById = {} :: { [string]: Mutation }
for _, m in Config.Mutations do
	Config.MutationById[m.id] = m
end

-- The canyon: eight zones in a row. Further away = rarer dinos, tougher dinos, more money.
export type Zone = { name: string, floor: Color3, floor2: Color3, wall: Color3, rock: Color3, theme: string }
Config.Zones = {
	{ name = "ROOKIE GRASS", floor = rgb(98, 122, 60), floor2 = rgb(84, 108, 52), wall = rgb(92, 114, 56), rock = rgb(122, 108, 90), theme = "grass" },
	{ name = "LIME MEADOW", floor = rgb(126, 138, 68), floor2 = rgb(108, 124, 58), wall = rgb(116, 130, 62), rock = rgb(130, 116, 94), theme = "meadow" },
	{ name = "SUNNY DUNES", floor = rgb(208, 178, 124), floor2 = rgb(194, 162, 110), wall = rgb(200, 168, 114), rock = rgb(178, 134, 92), theme = "desert" },
	{ name = "MURKY SWAMP", floor = rgb(82, 78, 58), floor2 = rgb(74, 92, 50), wall = rgb(72, 90, 50), rock = rgb(88, 86, 74), theme = "swamp" },
	{ name = "BONE CANYON", floor = rgb(186, 134, 94), floor2 = rgb(166, 116, 80), wall = rgb(180, 122, 82), rock = rgb(162, 98, 64), theme = "bones" },
	{ name = "FROZEN COURT", floor = rgb(218, 226, 232), floor2 = rgb(178, 204, 218), wall = rgb(224, 232, 238), rock = rgb(150, 176, 192), theme = "ice" },
	{ name = "LAVA LEAGUE", floor = rgb(70, 62, 60), floor2 = rgb(96, 62, 50), wall = rgb(74, 64, 62), rock = rgb(62, 54, 54), theme = "lava" },
	{ name = "COSMIC FINALS", floor = rgb(66, 62, 84), floor2 = rgb(52, 48, 72), wall = rgb(74, 68, 96), rock = rgb(58, 54, 74), theme = "cosmic" },
} :: { Zone }
Config.ZoneLength = 80
Config.LaneHalf = 48 -- half the width of the canyon floor
Config.LaneStart = 116 -- z where zone 1 begins, the canyon runs towards -z
Config.PerZone = 4 -- dinos alive in each zone
Config.BossZone = 3

-- Returns the near z, the far z and the floor height of a zone.
function Config.zone(i: number): (number, number, number)
	local near = Config.LaneStart - (i - 1) * Config.ZoneLength
	return near, near - Config.ZoneLength, (i - 1) * 2.2
end

-- Pens
Config.PenSlots = 10
Config.Plots = 6
Config.PlotSize = Vector3.new(40, 0, 62)
Config.SellSeconds = 40 -- a dino that doesn't fit is sold for this many seconds of its income
Config.DunkSeconds = 6 -- dunking pays this many seconds of income right away
Config.ChestEvery = 240
Config.ChestSeconds = 90
Config.LuckTime = 75 -- seconds of 5x luck for everyone after the boss goes down
Config.LuckPower = 5
Config.RebirthCost = 1000000 -- each one costs 4x more
Config.RebirthBonus = 0.5

function Config.rebirthCost(done: number): number
	return Config.RebirthCost * 4 ^ done
end

Config.HeadshotDamage = 2 -- damage multiplier
Config.HeadshotBonus = 1.5 -- coin multiplier
Config.LongShotStuds = 330 -- shots further than this pay LongShotBonus
Config.LongShotBonus = 1.25
Config.ComboWindow = 9 -- seconds between dunks to keep the combo alive
Config.ComboStep = 0.1 -- +10% coins for each combo step...
Config.ComboMax = 10 -- ...up to this many steps
Config.ScareRadius = 45 -- a ball landing this close spooks dinos
Config.PlayerScareRadius = 26 -- walking this close spooks dinos

Config.BossEvery = 150 -- seconds between boss visits
Config.BossStay = 100 -- seconds before the boss gets bored

Config.QuestSeconds = 25 -- quest pay per dino, in seconds of its income

-- The plaza where players stand, pens at the back and the throw line at the front.
Config.DeckY = 18
Config.LineZ = 128
Config.PlazaHalf = 134
Config.PlazaBack = 300

Config.BallSpeed = 330 -- studs per second

-- How long a throw takes to arrive. The server waits this long before counting the hit.
function Config.flight(distance: number): number
	return math.clamp(distance / Config.BallSpeed, 0.12, 1.5)
end

-- These ship inside the Roblox client. Swap in any rbxassetid:// you like.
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
