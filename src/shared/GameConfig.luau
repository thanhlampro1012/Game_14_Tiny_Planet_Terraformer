--!strict
-- src/shared/GameConfig.luau
-- Cấu hình Game 14: Tiny Planet Terraformer (không require module khác → test được bằng luau CLI).
-- Hình học (tâm hành tinh, 12 hướng node, đường bay tàu) nằm ở WorldData.luau sinh từ tools/map_data.py.

export type BuildingSpec = {
	id: string,
	nameEn: string,
	nameVi: string,
	ore: number,
	crystal: number,
	o2: number,
	water: number,
	green: number,
	energy: number,
	color: { number },
}

export type UpgradeSpec = {
	id: string,
	nameEn: string,
	nameVi: string,
	baseCost: number,
	stepCost: number,
	maxLevel: number,
}

export type SkinSpec = {
	id: string,
	nameEn: string,
	nameVi: string,
	cost: number,
	material: string,
	color: { number },
	unlockAchievement: string?,
}

export type AchievementSpec = {
	id: string,
	nameEn: string,
	nameVi: string,
	stat: string,
	goal: number,
	badgeId: number,
}

export type QuestSpec = {
	id: string,
	nameEn: string,
	nameVi: string,
	stat: string,
	goal: number,
	reward: number,
}

