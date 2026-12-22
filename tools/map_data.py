#!/usr/bin/env python3
"""Nguồn dữ liệu map DUY NHẤT cho Game 14: Tiny Planet Terraformer.

Từ file này `build_roblox_artifacts.py` sinh ra (luôn khớp nhau):
  1. `src/shared/MapLayout.luau`        danh sách khối để MapBuilder dựng khi chạy bằng Rojo
  2. `src/shared/WorldData.luau`        tâm/bán kính hành tinh, 12 hướng node, đường bay tàu (dùng cho gameplay + test)
  3. Workspace trong `*_MVP.rbxlx` và `STUDIO_COMMAND_BAR_BUILD_MAP.luau`

Quy ước: đơn vị stud; `rot` là góc Euler độ theo CFrame.Angles(rx, ry, rz) (R = Rx·Ry·Rz);
`group` là đường dẫn trong `Workspace.TinyPlanetMap`, nhóm bắt đầu bằng "@" là Model.
"""
from __future__ import annotations

import math
from dataclasses import dataclass, field

PLANET_R = 22.0
ATMO_SCALE = 1.22
PLANET_CENTERS: list[tuple[float, float, float]] = [(-96.0, 24.0, 0.0), (96.0, 24.0, 0.0), (0.0, 24.0, 100.0), (80.0, 30.0, -80.0)]
SOLARIA_CENTER = (0.0, 22.0, -104.0)
SOLARIA_R = 18.0
HUB_CENTER = (0.0, 0.0, 0.0)
HUB_RADIUS = 24.0
HUB_TOP_Y = 1.0
PAD_DIAMETER = 10.0
NODE_SIZE = 5.0
LEADERBOARD_POS = (0.0, 9.5, -21.0)

# Vòng bay tàu con thoi (Catmull-Rom khép kín) — tránh mọi hành tinh & khí quyển
SHUTTLE_PATH: list[tuple[float, float, float]] = [
    (0.0, 26.0, 36.0), (-50.0, 50.0, 44.0), (-96.0, 74.0, 24.0), (-62.0, 68.0, 76.0),
    (0.0, 74.0, 104.0), (60.0, 68.0, 62.0), (100.0, 74.0, 4.0), (84.0, 80.0, -76.0),
    (36.0, 72.0, -116.0), (-6.0, 66.0, -104.0), (-44.0, 54.0, -58.0), (-22.0, 36.0, 4.0),
]


@dataclass
class P:
    name: str
    size: tuple[float, float, float]
    pos: tuple[float, float, float]
    color: tuple[int, int, int]
    mat: str = "SmoothPlastic"
    group: str = ""
    rot: tuple[float, float, float] = (0.0, 0.0, 0.0)
    shape: str = "Block"  # Block | Ball | Cylinder
    collide: bool = True
    transp: float = 0.0
    cls: str = "Part"  # Part | SpawnLocation
    primary: bool = False
    tags: tuple[str, ...] = field(default_factory=tuple)


def norm(v: tuple[float, float, float]) -> tuple[float, float, float]:
    ln = math.sqrt(v[0] ** 2 + v[1] ** 2 + v[2] ** 2)
    return (v[0] / ln, v[1] / ln, v[2] / ln)


def add(a: tuple[float, float, float], b: tuple[float, float, float], k: float = 1.0) -> tuple[float, float, float]:
    return (a[0] + b[0] * k, a[1] + b[1] * k, a[2] + b[2] * k)


def icosa_dirs() -> list[tuple[float, float, float]]:
    """12 đỉnh khối 20 mặt đều: phân bố đều nhất cho 12 node (góc nhỏ nhất ≈ 63.4°).
    Không có đỉnh nào trong vòng 30° quanh cực Bắc (chỗ đặt bệ đáp tàu)."""
    phi = (1 + math.sqrt(5)) / 2
    raw = [(-1, phi, 0), (1, phi, 0), (0, 1, phi), (0, 1, -phi), (phi, 0, 1), (-phi, 0, 1),
           (phi, 0, -1), (-phi, 0, -1), (0, -1, phi), (0, -1, -phi), (-1, -phi, 0), (1, -phi, 0)]
    return [norm((float(a), float(b), float(c))) for a, b, c in raw]


