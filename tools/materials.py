"""Download unmodified public domain PBR scans. No network activity in game."""
from concurrent.futures import ThreadPoolExecutor
from hashlib import md5
import json
from pathlib import Path
from urllib.request import Request, urlopen

ROOT = Path(__file__).resolve().parents[1]
CACHE = ROOT / "build/refs/ph"
CACHE.mkdir(exist_ok=True, parents=True)
MAPS = {"d": "Diffuse", "n": "nor_gl", "h": "Displacement", "r": "Rough", "a": "AO"}


def fetch(url):
    request = Request(url, headers={"User-Agent": "Leninogorsk-Walk/1.0 material authoring"})
    with urlopen(request, timeout=48) as r:
        return r.read()


def retrieve(entry):
    name, path, item = entry
    def ok(data):
        return len(data) == item["size"] and md5(data).hexdigest() == item["md5"]

    part = ROOT / "tex" / (name + ".jpg")
    if part.exists() and ok(part.read_bytes()):
        return
    if path.exists() and ok(path.read_bytes()):
        data = path.read_bytes()
    else:
        data = fetch(item["url"])
    if not ok(data):
        raise ValueError(f"Poly Haven checksum mismatch for {name}")
    part.write_bytes(data)
    print(name, len(data), flush=True)


def downloads():
    for src, kinds in [
        ("snow_01", "dnhr"), ("snow_02", "dnhr"), ("snow_03", "dnhr"),
        ("bark_brown_02", "ha"), ("pine_bark", "ha"),
        ("bark_willow_02", "dnhra"), ("trident_maple_bark", "dnhra"),
        ("tree_bark_03", "dnhra"), ("knotted_pine_bark", "dnhra"),
        ("coast_sand_01", "h"), ("park_dirt", "h"), ("leafy_grass", "h"),
        ("herringbone_pavement_02", "h"), ("concrete_wall_006", "h"),
        ("forest_ground_04", "h"), ("asphalt_02", "h"), ("gravel_floor_02", "h"),
        ("brown_planks_09", "h"), ("white_plaster_02", "h"), ("corrugated_iron", "h"),
        ("box_profile_metal_sheet", "h"), ("grey_roof_tiles_02", "h"), ("brick_wall_10", "h"),
        ("plaster_grey_04", "h"), ("rough_wood", "h"), ("painted_plaster_wall", "h"),
    ]:
        manifest = CACHE / (src + "_files.json")
        if not manifest.exists():
            manifest.write_bytes(fetch("https://api.polyhaven.com/files/" + src))
        files = json.loads(manifest.read_bytes())
        for k in kinds:
            layer = MAPS[k]
            res = "2k" if k == "n" else "1k"
            dest = src + "_" + k
            yield dest, CACHE / f"{src}_{layer}.jpg", files[layer][res]["jpg"]


if __name__ == "__main__":
    with ThreadPoolExecutor(4) as pool:
        list(pool.map(retrieve, downloads()))
