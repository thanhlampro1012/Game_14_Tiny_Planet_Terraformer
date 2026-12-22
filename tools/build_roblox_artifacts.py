#!/usr/bin/env python3
"""Biên dịch đồng bộ 3 lớp chuẩn Rojo 7.4.4 cho Game 14: Tiny Planet Terraformer."""
from __future__ import annotations

import json
import math
from pathlib import Path
from xml.sax.saxutils import escape

PROJECT_ROOT = Path(__file__).resolve().parent.parent
SRC_DIR = PROJECT_ROOT / "src"
PROJECT_NAME = "Game_14_Tiny_Planet_Terraformer"
RBXLX_OUT = PROJECT_ROOT / f"{PROJECT_NAME}_MVP.rbxlx"
RBXMX_OUT = PROJECT_ROOT / f"{PROJECT_NAME}_Package.rbxmx"
SOURCEMAP_OUT = PROJECT_ROOT / "sourcemap.json"


class RefGen:
    def __init__(self) -> None:
        self._n = 0

    def next(self) -> str:
        self._n += 1
        return f"RBX14{self._n:05d}"


def cdata(raw: str) -> str:
    return f"<![CDATA[{raw.replace(']]>', ']]]]><![CDATA[>')}]]>"


def rgb_f(r: int, g: int, b: int) -> tuple[float, float, float]:
    return (round(r / 255.0, 6), round(g / 255.0, 6), round(b / 255.0, 6))


MAT = {"SmoothPlastic": 272, "Neon": 288, "Slate": 800, "Metal": 1088, "Grass": 1280, "ForceField": 1584}


def part_xml(ref: RefGen, cls: str, name: str, size: tuple[float, float, float], pos: tuple[float, float, float], rgb: tuple[int, int, int], mat: str = "SmoothPlastic", collide: bool = True, transp: float = 0.0, shape: int | None = None) -> str:
    cr, cg, cb = rgb_f(*rgb)
    st = f'\n        <token name="shape">{shape}</token>' if shape is not None else ""
    spawn_tags = '\n        <bool name="Neutral">true</bool><bool name="Enabled">true</bool>' if cls == "SpawnLocation" else ""
    return f"""    <Item class="{cls}" referent="{ref.next()}">
      <Properties>
        <string name="Name">{escape(name)}</string>
        <bool name="Anchored">true</bool><bool name="CanCollide">{'true' if collide else 'false'}</bool>
        <float name="Transparency">{transp:.3f}</float><token name="Material">{MAT.get(mat, 272)}</token>{st}{spawn_tags}
        <token name="TopSurface">0</token><token name="BottomSurface">0</token>
        <Color3 name="Color"><R>{cr}</R><G>{cg}</G><B>{cb}</B></Color3>
        <Vector3 name="size"><X>{size[0]:.3f}</X><Y>{size[1]:.3f}</Y><Z>{size[2]:.3f}</Z></Vector3>
        <CoordinateFrame name="CFrame"><X>{pos[0]:.3f}</X><Y>{pos[1]:.3f}</Y><Z>{pos[2]:.3f}</Z><R00>1</R00><R01>0</R01><R02>0</R02><R10>0</R10><R11>1</R11><R12>0</R12><R20>0</R20><R21>0</R21><R22>1</R22></CoordinateFrame>
      </Properties>
    </Item>
"""


def script_xml(ref: RefGen, cls: str, name: str, src: str, children: str = "") -> str:
    return f"""    <Item class="{cls}" referent="{ref.next()}"><Properties><string name="Name">{escape(name)}</string><ProtectedString name="Source">{cdata(src)}</ProtectedString></Properties>\n{children}    </Item>\n"""


def build_map(ref: RefGen) -> str:
    parts = [
        part_xml(ref, "Part", "CentralHubDeck", (38, 2, 38), (0, 0, 0), (30, 41, 59), "Metal"),
        part_xml(ref, "Part", "HubRing", (42, 0.5, 42), (0, 1.2, 0), (56, 189, 248), "Neon", False, 0.35),
        part_xml(ref, "Part", "TradeTerminal", (6, 5, 3), (0, 3.5, -12), (250, 204, 21), "Neon", False),
        part_xml(ref, "Part", "SolariaCore", (30, 30, 30), (0, 14, -76), (34, 197, 94), "Grass", True, 0.0, 0),
        part_xml(ref, "Part", "SolariaAtmo", (36, 36, 36), (0, 14, -76), (56, 189, 248), "ForceField", False, 0.62, 0),
        part_xml(ref, "Part", "SolariaDock", (12, 1.2, 12), (0, 29.6, -76), (250, 204, 21), "Neon", False, 0.2),
        part_xml(ref, "SpawnLocation", "HubSpawn", (8, 1, 8), (0, 1.5, 10), (56, 189, 248), "SmoothPlastic"),
    ]
    dirs = [(0, 1, 0), (0, -1, 0), (1, 0.35, 0), (-1, 0.35, 0), (0, 0.35, 1), (0, 0.35, -1), (0.7, 0.65, 0.7), (-0.7, 0.65, 0.7), (0.7, 0.65, -0.7), (-0.7, 0.65, -0.7), (0.7, -0.4, 0.7), (-0.7, -0.4, -0.7)]
    r = 16.0
    for slot, (cx, cy, cz) in enumerate(((-68, 12, 0), (68, 12, 0), (0, 12, 74), (54, 18, -56)), 1):
        parts.append(part_xml(ref, "Part", f"PlanetCore_{slot}", (32, 32, 32), (cx, cy, cz), (148, 128, 118), "Slate", True, 0.0, 0))
        parts.append(part_xml(ref, "Part", f"PlanetAtmo_{slot}", (38, 38, 38), (cx, cy, cz), (165, 180, 252), "ForceField", False, 0.85, 0))
        parts.append(part_xml(ref, "Part", f"PlanetPad_{slot}", (10, 1.2, 10), (cx, cy + r + 0.6, cz), (226, 232, 240), "SmoothPlastic"))
        for n_idx, (dx, dy, dz) in enumerate(dirs, 1):
            ln = math.sqrt(dx * dx + dy * dy + dz * dz)
            parts.append(part_xml(ref, "Part", f"PlanetNode_{slot}_{n_idx}", (3.2, 1.6, 3.2), (cx + dx / ln * (r + 1.0), cy + dy / ln * (r + 1.0), cz + dz / ln * (r + 1.0)), (100, 116, 139), "SmoothPlastic", False, 0.25))
    return f"""    <Item class="Folder" referent="{ref.next()}"><Properties><string name="Name">TinyPlanetMap</string></Properties>\n{''.join(parts)}    </Item>\n"""


