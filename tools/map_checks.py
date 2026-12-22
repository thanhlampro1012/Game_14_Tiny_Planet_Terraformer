#!/usr/bin/env python3
"""Kiểm tra hình học map Game 14 (không cần Roblox Studio).

Chạy: python -X utf8 tools/map_checks.py
Bắt các lỗi kiểu bản gốc: node bị vùi trong bệ đáp, hành tinh chồng khí quyển nhau,
tàu con thoi bay xuyên hành tinh, spawn lơ lửng, bảng xếp hạng quay lưng về người chơi.
"""
from __future__ import annotations

import math
import sys
from pathlib import Path

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8")  # type: ignore[union-attr]

sys.path.insert(0, str(Path(__file__).resolve().parent))
from map_data import (  # noqa: E402
    ATMO_SCALE, HUB_RADIUS, HUB_TOP_Y, LEADERBOARD_POS, NODE_SIZE, PAD_DIAMETER, PLANET_CENTERS, PLANET_R,
    SHUTTLE_PATH, SOLARIA_CENTER, SOLARIA_R, build_layout, catmull_rom, face_dirs, icosa_dirs,
)

V = tuple[float, float, float]

# Bán kính chiếm chỗ lớn nhất của 1 công trình (Bio-Dome đế Ø5.2) — đọc từ BuildingModels
BUILDING_FOOTPRINT_R = 2.6
SHUTTLE_HALF_LEN = 6.0


def dist(a: V, b: V) -> float:
    return math.sqrt(sum((a[i] - b[i]) ** 2 for i in range(3)))


def dot(a: V, b: V) -> float:
    return sum(a[i] * b[i] for i in range(3))


def ang(a: V, b: V) -> float:
    return math.degrees(math.acos(max(-1.0, min(1.0, dot(a, b)))))


