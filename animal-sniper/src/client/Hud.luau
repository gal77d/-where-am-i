--!strict
-- All 2D UI, built in code: coins, quest, ammo, combo, crosshair, scope, boss bar, banners, shop.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Animals = require(Shared.Animals)
local Util = require(Shared.Util)
local Sound = require(script.Parent.Sound)

local Hud = {}
local player = Players.LocalPlayer
local rgb = Color3.fromRGB
local INK, WHITE, GOLD = rgb(38, 34, 52), rgb(255, 255, 255), rgb(255, 210, 60)
local Back, Out, In = Enum.EasingStyle.Back, Enum.EasingDirection.Out, Enum.EasingDirection.In

Hud.shopOpen = false
Hud.onShopToggle = nil :: ((boolean) -> ())?

local gui: ScreenGui
local overlay: ScreenGui
local ui: any = {}
local shownCoins = 0
local comboEnd, comboLen = 0, 1

local function make(class: string, props: { [string]: any }, parent: Instance?): any
	local inst = Instance.new(class) :: any
	for k, v in props do
		inst[k] = v
	end
	inst.Parent = parent
	return inst
end

local function tween(inst: Instance, time: number, props: any, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	local tw = TweenService:Create(inst, TweenInfo.new(time, style or Enum.EasingStyle.Quad, dir or Out), props)
	tw:Play()
	return tw
end

local function round(inst: Instance, px: number)
	make("UICorner", { CornerRadius = UDim.new(0, px) }, inst)
end

local function outline(inst: Instance, thickness: number, color: Color3?)
	make("UIStroke", { Thickness = thickness, Color = color or INK, ApplyStrokeMode = if inst:IsA("TextLabel") then Enum.ApplyStrokeMode.Contextual else Enum.ApplyStrokeMode.Border }, inst)
end

local function text(parent: Instance, str: string, size: number, color: Color3, props: { [string]: any }): any
	local label = make("TextLabel", { BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, Text = str, TextSize = size, TextColor3 = color, Size = UDim2.fromScale(1, 1) }, nil)
	for k, v in props do
		label[k] = v
	end
	outline(label, math.max(2, size / 11))
	label.Parent = parent
	return label
end

local function punch(inst: Instance, amount: number)
	local s = inst:FindFirstChildOfClass("UIScale") or make("UIScale", {}, inst)
	s.Scale = amount
	tween(s, 0.3, { Scale = 1 }, Back)
end

local function button(parent: Instance, str: string, color: Color3, props: { [string]: any }, onClick: () -> ()): any
	local b = make("TextButton", { AutoButtonColor = false, BackgroundColor3 = color, Font = Enum.Font.FredokaOne, Text = str, TextSize = 24, TextColor3 = WHITE }, nil)
	for k, v in props do
		b[k] = v
	end
	round(b, 14)
	outline(b, 4)
	local s = make("UIScale", {}, b)
	b.MouseEnter:Connect(function()
		tween(s, 0.15, { Scale = 1.07 }, Back)
	end)
	b.MouseLeave:Connect(function()
		tween(s, 0.15, { Scale = 1 })
	end)
	b.Activated:Connect(function()
		s.Scale = 0.88
		tween(s, 0.25, { Scale = 1 }, Back)
		Sound.play("click")
		onClick()
	end)
	b.Parent = parent
	return b
end

-- ------------------------------------------------------------------ building
local function buildScope()
	-- A square window centred on screen with a round hole cut from thin strips: chunky pixel edge, no images.
	local scope = make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false }, overlay)
	local hole = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.92, 0.92), SizeConstraint = Enum.SizeConstraint.RelativeYY }, scope)
	local dark = { BackgroundColor3 = rgb(12, 11, 18), BorderSizePixel = 0 }
	local function strip(props)
		local f = make("Frame", dark, hole)
		for k, v in props do
			f[k] = v
		end
	end
	strip({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(0.003, 0.5), Size = UDim2.fromScale(4, 3) })
	strip({ Position = UDim2.fromScale(0.997, 0.5), AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromScale(4, 3) })
	strip({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 0.003), Size = UDim2.fromScale(1, 1) })
	strip({ Position = UDim2.fromScale(0, 0.997), Size = UDim2.fromScale(1, 1) })
	local rows = 90
	for i = 0, rows - 1 do
		local y = (i + 0.5) / rows * 2 - 1
		local w = (1 - math.sqrt(1 - y * y)) / 2
		strip({ Position = UDim2.fromScale(0, i / rows), Size = UDim2.new(w, 1, 1 / rows, 1) })
		strip({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, i / rows), Size = UDim2.new(w, 1, 1 / rows, 1) })
	end
	local ring = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.985, 0.985) }, hole)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, ring)
	outline(ring, 9, rgb(12, 11, 18))
	local function line(size: UDim2, pos: UDim2, color: Color3?)
		make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Size = size, BackgroundColor3 = color or rgb(20, 18, 28), BorderSizePixel = 0 }, hole)
	end
	line(UDim2.new(0.44, 0, 0, 3), UDim2.fromScale(0.24, 0.5))
	line(UDim2.new(0.44, 0, 0, 3), UDim2.fromScale(0.76, 0.5))
	line(UDim2.new(0, 3, 0.44, 0), UDim2.fromScale(0.5, 0.24))
	line(UDim2.new(0, 3, 0.44, 0), UDim2.fromScale(0.5, 0.76))
	line(UDim2.fromOffset(6, 6), UDim2.fromScale(0.5, 0.5), rgb(255, 60, 60))
	ui.scope = scope
	ui.scopeScale = make("UIScale", {}, hole)
	ui.target = text(hole, "", 26, WHITE, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.fromOffset(400, 34) })