def code_sections(ref: RefGen) -> tuple[str, str, str]:
    sh_items = "".join(script_xml(ref, "ModuleScript", p.stem, p.read_text(encoding="utf-8")) for p in sorted((SRC_DIR / "shared").glob("*.luau")))
    sh = f"""    <Item class="Folder" referent="{ref.next()}"><Properties><string name="Name">Shared</string></Properties>\n{sh_items}    </Item>\n"""
    sv_init = (SRC_DIR / "server" / "init.server.luau").read_text(encoding="utf-8")
    sv_ch = "".join(script_xml(ref, "ModuleScript", p.stem, p.read_text(encoding="utf-8")) for p in sorted((SRC_DIR / "server").glob("*.luau")) if p.name != "init.server.luau")
    sv = script_xml(ref, "Script", "Server", sv_init, sv_ch)
    cl_init = (SRC_DIR / "client" / "init.client.luau").read_text(encoding="utf-8")
    cl_ch = "".join(script_xml(ref, "ModuleScript", p.stem, p.read_text(encoding="utf-8")) for p in sorted((SRC_DIR / "client").glob("*.luau")) if p.name != "init.client.luau")
    cl = script_xml(ref, "LocalScript", "Client", cl_init, cl_ch)
    return sh, sv, cl


def main() -> None:
    r1 = RefGen()
    map_xml = build_map(r1)
    sh1, sv1, cl1 = code_sections(r1)
    RBXLX_OUT.write_text(f"""<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">
  <External>null</External><External>nil</External>
  <Item class="Workspace" referent="{r1.next()}"><Properties><string name="Name">Workspace</string><float name="Gravity">196.2</float></Properties>\n{map_xml}  </Item>
  <Item class="Lighting" referent="{r1.next()}"><Properties><string name="Name">Lighting</string><float name="Brightness">2.0</float><float name="ClockTime">0.2</float></Properties></Item>
  <Item class="ReplicatedStorage" referent="{r1.next()}"><Properties><string name="Name">ReplicatedStorage</string></Properties>\n{sh1}  </Item>
  <Item class="ServerScriptService" referent="{r1.next()}"><Properties><string name="Name">ServerScriptService</string></Properties>\n{sv1}  </Item>
  <Item class="StarterPlayer" referent="{r1.next()}"><Properties><string name="Name">StarterPlayer</string></Properties><Item class="StarterPlayerScripts" referent="{r1.next()}"><Properties><string name="Name">StarterPlayerScripts</string></Properties>\n{cl1}    </Item></Item>
</roblox>\n""", encoding="utf-8")

    r2 = RefGen()
    sh2, sv2, cl2 = code_sections(r2)
    RBXMX_OUT.write_text(f"""<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">
  <External>null</External><External>nil</External>
  <Item class="Folder" referent="{r2.next()}"><Properties><string name="Name">{PROJECT_NAME}_Package</string></Properties>\n{sh2}{sv2}{cl2}  </Item>
</roblox>\n""", encoding="utf-8")

    SOURCEMAP_OUT.write_text(json.dumps({
        "name": PROJECT_NAME,
        "className": "DataModel",
        "children": [
            {"name": "ReplicatedStorage", "className": "ReplicatedStorage", "children": [{"name": "Shared", "className": "Folder", "filePaths": ["src/shared"], "children": [{"name": p.stem, "className": "ModuleScript", "filePaths": [f"src/shared/{p.name}"]} for p in sorted((SRC_DIR / "shared").glob("*.luau"))]}]},
            {"name": "ServerScriptService", "className": "ServerScriptService", "children": [{"name": "Server", "className": "Script", "filePaths": ["src/server", "src/server/init.server.luau"], "children": [{"name": p.stem, "className": "ModuleScript", "filePaths": [f"src/server/{p.name}"]} for p in sorted((SRC_DIR / "server").glob("*.luau")) if p.name != "init.server.luau"]}]},
            {"name": "StarterPlayer", "className": "StarterPlayer", "children": [{"name": "StarterPlayerScripts", "className": "StarterPlayerScripts", "children": [{"name": "Client", "className": "LocalScript", "filePaths": ["src/client", "src/client/init.client.luau"], "children": [{"name": p.stem, "className": "ModuleScript", "filePaths": [f"src/client/{p.name}"]} for p in sorted((SRC_DIR / "client").glob("*.luau")) if p.name != "init.client.luau"]}]}]},
        ],
    }, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"[OK] Built {RBXLX_OUT.name} ({RBXLX_OUT.stat().st_size / 1024:.1f} KB)")


if __name__ == "__main__":
    main()