def face_dirs() -> list[tuple[float, float, float]]:
    """20 tâm mặt (hướng đá/tinh thể trang trí — luôn nằm giữa các node)."""
    v = icosa_dirs()
    out: list[tuple[float, float, float]] = []
    n = len(v)
    for i in range(n):
        for j in range(i + 1, n):
            for k in range(j + 1, n):
                a, b, c = v[i], v[j], v[k]
                if all(sum(x * y for x, y in zip(p, q)) > 0.4 for p, q in ((a, b), (b, c), (a, c))):
                    out.append(norm((a[0] + b[0] + c[0], a[1] + b[1] + c[1], a[2] + b[2] + c[2])))
    return out


def up_rot(d: tuple[float, float, float]) -> tuple[float, float, float]:
    """Góc Euler (độ, ry = 0) để trục Y cục bộ trùng hướng d: d = (-sin rz, cos rz·cos rx, cos rz·sin rx)."""
    rz = -math.asin(max(-1.0, min(1.0, d[0])))
    rx = math.atan2(d[2], d[1])
    return (math.degrees(rx), 0.0, math.degrees(rz))


def cyl_up_rot(d: tuple[float, float, float]) -> tuple[float, float, float]:
    """Góc Euler (ry = 0) để TRỤC X cục bộ (trục Cylinder) trùng hướng d: d = (cos rz, sin rz·cos rx, sin rz·sin rx)."""
    rz = math.acos(max(-1.0, min(1.0, d[0])))
    rx = math.atan2(d[2], d[1])
    return (math.degrees(rx), 0.0, math.degrees(rz))


def _vcyl(name: str, diameter: float, height: float, pos: tuple[float, float, float], color: tuple[int, int, int], mat: str = "SmoothPlastic", group: str = "", **kw: object) -> P:
    return P(name, (height, diameter, diameter), pos, color, mat, group, rot=(0.0, 0.0, 90.0), shape="Cylinder", **kw)  # type: ignore[arg-type]


def hub() -> list[P]:
    g = "Hub"
    out = [
        _vcyl("CentralHubDeck", HUB_RADIUS * 2, 2.0, (0.0, 0.0, 0.0), (30, 41, 59), "DiamondPlate", g),
        _vcyl("HubRing", HUB_RADIUS * 2 + 2, 0.4, (0.0, 0.3, 0.0), (56, 189, 248), "Neon", g, collide=False, transp=0.35),
        _vcyl("HubCenterEmblem", 10.0, 0.3, (0.0, 1.15, 0.0), (250, 204, 21), "Neon", g, collide=False),
        P("TradeTerminal", (6, 5, 3), (13.0, 3.5, -10.0), (51, 65, 85), "Metal", g),
        P("TradeTerminalScreen", (5, 3, 0.3), (13.0, 4.0, -8.4), (250, 204, 21), "Neon", g, collide=False),
        P("LeaderboardBoard", (18, 11, 0.8), LEADERBOARD_POS, (15, 23, 42), "SmoothPlastic", g),
        P("LeaderboardFrameTop", (19, 0.6, 1.0), (0.0, 15.3, -21.0), (56, 189, 248), "Neon", g, collide=False),
        P("LeaderboardPostL", (1, 4, 1), (-8.0, 2.0, -21.0), (71, 85, 105), "Metal", g),
        P("LeaderboardPostR", (1, 4, 1), (8.0, 2.0, -21.0), (71, 85, 105), "Metal", g),
        _vcyl("ShuttleDockPad", 12.0, 0.8, (0.0, 1.4, 29.0), (226, 232, 240), "SmoothPlastic", g),  # chồng mép sàn → đi bộ ra được
        P("HubSpawn", (8, 1, 8), (0.0, 1.5, 12.0), (56, 189, 248), "SmoothPlastic", g, cls="SpawnLocation"),
    ]
    # cột đèn chỉ hướng tới từng hành tinh ở mép sàn
    for slot, c in enumerate(PLANET_CENTERS, 1):
        d = norm((c[0], 0.0, c[2]))
        x, z = d[0] * (HUB_RADIUS - 2.5), d[2] * (HUB_RADIUS - 2.5)
        out.append(_vcyl(f"WarpBeacon_{slot}", 1.6, 7.0, (x, 4.5, z), (139, 92, 246), "Neon", g, collide=False))
    return out