end

local function buildCrosshair()
	local c = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(40, 40) }, overlay)
	for i = 0, 3 do
		local a = i * math.pi / 2
		local f = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = WHITE, BorderSizePixel = 0,
			Position = UDim2.new(0.5, math.cos(a) * 12, 0.5, math.sin(a) * 12), Size = if i % 2 == 0 then UDim2.fromOffset(9, 3) else UDim2.fromOffset(3, 9) }, c)
		outline(f, 1.5)
	end
	ui.crosshair = c
	local h = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(60, 60), Rotation = 45, Visible = false }, overlay)
	ui.hitBits = {}
	for i = 0, 3 do
		local a = i * math.pi / 2
		local f = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, BackgroundColor3 = WHITE,
			Position = UDim2.new(0.5, math.cos(a) * 19, 0.5, math.sin(a) * 19), Size = if i % 2 == 0 then UDim2.fromOffset(16, 5) else UDim2.fromOffset(5, 16) }, h)
		outline(f, 2)
		table.insert(ui.hitBits, f)
	end
	ui.hit = h
	-- cinema bars for the bullet cam
	ui.barTop = make("Frame", { BackgroundColor3 = rgb(0, 0, 0), BorderSizePixel = 0, Size = UDim2.fromScale(1, 0) }, overlay)
	ui.barBottom = make("Frame", { BackgroundColor3 = rgb(0, 0, 0), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0) }, overlay)
end

