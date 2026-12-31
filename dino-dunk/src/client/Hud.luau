--!strict
-- All 2D UI, built in code: coins, quest, ammo, combo, crosshair, focus hoop, boss bar,
-- banners, the dino hotbar, timers and the shop / index / rebirth windows.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Dinos = require(Shared.Dinos)
local BallModel = require(Shared.BallModel)
local Rig = require(Shared.Rig)
local Util = require(Shared.Util)
local Sculpt = require(script.Parent.Sculpt)
local Sound = require(script.Parent.Sound)

local Hud = {}
local player = Players.LocalPlayer
local rgb = Color3.fromRGB
local INK, WHITE, GOLD = rgb(38, 34, 52), rgb(255, 255, 255), rgb(255, 210, 60)
local Back, Out, In = Enum.EasingStyle.Back, Enum.EasingDirection.Out, Enum.EasingDirection.In

Hud.shopOpen = false -- true while any window is open
Hud.overhead = false
local openWindow: string? = nil
Hud.onShopToggle = nil :: ((boolean) -> ())?

local gui: ScreenGui
local overlay: ScreenGui
local ui: any = {}
local shownCoins = 0
local comboEnd, comboLen = 0, 1
local nextTimers = 0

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
local ORANGE = rgb(255, 120, 45)
local CARD_STEP, CARD_TOP = 166, 84

local function buildFocus()
	-- An orange hoop with a painted backboard square: put the dino in the ring and throw.
	local focus = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.42, 0.42), SizeConstraint = Enum.SizeConstraint.RelativeYY, Visible = false }, overlay)
	local function ring(scale: number, thickness: number, color: Color3)
		local r = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(scale, scale) }, focus)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, r)
		outline(r, thickness, color)
	end
	ring(1, 13, INK)
	ring(0.995, 7, ORANGE)
	-- net knots around the rim
	for i = 0, 11 do
		local a = i * math.pi / 6
		local knot = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + math.cos(a) * 0.46, 0.5 + math.sin(a) * 0.46), Size = UDim2.fromOffset(18, 5), Rotation = math.deg(a), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, focus)
		outline(knot, 1.5)
	end
	local dot = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(9, 9), BackgroundColor3 = ORANGE }, focus)
	round(dot, 5)
	outline(dot, 2, WHITE)
	ui.focus = focus
	ui.focusScale = make("UIScale", {}, focus)
	ui.target = text(focus, "", 26, WHITE, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -16), Size = UDim2.fromOffset(500, 34) })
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
	-- cinema bars for the ball cam
	ui.barTop = make("Frame", { BackgroundColor3 = rgb(0, 0, 0), BorderSizePixel = 0, Size = UDim2.fromScale(1, 0) }, overlay)
	ui.barBottom = make("Frame", { BackgroundColor3 = rgb(0, 0, 0), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0) }, overlay)
end

