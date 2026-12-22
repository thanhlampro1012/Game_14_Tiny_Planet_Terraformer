--!strict
-- src/server/MapBuilder.luau
-- Dựng vũ trụ từ MapLayout (sinh từ tools/map_data.py), ghép model công trình 3D (Pha 1.1),
-- đổi skin/khí quyển hành tinh theo Terraform, trang trí Solaria-7 và Bảng Xếp Hạng 3D (Pha 3.2).

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildingModels = require(Shared:WaitForChild("BuildingModels"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local MapLayout = require(Shared:WaitForChild("MapLayout"))
local WorldData = require(Shared:WaitForChild("WorldData"))

local MapBuilder = {}


local MATERIALS: { [string]: Enum.Material } = {
	SmoothPlastic = Enum.Material.SmoothPlastic,
	Neon = Enum.Material.Neon,
	Slate = Enum.Material.Slate,
	Metal = Enum.Material.Metal,
	DiamondPlate = Enum.Material.DiamondPlate,
	Concrete = Enum.Material.Concrete,
	Glass = Enum.Material.Glass,
	Grass = Enum.Material.Grass,
	Wood = Enum.Material.Wood,
	Ice = Enum.Material.Ice,
	Foil = Enum.Material.Foil,
	ForceField = Enum.Material.ForceField,
}

local SHAPES: { [string]: Enum.PartType } = {
	Ball = Enum.PartType.Ball,
	Block = Enum.PartType.Block,
	Cylinder = Enum.PartType.Cylinder,
}

local function mat(name: string): Enum.Material
	return MATERIALS[name] or Enum.Material.SmoothPlastic
end

local function v3(t: WorldData.V3): Vector3
	return Vector3.new(t.x, t.y, t.z)
end

local function groupFor(root: Instance, path: string): Instance
	if path == "" then
		return root
	end
	local cur: Instance = root
	for seg in string.gmatch(path, "[^/]+") do
		local isModel = string.sub(seg, 1, 1) == "@"
		local name = if isModel then string.sub(seg, 2) else seg
		local nextInst = cur:FindFirstChild(name)
		if not nextInst then
			local created: Instance = if isModel then Instance.new("Model") else Instance.new("Folder")
			created.Name = name
			created.Parent = cur
			nextInst = created
		end
		cur = nextInst :: Instance
	end
	return cur
end

local function buildEntries(root: Instance)
	for _, e in ipairs(MapLayout) do
		local parent = groupFor(root, e.g)
		local part: Part = if e.c == "SpawnLocation" then Instance.new("SpawnLocation") else Instance.new("Part")
		part.Name = e.n
		part.Anchored = true
		part.CanCollide = e.cc
		part.CanTouch = e.cc
		part.CanQuery = e.cc
		part.Transparency = e.t
		part.Material = mat(e.m)
		part.Shape = SHAPES[e.sh] or Enum.PartType.Block
		part.Color = Color3.fromRGB(e.col[1], e.col[2], e.col[3])
		part.Size = Vector3.new(e.s[1], e.s[2], e.s[3])
		part.CFrame = CFrame.new(e.p[1], e.p[2], e.p[3]) * CFrame.Angles(math.rad(e.r[1]), math.rad(e.r[2]), math.rad(e.r[3]))
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		if part:IsA("SpawnLocation") then
			part.Neutral = true
			part.Enabled = true
		end
		part.Parent = parent
		if e.pr and parent:IsA("Model") then
			parent.PrimaryPart = part
		end
	end
end

local function light(parent: BasePart, color: Color3, range: number, brightness: number)
	if parent:FindFirstChildOfClass("PointLight") then
		return
	end
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Parent = parent
end

-- Ghép model công trình từ BuildingModels, đặt theo CFrame (up = pháp tuyến mặt cầu)
function MapBuilder.buildModel(buildingId: string, cf: CFrame, parent: Instance, name: string): Model?
	local defs = BuildingModels[buildingId]
	if not defs then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = name
	model:SetAttribute("BuildingId", buildingId)
	for _, d in ipairs(defs) do
		local p = Instance.new("Part")
		p.Name = d.n
		p.Anchored = true
		p.CanCollide = d.n == "Base"
		p.CanQuery = d.n == "Base"
		p.CanTouch = false
		p.Size = Vector3.new(d.s[1], d.s[2], d.s[3])
		p.Color = Color3.fromRGB(d.col[1], d.col[2], d.col[3])
		p.Material = mat(d.m)
		p.Shape = SHAPES[d.sh] or Enum.PartType.Block
		p.Transparency = d.t
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CFrame = cf * CFrame.new(d.o[1], d.o[2], d.o[3]) * CFrame.Angles(math.rad(d.r[1]), math.rad(d.r[2]), math.rad(d.r[3]))
		if d.glow then
			light(p, p.Color, 10, 1.4)
		end
		p.Parent = model
		if d.n == "Base" then
			model.PrimaryPart = p
		end
		if d.spin then
			p:SetAttribute("SpinAxis", cf.UpVector)
			p:SetAttribute("SpinSpeed", if buildingId == "miner" then 9 else 1.6)
			CollectionService:AddTag(p, GameConfig.SPIN_TAG)
		end
	end
	model.Parent = parent
	return model
end

-- CFrame đặt công trình tại node: up = pháp tuyến, nhìn về hướng tiếp tuyến "bắc" ổn định
function MapBuilder.nodeCFrame(center: Vector3, nodeIdx: number, radius: number): CFrame
	local d = WorldData.NODE_DIRS[nodeIdx]
	local up = v3(d).Unit
	local hint = if math.abs(up.Y) < 0.95 then Vector3.yAxis else -Vector3.zAxis
	local forward = (hint - up * hint:Dot(up)).Unit
	local pos = center + up * (radius + 0.3)
	return CFrame.lookAt(pos, pos + forward, up)
end

-- Skin + giai đoạn Terraform: màu lõi, khí quyển, mây
function MapBuilder.applyPlanetLook(folder: Folder, slot: number, pct: number, skin: GameConfig.SkinSpec)
	local core = folder:FindFirstChild("PlanetCore_" .. tostring(slot), true)
	local atmo = folder:FindFirstChild("PlanetAtmo_" .. tostring(slot), true)
	if core and core:IsA("BasePart") then
		core.Material = mat(skin.material)
		local base = Color3.fromRGB(skin.color[1], skin.color[2], skin.color[3])
		if skin.id == "default" then
			-- đá bụi → xanh dần theo Terraform
			local lush = Color3.fromRGB(74, 222, 128)
			core.Color = base:Lerp(lush, math.clamp(pct / 100, 0, 1))
			core.Material = if pct >= 75 then Enum.Material.Grass else Enum.Material.Slate
		else
			core.Color = base
		end
		core.Transparency = if skin.material == "Glass" then 0.08 else 0
	end
	if atmo and atmo:IsA("BasePart") then
		atmo.Transparency = math.clamp(0.9 - (pct / 100) * 0.32, 0.55, 0.9)
		atmo.Color = Color3.fromRGB(165, 180, 252):Lerp(Color3.fromRGB(56, 189, 248), math.clamp(pct / 100, 0, 1))
	end
end

-- Bảng xếp hạng 3D (SurfaceGui trên LeaderboardBoard)
local boardRows: { TextLabel } = {}

local function setupLeaderboard(folder: Folder)
	local board = folder:FindFirstChild("LeaderboardBoard", true)
	if not (board and board:IsA("BasePart")) or board:FindFirstChildOfClass("SurfaceGui") then
		return
	end
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Back
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 40
	sg.LightInfluence = 0
	sg.Parent = board
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 6)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Parent = sg
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 14)
	pad.Parent = sg
	local function row(order: number, h: number, color: Color3, font: Enum.Font): TextLabel
		local l = Instance.new("TextLabel")
		l.LayoutOrder = order
		l.Size = UDim2.new(0.94, 0, 0, h)
		l.BackgroundTransparency = 1
		l.TextColor3 = color
		l.Font = font
		l.TextScaled = true
		l.Text = ""
		l.Parent = sg
		return l
	end
	row(1, 44, Color3.fromRGB(250, 204, 21), Enum.Font.GothamBlack).Text = "TOP GREENEST PLANETS"
	row(2, 30, Color3.fromRGB(125, 211, 252), Enum.Font.GothamBold).Text = "HÀNH TINH XANH NHẤT SERVER"
	for i = 1, 5 do
		table.insert(boardRows, row(2 + i, 52, Color3.fromRGB(241, 245, 249), Enum.Font.GothamMedium))
	end