def planet(slot: int, c: tuple[float, float, float]) -> list[P]:
    g = f"Planets/Planet_{slot}"
    r = PLANET_R
    out = [
        P(f"PlanetCore_{slot}", (r * 2, r * 2, r * 2), c, (148, 128, 118), "Slate", g, shape="Ball", tags=("core",)),
        P(f"PlanetAtmo_{slot}", (r * 2 * ATMO_SCALE,) * 3, c, (165, 180, 252), "ForceField", g, shape="Ball", collide=False, transp=0.85, tags=("atmo",)),
        _vcyl(f"PlanetPad_{slot}", PAD_DIAMETER, 1.0, (c[0], c[1] + r + 0.3, c[2]), (226, 232, 240), "SmoothPlastic", g, tags=("pad",)),
        P(f"PlanetPadLight_{slot}", (0.6, 0.3, 0.6), (c[0], c[1] + r + 0.95, c[2]), (56, 189, 248), "Neon", g, collide=False),
    ]
    for n, d in enumerate(icosa_dirs(), 1):
        out.append(P(f"PlanetNode_{slot}_{n}", (NODE_SIZE, 0.4, NODE_SIZE), add(c, d, r + 0.1), (100, 116, 139), "SmoothPlastic", g,
                     rot=up_rot(d), collide=False, transp=0.2, tags=("node",)))
    faces = face_dirs()
    for k, d in enumerate(faces[::2], 1):  # 10 tâm mặt xen kẽ: đá & tinh thể
        if d[1] > 0.86:
            continue  # chừa bệ đáp
        if k % 3 == 0:
            out.append(P(f"OreCrystal_{slot}_{k}", (1.6, 4.2, 1.6), add(c, d, r + 1.2), (168, 85, 247), "Glass", g, rot=up_rot(d), collide=False, transp=0.1, tags=("crystal",)))
        else:
            # Ball trong Roblox luôn là hình cầu theo cạnh nhỏ nhất → khai báo kích thước đều cho đúng thực tế
            out.append(P(f"PlanetRock_{slot}_{k}", (2.8, 2.8, 2.8), add(c, d, r + 0.3), (120, 104, 96), "Slate", g, shape="Ball", tags=("rock",)))
    return out


def solaria() -> list[P]:
    g = "Solaria"
    c, r = SOLARIA_CENTER, SOLARIA_R
    out = [
        P("SolariaCore", (r * 2,) * 3, c, (34, 197, 94), "Grass", g, shape="Ball", tags=("core",)),
        P("SolariaAtmo", (r * 2 * ATMO_SCALE,) * 3, c, (56, 189, 248), "ForceField", g, shape="Ball", collide=False, transp=0.62, tags=("atmo",)),
        _vcyl("SolariaDock", 12.0, 1.0, (c[0], c[1] + r + 0.3, c[2]), (250, 204, 21), "SmoothPlastic", g, tags=("pad",)),
    ]
    # 4 hồ nước: đĩa Cylinder nằm sát mặt cầu ở các tâm mặt phía dưới (giữa các node công trình)
    lakes = [d for d in face_dirs() if d[1] < 0.5][:4]
    for k, d in enumerate(lakes, 1):
        out.append(P(f"SolariaLake_{k}", (0.3, 7.0, 7.0), add(c, d, r - 0.05), (14, 165, 233), "Glass", g, rot=cyl_up_rot(d), shape="Cylinder", collide=False, transp=0.25, tags=("lake",)))
    return out


