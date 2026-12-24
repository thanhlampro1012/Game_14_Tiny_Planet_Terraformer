--!strict
-- src/shared/Localization.luau
-- Song ngữ tự động EN/VI cho Game 14: Tiny Planet Terraformer (HUD + thông báo server)

local Localization = {}
export type Lang = "en" | "vi"

local STRINGS: { [string]: { en: string, vi: string } } = {
	-- Nút hành động (2 hàng: đào/xây/bán · bay)
	btn_mine = { en = "MINE [E]", vi = "ĐÀO [E]" },
	btn_build = { en = "BUILD [B]", vi = "XÂY [B]" },
	btn_trade = { en = "SELL [R]", vi = "BÁN [R]" },
	btn_home = { en = "HOME [1]", vi = "NHÀ [1]" },
	btn_hub = { en = "HUB [2]", vi = "CHỢ [2]" },
	btn_solaria = { en = "SOLARIA [3]", vi = "SOLARIA [3]" },
	btn_friends = { en = "FRIENDS [4]", vi = "BẠN BÈ [4]" },
	btn_shop = { en = "SHOP", vi = "CỬA HÀNG" },
	btn_close = { en = "CLOSE", vi = "ĐÓNG" },
	btn_redeem = { en = "REDEEM", vi = "NHẬP MÃ" },
	btn_sfx_on = { en = "SFX", vi = "ÂM" },
	btn_sfx_off = { en = "MUTE", vi = "TẮT" },
	btn_settings = { en = "⚙", vi = "⚙" },
	btn_tab_gifts = { en = "🎁 GIFTS", vi = "🎁 QUÀ" },
	btn_tab_upgrades = { en = "⬆ UPG", vi = "⬆ NÂNG" },
	btn_tab_skins = { en = "🪐 SKINS", vi = "🪐 SKIN" },
	btn_tab_store = { en = "★ VIP", vi = "★ VIP" },
	sec_settings = { en = "SETTINGS", vi = "CÀI ĐẶT" },
	hud_set_lang = { en = "Language", vi = "Ngôn ngữ" },
	hud_set_bgm = { en = "BGM Volume", vi = "Âm lượng Nhạc" },
	hud_set_sfx = { en = "SFX Volume", vi = "Âm lượng SFX" },
	hud_set_motion = { en = "Reduce Motion", vi = "Giảm chuyển động" },
	tag_on = { en = "ON", vi = "BẬT" },
	tag_off = { en = "OFF", vi = "TẮT" },
	btn_daily = { en = "DAILY GIFT", vi = "QUÀ HẰNG NGÀY" },
	btn_daily_done = { en = "CLAIMED", vi = "ĐÃ NHẬN" },
	btn_claim = { en = "CLAIM", vi = "NHẬN" },
	btn_equip = { en = "EQUIP", vi = "DÙNG" },
	btn_equipped = { en = "IN USE", vi = "ĐANG DÙNG" },
	btn_visit = { en = "VISIT", vi = "GHÉ THĂM" },
	btn_like = { en = "LIKE ♥", vi = "THẢ ♥" },
	btn_liked = { en = "LIKED", vi = "ĐÃ ♥" },
	btn_recycle = { en = "RECYCLE LAST (+50%)", vi = "TÁI CHẾ CÁI CUỐI (+50%)" },
	btn_play = { en = "PLAY", vi = "KHÁM PHÁ" },
	btn_photo = { en = "CAM", vi = "ẢNH" },
	btn_photo_exit = { en = "HUD [H]", vi = "HIỆN [H]" },
	hud_title_name = { en = "TINY PLANET TERRAFORMER", vi = "KIẾN TẠO TIỂU HÀNH TINH" },
	hud_title_sub = { en = "Turn a barren asteroid into a living world.", vi = "Biến tiểu hành tinh hoang sơ thành thế giới xanh." },
	hud_loading = { en = "Loading your planet...", vi = "Đang tải hành tinh..." },
	hud_ready = { en = "Planet ready!", vi = "Hành tinh sẵn sàng!" },
	hud_wp_crystal = { en = "◆ ORE", vi = "◆ QUẶNG" },
	hud_wp_crystal_next = { en = "★ CRYSTAL!", vi = "★ TINH THỂ!" },
	hud_wp_hub = { en = "TRADE HUB", vi = "TRẠM CHỢ" },
	hud_wp_hub_sell = { en = "★ SELL ORE", vi = "★ BÁN QUẶNG" },
	hud_wp_solaria = { en = "SOLARIA-7", vi = "SOLARIA-7" },
	hud_wp_solaria_bonus = { en = "★ SOLARIA BONUS!", vi = "★ THƯỞNG SOLARIA!" },
	hud_wp_home = { en = "★ YOUR PLANET", vi = "★ HÀNH TINH BẠN" },
	code_placeholder = { en = "Enter code", vi = "Nhập mã quà" },
	daily_streak = { en = "Login streak: {1} day(s)", vi = "Chuỗi đăng nhập: {1} ngày" },

	-- Mục bảng
	sec_build = { en = "BUILD ON YOUR PLANET", vi = "XÂY TRÊN HÀNH TINH" },
	sec_friends = { en = "PLANETS IN THIS SERVER", vi = "HÀNH TINH TRONG SERVER" },
	sec_upgrades = { en = "UPGRADES", vi = "NÂNG CẤP" },
	sec_skins = { en = "PLANET SKINS", vi = "TRANG PHỤC HÀNH TINH" },
	sec_quests = { en = "DAILY QUESTS", vi = "NHIỆM VỤ HẰNG NGÀY" },
	sec_store = { en = "ROBUX STORE", vi = "CỬA HÀNG ROBUX" },
	sec_badges = { en = "ACHIEVEMENTS", vi = "THÀNH TỰU" },
	tag_max = { en = "MAX", vi = "TỐI ĐA" },
	tag_pass = { en = "PASS", vi = "GÓI" },
	tag_done = { en = "DONE", vi = "XONG" },
	tag_locked = { en = "LOCKED", vi = "CHƯA MỞ" },
	tag_ore = { en = "Ore", vi = "Quặng" },
	tag_crystal = { en = "Crystal", vi = "Tinh Thể" },
	tag_credits = { en = "Cr", vi = "Cr" },
	tag_you = { en = "(you)", vi = "(bạn)" },
	tag_none = { en = "No other planets yet — invite friends!", vi = "Chưa có hành tinh khác — rủ bạn bè vào chơi!" },

	-- HUD
	hud_res = { en = "{1} Ore · {2} Crystal · {3} Cr", vi = "{1} Quặng · {2} Tinh Thể · {3} Cr" },
	hud_terraform = { en = "TERRAFORM {1}%", vi = "ĐỊA HOÁ {1}%" },
	hud_loc_HOME = { en = "Your planet", vi = "Hành tinh của bạn" },
	hud_loc_HUB = { en = "Trade Hub", vi = "Trạm Chợ" },
	hud_loc_SOLARIA = { en = "Solaria-7", vi = "Solaria-7" },
	hud_loc_VISIT = { en = "Visiting", vi = "Đang thăm" },
	hud_loc_SPACE = { en = "Deep space", vi = "Không gian" },
	hud_stats = { en = "O₂ {1} · Water {2} · Green {3} · Energy {4}", vi = "O₂ {1} · Nước {2} · Cây {3} · Điện {4}" },
	hud_cost = { en = "{1} Ore · {2} Crystal", vi = "{1} Quặng · {2} Tinh Thể" },
	hud_gives = { en = "+{1} O₂ +{2} Water +{3} Green +{4} Energy", vi = "+{1} O₂ +{2} Nước +{3} Cây +{4} Điện" },
	hud_crystal_in = { en = "Crystal in {1} mines", vi = "Tinh Thể sau {1} lần đào" },

	lb_title_en = { en = "TOP GREENEST PLANETS", vi = "TOP GREENEST PLANETS" },
	lb_title_vi = { en = "HÀNH TINH XANH NHẤT SERVER", vi = "HÀNH TINH XANH NHẤT SERVER" },

	help_title = { en = "HOW TO PLAY", vi = "CÁCH CHƠI" },
	help_body = {
		en = "Turn a dusty asteroid into a living world!\n• MINE [E] on your planet for Star Ore (every 8th mine gives a Crystal).\n• BUILD [B] up to 12 structures. Each adds Oxygen, Water, Greenery or Energy — balance all four to reach 100%.\n• Walk all the way around your planet: gravity pulls you to its center.\n• SELL [R] ore at the Trade Hub, fly to Solaria-7 for survey bonuses, visit friends and leave a ♥.\n• At 100% your planet gets an aurora ring and a meteor shower!",
		vi = "Biến tiểu hành tinh bụi đá thành thế giới sống!\n• ĐÀO [E] trên hành tinh của bạn để lấy Quặng Sao (mỗi lần đào thứ 8 có Tinh Thể).\n• XÂY [B] tối đa 12 công trình. Mỗi loại thêm Ôxy, Nước, Cây hoặc Điện — cân bằng cả bốn để đạt 100%.\n• Đi bộ vòng quanh hành tinh: trọng lực kéo bạn về tâm.\n• BÁN [R] quặng ở Trạm Chợ, bay tới Solaria-7 nhận thưởng thám hiểm, ghé thăm bạn bè và thả ♥.\n• Đạt 100% hành tinh có vòng cực quang và mưa sao băng!",
	},

	-- Thông báo server
	msg_welcome = { en = "Welcome to Tiny Planet #{1}! Mine ore [E] and build [B].", vi = "Chào mừng tới Tiểu Hành Tinh số {1}! Đào quặng [E] rồi xây [B]." },
	msg_no_slot = { en = "All 4 planets are taken — you can explore as a guest.", vi = "Đã đủ 4 hành tinh — bạn tham quan với tư cách khách." },
	msg_mine = { en = "+{1} Ore", vi = "+{1} Quặng" },
	msg_mine_crystal = { en = "+{1} Ore · +1 Crystal!", vi = "+{1} Quặng · +1 Tinh Thể!" },
	msg_need_home = { en = "Stand on your own planet first.", vi = "Hãy đứng trên hành tinh của bạn trước." },
	msg_built = { en = "Built {1}! Terraform {2}%", vi = "Đã xây {1}! Địa hoá {2}%" },
	msg_build_full = { en = "All 12 nodes are built — recycle one first.", vi = "Đã kín 12 ô — hãy tái chế bớt." },
	msg_build_poor = { en = "Need {1} Ore and {2} Crystal.", vi = "Cần {1} Quặng và {2} Tinh Thể." },
	msg_recycled = { en = "Recycled {1}: +{2} Ore, +{3} Crystal", vi = "Đã tái chế {1}: +{2} Quặng, +{3} Tinh Thể" },
	msg_recycle_none = { en = "Nothing to recycle yet.", vi = "Chưa có công trình để tái chế." },
	msg_traded = { en = "Sold {1} Ore for +{2} Credits", vi = "Đã bán {1} Quặng được +{2} Credits" },
	msg_trade_poor = { en = "Need at least {1} Ore to sell.", vi = "Cần ít nhất {1} Quặng để bán." },
	msg_trade_far = { en = "Sell at the Trade Hub (or build a Trade Beacon).", vi = "Hãy bán ở Trạm Chợ (hoặc xây Đèn Giao Thương)." },
	msg_fly_home = { en = "Landed on your planet!", vi = "Đã hạ cánh về hành tinh!" },
	msg_fly_hub = { en = "Arrived at the Trade Hub!", vi = "Đã tới Trạm Chợ!" },
	msg_fly_solaria = { en = "Welcome to Solaria-7, a fully living world!", vi = "Chào mừng tới Solaria-7 — hành tinh đã sống 100%!" },
	msg_solaria_bonus = { en = "Survey bonus: +{1} Ore, +{2} Crystal", vi = "Thưởng thám hiểm: +{1} Quặng, +{2} Tinh Thể" },
	msg_solaria_wait = { en = "Next survey bonus in {1}s", vi = "Thưởng thám hiểm tiếp theo sau {1}s" },
	msg_visit = { en = "Visiting {1}'s planet ({2}%)", vi = "Đang thăm hành tinh của {1} ({2}%)" },
	msg_liked = { en = "You liked {1}'s planet! +{2} Credits", vi = "Bạn đã thả ♥ cho {1}! +{2} Credits" },
	msg_got_like = { en = "{1} liked your planet! +{2} Credits", vi = "{1} đã thả ♥ hành tinh của bạn! +{2} Credits" },
	msg_like_again = { en = "You already liked this planet today.", vi = "Hôm nay bạn đã thả ♥ hành tinh này rồi." },
	msg_like_far = { en = "Visit the planet first to leave a like.", vi = "Hãy ghé thăm hành tinh trước khi thả ♥." },
	msg_terraform_100 = { en = "{1}'s planet is ALIVE! Meteor shower!", vi = "Hành tinh của {1} đã SỐNG! Mưa sao băng!" },
	msg_rescued = { en = "Tractor beam caught you — back home!", vi = "Tia kéo đã đưa bạn về nhà!" },
	msg_upgraded = { en = "Upgraded {1} to Lv.{2}", vi = "Đã nâng {1} lên Lv.{2}" },
	msg_upgrade_max = { en = "Already max level", vi = "Đã đạt cấp tối đa" },
	msg_no_credits = { en = "Not enough Credits", vi = "Không đủ Credits" },
	msg_invalid = { en = "Invalid request", vi = "Yêu cầu không hợp lệ" },
	msg_daily = { en = "Daily gift: +{1} Credits (day {2})", vi = "Quà hằng ngày: +{1} Credits (ngày {2})" },
	msg_daily_done = { en = "Already claimed today", vi = "Hôm nay đã nhận rồi" },
	msg_quest = { en = "Quest complete: +{1} Credits", vi = "Hoàn thành nhiệm vụ: +{1} Credits" },
	msg_quest_not = { en = "Quest not finished yet", vi = "Nhiệm vụ chưa xong" },
	msg_code_ok = { en = "Code redeemed: +{1} Credits", vi = "Nhập mã thành công: +{1} Credits" },
	msg_code_bad = { en = "Invalid or used code", vi = "Mã sai hoặc đã dùng" },
	msg_skin_bought = { en = "Unlocked {1}!", vi = "Đã mở khoá {1}!" },
	msg_skin_equipped = { en = "Planet skin: {1}", vi = "Trang phục hành tinh: {1}" },
	msg_skin_locked = { en = "{1}: earn the achievement or pay {2} Credits", vi = "{1}: đạt thành tựu hoặc trả {2} Credits" },
	msg_achievement = { en = "Achievement: {1}!", vi = "Thành tựu: {1}!" },
	msg_studio_pass = { en = "[STUDIO TEST] Unlocked {1}", vi = "[THỬ STUDIO] Đã mở {1}" },
	msg_studio_product = { en = "[STUDIO TEST] Activated {1}", vi = "[THỬ STUDIO] Đã kích hoạt {1}" },
	msg_live_guard = { en = "Store item not configured yet", vi = "Vật phẩm chưa được cấu hình" },
	msg_purchased = { en = "Purchased: {1}", vi = "Đã mua: {1}" },
	msg_pass_unlocked = { en = "Unlocked {1}!", vi = "Đã mở {1}!" },
	banner_guest = { en = "Guest mode: all 4 planets are taken. Explore the Hub, Solaria-7 and friends' planets!", vi = "Chế độ khách: đã đủ 4 hành tinh. Hãy dạo Trạm Chợ, Solaria-7 và hành tinh bạn bè!" },
	banner_loading = { en = "Loading your planet…", vi = "Đang tải hành tinh của bạn…" },
	banner_go_home = { en = "Terraform {1}% · Fly home [1] to mine and build", vi = "Địa hoá {1}% · Bay về nhà [1] để đào và xây" },
	banner_need = { en = "Terraform {1}% · Lowest: {2} → build {3} [B]", vi = "Địa hoá {1}% · Thấp nhất: {2} → xây {3} [B]" },
	banner_mine = { en = "Terraform {1}% · Mine [E] for {2}: {3} Ore · {4} Crystal", vi = "Địa hoá {1}% · Đào [E] để đủ {2}: {3} Quặng · {4} Tinh Thể" },
	banner_full = { en = "All 12 nodes used at {1}% — recycle one and rebalance", vi = "Đã dùng hết 12 ô ở {1}% — tái chế bớt rồi cân bằng lại" },
	banner_alive = { en = "Your planet is ALIVE (100%)! Visit friends [4] and leave a ♥", vi = "Hành tinh đã SỐNG (100%)! Ghé thăm bạn bè [4] và thả ♥" },
	stat_o2 = { en = "Oxygen", vi = "Ôxy" },
	stat_water = { en = "Water", vi = "Nước" },
	stat_green = { en = "Greenery", vi = "Cây xanh" },
	stat_energy = { en = "Energy", vi = "Điện" },
	msg_fly_wait = { en = "Thrusters cooling down…", vi = "Động cơ đang nguội…" },
	msg_fly_planet = { en = "Flying to planet #{1}", vi = "Đang bay tới hành tinh số {1}" },
	msg_like_self = { en = "That's your own planet!", vi = "Đây là hành tinh của bạn!" },
	msg_guest_action = { en = "Guests can't build — a planet frees up when someone leaves.", vi = "Khách chưa thể xây — sẽ có hành tinh trống khi có người rời đi." },
	msg_aurora = { en = "Aurora ring unlocked above {1}'s planet!", vi = "Vòng cực quang đã xuất hiện trên hành tinh của {1}!" },
	tag_vip = { en = "VIP -20%", vi = "VIP -20%" },
	msg_save_off = { en = "Saving is unavailable right now — progress this session may not be kept.", vi = "Tạm thời không lưu được — tiến trình phiên này có thể không được giữ." },
}

function Localization.detectLang(localeId: string?): Lang
	if type(localeId) == "string" and string.sub(string.lower(localeId), 1, 2) == "vi" then
		return "vi"
	end
	return "en"
end

function Localization.has(key: string): boolean
	return STRINGS[key] ~= nil
end

function Localization.t(lang: Lang, key: string): string
	local entry = STRINGS[key]
	if not entry then
		return key
	end
	return if lang == "vi" then entry.vi else entry.en
end

-- Thay {1}, {2}... bằng tham số (tostring)
function Localization.fmt(lang: Lang, key: string, args: { string | number }): string
	local s = Localization.t(lang, key)
	for i, v in ipairs(args) do
		local safe = string.gsub(tostring(v), "%%", "%%%%")
		s = (string.gsub(s, "{" .. tostring(i) .. "}", safe))
	end
	return s
end

return Localization
