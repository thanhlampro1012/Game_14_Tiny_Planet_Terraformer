# Tiny Planet Terraformer · Kỹ Sư Tiểu Hành Tinh

Game Roblox **cozy sandbox** cho 1–4 người. Mỗi người nhận một tiểu hành tinh hình cầu bụi đá, **đi bộ vòng quanh nó** (trọng lực hướng tâm), đào Quặng Sao, xây 12 công trình 3D và biến nó thành thế giới sống 100% — có vòng cực quang và mưa sao băng.

> *EN — Own a tiny spherical asteroid, walk all the way around it, mine Star Ore and build 12 structures to terraform it to 100% (aurora ring + meteor shower). Visit friends' planets, leave a ♥ and race up the 3D leaderboard. Auto EN/VI.*

## Chơi thử trong Roblox Studio
1. Mở `Game_14_Tiny_Planet_Terraformer_MVP.rbxlx` bằng **Roblox Studio** → **Play (F5)**. Muốn thử ghé thăm/Like: **Test → Clients and Servers → 2 Players**.
2. Mã quà: `PLANET14`, `TERRAFORM`, `DEVORBIT`.
3. Cửa hàng Robux đang ở chế độ **thử miễn phí trong Studio** (`DEV_FREE_TEST_IN_STUDIO = true`), không trừ Robux thật.

| Phím | Điện thoại | Tay cầm | Tác dụng |
|---|---|---|---|
| `E` (giữ được) | ĐÀO | `X` | Đào quặng trên hành tinh của bạn (tia laser tới tinh thể tím) |
| `B` | XÂY | `Y` | Mở bảng 5 công trình + tái chế |
| `R` | BÁN | `R1` | Bán 10 quặng ở Trạm Chợ (hoặc từ xa nếu có Đèn Giao Thương) |
| `1` `2` `3` | NHÀ · CHỢ · SOLARIA | D-pad | Bay về nhà / Trạm Chợ / Solaria-7 |
| `4` | BẠN BÈ | D-pad ↓ | Danh sách hành tinh trong server: GHÉ THĂM + THẢ ♥ |
| Chuột phải kéo / vuốt nửa phải | | Cần phải | Xoay camera khi đứng trên hành tinh |

## Có gì trong game
- **Đi bộ vòng quanh hành tinh (Pha 1.2):** trọng lực kéo về tâm, đi được cả mặt dưới; camera tự xoay theo pháp tuyến.
- **12 công trình 3D (Pha 1.1):** Pin Mặt Trời, Trạm Nước, Vòm Sinh Thái, Drone Đào Quặng (cánh quạt quay), Đèn Giao Thương — mỗi cái nhiều khối, dựng thẳng theo pháp tuyến mặt cầu. Ô kế tiếp phát sáng xanh.
- **Địa hoá 4 chỉ số:** Ôxy · Nước · Cây xanh · Điện. Phải cân bằng cả 4 mới đạt 100% (spam 1 loại không được). Hành tinh xanh dần, khí quyển trong dần.
- **100% (Pha 2.1):** vòng cực quang 28 dải màu quay quanh hành tinh + mưa sao băng cho cả server, rồi mưa nhỏ định kỳ.
- **Tàu con thoi (Pha 2.2):** bay vòng spline qua 4 hành tinh và Solaria-7, đồng bộ theo giờ server.
- **Xã hội (Pha 3.1–3.2):** ghé thăm hành tinh bạn bè, thả ♥ (mỗi người 1 lần/ngày, cả hai cùng được Credits), **Bảng Xếp Hạng 3D** "Top Greenest Planets" ở Trạm Chợ.
- **Solaria-7:** hành tinh mẫu đã sống 100% (công trình thật, hồ nước); tới nơi nhận thưởng thám hiểm theo hồi chiêu.
- **Tiến trình (Pha 4.2):** 4 nâng cấp, 4 nhiệm vụ ngày, quà 7 ngày, 8 thành tựu (BadgeService), 4 skin hành tinh **Băng Giá · Pha Lê · Hoàng Kim · Ngân Hà** (Ngân Hà mở miễn phí khi đạt 100%).
- **An toàn (Pha 5.1):** kinh tế thuần có fuzz test (không âm, không nhân bản qua xây/tái chế), mọi remote có whitelist + rate limit, không ghi đè hồ sơ khi DataStore tải lỗi, chờ lưu xong khi server tắt, biên nhận Robux lưu trước khi báo "đã giao".

