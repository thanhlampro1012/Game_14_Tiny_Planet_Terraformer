--!strict
-- src/client/HudController.luau
-- HUD song ngữ PC & Mobile (Pha 4.1): bố cục do HudLayout tính — 2 hàng nút Đào/Xây/Bán + Nhà/Chợ/Solaria/Bạn bè
-- vừa khít màn 320–392px, thanh Terraform 4 chỉ số, bảng Xây (5 công trình + tái chế), bảng Bạn bè (ghé thăm + ♥),
-- Cửa hàng (quà ngày, nhiệm vụ, nâng cấp, 4 skin hành tinh, Robux, thành tựu, mã quà) và hiệu ứng FxCue.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildingModels = require(Shared:WaitForChild("BuildingModels"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local GameTypes = require(Shared:WaitForChild("GameTypes"))
local Localization = require(Shared:WaitForChild("Localization"))
local MonetizationConfig = require(Shared:WaitForChild("MonetizationConfig"))
local WorldData = require(Shared:WaitForChild("WorldData"))

local Effects = require(script.Parent:WaitForChild("EffectsAndAudioController"))
local HudLayout = require(script.Parent:WaitForChild("HudLayout"))
local SphereWalkController = require(script.Parent:WaitForChild("SphereWalkController"))
local WaypointController = require(script.Parent:WaitForChild("WaypointController"))
local WorldFx = require(script.Parent:WaitForChild("WorldFxController"))

type StatePayload = GameTypes.StatePayload
type FxCue = GameTypes.FxCue
type Lang = Localization.Lang
type Rect = HudLayout.Rect

export type ClientRemotes = {
	mineResource: RemoteEvent,
	buildStructure: RemoteEvent,
	tradeAction: RemoteEvent,
	flyTo: RemoteEvent,
	likePlanet: RemoteEvent,
	shopAction: RemoteEvent,
	monetizeRequest: RemoteEvent,
	setLanguage: RemoteEvent,
	stateSync: RemoteEvent,
	toastNotify: RemoteEvent,
	fxCue: RemoteEvent,
}

local HudController = {}

-- Bảng màu "Deep Space": chữ sáng trên nền tối đủ tương phản (≥ 4.5:1)
local COL = {
	panel = Color3.fromRGB(15, 23, 42),
	panel2 = Color3.fromRGB(30, 41, 59),
	ink = Color3.fromRGB(2, 6, 23),
	gold = Color3.fromRGB(250, 204, 21),
	white = Color3.fromRGB(248, 250, 252),
	muted = Color3.fromRGB(203, 213, 225),
	cyan = Color3.fromRGB(14, 116, 144),
	sky = Color3.fromRGB(125, 211, 252),
	amber = Color3.fromRGB(180, 83, 9),
	purple = Color3.fromRGB(109, 40, 217),
	green = Color3.fromRGB(21, 128, 61),
	lime = Color3.fromRGB(74, 222, 128),
	blue = Color3.fromRGB(29, 78, 216),
	red = Color3.fromRGB(185, 28, 28),
	pink = Color3.fromRGB(190, 24, 93),
	slate = Color3.fromRGB(51, 65, 85),
	teal = Color3.fromRGB(15, 118, 110),
	gray = Color3.fromRGB(71, 85, 105),
}

local function corner(p: GuiObject, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = p
end

local function stroke(p: GuiObject, col: Color3, thick: number)
	local s = Instance.new("UIStroke")
	s.Color = col
	s.Thickness = thick
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = p
end

local function textLimit(obj: GuiObject, minSz: number, maxSz: number)
	local tc = Instance.new("UITextSizeConstraint")
	tc.MinTextSize = minSz
	tc.MaxTextSize = maxSz
	tc.Parent = obj
end

local function place(obj: GuiObject, r: Rect)
	obj.Position = UDim2.fromOffset(r.x, r.y)
	obj.Size = UDim2.fromOffset(r.w, r.h)
	obj.Visible = r.h > 0 and r.w > 0
end

local function mkLabel(parent: Instance, name: string, color: Color3, font: Enum.Font, maxSz: number): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.TextColor3 = color
	l.Font = font
	l.TextScaled = true
	l.Text = ""
	l.Parent = parent
	textLimit(l, 9, maxSz)
	return l
end

local MAT_MAP: { [string]: Enum.Material } = {
	Slate = Enum.Material.Slate,
	Ice = Enum.Material.Ice,
	Glass = Enum.Material.Glass,
	Foil = Enum.Material.Foil,
	DiamondPlate = Enum.Material.DiamondPlate,
	Metal = Enum.Material.Metal,
	Neon = Enum.Material.Neon,
	Concrete = Enum.Material.Concrete,
	Wood = Enum.Material.Wood,
	Grass = Enum.Material.Grass,
	SmoothPlastic = Enum.Material.SmoothPlastic,
}

local SHAPE_MAP: { [string]: Enum.PartType } = {
	Block = Enum.PartType.Block,
	Ball = Enum.PartType.Ball,
	Cylinder = Enum.PartType.Cylinder,
}

local function addGradient(obj: GuiObject, topCol: Color3, botCol: Color3)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(topCol, botCol)
	g.Parent = obj
end

local function mkBtn(parent: Instance, name: string, bg: Color3, maxSz: number): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.BackgroundColor3 = bg
	b.TextColor3 = COL.white
	b.Font = Enum.Font.GothamBold
	b.TextScaled = true
	b.AutoButtonColor = false
	b.Text = ""
	b.Parent = parent
	corner(b, 10)
	textLimit(b, 10, maxSz)

	local bStroke = Instance.new("UIStroke")
	bStroke.Color = Color3.fromRGB(255, 255, 255)
	bStroke.Transparency = 0.8
	bStroke.Thickness = 1.2
	bStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	bStroke.Parent = b

	local uScale = Instance.new("UIScale")
	uScale.Name = "BtnScale"
	uScale.Scale = 1
	uScale.Parent = b

	local function tweenScale(target: number, dur: number)
		if Effects.isReduceMotion() then
			uScale.Scale = 1
			return
		end
		TweenService:Create(uScale, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = target }):Play()
	end
	b.MouseEnter:Connect(function()
		bStroke.Transparency = 0.45
	end)
	b.MouseLeave:Connect(function()
		bStroke.Transparency = 0.8
		tweenScale(1, 0.12)
	end)
	b.MouseButton1Down:Connect(function()
		tweenScale(0.94, 0.07)
	end)
	b.MouseButton1Up:Connect(function()
		tweenScale(1, 0.12)
	end)
	return b
end

local function mkPlanetSkinViewport(parent: Instance, skin: GameConfig.SkinSpec): (ViewportFrame, Model)
	local baseCol = Color3.fromRGB(skin.color[1], skin.color[2], skin.color[3])
	local vp = Instance.new("ViewportFrame")
	vp.Name = "Preview3D"
	vp.Size = UDim2.fromOffset(48, 42)
	vp.BackgroundColor3 = Color3.fromRGB(6, 12, 28)
	vp.Ambient = Color3.fromRGB(205, 215, 240)
	vp.LightColor = Color3.fromRGB(255, 250, 235)
	vp.LightDirection = Vector3.new(-1, -1, -1)
	vp.BorderSizePixel = 0
	vp.Parent = parent
	corner(vp, 8)
	stroke(vp, baseCol, 1.4)

	local wm = Instance.new("WorldModel")
	wm.Parent = vp
	local model = Instance.new("Model")
	model.Name = "PlanetPreview"

	local core = Instance.new("Part")
	core.Name = "Core"
	core.Shape = Enum.PartType.Ball
	core.Size = Vector3.new(2.6, 2.6, 2.6)
	core.Color = baseCol
	core.Material = MAT_MAP[skin.material] or Enum.Material.Slate
	core.Anchored = true
	core.CanCollide = false
	core.CFrame = CFrame.new(0, 0, 0)
	core.Parent = model

	local atmo = Instance.new("Part")
	atmo.Name = "Atmo"
	atmo.Shape = Enum.PartType.Ball
	atmo.Size = Vector3.new(3.1, 3.1, 3.1)
	atmo.Color = if skin.id == "galaxy" then Color3.fromRGB(168, 85, 247) else COL.sky
	atmo.Material = Enum.Material.Glass
	atmo.Transparency = 0.72
	atmo.Anchored = true
	atmo.CanCollide = false
	atmo.CFrame = CFrame.new(0, 0, 0)
	atmo.Parent = model

	if skin.id == "galaxy" then
		local ring = Instance.new("Part")
		ring.Name = "AuroraRing"
		ring.Shape = Enum.PartType.Cylinder
		ring.Size = Vector3.new(0.14, 4.1, 4.1)
		ring.Color = Color3.fromRGB(56, 189, 248)
		ring.Material = Enum.Material.Neon
		ring.Transparency = 0.25
		ring.Anchored = true
		ring.CanCollide = false
		ring.CFrame = CFrame.Angles(math.rad(18), 0, math.rad(72))
		ring.Parent = model
	end
	model.PrimaryPart = core
	model.Parent = wm

	local cam = Instance.new("Camera")
	cam.FieldOfView = 42
	cam.CFrame = CFrame.lookAt(Vector3.new(0, 1.3, 4.8), Vector3.zero)
	cam.Parent = vp
	vp.CurrentCamera = cam
	return vp, model
end

local function mkBuildingViewport(parent: Instance, buildingId: string): (ViewportFrame, Model)
	local defs: { BuildingModels.PartDef } = BuildingModels[buildingId] or {}
	local accent = COL.sky
	for _, d in ipairs(defs) do
		if d.n == "PanelGrid" or d.n == "WaterCap" or d.n == "Leaves" or d.n == "Body" or d.n == "Orb" then
			accent = Color3.fromRGB(d.col[1], d.col[2], d.col[3])
			break
		end
	end
	local vp = Instance.new("ViewportFrame")
	vp.Name = "Preview3D"
	vp.Size = UDim2.fromOffset(48, 48)
	vp.BackgroundColor3 = Color3.fromRGB(6, 12, 28)
	vp.Ambient = Color3.fromRGB(210, 220, 240)
	vp.LightColor = Color3.fromRGB(255, 250, 235)
	vp.LightDirection = Vector3.new(-1, -1, -1)
	vp.BorderSizePixel = 0
	vp.Parent = parent
	corner(vp, 8)
	stroke(vp, accent, 1.4)

	local wm = Instance.new("WorldModel")
	wm.Parent = vp
	local model = Instance.new("Model")
	model.Name = "BuildingPreview"

	local pivot = Instance.new("Part")
	pivot.Name = "Pivot"
	pivot.Size = Vector3.new(0.2, 0.2, 0.2)
	pivot.Transparency = 1
	pivot.Anchored = true
	pivot.CanCollide = false
	pivot.CFrame = CFrame.new(0, 2, 0)
	pivot.Parent = model

	for _, d in ipairs(defs) do
		local p = Instance.new("Part")
		p.Name = d.n
		p.Shape = SHAPE_MAP[d.sh] or Enum.PartType.Block
		p.Size = Vector3.new(d.s[1], d.s[2], d.s[3])
		p.Color = Color3.fromRGB(d.col[1], d.col[2], d.col[3])
		p.Material = MAT_MAP[d.m] or Enum.Material.SmoothPlastic
		p.Transparency = d.t
		p.Anchored = true
		p.CanCollide = false
		p.CFrame = CFrame.new(d.o[1], d.o[2], d.o[3]) * CFrame.Angles(math.rad(d.r[1]), math.rad(d.r[2]), math.rad(d.r[3]))
		p.Parent = model
	end
	model.PrimaryPart = pivot
	model.Parent = wm

	local cam = Instance.new("Camera")
	cam.FieldOfView = 42
	cam.CFrame = CFrame.lookAt(Vector3.new(5.8, 4.6, 6.2), Vector3.new(0, 2.0, 0))
	cam.Parent = vp
	vp.CurrentCamera = cam
	return vp, model
end

local function rowFrame(parent: Instance, order: number, height: number): Frame
	local f = Instance.new("Frame")
	f.Name = "Row" .. tostring(order)
	f.LayoutOrder = order
	f.Size = UDim2.new(1, -6, 0, height)
	f.BackgroundColor3 = COL.panel2
	f.Parent = parent
	corner(f, 10)
	return f
end

type Row = { frame: Frame, label: TextLabel, button: TextButton }

local function mkRow(parent: Instance, order: number, btnColor: Color3, height: number?): Row
	local h = height or 48
	local f = rowFrame(parent, order, h)
	local l = mkLabel(f, "Label", COL.white, Enum.Font.GothamMedium, 14)
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Position = UDim2.new(0, 10, 0, 4)
	l.Size = UDim2.new(0.62, -12, 1, -8)
	local b = mkBtn(f, "Action", btnColor, 14)
	b.AnchorPoint = Vector2.new(1, 0.5)
	b.Position = UDim2.new(1, -4, 0.5, 0)
	b.Size = UDim2.new(0.38, -4, 0, 44)
	return { frame = f, label = l, button = b }
end

type FriendRow = { frame: Frame, label: TextLabel, visit: TextButton, like: TextButton, userId: number, slot: number }

local function mkHeader(parent: Instance, order: number): TextLabel
	local l = mkLabel(parent, "Header" .. tostring(order), COL.gold, Enum.Font.GothamBold, 15)
	l.LayoutOrder = order
	l.Size = UDim2.new(1, -6, 0, 26)
	l.TextXAlignment = Enum.TextXAlignment.Left
	return l
end

local function nameOf(lang: Lang, en: string, vi: string): string
	return if lang == "vi" then vi else en
end

local function stripKey(s: string): string
	return (string.gsub(s, "%s*%[[^%]]*%]", ""))
end

function HudController.init(remotes: ClientRemotes)
	local plr = Players.LocalPlayer
	local lang: Lang = Localization.detectLang(plr.LocaleId)
	remotes.setLanguage:FireServer(lang)
	local T = function(key: string): string
		return Localization.t(lang, key)
	end
	local F = function(key: string, args: { string | number }): string
		return Localization.fmt(lang, key, args)
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "TinyPlanetHUD"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = plr:WaitForChild("PlayerGui")
	Effects.init(gui)

	-- ===== Thanh trên =====
	local top = Instance.new("Frame")
	top.Name = "TopBar"
	top.BackgroundColor3 = COL.panel
	top.BackgroundTransparency = 0.12
	top.Parent = gui
	corner(top, 12)
	stroke(top, COL.sky, 2)
	addGradient(top, Color3.fromRGB(22, 34, 60), Color3.fromRGB(9, 15, 30))

	local lblStatus = mkLabel(top, "Status", COL.sky, Enum.Font.GothamBold, 15)
	lblStatus.TextXAlignment = Enum.TextXAlignment.Left
	local lblRes = mkLabel(top, "Resources", COL.gold, Enum.Font.GothamBold, 15)
	lblRes.TextXAlignment = Enum.TextXAlignment.Right
	local btnLang = mkBtn(top, "LangBtn", COL.slate, 14)
	local btnSettings = mkBtn(top, "SettingsBtn", COL.slate, 16)
	local btnPhoto = mkBtn(top, "PhotoBtn", COL.slate, 13)
	local btnHelp = mkBtn(top, "HelpBtn", COL.gray, 16)
	local btnShop = mkBtn(top, "ShopBtn", COL.green, 15)
	local topBtns = { btnLang, btnSettings, btnPhoto, btnHelp, btnShop }

	local shopDot = Instance.new("Frame")
	shopDot.Name = "RedDot"
	shopDot.AnchorPoint = Vector2.new(1, 0)
	shopDot.Position = UDim2.new(1, -3, 0, 3)
	shopDot.Size = UDim2.fromOffset(10, 10)
	shopDot.BackgroundColor3 = Color3.fromRGB(239, 68, 68)
	shopDot.BorderSizePixel = 0
	shopDot.Visible = false
	shopDot.ZIndex = 12
	shopDot.Parent = btnShop
	corner(shopDot, 99)
	stroke(shopDot, COL.white, 1.2)

	local btnExitPhoto = mkBtn(gui, "ExitPhotoBtn", COL.panel, 13)
	btnExitPhoto.AnchorPoint = Vector2.new(1, 0)
	btnExitPhoto.Position = UDim2.new(1, -12, 0, 14)
	btnExitPhoto.Size = UDim2.fromOffset(92, 44)
	btnExitPhoto.BackgroundTransparency = 0.35
	btnExitPhoto.Visible = false
	btnExitPhoto.ZIndex = 30
	stroke(btnExitPhoto, COL.sky, 1.5)

	-- ===== Thanh Terraform =====
	local terraBg = Instance.new("Frame")
	terraBg.Name = "TerraformBar"
	terraBg.BackgroundColor3 = COL.panel
	terraBg.BackgroundTransparency = 0.1
	terraBg.Parent = gui
	corner(terraBg, 9)
	local terraFill = Instance.new("Frame")
	terraFill.Name = "Fill"
	terraFill.BackgroundColor3 = COL.green
	terraFill.Size = UDim2.fromScale(0, 1)
	terraFill.Parent = terraBg
	corner(terraFill, 9)
	local terraLbl = mkLabel(terraBg, "Label", COL.white, Enum.Font.GothamBold, 13)
	terraLbl.Size = UDim2.fromScale(1, 1)
	terraLbl.ZIndex = 2

	local banner = mkLabel(gui, "Banner", Color3.fromRGB(254, 240, 138), Enum.Font.GothamMedium, 14)
	banner.BackgroundColor3 = COL.panel
	banner.BackgroundTransparency = 0.2
	corner(banner, 8)

	local toast = mkLabel(gui, "Toast", COL.white, Enum.Font.GothamBold, 14)
	toast.BackgroundColor3 = COL.green
	toast.ZIndex = 5
	corner(toast, 8)
	local toastVisible = false

	local bigTitle = mkLabel(gui, "BigTitle", COL.gold, Enum.Font.FredokaOne, 52)
	bigTitle.AnchorPoint = Vector2.new(0.5, 0.5)
	bigTitle.Position = UDim2.fromScale(0.5, 0.36)
	bigTitle.Size = UDim2.new(0.9, 0, 0, 68)
	bigTitle.TextStrokeTransparency = 1
	bigTitle.TextTransparency = 1
	bigTitle.TextStrokeColor3 = COL.ink
	bigTitle.ZIndex = 6

	-- Hàng đợi toast: nhiều thông báo liên tiếp (bay tới + thưởng + thành tựu) hiện lần lượt, không đè nhau
	type ToastItem = { msg: string, color: Color3 }
	local toastQueue: { ToastItem } = {}
	local toastBusy = false
	local compactNow = false
	local inTitle = true
	local photoMode = false
	local profileLoaded = false
	local titleAngle = 0.3
	local titleOpenedAt = os.clock()
	local bannerText = ""
	-- Màn rất thấp (compact) không có chỗ cho banner: khi rảnh, khe toast hiện gợi ý thay banner
	local function idleToast()
		if inTitle or photoMode then
			toastVisible = false
			toast.Visible = false
			return
		end
		if compactNow and bannerText ~= "" then
			toast.Text = bannerText
			toast.BackgroundColor3 = COL.panel
			toastVisible = true
		else
			toastVisible = false
		end
		toast.Visible = toastVisible
	end
	local function pumpToast()
		if toastBusy then
			return
		end
		local item = table.remove(toastQueue, 1)
		if not item then
			idleToast()
			return
		end
		toastBusy = true
		toast.Text = item.msg
		toast.BackgroundColor3 = item.color
		toastVisible = true
		toast.Visible = true
		task.delay(if #toastQueue > 0 then 1.5 else 2.6, function()
			toastBusy = false
			pumpToast()
		end)
	end
	local function showToast(msg: string, color: Color3)
		local last = toastQueue[#toastQueue]
		if (last and last.msg == msg) or (toastBusy and toast.Text == msg and #toastQueue == 0) then
			return -- bỏ trùng lặp liên tiếp
		end
		table.insert(toastQueue, { msg = msg, color = color })
		while #toastQueue > 4 do
			table.remove(toastQueue, 1)
		end
		pumpToast()
	end

	local function showBigTitle(msg: string)
		bigTitle.Text = msg
		bigTitle.TextTransparency = 0
		bigTitle.TextStrokeTransparency = 0.2
		TweenService:Create(
			bigTitle,
			TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 1.8),
			{ TextTransparency = 1, TextStrokeTransparency = 1 }
		):Play()
	end

	-- ===== 2 hàng nút hành động =====
	type ActionBtn = { btn: TextButton, cdFill: Frame, cd: TextLabel, key: string, color: Color3 }
	local function mkAction(name: string, key: string, color: Color3): ActionBtn
		local b = mkBtn(gui, name, color, 16)
		b.ClipsDescendants = true
		stroke(b, COL.sky, 1.5)
		local cdFill = Instance.new("Frame")
		cdFill.Name = "CdFill"
		cdFill.AnchorPoint = Vector2.new(0, 1)
		cdFill.Position = UDim2.new(0, 0, 1, 0)
		cdFill.Size = UDim2.new(1, 0, 0, 0)
		cdFill.BackgroundColor3 = COL.ink
		cdFill.BackgroundTransparency = 0.52
		cdFill.BorderSizePixel = 0
		cdFill.Visible = false
		cdFill.ZIndex = 1
		cdFill.Parent = b
		corner(cdFill, 10)
		local cd = mkLabel(b, "Cooldown", COL.white, Enum.Font.GothamBold, 18)
		cd.Size = UDim2.fromScale(1, 1)
		cd.BackgroundColor3 = COL.ink
		cd.BackgroundTransparency = 0.55
		cd.ZIndex = 2
		cd.Visible = false
		corner(cd, 10)
		return { btn = b, cdFill = cdFill, cd = cd, key = key, color = color }
	end
	local rowA: { ActionBtn } = {
		mkAction("MineBtn", "btn_mine", COL.amber),
		mkAction("BuildBtn", "btn_build", COL.green),
		mkAction("SellBtn", "btn_trade", COL.purple),
	}
	local rowB: { ActionBtn } = {
		mkAction("HomeBtn", "btn_home", COL.teal),
		mkAction("HubBtn", "btn_hub", COL.cyan),
		mkAction("SolariaBtn", "btn_solaria", COL.blue),
		mkAction("FriendsBtn", "btn_friends", COL.pink),
	}

	-- ===== Modal dùng chung =====
	local modal = Instance.new("Frame")
	modal.Name = "Modal"
	modal.BackgroundColor3 = COL.panel
	modal.BackgroundTransparency = 0.1
	modal.ZIndex = 10
	modal.Parent = gui
	corner(modal, 14)
	stroke(modal, COL.sky, 2)
	addGradient(modal, Color3.fromRGB(22, 34, 60), Color3.fromRGB(9, 15, 30))
	local modalOpen = false

	local modalTitle = mkLabel(modal, "Title", COL.gold, Enum.Font.GothamBold, 18)
	modalTitle.TextXAlignment = Enum.TextXAlignment.Left
	modalTitle.Position = UDim2.fromOffset(14, 8)
	modalTitle.Size = UDim2.new(1, -120, 0, 30)
	local btnClose = mkBtn(modal, "Close", COL.red, 14)
	btnClose.AnchorPoint = Vector2.new(1, 0)
	btnClose.Position = UDim2.new(1, -8, 0, 6)
	btnClose.Size = UDim2.fromOffset(92, 44)

	local tabBar = Instance.new("Frame")
	tabBar.Name = "ShopTabBar"
	tabBar.Position = UDim2.fromOffset(10, 54)
	tabBar.Size = UDim2.new(1, -20, 0, 40)
	tabBar.BackgroundTransparency = 1
	tabBar.Visible = false
	tabBar.Parent = modal

	local btnTabGifts = mkBtn(tabBar, "TabGifts", COL.purple, 12)
	btnTabGifts.Position = UDim2.new(0, 0, 0, 0)
	btnTabGifts.Size = UDim2.new(0.24, 0, 1, 0)
	local btnTabUpg = mkBtn(tabBar, "TabUpg", COL.slate, 12)
	btnTabUpg.Position = UDim2.new(0.253, 0, 0, 0)
	btnTabUpg.Size = UDim2.new(0.24, 0, 1, 0)
	local btnTabSkins = mkBtn(tabBar, "TabSkins", COL.slate, 12)
	btnTabSkins.Position = UDim2.new(0.506, 0, 0, 0)
	btnTabSkins.Size = UDim2.new(0.24, 0, 1, 0)
	local btnTabStore = mkBtn(tabBar, "TabStore", COL.slate, 12)
	btnTabStore.Position = UDim2.new(0.759, 0, 0, 0)
	btnTabStore.Size = UDim2.new(0.24, 0, 1, 0)

	local giftsDot = Instance.new("Frame")
	giftsDot.Name = "RedDot"
	giftsDot.AnchorPoint = Vector2.new(1, 0)
	giftsDot.Position = UDim2.new(1, -3, 0, 3)
	giftsDot.Size = UDim2.fromOffset(9, 9)
	giftsDot.BackgroundColor3 = Color3.fromRGB(239, 68, 68)
	giftsDot.BorderSizePixel = 0
	giftsDot.Visible = false
	giftsDot.ZIndex = 12
	giftsDot.Parent = btnTabGifts
	corner(giftsDot, 99)
	stroke(giftsDot, COL.white, 1.2)

	local function mkScroll(name: string, topY: number?): ScrollingFrame
		local y = topY or 56
		local s = Instance.new("ScrollingFrame")
		s.Name = name
		s.Position = UDim2.fromOffset(10, y)
		s.Size = UDim2.new(1, -20, 1, -(y + 8))
		s.BackgroundTransparency = 1
		s.BorderSizePixel = 0
		s.CanvasSize = UDim2.new()
		s.AutomaticCanvasSize = Enum.AutomaticSize.Y
		s.ScrollingDirection = Enum.ScrollingDirection.Y
		s.ScrollBarThickness = 6
		s.Visible = false
		s.Parent = modal
		local ll = Instance.new("UIListLayout")
		ll.Padding = UDim.new(0, 6)
		ll.SortOrder = Enum.SortOrder.LayoutOrder
		ll.Parent = s
		return s
	end

	local buildList = mkScroll("BuildList", 56)
	local friendsList = mkScroll("FriendsList", 56)
	local giftsList = mkScroll("GiftsList", 100)
	local upgList = mkScroll("UpgradesList", 100)
	local skinsList = mkScroll("SkinsList", 100)
	local storeList = mkScroll("StoreList", 100)
	local settingsList = mkScroll("SettingsList", 56)
	local helpList = mkScroll("HelpList", 56)

	local helpText = mkLabel(helpList, "Body", COL.muted, Enum.Font.Gotham, 15)
	helpText.TextScaled = false
	helpText.TextSize = 15
	helpText.TextWrapped = true
	helpText.TextXAlignment = Enum.TextXAlignment.Left
	helpText.TextYAlignment = Enum.TextYAlignment.Top
	helpText.AutomaticSize = Enum.AutomaticSize.Y
	helpText.Size = UDim2.new(1, -8, 0, 0)

	local setLangRow = mkRow(settingsList, 1, COL.slate)
	local setBgmRow = mkRow(settingsList, 2, COL.blue)
	local setSfxRow = mkRow(settingsList, 3, COL.teal)
	local setMotionRow = mkRow(settingsList, 4, COL.purple)
	local setHelpRow = mkRow(settingsList, 5, COL.amber)

	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end

	-- --- Bảng Xây ---
	local hdrBuild = mkHeader(buildList, nextOrder())
	local buildRows: { [string]: Row } = {}
	local buildPreviewModels: { Model } = {}
	for _, b in ipairs(GameConfig.BUILDINGS) do
		local r = mkRow(buildList, nextOrder(), COL.green, 62)
		local vp, previewModel = mkBuildingViewport(r.frame, b.id)
		vp.AnchorPoint = Vector2.new(0, 0.5)
		vp.Position = UDim2.new(0, 6, 0.5, 0)
		table.insert(buildPreviewModels, previewModel)
		r.label.Position = UDim2.new(0, 60, 0, 4)
		r.label.Size = UDim2.new(0.62, -62, 1, -8)
		local bid = b.id
		r.button.Activated:Connect(function()
			Effects.playClick()
			remotes.buildStructure:FireServer(bid)
		end)
		buildRows[b.id] = r
	end
	local recycleRow = mkRow(buildList, nextOrder(), COL.red)
	recycleRow.button.Activated:Connect(function()
		Effects.playClick()
		remotes.buildStructure:FireServer("recycle")
	end)

	-- --- Bảng Bạn bè ---
	local hdrFriends = mkHeader(friendsList, nextOrder())
	local friendsNone = mkLabel(friendsList, "None", COL.muted, Enum.Font.GothamMedium, 14)
	friendsNone.LayoutOrder = nextOrder()
	friendsNone.Size = UDim2.new(1, -6, 0, 40)
	friendsNone.TextWrapped = true
	local friendRows: { FriendRow } = {}
	for _ = 1, GameConfig.MAX_PLAYERS - 1 do
		local f = rowFrame(friendsList, nextOrder(), 56)
		local l = mkLabel(f, "Label", COL.white, Enum.Font.GothamMedium, 14)
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.Position = UDim2.new(0, 10, 0, 4)
		l.Size = UDim2.new(0.46, -12, 1, -8)
		local visit = mkBtn(f, "Visit", COL.cyan, 13)
		visit.AnchorPoint = Vector2.new(1, 0.5)
		visit.Position = UDim2.new(0.77, -4, 0.5, 0)
		visit.Size = UDim2.new(0.27, -6, 0, 44)
		local like = mkBtn(f, "Like", COL.pink, 13)
		like.AnchorPoint = Vector2.new(1, 0.5)
		like.Position = UDim2.new(1, -4, 0.5, 0)
		like.Size = UDim2.new(0.23, -4, 0, 44)
		local fr: FriendRow = { frame = f, label = l, visit = visit, like = like, userId = 0, slot = 0 }
		visit.Activated:Connect(function()
			if fr.slot > 0 then
				Effects.playClick()
				remotes.flyTo:FireServer("p" .. tostring(fr.slot))
			end
		end)
		like.Activated:Connect(function()
			if fr.userId > 0 then
				Effects.playClick()
				remotes.likePlanet:FireServer(fr.userId)
			end
		end)
		f.Visible = false
		table.insert(friendRows, fr)
	end

	-- --- Cửa hàng 4 Tab ---
	local hdrDaily = mkHeader(giftsList, nextOrder())
	local dailyRow = mkRow(giftsList, nextOrder(), COL.blue)
	dailyRow.button.Activated:Connect(function()
		Effects.playClick()
		remotes.shopAction:FireServer("daily", "")
	end)

	local hdrQuests = mkHeader(giftsList, nextOrder())
	local questRows: { [string]: Row } = {}
	for _, q in ipairs(GameConfig.DAILY_QUESTS) do
		local r = mkRow(giftsList, nextOrder(), COL.purple)
		local qid = q.id
		r.button.Activated:Connect(function()
			Effects.playClick()
			remotes.shopAction:FireServer("quest", qid)
		end)
		questRows[q.id] = r
	end

	local hdrUpg = mkHeader(upgList, nextOrder())
	local upgRows: { [string]: Row } = {}
	for _, u in ipairs(GameConfig.F2P_UPGRADES) do
		local r = mkRow(upgList, nextOrder(), COL.amber)
		local uid = u.id
		r.button.Activated:Connect(function()
			Effects.playClick()
			remotes.shopAction:FireServer("upgrade", uid)
		end)
		upgRows[u.id] = r
	end

	local hdrSkins = mkHeader(skinsList, nextOrder())
	local skinRows: { [string]: Row } = {}
	local skinPreviewModels: { Model } = {}
	for _, s in ipairs(GameConfig.SKINS) do
		local r = mkRow(skinsList, nextOrder(), COL.teal, 54)
		local sid = s.id
		r.button.Activated:Connect(function()
			Effects.playClick()
			remotes.shopAction:FireServer("skin", sid)
		end)
		local vp, previewModel = mkPlanetSkinViewport(r.frame, s)
		vp.AnchorPoint = Vector2.new(0, 0.5)
		vp.Position = UDim2.new(0, 6, 0.5, 0)
		table.insert(skinPreviewModels, previewModel)
		r.label.Position = UDim2.new(0, 60, 0, 4)
		r.label.Size = UDim2.new(0.62, -62, 1, -8)
		skinRows[s.id] = r
	end

	local hdrStore = mkHeader(storeList, nextOrder())
	local passRows: { [string]: Row } = {}
	for _, key in ipairs(MonetizationConfig.PASS_ORDER) do
		local r = mkRow(storeList, nextOrder(), COL.amber, 60)
		r.button.Activated:Connect(function()
			Effects.playClick()
			remotes.monetizeRequest:FireServer("gamepass", key)
		end)
		passRows[key] = r
	end
	local prodRows: { [string]: Row } = {}
	for _, key in ipairs(MonetizationConfig.PRODUCT_ORDER) do
		local r = mkRow(storeList, nextOrder(), COL.blue)
		r.button.Activated:Connect(function()
			Effects.playClick()
			remotes.monetizeRequest:FireServer("product", key)
		end)
		prodRows[key] = r
	end

	local hdrBadges = mkHeader(skinsList, nextOrder())
	local achLabels: { [string]: TextLabel } = {}
	for _, a in ipairs(GameConfig.ACHIEVEMENTS) do
		local f = rowFrame(skinsList, nextOrder(), 34)
		local l = mkLabel(f, "Label", COL.muted, Enum.Font.GothamMedium, 14)
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.Position = UDim2.fromOffset(10, 3)
		l.Size = UDim2.new(1, -20, 1, -6)
		achLabels[a.id] = l
	end

	local codeFrame = rowFrame(giftsList, nextOrder(), 52)
	codeFrame.BackgroundTransparency = 1
	local codeBox = Instance.new("TextBox")
	codeBox.Name = "CodeBox"
	codeBox.Position = UDim2.fromOffset(0, 4)
	codeBox.Size = UDim2.new(0.6, -6, 0, 44)
	codeBox.BackgroundColor3 = COL.panel2
	codeBox.TextColor3 = COL.white
	codeBox.PlaceholderColor3 = COL.muted
	codeBox.ClearTextOnFocus = false
	codeBox.Text = ""
	codeBox.Font = Enum.Font.Gotham
	codeBox.TextSize = 15
	codeBox.Parent = codeFrame
	corner(codeBox, 10)
	local btnRedeem = mkBtn(codeFrame, "Redeem", COL.green, 14)
	btnRedeem.Position = UDim2.new(0.6, 0, 0, 4)
	btnRedeem.Size = UDim2.new(0.4, 0, 0, 44)
	btnRedeem.Activated:Connect(function()
		local code = string.sub(codeBox.Text, 1, 32)
		if #code > 0 then
			Effects.playClick()
			remotes.shopAction:FireServer("code", code)
			codeBox.Text = ""
		end
	end)

	type ShopTab = "gifts" | "upgrades" | "skins" | "store"
	type Mode = "none" | "build" | "friends" | "shop" | "settings" | "help"
	local mode: Mode = "none"
	local shopTab: ShopTab = "gifts"
	local lastState: StatePayload? = nil
	local narrowNow = false
	local touchNow = false
	local refreshState: (StatePayload) -> () = function(_st: StatePayload) end

	local function applyShopTab(tab: ShopTab)
		shopTab = tab
		giftsList.Visible = mode == "shop" and tab == "gifts"
		upgList.Visible = mode == "shop" and tab == "upgrades"
		skinsList.Visible = mode == "shop" and tab == "skins"
		storeList.Visible = mode == "shop" and tab == "store"
		btnTabGifts.BackgroundColor3 = if tab == "gifts" then COL.purple else COL.slate
		btnTabUpg.BackgroundColor3 = if tab == "upgrades" then COL.amber else COL.slate
		btnTabSkins.BackgroundColor3 = if tab == "skins" then COL.teal else COL.slate
		btnTabStore.BackgroundColor3 = if tab == "store" then COL.blue else COL.slate
	end
	btnTabGifts.Activated:Connect(function()
		Effects.playClick()
		applyShopTab("gifts")
	end)
	btnTabUpg.Activated:Connect(function()
		Effects.playClick()
		applyShopTab("upgrades")
	end)
	btnTabSkins.Activated:Connect(function()
		Effects.playClick()
		applyShopTab("skins")
	end)
	btnTabStore.Activated:Connect(function()
		Effects.playClick()
		applyShopTab("store")
	end)

	local function refreshSettingsTexts()
		setLangRow.label.Text = T("hud_set_lang")
		setLangRow.button.Text = string.upper(lang)
		setBgmRow.label.Text = T("hud_set_bgm")
		setBgmRow.button.Text = tostring(math.floor(Effects.getBgmVolume() * 100 + 0.5)) .. "%"
		setSfxRow.label.Text = T("hud_set_sfx")
		if Effects.isSfxEnabled() then
			setSfxRow.button.Text = T("btn_sfx_on") .. " " .. tostring(math.floor(Effects.getSfxVolume() * 100 + 0.5)) .. "%"
		else
			setSfxRow.button.Text = T("btn_sfx_off")
		end
		setMotionRow.label.Text = T("hud_set_motion")
		setMotionRow.button.Text = T(if Effects.isReduceMotion() then "tag_on" else "tag_off")
		setHelpRow.label.Text = T("help_title")
		setHelpRow.button.Text = "?"
	end

	local function refreshStatic()
		btnLang.Text = string.upper(lang)
		btnSettings.Text = T("btn_settings")
		btnPhoto.Text = T("btn_photo")
		btnExitPhoto.Text = T("btn_photo_exit")
		btnHelp.Text = "?"
		btnShop.Text = T("btn_shop")
		btnTabGifts.Text = T("btn_tab_gifts")
		btnTabUpg.Text = T("btn_tab_upgrades")
		btnTabSkins.Text = T("btn_tab_skins")
		btnTabStore.Text = T("btn_tab_store")
		for _, a in ipairs(rowA) do
			a.btn.Text = if touchNow then stripKey(T(a.key)) else T(a.key)
		end
		for _, a in ipairs(rowB) do
			a.btn.Text = if touchNow then stripKey(T(a.key)) else T(a.key)
		end
		btnClose.Text = T("btn_close")
		modalTitle.Text = if mode == "help"
			then T("help_title")
			elseif mode == "settings" then T("sec_settings")
			elseif mode == "build" then T("sec_build")
			elseif mode == "friends" then T("sec_friends")
			else T("btn_shop")
		helpText.Text = T("help_body")
		hdrBuild.Text = T("sec_build")
		hdrFriends.Text = T("sec_friends")
		friendsNone.Text = T("tag_none")
		recycleRow.label.Text = T("btn_recycle")
		recycleRow.button.Text = stripKey(T("btn_recycle"))
		hdrDaily.Text = T("btn_daily")
		hdrQuests.Text = T("sec_quests")
		hdrUpg.Text = T("sec_upgrades")
		hdrSkins.Text = T("sec_skins")
		hdrStore.Text = T("sec_store")
		hdrBadges.Text = T("sec_badges")
		codeBox.PlaceholderText = T("code_placeholder")
		btnRedeem.Text = T("btn_redeem")
		refreshSettingsTexts()
		for key, r in pairs(prodRows) do
			local spec = MonetizationConfig.DEV_PRODUCTS[key]
			r.label.Text = nameOf(lang, spec.nameEn, spec.nameVi)
			r.button.Text = tostring(spec.priceRobux) .. " R$"
		end
	end

	local function setEnabled(b: TextButton, on: boolean, color: Color3)
		b.BackgroundColor3 = if on then color else COL.gray
		b.AutoButtonColor = on
	end

	local function refreshBuild(st: StatePayload)
		local pd = st.playerData
		local vip = pd.passes.vip_architect == true
		local full = #pd.planet.buildings >= GameConfig.MAX_BUILD_NODES
		for _, b in ipairs(GameConfig.BUILDINGS) do
			local r = buildRows[b.id]
			local ore = if vip then math.floor(b.ore * (1 - GameConfig.VIP_BUILD_DISCOUNT)) else b.ore
			local afford = pd.ore >= ore and pd.crystal >= b.crystal
			local count = 0
			for _, id in ipairs(pd.planet.buildings) do
				if id == b.id then
					count += 1
				end
			end
			r.label.Text = nameOf(lang, b.nameEn, b.nameVi)
				.. (if count > 0 then " ×" .. tostring(count) else "")
				.. "\n"
				.. F("hud_gives", { b.o2, b.water, b.green, b.energy })
			r.button.Text = F("hud_cost", { ore, b.crystal }) .. (if vip then "\n" .. T("tag_vip") else "")
			setEnabled(r.button, afford and not full and pd.location == "HOME", COL.green)
		end
		setEnabled(recycleRow.button, #pd.planet.buildings > 0 and pd.location == "HOME", COL.red)
	end

	local function refreshFriends(st: StatePayload)
		local list = st.neighbors
		friendsNone.Visible = #list == 0
		for i, fr in ipairs(friendRows) do
			local n = list[i]
			if n then
				fr.frame.Visible = true
				fr.userId = n.userId
				fr.slot = n.slot
				fr.label.Text = string.format("%s · %d%% · ♥ %d", n.name, n.terraformPct, n.likes)
				fr.visit.Text = T("btn_visit")
				fr.like.Text = if n.likedByMe then T("btn_liked") else T("btn_like")
				setEnabled(fr.like, not n.likedByMe, COL.pink)
			else
				fr.frame.Visible = false
				fr.userId = 0
				fr.slot = 0
			end
		end
	end

	local function refreshShop(st: StatePayload)
		local pd = st.playerData
		dailyRow.label.Text = F("daily_streak", { pd.streak })
		dailyRow.button.Text = if pd.dailyReady then T("btn_claim") else T("btn_daily_done")
		setEnabled(dailyRow.button, pd.dailyReady, COL.blue)

		for _, q in ipairs(pd.quests) do
			local r = questRows[q.id]
			if r then
				local spec = nil :: GameConfig.QuestSpec?
				for _, qs in ipairs(GameConfig.DAILY_QUESTS) do
					if qs.id == q.id then
						spec = qs
					end
				end
				local nm = if spec then nameOf(lang, spec.nameEn, spec.nameVi) else q.id
				r.label.Text = nm .. "  " .. tostring(math.min(q.progress, q.goal)) .. "/" .. tostring(q.goal) .. " · +" .. tostring(q.reward) .. " " .. T("tag_credits")
				local done = q.progress >= q.goal
				r.button.Text = if q.claimed then T("tag_done") elseif done then T("btn_claim") else T("tag_locked")
				setEnabled(r.button, done and not q.claimed, COL.purple)
			end
		end

		for _, u in ipairs(GameConfig.F2P_UPGRADES) do
			local r = upgRows[u.id]
			local lvl = pd.upgrades[u.id] or 0
			r.label.Text = nameOf(lang, u.nameEn, u.nameVi) .. "  Lv." .. tostring(lvl) .. "/" .. tostring(u.maxLevel)
			if lvl >= u.maxLevel then
				r.button.Text = T("tag_max")
				setEnabled(r.button, false, COL.amber)
			else
				local cost = u.baseCost + lvl * u.stepCost
				r.button.Text = tostring(cost) .. " " .. T("tag_credits")
				setEnabled(r.button, pd.credits >= cost, COL.amber)
			end
		end

		for _, s in ipairs(GameConfig.SKINS) do
			local r = skinRows[s.id]
			r.label.Text = nameOf(lang, s.nameEn, s.nameVi)
			local unlockFree = s.unlockAchievement ~= nil and pd.achievements[s.unlockAchievement :: string] == true
			if pd.equippedSkin == s.id then
				r.button.Text = T("btn_equipped")
				setEnabled(r.button, false, COL.teal)
			elseif pd.ownedSkins[s.id] or unlockFree then
				r.button.Text = T("btn_equip")
				setEnabled(r.button, true, COL.teal)
			else
				r.button.Text = tostring(s.cost) .. " " .. T("tag_credits")
				setEnabled(r.button, pd.credits >= s.cost, COL.teal)
			end
		end

		for key, r in pairs(passRows) do
			local spec = MonetizationConfig.GAMEPASSES[key]
			local owned = pd.passes[key] == true
			r.label.Text = T("tag_pass") .. ": " .. nameOf(lang, spec.nameEn, spec.nameVi) .. "\n" .. nameOf(lang, spec.descEn, spec.descVi)
			r.button.Text = if owned then T("tag_done") else tostring(spec.priceRobux) .. " R$"
			setEnabled(r.button, not owned, COL.amber)
		end

		for _, a in ipairs(GameConfig.ACHIEVEMENTS) do
			local l = achLabels[a.id]
			local got = pd.achievements[a.id] == true
			l.Text = (if got then "★ " else "☆ ") .. nameOf(lang, a.nameEn, a.nameVi) .. "  ·  " .. (if got then T("tag_done") else T("tag_locked"))
			l.TextColor3 = if got then COL.gold else COL.muted
		end
	end

	local function refreshModal()
		local st = lastState
		if not st then
			return
		end
		if mode == "build" then
			refreshBuild(st)
		elseif mode == "friends" then
			refreshFriends(st)
		elseif mode == "shop" then
			refreshShop(st)
		end
	end

	-- ===== Title / Loading Overlay (Deep Space Glass) =====
	SphereWalkController.setCameraOverride(true)

	local titleOverlay = Instance.new("Frame")
	titleOverlay.Name = "TitleOverlay"
	titleOverlay.Size = UDim2.fromScale(1, 1)
	titleOverlay.BackgroundColor3 = Color3.fromRGB(6, 12, 28)
	titleOverlay.BackgroundTransparency = 0.30
	titleOverlay.BorderSizePixel = 0
	titleOverlay.Active = true
	titleOverlay.ZIndex = 60
	titleOverlay.Parent = gui

	local titleCard = Instance.new("Frame")
	titleCard.Name = "TitleCard"
	titleCard.AnchorPoint = Vector2.new(0.5, 0.5)
	titleCard.Position = UDim2.fromScale(0.5, 0.5)
	titleCard.Size = UDim2.new(0.9, 0, 0, 268)
	titleCard.BackgroundColor3 = COL.panel
	titleCard.BackgroundTransparency = 0.1
	titleCard.ZIndex = 61
	titleCard.Parent = titleOverlay
	corner(titleCard, 16)
	stroke(titleCard, COL.sky, 2)
	addGradient(titleCard, Color3.fromRGB(22, 34, 60), Color3.fromRGB(9, 15, 30))
	local tcMax = Instance.new("UISizeConstraint")
	tcMax.MaxSize = Vector2.new(430, 280)
	tcMax.Parent = titleCard

	local lblTitleName = mkLabel(titleCard, "TitleName", COL.sky, Enum.Font.FredokaOne, 26)
	lblTitleName.Position = UDim2.new(0, 14, 0, 20)
	lblTitleName.Size = UDim2.new(1, -28, 0, 44)
	lblTitleName.ZIndex = 62

	local lblTitleSub = mkLabel(titleCard, "TitleSub", COL.muted, Enum.Font.GothamMedium, 15)
	lblTitleSub.Position = UDim2.new(0, 18, 0, 72)
	lblTitleSub.Size = UDim2.new(1, -36, 0, 46)
	lblTitleSub.TextWrapped = true
	lblTitleSub.ZIndex = 62

	local lblTitleStatus = mkLabel(titleCard, "TitleStatus", COL.lime, Enum.Font.GothamBold, 14)
	lblTitleStatus.Position = UDim2.new(0, 18, 0, 124)
	lblTitleStatus.Size = UDim2.new(1, -36, 0, 24)
	lblTitleStatus.ZIndex = 62

	local btnPlay = mkBtn(titleCard, "PlayBtn", COL.green, 18)
	btnPlay.Position = UDim2.new(0.19, 0, 0, 156)
	btnPlay.Size = UDim2.new(0.62, 0, 0, 46)
	btnPlay.ZIndex = 62

	local btnTitleLang = mkBtn(titleCard, "TitleLangBtn", COL.slate, 14)
	btnTitleLang.Position = UDim2.new(0.28, 0, 0, 210)
	btnTitleLang.Size = UDim2.new(0.44, 0, 0, 44)
	btnTitleLang.ZIndex = 62

	local titleReadyRendered = false
	local function refreshTitleTexts()
		local ready = profileLoaded or (os.clock() - titleOpenedAt >= 5)
		titleReadyRendered = ready
		lblTitleName.Text = T("hud_title_name")
		lblTitleSub.Text = T("hud_title_sub")
		lblTitleStatus.Text = T(if ready then "hud_ready" else "hud_loading")
		lblTitleStatus.TextColor3 = if ready then COL.lime else COL.sky
		btnPlay.Text = T("btn_play")
		btnPlay.BackgroundColor3 = if ready then COL.green else COL.gray
		btnPlay.BackgroundTransparency = if ready then 0 else 0.4
		btnTitleLang.Text = "EN / VI · " .. string.upper(lang)
	end
	refreshTitleTexts()

	-- ===== Bố cục theo kích thước màn hình =====
	local function applyHudVisibility()
		local showHud = not inTitle and not photoMode
		top.Visible = showHud
		terraBg.Visible = showHud
		banner.Visible = showHud and not compactNow
		for _, a in ipairs(rowA) do
			a.btn.Visible = showHud
		end
		for _, a in ipairs(rowB) do
			a.btn.Visible = showHud
		end
		modal.Visible = showHud and modalOpen
		btnExitPhoto.Visible = not inTitle and photoMode
		if not showHud then
			toast.Visible = false
		elseif toastBusy then
			toast.Visible = toastVisible
		else
			idleToast()
		end
	end

	local function relayout()
		local size = gui.AbsoluteSize
		if size.X < 10 or size.Y < 10 then
			return
		end
		local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
		local inset = GuiService:GetGuiInset()
		local L = HudLayout.compute(size.X, size.Y, touch, inset.Y)
		local changed = narrowNow ~= L.narrow or touchNow ~= touch
		narrowNow = L.narrow
		touchNow = touch
		compactNow = L.compact
		place(top, L.topBar)
		place(lblStatus, L.statusRect)
		place(lblRes, L.resRect)
		for i, b in ipairs(topBtns) do
			place(b, L.topButtons[i])
		end
		place(terraBg, L.terraRect)
		place(banner, L.banner)
		place(toast, L.toast)
		for i, a in ipairs(rowA) do
			place(a.btn, L.rowA[i])
		end
		for i, a in ipairs(rowB) do
			place(a.btn, L.rowB[i])
		end
		place(modal, L.modal)
		applyHudVisibility()
		if changed then
			refreshStatic()
			local st = lastState
			if st then
				refreshState(st)
			end
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(relayout)
	UserInputService.LastInputTypeChanged:Connect(relayout)

	local function openMode(m: Mode)
		if mode == m then
			mode = "none"
		else
			mode = m
		end
		modalOpen = mode ~= "none"
		applyHudVisibility()
		buildList.Visible = mode == "build"
		friendsList.Visible = mode == "friends"
		tabBar.Visible = mode == "shop"
		settingsList.Visible = mode == "settings"
		helpList.Visible = mode == "help"
		applyShopTab(shopTab)
		refreshStatic()
		refreshModal()
	end

	local function setPhotoMode(on: boolean)
		if inTitle then
			return
		end
		photoMode = on
		if on then
			openMode("none")
		end
		applyHudVisibility()
		local st = lastState
		if st then
			WaypointController.update(st, lang, inTitle or photoMode)
		end
	end

	btnPhoto.Activated:Connect(function()
		Effects.playClick()
		setPhotoMode(true)
	end)
	btnExitPhoto.Activated:Connect(function()
		Effects.playClick()
		setPhotoMode(false)
	end)
	btnShop.Activated:Connect(function()
		Effects.playClick()
		openMode("shop")
	end)
	btnSettings.Activated:Connect(function()
		Effects.playClick()
		openMode("settings")
	end)
	btnHelp.Activated:Connect(function()
		Effects.playClick()
		openMode("help")
	end)
	btnClose.Activated:Connect(function()
		openMode("none")
	end)
	setBgmRow.button.Activated:Connect(function()
		local cur = Effects.getBgmVolume()
		local nxt = if cur >= 0.7 then 0 elseif cur < 0.05 then 0.25 elseif cur < 0.45 then 0.5 else 0.75
		Effects.setBgmVolume(nxt)
		Effects.playClick()
		refreshSettingsTexts()
	end)
	setSfxRow.button.Activated:Connect(function()
		if not Effects.isSfxEnabled() then
			Effects.setSfxEnabled(true)
			Effects.setSfxVolume(0.35)
		else
			local cur = Effects.getSfxVolume()
			if cur >= 0.85 then
				Effects.setSfxEnabled(false)
			elseif cur < 0.5 then
				Effects.setSfxVolume(0.6)
			else
				Effects.setSfxVolume(0.9)
			end
		end
		Effects.playClick()
		refreshSettingsTexts()
	end)
	setMotionRow.button.Activated:Connect(function()
		Effects.setReduceMotion(not Effects.isReduceMotion())
		Effects.playClick()
		refreshSettingsTexts()
	end)
	setHelpRow.button.Activated:Connect(function()
		Effects.playClick()
		openMode("help")
	end)

	-- ===== Hành động =====
	local mineHeld = false
	local lastMineFire = 0
	local function fireMine()
		local now = os.clock()
		if now - lastMineFire < GameConfig.MINE_COOLDOWN + 0.02 then
			return
		end
		lastMineFire = now
		remotes.mineResource:FireServer()
	end
	local function fireTrade()
		remotes.tradeAction:FireServer()
		Effects.playTone(1.3, 0.25)
	end
	local function fly(dest: string)
		Effects.playSwoosh(1.2)
		remotes.flyTo:FireServer(dest)
	end

	local mineBtn = rowA[1].btn
	mineBtn.MouseButton1Down:Connect(function()
		mineHeld = true
		fireMine()
	end)
	mineBtn.MouseButton1Up:Connect(function()
		mineHeld = false
	end)
	mineBtn.MouseLeave:Connect(function()
		mineHeld = false
	end)
	rowA[2].btn.Activated:Connect(function()
		Effects.playClick()
		openMode("build")
	end)
	rowA[3].btn.Activated:Connect(fireTrade)
	rowB[1].btn.Activated:Connect(function()
		fly("home")
	end)
	rowB[2].btn.Activated:Connect(function()
		fly("hub")
	end)
	rowB[3].btn.Activated:Connect(function()
		fly("solaria")
	end)
	rowB[4].btn.Activated:Connect(function()
		Effects.playClick()
		openMode("friends")
	end)

	-- ===== Cập nhật theo StateSync =====
	local solariaReadyAt = 0
	local solMaxCd = GameConfig.SOLARIA_COOLDOWN
	local wpAccum = 0

	refreshState = function(st: StatePayload)
		local pd = st.playerData
		if pd.loaded then
			profileLoaded = true
		end
		local hasNotif = pd.dailyReady
		if not hasNotif then
			for _, q in ipairs(pd.quests) do
				if q.progress >= q.goal and not q.claimed then
					hasNotif = true
					break
				end
			end
		end
		shopDot.Visible = hasNotif
		giftsDot.Visible = hasNotif
		if inTitle then
			refreshTitleTexts()
		end
		local p = pd.planet
		local locTxt = T("hud_loc_" .. pd.location)
		if pd.location == "HOME" and p.slot > 0 then
			locTxt ..= " #" .. tostring(p.slot)
		end
		lblStatus.Text = locTxt
		lblRes.Text = if narrowNow
			then string.format("%d · %d · %d Cr", pd.ore, pd.crystal, pd.credits)
			else F("hud_res", { pd.ore, pd.crystal, pd.credits })
		terraFill.Size = UDim2.fromScale(math.clamp(p.terraformPct / 100, 0, 1), 1)
		terraFill.BackgroundColor3 = if p.terraformPct >= 100 then COL.gold elseif p.terraformPct >= 50 then COL.green else COL.teal
		local terraTxt = F("hud_terraform", { p.terraformPct })
		if not narrowNow then
			terraTxt ..= "  ·  " .. F("hud_stats", { p.oxygen, p.water, p.greenery, p.energy })
		end
		terraLbl.Text = terraTxt
		terraLbl.TextColor3 = if p.terraformPct >= 100 then COL.ink else COL.white
		banner.Text = if lang == "vi" then st.bannerVi else st.bannerEn
		bannerText = banner.Text
		if not toastBusy then
			idleToast()
		end

		local home = pd.location == "HOME"
		setEnabled(rowA[1].btn, home, COL.amber)
		local hasBeacon = table.find(p.buildings, "beacon") ~= nil
		setEnabled(rowA[3].btn, (pd.location == "HUB" or hasBeacon) and pd.ore >= GameConfig.TRADE_BATCH, COL.purple)
		setEnabled(rowB[1].btn, p.slot > 0, COL.teal)
		solariaReadyAt = os.clock() + pd.solariaReadyIn
		if pd.solariaReadyIn > 0.5 then
			solMaxCd = math.max(solMaxCd, pd.solariaReadyIn)
		else
			solMaxCd = GameConfig.SOLARIA_COOLDOWN
		end
		WaypointController.update(st, lang, inTitle or photoMode)
		refreshModal()
	end

	btnPlay.Activated:Connect(function()
		local ready = profileLoaded or (os.clock() - titleOpenedAt >= 5)
		if not ready or not inTitle then
			return
		end
		Effects.playClick()
		inTitle = false
		titleOverlay.Visible = false
		SphereWalkController.setCameraOverride(false)
		relayout()
		local st = lastState
		if st then
			WaypointController.update(st, lang, photoMode)
		end
	end)

	local function toggleLang()
		lang = if lang == "en" then "vi" else "en"
		Effects.playClick()
		refreshStatic()
		refreshTitleTexts()
		local st = lastState
		if st then
			refreshState(st)
		end
		remotes.setLanguage:FireServer(lang)
	end
	btnLang.Activated:Connect(toggleLang)
	btnTitleLang.Activated:Connect(toggleLang)
	setLangRow.button.Activated:Connect(toggleLang)

	local previewSpinAngle = 0
	RunService.Heartbeat:Connect(function(dt: number)
		if modal.Visible and not Effects.isReduceMotion() then
			if mode == "build" then
				previewSpinAngle += dt * 0.75
				local rot = CFrame.new(0, 2, 0) * CFrame.Angles(0, previewSpinAngle, 0)
				for _, m in ipairs(buildPreviewModels) do
					if m.Parent ~= nil then
						m:PivotTo(rot)
					end
				end
			elseif mode == "shop" and shopTab == "skins" then
				previewSpinAngle += dt * 0.75
				local rot = CFrame.Angles(0, previewSpinAngle, 0)
				for _, m in ipairs(skinPreviewModels) do
					if m.Parent ~= nil then
						m:PivotTo(rot)
					end
				end
			end
		end
		if inTitle then
			if not titleReadyRendered and (profileLoaded or (os.clock() - titleOpenedAt >= 5)) then
				refreshTitleTexts()
			end
			local cam = Workspace.CurrentCamera
			if cam then
				local slot = if lastState then lastState.playerData.planet.slot else 0
				local c = if slot > 0 and WorldData.PLANET_CENTERS[slot] then WorldData.PLANET_CENTERS[slot] else WorldData.HUB_CENTER
				local center = Vector3.new(c.x, c.y, c.z)
				if not Effects.isReduceMotion() then
					titleAngle += dt * 0.20
				else
					titleAngle = 0.55
				end
				local camPos = center + Vector3.new(math.cos(titleAngle) * 44, 16, math.sin(titleAngle) * 44)
				cam.CameraType = Enum.CameraType.Scriptable
				cam.CFrame = CFrame.lookAt(camPos, center)
			end
		end
		local now = os.clock()
		if mineHeld and not inTitle then
			fireMine()
		end
		local mcd = math.max(0, GameConfig.MINE_COOLDOWN - (now - lastMineFire))
		rowA[1].cd.Visible = mcd > 0.05
		rowA[1].cdFill.Visible = mcd > 0.05
		rowA[1].cdFill.Size = UDim2.new(1, 0, math.clamp(mcd / math.max(0.05, GameConfig.MINE_COOLDOWN), 0, 1), 0)
		rowA[1].cd.Text = ""
		local sol = math.max(0, solariaReadyAt - now)
		rowB[3].cd.Visible = sol > 0.5
		rowB[3].cdFill.Visible = sol > 0.5
		rowB[3].cdFill.Size = UDim2.new(1, 0, math.clamp(sol / math.max(1, solMaxCd), 0, 1), 0)
		rowB[3].cd.Text = tostring(math.ceil(sol)) .. "s"
		wpAccum += dt
		if wpAccum >= 0.25 then
			wpAccum = 0
			local st = lastState
			if st then
				WaypointController.update(st, lang, inTitle or photoMode)
			end
		end
	end)

	remotes.stateSync.OnClientEvent:Connect(function(payload: unknown)
		if type(payload) ~= "table" then
			return
		end
		local st = payload :: StatePayload
		lastState = st
		refreshState(st)
	end)

	remotes.toastNotify.OnClientEvent:Connect(function(msg: unknown)
		if type(msg) == "string" then
			showToast(msg :: string, COL.green)
		end
	end)

	local function hrpPos(): Vector3?
		local ch = plr.Character
		local hrp = if ch then ch:FindFirstChild("HumanoidRootPart") else nil
		if hrp and hrp:IsA("BasePart") then
			return hrp.Position
		end
		return nil
	end

	remotes.fxCue.OnClientEvent:Connect(function(raw: unknown)
		if type(raw) ~= "table" then
			return
		end
		local cue = raw :: FxCue
		local text = if lang == "vi" then cue.textVi else cue.textEn
		local pos = Vector3.new(cue.x or 0, cue.y or 0, cue.z or 0)
		local hasPos = pos.Magnitude > 0.01
		if cue.kind == "mine" then
			Effects.playTone(1.5 + cue.strength * 0.4, 0.22)
			local from = hrpPos()
			if from and hasPos then
				WorldFx.beam(from, pos, Color3.fromRGB(192, 132, 252))
			end
			local at = if hasPos then pos elseif from then from else nil
			if at and text ~= "" then
				WorldFx.floatText(at, text, if cue.strength >= 1 then COL.sky else COL.gold)
			end
		elseif cue.kind == "build" then
			if hasPos then
				WorldFx.puff(pos, COL.lime, 9)
			end
			Effects.playJingle({ 1.2, 1.5 })
		elseif cue.kind == "terraform" then
			Effects.flash(COL.gold, 0.45)
			Effects.playJingle({ 1.0, 1.25, 1.5, 2.0 })
			showBigTitle(F("hud_terraform", { 100 }) .. "!")
		elseif cue.kind == "meteor" then
			if hasPos then
				WorldFx.meteorShower(pos, math.max(cue.radius, 4), cue.strength)
				local me = hrpPos()
				if me and (me - pos).Magnitude < cue.radius + 40 then
					Effects.shake(0.25, 0.8)
				end
			end
		elseif cue.kind == "like" then
			if hasPos then
				WorldFx.heart(pos)
			end
			Effects.playTone(1.8, 0.2)
		elseif cue.kind == "warp" then
			Effects.flash(COL.sky, 0.5)
		elseif cue.kind == "shake" then
			Effects.shake(cue.strength, 0.45)
		elseif cue.kind == "flash" then
			Effects.flash(Color3.new(1, 1, 1), cue.strength)
		elseif cue.kind == "achievement" then
			Effects.playJingle({ 1.5, 1.9 })
			if text ~= "" then
				showToast("★ " .. text, COL.amber)
			end
		end
	end)

	-- Phím tắt PC + tay cầm (A = nhảy mặc định nên dùng X / Y / R1 / D-pad)
	UserInputService.InputBegan:Connect(function(inp: InputObject, gp: boolean)
		if gp then
			return
		end
		local k = inp.KeyCode
		if k == Enum.KeyCode.H and not inTitle then
			setPhotoMode(not photoMode)
			return
		elseif k == Enum.KeyCode.Escape and photoMode then
			setPhotoMode(false)
			return
		end
		if inTitle or photoMode then
			return
		end
		if k == Enum.KeyCode.E or k == Enum.KeyCode.ButtonX then
			mineHeld = true
			fireMine()
		elseif k == Enum.KeyCode.B or k == Enum.KeyCode.ButtonY then
			openMode("build")
		elseif k == Enum.KeyCode.R or k == Enum.KeyCode.ButtonR1 then
			fireTrade()
		elseif k == Enum.KeyCode.One or k == Enum.KeyCode.DPadUp then
			fly("home")
		elseif k == Enum.KeyCode.Two or k == Enum.KeyCode.DPadLeft then
			fly("hub")
		elseif k == Enum.KeyCode.Three or k == Enum.KeyCode.DPadRight then
			fly("solaria")
		elseif k == Enum.KeyCode.Four or k == Enum.KeyCode.DPadDown then
			openMode("friends")
		elseif k == Enum.KeyCode.ButtonSelect then
			openMode("shop")
		end
	end)
	UserInputService.InputEnded:Connect(function(inp: InputObject)
		if inp.KeyCode == Enum.KeyCode.E or inp.KeyCode == Enum.KeyCode.ButtonX then
			mineHeld = false
		end
	end)

	refreshStatic()
	relayout()
	toast.Visible = false
	modal.Visible = false
end

return HudController
