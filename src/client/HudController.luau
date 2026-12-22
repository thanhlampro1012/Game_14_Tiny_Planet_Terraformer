--!strict
-- src/client/HudController.luau
-- Giao diện Cozy Vũ Trụ PC & Mobile (<=392px): Thanh Terraform O2/Water/Green/Energy, Xây 5 công trình, Bay tàu [T], Help & Shop song ngữ

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local GameTypes = require(Shared:WaitForChild("GameTypes"))
local Localization = require(Shared:WaitForChild("Localization"))
local MonetizationConfig = require(Shared:WaitForChild("MonetizationConfig"))

local EffectsAndAudioController = require(script.Parent:WaitForChild("EffectsAndAudioController"))

type StatePayload = GameTypes.StatePayload
type Lang = Localization.Lang

export type ClientRemotes = {
	mineResource: RemoteEvent,
	buildStructure: RemoteEvent,
	tradeAction: RemoteEvent,
	flyTo: RemoteEvent,
	shopAction: RemoteEvent,
	monetizeRequest: RemoteEvent,
	setLanguage: RemoteEvent,
	stateSync: RemoteEvent,
	toastNotify: RemoteEvent,
}

local HudController = {}

local function corner(p: GuiObject, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = p
end

local function stroke(p: GuiObject, col: Color3, thick: number)
	local s = Instance.new("UIStroke")
	s.Color = col
	s.Thickness = thick
	s.Parent = p
end

local function addTextLimit(obj: TextLabel | TextButton, minSz: number, maxSz: number)
	local tc = Instance.new("UITextSizeConstraint")
	tc.MinTextSize = minSz
	tc.MaxTextSize = maxSz
	tc.Parent = obj
end

local function mkBtn(parent: Instance, name: string, txt: string, size: UDim2, pos: UDim2, bg: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = bg
	b.TextColor3 = Color3.fromRGB(248, 250, 252)
	b.Font = Enum.Font.GothamBold
	b.TextScaled = true
	b.Text = txt
	b.Parent = parent
	corner(b, 8)
	addTextLimit(b, 9, 13)
	return b
end

function HudController.init(remotes: ClientRemotes)
	local plr = Players.LocalPlayer
	local lang: Lang = Localization.detectLang(plr.LocaleId)
	remotes.setLanguage:FireServer(lang)

	local gui = Instance.new("ScreenGui")
	gui.Name = "TinyPlanetHUD"
	gui.ResetOnSpawn = false
	gui.Parent = plr:WaitForChild("PlayerGui")

	local top = Instance.new("Frame")
	top.AnchorPoint = Vector2.new(0.5, 0)
	top.Position = UDim2.new(0.5, 0, 0, 8)
	top.Size = UDim2.new(0.96, 0, 0, 44)
	top.BackgroundColor3 = Color3.fromRGB(15, 23, 42)
	top.BackgroundTransparency = 0.08
	top.Parent = gui
	corner(top, 12)
	stroke(top, Color3.fromRGB(52, 211, 153), 1.5)
	local tmax = Instance.new("UISizeConstraint")
	tmax.MaxSize = Vector2.new(800, 48)
	tmax.Parent = top

	local lblStatus = Instance.new("TextLabel")
	lblStatus.Size = UDim2.new(0.32, -6, 1, -8)
	lblStatus.Position = UDim2.new(0, 8, 0, 4)
	lblStatus.BackgroundTransparency = 1
	lblStatus.TextColor3 = Color3.fromRGB(110, 231, 183)
	lblStatus.Font = Enum.Font.GothamBold
	lblStatus.TextScaled = true
	lblStatus.TextXAlignment = Enum.TextXAlignment.Left
	lblStatus.Text = "TERRAFORM 0%"
	lblStatus.Parent = top
	addTextLimit(lblStatus, 9, 14)

	local lblRes = Instance.new("TextLabel")
	lblRes.Size = UDim2.new(0.30, 0, 1, -8)
	lblRes.Position = UDim2.new(0.32, 0, 0, 4)
	lblRes.BackgroundTransparency = 1
	lblRes.TextColor3 = Color3.fromRGB(250, 204, 21)
	lblRes.Font = Enum.Font.GothamBold
	lblRes.TextScaled = true
	lblRes.Text = "40 Ore | 220 Cr"
	lblRes.Parent = top
	addTextLimit(lblRes, 9, 13)

	local btnHelp = mkBtn(top, "HelpBtn", "?", UDim2.new(0.06, -2, 0, 30), UDim2.new(0.63, 0, 0, 7), Color3.fromRGB(51, 65, 85))
	local btnLang = mkBtn(top, "LangBtn", string.upper(lang), UDim2.new(0.08, -2, 0, 30), UDim2.new(0.69, 2, 0, 7), Color3.fromRGB(51, 65, 85))
	local btnSfx = mkBtn(top, "SfxBtn", Localization.t(lang, "btn_sfx_on"), UDim2.new(0.09, -2, 0, 30), UDim2.new(0.77, 4, 0, 7), Color3.fromRGB(51, 65, 85))
	local btnShop = mkBtn(top, "ShopBtn", Localization.t(lang, "btn_shop"), UDim2.new(0.13, -10, 0, 30), UDim2.new(0.86, 6, 0, 7), Color3.fromRGB(14, 165, 233))

	local banner = Instance.new("TextLabel")
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Position = UDim2.new(0.5, 0, 0, 58)
	banner.Size = UDim2.new(0.92, 0, 0, 26)
	banner.BackgroundColor3 = Color3.fromRGB(15, 23, 42)
	banner.BackgroundTransparency = 0.2
	banner.TextColor3 = Color3.fromRGB(226, 232, 240)
	banner.Font = Enum.Font.GothamMedium
	banner.TextScaled = true
	banner.Text = ""
	banner.Parent = gui
	corner(banner, 8)
	addTextLimit(banner, 9, 13)
	local bmax = Instance.new("UISizeConstraint")
	bmax.MaxSize = Vector2.new(640, 30)
	bmax.Parent = banner

	local toast = Instance.new("TextLabel")
	toast.AnchorPoint = Vector2.new(0.5, 0)
	toast.Position = UDim2.new(0.5, 0, 0, 88)
	toast.Size = UDim2.new(0.88, 0, 0, 28)
	toast.BackgroundColor3 = Color3.fromRGB(14, 116, 144)
	toast.TextColor3 = Color3.fromRGB(255, 255, 255)
	toast.Font = Enum.Font.GothamBold
	toast.TextScaled = true
	toast.Visible = false
	toast.Parent = gui
	corner(toast, 8)
	addTextLimit(toast, 9, 14)
	local toastMax = Instance.new("UISizeConstraint")
	toastMax.MaxSize = Vector2.new(480, 32)
	toastMax.Parent = toast

	local toastSeq = 0
	local function showToast(msg: string)
		toastSeq += 1
		local mySeq = toastSeq
		toast.Text = msg
		toast.Visible = true
		task.delay(2.8, function()
			if toastSeq == mySeq then
				toast.Visible = false
			end
		end)
	end

	-- Deck Xây Dựng + Bay Tàu
	local deck = Instance.new("Frame")
	deck.AnchorPoint = Vector2.new(0.5, 1)
	deck.Position = UDim2.new(0.5, 0, 1, -10)
	deck.Size = UDim2.new(0.96, 0, 0, 116)
	deck.BackgroundColor3 = Color3.fromRGB(15, 23, 42)
	deck.BackgroundTransparency = 0.08
	deck.Parent = gui
	corner(deck, 14)
	stroke(deck, Color3.fromRGB(56, 189, 248), 1.5)
	local dmax = Instance.new("UISizeConstraint")
	dmax.MaxSize = Vector2.new(780, 124)
	dmax.Parent = deck

	-- Hàng 1: Đào quặng, Bán quặng, Bay tàu
	local row1 = Instance.new("Frame")
	row1.Size = UDim2.new(1, -16, 0, 38)
	row1.Position = UDim2.new(0, 8, 0, 8)
	row1.BackgroundTransparency = 1
	row1.Parent = deck

	local btnMine = mkBtn(row1, "MineBtn", Localization.t(lang, "btn_mine"), UDim2.new(0.24, -4, 1, 0), UDim2.new(0, 0, 0, 0), Color3.fromRGB(217, 119, 6))
	local btnTrade = mkBtn(row1, "TradeBtn", Localization.t(lang, "btn_trade"), UDim2.new(0.22, -4, 1, 0), UDim2.new(0.24, 2, 0, 0), Color3.fromRGB(22, 163, 74))
	local btnHome = mkBtn(row1, "HomeBtn", Localization.t(lang, "btn_fly_home"), UDim2.new(0.18, -4, 1, 0), UDim2.new(0.46, 4, 0, 0), Color3.fromRGB(51, 65, 85))
	local btnHub = mkBtn(row1, "HubBtn", Localization.t(lang, "btn_fly_hub"), UDim2.new(0.17, -4, 1, 0), UDim2.new(0.64, 6, 0, 0), Color3.fromRGB(51, 65, 85))
	local btnAi = mkBtn(row1, "AiBtn", Localization.t(lang, "btn_fly_ai"), UDim2.new(0.17, -4, 1, 0), UDim2.new(0.82, 6, 0, 0), Color3.fromRGB(147, 51, 234))

	btnMine.MouseButton1Click:Connect(function()
		remotes.mineResource:FireServer()
		EffectsAndAudioController.playTone(1.2, 0.22)
	end)
	btnTrade.MouseButton1Click:Connect(function()
		remotes.tradeAction:FireServer()
		EffectsAndAudioController.playTone(1.5, 0.25)
	end)
	btnHome.MouseButton1Click:Connect(function()
		remotes.flyTo:FireServer("home")
	end)
	btnHub.MouseButton1Click:Connect(function()
		remotes.flyTo:FireServer("hub")
	end)
	btnAi.MouseButton1Click:Connect(function()
		remotes.flyTo:FireServer("solaria")
	end)

	-- Hàng 2: 5 công trình xây trên hành tinh cầu 3D
	local row2 = Instance.new("Frame")
	row2.Size = UDim2.new(1, -16, 0, 52)
	row2.Position = UDim2.new(0, 8, 0, 54)
	row2.BackgroundTransparency = 1
	row2.Parent = deck
	local bButtons: { { btn: TextButton, en: string, vi: string, cost: number } } = {}
	for bIdx, spec in ipairs(GameConfig.BUILDINGS) do
		local xPos = (bIdx - 1) * 0.20
		local col = Color3.fromRGB(math.floor(spec.color[1] * 0.6), math.floor(spec.color[2] * 0.6), math.floor(spec.color[3] * 0.6))
		local lbl = (if lang == "vi" then spec.nameVi else spec.nameEn) .. "\n(" .. tostring(spec.oreCost) .. " Ore)"
		local bb = mkBtn(row2, "Build_" .. spec.id, lbl, UDim2.new(0.19, 0, 1, 0), UDim2.new(xPos + 0.005, 0, 0, 0), col)
		local idCopy = spec.id
		bb.MouseButton1Click:Connect(function()
			remotes.buildStructure:FireServer(idCopy)
			EffectsAndAudioController.playTone(1.65, 0.28)
		end)
		table.insert(bButtons, { btn = bb, en = spec.nameEn, vi = spec.nameVi, cost = spec.oreCost })
	end

	UserInputService.InputBegan:Connect(function(inp: InputObject, gp: boolean)
		if gp then
			return
		end
		if inp.KeyCode == Enum.KeyCode.E then
			remotes.mineResource:FireServer()
			EffectsAndAudioController.playTone(1.2, 0.22)
		elseif inp.KeyCode == Enum.KeyCode.T then
			remotes.flyTo:FireServer("solaria")
		end
	end)

	-- Shop modal (song ngữ + cấp độ/giá Cr + GamePasses & DevProducts + tiến độ quest)
	local shop = Instance.new("Frame")
	shop.AnchorPoint = Vector2.new(0.5, 0.5)
	shop.Position = UDim2.new(0.5, 0, 0.5, 0)
	shop.Size = UDim2.new(0.92, 0, 0, 330)
	shop.BackgroundColor3 = Color3.fromRGB(15, 23, 42)
	shop.Visible = false
	shop.Parent = gui
	corner(shop, 14)
	stroke(shop, Color3.fromRGB(52, 211, 153), 2)
	local smax = Instance.new("UISizeConstraint")
	smax.MaxSize = Vector2.new(440, 348)
	smax.Parent = shop

	local shopHeader = Instance.new("TextLabel")
	shopHeader.Size = UDim2.new(0.7, 0, 0, 30)
	shopHeader.Position = UDim2.new(0, 14, 0, 8)
	shopHeader.BackgroundTransparency = 1
	shopHeader.TextColor3 = Color3.fromRGB(52, 211, 153)
	shopHeader.Font = Enum.Font.GothamBold
	shopHeader.TextScaled = true
	shopHeader.TextXAlignment = Enum.TextXAlignment.Left
	shopHeader.Text = Localization.t(lang, "btn_shop")
	shopHeader.Parent = shop
	addTextLimit(shopHeader, 11, 16)

	local closeShop = mkBtn(shop, "CloseShop", Localization.t(lang, "btn_close"), UDim2.new(0, 74, 0, 28), UDim2.new(1, -84, 0, 10), Color3.fromRGB(220, 38, 38))
	closeShop.MouseButton1Click:Connect(function()
		shop.Visible = false
	end)

	local listScroll = Instance.new("ScrollingFrame")
	listScroll.Size = UDim2.new(1, -24, 0, 182)
	listScroll.Position = UDim2.new(0, 12, 0, 46)
	listScroll.BackgroundTransparency = 1
	listScroll.CanvasSize = UDim2.new(0, 0, 0, 420)
	listScroll.ScrollBarThickness = 4
	listScroll.Parent = shop
	local ll = Instance.new("UIListLayout")
	ll.Padding = UDim.new(0, 6)
	ll.Parent = listScroll

	local upgButtons: { [string]: { btn: TextButton, nameEn: string, nameVi: string, baseCost: number, stepCost: number, maxLevel: number } } = {}
	for _, upg in ipairs(GameConfig.F2P_UPGRADES) do
		local ub = mkBtn(listScroll, "Upg_" .. upg.id, upg.nameEn, UDim2.new(1, -8, 0, 34), UDim2.new(0, 0, 0, 0), Color3.fromRGB(30, 41, 59))
		local uIdCopy = upg.id
		ub.MouseButton1Click:Connect(function()
			remotes.shopAction:FireServer("upgrade", uIdCopy)
		end)
		upgButtons[upg.id] = { btn = ub, nameEn = upg.nameEn, nameVi = upg.nameVi, baseCost = upg.baseCost, stepCost = upg.stepCost, maxLevel = upg.maxLevel }
	end
	for passKey, spec in pairs(MonetizationConfig.GAMEPASSES) do
		local pb = mkBtn(listScroll, "Pass_" .. passKey, "PASS: " .. spec.nameEn .. " (" .. tostring(spec.priceRobux) .. " R$)", UDim2.new(1, -8, 0, 34), UDim2.new(0, 0, 0, 0), Color3.fromRGB(180, 83, 9))
		pb.MouseButton1Click:Connect(function()
			remotes.monetizeRequest:FireServer("gamepass", passKey)
		end)
	end
	for prodKey, prodSpec in pairs(MonetizationConfig.DEV_PRODUCTS) do
		local db = mkBtn(listScroll, "Prod_" .. prodKey, prodSpec.nameEn .. " (" .. tostring(prodSpec.priceRobux) .. " R$)", UDim2.new(1, -8, 0, 34), UDim2.new(0, 0, 0, 0), Color3.fromRGB(14, 116, 144))
		db.MouseButton1Click:Connect(function()
			remotes.monetizeRequest:FireServer("product", prodKey)
		end)
	end

	local codeBox = Instance.new("TextBox")
	codeBox.Size = UDim2.new(0.62, 0, 0, 32)
	codeBox.Position = UDim2.new(0, 12, 1, -82)
	codeBox.BackgroundColor3 = Color3.fromRGB(30, 41, 59)
	codeBox.TextColor3 = Color3.fromRGB(248, 250, 252)
	codeBox.PlaceholderText = "PLANET14 / DEVORBIT"
	codeBox.Text = ""
	codeBox.Font = Enum.Font.Gotham
	codeBox.TextSize = 13
	codeBox.Parent = shop
	corner(codeBox, 8)
	local btnRedeem = mkBtn(shop, "RedeemBtn", Localization.t(lang, "btn_redeem"), UDim2.new(0.32, 0, 0, 32), UDim2.new(0.65, 0, 1, -82), Color3.fromRGB(22, 163, 74))
	btnRedeem.MouseButton1Click:Connect(function()
		if #codeBox.Text > 0 then
			remotes.shopAction:FireServer("code", codeBox.Text)
			codeBox.Text = ""
		end
	end)
	local btnDaily = mkBtn(shop, "DailyBtn", if lang == "vi" then "ĐIỂM DANH" else "DAILY LOGIN", UDim2.new(0.46, 0, 0, 32), UDim2.new(0, 12, 1, -42), Color3.fromRGB(37, 99, 235))
	btnDaily.MouseButton1Click:Connect(function()
		remotes.shopAction:FireServer("daily", "")
	end)
	local btnQuest = mkBtn(shop, "QuestBtn", if lang == "vi" then "NHIỆM VỤ (0/3)" else "DAILY QUEST (0/3)", UDim2.new(0.46, 0, 0, 32), UDim2.new(0.51, 0, 1, -42), Color3.fromRGB(147, 51, 234))
	btnQuest.MouseButton1Click:Connect(function()
		remotes.shopAction:FireServer("quest", "")
	end)

	-- Help Modal song ngữ EN/VI
	local helpModal = Instance.new("Frame")
	helpModal.Name = "helpModal"
	helpModal.AnchorPoint = Vector2.new(0.5, 0.5)
	helpModal.Position = UDim2.new(0.5, 0, 0.5, 0)
	helpModal.Size = UDim2.new(0.9, 0, 0, 210)
	helpModal.BackgroundColor3 = Color3.fromRGB(15, 23, 42)
	helpModal.Visible = false
	helpModal.Parent = gui
	corner(helpModal, 14)
	stroke(helpModal, Color3.fromRGB(52, 211, 153), 2)
	local hmax = Instance.new("UISizeConstraint")
	hmax.MaxSize = Vector2.new(430, 230)
	hmax.Parent = helpModal

	local helpText = Instance.new("TextLabel")
	helpText.Size = UDim2.new(1, -24, 1, -54)
	helpText.Position = UDim2.new(0, 12, 0, 12)
	helpText.BackgroundTransparency = 1
	helpText.TextColor3 = Color3.fromRGB(226, 232, 240)
	helpText.Font = Enum.Font.Gotham
	helpText.TextWrapped = true
	helpText.TextSize = 13
	helpText.TextYAlignment = Enum.TextYAlignment.Top
	helpText.Text = Localization.t(lang, "help_body")
	helpText.Parent = helpModal

	local btnCloseHelp = mkBtn(helpModal, "CloseHelp", Localization.t(lang, "btn_close"), UDim2.new(0, 96, 0, 32), UDim2.new(0.5, -48, 1, -42), Color3.fromRGB(51, 65, 85))
	btnCloseHelp.MouseButton1Click:Connect(function()
		helpModal.Visible = false
	end)

	local lastState: StatePayload? = nil
	local function refreshShop(st: StatePayload)
		shopHeader.Text = Localization.t(lang, "btn_shop")
		closeShop.Text = Localization.t(lang, "btn_close")
		btnRedeem.Text = Localization.t(lang, "btn_redeem")
		btnDaily.Text = if lang == "vi" then "ĐIỂM DANH" else "DAILY LOGIN"
		if st.playerData.dailyQuestClaimed then
			btnQuest.Text = if lang == "vi" then "NHIỆM VỤ (ĐÃ NHẬN)" else "QUEST (CLAIMED)"
		else
			btnQuest.Text = (if lang == "vi" then "NHIỆM VỤ (" else "DAILY QUEST (") .. tostring(st.playerData.dailyQuestProgress) .. "/" .. tostring(st.playerData.dailyQuestGoal) .. ")"
		end
		for uId, info in pairs(upgButtons) do
			local lvl = st.playerData.upgrades[uId] or 0
			local label = if lang == "vi" then info.nameVi else info.nameEn
			if lvl >= info.maxLevel then
				info.btn.Text = label .. " [MAX]"
			else
				info.btn.Text = label .. " Lv." .. tostring(lvl) .. "/" .. tostring(info.maxLevel) .. " · " .. tostring(info.baseCost + lvl * info.stepCost) .. " Cr"
			end
		end
	end

	btnHelp.MouseButton1Click:Connect(function()
		shop.Visible = false
		helpModal.Visible = not helpModal.Visible
	end)
	btnShop.MouseButton1Click:Connect(function()
		helpModal.Visible = false
		shop.Visible = not shop.Visible
		if shop.Visible and lastState then
			refreshShop(lastState)
		end
	end)
	btnSfx.MouseButton1Click:Connect(function()
		local nxt = not EffectsAndAudioController.isSfxEnabled()
		EffectsAndAudioController.setSfxEnabled(nxt)
		btnSfx.Text = if nxt then Localization.t(lang, "btn_sfx_on") else Localization.t(lang, "btn_sfx_off")
	end)
	btnLang.MouseButton1Click:Connect(function()
		lang = if lang == "en" then "vi" else "en"
		btnLang.Text = string.upper(lang)
		btnSfx.Text = if EffectsAndAudioController.isSfxEnabled() then Localization.t(lang, "btn_sfx_on") else Localization.t(lang, "btn_sfx_off")
		btnMine.Text = Localization.t(lang, "btn_mine")
		btnTrade.Text = Localization.t(lang, "btn_trade")
		btnHome.Text = Localization.t(lang, "btn_fly_home")
		btnHub.Text = Localization.t(lang, "btn_fly_hub")
		btnAi.Text = Localization.t(lang, "btn_fly_ai")
		btnShop.Text = Localization.t(lang, "btn_shop")
		helpText.Text = Localization.t(lang, "help_body")
		btnCloseHelp.Text = Localization.t(lang, "btn_close")
		shopHeader.Text = Localization.t(lang, "btn_shop")
		closeShop.Text = Localization.t(lang, "btn_close")
		btnRedeem.Text = Localization.t(lang, "btn_redeem")
		btnDaily.Text = if lang == "vi" then "ĐIỂM DANH" else "DAILY LOGIN"
		for _, item in ipairs(bButtons) do
			item.btn.Text = (if lang == "vi" then item.vi else item.en) .. "\n(" .. tostring(item.cost) .. " Ore)"
		end
		if lastState then
			refreshShop(lastState)
			banner.Text = if lang == "vi" then lastState.bannerVi else lastState.bannerEn
		end
		remotes.setLanguage:FireServer(lang)
	end)

	remotes.stateSync.OnClientEvent:Connect(function(payload: unknown)
		local st = payload :: StatePayload
		lastState = st
		local pl = st.playerData.planet
		lblStatus.Text = "TERRAFORM " .. tostring(pl.terraformPct) .. "% (" .. tostring(#pl.buildings) .. "/12)"
		lblRes.Text = tostring(st.playerData.ore) .. " Ore | " .. tostring(st.playerData.credits) .. " Cr"
		banner.Text = if lang == "vi" then st.bannerVi else st.bannerEn
		if shop.Visible then
			refreshShop(st)
		end
	end)

	remotes.toastNotify.OnClientEvent:Connect(function(msg: unknown)
		if type(msg) == "string" then
			showToast(msg :: string)
		end
	end)
end

return HudController
