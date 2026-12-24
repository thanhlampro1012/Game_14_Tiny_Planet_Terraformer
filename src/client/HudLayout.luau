--!strict
-- src/client/HudLayout.luau
-- Pha 4.1 · Bố cục HUD theo kích thước màn hình (logic THUẦN → unit test các cỡ 320–1920px).
-- 2 hàng nút: Hàng A = Đào/Xây/Bán, Hàng B = Nhà/Chợ/Solaria/Bạn bè. Không tràn ngang ở 320–392px,
-- không đè cần điều khiển ảo (trái) và nút nhảy (phải) của Roblox trên điện thoại.

export type Rect = { x: number, y: number, w: number, h: number }

export type Layout = {
	touch: boolean,
	narrow: boolean,
	topBar: Rect,
	topRows: number,
	statusRect: Rect,
	resRect: Rect,
	topButtons: { Rect },
	terraRect: Rect,
	banner: Rect,
	toast: Rect,
	rowA: { Rect },
	rowB: { Rect },
	modal: Rect,
	reserved: { Rect },
	hudBottom: number,
	compact: boolean, -- màn rất thấp (vd 320×568): ẩn banner gợi ý, toast dời lên chỗ banner
	minTap: number,
	placement: string, -- "dock" (máy tính) | "middle" (giữa 2 vùng điều khiển) | "above" (trên 2 vùng điều khiển)
}

local HudLayout = {}

local MARGIN = 8
local GAP = 6
HudLayout.MIN_TAP = 44

local function rect(x: number, y: number, w: number, h: number): Rect
	return { x = math.floor(x + 0.5), y = math.floor(y + 0.5), w = math.floor(w + 0.5), h = math.floor(h + 0.5) }
end

-- Vùng điều khiển mặc định của Roblox trên điện thoại (cần ảo trái + nút nhảy phải)
function HudLayout.reservedTouchZones(vw: number, vh: number): { Rect }
	local small = math.min(vw, vh) <= 500
	local thumbW = math.min(vw * 0.45, 260)
	local thumbH = math.min(vh * 0.5, 260)
	local jump = if small then 100 else 180
	local jumpH = if small then 100 else 220
	return {
		rect(0, vh - thumbH, thumbW, thumbH),
		rect(vw - jump, vh - jumpH, jump, jumpH),
	}
end

-- n nút đều nhau trong [x0, x0 + width] tại hàng y
local function row(n: number, x0: number, width: number, y: number, h: number): { Rect }
	local w = (width - GAP * (n - 1)) / n
	local out: { Rect } = {}
	for i = 1, n do
		table.insert(out, rect(x0 + (i - 1) * (w + GAP), y, w, h))
	end
	return out
end

