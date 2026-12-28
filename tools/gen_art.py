"""Draws the textures and target frames with the Codex CLI image tool -> art/sheets/<job>.png. Present files are skipped.
    python tools/gen_art.py [job ...]
"""
import re, shutil, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art" / "sheets"
HOME = Path.home() / ".codex" / "generated_images"
HEAD = "Use your image generation tool to create ONE image. Do nothing else (no file copying, no code).\n\n"
KEY = """Background: flat solid pure magenta (#FF00FF) everywhere outside the subjects, also in every gap between leaves. No shadows on it,
no magenta or pink inside the subjects. Crisp edges."""
LEAF = """This is an alpha-cutout texture for 3D game trees: evenly lit, flat neutral daylight, no cast shadows, no sun glare, natural slightly warm
summer greens with gentle variation between leaves (some lighter, some yellower), detailed and realistic with a light painterly touch."""
def grid(c, r, what, items):
    return f"Image: a strict grid of {c} columns x {r} rows of equal cells, {what}. One subject per cell, filling about 90% of its cell, nothing crosses into another cell:\n" + "\n".join(f"{i+1}: {s}" for i, s in enumerate(items)) + "\n\n"
FACE = """Seen exactly from the front (orthographic, no perspective), perfectly straight vertical and horizontal edges, even soft daylight without cast shadows
on the background. Realistic weathered paint with a light painterly touch, muted natural colours. No text, no people."""
MOOD = """Style: a frame of a beautiful, calm, modern PC walking game: softly stylised realism, painterly but believable light, real-time 3D look.
Idealised memory of a small Russian/Tatar oil town in early summer. Natural restrained palette, warm low sun, light haze in the distance, no neon,
no fantasy, no lens-flare clutter, no text overlays, no people, no HUD. Landscape 16:9."""
JOBS = {
 "leaf_birch": grid(2, 2, "square image", ["a hanging spray of silver birch twigs with many small leaves, attached at the top centre, drooping down"]*2 + ["a full dense birch branch cluster with small leaves, attached at the bottom centre, spreading up and sideways"]*2) + LEAF + "\n" + KEY,
 "leaf_broad": grid(2, 2, "square image", ["a dense linden (lime tree) branch cluster with heart-shaped leaves, attached at the bottom centre", "another different dense linden branch cluster, attached at the bottom centre", "a dense Norway maple branch cluster, attached at the bottom centre", "a rowan branch cluster with feathered leaves, attached at the bottom centre"]) + LEAF + "\n" + KEY,
 "leaf_pine": grid(2, 2, "square image", ["a Scots pine twig cluster with long needles in tufts, attached at the bottom centre, spreading like a fan"]*4) + LEAF + "\n" + KEY,
 "leaf_spruce": grid(2, 2, "square image", ["one flat spruce bough with side twigs covered in short needles, stem at the bottom centre, tip at the top, slightly drooping side twigs"]*4) + LEAF + "\n" + KEY,
 "flowers": grid(4, 2, "landscape image", ["a few oxeye daisies with stems and leaves", "a few blue bellflowers with stems", "red clover, three heads with leaves", "white yarrow", "blue cornflowers", "yellow buttercups", "a tall hollyhock with muted red flowers", "a fluffy white dandelion seed head and a yellow dandelion with leaves"]) + "Each plant is whole, seen from the side, growing up from the bottom centre of its cell. Even flat daylight, realistic with a light painterly touch, no soil.\n" + KEY,
 "plants": grid(4, 2, "landscape image", ["a clump of meadow grass with seed heads", "a clump of tall soft green grass", "a fern", "a low lilac bush in bloom", "a raspberry bush", "a nettle clump", "reeds with brown cattails", "a round currant bush"]) + "Each plant is whole, seen from the side, growing up from the bottom centre of its cell. Even flat daylight, realistic with a light painterly touch, no soil.\n" + KEY,
 "bark_birch": "Image: a square seamless tileable texture of silver birch trunk bark, straight-on, vertical trunk direction, white and cream papery bark with dark horizontal lenticels and a few dark diamond-shaped scars, evenly lit, no edges of the trunk visible, no shadows. The left edge continues into the right edge and the top edge into the bottom edge.",
 "windows": grid(3, 2, "landscape image", ["a wooden village house window with white carved nalichnik surround and blue details, lace curtains and a geranium inside", "the same kind of window with green and white carved surround, tulle curtains", "a window with ochre and white carved surround with a small sunburst pediment, a cat asleep on the inner sill", "a window with plain white wide surround and small carved crown, potted flowers inside", "a window with turquoise surround in Tatar style with a triangular pediment", "a small attic window with carved white surround"]) + FACE + "\n" + KEY,
 "doors": grid(4, 1, "landscape image", ["a tall double-leaf wooden yard gate painted green with a white sun-ray ornament in Tatar village style, with a small gable board on top", "the same kind of double-leaf gate painted blue with white diamonds", "a single wooden garden wicket door painted green", "an old wooden house entrance door, brown planks, small window"]) + FACE + "\n" + KEY,
 "blocks": grid(4, 2, "landscape image", ["a white three-part window of a Soviet five-storey apartment house with tulle curtains", "a two-part apartment window with flowers on the sill", "a balcony of a five-storey house: painted railing, flower boxes, balcony door and window behind", "a glazed balcony with light wooden frames and curtains", "a two-part apartment window with half drawn curtains", "a balcony with a bicycle and laundry", "a stairwell window of glass blocks", "an apartment house entrance: metal door under a small concrete canopy, a bench beside"]) + FACE + "\n" + KEY,
 "mosaic": "Image: a square texture of a late-Soviet outdoor smalt and broken-tile mosaic, filling the whole frame, seen exactly from the front, evenly lit: flowing abstract shapes, cobalt blue ground, ochre and orange ribbons, brick-red discs, white pebbles between, visible grout. A little weathered. No figures, no text.",
 "frame_street": "Image: view from eye level along a quiet residential street at the foot of a long high wooded hill: small one-storey wooden and plastered houses with carved window surrounds and painted low fences, lilac and apple trees in the front gardens, a wooden bench at a gate, a narrow old asphalt road with grass verges, birches; behind the roofs the hill rises about 60 metres, covered with mixed birch and pine forest, golden evening light coming from the left.\n\n" + MOOD,
 "frame_rotunda": "The attached photo shows the real place (in winter dusk, damaged by graffiti; its letters are seen from behind, so they are mirrored). Image: the same white semicircular colonnade on a hilltop, restored and clean, seen from inside in early summer at golden hour: eight slim white columns carrying a curved beam, plastered side walls with arched niches, stone paving, a wooden bench in the middle facing the view; through the columns a wide view down over a green small town with ponds, low hills on the horizon. Letters on top of the beam are optional; if drawn they must be mirrored exactly like in the photo.\n\n" + MOOD,
 "frame_forest": "Image: view from eye level on a narrow trodden path along the slope in a light birch and pine forest, sunbeams through leaves, ferns and white flowers, a simple wooden bench on the outer side of the path from which, between trunks, a pond and town roofs can be seen below.\n\n" + MOOD,
}
REFS = {"frame_rotunda": ["docs/photos/3.jpg"]}
def image_of(log):
    for m in reversed(re.findall(r"session id:\s*([0-9a-f-]{36})", log)):
        p = sorted((HOME / m).glob("*.png"), key=lambda p: p.stat().st_mtime)
        if p: return p[-1]
def run(name):
    dst = OUT / f"{name}.png"
    if dst.exists(): return print("skip", name, flush=True)
    cmd = [shutil.which("codex.cmd") or "codex", "exec", "--skip-git-repo-check", "--sandbox", "read-only"]
    for r in REFS.get(name, []): cmd += ["-i", str(ROOT / r)]
    r = subprocess.run(cmd + ["-"], input=HEAD + JOBS[name], text=True, encoding="utf-8", errors="replace", capture_output=True, cwd=str(ROOT))
    p = image_of((r.stdout or "") + (r.stderr or ""))
    if not p: return print("FAIL", name, (r.stdout or "")[-400:], (r.stderr or "")[-400:], flush=True)
    shutil.copy(p, dst); print("ok", name, flush=True)
if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    with ThreadPoolExecutor(5) as ex: list(ex.map(run, sys.argv[1:] or list(JOBS)))
