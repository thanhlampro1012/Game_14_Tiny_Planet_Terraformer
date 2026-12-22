--!strict
-- src/shared/GameConfig.luau
-- Cấu hình 4 Tiểu hành tinh cầu 3D, Trạm Không Gian Trung Tâm, Solaria-7 AI & 5 Công trình Terraform

local GameConfig = {
	MAP_FOLDER_NAME = "TinyPlanetMap",
	STARTING_ORE = 40,
	STARTING_CRYSTAL = 10,
	STARTING_CREDITS = 220,

	PLANET_RADIUS = 16,
	MAX_BUILD_NODES = 12,
	HUB_POS = Vector3.new(0, 4, 0),
	SOLARIA_POS = Vector3.new(0, 14, -76),

	PLANET_CENTERS = {
		Vector3.new(-68, 12, 0),
		Vector3.new(68, 12, 0),
		Vector3.new(0, 12, 74),
		Vector3.new(54, 18, -56),
	},

	-- 12 hướng đơn vị đều trên mặt cầu (chuẩn hóa khi dựng node)
	NODE_DIRECTIONS = {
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
	},

	BUILDINGS = {
		{ id = "solar", nameEn = "Solar Array", nameVi = "Pin Mặt Trời", oreCost = 15, o2 = 0, water = 0, green = 0, energy = 18, color = { 250, 204, 21 } },
		{ id = "water", nameEn = "Water Pump", nameVi = "Trạm Nước", oreCost = 20, o2 = 6, water = 22, green = 4, energy = 0, color = { 56, 189, 248 } },
		{ id = "biodome", nameEn = "Bio-Dome", nameVi = "Vòm Sinh Thái", oreCost = 25, o2 = 18, water = 6, green = 24, energy = 0, color = { 34, 197, 94 } },
		{ id = "miner", nameEn = "Auto-Miner", nameVi = "Drone Đào Quặng", oreCost = 30, o2 = 0, water = 0, green = 0, energy = 6, color = { 249, 115, 22 } },
		{ id = "beacon", nameEn = "Trade Beacon", nameVi = "Đèn Giao Thương", oreCost = 40, o2 = 8, water = 8, green = 8, energy = 10, color = { 168, 85, 247 } },
	},

	ORE_SELL_RATE = 8,
	F2P_UPGRADES = {
		{ id = "laser_drill", nameEn = "Laser Drill Mk.II", nameVi = "Khoan Laser Mk.II", baseCost = 160, stepCost = 130, maxLevel = 5 },
		{ id = "drone_speed", nameEn = "Drone Overclock", nameVi = "Tốc Độ Drone", baseCost = 180, stepCost = 150, maxLevel = 5 },
		{ id = "aurora_ring", nameEn = "Aurora Shield", nameVi = "Vòng Cực Quang", baseCost = 240, stepCost = 180, maxLevel = 5 },
		{ id = "rocket_boost", nameEn = "Warp Thruster", nameVi = "Động Cơ Tên Lửa", baseCost = 200, stepCost = 150, maxLevel = 5 },
	},

	GIFTCODES = {
		PLANET14 = 250,
		TERRAFORM = 300,
		DEVORBIT = 400,
	},

	DAILY_REWARDS = { 100, 160, 220, 300, 420, 560, 850 },
	DAILY_QUEST_GOAL = 3,
	DAILY_QUEST_REWARD = 320,
}

return GameConfig