def main() -> int:
    layout = build_layout()
    by = {p.name: p for p in layout}
    errors: list[str] = []
    ok: list[str] = []

    def check(cond: bool, good: str, bad: str) -> None:
        (ok if cond else errors).append(good if cond else bad)

    atmo_r = PLANET_R * ATMO_SCALE
    sol_atmo = SOLARIA_R * ATMO_SCALE
    bodies: list[tuple[str, V, float]] = [(f"Planet_{i}", c, atmo_r) for i, c in enumerate(PLANET_CENTERS, 1)]
    bodies.append(("Solaria", SOLARIA_CENTER, sol_atmo))

    # 1) Khí quyển không chồng nhau (cách ≥ 6 stud để bay giữa các hành tinh)
    worst = 1e9
    for i in range(len(bodies)):
        for j in range(i + 1, len(bodies)):
            gap = dist(bodies[i][1], bodies[j][1]) - bodies[i][2] - bodies[j][2]
            worst = min(worst, gap)
            if gap < 6:
                errors.append(f"{bodies[i][0]} và {bodies[j][0]} quá gần (khe khí quyển {gap:.1f} < 6)")
    ok.append(f"khí quyển tách nhau (khe nhỏ nhất {worst:.1f} stud)")

    # 2) Không hành tinh nào chạm sàn Trạm Chợ
    for name, c, r in bodies:
        horiz = math.hypot(c[0], c[2])
        dx = max(0.0, horiz - HUB_RADIUS)
        dy = max(0.0, abs(c[1] - 0.0) - 1.0)
        gap = math.hypot(dx, dy) - r
        check(gap >= 4, f"{name} cách sàn Trạm Chợ {gap:.1f} stud", f"{name} chạm/sát sàn Trạm Chợ (khe {gap:.1f})")

    # 3) 12 node/hành tinh: phân bố đều, không vùi trong bệ đáp, không đè đá/tinh thể
    dirs = icosa_dirs()
    check(len(dirs) == 12, "12 hướng node", f"số hướng node = {len(dirs)}")
    min_ang = min(ang(dirs[i], dirs[j]) for i in range(12) for j in range(i + 1, 12))
    chord = 2 * PLANET_R * math.sin(math.radians(min_ang) / 2)
    check(chord >= 2 * BUILDING_FOOTPRINT_R + 4, f"2 công trình gần nhất cách {chord:.1f} stud", f"node quá sát nhau ({chord:.1f})")
    pad_ang_r = math.degrees((PAD_DIAMETER / 2) / PLANET_R)
    node_ang_r = math.degrees((max(NODE_SIZE * math.sqrt(2) / 2, BUILDING_FOOTPRINT_R)) / PLANET_R)
    pole = (0.0, 1.0, 0.0)
    closest_pole = min(ang(d, pole) for d in dirs)
    gap_pole = math.radians(closest_pole - pad_ang_r - node_ang_r) * PLANET_R
    check(gap_pole >= 2, f"node gần bệ đáp nhất còn hở {gap_pole:.1f} stud", f"node đè lên bệ đáp (hở {gap_pole:.1f})")
    for slot, c in enumerate(PLANET_CENTERS, 1):
        for n in range(1, 13):
            node = by.get(f"PlanetNode_{slot}_{n}")
            if node is None:
                errors.append(f"thiếu PlanetNode_{slot}_{n}")
                continue
            r = dist(node.pos, c)
            if abs(r - (PLANET_R + 0.1)) > 0.05:
                errors.append(f"PlanetNode_{slot}_{n} không nằm trên mặt cầu (r={r:.2f})")
        deco = [p for p in layout if p.group == f"Planets/Planet_{slot}" and ("rock" in p.tags or "crystal" in p.tags)]
        crystals = [p for p in deco if "crystal" in p.tags]
        if len(crystals) < 2:
            errors.append(f"Planet_{slot} chỉ có {len(crystals)} tinh thể quặng (cần ≥ 2 để tia đào có đích)")
        for p in deco:
            dd = tuple((p.pos[i] - c[i]) for i in range(3))
            ln = math.sqrt(dot(dd, dd))
            u = (dd[0] / ln, dd[1] / ln, dd[2] / ln)
            sz = max(p.size) / 2 if "rock" in p.tags else max(p.size[0], p.size[2]) / 2
            for n, d in enumerate(dirs, 1):
                arc = math.radians(ang(u, d)) * PLANET_R
                if arc < BUILDING_FOOTPRINT_R + sz + 1:
                    errors.append(f"{p.name} đè node {n} (cách {arc:.1f})")
            if ang(u, pole) * math.pi / 180 * PLANET_R < PAD_DIAMETER / 2 + sz + 1:
                errors.append(f"{p.name} đè bệ đáp")
        pad = by[f"PlanetPad_{slot}"]
        check(abs(pad.pos[0] - c[0]) < 1e-6 and abs(pad.pos[2] - c[2]) < 1e-6 and abs(pad.pos[1] - (c[1] + PLANET_R + 0.3)) < 1e-6,
              f"Planet_{slot}: bệ đáp ở cực Bắc", f"Planet_{slot}: bệ đáp lệch cực")
    ok.append("node không đè đá/tinh thể/bệ đáp")

    # 4) Tàu con thoi: lấy mẫu 1200 điểm spline, luôn ngoài khí quyển + không quét qua sàn/bảng
    min_gap = 1e9
    where = ""
    for k in range(1200):
        pt = catmull_rom(SHUTTLE_PATH, k / 1200)
        for name, c, r in bodies:
            gap = dist(pt, c) - r - SHUTTLE_HALF_LEN
            if gap < min_gap:
                min_gap, where = gap, name
        if math.hypot(pt[0], pt[2]) < HUB_RADIUS + 8 and pt[1] < 20:
            errors.append(f"tàu bay quá thấp trên Trạm Chợ tại t={k / 1200:.3f} (y={pt[1]:.1f})")
            break
    check(min_gap >= 3, f"tàu con thoi cách khí quyển ≥ {min_gap:.1f} stud (gần nhất: {where})", f"tàu con thoi xuyên khí quyển {where} (khe {min_gap:.1f})")
    for i, wp in enumerate(SHUTTLE_PATH):
        p2 = catmull_rom(SHUTTLE_PATH, i / len(SHUTTLE_PATH))
        if dist(p2, wp) > 1e-6:
            errors.append(f"spline không đi qua điểm điều khiển {i}")
    ok.append("spline đi qua đủ 12 điểm điều khiển")

    # 5) Spawn, bảng xếp hạng, cột warp
    spawn = by["HubSpawn"]
    check(abs((spawn.pos[1] - spawn.size[1] / 2) - HUB_TOP_Y) < 1e-6, "HubSpawn đặt sát mặt sàn", "HubSpawn lơ lửng/chìm")
    lb = LEADERBOARD_POS
    check(math.hypot(lb[0], lb[2]) < HUB_RADIUS, "Bảng Xếp Hạng nằm trong sàn", "Bảng Xếp Hạng ở ngoài sàn")
    # SurfaceGui đặt ở mặt Back (+Z): người chơi từ spawn (z lớn hơn) phải nhìn thấy
    check(spawn.pos[2] > lb[2], "mặt chữ bảng (Back/+Z) hướng về spawn", "bảng quay lưng về spawn")
    board = by["LeaderboardBoard"]
    check(abs(board.pos[1] - board.size[1] / 2 - 4.0) < 1e-6, "bảng đứng trên 2 cột cao 4 stud", "bảng không khớp đỉnh cột")
    for slot in range(1, 5):
        wb = by[f"WarpBeacon_{slot}"]
        if math.hypot(wb.pos[0], wb.pos[2]) > HUB_RADIUS - 1:
            errors.append(f"WarpBeacon_{slot} ra ngoài sàn")
    dock = by["ShuttleDockPad"]
    check(dock.pos[2] - dock.size[1] / 2 <= HUB_RADIUS, "ShuttleDockPad nối liền mép sàn", "ShuttleDockPad tách rời sàn (không đi bộ ra được)")

    # 6) Solaria-7: hồ nước không đè node công trình trang trí (node 3..12)
    for p in layout:
        if "lake" in p.tags:
            dd = tuple((p.pos[i] - SOLARIA_CENTER[i]) for i in range(3))
            ln = math.sqrt(dot(dd, dd))
            u = (dd[0] / ln, dd[1] / ln, dd[2] / ln)
            for n in range(3, 13):
                arc = math.radians(ang(u, dirs[n - 1])) * SOLARIA_R
                if arc < BUILDING_FOOTPRINT_R + p.size[1] / 2 + 0.5:
                    errors.append(f"{p.name} đè công trình Solaria node {n} ({arc:.1f})")
    ok.append(f"{len(face_dirs())} tâm mặt dùng cho đá/tinh thể/hồ")

    # 7) Ball luôn là hình cầu: khai báo kích thước đều để map dựng đúng như dữ liệu
    for p in layout:
        if p.shape == "Ball" and not (p.size[0] == p.size[1] == p.size[2]):
            errors.append(f"{p.name}: Ball có kích thước không đều {p.size} (Roblox sẽ thu về cầu nhỏ nhất)")

    for line in ok:
        print("  ✓", line)
    for e in errors:
        print("  ✗", e)
    print(f"[{len(layout)} khối]")
    print("=== MAP CHECKS:", "ALL PASS ===" if not errors else f"{len(errors)} LỖI ===")
    return 0 if not errors else 1


if __name__ == "__main__":
    raise SystemExit(main())
