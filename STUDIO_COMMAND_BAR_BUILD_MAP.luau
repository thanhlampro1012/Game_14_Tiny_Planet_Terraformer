--!strict
-- STUDIO_COMMAND_BAR_BUILD_MAP.luau — TỰ SINH từ tools/map_data.py (KHÔNG SỬA TAY)
-- Dán toàn bộ vào Command Bar của Roblox Studio (chế độ Edit) để dựng lại Workspace.TinyPlanetMap.
-- Các khối chính: CentralHubDeck, TradeTerminal, LeaderboardBoard, ShuttleDockPad, WarpBeacon_1..4,
-- PlanetCore_1..4, PlanetAtmo_*, PlanetPad_*, PlanetNode_<slot>_1..12, OreCrystal_*, SolariaCore, Shuttle.

export type Entry = {
	n: string,
	c: string,
	g: string,
	s: { number },
	p: { number },
	r: { number },
	col: { number },
	m: string,
	sh: string,
	cc: boolean,
	t: number,
	pr: boolean,
}

local MATERIALS: { [string]: Enum.Material } = {
	Plastic = Enum.Material.Plastic,
	SmoothPlastic = Enum.Material.SmoothPlastic,
	Neon = Enum.Material.Neon,
	Wood = Enum.Material.Wood,
	WoodPlanks = Enum.Material.WoodPlanks,
	Marble = Enum.Material.Marble,
	Slate = Enum.Material.Slate,
	Concrete = Enum.Material.Concrete,
	Granite = Enum.Material.Granite,
	Brick = Enum.Material.Brick,
	Foil = Enum.Material.Foil,
	DiamondPlate = Enum.Material.DiamondPlate,
	Metal = Enum.Material.Metal,
	Grass = Enum.Material.Grass,
	Fabric = Enum.Material.Fabric,
	Ice = Enum.Material.Ice,
	Glass = Enum.Material.Glass,
	ForceField = Enum.Material.ForceField,
	Cardboard = Enum.Material.Cardboard,
	Carpet = Enum.Material.Carpet,
	CeramicTiles = Enum.Material.CeramicTiles,
	Leather = Enum.Material.Leather,
	Plaster = Enum.Material.Plaster,
	Rubber = Enum.Material.Rubber,
}

local SHAPES: { [string]: Enum.PartType } = {
	Ball = Enum.PartType.Ball,
	Block = Enum.PartType.Block,
	Cylinder = Enum.PartType.Cylinder,
}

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

local function buildEntries(root: Instance, entries: { Entry })
	for _, e in ipairs(entries) do
		local parent = groupFor(root, e.g)
		local part: Part = if e.c == "SpawnLocation" then Instance.new("SpawnLocation") else Instance.new("Part")
		part.Name = e.n
		part.Anchored = true
		part.CanCollide = e.cc
		part.CanTouch = e.cc
		part.CanQuery = e.cc
		part.Transparency = e.t
		part.Material = MATERIALS[e.m] or Enum.Material.SmoothPlastic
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

