--!strict
-- src/shared/Localization.luau
-- Song ngữ tự động EN/VI cho Game 14: Tiny Planet Terraformer

local Localization = {}
export type Lang = "en" | "vi"

local STRINGS: { [string]: { en: string, vi: string } } = {
	btn_mine = { en = "MINE ORE [E]", vi = "ĐÀO QUẶNG [E]" },
	btn_fly_home = { en = "HOME PLANET", vi = "VỀ HÀNH TINH" },
	btn_fly_hub = { en = "TRADE HUB", vi = "TRẠM CHỢ" },
	btn_fly_ai = { en = "SOLARIA-7", vi = "SOLARIA-7" },
	btn_trade = { en = "SELL 10 ORE", vi = "BÁN 10 QUẶNG" },
	btn_shop = { en = "SHOP", vi = "CỬA HÀNG" },
	btn_close = { en = "CLOSE", vi = "ĐÓNG" },
	btn_redeem = { en = "REDEEM", vi = "NHẬP MÃ" },
	btn_sfx_on = { en = "SFX", vi = "ÂM" },
	btn_sfx_off = { en = "MUTE", vi = "TẮT" },
	help_body = {
		en = "1. Mine Star Ore [E] and build 5 structures on the 12 spherical nodes around your Tiny Planet.\n2. Watch your planet evolve visually at 25% / 50% / 75% / 100% Terraforming!\n3. Auto-Miners & Trade Beacons generate passive resources. Fly [T] to the Trade Hub or Solaria-7 AI neighbor anytime.",
		vi = "1. Đào Quặng Sao [E] và xây 5 công trình lên 12 nút bề mặt quanh tiểu hành tinh cầu 3D.\n2. Ngắm hành tinh đổi màu nước, cây xanh và khí quyển ở mốc 25% / 50% / 75% / 100%!\n3. Drone Đào Quặng & Đèn Giao Thương tự sinh tài nguyên. Bay tàu [T] sang Trạm Chợ hoặc Solaria-7 bất cứ lúc nào.",
	},
}

function Localization.detectLang(localeId: string?): Lang
	if type(localeId) == "string" and string.sub(string.lower(localeId), 1, 2) == "vi" then
		return "vi"
	end
	return "en"
end

function Localization.t(lang: Lang, key: string): string
	local entry = STRINGS[key]
	if not entry then
		return key
	end
	return if lang == "vi" then entry.vi else entry.en
end

return Localization