local function buildShop()
	local shade = make("TextButton", { AutoButtonColor = false, Text = "", BackgroundColor3 = rgb(20, 15, 35), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, Modal = true, ZIndex = 20 }, gui)
	local panel = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1010, 460), BackgroundColor3 = rgb(92, 190, 255), ZIndex = 21 }, shade)
	round(panel, 26)
	outline(panel, 6)
	ui.shopScale = make("UIScale", { Scale = 0 }, panel)
	text(panel, "BONK SHOP", 48, WHITE, { Position = UDim2.fromOffset(0, 12), Size = UDim2.new(1, 0, 0, 56), ZIndex = 22 })
	button(panel, "X", rgb(255, 85, 85), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -20, 0, 20), Size = UDim2.fromOffset(54, 54), ZIndex = 23 }, function()
		Hud.toggleShop(false)
	end)
	ui.cards = {}
	for i, rifle in Config.Rifles do
		local card = make("Frame", { Position = UDim2.fromOffset(22 + (i - 1) * 195, 84), Size = UDim2.fromOffset(184, 352), BackgroundColor3 = rgb(250, 247, 255), ZIndex = 22 }, panel)
		round(card, 18)
		outline(card, 4)
		-- mini blocky rifle picture
		local pic = make("Frame", { Position = UDim2.fromOffset(12, 12), Size = UDim2.new(1, -24, 0, 92), BackgroundColor3 = rifle.tracer:Lerp(WHITE, 0.55), ZIndex = 23 }, card)
		round(pic, 12)
		local gunPic = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(150, 50), Rotation = -12, ZIndex = 24 }, pic)
		for _, b in { { 0, 20, 34, 18, rifle.accent }, { 30, 18, 60, 14, rifle.body }, { 88, 21, 46, 6, rgb(50, 50, 60) }, { 130, 18, 14, 12, rifle.accent }, { 46, 6, 40, 8, rgb(50, 50, 60) }, { 60, 31, 12, 15, rgb(50, 50, 60) }, { 36, 30, 9, 15, rifle.body } } :: { { any } } do
			make("Frame", { Position = UDim2.fromOffset(b[1], b[2]), Size = UDim2.fromOffset(b[3], b[4]), BackgroundColor3 = b[5], BorderSizePixel = 0, ZIndex = 24 }, gunPic)
		end
		text(card, rifle.name, 19, WHITE, { Position = UDim2.fromOffset(0, 110), Size = UDim2.new(1, 0, 0, 26), ZIndex = 23 })
		make("TextLabel", { BackgroundTransparency = 1, Font = Enum.Font.GothamMedium, Text = rifle.blurb, TextSize = 13, TextWrapped = true, TextColor3 = rgb(110, 100, 130), Position = UDim2.fromOffset(10, 137), Size = UDim2.new(1, -20, 0, 32), ZIndex = 23 }, card)
		for j, stat in { { "Power", rifle.damage / 5 }, { "Speed", 0.62 / rifle.fireTime }, { "Zoom", 9 / rifle.zoom }, { "Mag", rifle.mag / 10 } } do
			local y = 172 + (j - 1) * 27
			make("TextLabel", { BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, Text = stat[1], TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = INK, Position = UDim2.fromOffset(14, y), Size = UDim2.fromOffset(60, 20), ZIndex = 23 }, card)
			local back = make("Frame", { Position = UDim2.fromOffset(72, y + 4), Size = UDim2.fromOffset(98, 12), BackgroundColor3 = rgb(215, 210, 230), ZIndex = 23 }, card)
			round(back, 6)
			local fill = make("Frame", { Size = UDim2.fromScale(math.clamp(stat[2] :: number, 0.08, 1), 1), BackgroundColor3 = rgb(110, 215, 100), ZIndex = 24 }, back)
			round(fill, 6)
		end
		local buy = button(card, "", rgb(100, 215, 90), { Position = UDim2.new(0, 14, 1, -58), Size = UDim2.new(1, -28, 0, 44), TextSize = 20, ZIndex = 23 }, function()
			local owned = string.find("," .. (player:GetAttribute("Owned") :: string or "") .. ",", "," .. rifle.id .. ",", 1, true)
			if not owned and (player:GetAttribute("Coins") :: number or 0) < rifle.price then
				Hud.banner("Not enough coins... go bonk something!", rgb(255, 120, 110))
				return
			end
			(ReplicatedStorage :: any).Remotes.Shop:FireServer(rifle.id)
		end)
		ui.cards[rifle.id] = { card = card, buy = buy, gun = gunPic }
	end
	ui.shop = shade