local GameConfig = {
	MAP_FOLDER_NAME = "TinyPlanetMap",
	MAX_PLAYERS = 4, -- 4 hành tinh = 4 người/server (đặt Max Players = 4 khi publish)
	STARTING_ORE = 40,
	STARTING_CRYSTAL = 6,
	STARTING_CREDITS = 220,
	MAX_BUILD_NODES = 12,
	VIP_BUILD_DISCOUNT = 0.2, -- GamePass VIP Kiến Trúc Sư: −20% quặng khi xây (tái chế vẫn lỗ → không farm)
	FLY_COOLDOWN = 1.2,
	SPIN_TAG = "TP_Spin", -- khối quay/xoay quanh tâm do CLIENT tự diễn hoạt (không tốn băng thông)
	LEADERBOARD_REFRESH = 3,

	-- Đào quặng [E]: chỉ khi đứng trên hành tinh của mình
	MINE_BASE = 3, -- vòng 5: 6 quặng/0.6s làm đạt 100% sau ~25s → giảm còn ~2–3 phút cho người mới
	MINE_PER_DRILL = 1,
	MINE_COOLDOWN = 0.9,
	MINE_RANGE = 16, -- tối đa cao hơn mặt đất (stud)
	CRYSTAL_EVERY = 8, -- mỗi 8 lần đào được +1 Tinh Thể
	RECYCLE_REFUND = 0.5,

	-- Bán quặng [R]: ở Trạm Chợ, hoặc từ xa nếu đã có Đèn Giao Thương
	TRADE_BATCH = 10,
	ORE_SELL_RATE = 3,
	TRADE_BEACON_BONUS = 2,
	TRADE_AURORA_PER_LEVEL = 0.1,
	HUB_RANGE = 40,

	-- Solaria-7: thưởng thám hiểm có hồi chiêu (chống bay qua lại farm)
	SOLARIA_COOLDOWN = 60,
	SOLARIA_COOLDOWN_PER_BOOST = 6,
	SOLARIA_ORE = 5,
	SOLARIA_ORE_PER_BOOST = 2,
	SOLARIA_CRYSTAL = 2,

	-- Drone tự động mỗi 2 giây
	DRONE_TICK = 2.0,
	DRONE_ORE_PER_MINER = 2,
	DRONE_SPEED_PER_LEVEL = 0.25,
	DRONE_CREDITS_PER_BEACON = 4,

	-- Ghé thăm & Like (Pha 3.1)
	LIKE_REWARD_TARGET = 25,
	LIKE_REWARD_GIVER = 5,
	LIKE_RANGE = 60,

	-- Trọng lực hướng tâm (Pha 1.2) — dùng ở client
	PLANET_GRAVITY = 110,
	GRAVITY_INFLUENCE = 34,
	SPHERE_WALK_SPEED = 16,
	SPHERE_JUMP_SPEED = 42,
	SAFETY_Y = -80, -- rơi khỏi vũ trụ → đưa về hành tinh nhà

	-- Mưa sao băng & cực quang (Pha 2.1)
	METEOR_BURST = 10,
	METEOR_INTERVAL = 14,
	METEOR_SMALL = 3,
	AURORA_SEGMENTS = 28,
	AURORA_PASS_MIN_PCT = 50,
	SHUTTLE_LOOP_SEC = 70,

	BUILDINGS = {
		{ id = "solar", nameEn = "Solar Array", nameVi = "Pin Mặt Trời", ore = 30, crystal = 0, o2 = 0, water = 0, green = 0, energy = 30, color = { 250, 204, 21 } },
		{ id = "water", nameEn = "Water Pump", nameVi = "Trạm Nước", ore = 40, crystal = 0, o2 = 8, water = 30, green = 6, energy = 0, color = { 56, 189, 248 } },
		{ id = "biodome", nameEn = "Bio-Dome", nameVi = "Vòm Sinh Thái", ore = 55, crystal = 2, o2 = 26, water = 8, green = 30, energy = 0, color = { 34, 197, 94 } },
		{ id = "miner", nameEn = "Auto-Miner", nameVi = "Drone Đào Quặng", ore = 60, crystal = 0, o2 = 0, water = 0, green = 0, energy = 10, color = { 249, 115, 22 } },
		-- Đèn: công trình kinh tế (bán từ xa, +Credits mỗi nhịp drone) — chỉ thêm Điện để không thể spam 1 loại đạt 100%
		{ id = "beacon", nameEn = "Trade Beacon", nameVi = "Đèn Giao Thương", ore = 90, crystal = 4, o2 = 0, water = 0, green = 0, energy = 10, color = { 168, 85, 247 } },
	} :: { BuildingSpec },

	F2P_UPGRADES = {
		{ id = "laser_drill", nameEn = "Laser Drill Mk.II", nameVi = "Khoan Laser Mk.II", baseCost = 160, stepCost = 130, maxLevel = 5 },
		{ id = "drone_speed", nameEn = "Drone Overclock", nameVi = "Tăng Tốc Drone", baseCost = 180, stepCost = 150, maxLevel = 5 },
		{ id = "aurora_ring", nameEn = "Aurora Trade Ring", nameVi = "Vòng Giao Thương Cực Quang", baseCost = 240, stepCost = 180, maxLevel = 5 },
		{ id = "rocket_boost", nameEn = "Warp Thruster", nameVi = "Động Cơ Bước Nhảy", baseCost = 200, stepCost = 150, maxLevel = 5 },
	} :: { UpgradeSpec },

	-- 4 skin hành tinh (Pha 4.2)
	SKINS = {
		{ id = "default", nameEn = "Rocky Dust", nameVi = "Đá Bụi", cost = 0, material = "Slate", color = { 148, 128, 118 } },
		{ id = "frost", nameEn = "Frost World", nameVi = "Băng Giá", cost = 900, material = "Ice", color = { 186, 230, 253 } },
		{ id = "crystal", nameEn = "Crystal World", nameVi = "Pha Lê", cost = 1600, material = "Glass", color = { 216, 180, 254 } },
		{ id = "golden", nameEn = "Golden World", nameVi = "Hoàng Kim", cost = 2600, material = "Foil", color = { 250, 204, 21 } },
		{ id = "galaxy", nameEn = "Galaxy World", nameVi = "Ngân Hà", cost = 3600, material = "Glass", color = { 76, 29, 149 }, unlockAchievement = "terraform_100" },
	} :: { SkinSpec },

	ACHIEVEMENTS = {
		{ id = "first_build", nameEn = "First Foundation", nameVi = "Viên Gạch Đầu Tiên", stat = "builds", goal = 1, badgeId = 0 },
		{ id = "architect", nameEn = "Planet Architect", nameVi = "Kiến Trúc Sư Hành Tinh", stat = "builds", goal = 25, badgeId = 0 },
		{ id = "terraform_50", nameEn = "Halfway Green", nameVi = "Xanh Một Nửa", stat = "bestTerraform", goal = 50, badgeId = 0 },
		{ id = "terraform_100", nameEn = "Living World", nameVi = "Hành Tinh Sống", stat = "bestTerraform", goal = 100, badgeId = 0 },
		{ id = "friendly", nameEn = "Friendly Neighbor", nameVi = "Hàng Xóm Thân Thiện", stat = "likesGiven", goal = 5, badgeId = 0 },
		{ id = "famous", nameEn = "Famous Planet", nameVi = "Hành Tinh Nổi Tiếng", stat = "likesReceived", goal = 10, badgeId = 0 },
		{ id = "explorer", nameEn = "Space Explorer", nameVi = "Nhà Thám Hiểm", stat = "visits", goal = 10, badgeId = 0 },
		{ id = "trader", nameEn = "Star Trader", nameVi = "Thương Nhân Sao", stat = "trades", goal = 50, badgeId = 0 },
	} :: { AchievementSpec },

	DAILY_QUESTS = {
		{ id = "build", nameEn = "Build 3 structures", nameVi = "Xây 3 công trình", stat = "builds", goal = 3, reward = 250 },
		{ id = "trade", nameEn = "Sell ore 5 times", nameVi = "Bán quặng 5 lần", stat = "trades", goal = 5, reward = 220 },
		{ id = "visit", nameEn = "Visit 2 planets", nameVi = "Ghé thăm 2 hành tinh", stat = "visits", goal = 2, reward = 200 },
		{ id = "like", nameEn = "Like a friend's planet", nameVi = "Thả Like hành tinh bạn bè", stat = "likesGiven", goal = 1, reward = 150 },
	} :: { QuestSpec },

	GIFTCODES = {
		PLANET14 = 250,
		TERRAFORM = 300,
		DEVORBIT = 400,
	} :: { [string]: number },

	DAILY_REWARDS = { 100, 160, 220, 300, 420, 560, 850 } :: { number },
}

return GameConfig
