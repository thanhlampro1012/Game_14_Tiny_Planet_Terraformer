# AGENTS.md — `Game_14_Tiny_Planet_Terraformer`

## Quy tắc mã
- 100% Luau `--!strict`, 0 `any` (kể cả trong test: dùng `(x :: unknown) :: T`), 0 API cũ (`wait/spawn/delay`, `BodyVelocity/BodyGyro/BodyPosition`, `AwardBadge`).
- Logic tính toán đặt trong module thuần (`SphereMath`, `Economy`, `HudLayout`) để `tests/run.luau` chạy được bằng luau CLI.
- Mọi RemoteEvent client→server: kiểm kiểu + whitelist + `SecurityGuard.checkRateLimit`. Không tin vị trí/giá trị từ client cho tài nguyên.
- Hiệu ứng thuần hình ảnh (quay khối, tàu con thoi, sao băng) chạy ở client; server chỉ gắn tag `GameConfig.SPIN_TAG` hoặc gửi `FxCue`.

## Bản đồ (1 nguồn)
- Sửa `tools/map_data.py` rồi chạy `python -X utf8 tools/build_roblox_artifacts.py` → sinh `src/shared/MapLayout.luau`, `src/shared/WorldData.luau`, `.rbxlx`, `.rbxmx`, `STUDIO_COMMAND_BAR_BUILD_MAP.luau`, `sourcemap.json`.
- `Workspace.TinyPlanetMap`: `Hub/` (`CentralHubDeck`, `TradeTerminal` + ProximityPrompt, `LeaderboardBoard`, `WarpBeacon_1..4`, `ShuttleDockPad`, `HubSpawn`), `Planets/Planet_<1..4>/` (`PlanetCore_*`, `PlanetAtmo_*`, `PlanetPad_*`, `PlanetNode_<slot>_<1..12>`, `OreCrystal_*`, `PlanetRock_*`, `Buildings/`), `Solaria/` (`SolariaCore`, `SolariaAtmo`, `SolariaDock`, `SolariaLake_1..4`), Model `Shuttle`.
- Part `Ball` của Roblox luôn là hình cầu theo cạnh nhỏ nhất → khai báo kích thước đều (map_checks kiểm).

## RemoteEvents (`ReplicatedStorage.TinyPlanetRemotes`)
`MineResource`, `BuildStructure(id | "recycle")`, `TradeAction`, `FlyTo("home" | "hub" | "solaria" | "p1".."p4")`, `LikePlanet(userId)`, `ShopAction(act, arg)`, `MonetizeRequest(kind, key)`, `SetLanguage("en" | "vi")`, `StateSync` (server→client), `ToastNotify` (server→client), `FxCue` (server→client).

## Kiểm định
`python -X utf8 tools/verify_project.py` phải in `13/13` (đặt `LUAU_BIN`, `LUAU_LSP_BIN`, `LUAU_DEFS` để lớp 9–10 không SKIP).