end

function Hud.build(actions: { [string]: (boolean?) -> () })
	local pg = player:WaitForChild("PlayerGui")
	overlay = make("ScreenGui", { Name = "SniperOverlay", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 1, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, pg)
	gui = make("ScreenGui", { Name = "SniperHud", ResetOnSpawn = false, DisplayOrder = 2, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, pg)
	local full = make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, gui)
	ui.full = full

	-- coins
	local coins = make("Frame", { Position = UDim2.fromOffset(18, 14), Size = UDim2.fromOffset(190, 52), BackgroundColor3 = INK, BackgroundTransparency = 0.15 }, full)
	round(coins, 26)
	local coin = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 27, 0.5, 0), Size = UDim2.fromOffset(36, 36), BackgroundColor3 = GOLD }, coins)
	round(coin, 18)
	outline(coin, 3, rgb(200, 140, 20))
	ui.coinIcon = coin
	ui.coins = text(coins, "0", 30, GOLD, { Position = UDim2.fromOffset(54, 0), Size = UDim2.new(1, -62, 1, 0), TextXAlignment = Enum.TextXAlignment.Left })
	ui.coinBox = coins

	-- quest
	local quest = make("Frame", { Position = UDim2.fromOffset(18, 78), Size = UDim2.fromOffset(250, 62), BackgroundColor3 = INK, BackgroundTransparency = 0.15 }, full)
	round(quest, 16)
	ui.quest = quest
	ui.questText = text(quest, "", 18, WHITE, { Position = UDim2.fromOffset(14, 6), Size = UDim2.new(1, -28, 0, 24), TextXAlignment = Enum.TextXAlignment.Left })
	local qback = make("Frame", { Position = UDim2.new(0, 14, 1, -24), Size = UDim2.new(1, -28, 0, 13), BackgroundColor3 = rgb(80, 72, 100) }, quest)
	round(qback, 7)
	ui.questFill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = rgb(110, 230, 110) }, qback)
	round(ui.questFill, 7)

	ui.shopButton = button(full, if UserInputService.TouchEnabled then "SHOP" else "SHOP [B]", rgb(255, 150, 60), { Position = UDim2.fromOffset(18, 154), Size = UDim2.fromOffset(130, 46) }, function()
		Hud.toggleShop()
	end)

	-- ammo
	local ammo = make("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -20, 1, -18), Size = UDim2.fromOffset(280, 74), BackgroundTransparency = 1 }, full)
	if UserInputService.TouchEnabled then
		ammo.AnchorPoint = Vector2.new(0.5, 1)
		ammo.Position = UDim2.new(0.5, 0, 1, -10)
	end
	ui.rifleName = text(ammo, "", 24, WHITE, { Size = UDim2.new(1, 0, 0, 28), TextXAlignment = Enum.TextXAlignment.Right })
	ui.bullets = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 0, 38) }, ammo)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }, ui.bullets)

	-- combo
	local combo = make("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -30, 0.4, 0), Size = UDim2.fromOffset(210, 90), BackgroundTransparency = 1, Rotation = 5, Visible = false }, full)
	ui.combo = combo
	ui.comboText = text(combo, "", 44, GOLD, { Size = UDim2.new(1, 0, 0, 60) })
	local cback = make("Frame", { Position = UDim2.new(0.1, 0, 0, 66), Size = UDim2.new(0.8, 0, 0, 12), BackgroundColor3 = INK }, combo)
	round(cback, 6)
	ui.comboFill = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = GOLD }, cback)
	round(ui.comboFill, 6)

	-- boss bar
	local boss = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 12), Size = UDim2.fromOffset(420, 30), BackgroundColor3 = INK, Visible = false }, full)
	round(boss, 12)
	outline(boss, 4)
	ui.boss = boss
	ui.bossFill = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(255, 80, 70) }, boss)
	round(ui.bossFill, 12)
	text(boss, "MEGA CHICKEN", 22, WHITE, { ZIndex = 3 })

	ui.feed = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.6), Size = UDim2.fromOffset(500, 150) }, full)
	make("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, ui.feed)
	ui.banners = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 56), Size = UDim2.fromOffset(900, 200) }, gui)
	make("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, ui.banners)

	buildScope()
	buildCrosshair()
	buildShop()

	if UserInputService.TouchEnabled then
		local function touch(label: string, color: Color3, x: number, y: number, size: number, name: string)
			local b = make("TextButton", { AutoButtonColor = false, Text = label, Font = Enum.Font.FredokaOne, TextSize = 20, TextColor3 = WHITE, BackgroundColor3 = color, BackgroundTransparency = 0.25,
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, x, 1, y), Size = UDim2.fromOffset(size, size) }, full)
			make("UICorner", { CornerRadius = UDim.new(1, 0) }, b)
			outline(b, 4)
			b.InputBegan:Connect(function(input: InputObject)
				if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
					punch(b, 0.8)
					actions[name]()
				end
			end)
		end
		touch("BONK", rgb(255, 85, 85), -190, -80, 96, "fire")
		touch("SCOPE", rgb(90, 180, 255), -80, -200, 82, "scopeToggle")
		touch("LOAD", rgb(255, 180, 60), -180, -190, 68, "reload")
	else
		local hint = text(full, "Click: bonk    Right-click: scope    Shift: hold breath    R: reload    F: show off", 18, WHITE,
			{ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 20, 1, -14), Size = UDim2.fromOffset(700, 24), TextXAlignment = Enum.TextXAlignment.Left })
		task.delay(25, function()
			tween(hint, 1, { TextTransparency = 1 })
			tween(hint:FindFirstChildOfClass("UIStroke"), 1, { Transparency = 1 })
		end)
	end

	-- shrink everything on small screens
	local scale = make("UIScale", {}, nil)
	local function fit()
		local h = workspace.CurrentCamera.ViewportSize.Y
		local w = workspace.CurrentCamera.ViewportSize.X
		scale.Scale = math.clamp(math.min(h / 800, w / 1100), 0.45, 1.3)
		full.Size = UDim2.fromScale(1 / scale.Scale, 1 / scale.Scale)
		ui.fit = scale.Scale
	end
	scale.Parent = full
	fit()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

	for _, attr in { "Coins", "Owned", "Rifle" } do
		player:GetAttributeChangedSignal(attr):Connect(Hud.refreshShop)
	end
	for _, attr in { "QuestSpecies", "QuestGoal", "QuestProgress" } do
		player:GetAttributeChangedSignal(attr):Connect(Hud.refreshQuest)
	end
	Hud.refreshShop()
	Hud.refreshQuest()
	Hud.title()
