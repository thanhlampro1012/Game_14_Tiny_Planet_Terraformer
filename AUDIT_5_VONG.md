# Nhật ký 5 vòng: kiểm thử → sửa → đề xuất → nâng cấp

Ngày: 2026-12-22 · Phạm vi: toàn bộ `src/`, `tools/`, `tests/` sau khi làm xong 12 Master Prompt (Pha 0–5).

## Điểm xuất phát (Pha 0.1–0.2)
- `verify_project.py` gốc chỉ dò chuỗi bằng regex; không có unit test, không có kiểm tra hình học map.
- Type check thật (`luau-lsp analyze --platform=roblox`): **34 lỗi** strict.
- Map: node 1 của mỗi hành tinh nằm **trong** bệ đáp; "đại dương" Solaria là Part `Ball` dẹt → Roblox vẽ thành quả cầu nhỏ, không thấy; bệ tàu con thoi lơ lửng tách khỏi sàn Trạm Chợ.
- Gameplay: xây và bán được ở bất kỳ đâu; tinh thể quặng chỉ để trang trí; 100% Địa hoá **không thể đạt** với 12 ô; gói `ore_bundle` cộng 0 quặng; GamePass Cực Quang không có tác dụng; toast chỉ có tiếng Anh.
- Dữ liệu: GetAsync lỗi → hồ sơ mặc định ghi đè dữ liệu thật khi lưu.

## Vòng 1 — Logic gameplay & phản hồi người chơi
- **Kiểm thử:** đọc lại luồng đào → xây → bán → bay → like trong `PlanetSandboxService` và HUD (chưa có Studio).
- **Lỗi tìm thấy:** nhiều toast liền nhau ghi đè, người chơi chỉ thấy cái cuối; đứng mép vùng Solaria-7 khi đang hồi chiêu bị spam toast "chờ …s" mỗi nhịp; Trạm Chợ chỉ bán được bằng phím, không có gợi ý trên thế giới.
- **Sửa:** hàng đợi toast (tối đa 4, bỏ trùng, 1.5–2.6s/toast); toast chờ Solaria tối đa 1 lần/8s.
- **Đề xuất → nâng cấp:** thêm `ProximityPrompt` song ngữ "Bán 10 quặng" ở Trạm Chợ (phím R / R1), dùng chung rate limit với remote bán.

## Vòng 2 — An toàn dữ liệu & mua hàng
- **Lỗi tìm thấy:** `BindToClose` chỉ *bắt đầu* lưu rồi trả về → server có thể tắt trước khi `UpdateAsync` xong; biên nhận DevProduct có thể ghi vào hồ sơ tạm (chưa tải xong) và trùng lặp khi Roblox gọi lại.
- **Sửa:** đếm `savesInFlight` + `waitForSaves(25)` trong `BindToClose`; `recordPurchase` chỉ ghi vào hồ sơ đã tải, bỏ trùng, trả `false` để Roblox giao lại sau. Sửa chéo luôn cho Game 13.
- **Nâng cấp:** mọi hành động (đào/xây/bán/bay/like/shop) bị chặn khi hồ sơ chưa tải xong → không mất tiến trình lúc vừa vào.

## Vòng 3 — Hiệu năng
- **Kiểm thử:** đếm Part có `PointLight` và việc server làm mỗi frame.
- **Lỗi tìm thấy:** mỗi công trình có 2–3 đèn (12 ô × 4 hành tinh → hơn 100 đèn); quay cánh quạt drone và đèn hiệu bằng server → replicate CFrame liên tục.
- **Sửa:** chỉ giữ đèn ở quả cầu Orb và nắp Trạm Nước; quay khối, tàu con thoi, sao băng chạy ở client (`WorldFxController`, tag `TP_Spin`, giới hạn 520 stud); sao băng bỏ qua khi xa > 700 stud.
- **Nâng cấp:** tàu con thoi đồng bộ theo `GetServerTimeNow()` → mọi người thấy cùng vị trí mà không cần server gửi gì; đồng bộ HUD 0.15s khi có thay đổi, 2s định kỳ.

## Vòng 4 — HUD điện thoại (Pha 4.1)
- **Kiểm thử mới:** 17 cỡ màn 320–1920px × cảm ứng/chuột × thanh Roblox: không tràn, nút ≥ 44px, không đè cần điều khiển/nút nhảy, modal cao đủ dùng; thử 2 kiểu đặt nút ("middle" khi đủ chỗ giữa cần và nút nhảy, "above" khi hẹp).
- **Lỗi tìm thấy:** ở màn rất thấp (vd 320×568, cảm ứng), hàng nút đè lên banner gợi ý.
- **Sửa:** chế độ `compact` ẩn banner và đưa toast lên trên.
- **Nâng cấp:** khi rảnh, ô toast hiển thị nội dung banner (gợi ý công trình cho chỉ số thấp nhất) → màn nhỏ không mất gợi ý.

## Vòng 5 — Cân bằng & vật lý
- **Kiểm thử mới:** duyệt mọi tổ hợp ≤ 12 công trình; fuzz 6000 bước đi bộ trên cầu; mô phỏng nhịp chơi người mới.
- **Lỗi tìm thấy:**
  - 12 Đèn Giao Thương cũng đạt 100% (spam 1 loại).
  - `walkStep` giữ vận tốc cũ khi đổi mặt phẳng tiếp tuyến → tốc độ cộng dồn vượt 16 stud/s.
  - Người mới đạt 100% chỉ sau **58s** (quá nhanh, hết mục tiêu).
- **Sửa:** Đèn chỉ còn +10 Điện (công trình kinh tế); chiếu vận tốc lên mặt tiếp tuyến mới và kẹp tốc độ; đào 3 quặng/0.9s, bán 3 Cr/quặng, drone 2 quặng · 4 Cr/2s, giá công trình ×2.
- **Kết quả:** 100% sau 90–360s (test khoá lại), drone chậm hơn đào tay, không loại nào spam một mình đạt 100%.

## Kết quả cuối
```
python -X utf8 tools/verify_project.py   (có LUAU_BIN, LUAU_LSP_BIN, LUAU_DEFS)
[PASS] 1/13 … [PASS] 13/13
Luau tests: 22 passed, 0 failed · luau-lsp: 0 lỗi (gốc 34) · Selene 0/0 · Map checks ALL PASS · Rojo build OK
```

## Chưa xác minh (cần chủ game)
- Chạy thật trong Roblox Studio: trọng lực hướng tâm (`VectorForce` + `AlignOrientation`), camera Scriptable khi đi mặt dưới hành tinh, animation đi bộ, âm thanh, HUD trên điện thoại thật.
- GamePass/DevProduct/Badge ID thật và DataStore trên server live (Pha 5.2). Max Players phải đặt = 4.
- Chưa có khoá phiên DataStore giữa nhiều server.

## Đề xuất cho bản sau
- Khoá phiên DataStore (session lock) trước khi mở server công khai.
- Chế độ "trang trí tự do": đặt cây/đá nhỏ ngoài 12 ô.
- Bảng xếp hạng toàn cầu (OrderedDataStore) cho % Địa hoá và ♥.