-- A little 3D picture of a dino. Black silhouette when it hasn't been found yet.
local function portrait(parent: Instance, species: string, mutation: string, unknown: boolean, z: number): any
	local view = make("ViewportFrame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Ambient = rgb(200, 200, 215), LightColor = WHITE, LightDirection = Vector3.new(1, -1.5, 0.8), ZIndex = z }, nil)
	local rig = Dinos.rig(species)
	local turn = CFrame.Angles(0, math.pi + 0.75, 0)
	view.Parent = parent -- before the mesh: it can be ready at once, and only goes into pictures still on screen
	task.spawn(function()
		local mesh = Sculpt.get(species, mutation)
		if not view.Parent then
			if mesh then
				mesh:Destroy()
			end
			return
		end
		if mesh then
			if unknown then
				mesh:ClearAllChildren()
				mesh.TextureContent = (Content :: any).none
				mesh.Color = rgb(24, 20, 36)
			end
			mesh.CFrame = turn * CFrame.new((rig.low + rig.high) * Vector3.new(0, 0.5, 0.5))
			mesh.Parent = view
		else
			local cframes: { CFrame } = {}
			Rig.solve(rig, turn, {}, cframes)
			for i, block in rig.blocks do
				if block.tag == "hit" then
					local p = Rig.makePart(block)
					Sculpt.simple(rig, block, p)
					if unknown then
						p.Color = rgb(24, 20, 36)
					end
					p.CFrame = cframes[i]
					p.Parent = view
				end
			end
		end
	end)
	-- move the camera until the whole body just fits in the picture
	local cframes: { CFrame } = {}
	Rig.solve(rig, turn, {}, cframes)
	local back = Vector3.new(0, 0.12, 1).Unit
	local mid, far = Vector3.new(0, rig.height * 0.5, 0), (rig.high - rig.low).Magnitude * 2
	for _ = 1, 5 do
		local eye = CFrame.lookAt(mid + back * far, mid)
		local x0: number = math.huge
		local x1: number = -math.huge
		local y0: number = math.huge
		local y1: number = -math.huge
		for i, block in rig.blocks do
			if block.tag == "hit" then
				for corner = 0, 7 do
					local out = Vector3.new(if corner % 2 == 0 then 0.42 else -0.42, if corner % 4 < 2 then 0.42 else -0.42, if corner < 4 then 0.42 else -0.42)
					local at = eye:PointToObjectSpace(cframes[i] * (block.size * out))
					local x, y = at.X / -at.Z, at.Y / -at.Z
					x0 = math.min(x0, x)
					x1 = math.max(x1, x)
					y0 = math.min(y0, y)
					y1 = math.max(y1, y)
				end
			end
		end
		mid += (eye.RightVector * (x0 + x1) + eye.UpVector * (y0 + y1)) / 2 * far
		far *= math.max(x1 - x0, y1 - y0) / 2 / (math.tan(math.rad(15)) * 0.86)
	end
	local cam = make("Camera", { FieldOfView = 30, CFrame = CFrame.lookAt(mid + back * far, mid) }, view)
	view.CurrentCamera = cam
	return view
end

local function window(name: string, title: string, w: number, h: number, color: Color3): any
	local shade = make("TextButton", { AutoButtonColor = false, Text = "", BackgroundColor3 = rgb(20, 15, 35), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, Modal = true, ZIndex = 20 }, gui)
	local panel = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color, ZIndex = 21 }, shade)
	round(panel, 26)
	outline(panel, 6)
	local scale = make("UIScale", { Scale = 0 }, panel)
	text(panel, title, 48, WHITE, { Position = UDim2.fromOffset(0, 12), Size = UDim2.new(1, 0, 0, 56), ZIndex = 22 })
	button(panel, "X", rgb(255, 85, 85), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -20, 0, 20), Size = UDim2.fromOffset(54, 54), ZIndex = 23 }, function()
		Hud.toggle(name, false)
	end)
	ui.windows[name] = { shade = shade, scale = scale, width = w, height = h }
	return panel
end