end

-- ------------------------------------------------------------------ updates
function Hud.title()
	local holder = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.fromOffset(900, 130) }, overlay)
	make("UIScale", { Scale = ui.fit or 1 }, holder)
	local word = "ANIMAL SNIPER"
	local colors = { rgb(255, 90, 90), rgb(255, 170, 60), rgb(255, 225, 80), rgb(110, 225, 110), rgb(90, 185, 255), rgb(200, 120, 255) }
	for i = 1, #word do
		local ch = text(holder, string.sub(word, i, i), 92, colors[i % 6 + 1], { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, i * 66 - 12, 0, -400), Size = UDim2.fromOffset(80, 110), Rotation = math.random(-40, 40) })
		task.delay(0.4 + i * 0.07, function()
			tween(ch, 0.8, { Position = UDim2.new(0, i * 66 - 12, 0.5, 0), Rotation = math.random(-6, 6) }, Enum.EasingStyle.Bounce)
			task.wait(3)
			tween(ch, 0.45, { Position = UDim2.new(0, i * 66 - 12, 0, -500), Rotation = math.random(-60, 60) }, Back, In)
		end)
	end
	task.delay(6, function()
		holder:Destroy()
	end)
end

function Hud.refreshShop()
	local coins = player:GetAttribute("Coins") :: number or 0
	local owned = "," .. (player:GetAttribute("Owned") :: string or "") .. ","
	for _, rifle in Config.Rifles do
		local c = ui.cards[rifle.id]
		if player:GetAttribute("Rifle") == rifle.id then
			c.buy.Text, c.buy.BackgroundColor3 = "EQUIPPED", rgb(150, 145, 170)
		elseif string.find(owned, "," .. rifle.id .. ",", 1, true) then
			c.buy.Text, c.buy.BackgroundColor3 = "EQUIP", rgb(90, 180, 255)
		else
			c.buy.Text = Util.commas(rifle.price)
			c.buy.BackgroundColor3 = if coins >= rifle.price then rgb(100, 215, 90) else rgb(235, 110, 110)
		end
	end
