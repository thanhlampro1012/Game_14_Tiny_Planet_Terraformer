--!strict
-- src/server/MapBuilder.luau
-- Dựng Quần Đảo Vũ Trụ: Trạm Không Gian Trung Tâm, 4 Tiểu Hành Tinh Cầu 3D (12 nút bề mặt), và Solaria-7 AI

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))

local MapBuilder = {}

local function mk(parent: Instance, name: string, size: Vector3, pos: Vector3, col: Color3, mat: Enum.Material, collide: boolean?, transp: number?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Position = pos
	p.Color = col
	p.Material = mat
	p.Anchored = true
	p.CanCollide = if collide == nil then true else collide
	p.Transparency = transp or 0
	if shape then
		p.Shape = shape
	end
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

function MapBuilder.updatePlanetAtmosphere(mapFolder: Folder, slot: number, terraformPct: number)
	local core = mapFolder:FindFirstChild("PlanetCore_" .. tostring(slot))
	local atmo = mapFolder:FindFirstChild("PlanetAtmo_" .. tostring(slot))
	if core and core:IsA("BasePart") then
		if terraformPct >= 100 then
			core.Color = Color3.fromRGB(34, 197, 94)
		elseif terraformPct >= 75 then
			core.Color = Color3.fromRGB(52, 211, 153)
		elseif terraformPct >= 50 then
			core.Color = Color3.fromRGB(56, 189, 248)
		elseif terraformPct >= 25 then
			core.Color = Color3.fromRGB(100, 149, 237)
		else
			core.Color = Color3.fromRGB(148, 128, 118)
		end
	end
	if atmo and atmo:IsA("BasePart") then
		atmo.Transparency = math.clamp(0.88 - (terraformPct / 100) * 0.35, 0.5, 0.9)
		atmo.Color = if terraformPct >= 75 then Color3.fromRGB(56, 189, 248) else Color3.fromRGB(165, 180, 252)
	end
end

function MapBuilder.ensureMapBuilt(): Folder
	local existing = Workspace:FindFirstChild(GameConfig.MAP_FOLDER_NAME)
	if existing and existing:IsA("Folder") then
		return existing
	end

	local folder = Instance.new("Folder")
	folder.Name = GameConfig.MAP_FOLDER_NAME
	folder.Parent = Workspace

	-- Trạm Không Gian Trung Tâm (Trade Hub)
	mk(folder, "CentralHubDeck", Vector3.new(38, 2, 38), Vector3.new(0, 0, 0), Color3.fromRGB(30, 41, 59), Enum.Material.Metal)
	mk(folder, "HubRing", Vector3.new(42, 0.5, 42), Vector3.new(0, 1.2, 0), Color3.fromRGB(56, 189, 248), Enum.Material.Neon, false, 0.35)
	mk(folder, "TradeTerminal", Vector3.new(6, 5, 3), Vector3.new(0, 3.5, -12), Color3.fromRGB(250, 204, 21), Enum.Material.Neon, false)

	-- 4 Tiểu hành tinh cầu 3D của người chơi
	local r = GameConfig.PLANET_RADIUS
	for slot, center in ipairs(GameConfig.PLANET_CENTERS) do
		mk(folder, "PlanetCore_" .. tostring(slot), Vector3.new(r * 2, r * 2, r * 2), center, Color3.fromRGB(148, 128, 118), Enum.Material.Slate, true, 0, Enum.PartType.Ball)
		mk(folder, "PlanetAtmo_" .. tostring(slot), Vector3.new(r * 2.38, r * 2.38, r * 2.38), center, Color3.fromRGB(165, 180, 252), Enum.Material.ForceField, false, 0.85, Enum.PartType.Ball)
		-- Bệ đứng đón tàu ngay phía trên cực Bắc
		mk(folder, "PlanetPad_" .. tostring(slot), Vector3.new(10, 1.2, 10), center + Vector3.new(0, r + 0.6, 0), Color3.fromRGB(226, 232, 240), Enum.Material.SmoothPlastic)

		for nIdx, dirRaw in ipairs(GameConfig.NODE_DIRECTIONS) do
			local dir = dirRaw.Unit
			local nodePos = center + dir * (r + 1.0)
			mk(folder, "PlanetNode_" .. tostring(slot) .. "_" .. tostring(nIdx), Vector3.new(3.2, 1.6, 3.2), nodePos, Color3.fromRGB(100, 116, 139), Enum.Material.SmoothPlastic, false, 0.25)
		end
	end

	-- Hành tinh láng giềng AI: Solaria-7 (đã Terraform 100% tươi xanh!)
	local solCenter = GameConfig.SOLARIA_POS
	mk(folder, "SolariaCore", Vector3.new(30, 30, 30), solCenter, Color3.fromRGB(34, 197, 94), Enum.Material.Grass, true, 0, Enum.PartType.Ball)
	mk(folder, "SolariaAtmo", Vector3.new(36, 36, 36), solCenter, Color3.fromRGB(56, 189, 248), Enum.Material.ForceField, false, 0.62, Enum.PartType.Ball)
	mk(folder, "SolariaDock", Vector3.new(12, 1.2, 12), solCenter + Vector3.new(0, 15.6, 0), Color3.fromRGB(250, 204, 21), Enum.Material.Neon, false, 0.2)

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "HubSpawn"
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.Position = Vector3.new(0, 1.5, 10)
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Color = Color3.fromRGB(56, 189, 248)
	spawn.Parent = folder

	Lighting.ClockTime = 0.2
	Lighting.Brightness = 2.0
	Lighting.Ambient = Color3.fromRGB(95, 108, 140)
	Lighting.OutdoorAmbient = Color3.fromRGB(70, 82, 120)
	return folder
end

return MapBuilder
