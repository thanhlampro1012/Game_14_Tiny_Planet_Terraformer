--!strict
-- STUDIO_COMMAND_BAR_BUILD_MAP.luau
-- Dán vào Command Bar trong Roblox Studio để dựng Quần Đảo Vũ Trụ Tiny Planet Terraformer

local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")

local old = Workspace:FindFirstChild("TinyPlanetMap")
if old then
	old:Destroy()
end
local folder = Instance.new("Folder")
folder.Name = "TinyPlanetMap"
folder.Parent = Workspace

local function mk(name: string, size: Vector3, pos: Vector3, col: Color3, mat: Enum.Material, collide: boolean?, transp: number?, shape: Enum.PartType?): Part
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
	p.Parent = folder
	return p
end

mk("CentralHubDeck", Vector3.new(38, 2, 38), Vector3.new(0, 0, 0), Color3.fromRGB(30, 41, 59), Enum.Material.Metal)
mk("HubRing", Vector3.new(42, 0.5, 42), Vector3.new(0, 1.2, 0), Color3.fromRGB(56, 189, 248), Enum.Material.Neon, false, 0.35)
mk("TradeTerminal", Vector3.new(6, 5, 3), Vector3.new(0, 3.5, -12), Color3.fromRGB(250, 204, 21), Enum.Material.Neon, false)

local centers = {
	Vector3.new(-68, 12, 0),
	Vector3.new(68, 12, 0),
	Vector3.new(0, 12, 74),
	Vector3.new(54, 18, -56),
}
local dirs = {
	Vector3.new(0, 1, 0),
	Vector3.new(0, -1, 0),
	Vector3.new(1, 0.35, 0),
	Vector3.new(-1, 0.35, 0),
	Vector3.new(0, 0.35, 1),
	Vector3.new(0, 0.35, -1),
	Vector3.new(0.7, 0.65, 0.7),
	Vector3.new(-0.7, 0.65, 0.7),
	Vector3.new(0.7, 0.65, -0.7),
	Vector3.new(-0.7, 0.65, -0.7),
	Vector3.new(0.7, -0.4, 0.7),
	Vector3.new(-0.7, -0.4, -0.7),
}
for slot, c in ipairs(centers) do
	mk("PlanetCore_" .. tostring(slot), Vector3.new(32, 32, 32), c, Color3.fromRGB(148, 128, 118), Enum.Material.Slate, true, 0, Enum.PartType.Ball)
	mk("PlanetAtmo_" .. tostring(slot), Vector3.new(38, 38, 38), c, Color3.fromRGB(165, 180, 252), Enum.Material.ForceField, false, 0.85, Enum.PartType.Ball)
	mk("PlanetPad_" .. tostring(slot), Vector3.new(10, 1.2, 10), c + Vector3.new(0, 16.6, 0), Color3.fromRGB(226, 232, 240), Enum.Material.SmoothPlastic)
	for nIdx, dRaw in ipairs(dirs) do
		mk("PlanetNode_" .. tostring(slot) .. "_" .. tostring(nIdx), Vector3.new(3.2, 1.6, 3.2), c + dRaw.Unit * 17.0, Color3.fromRGB(100, 116, 139), Enum.Material.SmoothPlastic, false, 0.25)
	end
end

local sol = Vector3.new(0, 14, -76)
mk("SolariaCore", Vector3.new(30, 30, 30), sol, Color3.fromRGB(34, 197, 94), Enum.Material.Grass, true, 0, Enum.PartType.Ball)
mk("SolariaAtmo", Vector3.new(36, 36, 36), sol, Color3.fromRGB(56, 189, 248), Enum.Material.ForceField, false, 0.62, Enum.PartType.Ball)
mk("SolariaDock", Vector3.new(12, 1.2, 12), sol + Vector3.new(0, 15.6, 0), Color3.fromRGB(250, 204, 21), Enum.Material.Neon, false, 0.2)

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
print("[OK] Built TinyPlanetMap!")