local function buildShop()
	local panel = window("shop", "BALL SHOP", 1194, 460, rgb(92, 190, 255))
	ui.cards = {}
	for i, ball in Config.Balls do
		local card = make("Frame", { Position = UDim2.fromOffset(21 + (i - 1) * CARD_STEP, CARD_TOP), Size = UDim2.fromOffset(156, 352), BackgroundColor3 = rgb(250, 247, 255), ZIndex = 22 }, panel)
		round(card, 18)
		outline(card, 4)
		-- the real ball, spinning in a little window
		local pic = make("Frame", { Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, 118), BackgroundColor3 = ball.tracer:Lerp(rgb(40, 30, 70), 0.35), ZIndex = 23 }, card)
		round(pic, 12)
		local view = make("ViewportFrame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Ambient = rgb(190, 190, 205), LightColor = WHITE, LightDirection = Vector3.new(-1, -1.5, -0.6), ZIndex = 24 }, pic)
		local viewCamera = make("Camera", { FieldOfView = 30 }, view)
		view.CurrentCamera = viewCamera
		local rig = BallModel.build(ball)
		local parts: { BasePart } = {}
		for k, block in rig.blocks do
			local p = Rig.makePart(block)
			p.Parent = view
			parts[k] = p
		end
		text(card, ball.name, 17, WHITE, { Position = UDim2.fromOffset(0, 130), Size = UDim2.new(1, 0, 0, 26), ZIndex = 23 })
		make("TextLabel", { BackgroundTransparency = 1, Font = Enum.Font.GothamMedium, Text = ball.blurb, TextSize = 12, TextWrapped = true, TextColor3 = rgb(110, 100, 130), Position = UDim2.fromOffset(8, 155), Size = UDim2.new(1, -16, 0, 30), ZIndex = 23 }, card)
		for j, stat in { { "Power", math.sqrt(ball.damage / 35) }, { "Speed", 0.6 / ball.throwTime }, { "Aim", 10 / ball.zoom }, { "Balls", ball.mag / 10 } } do
			local y = 189 + (j - 1) * 25
			make("TextLabel", { BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, Text = stat[1], TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = INK, Position = UDim2.fromOffset(12, y), Size = UDim2.fromOffset(56, 20), ZIndex = 23 }, card)
			local back = make("Frame", { Position = UDim2.fromOffset(66, y + 4), Size = UDim2.fromOffset(78, 12), BackgroundColor3 = rgb(215, 210, 230), ZIndex = 23 }, card)
			round(back, 6)
			local fill = make("Frame", { Size = UDim2.fromScale(math.clamp(stat[2] :: number, 0.08, 1), 1), BackgroundColor3 = rgb(110, 215, 100), ZIndex = 24 }, back)
			round(fill, 6)
		end
		local buy = button(card, "", rgb(100, 215, 90), { Position = UDim2.new(0, 12, 1, -56), Size = UDim2.new(1, -24, 0, 44), TextSize = 20, ZIndex = 23 }, function()
			local owned = string.find("," .. (player:GetAttribute("Owned") :: string or "") .. ",", "," .. ball.id .. ",", 1, true)
			if not owned and (player:GetAttribute("Coins") :: number or 0) < ball.price then
				Hud.banner("Not enough coins... go dunk on something!", rgb(255, 120, 110))
				return
			end
			(ReplicatedStorage :: any).Remotes.Shop:FireServer(ball.id)
		end)
		ui.cards[ball.id] = { card = card, buy = buy, camera = viewCamera, rig = rig, parts = parts, pose = {}, cframes = {} }
	end
end

local function buildIndex()
	local panel = window("index", "DINO INDEX", 1010, 600, rgb(120, 110, 255))
	ui.found = text(panel, "", 22, GOLD, { Position = UDim2.fromOffset(0, 64), Size = UDim2.new(1, 0, 0, 26), ZIndex = 22 })
	ui.indexList = make("ScrollingFrame", { Position = UDim2.fromOffset(18, 98), Size = UDim2.new(1, -36, 1, -116), BackgroundColor3 = rgb(84, 74, 200), BorderSizePixel = 0, CanvasSize = UDim2.fromOffset(0, 0), ScrollBarThickness = 10, ZIndex = 22 }, panel)
	round(ui.indexList, 18)
	ui.indexCards = {}
end

local function buildRebirth()
	local panel = window("rebirth", "REBIRTH", 600, 380, rgb(178, 100, 255))
	ui.rebirthText = text(panel, "", 25, WHITE, { Position = UDim2.fromOffset(30, 82), Size = UDim2.new(1, -60, 0, 170), TextWrapped = true, ZIndex = 22 })
	ui.rebirthButton = button(panel, "", rgb(100, 215, 90), { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -28), Size = UDim2.fromOffset(340, 72), TextSize = 30, ZIndex = 23 }, function()
		if (player:GetAttribute("Coins") :: number or 0) < Config.rebirthCost(player:GetAttribute("Rebirths") :: number or 0) then
			Hud.banner("Not enough coins to rebirth yet!", rgb(255, 120, 110))
			return
		end
		(ReplicatedStorage :: any).Remotes.Rebirth:FireServer()
		Hud.toggle("rebirth", false)
	end)
end

-- Big square button: emoji icon, name underneath, key in the corner.
local function iconButton(parent: Instance, icon: string, name: string, key: string, color: Color3, pos: UDim2, onClick: () -> ()): any
	local b = button(parent, "", color, { Position = pos, Size = UDim2.fromOffset(88, 88) }, onClick)
	local shine = make("Frame", { Position = UDim2.fromOffset(6, 5), Size = UDim2.new(1, -12, 0.45, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.75 }, b)
	round(shine, 11)
	make("TextLabel", { BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, Text = icon, TextSize = 46, TextColor3 = WHITE, Position = UDim2.fromOffset(0, 4), Size = UDim2.new(1, 0, 0, 56), ZIndex = 2 }, b)
	text(b, name, 21, WHITE, { Position = UDim2.new(0, 0, 1, -29), Size = UDim2.new(1, 0, 0, 26), ZIndex = 3 })
	if not UserInputService.TouchEnabled then
		local tag = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -5, 0, 5), Size = UDim2.fromOffset(26, 26), BackgroundColor3 = INK, ZIndex = 4 }, b)
		round(tag, 8)
		text(tag, key, 17, WHITE, { ZIndex = 5 })
	end
	return b
