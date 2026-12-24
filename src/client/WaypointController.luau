--!strict
-- src/client/WaypointController.luau
-- Điểm đánh dấu 3D cho tinh thể quặng gần nhất, Trạm Chợ, Solaria-7 và hành tinh của bạn

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local GameTypes = require(Shared:WaitForChild("GameTypes"))
local Localization = require(Shared:WaitForChild("Localization"))
local WorldData = require(Shared:WaitForChild("WorldData"))

type StatePayload = GameTypes.StatePayload
type Lang = Localization.Lang

local WaypointController = {}

local cachedMap: Folder? = nil
local crystalGui: BillboardGui? = nil
local crystalLbl: TextLabel? = nil
local hubLbl: TextLabel? = nil
local solariaLbl: TextLabel? = nil
local homeSlot = 0
local homeLbl: TextLabel? = nil
local crystalsBySlot: { [number]: { BasePart } } = {}

local function makeGui(name: string, offsetY: number, width: number, maxDist: number, col: Color3): (BillboardGui, TextLabel)
	local bb = Instance.new("BillboardGui")
	bb.Name = name
	bb.Size = UDim2.new(0, width, 0, 28)
	bb.StudsOffset = Vector3.new(0, offsetY, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = maxDist
	bb.Enabled = false

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundColor3 = Color3.fromRGB(15, 23, 42)
	lbl.BackgroundTransparency = 0.2
	lbl.TextColor3 = col
	lbl.Font = Enum.Font.GothamBold
	lbl.TextScaled = true
	lbl.Text = ""
	lbl.Parent = bb

	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 6)
	c.Parent = lbl
	local s = Instance.new("UIStroke")
	s.Color = col
	s.Thickness = 1.5
	s.Parent = lbl
	local tc = Instance.new("UITextSizeConstraint")
	tc.MinTextSize = 8
	tc.MaxTextSize = 13
	tc.Parent = lbl
	return bb, lbl
end

local function attachFixed(part: BasePart?, name: string, offsetY: number, width: number, maxDist: number, col: Color3): TextLabel?
	if not part then
		return nil
	end
	local old = part:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local bb, lbl = makeGui(name, offsetY, width, maxDist, col)
	bb.Parent = part
	return lbl
end

local function setState(lbl: TextLabel?, visible: boolean, text: string?, color: Color3?)
	if not lbl or lbl.Parent == nil then
		return
	end
	local bb = lbl.Parent
	if bb and bb:IsA("BillboardGui") then
		bb.Enabled = visible
	end
	if visible and text then
		lbl.Text = text
	end
	if color then
		lbl.TextColor3 = color
		local st = lbl:FindFirstChildOfClass("UIStroke")
		if st then
			st.Color = color
		end
	end
end

local function findPart(folder: Folder, name: string): BasePart?
	local inst = folder:FindFirstChild(name, true)
	if inst and inst:IsA("BasePart") then
		return inst
	end
	return nil
end

local function ensureCache(folder: Folder)
	if cachedMap == folder then
		return
	end
	cachedMap = folder
	crystalsBySlot = {}
	homeSlot = 0
	homeLbl = nil
	for _, d in ipairs(folder:GetDescendants()) do
		if d:IsA("BasePart") and string.sub(d.Name, 1, 11) == "OreCrystal_" then
			local slotNum = tonumber(string.match(d.Name, "^OreCrystal_(%d+)_"))
			if slotNum then
				local list = crystalsBySlot[slotNum]
				if not list then
					list = {}
					crystalsBySlot[slotNum] = list
				end
				table.insert(list, d)
			end
		end
	end
	local hubPart = findPart(folder, "TradeTerminal") or findPart(folder, "CentralHubDeck")
	hubLbl = attachFixed(hubPart, "WpHub", 6.5, 146, 450, Color3.fromRGB(56, 189, 248))
	local solPart = findPart(folder, "SolariaDock") or findPart(folder, "SolariaCore")
	solariaLbl = attachFixed(solPart, "WpSolaria", 7.0, 166, 450, Color3.fromRGB(74, 222, 128))

	local cGui, cLbl = makeGui("WpCrystal", 3.6, 132, 120, Color3.fromRGB(192, 132, 252))
	crystalGui = cGui
	crystalLbl = cLbl
end