end

function Hud.refreshQuest()
	local species = player:GetAttribute("QuestSpecies") :: string?
	if not species then
		return
	end
	local goal, progress = player:GetAttribute("QuestGoal") :: number or 1, player:GetAttribute("QuestProgress") :: number or 0
	ui.questText.Text = string.format("Bonk %s  %d/%d", Animals.Species[species].name, progress, goal)
	tween(ui.questFill, 0.4, { Size = UDim2.fromScale(progress / goal, 1) }, Back)
	punch(ui.quest, 1.12)
end

function Hud.toggleShop(open: boolean?)
	local value = if open == nil then not Hud.shopOpen else open
	if value == Hud.shopOpen then
		return
	end
	Hud.shopOpen = value
	if value then
		ui.shop.Visible = true
		tween(ui.shop, 0.25, { BackgroundTransparency = 0.45 })
		tween(ui.shopScale, 0.4, { Scale = math.min(ui.fit or 1, 1.1) }, Back)
		-- cards hop in one after another
		for i, rifle in Config.Rifles do
			local card = ui.cards[rifle.id].card
			local home = UDim2.fromOffset(22 + (i - 1) * 195, 84)
			card.Position = home + UDim2.fromOffset(0, 420)
			task.delay(0.05 + i * 0.06, function()
				tween(card, 0.45, { Position = home }, Back)
			end)
		end
	else
		tween(ui.shop, 0.2, { BackgroundTransparency = 1 })
		tween(ui.shopScale, 0.22, { Scale = 0 }, Back, In)
		task.delay(0.24, function()
			if not Hud.shopOpen then
				ui.shop.Visible = false
			end
		end)
	end
	Sound.play("whoosh")
	if Hud.onShopToggle then
		Hud.onShopToggle(value)
	end
end

function Hud.setAmmo(ammo: number, rifle: Config.Rifle, reloading: boolean)
	ui.rifleName.Text = if reloading then "RELOADING..." else rifle.name
	local bullets = ui.bullets
	local have = {}
	for _, child in bullets:GetChildren() do
		if child:IsA("Frame") then
			if child.LayoutOrder > rifle.mag then
				child:Destroy()
			else
				have[child.LayoutOrder] = child
			end
		end
	end
	for i = 1, rifle.mag do
		local b = have[i]
		if not b then
			b = make("Frame", { LayoutOrder = i, Size = UDim2.fromOffset(15, 34) }, bullets)
			round(b, 6)
			outline(b, 3)
		end
		local full = i <= ammo
		if b:GetAttribute("Full") ~= full then
			b:SetAttribute("Full", full)
			tween(b, 0.18, { BackgroundTransparency = if full then 0 else 0.75 })
			punch(b, if full then 0.4 else 1.5)
		end
		b.BackgroundColor3 = rifle.tracer
	end
end