end

export type BoardRow = { name: string, pct: number, likes: number }

function MapBuilder.updateLeaderboard(rows: { BoardRow })
	for i, label in ipairs(boardRows) do
		local r = rows[i]
		if r then
			local medal = if i == 1 then "🥇 " elseif i == 2 then "🥈 " elseif i == 3 then "🥉 " else tostring(i) .. ". "
			label.Text = string.format("%s%s   %d%%   ♥ %d", medal, r.name, r.pct, r.likes)
		else
			label.Text = ""
		end
	end
end

local function decorate(folder: Folder)
	for _, d in ipairs(folder:GetDescendants()) do
		if d:IsA("BasePart") then
			if string.sub(d.Name, 1, 11) == "OreCrystal_" then
				light(d, Color3.fromRGB(192, 132, 252), 12, 1.2)
				if not d:FindFirstChild("MineAttachment") then
					local a = Instance.new("Attachment")
					a.Name = "MineAttachment"
					a.Parent = d
				end
			elseif string.sub(d.Name, 1, 15) == "PlanetPadLight_" or d.Name == "HubCenterEmblem" or string.sub(d.Name, 1, 11) == "WarpBeacon_" then
				light(d, d.Color, 16, 1.5)
			elseif d.Name == "ShuttleEngine" then
				light(d, d.Color, 14, 2)
				if not d:FindFirstChildOfClass("Trail") then
					local a0 = Instance.new("Attachment")
					a0.Position = Vector3.new(0, 0.6, 0)
					a0.Parent = d
					local a1 = Instance.new("Attachment")
					a1.Position = Vector3.new(0, -0.6, 0)
					a1.Parent = d
					local tr = Instance.new("Trail")
					tr.Attachment0 = a0
					tr.Attachment1 = a1
					tr.Lifetime = 0.8
					tr.Color = ColorSequence.new(Color3.fromRGB(251, 146, 60), Color3.fromRGB(250, 204, 21))
					tr.Transparency = NumberSequence.new(0.2, 1)
					tr.LightEmission = 1
					tr.Parent = d
				end
			elseif d.Name == "TradeTerminalScreen" then
				light(d, d.Color, 12, 1.2)
			elseif d.Name == "TradeTerminal" and not d:FindFirstChildOfClass("ProximityPrompt") then
				local pp = Instance.new("ProximityPrompt")
				pp.Name = "SellPrompt"
				pp.ActionText = "SELL 10 ORE / BÁN 10 QUẶNG"
				pp.ObjectText = "Trade Hub · Trạm Chợ"
				pp.KeyboardKeyCode = Enum.KeyCode.R
				pp.GamepadKeyCode = Enum.KeyCode.ButtonR1
				pp.HoldDuration = 0
				pp.MaxActivationDistance = 14
				pp.RequiresLineOfSight = false
				pp.Parent = d
			end
		end
	end
	-- Tàu con thoi do client tự bay theo spline → luôn giữ trên client kể cả khi bật StreamingEnabled
	local shuttle = folder:FindFirstChild("Shuttle")
	if shuttle and shuttle:IsA("Model") then
		shuttle.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	end
	-- Solaria-7: hành tinh mẫu đã Terraform 100% với công trình thật
	local solaria = folder:FindFirstChild("Solaria")
	if solaria and not solaria:FindFirstChild("SolariaBuildings") then
		local holder = Instance.new("Folder")
		holder.Name = "SolariaBuildings"
		holder.Parent = solaria
		local ids = { "biodome", "water", "solar", "biodome", "beacon", "water", "biodome", "solar", "miner", "biodome" }
		local c = v3(WorldData.SOLARIA_CENTER)
		for i, id in ipairs(ids) do
			local d = WorldData.NODE_DIRS[i + 2]
			if d then
				MapBuilder.buildModel(id, MapBuilder.nodeCFrame(c, i + 2, WorldData.SOLARIA_RADIUS), holder, "Solaria_" .. id .. "_" .. tostring(i))
			end
		end
	end
	setupLeaderboard(folder)