local function getMyPos(): Vector3?
	local ch = Players.LocalPlayer.Character
	local hrp = if ch then ch:FindFirstChild("HumanoidRootPart") else nil
	if hrp and hrp:IsA("BasePart") then
		return hrp.Position
	end
	return nil
end

local function withDist(lbl: TextLabel?, text: string, myPos: Vector3?): string
	if not (lbl and myPos) then
		return text
	end
	local bb = lbl.Parent
	local part = if bb then bb.Parent else nil
	if part and part:IsA("BasePart") then
		local dist = math.floor((part.Position - myPos).Magnitude + 0.5)
		return text .. " · " .. tostring(dist) .. "m"
	end
	return text
end

function WaypointController.update(st: StatePayload, lang: Lang, hidden: boolean)
	local folder = Workspace:FindFirstChild(WorldData.MAP_FOLDER)
	if not (folder and folder:IsA("Folder")) then
		return
	end
	ensureCache(folder)

	if hidden then
		setState(crystalLbl, false, nil, nil)
		setState(hubLbl, false, nil, nil)
		setState(solariaLbl, false, nil, nil)
		setState(homeLbl, false, nil, nil)
		return
	end

	local pd = st.playerData
	local myPos = getMyPos()

	-- 1) Tinh thể gần nhất trên hành tinh của bạn
	local cGui = crystalGui
	local cLbl = crystalLbl
	if pd.location == "HOME" and pd.planet.slot > 0 and myPos and cGui and cLbl then
		local list = crystalsBySlot[pd.planet.slot]
		local best: BasePart? = nil
		local bestDist = math.huge
		if list then
			for _, cr in ipairs(list) do
				if cr.Parent ~= nil then
					local d = (cr.Position - myPos).Magnitude
					if d < bestDist then
						bestDist = d
						best = cr
					end
				end
			end
		end
		if best then
			cGui.Parent = best
			local nextCrystal = pd.minesToCrystal <= 1
			local txt = Localization.t(lang, if nextCrystal then "hud_wp_crystal_next" else "hud_wp_crystal")
			local col = if nextCrystal then Color3.fromRGB(250, 204, 21) else Color3.fromRGB(192, 132, 252)
			setState(cLbl, true, withDist(cLbl, txt, myPos), col)
		else
			setState(cLbl, false, nil, nil)
		end
	else
		setState(cLbl, false, nil, nil)
	end

	-- 2) Trạm Chợ
	if pd.location ~= "HUB" then
		local readySell = pd.ore >= GameConfig.TRADE_BATCH
		local txt = Localization.t(lang, if readySell then "hud_wp_hub_sell" else "hud_wp_hub")
		local col = if readySell then Color3.fromRGB(250, 204, 21) else Color3.fromRGB(56, 189, 248)
		setState(hubLbl, true, withDist(hubLbl, txt, myPos), col)
	else
		setState(hubLbl, false, nil, nil)
	end

	-- 3) Solaria-7
	if pd.location ~= "SOLARIA" then
		local bonusReady = pd.solariaReadyIn <= 0
		local txt = Localization.t(lang, if bonusReady then "hud_wp_solaria_bonus" else "hud_wp_solaria")
		local col = if bonusReady then Color3.fromRGB(250, 204, 21) else Color3.fromRGB(74, 222, 128)
		setState(solariaLbl, true, withDist(solariaLbl, txt, myPos), col)
	else
		setState(solariaLbl, false, nil, nil)
	end

	-- 4) Hành tinh của bạn
	if pd.planet.slot > 0 and homeSlot ~= pd.planet.slot then
		if homeLbl and homeLbl.Parent then
			homeLbl.Parent:Destroy()
		end
		homeSlot = pd.planet.slot
		local homePart = findPart(folder, "PlanetPad_" .. tostring(homeSlot)) or findPart(folder, "PlanetCore_" .. tostring(homeSlot))
		homeLbl = attachFixed(homePart, "WpHome", 7.0, 160, 450, Color3.fromRGB(250, 204, 21))
	end
	if pd.location ~= "HOME" and pd.planet.slot > 0 then
		setState(homeLbl, true, withDist(homeLbl, Localization.t(lang, "hud_wp_home"), myPos), Color3.fromRGB(250, 204, 21))
	else
		setState(homeLbl, false, nil, nil)
	end
end

return WaypointController
