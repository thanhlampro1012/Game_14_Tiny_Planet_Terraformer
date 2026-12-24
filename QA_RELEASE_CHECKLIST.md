# Release Checklist — Tiny Planet Terraformer

Danh sách kiểm tra kỹ thuật, playtest Studio và chuẩn bị media DevOrbit trước khi publish public.

## 1. Kiểm tra tự động
- [x] `Python 3.13`, `Rojo 7.4.4`, `Selene 0.27.1`, `Lune 0.8.9`, `luau-lsp` hoạt động đầy đủ.
- [x] `python -X utf8 tools/build_roblox_artifacts.py` đồng bộ 3 lớp (`src/`, `_MVP.rbxlx`, `_Package.rbxmx`).
- [x] `python -X utf8 tools/verify_project.py` đạt **`13/13 CHECKS`** (`lune`: 22/22 passed, `luau-lsp` 0 lỗi, `map_checks.py` ALL PASS, Selene 0/0, Rojo OK).
- [x] CI `.github/workflows/ci.yml` tự cài Rokit + Lune + `luau-lsp` và chạy kiểm định 13 lớp mỗi lần push.
- [x] `DataProfileService` có `sessionLock`, `ProcessReceipt` atomic qua DataStore v2, kinh tế đi qua `Economy.luau` thuần.

## 2. Playtest Matrix (Roblox Studio / Private Server)
- [ ] **Title Orbit & Photo Mode (Pha 1):** Deep Space Glass Title/Loading Overlay + camera orbit hành tinh; nút `CAM`/`ẢNH` (nút thứ 5 trên `topBar`, ≥ 44px kể cả `320px`), phím `H` ẩn/hiện HUD, `Esc` thoát, nút `ExitPhotoBtn` rõ ràng.
- [ ] **Đọc hiểu trong trận (Pha 2):** `WaypointController` 3D chỉ `OreCrystal` gần nhất, `Trade Hub`, `Solaria-7`, `Your Planet`; lớp phủ `CdFill` trên nút Mine / Solaria; chấm đỏ `RedDot` trên Shop.
- [ ] **Thẩm mỹ Cozy Deep-Space Glass (Pha 3):** Shop **4 tab** (`GIFTS`, `UPG`, `SKINS`, `VIP`), `ViewportFrame` 3D xoay cho **5 skin hành tinh** (kiểm vòng cực quang nghiêng của `galaxy`) và **5 công trình** trong Build modal, modal **Settings** (Language, BGM, SFX, Reduce Motion, How to Play), `UIScale` press tween.
- [ ] **Gameplay lõi:** Đi bộ mặt cầu `SphereWalkController` mượt không xoay camera lỗi, khai thác/xây/tái chế, Cực quang + mưa sao băng, tàu con thoi spline đồng bộ `GetServerTimeNow`, ghé thăm + Like hành tinh bạn bè, bảng xếp hạng 3D.
- [ ] **Edge Cases:** Không rò slot hành tinh khi người chơi rời/vào liên tục; không farm lỗ/lời qua xây-tái chế VIP; rejoin giữ nguyên Credits, quặng, công trình, skin, thành tựu.

### Device Emulator (bắt buộc kiểm cả **VI** và **EN**)
| Cỡ màn hình | Chế độ | Kiểm tra chính | VI | EN |
| :--- | :--- | :--- | :---: | :---: |
| `320×568` | Dọc · Touch | `topBar` 5 nút (gồm `CAM`/`ẢNH`) ≥ 44px, 2 hàng nút Đào/Xây/Bán không đè nhau | [ ] | [ ] |
| `390×844` | Dọc · Touch | Thanh Terraform 4 chỉ số dễ đọc, Build modal & Shop 4 tab cuộn mượt | [ ] | [ ] |
| `844×390` | Ngang · Touch | Roblox topbar inset `58px` không cắt modal, nút `ExitPhotoBtn` dễ bấm | [ ] | [ ] |
| `768×1024` | iPad | `ViewportFrame` hành tinh & công trình rõ nét, cân đối 2 bên | [ ] | [ ] |
| `1920×1080` | PC | Photo Mode (`H`/`Esc`) sạch HUD để chụp ảnh bìa & clip đẹp | [ ] | [ ] |

## 3. Asset ID thật trước khi Publish LIVE
Điền đủ **6 Asset ID** vào `src/shared/MonetizationConfig.luau` rồi đặt `DEV_FREE_TEST_IN_STUDIO = false`:

| Loại | Key | Giá | Asset ID |
| :--- | :--- | :---: | :---: |
| GamePass | `vip_architect` | 149 R$ | `0` |
| GamePass | `double_ore` | 199 R$ | `0` |
| GamePass | `aurora_sky` | 99 R$ | `0` |
| DevProduct | `credits_s` (+600 Credits) | 49 R$ | `0` |
| DevProduct | `credits_l` (+2,500 Credits) | 149 R$ | `0` |
| DevProduct | `ore_bundle` (+100 Star Ore) | 39 R$ | `0` |

*(Tùy chọn)* Điền **8 `badgeId`** vào `ACHIEVEMENTS` trong `src/shared/GameConfig.luau`: `first_build`, `architect`, `terraform_50`, `terraform_100`, `friendly`, `famous`, `explorer`, `trader`.

Chạy cổng kiểm tra cuối trước khi mở public:
```powershell
python -X utf8 tools/build_roblox_artifacts.py; python -X utf8 tools/verify_project.py --release
```

## 4. Ảnh thật & Clip cho Roblox / DevOrbit
- [ ] Icon `512×512` và 3 ảnh in-game thật (tỉ lệ `16:9`, dùng **Photo Mode `H`** để ẩn HUD):
  1. Cảnh **đi bộ mặt cầu hành tinh** với 5 công trình đã xây & cực quang.
  2. Cảnh **Title Orbit / Trạm Chợ CentralHubDeck** + tàu con thoi đang bay.
  3. Cảnh **Shop 4 tab `SKINS` 3D** (hành tinh `galaxy`) hoặc **Build modal 3D**.
- [ ] Quay 1 clip `10–15s` cảnh đi vòng quanh hành tinh 100% Terraform dưới cực quang & mưa sao băng.
- [ ] Thay ảnh `D:\GITHUB\DevOrbit\media\covers\tiny-planet-terraformer.jpg` (và thêm ảnh vào `screens/`), sau đó chạy trong `D:\GITHUB\DevOrbit`:
```powershell
python scripts/media_variants.py; python scripts/media_variants.py --check
```
- [ ] Mô tả EN/VI, bảng phân loại độ tuổi, quyền Audio & Badge, kiểm tra private server trước khi mở public.