## Kiểm định (PowerShell)
```powershell
# Sinh lại map + MapLayout/WorldData + .rbxlx/.rbxmx/sourcemap từ tools/map_data.py
python -X utf8 tools/build_roblox_artifacts.py
# 13 lớp kiểm định (cần rokit: rojo + selene)
python -X utf8 tools/verify_project.py
# Tuỳ chọn: bật unit test Luau và type check thật
$env:LUAU_BIN = "C:\tools\luau.exe"
$env:LUAU_LSP_BIN = "C:\tools\luau-lsp.exe"
$env:LUAU_DEFS = "C:\tools\globalTypes.d.luau"
python -X utf8 tools/verify_project.py
```
Thiếu `luau`/`luau-lsp` thì lớp 9–10 in `[SKIP]` (không tính là PASS). Đã kiểm với luau 0.751 và luau-lsp 1.71.0.

## Cấu trúc
- `tools/map_data.py` — **nguồn duy nhất** của bản đồ (129 khối, 12 hướng node theo khối 20 mặt đều). Không sửa tay `MapLayout.luau`, `WorldData.luau`, `.rbxlx`, Command Bar.
- `tools/map_checks.py` — khí quyển không chồng nhau, node không đè bệ đáp/đá/tinh thể, tàu con thoi không xuyên hành tinh, spawn sát sàn, bảng xếp hạng quay mặt về spawn.
- `src/shared` — cấu hình, kiểu, song ngữ, `SphereMath` + `Economy` (logic thuần, có test), `BuildingModels` (mẫu 3D).
- `src/server` — `PlanetSandboxService` (gameplay), `SpaceFxService` (cực quang), `MapBuilder`, DataStore, Monetization, SecurityGuard.
- `src/client` — `SphereWalkController` (trọng lực hướng tâm), `WorldFxController` (tàu, sao băng, tia đào), `HudController` + `HudLayout` (bố cục thuần, test 320–1920px).
- `tests/run.luau` — 22 nhóm test + fuzz (6000 bước đi bộ, 30000 thao tác kinh tế, 5000 tham số remote, rate limit).
- `AUDIT_5_VONG.md` — nhật ký 5 vòng kiểm thử → sửa → đề xuất → nâng cấp.

## Việc chủ game cần làm trước khi LIVE (Pha 5.2)
1. Tạo GamePass/DevProduct trên Creator Hub, điền `assetId` vào `src/shared/MonetizationConfig.luau`.
2. Tạo 8 Badge, điền `badgeId` trong `GameConfig.ACHIEVEMENTS`.
3. Đặt `DEV_FREE_TEST_IN_STUDIO = false`, bật **Studio Access to API Services** để thử DataStore.
4. **Game Settings → Max Players = 4** (4 hành tinh = 4 người; người thứ 5 vào sẽ là khách).
5. Playtest trong Studio (PC + giả lập điện thoại ≤ 392px), đặc biệt cảm giác đi bộ vòng quanh hành tinh, rồi Publish.

## Giới hạn hiện tại
- Chưa chạy trong Roblox Studio thật ở phiên này (máy không cài Studio). Đã kiểm bằng type check strict, unit/fuzz test, kiểm tra hình học map và Rojo build. **Trọng lực hướng tâm và camera cần playtest** để tinh chỉnh độ mượt.
- Hoạt ảnh đi bộ trên hành tinh dùng animation mặc định của Roblox (R15 `507777826`, R6 `180426354`).
- DataStore đã có khoá phiên (`sessionLock`) theo `JobId` và biên nhận giao dịch atomic (`UpdateAsync` thành công mới cộng vào RAM).
