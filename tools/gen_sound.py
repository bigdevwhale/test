"""Records the sounds of the walk with the Codex plugin «audiogen» into art/sound/<name>.wav. Present files are skipped."""
import shutil, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
OUT = Path(__file__).resolve().parent.parent / "art" / "sound"
L = ". A steady background recording without a beginning or an end, no single loud events, good for looping"
S = ". Six separate single footsteps, each a little different, with about 0.6 s of silence between them, close, soft, dry, no other sounds"
JOBS = {
 "amb_forest": (30, "a light birch and pine forest on a calm summer day: soft leaves in a light wind, a few songbirds near and far, chaffinch, great tit, a far cuckoo" + L),
 "amb_street": (30, "a quiet small-town street of private houses in summer: sparrows, faint leaves, very far dog, a far rooster once, no cars, no voices" + L),
 "amb_night": (30, "a warm summer night at the edge of a forest: crickets, a very far dog, once or twice a nightingale, gentle" + L),
 "amb_hill": (30, "open hilltop above a small town: soft warm wind in the grass, skylark far above, the town very faint below" + L),
 "amb_pond": (30, "the bank of a small pond in a park in summer: small ripples on the shore, distant frogs, reeds in the wind, a duck far away" + L),
 "spring": (15, "a small natural spring runs from a metal pipe into a stone basin, clear cold water, close, gentle" + L),
 "leaves": (15, "wind moves through the crowns of birches, a slow long gust that rises and falls" + L),
 "step_asphalt": (7, "sneakers on old asphalt" + S),
 "step_dirt": (7, "sneakers on a trodden earth path with a few pine needles" + S),
 "step_grass": (7, "sneakers in soft summer grass" + S),
 "step_stone": (7, "sneakers on stone paving and concrete stairs" + S),
 "sit": (3, "a person sits down on an old wooden bench: a soft creak of planks and a light rustle of clothes, calm"),
 "stand": (3, "a person stands up from an old wooden bench: one light creak of planks, rustle of clothes"),
 "shutter": (2, "a single soft click of an old film camera shutter"),
 "music_walk": (60, "calm instrumental music, sparse felt piano and soft nylon guitar, warm, nostalgic, slow, a summer evening in a small home town, a hint of a Volga folk pentatonic melody, no drums, no voice, fades in softly and ends softly"),
 "music_bench": (60, "calm instrumental music, a lone quiet accordion-like reed and felt piano with long pauses, soft strings underneath, tender and wide, looking over a small town from a hill at sunset, pentatonic Tatar folk colour, no drums, no voice, fades in softly and ends softly"),
 "music_night": (60, "very quiet instrumental ambient music for a summer night: soft pads, single felt piano notes far apart, warm and safe, no drums, no voice, fades in softly and ends softly"),
}
HEAD = """Use the audiogen generate-audio skill (its generate_audio tool) to make the sound files listed below, one generate_audio call for each, exactly the given length. They are for a calm, beautiful PC walking game: natural, realistic, soft, no speech, no music unless said, no hiss.
Submit all the calls first, then collect them. Save each result in the current folder as <name>.wav. Do not play them back, do not print their data, do not make other takes, do not write any other files except the .dat ones, which you may skip. If one fails, skip it and say so.
"""
def run(names):
    body = "\n".join(f"- {n}.wav, {JOBS[n][0]} seconds: {JOBS[n][1]}." for n in names)
    r = subprocess.run([shutil.which("codex.cmd") or "codex", "exec", "--skip-git-repo-check", "--sandbox", "workspace-write", "-"], input=HEAD + body, text=True, encoding="utf-8", errors="replace", capture_output=True, cwd=str(OUT))
    miss = [n for n in names if not (OUT / f"{n}.wav").exists()]
    print("ok" if not miss else f"MISSING {miss} {(r.stdout or '')[-300:]}", names, flush=True)
if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    todo = [n for n in JOBS if (not sys.argv[1:] or n in sys.argv[1:]) and not (OUT / f"{n}.wav").exists()]
    with ThreadPoolExecutor(6) as ex: list(ex.map(run, [todo[i:i + 3] for i in range(0, len(todo), 3)]))