end

local function buildHotbar(full: Instance)
	-- your ten best dinos and what they earn
	local n = Config.PenSlots
	local bar = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.fromOffset(n * 72 - 6, 82) }, full)
	ui.slots = {}
	for i = 1, n do
		local slot = make("Frame", { Position = UDim2.fromOffset((i - 1) * 72, 0), Size = UDim2.fromOffset(66, 82), BackgroundColor3 = INK, BackgroundTransparency = 0.35 }, bar)
		round(slot, 12)
		local edge = make("UIStroke", { Thickness = 3, Color = rgb(70, 64, 92) }, slot)
		local pic = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(2, 14), Size = UDim2.new(1, -4, 0, 54) }, slot)
		local pay = text(slot, "", 15, rgb(130, 255, 140), { Position = UDim2.fromOffset(-6, 0), Size = UDim2.new(1, 12, 0, 17), ZIndex = 4 })
		local kind = text(slot, "", 14, WHITE, { Position = UDim2.new(0, -6, 1, -17), Size = UDim2.new(1, 12, 0, 16), ZIndex = 4 })
		ui.slots[i] = { slot = slot, edge = edge, pic = pic, pay = pay, kind = kind, key = "" }
	end
end

local function buildTimers(full: Instance)
	local touch = UserInputService.TouchEnabled
	local box = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, if touch then 0 else 1), Position = if touch then UDim2.new(1, -18, 0, 116) else UDim2.new(1, -18, 1, -14), Size = UDim2.fromOffset(330, 104) }, full)
	ui.timers = {}
	for i, row in { { "luck", rgb(120, 255, 130), 28 }, { "chest", rgb(255, 190, 70), 23 }, { "boss", rgb(255, 120, 110), 23 } } :: { { any } } do
		ui.timers[row[1]] = text(box, "", row[3], row[2], { Position = UDim2.fromOffset(0, ({ 0, 38, 70 })[i]), Size = UDim2.new(1, 0, 0, 32), TextXAlignment = Enum.TextXAlignment.Right })
	end
end