def shuttle() -> list[P]:
    g = "@Shuttle"
    x, y, z = SHUTTLE_PATH[0]
    return [
        P("ShuttleBody", (4, 3, 10), (x, y, z), (241, 245, 249), "SmoothPlastic", g, collide=False, primary=True),
        P("ShuttleNose", (3.6, 3.6, 3.6), (x, y, z - 5.2), (241, 245, 249), "SmoothPlastic", g, shape="Ball", collide=False),
        P("ShuttleCockpit", (2.6, 1.4, 3), (x, y + 1.6, z - 3), (56, 189, 248), "Glass", g, collide=False, transp=0.2),
        P("ShuttleWingL", (5, 0.4, 4), (x - 4.4, y - 0.6, z + 1.5), (59, 130, 246), "Metal", g, collide=False),
        P("ShuttleWingR", (5, 0.4, 4), (x + 4.4, y - 0.6, z + 1.5), (59, 130, 246), "Metal", g, collide=False),
        P("ShuttleFin", (0.4, 3, 3), (x, y + 2.6, z + 3.6), (59, 130, 246), "Metal", g, collide=False),
        P("ShuttleEngine", (2.2, 2.2, 2.2), (x, y, z + 5.4), (251, 146, 60), "Neon", g, shape="Ball", collide=False),
    ]


def build_layout() -> list[P]:
    parts = hub()
    for slot, c in enumerate(PLANET_CENTERS, 1):
        parts += planet(slot, c)
    parts += solaria() + shuttle()
    names = [p.name for p in parts]
    dup = {n for n in names if names.count(n) > 1}
    assert not dup, f"Tên khối bị trùng: {sorted(dup)}"
    return parts


def rot_matrix(rot: tuple[float, float, float]) -> list[list[float]]:
    """R = Rx · Ry · Rz — khớp CFrame.Angles(rx, ry, rz)."""
    rx, ry, rz = (math.radians(a) for a in rot)
    cx, sx, cy, sy, cz, sz = math.cos(rx), math.sin(rx), math.cos(ry), math.sin(ry), math.cos(rz), math.sin(rz)
    rxm = [[1, 0, 0], [0, cx, -sx], [0, sx, cx]]
    rym = [[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]
    rzm = [[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]]

    def mul(a: list[list[float]], b: list[list[float]]) -> list[list[float]]:
        return [[sum(a[i][k] * b[k][j] for k in range(3)) for j in range(3)] for i in range(3)]

    return mul(mul(rxm, rym), rzm)


def catmull_rom(points: list[tuple[float, float, float]], t: float) -> tuple[float, float, float]:
    """Spline khép kín, t ∈ [0, 1) — cùng công thức với SphereMath.splinePoint (Luau)."""
    n = len(points)
    f = (t % 1.0) * n
    i = int(math.floor(f))
    u = f - i
    p0, p1, p2, p3 = points[(i - 1) % n], points[i % n], points[(i + 1) % n], points[(i + 2) % n]
    u2, u3 = u * u, u * u * u
    return tuple(0.5 * (2 * p1[k] + (-p0[k] + p2[k]) * u + (2 * p0[k] - 5 * p1[k] + 4 * p2[k] - p3[k]) * u2 + (-p0[k] + 3 * p1[k] - 3 * p2[k] + p3[k]) * u3) for k in range(3))  # type: ignore[return-value]


if __name__ == "__main__":
    lay = build_layout()
    print(f"{len(lay)} khối · {len(icosa_dirs())} node/hành tinh · {len(face_dirs())} tâm mặt")
