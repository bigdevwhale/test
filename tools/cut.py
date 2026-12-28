"""art/sheets -> tex/: magenta removed (alpha, despill, colours grown under the edge), cells apart where needed."""
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage as nd
R = Path(__file__).resolve().parent.parent
S, T = R / "art/sheets", R / "tex"
def key(im):
    a = np.asarray(im.convert("RGB")).astype(np.float32) / 255
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    m = np.minimum(r, b) - g                      # how much magenta
    al = np.clip(1 - (m - .12) / .45, 0, 1)
    sp = np.clip(m, 0, None); o = a.copy(); o[..., 0] -= sp * .9; o[..., 2] -= sp * .9
    al = np.clip((al - .15) / .8, 0, 1)
    solid = al > .9
    i = nd.distance_transform_edt(~solid, return_distances=False, return_indices=True)
    grown = o[i[0], i[1]]; o = np.where(solid[..., None], o, grown)
    return np.dstack([o, al]).clip(0, 1)
def save(a, name, size):
    Image.fromarray((a * 255).astype(np.uint8), "RGBA").resize(size, Image.LANCZOS).save(T / f"{name}.png")
def cells(a, c, r):
    """Subjects of a grid: each connected blob goes to the cell of its centre."""
    h, w = a.shape[:2]; lab, n = nd.label(nd.binary_dilation(a[..., 3] > .4, iterations=6)); out = []
    com = nd.center_of_mass(np.ones_like(lab), lab, range(1, n + 1)); area = nd.sum(np.ones_like(lab), lab, range(1, n + 1))
    who = [(int(y * r / h) * c + int(x * c / w)) if ar > 400 else -1 for (y, x), ar in zip(com, area)]
    for k in range(c * r):
        m = np.isin(lab, [i + 1 for i, v in enumerate(who) if v == k])
        if not m.any(): out.append(None); continue
        ys, xs = np.where(m & (a[..., 3] > .3)); q = a.copy(); q[..., 3] *= m
        out.append(q[ys.min():ys.max() + 1, xs.min():xs.max() + 1])
    return out
def green(a):
    """Pinkish needle and leaf tips left by the key become green."""
    r, g, b = a[..., 0].copy(), a[..., 1].copy(), a[..., 2].copy(); m = (b > g * .72) & (r > g * .9)
    a[..., 0] = np.where(m, g * .98, r); a[..., 1] = np.where(m, np.maximum(g, r * .92), g); a[..., 2] = np.where(m, g * .5, b); return a
def tan(a):
    """Seed heads that took the pink of the key become straw-coloured (the first cell of `plants` only)."""
    h, w = a.shape[:2]; q = a[:h // 2, :w // 4]; r, g, b = q[..., 0], q[..., 1], q[..., 2]; m = r > g * 1.02; q[..., 1] = np.where(m, np.maximum(g, r * .86), g); q[..., 2] = np.where(m, np.minimum(b, r * .52), b); return a
def atlas(name, c, r, cw, ch):
    """Every subject stands on the bottom centre (or hangs from the top centre: birch 1, 2) of its cell."""
    a = np.zeros((ch * r, cw * c, 4), np.float32)
    for k, q in enumerate(cells((green if name.startswith("leaf") else tan if name == "plants" else lambda a: a)(key(Image.open(S / f"{name}.png"))), c, r)):
        if q is None: print("empty", name, k); continue
        im = Image.fromarray((q * 255).astype(np.uint8), "RGBA"); s = min((cw - 8) / im.width, (ch - 8) / im.height)
        im = im.resize((max(1, int(im.width * s)), max(1, int(im.height * s))), Image.LANCZOS)
        x = (k % c) * cw + (cw - im.width) // 2; top = name == "leaf_birch" and k < 2
        y = (k // c) * ch + (4 if top else ch - 4 - im.height); a[y:y + im.height, x:x + im.width] = np.asarray(im) / 255.
    al = a[..., 3]; i = nd.distance_transform_edt(al < .5, return_distances=False, return_indices=True); a[..., :3] = a[..., :3][i[0], i[1]]
    save(a, name, (cw * c, ch * r))
def singles(name, c, r):
    for k, q in enumerate(cells(key(Image.open(S / f"{name}.png")), c, r)):
        if q is None: print("empty", name, k); continue
        s = min(1, 640 / max(q.shape[:2])); save(q, f"{name}_{k}", (int(q.shape[1] * s), int(q.shape[0] * s))); print(name, k, q.shape[1], q.shape[0])
def facade():
    """Windows, doors and flat windows, each stretched over a 512 cell of one 5 x 4 sheet: 0-5 windows, 6-9 doors, 10-17 flats."""
    fs = [T / f"windows_{i}.png" for i in range(6)] + [T / f"doors_{i}.png" for i in range(4)] + [T / f"blocks_{i}.png" for i in range(8)]; o = Image.new("RGBA", (2560, 2048))
    for i, f in enumerate(fs): o.paste(Image.open(f).resize((504, 504), Image.LANCZOS), (i % 5 * 512 + 4, i // 5 * 512 + 4))
    o.save(T / "facade.png"); [f.unlink() for f in fs]
JOBS = {n: (atlas, n, 2, 2, 512, 512) for n in ("leaf_birch", "leaf_broad", "leaf_pine", "leaf_spruce")} | {
  "flowers": (atlas, "flowers", 4, 2, 384, 384), "plants": (atlas, "plants", 4, 2, 384, 384),
  "windows": (singles, "windows", 3, 2), "doors": (singles, "doors", 4, 1), "blocks": (singles, "blocks", 4, 2)}
def go(n):
    if n in ("bark_birch", "mosaic"): Image.open(S / f"{n}.png").convert("RGB").resize((1024, 1024), Image.LANCZOS).save(T / f"{n}.jpg", quality=92)
    else: JOBS[n][0](*JOBS[n][1:])
if __name__ == "__main__":
    w = [n for n in (sys.argv[1:] or [*JOBS, "bark_birch", "mosaic"]) if (S / f"{n}.png").exists()]
    with ProcessPoolExecutor(5) as ex: list(ex.map(go, w))
    if {"windows", "doors", "blocks"} <= set(w): facade()