function Hud.build(actions: { [string]: (boolean?) -> () })
	local pg = player:WaitForChild("PlayerGui")
	overlay = make("ScreenGui", { Name = "DinoDunkOverlay", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 1, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, pg)
	gui = make("ScreenGui", { Name = "DinoDunkHud", ResetOnSpawn = false, DisplayOrder = 2, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, pg)
	local full = make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, gui)
	ui.full = full

	-- money and throwing power, bottom left
	local coins = make("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -14), Size = UDim2.fromOffset(300, 50), BackgroundTransparency = 1 }, full)
	local coin = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 24, 0.5, 0), Size = UDim2.fromOffset(40, 40), BackgroundColor3 = GOLD }, coins)
	round(coin, 20)
	outline(coin, 3, rgb(200, 140, 20))
	text(coin, "$", 26, WHITE, {})
	ui.coinIcon = coin
	ui.coins = text(coins, "0", 38, rgb(110, 240, 110), { Position = UDim2.fromOffset(54, 0), Size = UDim2.new(1, -54, 1, 0), TextXAlignment = Enum.TextXAlignment.Left, RichText = true })
	ui.coinBox = coins
	local power = make("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -66), Size = UDim2.fromOffset(300, 46), BackgroundTransparency = 1 }, full)
	make("TextLabel", { BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, Text = "🏀", TextSize = 34, TextColor3 = WHITE, Size = UDim2.fromOffset(48, 46) }, power)
	ui.power = text(power, "", 30, rgb(255, 110, 90), { Position = UDim2.fromOffset(54, 0), Size = UDim2.new(1, -54, 1, 0), TextXAlignment = Enum.TextXAlignment.Left })

	-- quest
	local quest = make("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 14), Size = UDim2.fromOffset(290, 84), BackgroundColor3 = rgb(150, 70, 255) }, full)
	round(quest, 16)
	outline(quest, 4)
	ui.quest = quest
	text(quest, "QUEST", 22, GOLD, { Position = UDim2.fromOffset(14, 4), Size = UDim2.new(1, -28, 0, 26), TextXAlignment = Enum.TextXAlignment.Left })
	ui.questPay = text(quest, "", 20, rgb(130, 255, 140), { Position = UDim2.fromOffset(14, 4), Size = UDim2.new(1, -28, 0, 26), TextXAlignment = Enum.TextXAlignment.Right })
	ui.questText = text(quest, "", 18, WHITE, { Position = UDim2.fromOffset(14, 31), Size = UDim2.new(1, -28, 0, 24), TextXAlignment = Enum.TextXAlignment.Left })
	local qback = make("Frame", { Position = UDim2.new(0, 14, 1, -24), Size = UDim2.new(1, -28, 0, 14), BackgroundColor3 = INK }, quest)
	round(qback, 7)
	ui.questFill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = rgb(110, 230, 110) }, qback)
	round(ui.questFill, 7)

	-- chunky side buttons
	iconButton(full, "🛒", "Shop", "B", rgb(255, 95, 85), UDim2.new(0, 18, 0.5, -170), function()
		Hud.toggle("shop")
	end)
	iconButton(full, "📖", "Index", "N", rgb(75, 150, 255), UDim2.new(0, 18, 0.5, -66), function()
		Hud.toggle("index")
	end)
	iconButton(full, "👑", "Rebirth", "G", rgb(100, 215, 90), UDim2.new(1, -106, 0.5, -170), function()
		Hud.toggle("rebirth")
	end)
	iconButton(full, "🎥", "View", "V", rgb(255, 165, 50), UDim2.new(1, -106, 0.5, -66), function()
		actions.view()
	end)
	buildHotbar(full)
	buildTimers(full)

	-- ammo
	local ammo = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -104), Size = UDim2.fromOffset(400, 58), BackgroundTransparency = 1 }, full)
	ui.ballName = text(ammo, "", 20, WHITE, { Size = UDim2.new(1, 0, 0, 24) })
	ui.ammoIcons = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 29), Size = UDim2.new(1, 0, 0, 28) }, ammo)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }, ui.ammoIcons)

	-- combo
	local combo = make("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -140, 0.4, 0), Size = UDim2.fromOffset(210, 90), BackgroundTransparency = 1, Rotation = 5, Visible = false }, full)
	ui.combo = combo
	ui.comboText = text(combo, "", 40, GOLD, { Size = UDim2.new(1, 0, 0, 60) })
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
	text(boss, "MEGA REX", 22, WHITE, { ZIndex = 3 })

	ui.windows = {}
	ui.feed = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.57), Size = UDim2.fromOffset(600, 150) }, full)
	make("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, ui.feed)
	ui.banners = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 56), Size = UDim2.fromOffset(900, 200) }, gui)
	make("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, ui.banners)

	buildFocus()
	buildCrosshair()
	buildShop()
	buildIndex()
	buildRebirth()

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
		touch("THROW", rgb(255, 85, 85), -230, -150, 96, "fire")
		touch("AIM", rgb(90, 180, 255), -130, -240, 82, "focusToggle")
		touch("GRAB", rgb(255, 180, 60), -235, -255, 68, "reload")
	else
		local hint = text(full, "Click: throw    Right-click: aim    Shift: steady    R: grab balls    F: finger spin    C: chest", 17, WHITE,
			{ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -168), Size = UDim2.fromOffset(900, 24) })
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

	for _, attr in { "Pets", "Boost" } do
		player:GetAttributeChangedSignal(attr):Connect(Hud.refreshPets)
	end
	player:GetAttributeChangedSignal("Index"):Connect(function()
		if openWindow == "index" then
			Hud.refreshIndex()
		end
	end)
	for _, attr in { "Coins", "Owned", "Ball" } do
		player:GetAttributeChangedSignal(attr):Connect(Hud.refreshShop)
	end
	for _, attr in { "QuestSpecies", "QuestGoal", "QuestProgress" } do
		player:GetAttributeChangedSignal(attr):Connect(Hud.refreshQuest)
	end
	Hud.refreshShop()
	Hud.refreshQuest()
	Hud.refreshPets()
	Hud.title()