function HudLayout.compute(vw: number, vh: number, touch: boolean, insetTop: number): Layout
	local narrow = vw < 560
	local top = insetTop + MARGIN
	local barW = math.min(vw - MARGIN * 2, 860)
	local barX = (vw - barW) / 2
	local rowH = if narrow then 40 else 48
	local rows = if narrow then 2 else 1
	local barH = rowH * rows + (if narrow then 6 else 0)
	local topBar = rect(barX, top, barW, barH)

	-- 5 nút trên thanh: ngôn ngữ, âm, ảnh (photo mode), trợ giúp, cửa hàng (mỗi nút ≥ 44px)
	local btnH = math.max(HudLayout.MIN_TAP, rowH - 4)
	local btnGap = if narrow then 4 else GAP
	local smallW = if narrow then HudLayout.MIN_TAP else HudLayout.MIN_TAP + 4
	local shopW = if narrow then math.max(76, math.min(110, barW * 0.25)) else math.max(84, math.min(120, barW * 0.2))
	local buttonsW = smallW * 4 + shopW + 4 * btnGap
	local topButtons: { Rect } = {}
	local statusRect: Rect
	local resRect: Rect
	if narrow then
		statusRect = rect(8, 2, barW * 0.42 - 8, rowH - 4)
		resRect = rect(barW * 0.42, 2, barW * 0.58 - 8, rowH - 4)
		local bx = barW - 8 - buttonsW
		local by = rowH + 2
		for i = 1, 4 do
			table.insert(topButtons, rect(bx + (i - 1) * (smallW + btnGap), by, smallW, btnH))
		end
		table.insert(topButtons, rect(bx + 4 * (smallW + btnGap), by, shopW, btnH))
	else
		local textW = barW - buttonsW - 24
		statusRect = rect(10, 2, textW * 0.4, rowH - 4)
		resRect = rect(10 + textW * 0.4, 2, textW * 0.6, rowH - 4)
		local bx = barW - 8 - buttonsW
		for i = 1, 4 do
			table.insert(topButtons, rect(bx + (i - 1) * (smallW + btnGap), 2, smallW, btnH))
		end
		table.insert(topButtons, rect(bx + 4 * (smallW + btnGap), 2, shopW, btnH))
	end

	local y = top + barH + GAP
	local terraRect = rect(barX, y, barW, 22)
	y += 22 + GAP
	local bannerW = math.min(vw - MARGIN * 2, 660)
	local banner = rect((vw - bannerW) / 2, y, bannerW, 30)
	y += 30 + GAP
	local toastW = math.min(vw - MARGIN * 2, 480)
	local toast = rect((vw - toastW) / 2, y, toastW, 30)
	local hudBottom = y + 30
	local compact = false

	local rowA: { Rect } = {}
	local rowB: { Rect } = {}
	local reserved: { Rect } = {}
	local placement = "dock"
	if touch then
		reserved = HudLayout.reservedTouchZones(vw, vh)
		local thumb, jump = reserved[1], reserved[2]
		local h = math.clamp(math.floor(math.min(vw, vh) * 0.12), HudLayout.MIN_TAP, 56)
		local midX0 = thumb.x + thumb.w + MARGIN
		local midW = jump.x - MARGIN - midX0
		if midW >= 4 * HudLayout.MIN_TAP + 3 * GAP then
			-- màn ngang: 2 hàng nằm giữa cần điều khiển và nút nhảy, sát đáy
			placement = "middle"
			local w = math.min(midW, 520)
			local x0 = midX0 + (midW - w) / 2
			local yB = vh - MARGIN - h
			rowB = row(4, x0, w, yB, h)
			rowA = row(3, x0, w, yB - GAP - h, h)
		else
			-- màn dọc hẹp (≤ 392px): 2 hàng full-width nằm TRÊN cả 2 vùng điều khiển
			placement = "above"
			local w = vw - MARGIN * 2
			local yB = math.min(thumb.y, jump.y) - MARGIN - h
			rowB = row(4, MARGIN, w, yB, h)
			rowA = row(3, MARGIN, w, yB - GAP - h, h)
			if rowA[1].y < hudBottom + GAP then
				compact = true
				toast = rect(toast.x, banner.y, toast.w, toast.h)
				banner = rect(banner.x, banner.y, banner.w, 0)
				hudBottom = toast.y + toast.h
			end
		end
	else
		local w = math.min(vw - MARGIN * 2, 600)
		local x0 = (vw - w) / 2
		local h = 46
		local yB = vh - MARGIN - h
		rowB = row(4, x0, w, yB, h)
		rowA = row(3, x0, w, yB - GAP - h, h)
	end

	local modalW = math.min(vw - 24, 480)
	local modalTop = top + barH + 8
	local modalH = math.min(vh - modalTop - 16, 460)
	local modal = rect((vw - modalW) / 2, modalTop, modalW, modalH)

	return {
		touch = touch,
		narrow = narrow,
		topBar = topBar,
		topRows = rows,
		statusRect = statusRect,
		resRect = resRect,
		topButtons = topButtons,
		terraRect = terraRect,
		banner = banner,
		toast = toast,
		rowA = rowA,
		rowB = rowB,
		modal = modal,
		reserved = reserved,
		hudBottom = hudBottom,
		compact = compact,
		minTap = HudLayout.MIN_TAP,
		placement = placement,
	}
end

function HudLayout.overlaps(a: Rect, b: Rect): boolean
	return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
end

return HudLayout
