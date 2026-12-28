"""Downloads CC0 textures and models from Poly Haven into tex/ and models/. Present files are skipped."""
import json, sys, urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
R = Path(__file__).resolve().parent.parent
TEX = "leafy_grass forest_ground_04 asphalt_02 park_dirt gravel_floor_02 pine_bark bark_brown_02 plaster_grey_04 painted_plaster_wall brown_planks_09 box_profile_metal_sheet corrugated_iron grey_roof_tiles_02 herringbone_pavement_02 concrete_wall_006 weathered_brown_planks white_plaster_02 brick_wall_10 rough_wood coast_sand_01".split()
MOD = "street_lamp_01 fern_02 rock_moss_set_01 tree_stump_01 dead_tree_trunk painted_wooden_bench".split()
def get(u):
    return urllib.request.urlopen(urllib.request.Request(u, headers={"User-Agent": "map-tool/1.0"}), timeout=60).read()
def save(a):
    u, p = a
    if not p.exists():
        p.parent.mkdir(parents=True, exist_ok=True); p.write_bytes(get(u))
def files(n):
    try: return n, json.loads(get("https://api.polyhaven.com/files/" + n))
    except Exception as e: print("no", n, e); return n, None
J = []
with ThreadPoolExecutor(12) as ex:
    for n, f in ex.map(files, TEX + MOD):
        if not f: continue
        if n in TEX:
            for k, s in (("Diffuse", "d"), ("nor_gl", "n"), ("Rough", "r"), ("arm", "arm")):
                if k in f and not (k == "arm" and "Rough" in f): J.append((f[k]["1k"]["jpg"]["url"], R / "tex" / f"{n}_{s}.jpg"))
        else:
            g = f["gltf"]["1k"]["gltf"]; J.append((g["url"], R / "models" / n / f"{n}.gltf"))
            J += [(v["url"], R / "models" / n / k) for k, v in g["include"].items()]
    list(ex.map(save, J))
print(len(J), "files")