end

-- ------------------------------------------------------------------ updates
function Hud.title()
	local holder = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.fromOffset(900, 130) }, overlay)
	make("UIScale", { Scale = ui.fit or 1 }, holder)
	local word = "DINO DUNK"
	local colors = { rgb(255, 90, 90), rgb(255, 170, 60), rgb(255, 225, 80), rgb(110, 225, 110), rgb(90, 185, 255), rgb(200, 120, 255) }
	for i = 1, #word do
		local ch = text(holder, string.sub(word, i, i), 92, colors[i % 6 + 1], { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 450 + (i - 5) * 72, 0, -400), Size = UDim2.fromOffset(80, 110), Rotation = math.random(-40, 40) })
		task.delay(0.4 + i * 0.07, function()
			tween(ch, 0.8, { Position = UDim2.new(0, 450 + (i - 5) * 72, 0.5, 0), Rotation = math.random(-6, 6) }, Enum.EasingStyle.Bounce)
			task.wait(3)
			tween(ch, 0.45, { Position = UDim2.new(0, 450 + (i - 5) * 72, 0, -500), Rotation = math.random(-60, 60) }, Back, In)
		end)
	end
	task.delay(6, function()
		holder:Destroy()
	end)
end

function Hud.refreshShop()
	local coins = player:GetAttribute("Coins") :: number or 0
	local owned = "," .. (player:GetAttribute("Owned") :: string or "") .. ","
	local current = Config.BallById[player:GetAttribute("Ball") :: string? or "Street"] or Config.Balls[1]
	ui.power.Text = "Power " .. current.damage
	local cost = Config.rebirthCost(player:GetAttribute("Rebirths") :: number? or 0)
	local now, step = player:GetAttribute("Boost") :: number? or 1, Config.RebirthBonus
	ui.rebirthText.Text = string.format("Start over with 0 coins, no dinos and the Street Ball, but earn more FOREVER!\n\nMoney boost: x%.1f  >  x%.1f", now, now + step)
	ui.rebirthButton.Text = "REBIRTH  $" .. Util.short(cost)
	ui.rebirthButton.BackgroundColor3 = if coins >= cost then rgb(100, 215, 90) else rgb(150, 145, 170)
	for _, ball in Config.Balls do
		local c = ui.cards[ball.id]
		if player:GetAttribute("Ball") == ball.id then
			c.buy.Text, c.buy.BackgroundColor3 = "EQUIPPED", rgb(150, 145, 170)
		elseif string.find(owned, "," .. ball.id .. ",", 1, true) then
			c.buy.Text, c.buy.BackgroundColor3 = "EQUIP", rgb(90, 180, 255)
		else
			c.buy.Text = "$" .. Util.short(ball.price)
			c.buy.BackgroundColor3 = if coins >= ball.price then rgb(100, 215, 90) else rgb(235, 110, 110)
		end
	end
end

function Hud.refreshQuest()
	local species = player:GetAttribute("QuestSpecies") :: string?
	if not species then
		return
	end
	local goal, progress = player:GetAttribute("QuestGoal") :: number or 1, player:GetAttribute("QuestProgress") :: number or 0
	ui.questText.Text = string.format("Dunk on %s  %d/%d", Dinos.Species[species].name, progress, goal)
	ui.questPay.Text = "$" .. Util.short(player:GetAttribute("QuestReward") :: number? or 0)
	tween(ui.questFill, 0.4, { Size = UDim2.fromScale(progress / goal, 1) }, Back)
	punch(ui.quest, 1.12)
end

