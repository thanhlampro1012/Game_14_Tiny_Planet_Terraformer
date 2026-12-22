--!strict
-- src/shared/WorldData.luau
-- TỰ SINH bởi tools/build_roblox_artifacts.py từ tools/map_data.py — KHÔNG SỬA TAY.
-- Hình học dùng chung cho server, client và test: tâm/bán kính hành tinh, 12 hướng node, đường bay tàu.

export type V3 = { x: number, y: number, z: number }

local WorldData = {
	MAP_FOLDER = "TinyPlanetMap",
	PLANET_RADIUS = 22,
	ATMO_SCALE = 1.22,
	PAD_DIAMETER = 10,
	PLANET_CENTERS = {
		{ x = -96, y = 24, z = 0 },
		{ x = 96, y = 24, z = 0 },
		{ x = 0, y = 24, z = 100 },
		{ x = 80, y = 30, z = -80 },
	} :: { V3 },
	SOLARIA_CENTER = { x = 0, y = 22, z = -104 } :: V3,
	SOLARIA_RADIUS = 18,
	HUB_CENTER = { x = 0, y = 0, z = 0 } :: V3,
	HUB_RADIUS = 24,
	HUB_TOP_Y = 1,
	LEADERBOARD_POS = { x = 0, y = 9.5, z = -21 } :: V3,
	NODE_DIRS = {
		{ x = -0.5257, y = 0.8507, z = 0 },
		{ x = 0.5257, y = 0.8507, z = 0 },
		{ x = 0, y = 0.5257, z = 0.8507 },
		{ x = 0, y = 0.5257, z = -0.8507 },
		{ x = 0.8507, y = 0, z = 0.5257 },
		{ x = -0.8507, y = 0, z = 0.5257 },
		{ x = 0.8507, y = 0, z = -0.5257 },
		{ x = -0.8507, y = 0, z = -0.5257 },
		{ x = 0, y = -0.5257, z = 0.8507 },
		{ x = 0, y = -0.5257, z = -0.8507 },
		{ x = -0.5257, y = -0.8507, z = 0 },
		{ x = 0.5257, y = -0.8507, z = 0 },
	} :: { V3 },
	SHUTTLE_PATH = {
		{ x = 0, y = 26, z = 36 },
		{ x = -50, y = 50, z = 44 },
		{ x = -96, y = 74, z = 24 },
		{ x = -62, y = 68, z = 76 },
		{ x = 0, y = 74, z = 104 },
		{ x = 60, y = 68, z = 62 },
		{ x = 100, y = 74, z = 4 },
		{ x = 84, y = 80, z = -76 },
		{ x = 36, y = 72, z = -116 },
		{ x = -6, y = 66, z = -104 },
		{ x = -44, y = 54, z = -58 },
		{ x = -22, y = 36, z = 4 },
	} :: { V3 },
}

return WorldData
