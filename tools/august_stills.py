"""Pack photographs taken by this game's camera. No extra image dependencies.
Run from the root with --commands to print the two Godot argument strings.
Once captured under build/novellas/, run without arguments to update the archive.
"""
import struct
import sys
from pathlib import Path

OUT = Path("build/novellas")
SHOTS = {
    # hour, x, z, bearing, pitch, vertical field of view, height
    "home": (19.42, 697, 71, 284, -3, 44, 5.1),
    "plate": (19.8, 399, -252, 356, 24, 46, 2),
    "echo": (19.64, -475, -79, 38, 25, 48, 2),
    "beacon": (20.14, 1313, -606, 311, 15, 51, 4),
    "ticket": (19.18, 82, 3879, -138, 7, 48, 2),
    "show": (19.41, 491, -102, 296, -3, 51, 4.7),
    "water": (18.2, 325, -151, 54, 6, 53, 4),
    "brook": (18.5, -614, -238, 264, 0, 65, 2),
    "lights": (20.89, 1299.58, -624.91, -28.64, 25, 49, 1.66),
    "rail": (19.56, 92.5, 3947.2, -79, -9, 52, 1.66),
}

def shot(name):
    at, *view = SHOTS[name]
    return ",".join(map(str, ["novellas/reel_" + name, at, "survey", *view]))


def pack():
    data = bytearray(b"SUM1")
    for name in SHOTS:
        jpg = (OUT / ("reel_" + name + ".jpg")).read_bytes()
        if not jpg.startswith(b"\xff\xd8") or not jpg.endswith(b"\xff\xd9"):
            raise ValueError(f"Bad photo for {name}")
        data.extend(struct.pack("<12sI", name.encode("ascii"), len(jpg)))
        data.extend(jpg)
    target = Path("data/august_stills.bin")
    target.write_bytes(data)
    print(f"{target}: {len(SHOTS)} photos, {len(data):,} bytes")


if __name__ == "__main__":
    if "--commands" in sys.argv:
        for size, names in [("2560x1440", ["home"]), ("1536x864", list(SHOTS)[1:])]:
            print(f"--resolution {size} -- 'shots={';'.join(map(shot,names))}'")
    else:
        pack()