function Hud.refreshPets()
	local pets = {}
	local power = player:GetAttribute("Boost") :: number? or 1
	for entry in string.gmatch(player:GetAttribute("Pets") :: string? or "", "[^,]+") do
		local species, mutation = string.match(entry, "^(%w+):(%w*)$")
		local def = species and Dinos.Species[species]
		if def then
			local m = Config.MutationById[mutation :: string]
			table.insert(pets, { key = entry, species = species :: string, mutation = mutation :: string, def = def, m = m, income = def.income * (if m then m.mult else 1) * power })
		end
	end
	table.sort(pets, function(a: any, b: any)
		return a.income > b.income
	end)
	for i, s in ui.slots do
		local pet = pets[i]
		local key = if pet then pet.key else ""
		if s.key ~= key then
			s.key = key
			s.pic:ClearAllChildren()
			if pet then
				portrait(s.pic, pet.species, pet.mutation, false, 3)
				punch(s.slot, 1.25)
			end
		end
		s.pay.Text = if pet then "$" .. Util.short(pet.income) .. "/s" else ""
		s.kind.Text = if pet and pet.m then string.upper(pet.mutation) else ""
		if pet then
			local color = if pet.m then pet.m.color else Config.RarityColors[pet.def.rarity]
			s.kind.TextColor3 = color
			s.edge.Color = color
			s.slot.BackgroundColor3 = color:Lerp(INK, 0.55)
		else
			s.edge.Color = rgb(70, 64, 92)
			s.slot.BackgroundColor3 = INK
		end
	end
end