local ENTRIES: { Entry } = {
	{ n = "CentralHubDeck", c = "Part", g = "Hub", s = { 2, 48, 48 }, p = { 0, 0, 0 }, r = { 0, 0, 90 }, col = { 30, 41, 59 }, m = "DiamondPlate", sh = "Cylinder", cc = true, t = 0, pr = false },
	{ n = "HubRing", c = "Part", g = "Hub", s = { 0.4, 50, 50 }, p = { 0, 0.3, 0 }, r = { 0, 0, 90 }, col = { 56, 189, 248 }, m = "Neon", sh = "Cylinder", cc = false, t = 0.35, pr = false },
	{ n = "HubCenterEmblem", c = "Part", g = "Hub", s = { 0.3, 10, 10 }, p = { 0, 1.15, 0 }, r = { 0, 0, 90 }, col = { 250, 204, 21 }, m = "Neon", sh = "Cylinder", cc = false, t = 0, pr = false },
	{ n = "TradeTerminal", c = "Part", g = "Hub", s = { 6, 5, 3 }, p = { 13, 3.5, -10 }, r = { 0, 0, 0 }, col = { 51, 65, 85 }, m = "Metal", sh = "Block", cc = true, t = 0, pr = false },
	{ n = "TradeTerminalScreen", c = "Part", g = "Hub", s = { 5, 3, 0.3 }, p = { 13, 4, -8.4 }, r = { 0, 0, 0 }, col = { 250, 204, 21 }, m = "Neon", sh = "Block", cc = false, t = 0, pr = false },
	{ n = "LeaderboardBoard", c = "Part", g = "Hub", s = { 18, 11, 0.8 }, p = { 0, 9.5, -21 }, r = { 0, 0, 0 }, col = { 15, 23, 42 }, m = "SmoothPlastic", sh = "Block", cc = true, t = 0, pr = false },
	{ n = "LeaderboardFrameTop", c = "Part", g = "Hub", s = { 19, 0.6, 1 }, p = { 0, 15.3, -21 }, r = { 0, 0, 0 }, col = { 56, 189, 248 }, m = "Neon", sh = "Block", cc = false, t = 0, pr = false },
	{ n = "LeaderboardPostL", c = "Part", g = "Hub", s = { 1, 4, 1 }, p = { -8, 2, -21 }, r = { 0, 0, 0 }, col = { 71, 85, 105 }, m = "Metal", sh = "Block", cc = true, t = 0, pr = false },
	{ n = "LeaderboardPostR", c = "Part", g = "Hub", s = { 1, 4, 1 }, p = { 8, 2, -21 }, r = { 0, 0, 0 }, col = { 71, 85, 105 }, m = "Metal", sh = "Block", cc = true, t = 0, pr = false },
	{ n = "ShuttleDockPad", c = "Part", g = "Hub", s = { 0.8, 12, 12 }, p = { 0, 1.4, 29 }, r = { 0, 0, 90 }, col = { 226, 232, 240 }, m = "SmoothPlastic", sh = "Cylinder", cc = true, t = 0, pr = false },
	{ n = "HubSpawn", c = "SpawnLocation", g = "Hub", s = { 8, 1, 8 }, p = { 0, 1.5, 12 }, r = { 0, 0, 0 }, col = { 56, 189, 248 }, m = "SmoothPlastic", sh = "Block", cc = true, t = 0, pr = false },
	{ n = "WarpBeacon_1", c = "Part", g = "Hub", s = { 7, 1.6, 1.6 }, p = { -21.5, 4.5, 0 }, r = { 0, 0, 90 }, col = { 139, 92, 246 }, m = "Neon", sh = "Cylinder", cc = false, t = 0, pr = false },
	{ n = "WarpBeacon_2", c = "Part", g = "Hub", s = { 7, 1.6, 1.6 }, p = { 21.5, 4.5, 0 }, r = { 0, 0, 90 }, col = { 139, 92, 246 }, m = "Neon", sh = "Cylinder", cc = false, t = 0, pr = false },
	{ n = "WarpBeacon_3", c = "Part", g = "Hub", s = { 7, 1.6, 1.6 }, p = { 0, 4.5, 21.5 }, r = { 0, 0, 90 }, col = { 139, 92, 246 }, m = "Neon", sh = "Cylinder", cc = false, t = 0, pr = false },
	{ n = "WarpBeacon_4", c = "Part", g = "Hub", s = { 7, 1.6, 1.6 }, p = { 15.2028, 4.5, -15.2028 }, r = { 0, 0, 90 }, col = { 139, 92, 246 }, m = "Neon", sh = "Cylinder", cc = false, t = 0, pr = false },
	{ n = "PlanetCore_1", c = "Part", g = "Planets/Planet_1", s = { 44, 44, 44 }, p = { -96, 24, 0 }, r = { 0, 0, 0 }, col = { 148, 128, 118 }, m = "Slate", sh = "Ball", cc = true, t = 0, pr = false },
	{ n = "PlanetAtmo_1", c = "Part", g = "Planets/Planet_1", s = { 53.68, 53.68, 53.68 }, p = { -96, 24, 0 }, r = { 0, 0, 0 }, col = { 165, 180, 252 }, m = "ForceField", sh = "Ball", cc = false, t = 0.85, pr = false },
	{ n = "PlanetPad_1", c = "Part", g = "Planets/Planet_1", s = { 1, 10, 10 }, p = { -96, 46.3, 0 }, r = { 0, 0, 90 }, col = { 226, 232, 240 }, m = "SmoothPlastic", sh = "Cylinder", cc = true, t = 0, pr = false },
	{ n = "PlanetPadLight_1", c = "Part", g = "Planets/Planet_1", s = { 0.6, 0.3, 0.6 }, p = { -96, 46.95, 0 }, r = { 0, 0, 0 }, col = { 56, 189, 248 }, m = "Neon", sh = "Block", cc = false, t = 0, pr = false },
	{ n = "PlanetNode_1_1", c = "Part", g = "Planets/Planet_1", s = { 5, 0.4, 5 }, p = { -107.6187, 42.7994, 0 }, r = { 0, 0, 31.7175 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_1_2", c = "Part", g = "Planets/Planet_1", s = { 5, 0.4, 5 }, p = { -84.3813, 42.7994, 0 }, r = { 0, 0, -31.7175 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_1_3", c = "Part", g = "Planets/Planet_1", s = { 5, 0.4, 5 }, p = { -96, 35.6187, 18.7994 }, r = { 58.2825, 0, 0 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_1_4", c = "Part", g = "Planets/Planet_1", s = { 5, 0.4, 5 }, p = { -96, 35.6187, -18.7994 }, r = { -58.2825, 0, 0 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_1_5", c = "Part", g = "Planets/Planet_1", s = { 5, 0.4, 5 }, p = { -77.2006, 24, 11.6187 }, r = { 90, 0, -58.2825 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_1_6", c = "Part", g = "Planets/Planet_1", s = { 5, 0.4, 5 }, p = { -114.7994, 24, 11.6187 }, r = { 90, 0, 58.2825 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_1_7", c = "Part", g = "Planets/Planet_1", s = { 5, 0.4, 5 }, p = { -77.2006, 24, -11.6187 }, r = { -90, 0, -58.2825 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_1_8", c = "Part", g = "Planets/Planet_1", s = { 5, 0.4, 5 }, p = { -114.7994, 24, -11.6187 }, r = { -90, 0, 58.2825 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_1_9", c = "Part", g = "Planets/Planet_1", s = { 5, 0.4, 5 }, p = { -96, 12.3813, 18.7994 }, r = { 121.7175, 0, 0 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_1_10", c = "Part", g = "Planets/Planet_1", s = { 5, 0.4, 5 }, p = { -96, 12.3813, -18.7994 }, r = { -121.7175, 0, 0 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_1_11", c = "Part", g = "Planets/Planet_1", s = { 5, 0.4, 5 }, p = { -107.6187, 5.2006, 0 }, r = { 180, 0, 31.7175 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_1_12", c = "Part", g = "Planets/Planet_1", s = { 5, 0.4, 5 }, p = { -84.3813, 5.2006, 0 }, r = { 180, 0, -31.7175 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetRock_1_2", c = "Part", g = "Planets/Planet_1", s = { 2.8, 2.8, 2.8 }, p = { -108.8749, 36.8749, 12.8749 }, r = { 0, 0, 0 }, col = { 120, 104, 96 }, m = "Slate", sh = "Ball", cc = true, t = 0, pr = false },
	{ n = "OreCrystal_1_3", c = "Part", g = "Planets/Planet_1", s = { 1.6, 4.2, 1.6 }, p = { -117.6728, 32.2783, 0 }, r = { 0, 0, 69.0948 }, col = { 168, 85, 247 }, m = "Glass", sh = "Block", cc = false, t = 0.1, pr = false },
	{ n = "PlanetRock_1_4", c = "Part", g = "Planets/Planet_1", s = { 2.8, 2.8, 2.8 }, p = { -83.1251, 36.8749, -12.8749 }, r = { 0, 0, 0 }, col = { 120, 104, 96 }, m = "Slate", sh = "Ball", cc = true, t = 0, pr = false },
	{ n = "PlanetRock_1_5", c = "Part", g = "Planets/Planet_1", s = { 2.8, 2.8, 2.8 }, p = { -88.0429, 24, 20.832 }, r = { 0, 0, 0 }, col = { 120, 104, 96 }, m = "Slate", sh = "Ball", cc = true, t = 0, pr = false },
	{ n = "OreCrystal_1_6", c = "Part", g = "Planets/Planet_1", s = { 1.6, 4.2, 1.6 }, p = { -87.7217, 24, -21.6728 }, r = { -90, 0, -20.9052 }, col = { 168, 85, 247 }, m = "Glass", sh = "Block", cc = false, t = 0.1, pr = false },
	{ n = "PlanetRock_1_7", c = "Part", g = "Planets/Planet_1", s = { 2.8, 2.8, 2.8 }, p = { -75.168, 16.0429, 0 }, r = { 0, 0, 0 }, col = { 120, 104, 96 }, m = "Slate", sh = "Ball", cc = true, t = 0, pr = false },
	{ n = "PlanetRock_1_8", c = "Part", g = "Planets/Planet_1", s = { 2.8, 2.8, 2.8 }, p = { -116.832, 16.0429, 0 }, r = { 0, 0, 0 }, col = { 120, 104, 96 }, m = "Slate", sh = "Ball", cc = true, t = 0, pr = false },
	{ n = "OreCrystal_1_9", c = "Part", g = "Planets/Planet_1", s = { 1.6, 4.2, 1.6 }, p = { -82.6055, 10.6055, -13.3945 }, r = { -135, 0, -35.2644 }, col = { 168, 85, 247 }, m = "Glass", sh = "Block", cc = false, t = 0.1, pr = false },
	{ n = "PlanetRock_1_10", c = "Part", g = "Planets/Planet_1", s = { 2.8, 2.8, 2.8 }, p = { -96, 3.168, 7.9571 }, r = { 0, 0, 0 }, col = { 120, 104, 96 }, m = "Slate", sh = "Ball", cc = true, t = 0, pr = false },
	{ n = "PlanetCore_2", c = "Part", g = "Planets/Planet_2", s = { 44, 44, 44 }, p = { 96, 24, 0 }, r = { 0, 0, 0 }, col = { 148, 128, 118 }, m = "Slate", sh = "Ball", cc = true, t = 0, pr = false },
	{ n = "PlanetAtmo_2", c = "Part", g = "Planets/Planet_2", s = { 53.68, 53.68, 53.68 }, p = { 96, 24, 0 }, r = { 0, 0, 0 }, col = { 165, 180, 252 }, m = "ForceField", sh = "Ball", cc = false, t = 0.85, pr = false },
	{ n = "PlanetPad_2", c = "Part", g = "Planets/Planet_2", s = { 1, 10, 10 }, p = { 96, 46.3, 0 }, r = { 0, 0, 90 }, col = { 226, 232, 240 }, m = "SmoothPlastic", sh = "Cylinder", cc = true, t = 0, pr = false },
	{ n = "PlanetPadLight_2", c = "Part", g = "Planets/Planet_2", s = { 0.6, 0.3, 0.6 }, p = { 96, 46.95, 0 }, r = { 0, 0, 0 }, col = { 56, 189, 248 }, m = "Neon", sh = "Block", cc = false, t = 0, pr = false },
	{ n = "PlanetNode_2_1", c = "Part", g = "Planets/Planet_2", s = { 5, 0.4, 5 }, p = { 84.3813, 42.7994, 0 }, r = { 0, 0, 31.7175 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_2_2", c = "Part", g = "Planets/Planet_2", s = { 5, 0.4, 5 }, p = { 107.6187, 42.7994, 0 }, r = { 0, 0, -31.7175 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_2_3", c = "Part", g = "Planets/Planet_2", s = { 5, 0.4, 5 }, p = { 96, 35.6187, 18.7994 }, r = { 58.2825, 0, 0 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_2_4", c = "Part", g = "Planets/Planet_2", s = { 5, 0.4, 5 }, p = { 96, 35.6187, -18.7994 }, r = { -58.2825, 0, 0 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_2_5", c = "Part", g = "Planets/Planet_2", s = { 5, 0.4, 5 }, p = { 114.7994, 24, 11.6187 }, r = { 90, 0, -58.2825 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_2_6", c = "Part", g = "Planets/Planet_2", s = { 5, 0.4, 5 }, p = { 77.2006, 24, 11.6187 }, r = { 90, 0, 58.2825 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_2_7", c = "Part", g = "Planets/Planet_2", s = { 5, 0.4, 5 }, p = { 114.7994, 24, -11.6187 }, r = { -90, 0, -58.2825 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_2_8", c = "Part", g = "Planets/Planet_2", s = { 5, 0.4, 5 }, p = { 77.2006, 24, -11.6187 }, r = { -90, 0, 58.2825 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_2_9", c = "Part", g = "Planets/Planet_2", s = { 5, 0.4, 5 }, p = { 96, 12.3813, 18.7994 }, r = { 121.7175, 0, 0 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_2_10", c = "Part", g = "Planets/Planet_2", s = { 5, 0.4, 5 }, p = { 96, 12.3813, -18.7994 }, r = { -121.7175, 0, 0 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_2_11", c = "Part", g = "Planets/Planet_2", s = { 5, 0.4, 5 }, p = { 84.3813, 5.2006, 0 }, r = { 180, 0, 31.7175 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_2_12", c = "Part", g = "Planets/Planet_2", s = { 5, 0.4, 5 }, p = { 107.6187, 5.2006, 0 }, r = { 180, 0, -31.7175 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetRock_2_2", c = "Part", g = "Planets/Planet_2", s = { 2.8, 2.8, 2.8 }, p = { 83.1251, 36.8749, 12.8749 }, r = { 0, 0, 0 }, col = { 120, 104, 96 }, m = "Slate", sh = "Ball", cc = true, t = 0, pr = false },
	{ n = "OreCrystal_2_3", c = "Part", g = "Planets/Planet_2", s = { 1.6, 4.2, 1.6 }, p = { 74.3272, 32.2783, 0 }, r = { 0, 0, 69.0948 }, col = { 168, 85, 247 }, m = "Glass", sh = "Block", cc = false, t = 0.1, pr = false },
	{ n = "PlanetRock_2_4", c = "Part", g = "Planets/Planet_2", s = { 2.8, 2.8, 2.8 }, p = { 108.8749, 36.8749, -12.8749 }, r = { 0, 0, 0 }, col = { 120, 104, 96 }, m = "Slate", sh = "Ball", cc = true, t = 0, pr = false },
	{ n = "PlanetRock_2_5", c = "Part", g = "Planets/Planet_2", s = { 2.8, 2.8, 2.8 }, p = { 103.9571, 24, 20.832 }, r = { 0, 0, 0 }, col = { 120, 104, 96 }, m = "Slate", sh = "Ball", cc = true, t = 0, pr = false },
	{ n = "OreCrystal_2_6", c = "Part", g = "Planets/Planet_2", s = { 1.6, 4.2, 1.6 }, p = { 104.2783, 24, -21.6728 }, r = { -90, 0, -20.9052 }, col = { 168, 85, 247 }, m = "Glass", sh = "Block", cc = false, t = 0.1, pr = false },
	{ n = "PlanetRock_2_7", c = "Part", g = "Planets/Planet_2", s = { 2.8, 2.8, 2.8 }, p = { 116.832, 16.0429, 0 }, r = { 0, 0, 0 }, col = { 120, 104, 96 }, m = "Slate", sh = "Ball", cc = true, t = 0, pr = false },
	{ n = "PlanetRock_2_8", c = "Part", g = "Planets/Planet_2", s = { 2.8, 2.8, 2.8 }, p = { 75.168, 16.0429, 0 }, r = { 0, 0, 0 }, col = { 120, 104, 96 }, m = "Slate", sh = "Ball", cc = true, t = 0, pr = false },
	{ n = "OreCrystal_2_9", c = "Part", g = "Planets/Planet_2", s = { 1.6, 4.2, 1.6 }, p = { 109.3945, 10.6055, -13.3945 }, r = { -135, 0, -35.2644 }, col = { 168, 85, 247 }, m = "Glass", sh = "Block", cc = false, t = 0.1, pr = false },
	{ n = "PlanetRock_2_10", c = "Part", g = "Planets/Planet_2", s = { 2.8, 2.8, 2.8 }, p = { 96, 3.168, 7.9571 }, r = { 0, 0, 0 }, col = { 120, 104, 96 }, m = "Slate", sh = "Ball", cc = true, t = 0, pr = false },
	{ n = "PlanetCore_3", c = "Part", g = "Planets/Planet_3", s = { 44, 44, 44 }, p = { 0, 24, 100 }, r = { 0, 0, 0 }, col = { 148, 128, 118 }, m = "Slate", sh = "Ball", cc = true, t = 0, pr = false },
	{ n = "PlanetAtmo_3", c = "Part", g = "Planets/Planet_3", s = { 53.68, 53.68, 53.68 }, p = { 0, 24, 100 }, r = { 0, 0, 0 }, col = { 165, 180, 252 }, m = "ForceField", sh = "Ball", cc = false, t = 0.85, pr = false },
	{ n = "PlanetPad_3", c = "Part", g = "Planets/Planet_3", s = { 1, 10, 10 }, p = { 0, 46.3, 100 }, r = { 0, 0, 90 }, col = { 226, 232, 240 }, m = "SmoothPlastic", sh = "Cylinder", cc = true, t = 0, pr = false },
	{ n = "PlanetPadLight_3", c = "Part", g = "Planets/Planet_3", s = { 0.6, 0.3, 0.6 }, p = { 0, 46.95, 100 }, r = { 0, 0, 0 }, col = { 56, 189, 248 }, m = "Neon", sh = "Block", cc = false, t = 0, pr = false },
	{ n = "PlanetNode_3_1", c = "Part", g = "Planets/Planet_3", s = { 5, 0.4, 5 }, p = { -11.6187, 42.7994, 100 }, r = { 0, 0, 31.7175 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_3_2", c = "Part", g = "Planets/Planet_3", s = { 5, 0.4, 5 }, p = { 11.6187, 42.7994, 100 }, r = { 0, 0, -31.7175 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_3_3", c = "Part", g = "Planets/Planet_3", s = { 5, 0.4, 5 }, p = { 0, 35.6187, 118.7994 }, r = { 58.2825, 0, 0 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_3_4", c = "Part", g = "Planets/Planet_3", s = { 5, 0.4, 5 }, p = { 0, 35.6187, 81.2006 }, r = { -58.2825, 0, 0 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_3_5", c = "Part", g = "Planets/Planet_3", s = { 5, 0.4, 5 }, p = { 18.7994, 24, 111.6187 }, r = { 90, 0, -58.2825 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_3_6", c = "Part", g = "Planets/Planet_3", s = { 5, 0.4, 5 }, p = { -18.7994, 24, 111.6187 }, r = { 90, 0, 58.2825 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_3_7", c = "Part", g = "Planets/Planet_3", s = { 5, 0.4, 5 }, p = { 18.7994, 24, 88.3813 }, r = { -90, 0, -58.2825 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_3_8", c = "Part", g = "Planets/Planet_3", s = { 5, 0.4, 5 }, p = { -18.7994, 24, 88.3813 }, r = { -90, 0, 58.2825 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_3_9", c = "Part", g = "Planets/Planet_3", s = { 5, 0.4, 5 }, p = { 0, 12.3813, 118.7994 }, r = { 121.7175, 0, 0 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_3_10", c = "Part", g = "Planets/Planet_3", s = { 5, 0.4, 5 }, p = { 0, 12.3813, 81.2006 }, r = { -121.7175, 0, 0 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_3_11", c = "Part", g = "Planets/Planet_3", s = { 5, 0.4, 5 }, p = { -11.6187, 5.2006, 100 }, r = { 180, 0, 31.7175 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_3_12", c = "Part", g = "Planets/Planet_3", s = { 5, 0.4, 5 }, p = { 11.6187, 5.2006, 100 }, r = { 180, 0, -31.7175 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetRock_3_2", c = "Part", g = "Planets/Planet_3", s = { 2.8, 2.8, 2.8 }, p = { -12.8749, 36.8749, 112.8749 }, r = { 0, 0, 0 }, col = { 120, 104, 96 }, m = "Slate", sh = "Ball", cc = true, t = 0, pr = false },
	{ n = "OreCrystal_3_3", c = "Part", g = "Planets/Planet_3", s = { 1.6, 4.2, 1.6 }, p = { -21.6728, 32.2783, 100 }, r = { 0, 0, 69.0948 }, col = { 168, 85, 247 }, m = "Glass", sh = "Block", cc = false, t = 0.1, pr = false },
	{ n = "PlanetRock_3_4", c = "Part", g = "Planets/Planet_3", s = { 2.8, 2.8, 2.8 }, p = { 12.8749, 36.8749, 87.1251 }, r = { 0, 0, 0 }, col = { 120, 104, 96 }, m = "Slate", sh = "Ball", cc = true, t = 0, pr = false },
	{ n = "PlanetRock_3_5", c = "Part", g = "Planets/Planet_3", s = { 2.8, 2.8, 2.8 }, p = { 7.9571, 24, 120.832 }, r = { 0, 0, 0 }, col = { 120, 104, 96 }, m = "Slate", sh = "Ball", cc = true, t = 0, pr = false },
	{ n = "OreCrystal_3_6", c = "Part", g = "Planets/Planet_3", s = { 1.6, 4.2, 1.6 }, p = { 8.2783, 24, 78.3272 }, r = { -90, 0, -20.9052 }, col = { 168, 85, 247 }, m = "Glass", sh = "Block", cc = false, t = 0.1, pr = false },
	{ n = "PlanetRock_3_7", c = "Part", g = "Planets/Planet_3", s = { 2.8, 2.8, 2.8 }, p = { 20.832, 16.0429, 100 }, r = { 0, 0, 0 }, col = { 120, 104, 96 }, m = "Slate", sh = "Ball", cc = true, t = 0, pr = false },
	{ n = "PlanetRock_3_8", c = "Part", g = "Planets/Planet_3", s = { 2.8, 2.8, 2.8 }, p = { -20.832, 16.0429, 100 }, r = { 0, 0, 0 }, col = { 120, 104, 96 }, m = "Slate", sh = "Ball", cc = true, t = 0, pr = false },
	{ n = "OreCrystal_3_9", c = "Part", g = "Planets/Planet_3", s = { 1.6, 4.2, 1.6 }, p = { 13.3945, 10.6055, 86.6055 }, r = { -135, 0, -35.2644 }, col = { 168, 85, 247 }, m = "Glass", sh = "Block", cc = false, t = 0.1, pr = false },
	{ n = "PlanetRock_3_10", c = "Part", g = "Planets/Planet_3", s = { 2.8, 2.8, 2.8 }, p = { 0, 3.168, 107.9571 }, r = { 0, 0, 0 }, col = { 120, 104, 96 }, m = "Slate", sh = "Ball", cc = true, t = 0, pr = false },
	{ n = "PlanetCore_4", c = "Part", g = "Planets/Planet_4", s = { 44, 44, 44 }, p = { 80, 30, -80 }, r = { 0, 0, 0 }, col = { 148, 128, 118 }, m = "Slate", sh = "Ball", cc = true, t = 0, pr = false },
	{ n = "PlanetAtmo_4", c = "Part", g = "Planets/Planet_4", s = { 53.68, 53.68, 53.68 }, p = { 80, 30, -80 }, r = { 0, 0, 0 }, col = { 165, 180, 252 }, m = "ForceField", sh = "Ball", cc = false, t = 0.85, pr = false },
	{ n = "PlanetPad_4", c = "Part", g = "Planets/Planet_4", s = { 1, 10, 10 }, p = { 80, 52.3, -80 }, r = { 0, 0, 90 }, col = { 226, 232, 240 }, m = "SmoothPlastic", sh = "Cylinder", cc = true, t = 0, pr = false },
	{ n = "PlanetPadLight_4", c = "Part", g = "Planets/Planet_4", s = { 0.6, 0.3, 0.6 }, p = { 80, 52.95, -80 }, r = { 0, 0, 0 }, col = { 56, 189, 248 }, m = "Neon", sh = "Block", cc = false, t = 0, pr = false },
	{ n = "PlanetNode_4_1", c = "Part", g = "Planets/Planet_4", s = { 5, 0.4, 5 }, p = { 68.3813, 48.7994, -80 }, r = { 0, 0, 31.7175 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_4_2", c = "Part", g = "Planets/Planet_4", s = { 5, 0.4, 5 }, p = { 91.6187, 48.7994, -80 }, r = { 0, 0, -31.7175 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_4_3", c = "Part", g = "Planets/Planet_4", s = { 5, 0.4, 5 }, p = { 80, 41.6187, -61.2006 }, r = { 58.2825, 0, 0 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_4_4", c = "Part", g = "Planets/Planet_4", s = { 5, 0.4, 5 }, p = { 80, 41.6187, -98.7994 }, r = { -58.2825, 0, 0 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_4_5", c = "Part", g = "Planets/Planet_4", s = { 5, 0.4, 5 }, p = { 98.7994, 30, -68.3813 }, r = { 90, 0, -58.2825 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_4_6", c = "Part", g = "Planets/Planet_4", s = { 5, 0.4, 5 }, p = { 61.2006, 30, -68.3813 }, r = { 90, 0, 58.2825 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_4_7", c = "Part", g = "Planets/Planet_4", s = { 5, 0.4, 5 }, p = { 98.7994, 30, -91.6187 }, r = { -90, 0, -58.2825 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_4_8", c = "Part", g = "Planets/Planet_4", s = { 5, 0.4, 5 }, p = { 61.2006, 30, -91.6187 }, r = { -90, 0, 58.2825 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_4_9", c = "Part", g = "Planets/Planet_4", s = { 5, 0.4, 5 }, p = { 80, 18.3813, -61.2006 }, r = { 121.7175, 0, 0 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_4_10", c = "Part", g = "Planets/Planet_4", s = { 5, 0.4, 5 }, p = { 80, 18.3813, -98.7994 }, r = { -121.7175, 0, 0 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_4_11", c = "Part", g = "Planets/Planet_4", s = { 5, 0.4, 5 }, p = { 68.3813, 11.2006, -80 }, r = { 180, 0, 31.7175 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetNode_4_12", c = "Part", g = "Planets/Planet_4", s = { 5, 0.4, 5 }, p = { 91.6187, 11.2006, -80 }, r = { 180, 0, -31.7175 }, col = { 100, 116, 139 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "PlanetRock_4_2", c = "Part", g = "Planets/Planet_4", s = { 2.8, 2.8, 2.8 }, p = { 67.1251, 42.8749, -67.1251 }, r = { 0, 0, 0 }, col = { 120, 104, 96 }, m = "Slate", sh = "Ball", cc = true, t = 0, pr = false },
	{ n = "OreCrystal_4_3", c = "Part", g = "Planets/Planet_4", s = { 1.6, 4.2, 1.6 }, p = { 58.3272, 38.2783, -80 }, r = { 0, 0, 69.0948 }, col = { 168, 85, 247 }, m = "Glass", sh = "Block", cc = false, t = 0.1, pr = false },
	{ n = "PlanetRock_4_4", c = "Part", g = "Planets/Planet_4", s = { 2.8, 2.8, 2.8 }, p = { 92.8749, 42.8749, -92.8749 }, r = { 0, 0, 0 }, col = { 120, 104, 96 }, m = "Slate", sh = "Ball", cc = true, t = 0, pr = false },
	{ n = "PlanetRock_4_5", c = "Part", g = "Planets/Planet_4", s = { 2.8, 2.8, 2.8 }, p = { 87.9571, 30, -59.168 }, r = { 0, 0, 0 }, col = { 120, 104, 96 }, m = "Slate", sh = "Ball", cc = true, t = 0, pr = false },
	{ n = "OreCrystal_4_6", c = "Part", g = "Planets/Planet_4", s = { 1.6, 4.2, 1.6 }, p = { 88.2783, 30, -101.6728 }, r = { -90, 0, -20.9052 }, col = { 168, 85, 247 }, m = "Glass", sh = "Block", cc = false, t = 0.1, pr = false },
	{ n = "PlanetRock_4_7", c = "Part", g = "Planets/Planet_4", s = { 2.8, 2.8, 2.8 }, p = { 100.832, 22.0429, -80 }, r = { 0, 0, 0 }, col = { 120, 104, 96 }, m = "Slate", sh = "Ball", cc = true, t = 0, pr = false },
	{ n = "PlanetRock_4_8", c = "Part", g = "Planets/Planet_4", s = { 2.8, 2.8, 2.8 }, p = { 59.168, 22.0429, -80 }, r = { 0, 0, 0 }, col = { 120, 104, 96 }, m = "Slate", sh = "Ball", cc = true, t = 0, pr = false },
	{ n = "OreCrystal_4_9", c = "Part", g = "Planets/Planet_4", s = { 1.6, 4.2, 1.6 }, p = { 93.3945, 16.6055, -93.3945 }, r = { -135, 0, -35.2644 }, col = { 168, 85, 247 }, m = "Glass", sh = "Block", cc = false, t = 0.1, pr = false },
	{ n = "PlanetRock_4_10", c = "Part", g = "Planets/Planet_4", s = { 2.8, 2.8, 2.8 }, p = { 80, 9.168, -72.0429 }, r = { 0, 0, 0 }, col = { 120, 104, 96 }, m = "Slate", sh = "Ball", cc = true, t = 0, pr = false },
	{ n = "SolariaCore", c = "Part", g = "Solaria", s = { 36, 36, 36 }, p = { 0, 22, -104 }, r = { 0, 0, 0 }, col = { 34, 197, 94 }, m = "Grass", sh = "Ball", cc = true, t = 0, pr = false },
	{ n = "SolariaAtmo", c = "Part", g = "Solaria", s = { 43.92, 43.92, 43.92 }, p = { 0, 22, -104 }, r = { 0, 0, 0 }, col = { 56, 189, 248 }, m = "ForceField", sh = "Ball", cc = false, t = 0.62, pr = false },
	{ n = "SolariaDock", c = "Part", g = "Solaria", s = { 1, 12, 12 }, p = { 0, 40.3, -104 }, r = { 0, 0, 90 }, col = { 250, 204, 21 }, m = "SmoothPlastic", sh = "Cylinder", cc = true, t = 0, pr = false },
	{ n = "SolariaLake_1", c = "Part", g = "Solaria", s = { 0.3, 7, 7 }, p = { -16.7684, 28.405, -104 }, r = { 0, 0, 159.0948 }, col = { 14, 165, 233 }, m = "Glass", sh = "Cylinder", cc = false, t = 0.25, pr = false },
	{ n = "SolariaLake_2", c = "Part", g = "Solaria", s = { 0.3, 7, 7 }, p = { 16.7684, 28.405, -104 }, r = { 0, 0, 20.9052 }, col = { 14, 165, 233 }, m = "Glass", sh = "Cylinder", cc = false, t = 0.25, pr = false },
	{ n = "SolariaLake_3", c = "Part", g = "Solaria", s = { 0.3, 7, 7 }, p = { 6.405, 22, -87.2316 }, r = { 90, 0, 69.0948 }, col = { 14, 165, 233 }, m = "Glass", sh = "Cylinder", cc = false, t = 0.25, pr = false },
	{ n = "SolariaLake_4", c = "Part", g = "Solaria", s = { 0.3, 7, 7 }, p = { -6.405, 22, -87.2316 }, r = { 90, 0, 110.9052 }, col = { 14, 165, 233 }, m = "Glass", sh = "Cylinder", cc = false, t = 0.25, pr = false },
	{ n = "ShuttleBody", c = "Part", g = "@Shuttle", s = { 4, 3, 10 }, p = { 0, 26, 36 }, r = { 0, 0, 0 }, col = { 241, 245, 249 }, m = "SmoothPlastic", sh = "Block", cc = false, t = 0, pr = true },
	{ n = "ShuttleNose", c = "Part", g = "@Shuttle", s = { 3.6, 3.6, 3.6 }, p = { 0, 26, 30.8 }, r = { 0, 0, 0 }, col = { 241, 245, 249 }, m = "SmoothPlastic", sh = "Ball", cc = false, t = 0, pr = false },
	{ n = "ShuttleCockpit", c = "Part", g = "@Shuttle", s = { 2.6, 1.4, 3 }, p = { 0, 27.6, 33 }, r = { 0, 0, 0 }, col = { 56, 189, 248 }, m = "Glass", sh = "Block", cc = false, t = 0.2, pr = false },
	{ n = "ShuttleWingL", c = "Part", g = "@Shuttle", s = { 5, 0.4, 4 }, p = { -4.4, 25.4, 37.5 }, r = { 0, 0, 0 }, col = { 59, 130, 246 }, m = "Metal", sh = "Block", cc = false, t = 0, pr = false },
	{ n = "ShuttleWingR", c = "Part", g = "@Shuttle", s = { 5, 0.4, 4 }, p = { 4.4, 25.4, 37.5 }, r = { 0, 0, 0 }, col = { 59, 130, 246 }, m = "Metal", sh = "Block", cc = false, t = 0, pr = false },
	{ n = "ShuttleFin", c = "Part", g = "@Shuttle", s = { 0.4, 3, 3 }, p = { 0, 28.6, 39.6 }, r = { 0, 0, 0 }, col = { 59, 130, 246 }, m = "Metal", sh = "Block", cc = false, t = 0, pr = false },
	{ n = "ShuttleEngine", c = "Part", g = "@Shuttle", s = { 2.2, 2.2, 2.2 }, p = { 0, 26, 41.4 }, r = { 0, 0, 0 }, col = { 251, 146, 60 }, m = "Neon", sh = "Ball", cc = false, t = 0, pr = false },
}

local old = workspace:FindFirstChild("TinyPlanetMap")
if old then
	old:Destroy()
end
local root = Instance.new("Folder")
root.Name = "TinyPlanetMap"
buildEntries(root, ENTRIES)
root.Parent = workspace
print("[TinyPlanet] Đã dựng " .. tostring(#ENTRIES) .. " khối vào Workspace.TinyPlanetMap")
