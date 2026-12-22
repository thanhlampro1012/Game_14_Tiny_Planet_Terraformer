--!strict
-- src/shared/BuildingModels.luau
-- Pha 1.1 · Mẫu 3D nhiều khối cho 5 công trình (thay khối neon). Toạ độ cục bộ: +Y = pháp tuyến mặt cầu,
-- y = 0 là mặt đất. Server ghép Model rồi PivotTo(CFrame.lookAt(pos, pos + forward, up)).

export type PartDef = {
	n: string, -- tên khối
	s: { number }, -- kích thước
	o: { number }, -- vị trí cục bộ
	r: { number }, -- góc Euler độ (CFrame.Angles)
	col: { number },
	m: string, -- vật liệu
	sh: string, -- Block | Ball | Cylinder
	t: number, -- độ trong suốt
	glow: boolean, -- gắn PointLight
	spin: boolean, -- quay quanh trục +Y của công trình (client tự quay, không tốn mạng)
}

local function p(n: string, s: { number }, o: { number }, col: { number }, m: string, sh: string?, r: { number }?, t: number?, glow: boolean?, spin: boolean?): PartDef
	return { n = n, s = s, o = o, r = r or { 0, 0, 0 }, col = col, m = m, sh = sh or "Block", t = t or 0, glow = glow == true, spin = spin == true }
end

local METAL = { 148, 163, 184 }
local DARK = { 51, 65, 85 }

local BuildingModels: { [string]: { PartDef } } = {
	solar = {
		p("Base", { 3.4, 0.6, 3.4 }, { 0, 0.3, 0 }, DARK, "DiamondPlate"),
		p("Post", { 0.5, 2.4, 0.5 }, { 0, 1.8, 0 }, METAL, "Metal"),
		p("Panel", { 4.6, 0.25, 3 }, { 0, 3.1, 0 }, { 30, 64, 175 }, "Glass", nil, { -25, 0, 0 }),
		p("PanelGrid", { 4.7, 0.08, 0.12 }, { 0, 3.25, 0 }, { 250, 204, 21 }, "Neon", nil, { -25, 0, 0 }),
	},
	water = {
		p("Base", { 3.6, 0.6, 3.6 }, { 0, 0.3, 0 }, DARK, "DiamondPlate"),
		p("Tank", { 2.8, 2.6, 2.6 }, { 0, 2.0, 0 }, { 186, 230, 253 }, "Metal", "Cylinder", { 0, 0, 90 }),
		p("Pipe", { 0.6, 0.6, 3.2 }, { 0, 0.9, 1.6 }, METAL, "Metal"),
		p("WaterCap", { 1.4, 1.4, 1.4 }, { 0, 3.6, 0 }, { 56, 189, 248 }, "Neon", "Ball", nil, 0.1, true),
	},
	biodome = {
		p("Base", { 0.6, 5.2, 5.2 }, { 0, 0.3, 0 }, DARK, "Concrete", "Cylinder", { 0, 0, 90 }),
		p("Dome", { 4.8, 4.8, 4.8 }, { 0, 0.9, 0 }, { 187, 247, 208 }, "Glass", "Ball", nil, 0.55),
		p("Trunk", { 0.5, 1.8, 0.5 }, { 0, 1.5, 0 }, { 120, 72, 32 }, "Wood"),
		p("Leaves", { 2, 2, 2 }, { 0, 2.8, 0 }, { 34, 197, 94 }, "Grass", "Ball"),
		p("Flower", { 0.6, 0.6, 0.6 }, { 1.2, 0.9, 0.8 }, { 244, 114, 182 }, "Neon", "Ball"),
	},
	miner = {
		p("Base", { 3.6, 0.8, 3.6 }, { 0, 0.4, 0 }, DARK, "DiamondPlate"),
		p("Body", { 2.4, 2, 2.4 }, { 0, 1.8, 0 }, { 249, 115, 22 }, "Metal"),
		p("Eye", { 1, 0.5, 0.2 }, { 0, 2.1, -1.25 }, { 56, 189, 248 }, "Neon"),
		p("Mast", { 0.3, 1, 0.3 }, { 0, 3.3, 0 }, METAL, "Metal"),
		p("Rotor", { 4, 0.15, 0.5 }, { 0, 3.85, 0 }, METAL, "Metal", nil, nil, 0, false, true),
	},
	beacon = {
		p("Base", { 3, 0.6, 3 }, { 0, 0.3, 0 }, DARK, "DiamondPlate"),
		p("Pole", { 0.6, 4.2, 0.6 }, { 0, 2.6, 0 }, METAL, "Metal"),
		p("Orb", { 1.8, 1.8, 1.8 }, { 0, 5.2, 0 }, { 168, 85, 247 }, "Neon", "Ball", nil, 0, true),
		p("Ring", { 0.2, 3.2, 3.2 }, { 0, 5.2, 0 }, { 216, 180, 254 }, "Neon", "Cylinder", { 28, 0, 90 }, 0.2, false, true),
	},
}

return BuildingModels