function Hud.hitmarker(color: Color3, big: boolean)
	ui.hit.Visible = true
	for _, f in ui.hitBits do
		f.BackgroundColor3 = color
	end
	punch(ui.hit, if big then 2.4 else 1.7)
	local token = {}
	ui.hitToken = token
	task.delay(0.35, function()
		if ui.hitToken == token then
			ui.hit.Visible = false
		end
	end)
end

local order = 0
local function feedLine(parent: Instance, str: string, size: number, color: Color3, life: number, height: number)
	order += 1
	local row = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, height), LayoutOrder = order }, parent)
	local label = text(row, str, size, color, {})
	local s = make("UIScale", { Scale = 0 }, label)
	tween(s, 0.35, { Scale = 1 }, Back)
	task.delay(life, function()
		tween(s, 0.25, { Scale = 0 }, Back, In)
		task.wait(0.26)
		row:Destroy()
	end)
end

function Hud.feed(str: string, size: number, color: Color3)
	feedLine(ui.feed, str, size, color, 1.7, size + 6)
end

function Hud.banner(str: string, color: Color3)
	feedLine(ui.banners, str, 38 * math.clamp(ui.fit or 1, 0.6, 1.1), color, 3, 48)
end

function Hud.combo(n: number)
	if n < 2 then
		return
	end
	comboLen = Config.ComboWindow
	comboEnd = os.clock() + comboLen
	ui.combo.Visible = true
	ui.comboText.Text = "COMBO x" .. n
	ui.comboText.TextColor3 = GOLD:Lerp(rgb(255, 70, 70), math.min((n - 2) / 8, 1))
	punch(ui.combo, 1.5)
end

function Hud.setTarget(name: string?, color: Color3?, dist: number?)
	ui.target.Text = if name then string.format("%s   %dm", name, dist or 0) else ""
	if color then
		ui.target.TextColor3 = color
	end
end

function Hud.setBoss(fraction: number?)
	if (fraction ~= nil) ~= ui.boss.Visible then
		ui.boss.Visible = fraction ~= nil
		punch(ui.boss, 0.3)
	end
	if fraction and ui.bossFraction ~= fraction then
		ui.bossFraction = fraction
		tween(ui.bossFill, 0.25, { Size = UDim2.fromScale(math.max(fraction, 0.02), 1) }, Back)
		punch(ui.boss, 1.1)
	end
end

function Hud.cinema(on: boolean)
	tween(ui.barTop, 0.25, { Size = UDim2.fromScale(1, if on then 0.11 else 0) })
	tween(ui.barBottom, 0.25, { Size = UDim2.fromScale(1, if on then 0.11 else 0) })
	ui.full.Visible = not on
	ui.cinema = on
end

function Hud.step(dt: number, scope: number, kick: number)
	local coins = player:GetAttribute("Coins") :: number or 0
	if math.floor(shownCoins + 0.5) ~= coins then
		local gap = coins - shownCoins
		shownCoins = if math.abs(gap) < 1 then coins else shownCoins + gap * Util.damp(7, dt)
		ui.coins.Text = Util.commas(shownCoins + 0.5)
		ui.coinIcon.Size = UDim2.fromOffset(36 * math.abs(math.cos(os.clock() * 14)) + 2, 36) -- coin spin!
	else
		ui.coinIcon.Size = UDim2.fromOffset(36, 36)
	end
	if ui.combo.Visible then
		local left = (comboEnd - os.clock()) / comboLen
		ui.comboFill.Size = UDim2.fromScale(math.max(left, 0), 1)
		ui.combo.Rotation = 5 + math.sin(os.clock() * 5) * 3
		if left <= 0 then
			ui.combo.Visible = false
		end
	end
	local scoped = scope > 0.85 and not ui.cinema
	ui.scope.Visible = scoped
	ui.scopeScale.Scale = 1 + (1 - scope) * 1.5 + math.abs(kick) * 0.35
	ui.crosshair.Visible = not scoped and not ui.cinema and not Hud.shopOpen
end

return Hud