-- Cards are only built the first time you look, and redrawn when you find something new.
function Hud.refreshIndex()
	local found = "," .. (player:GetAttribute("Index") :: string? or "") .. ","
	local list: { any } = {}
	for id, def in Dinos.Species do
		if def.rarity ~= "Boss" then
			table.insert(list, { id = id, def = def })
		end
	end
	table.sort(list, function(a: any, b: any)
		return a.def.income < b.def.income
	end)
	local have = 0
	for i, entry in list do
		local known = string.find(found, "," .. entry.id .. ",", 1, true) ~= nil
		if known then
			have += 1
		end
		local old = ui.indexCards[entry.id]
		if not old or old.known ~= known then
			if old then
				old.card:Destroy()
			end
			local color = Config.RarityColors[entry.def.rarity]
			local card = make("Frame", { Position = UDim2.fromOffset(14 + ((i - 1) % 6) * 157, 14 + ((i - 1) // 6) * 176), Size = UDim2.fromOffset(146, 164), BackgroundColor3 = if known then color:Lerp(rgb(60, 50, 110), 0.45) else rgb(58, 50, 104), ZIndex = 23 }, ui.indexList)
			round(card, 14)
			outline(card, 3)
			local pic = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(6, 4), Size = UDim2.new(1, -12, 0, 100), ZIndex = 23 }, card)
			portrait(pic, entry.id, "", not known, 24)
			text(card, if known then entry.def.name else "???", 16, WHITE, { Position = UDim2.fromOffset(2, 104), Size = UDim2.new(1, -4, 0, 20), ZIndex = 25 })
			text(card, "Zone " .. entry.def.zone .. "  " .. entry.def.rarity, 13, color, { Position = UDim2.fromOffset(2, 123), Size = UDim2.new(1, -4, 0, 18), ZIndex = 25 })
			text(card, "$" .. Util.short(entry.def.income) .. "/s", 16, rgb(130, 255, 140), { Position = UDim2.fromOffset(2, 140), Size = UDim2.new(1, -4, 0, 20), ZIndex = 25 })
			ui.indexCards[entry.id] = { card = card, known = known }
		end
	end
	ui.found.Text = string.format("Found %d / %d", have, #list)
	ui.indexList.CanvasSize = UDim2.fromOffset(0, 14 + math.ceil(#list / 6) * 176)
end

local function setWindow(name: string, value: boolean)
	local w = ui.windows[name]
	if value then
		w.shade.Visible = true
		tween(w.shade, 0.25, { BackgroundTransparency = 0.45 })
		local view = workspace.CurrentCamera.ViewportSize
		tween(w.scale, 0.4, { Scale = math.min(1.1, view.X / (w.width + 60), view.Y / (w.height + 60)) }, Back)
	else
		tween(w.shade, 0.2, { BackgroundTransparency = 1 })
		tween(w.scale, 0.22, { Scale = 0 }, Back, In)
		task.delay(0.24, function()
			if openWindow ~= name then
				w.shade.Visible = false
			end
		end)
	end
end

function Hud.toggle(name: string, open: boolean?)
	local value = if open == nil then openWindow ~= name else open
	if value == (openWindow == name) then
		return
	end
	if openWindow and openWindow ~= name then
		setWindow(openWindow :: string, false)
	end
	openWindow = if value then name else nil
	Hud.shopOpen = value
	if value and name == "shop" then
		-- cards hop in one after another
		for i, ball in Config.Balls do
			local card = ui.cards[ball.id].card
			local home = UDim2.fromOffset(21 + (i - 1) * CARD_STEP, CARD_TOP)
			card.Position = home + UDim2.fromOffset(0, 420)
			task.delay(0.05 + i * 0.06, function()
				tween(card, 0.45, { Position = home }, Back)
			end)
		end
	elseif value and name == "index" then
		Hud.refreshIndex()
	end
	setWindow(name, value)
	Sound.play("whoosh")
	if Hud.onShopToggle then
		Hud.onShopToggle(value)
	end
end

function Hud.toggleShop(open: boolean?)
	Hud.toggle("shop", open)
end

function Hud.setAmmo(ammo: number, ball: Config.Ball, reloading: boolean)
	ui.ballName.Text = if reloading then "GRABBING BALLS..." else ball.name
	local icons = ui.ammoIcons
	local have = {}
	for _, child in icons:GetChildren() do
		if child:IsA("Frame") then
			if child.LayoutOrder > ball.mag then
				child:Destroy()
			else
				have[child.LayoutOrder] = child
			end
		end
	end
	for i = 1, ball.mag do
		local b = have[i]
		if not b then
			b = make("Frame", { LayoutOrder = i, Size = UDim2.fromOffset(24, 24) }, icons)
			round(b, 12)
			outline(b, 3)
			for _, size in { UDim2.new(1, 0, 0, 2), UDim2.new(0, 2, 1, 0) } do -- ball lines
				make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = size, BackgroundColor3 = INK, BorderSizePixel = 0 }, b)
			end
		end
		local full = i <= ammo
		if b:GetAttribute("Full") ~= full then
			b:SetAttribute("Full", full)
			tween(b, 0.18, { BackgroundTransparency = if full then 0 else 0.75 })
			punch(b, if full then 0.4 else 1.5)
		end
		b.BackgroundColor3 = ball.tracer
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
	ui.comboText.Text = "ON FIRE x" .. n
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

function Hud.step(dt: number, focus: number)
	local coins = player:GetAttribute("Coins") :: number or 0
	if math.floor(shownCoins + 0.5) ~= coins then
		local gap = coins - shownCoins
		shownCoins = if math.abs(gap) < 1 then coins else shownCoins + gap * Util.damp(7, dt)
		ui.coins.Text = "$" .. Util.short(shownCoins + 0.5)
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
	local clock = workspace:GetServerTimeNow()
	if clock > nextTimers then
		nextTimers = clock + 0.25
		local luck = (workspace:GetAttribute("LuckUntil") :: number? or 0) - clock
		local chest = (player:GetAttribute("ChestAt") :: number? or 0) - clock
		local boss = (workspace:GetAttribute("BossAt") :: number? or clock) - clock
		local income = player:GetAttribute("Income") :: number? or 0
		ui.timers.luck.Text = if luck > 0 then "🍀 5X LUCK " .. Util.clock(luck) else "+$" .. Util.short(income) .. "/s"
		ui.timers.chest.Text = if chest > 0 then "🎁 CHEST IN " .. Util.clock(chest) else (if UserInputService.TouchEnabled then "🎁 CHEST READY!" else "🎁 CHEST READY! [C]")
		ui.timers.boss.Text = if ui.boss.Visible then "🦖 MEGA REX IS HERE!" else "🦖 MEGA REX IN " .. Util.clock(boss)
	end
	if openWindow == "shop" then
		local t = os.clock()
		for i, ball in Config.Balls do
			local c = ui.cards[ball.id]
			BallModel.pose(c.pose, t + i, t * 1.2)
			Rig.solve(c.rig, CFrame.identity, c.pose, c.cframes)
			for k, part in c.parts do
				part.CFrame = c.cframes[k]
			end
			local a = 0.6 + math.sin(t * 0.7 + i) * 0.3
			c.camera.CFrame = CFrame.lookAt(Vector3.new(math.sin(a) * 9.6, 2.6, math.cos(a) * 9.6), Vector3.new(0, 0.1, 0))
		end
	end
	local focused = focus > 0.5 and not ui.cinema
	ui.focus.Visible = focused
	ui.focusScale.Scale = 1 + (1 - focus) * 1.8
	ui.crosshair.Visible = not focused and not ui.cinema and not Hud.shopOpen and not Hud.overhead
end

return Hud
