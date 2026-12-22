--!strict
-- src/shared/MonetizationConfig.luau
-- GamePass & DevProduct F2P cho Game 14 (assetId = 0 → không bao giờ gọi Marketplace; Studio được thử miễn phí)

local RunService = game:GetService("RunService")

export type PassSpec = {
	key: string,
	assetId: number,
	nameEn: string,
	nameVi: string,
	descEn: string,
	descVi: string,
	priceRobux: number,
}

export type ProductSpec = {
	key: string,
	assetId: number,
	nameEn: string,
	nameVi: string,
	credits: number,
	ore: number,
	priceRobux: number,
}

local MonetizationConfig = {
	DEV_FREE_TEST_IN_STUDIO = true,
	GAMEPASSES = {
		vip_architect = { key = "vip_architect", assetId = 0, nameEn = "VIP Planet Architect", nameVi = "VIP Kiến Trúc Sư", descEn = "-20% Ore on every build + gold nameplate", descVi = "-20% Quặng mỗi lần xây + bảng tên vàng", priceRobux = 149 },
		double_ore = { key = "double_ore", assetId = 0, nameEn = "2x Star Ore & Credits", nameVi = "x2 Quặng Sao & Credits", descEn = "Double ore from mining & drones, double sale Credits", descVi = "x2 quặng khi đào & drone, x2 Credits khi bán", priceRobux = 199 },
		aurora_sky = { key = "aurora_sky", assetId = 0, nameEn = "Aurora Atmosphere Pack", nameVi = "Gói Bầu Trời Cực Quang", descEn = "Aurora ring appears from 50% Terraform", descVi = "Vòng cực quang xuất hiện từ 50% Địa hoá", priceRobux = 99 },
	} :: { [string]: PassSpec },
	DEV_PRODUCTS = {
		credits_s = { key = "credits_s", assetId = 0, nameEn = "+600 Credits", nameVi = "+600 Credits", credits = 600, ore = 0, priceRobux = 49 },
		credits_l = { key = "credits_l", assetId = 0, nameEn = "+2,500 Credits", nameVi = "+2.500 Credits", credits = 2500, ore = 0, priceRobux = 149 },
		ore_bundle = { key = "ore_bundle", assetId = 0, nameEn = "+100 Star Ore", nameVi = "+100 Quặng Sao", credits = 0, ore = 100, priceRobux = 39 },
	} :: { [string]: ProductSpec },
	PASS_ORDER = { "vip_architect", "double_ore", "aurora_sky" } :: { string },
	PRODUCT_ORDER = { "credits_s", "credits_l", "ore_bundle" } :: { string },
}

function MonetizationConfig.canUseStudioFreeTest(): boolean
	return MonetizationConfig.DEV_FREE_TEST_IN_STUDIO and RunService:IsStudio()
end

-- Danh sách vật phẩm chưa điền ID thật (dùng cho checklist trước khi LIVE)
function MonetizationConfig.missingLiveIds(): { string }
	local out: { string } = {}
	for _, key in ipairs(MonetizationConfig.PASS_ORDER) do
		if MonetizationConfig.GAMEPASSES[key].assetId <= 0 then
			table.insert(out, "pass:" .. key)
		end
	end
	for _, key in ipairs(MonetizationConfig.PRODUCT_ORDER) do
		if MonetizationConfig.DEV_PRODUCTS[key].assetId <= 0 then
			table.insert(out, "product:" .. key)
		end
	end
	return out
end

return MonetizationConfig