end

local function setupLighting()
	Lighting.ClockTime = 0.3
	Lighting.Brightness = 2.2
	Lighting.Ambient = Color3.fromRGB(110, 120, 160)
	Lighting.OutdoorAmbient = Color3.fromRGB(90, 100, 140)
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 1
	if not Lighting:FindFirstChildOfClass("Sky") then
		local sky = Instance.new("Sky")
		sky.StarCount = 5000
		sky.CelestialBodiesShown = false
		sky.Parent = Lighting
	end
	if not Lighting:FindFirstChildOfClass("BloomEffect") then
		local b = Instance.new("BloomEffect")
		b.Intensity = 0.6
		b.Size = 28
		b.Threshold = 0.9
		b.Parent = Lighting
	end
	if not Lighting:FindFirstChildOfClass("ColorCorrectionEffect") then
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Saturation = 0.15
		cc.Contrast = 0.05
		cc.Parent = Lighting
	end
end

function MapBuilder.sellPrompt(folder: Folder): ProximityPrompt?
	local term = folder:FindFirstChild("TradeTerminal", true)
	local pp = if term then term:FindFirstChildOfClass("ProximityPrompt") else nil
	return pp
end

function MapBuilder.ensureMapBuilt(): Folder
	local existing = Workspace:FindFirstChild(GameConfig.MAP_FOLDER_NAME)
	local folder: Folder
	if existing and existing:IsA("Folder") then
		folder = existing
	else
		folder = Instance.new("Folder")
		folder.Name = GameConfig.MAP_FOLDER_NAME
		buildEntries(folder)
		folder.Parent = Workspace
	end
	decorate(folder)
	setupLighting()
	return folder
end

return MapBuilder
