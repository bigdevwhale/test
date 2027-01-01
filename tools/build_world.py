"""data/src -> the walkable world, 1:1 scale: height.bin, far.bin, splat1.bin, splat2.bin, world.json, trees.bin, tex/map.png.
Local metres: x to the east, z to the south, (0, 0) is the middle of Osipenko street (54.6066, 52.4459)."""
import json, math, time
from collections import Counter
from geodesy import sampler, rect
import osipenko, yashlek
import photo_jubilee
import upper_campus, street_survey, shkolnaya, victory_avenue, kamyshlinskaya
import photo_vahitova
import photo_murzina, court_grade as residential_grade
import photo_tukaya
import photo_kutuzova
import photo_chaikovskogo
import photo_sovetskaya
import even_streets
import photo_gorky_street
import park_family, park_west, park_ridge, estrada, hill_pad
import photo_shore,pond_stair,embankment_north,lower_lake,south_shore,ikhlas_yard
import photo_avenues, photo_kuibysheva, cool_spring
import kuibysheva_street
import centre, gorky, forest_pond, avenues, kamyshla, frontages, streetscape, mekhebbet, lyzhnaya, road_grade, western, rotunda_walk, small_squares, geopark, kuibysheva
from pathlib import Path
import numpy as np
import sovetskaya_homes
import profsoyuz_homes
import sportivnaya_homes
import lesoparkovaya
import agadullina
import dobrolyubova
import promyshlennaya
import bondarenko, bulgakova
import lyzhnaya_homes, oil_alley, suvorova
import druzhby_homes, korchagina, vremya_square
import northeast_lanes
import stadionnaya
import market_lanes
import stadionny
import west_lanes
from PIL import Image, ImageDraw
from scipy import ndimage as nd
from scipy.spatial import cKDTree

T0 = time.time()
R = Path(__file__).resolve().parent.parent
D = R / "data"
S = D / "src"
LAT, LON = 54.6066, 52.4459
KX = 111320 * math.cos(math.radians(LAT))
KZ = 111200
X0, Z0, W, H = -1100, -1250, 2600, 2200
STEP = 2
rng = np.random.default_rng(7)
def place_turn(x, z):
    # Rotation from the place itself. One new tree leaves the rest alone.
    a = np.round(np.asarray(x) * 20).astype(np.int64).astype(np.uint64)
    b = np.round(np.asarray(z) * 20).astype(np.int64).astype(np.uint64)
    h = a * np.uint64(0x9E3779B97F4A7C15) ^ b * np.uint64(0xC2B2AE3D27D4EB4F)
    h = (h ^ (h >> np.uint64(31))) * np.uint64(0xBF58476D1CE4E5B9)
    h ^= h >> np.uint64(29)
    return (h >> np.uint64(11)).astype(np.float64) / 2.**53 * 6.283

def loc(q):
    return ((q["lon"] - LON) * KX, -(q["lat"] - LAT) * KZ)

# ---------------------------------------------------------------- elevation
NX, NZ = W // STEP + 1, H // STEP + 1
gx, gz = np.meshgrid(X0 + np.arange(NX) * STEP, Z0 + np.arange(NZ) * STEP)
fine = sampler(14)
hgt = nd.gaussian_filter(fine(gx, gz), 4)
BASE = float(fine(np.array([0.]), np.array([0.]))[0])
hgt -= BASE
centre.survey(gx, gz, hgt)

def ht(x, z):
    a, b = np.atleast_1d(np.asarray(x, float)), np.atleast_1d(np.asarray(z, float))
    o = nd.map_coordinates(hgt, [(b - Z0) / STEP, (a - X0) / STEP], order=1, mode="nearest")
    return o if np.ndim(x) else o[0]

# ---------------------------------------------------------------- map
E = json.load(open(S / "osm.json", encoding="utf8"))["elements"]
roads, build, water, woods, parks, closed_plazas = [], [], [], [], [], []
WID = dict(
    secondary=9.5, tertiary=8.5, residential=5.8, service=4.8,
    living_street=5.4, unclassified=7.0, pedestrian=6.5,
    footway=2.6, path=1.9, track=3.4, steps=3.0
)

for e in E:
    t = e.get("tags") or {}
    if e["type"] != "way" or len(e.get("geometry") or []) < 2:
        continue
    p = [loc(q) for q in e["geometry"]]
    if "highway" in t and t["highway"] in WID:
        k = t["highway"]
        # Closed pedestrian/footway loops in OSM are paved plazas (e.g. Oil Monument circle, ZAGS, Swan Lake)
        if k in ("pedestrian", "footway") and math.hypot(p[0][0] - p[-1][0], p[0][1] - p[-1][1]) < 0.5 and len(p) >= 4:
            closed_plazas.append(p)
            continue
        if k == "service" and t.get("service") == "living_street":
            w = 5.4
        else:
            w = road_grade.road_width(t,WID[k])
        s = (
            "asphalt" if k in ("secondary", "tertiary", "residential", "service", "living_street", "unclassified")
            else "stone" if k in ("pedestrian", "steps")
            else "dirt" if k in ("path", "track")
            else "stone"
        )
        if e["id"] in (581634522, 531950006):
            s = "dirt"
        elif e['id'] in (94550895,94550844):
            s, w = 'stone', 3.75
        nm = t.get("name", "")
        # Skip redundant centerline footway 79402103 on upper Alleya Neftyanikov where twin parterre walkways & flowerbeds run
        if e["id"] in (79402103,531950009,531950006,581634523,581634524,848268538,848268539):
            continue
        if nm.startswith("аллея") or "Аллея" in nm:
            w = max(w, 7.5)
            s = "stone"
        roads.append(dict(id=e["id"], kind=k, surf=s, w=w, name=nm, pts=p))
    elif "building" in t and p[0] == p[-1]:
        build.append((e["id"], t, p[:-1]))
    elif t.get("natural") == "water":
        # Bring the older OSM shoreline into line with the rebuilt beach, boat
        # landing and the recessed corner of the promenade by the lighthouse.
        if e["id"] == 28944201:
            p = kamyshla.LOWER
        if e["id"] == 28944202:
            p = kamyshla.UPPER
        if e["id"]==354172825:p=western.POND
        if e["id"]==28966395:p=western.WEST
        if e["id"]==314677477:p=geopark.WATER
        water.append(p)
    elif t.get("natural") == "wood" or t.get("landuse") == "forest":
        woods.append(p)
    elif t.get("leisure") == "park":
        (woods if e["id"] == 31110118 else parks).append(p)

# Checked against Google Maps satellite imagery:
woods += [
    [(150, 0), (278, -127), (298, -106), (172, 22)],
    [(150, -92), (205, -96), (262, -112), (268, -150), (160, -140), (120, -100)],
]
water.append(forest_pond.POND)
MEADOW = [(452, -262, 72, 24), (498, -352, 22, 20), (628, -330, 26, 48), (566, -292, 30, 16)]

# Street-specific footprints and revisions are in osipenko.py.

def curve(pts, step=6):
    """Catmull-Rom through the points."""
    p = [np.array(q, float) for q in pts]
    p = [2 * p[0] - p[1]] + p + [2 * p[-1] - p[-2]]
    o = []
    for a, b, c, d in zip(p, p[1:], p[2:], p[3:]):
        n = max(1, int(np.hypot(*(c - b)) / step))
        for i in range(n):
            u = i / n
            o.append(tuple(.5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u * u + (3 * b - a - 3 * c + d) * u ** 3)))
    return o + [tuple(p[-2])]

# Paths, promenades, sidewalks, and courtyard connections verified against Google Maps
MORE = [
    ("gate", 2.4, "dirt", [(-216, -47), (-219, -62), (-213, -80), (-206, -98), (-202, -122)]),
    ("upper", 2.0, "dirt", [(-47, -136), (-62, -165), (-58, -203), (-30, -240), (2, -282), (18, -330), (62, -372), (112, -402), (150, -450), (165, -505), (169, -562)]),
    ("ridge", 2.0, "dirt", [(112, -402), (170, -398), (222, -372), (262, -345), (300, -335), (345, -322), (400, -300)]),
    # Scenic ridge trail connecting White Rotunda eastwards to Black Rotunda road
    ("east_ridge", 2.4, "dirt", [(436, -296), (510, -326), (625, -335), (760, -370), (920, -425), (1080, -455), (1155, -465), (1235, -545), (1294, -628)]),
    *lyzhnaya.PATHS,
    *park_west.PATHS,
    *western.WALKWAYS,
    *geopark.PATHS,
    *[("walk_ku"+str(n),width,"stone",path) for n,(path,width) in enumerate(kuibysheva.walks())],
    ("spring", 1.8, "dirt", [(-627, -222), (-620, -226), (-612, -226)]),
    ("forest_fork",2.77,"stone",rotunda_walk.FROM_TREES),
    ("rot_approach", 3.77, "stone", rotunda_walk.PROMENADE),
    # Alleya Neftyanikov twin ceremonial stone walkways symmetric around the central flowerbed parterre (SW -> Oil Monument)
    ("neft_L", 4.4, "stone", [(219.8, 372.4), (371.6, 209.8)]),
    ("neft_R", 4.4, "stone", [(230.8, 382.7), (382.6, 220.0)]),
    ("neft_low_L", 4.0, "stone", [(-185, 798), (-68, 675), (84, 514), (219.8, 372.4)]),
    ("neft_low_R", 4.0, "stone", [(-174, 808), (-57, 685), (95, 524), (230.8, 382.7)]),
    *kamyshla.PATHS,
    *upper_campus.PATHS,
    *mekhebbet.PATHS,
]
for n, w, s, p in MORE + gorky.LANES:
    pts = p if len(p) > 14 else curve(p)
    roads.append(dict(id=n, kind="footway" if s == "stone" else "lane" if s == "asphalt" else "path", surf=s, w=w, name=n, pts=pts))

roads.append(dict(id="upper_school_stairs", kind="steps", surf="stone", w=3.0,
                  name="", pts=[(499.1,-115.52),(505.7,-142.)]))
# Add parallel sidewalks along major city streets so buildings don't sit in raw grass
SIDEWALK_STREETS = ("проспект Ленина", "улица Шашина", "улица Куйбышева", "Ленинградская улица", "улица Горького", "улица Булгакова", "Набережная улица", "улица Тукая", "улица 50 лет Победы", "улица Гагарина", "улица Гафиатуллина", "улица Чайковского", "улица Крупской", "Краснокамская улица", "проспект 50 лет Победы")
extra_walks = []
kuibysheva_street.realign(roads)
for r in roads:
    if kuibysheva_street.no_kerb_walk(r):
        continue
    if r["surf"] == "asphalt" and any(st in r["name"] for st in SIDEWALK_STREETS) and len(r["pts"]) >= 2:
        pts = np.array(r["pts"], float)
        off = r["w"] / 2 + 2.4
        for sgn in (-1.0, 1.0):
            out_pts = []
            for k in range(len(pts)):
                a = pts[max(k - 1, 0)]
                b = pts[min(k + 1, len(pts) - 1)]
                d = b - a
                ln = math.hypot(d[0], d[1])
                if ln < 0.1:
                    continue
                nrm = np.array([-d[1] / ln, d[0] / ln])
                out_pts.append((float(pts[k, 0] + nrm[0] * off * sgn), float(pts[k, 1] + nrm[1] * off * sgn)))
            if len(out_pts) >= 2:
                extra_walks.append(dict(id=f"sw_{r['id']}_{int(sgn)}", kind="footway", surf="stone", w=2.35, name="", pts=out_pts))
extra_walks.extend(kuibysheva_street.footways())
roads.extend(extra_walks)

def dense(p, step=2.):
    o = []
    for (a, b), (c, d) in zip(p, p[1:]):
        n = max(1, int(math.hypot(c - a, d - b) / step))
        o += [(a + (c - a) * i / n, b + (d - b) * i / n) for i in range(n)]
    return np.array(o + [p[-1]])

def inside(q, m=0):
    return X0 + m < q[0] < X0 + W - m and Z0 + m < q[1] < Z0 + H - m

osipenko.realign(roads)
forest_pond.realign(roads)
rotunda_walk.routes(roads)
park_family.lanes(roads)
estrada.lanes(roads)
park_west.lanes(roads)
park_ridge.routes(roads)
family_masks, family_curbs=park_family.outline(roads,D)
park_curbs=forest_pond.path_surface(photo_shore.routes([dict(r) for r in roads]),D)
# Smooth terrain along roads
order = sorted(roads, key=lambda r: r["w"])
P, V, WW = [], [], []
for r in order:
    d = dense(r["pts"])
    h = ht(d[:, 0], d[:, 1])
    if r["kind"] == "steps":
        h = np.linspace(h[0], h[-1], len(h))
    elif len(h) > 8:
        h = nd.gaussian_filter1d(h, 5, mode="nearest")
    r["d"] = d
    P.append(d)
    V.append(h)
    WW.append(np.full(len(d), r["w"] / 2))

P, V, WW = np.vstack(P), np.hstack(V), np.hstack(WW)
q = np.column_stack([gx.ravel(), gz.ravel()])
dist, i = cKDTree(P).query(q, k=6, distance_upper_bound=16)
ok = np.isfinite(dist)
i = np.where(ok, i, 0)
w = np.where(ok, np.clip(1 - (dist - WW[i] - .8) / 6, 0, 1), 0)
w = w * w * (3 - 2 * w)
ww = w / (dist + .7) ** 2
s = ww.sum(1)
lvl = np.where(s > 0, (V[i] * ww).sum(1) / np.maximum(s, 1e-9), 0)
m = w.max(1)
hgt = (hgt.ravel() * (1 - m) + lvl * m).reshape(hgt.shape)


# ---------------------------------------------------------------- masks (1 m, drawn at 3x)
Q = 3
def mask(polys=(), lines=(), q=Q):
    im = Image.new("L", (W * q, H * q))
    d = ImageDraw.Draw(im)
    f = lambda p: [((x - X0) * q, (z - Z0) * q) for x, z in p]
    for p in polys:
        if len(p) >= 3:
            d.polygon(f(p), fill=255)
    for p, w_ in lines:
        w_ = max(1, w_ * q)
        g = f(p)
        d.line(g, fill=255, width=int(round(w_)), joint="curve")
        for x, y in (g[0], g[-1]):
            d.ellipse((x - w_ / 2, y - w_ / 2, x + w_ / 2, y + w_ / 2), fill=255)
    return np.asarray(im.resize((W, H), Image.BOX)).astype(np.float32) / 255

def disc_poly(cx, cz, rr, n=32):
    return [(cx + rr * math.cos(2 * math.pi * k / n), cz + rr * math.sin(2 * math.pi * k / n)) for k in range(n)]

# Custom landmark building IDs replaced by bespoke architectural meshes in town.gd:
# 304481583, 528049966 = Ikhlas Mosque and small neighbouring pavilion. 530310498 = Wedding Palace (ZAGS); 61412485 = DK (Palace of Culture)
SPECIAL_IDS = {89069062, 304481583, 528049966, 530310498, 61412485, 94564867}
STALIN_STREETS = ("проспект Ленина", "улица Шашина", "Ленинградская улица", "улица Горького", "улица Тукая", "улица Кутузова", "улица Морякова", "улица 50 лет Победы")
STALIN_ROOFS = ["2b5ec8", "2e64d2", "2954b8", "2c787a", "8f352d", "523f37"]

bl = []
for eid, t, p in build:
    if eid in SPECIAL_IDS:
        continue
    c = np.mean(p, 0)
    st_name = t.get("addr:street", "")
    os_ = "сипенко" in st_name
    if os_ and t.get("addr:housenumber") == "28":
        t = {"building": "house"}
        p = [(152, -53), (164, -50), (161, -40), (149, -43)]
        c = np.mean(p, 0)
        os_ = False
    if not inside(c, 8):
        continue
    pa = np.array(p)
    ar = abs(np.sum(pa[:, 0] * np.roll(pa[:, 1], -1) - pa[:, 1] * np.roll(pa[:, 0], -1))) / 2
    if ar < 14:
        continue
    r = rect(p)
    num = t.get("addr:housenumber", "") if os_ else ""
    hn = t.get("addr:housenumber", "")
    lv = int(float(t.get("building:levels", 0) or 0))
    k = t["building"]
    slim = ar / (r[2] * r[3])
    hip_flag = False

    in_center = (-360 < c[0] < 760 and 60 < c[1] < 920)
    on_stalin_st = any(s_ in st_name for s_ in STALIN_STREETS)

    if t.get("name") in ("Ледовый дворец", "Юбилейный", "ДЮСШ №1", "Юность") or k in ("industrial", "warehouse", "garage", "garages", "roof"):
        kind, lv = "hall", lv or 2
    elif os_ and num.isdigit() and int(num) % 2 == 1:
        kind, lv = "flat", 5
    elif num in osipenko.HOMES:
        lv = osipenko.HOMES[num][5]
        kind = "cottage" if lv==2 else "house"
    elif "Куйбышева" in st_name and hn == "7":
        kind, lv = "flat", 5
    elif "Куйбышева" in st_name and hn == "6":
        kind, lv = "flat", 7
    elif "Шашина" in st_name and hn in ("1", "4") and c[1] < 180:
        kind, lv = "flat", 5
    elif k == "house" or (ar < 245 and not on_stalin_st and not in_center):
        kind = "cottage" if ar > 155 else "house"
        lv = 2 if kind == "cottage" else 1
        hip_flag = ar > 140
    elif lv >= 5 or k == "apartments" or (r[2] > 52 and r[3] < 17 and not ("Ленина" in st_name and c[1] > 220)):
        kind, lv = "flat", lv or 5
    elif on_stalin_st or (in_center and ar >= 210 and lv <= 4):
        kind = "stalin"
        lv = lv or (4 if ar > 850 or r[2] > 42 else 3 if ar > 360 else 2)
    else:
        kind, lv = "public", lv or 3

    # Roof colours matched to Google Maps
    roof = ""
    if not roof:
        if "Куйбышева" in st_name and hn == "7":
            roof = "60656c"
        elif "Куйбышева" in st_name and hn == "6":
            roof = "2856c8"
        elif "Куйбышева" in st_name and hn == "10":
            roof = "a83c30"
        elif "Шашина" in st_name and hn in ("1", "4") and c[1] < 180:
            roof = "5c534c"
        elif abs(c[0] + 168) < 8 and abs(c[1] - 33) < 8:
            roof = "2856c8"
        elif t.get("leisure") == "sports_centre" and c[1] < -140 or (440 < c[0] < 570 and -210 < c[1] < -155):
            roof = "a83a30"
        elif 370 < c[0] < 450 and -10 < c[1] < 70:
            roof = "b43c30"   # Oil college dorm with red roof
        elif 300 < c[0] < 365 and 55 < c[1] < 125:
            roof = "2b5ec8"   # LNT dorm with blue roof
        elif t.get("name") == "Музей нефти":
            roof = "484c52"
        elif kind == "stalin":
            roof = STALIN_ROOFS[(int(abs(c[0] * 7 + c[1] * 3))) % len(STALIN_ROOFS)]

    x, z = c
    if centre.is_frontage(x,z):
        kind,lv,roof="stalin",4,"953735"
    # Roof shapes along the back of the mosque, matching the blue and green
    # low-rise buildings around the roundabout and the terraces above.
    if eid in mekhebbet.ROOFS:
        lv,roof=mekhebbet.ROOFS[eid]
    if eid in lyzhnaya.CAMPUS:
        kind,lv,roof="hall",1,"4478a7"
    if eid==28965012:
        kind,lv,roof='hall',1,'c6c8c0'
        r=(-16.73,56.43,25.89,13.43,2.284)
        pa=np.array(osipenko.corners(r))
        slim=1.
    if eid==94550920:
        kind,lv,roof='public',2,'a83a30'
    if eid==28994762:
        kind,lv,roof="flat",5,"972833"
    if eid==243776382:kind,lv="public",1
    if eid==28937837:kind,lv="public",1
    if eid in (28964873,28944253):
        kind,lv,roof='public',3,'214936'
    elif eid in (28938161,28944099):
        kind,lv='public',4 if eid==28938161 else 3
    u_c,v_c=centre.place(x,z)
    if -200<u_c<200 and (abs(v_c+73)<9 or abs(v_c+192)<10) and kind=="stalin":
        roof="365798"
    if eid==28994772:kind,lv,roof="public",3,"396b5d"
    if eid==89137694:kind,lv,roof="public",3,"ba362c"
    if eid in [89137686,80719924]:roof="2552a8"
    if eid==28944257:roof="ab3033"
    if num in osipenko.TOWERS or num in osipenko.HOMES:
        r,lv,roof,hip_flag=osipenko.layout(num)
        pa=np.array(osipenko.corners(r))
        slim=1.
    y = float(np.percentile(ht(pa[:, 0], pa[:, 1]), 55))
    if eid==28936649:
        r=geopark.HOTEL
        slim=1.
        kind,lv,roof,y="public",3,"b9b0a6",-16.9
    if eid in (28936645,28936641):
        roof="318889" if eid==28936645 else "305a9a"
    bl.append(dict(
        id=eid, street=st_name, number=hn, kind=kind, lv=lv, rect=[round(v, 3) for v in r], y=round(y, 2),
        poly=[[round(a, 2), round(b, 2)] for a, b in p] if slim < .86 else [],
        osip=num, roof=roof, hip=bool(hip_flag), name=t.get("name", ""), area=ar
    ))

photo_murzina.add_west(bl,ht)
photo_murzina.revise(bl)
streetscape.DESIGNED.update(photo_murzina.SITES)

# Resolve photo-surveyed footprints before fitting foundations or inferring paths.
photo_avenues.revise(bl)
photo_kuibysheva.revise(bl)
streetscape.DESIGNED.update(b['id'] for b in bl if b.get('avenue'))
streetscape.DESIGNED.update(photo_kuibysheva.DESIGNED)

photo_gorky_street.revise(bl)
streetscape.DESIGNED.update(photo_gorky_street.DESIGNED)
photo_sovetskaya.revise(bl)
streetscape.DESIGNED.update(photo_sovetskaya.DESIGNED)
photo_chaikovskogo.revise(bl)
streetscape.DESIGNED.update(photo_chaikovskogo.DESIGNED)
photo_kutuzova.revise(bl)
streetscape.DESIGNED.update(photo_kutuzova.SITES)
photo_tukaya.revise(bl)
streetscape.DESIGNED.update(photo_tukaya.DESIGNED)
photo_vahitova.revise(bl)
streetscape.DESIGNED.update(photo_vahitova.DESIGNED)
streetscape.DESIGNED.add(28964870)
photo_jubilee.revise(bl)
streetscape.DESIGNED.update(photo_jubilee.DESIGNED)
street_survey.apply(bl,set(kuibysheva.STORES)|set(kuibysheva.TOWERS)|streetscape.DESIGNED)
park_ridge.entry_houses(bl)
shkolnaya.revise(bl)
photo_gorky_street.gorky_carriageway.moryakova.revise(bl)
kamyshlinskaya.revise(bl)
lyzhnaya_homes.revise(bl)
stadionnaya.settle(bl)
stadionny.settle(bl)
west_lanes.settle(bl)
# Level ground under buildings
sovetskaya_homes.revise(bl)
bondarenko.revise(bl)
profsoyuz_homes.revise(bl)
sportivnaya_homes.revise(bl)
druzhby_homes.revise(bl)
bondarenko.revise(bl)
northeast_lanes.revise(bl)
lesoparkovaya.revise(bl)
for b in bl:
    if b["id"] in victory_avenue.TERRACES:
        continue
    x, z, w_, d_, a = b["rect"]
    rr = math.hypot(w_, d_) / 2 + 9
    i0, i1 = int((x - rr - X0) / 2), int((x + rr - X0) / 2) + 2
    j0, j1 = int((z - rr - Z0) / 2), int((z + rr - Z0) / 2) + 2
    sl = np.s_[max(j0, 0):max(j1, 0), max(i0, 0):max(i1, 0)]
    dx, dz = gx[sl] - x, gz[sl] - z
    c, s_ = math.cos(a), math.sin(a)
    u, v = abs(dx * c + dz * s_) - w_ / 2, abs(-dx * s_ + dz * c) - d_ / 2
    o = np.hypot(np.maximum(u, 0), np.maximum(v, 0))
    if b["id"] in even_streets.BENT:
        o = even_streets.outside(gx[sl], gz[sl], even_streets.BENT[b["id"]] or b["poly"])
    k = np.clip(1 - (o - 1) / 6, 0, 1)
    k = k * k * (3 - 2 * k)
    rd = m.reshape(hgt.shape)[sl]
    k = k * (1 - rd * (o > 1))
    hgt[sl] = hgt[sl] * (1 - k) + b["y"] * k

# Ponds
wl = []
wm = np.zeros((H, W), np.float32)
for p in water:
    if not any(inside(q_, 0) for q_ in p):
        continue
    mk = mask([p], q=2)
    wm = np.maximum(wm, mk)
    g = mk[::STEP, ::STEP] > .5
    g = np.pad(g, ((0, NZ - g.shape[0]), (0, NX - g.shape[1])))
    if g.sum() < 4:
        continue
    lvl = float(np.percentile(hgt[g], 12)) - .35
    if p[0]==(880,68): lvl=-21.32
    if p[0]==(482,1): lvl=-17.41
    if p is western.POND:lvl=4.76
    if p is western.WEST:lvl=7.08
    if p is geopark.WATER:lvl=geopark.WATER_Y
    if p is forest_pond.POND:lvl=forest_pond.Y
    din = nd.distance_transform_edt(g) * STEP
    dout = nd.distance_transform_edt(~g) * STEP
    hgt = np.where(g, lvl - np.minimum(din * .28, 2.4), hgt)
    k = np.clip(1 - dout / 9, 0, 1) ** 1.5
    near = (dout < 9) & ~g
    hgt = np.where(near, hgt * (1 - k) + (lvl + .12 + dout * .07) * k, hgt)
    if p[0] in [(880,68),(482,1)]:
        shore = np.minimum(.19*dout+.055,.69)
        if p[0]==(880,68):
            beach = np.clip((gx-657)/24,0,1)*np.clip((836-gx)/28,0,1)*np.clip((gz-78)/25,0,1)
            shore = shore*(1-beach)+beach*np.minimum(.073*dout,.99)
        k = np.clip(1.-(dout-6)/12,0,1)
        k *= k*(3.-2.*k)
        hgt = np.where(g,hgt,hgt+(lvl+shore-hgt)*k)
    wl.append(dict(y=round(lvl, 2), poly=[[round(a, 2), round(b, 2)] for a, b in p]))
    if p is forest_pond.POND:wl[-1]['limit']=251.

# Flatten landmark plazas so monuments, rotundas, ZAGS, and churches stand on level ground
FLAT_DISCS = [
    (394.1, 198.1, 25.0, "stone"),   # Oil Monument circular plaza
    (444.0, 136.0, 19.0, "stone"),   # ZAGS fountain terrace
    (478.0, 109.0, 22.0, "stone"),   # ZAGS Palace terrace
    (624.2, 418.4, 16.0, "stone"),   # Eternal Flame plaza
    (-59.1, 680.5, 16.0, "stone"),   # Ballerinas / Swan Lake fountain plaza
    (52.0,  785.0, 22.0, "stone"),   # Palace of Culture (DK) & Lenin square
    (422.0, -297.0, 13.0, "stone"),  # White Rotunda terrace
    (1291.0, -636.0, 9.0, "stone"), # Black Rotunda terrace
    (301.0, -179.0, 8.1, "stone"),   # Mosaics clearing
]

PLAZA = closed_plazas + [
    *osipenko.gate_plaza(),
    [(404, -314), (443, -308), (440, -287), (403, -291)],
    # ZAGS broad esplanade from Oil Monument down to Bulgakova st.
    [(396, 173), (476, 87), (512, 121), (432, 207)],
    # Black Rotunda triangular viewing terrace
    [(1282, -645), (1314, -646), (1308, -620), (1285, -625)],
    # Children's waterside play space and the promenade behind the lighthouse
    [(574,92),(590,56),(671,112),(650,142)],
    [(520,42),(529,39),(568,74),(589,53),(604,63),(581,91),(566,84)],
    # DK square
    [(22, 755), (98, 808), (82, 832), (6, 779)],
]

ASPHALT_POLYS = osipenko.hardstand()
aprons,entries,_=streetscape.paths(bl,[(r["pts"],r["w"]) for r in roads if r["surf"]=="asphalt"],
                                [(r["pts"],r["w"]) for r in roads if r["surf"]=="stone"],water)
print('Central approaches',len(aprons),len(entries))
paved = mask(ASPHALT_POLYS, [(r["pts"], r["w"]) for r in roads if r["surf"] == "asphalt"])
stone = mask(PLAZA+aprons, entries+[(r["pts"], r["w"]) for r in roads if r["surf"] == "stone"])
_apron = mask([osipenko.forecourt()], [])*(1.-mask(osipenko.gate_plaza(), []))
paved = np.maximum(paved, _apron)
stone = stone*(1.-_apron)
dirt = mask([], [(r["pts"], r["w"]) for r in roads if r["surf"] == "dirt"])

for x, z, rr, kind_s in FLAT_DISCS:
    yy, xx = np.ogrid[:H, :W]
    o = np.hypot(xx + X0 - x, yy + Z0 - z)
    disc = np.clip(rr - o, 0, 1)
    if kind_s == "stone":
        stone = np.maximum(stone, disc)
    else:
        dirt = np.maximum(dirt, disc)
    c_h = float(ht(x, z))
    o2 = np.hypot(gx - x, gz - z)
    if (x,z)==(1291.,-636.):
        # A wide graded transition avoids an abrupt hump at the end of the path.
        k = np.clip(1-(o2-rr+4.0)/23.0,0,1)
    elif (x,z) in even_streets.ESPLANADE:
        # One even paving from the monument down to the palace, without ledges between the discs.
        k = np.clip(1 - (o2 - rr + 4) / 14, 0, 1)
        c_h = c_h + even_streets.tilt(hgt, gx, gz, x, z, rr)
    else:
        k = np.clip(1 - (o2 - rr) / 8, 0, 1)
    k = k * k * (3 - 2 * k)
    # Don't overwrite pond depths
    hgt = hgt * (1 - k) + c_h * k

def court_grade(cx, cz, rx, rz, margin, target):
    global hgt
    d = np.hypot(np.maximum(abs(gx-cx)-rx, 0), np.maximum(abs(gz-cz)-rz, 0))
    k = np.clip(1 - d/margin, 0, 1)
    hgt += (target-hgt) * (k*k*(3-2*k))

osipenko.grade(gx,gz,hgt)
photo_kuibysheva.grade(gx,gz,hgt,stone,paved,dirt,mask,X0,Z0)
linden=osipenko.materials(paved,stone,dirt,D)

# A level forecourt shared by the water jets, the shade roof and the stage,
# followed by a planted slope back to the street. Preserve the pond edge.
def waterfront(a,b):
    return 603+.831*a-.556*b, 67+.556*a+.831*b
def strip(u0,v0,u1,v1):
    return [waterfront(s,c) for s,c in [(u0,v0),(u1,v0),(u1,v1),(u0,v1)]]
stone = np.maximum(stone,mask([strip(-15,7,90,35.6),strip(-17,41,95,44),
                                   strip(-17,33,-13,50),strip(59,34,63,59),strip(26,33,30,54)]))
a = .831*(gx-603)+.556*(gz-67)
b = -.556*(gx-603)+.831*(gz-67)
# The rear lawn should never be paved over, except at the footpaths.
green = mask([strip(-12,35.6,25.8,41),strip(30.2,35.6,58.8,41),strip(63.2,35.6,88,41)])
stone *= 1-green
dist = np.hypot(np.maximum(abs(a-39)-54,0),np.maximum(abs(b-22)-15,0))
k = np.clip(1.-dist/np.where(b<7,5.,21.),0,1)
stage = np.clip((a-56)/11,0,1)
hgt += ((-20.14+.47*stage)-hgt)*k*k*(3-2*k)
del a,b,green,stage,dist
court_grade(593,66,4,4,5,-20.4)
court_grade(729,147,10,7,10,-19.72)
# Continuous deck in front of the wave loungers.
du,dv = gx-603., gz-67.
along = .831*du+.556*dv
cross = -.556*du+.831*dv
ramp = np.hypot(np.maximum(abs(along-39.)-40.,0.), np.maximum(abs(cross-3.1)-5.,0.))
mix = np.clip(1.-ramp/6,0,1)
hgt += (np.minimum(hgt,-20.47)-hgt)*mix
del du,dv,along,cross,ramp,mix
# Preserve the clearing on the former approach. The new paved gate is graded below.
def entry_local(x,z):
    return (.707*(x-173+z-1), .707*(-x+173+z-1))
gorky.grade(gx,gz,hgt,ht,court_grade,stone,paved,dirt,mask,X0,Z0)
park_family.place(gx,gz,hgt,stone,paved,dirt,X0,Z0,family_masks)
centre.grade(gx,gz,hgt,stone,paved,dirt,X0,Z0)
avenues.grade(gx,gz,hgt,ht,stone,paved,dirt,X0,Z0)
kamyshla.grade(gx,gz,hgt,stone,paved,dirt,mask,X0,Z0)
frontages.grade(gx,gz,hgt,stone,paved,dirt,mask,X0,Z0)
photo_jubilee.grade(gx,gz,hgt,stone,paved,dirt,mask,X0,Z0)
photo_vahitova.grade(gx,gz,hgt,stone,paved,dirt,mask,X0,Z0)
photo_tukaya.grade(gx,gz,hgt,stone,paved,dirt,mask,X0,Z0)
photo_kutuzova.grade(gx,gz,hgt,stone,paved,dirt,mask,X0,Z0)
photo_chaikovskogo.grade(gx,gz,hgt,stone,paved,dirt,mask,X0,Z0)
photo_sovetskaya.grade(gx,gz,hgt,stone,paved,dirt,mask,X0,Z0)
photo_gorky_street.grade(gx,gz,hgt,stone,paved,dirt,mask,X0,Z0)
photo_avenues.grade(gx,gz,hgt,stone,paved,dirt,mask,X0,Z0)
victory_avenue.terraces(bl,gx,gz,hgt,X0,Z0)
# Restore the carriageway crossfall where the DEM meets the eastern edge of
# the central map, without disturbing the bespoke cuts around the boulevard.
region_=hgt[:,int((1210-X0)//2):].copy()
road_grade.apply(region_,1210,Z0,STEP,[(r["pts"],r["w"])for r in roads if r["surf"]=="asphalt" and min(q[0]for q in r["pts"])>1130])
transition=np.clip((gx[:,int((1210-X0)//2):]-1210.)/31.,0.,1.)
hgt[:,int((1210-X0)//2):]+=(region_-hgt[:,int((1210-X0)//2):])*transition
mekhebbet.grade(gx,gz,hgt,stone,paved,dirt,mask,X0,Z0,wm,wl)
lyzhnaya.grade(gx,gz,hgt,stone,paved,dirt,mask,X0,Z0)
western.grade(gx,gz,hgt,stone,paved,dirt,mask,X0,Z0)
for b in bl:
    if b["id"] in (94550920,94550855,31132527,31132526) or b["id"] in lyzhnaya.CAMPUS:
        b["y"]=round(float(ht(*b["rect"][:2])),2)
small_squares.grade(gx,gz,hgt,stone,paved,dirt,X0,Z0)
osipenko.gate_grade(gx,gz,hgt,ht)
# Heights and walking surfaces use the same surveyed path and flight endpoints.
steps = [rotunda_walk.grade(r,gx,gz,hgt,ht) for r in roads
         if r["kind"]=="steps" and inside(r["pts"][0],5)]

# Forest mask with clearings for ski jumps, rotundas, and meadows
CUT = np.zeros((H, W), bool)
yy, xx = np.ogrid[:H, :W]
for x, z, a, b_ in MEADOW:
    CUT |= ((xx + X0 - x) / a) ** 2 + ((yy + Z0 - z) / b_) ** 2 < 1
# Clear ski-jump landing slope & Black Rotunda plaza from woods mask
CUT |= mask(lyzhnaya.clearings(),q=1)>.25
CUT |= np.hypot(xx + X0 - 1291, yy + Z0 + 636) < 14

for px,pz,radius in gorky.CLEAR:
    CUT |= np.hypot(xx+X0-px,yy+Z0-pz) < radius
wood = mask(woods, q=1) * ~CUT
lawn = mask(parks, q=1)
park_family.planting(wood,lawn,X0,Z0)
park_ridge.meadows(wood,lawn,X0,Z0)
geopark.grade(gx,gz,hgt,stone,dirt,lawn,wm,mask,X0,Z0)
kuibysheva.grade(hgt,X0,Z0,STEP)
cool_spring.grade(gx,gz,hgt,stone,paved,dirt,mask,X0,Z0)
forest_pond.grade(gx,gz,hgt,wm,wl,stone,dirt,wood,lawn,mask,X0,Z0,kamyshla.UPPER)
estrada.place(gx,gz,hgt,stone,paved,dirt,X0,Z0)
yashlek.place(gx,gz,hgt,stone,paved,dirt,X0,Z0,D)
rotunda_walk.approach_grade(gx,gz,hgt)
park_west.apply(gx,gz,hgt,stone,paved,dirt,mask,X0,Z0)
park_ridge.apply(gx,gz,hgt,stone,paved,dirt,mask,X0,Z0)
upper_campus.grade(gx,gz,hgt,X0,Z0,bl)
stadionnaya.raise_bank(hgt,X0,Z0,STEP,bl)
stadionny.dip(hgt,X0,Z0,STEP)
photo_murzina.foundations(hgt,X0,Z0,STEP,bl)
residential_grade.fit(hgt,X0,Z0,STEP,bl)
upper_campus.ground(stone,dirt,paved,lawn,wood,mask)
photo_shore.grade(gx,gz,hgt,stone,paved,dirt,mask,X0,Z0)
even_streets.ease(hgt,X0,Z0,STEP,roads,bl,wm)
bm = mask([
    b["poly"] or [
        (
            b["rect"][0] + sx * b["rect"][2] / 2 * math.cos(b["rect"][4]) - sz * b["rect"][3] / 2 * math.sin(b["rect"][4]),
            b["rect"][1] + sx * b["rect"][2] / 2 * math.sin(b["rect"][4]) + sz * b["rect"][3] / 2 * math.cos(b["rect"][4])
        )
        for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))
    ]
    for b in map(kamyshlinskaya.former,bl)
]+kuibysheva.outlines()+kuibysheva_street.outlines())
way = np.maximum.reduce([paved, stone, dirt])
wood = np.clip(nd.gaussian_filter(wood * (1 - wm), 3), 0, 1)

# ---------------------------------------------------------------- 16 iconic Leninogorsk spots (4x4 postcard album)
SPOT = [
    ("Аллея Нефтяников", 311.5, 293.0, 0.682, -0.731, 1),
    ("Монумент нефти", 364.76, 236.36, 0.609, -0.794, 1),
    ("Эспланада у ЗАГСа", 428.0, 154.0, 0.68, -0.73, 1),
    ("Нижнее озеро", 612.5, 76.0, 0.72, -0.69, 1),
    ("Пирс на Большом пруду", 677.9, -42.1, -0.35, 0.94, 1),
    ("Верхний пруд", 389.23, -151.73, 0.74, 0.68, 1),
    ("Мозаика", 295.6, -182.1, 0.82, 0.46, 0),
    ("Лестница к ротонде", *rotunda_walk.SEATS[1], 0),
    ("Белая ротонда", 423.0, -302.6, -0.17, 1.0, 1),
    ("Чёрная ротонда", 1292.0, -619.5, -0.061, -0.998, 0),
    ("Парк Мэхэббэт", 1036.31, 4.93, -0.621, -0.784, 1),
    ("Вечный огонь", 608.6, 411.33, 0.909, 0.414, 0),
    ("Фонтан Балерины", -75.0, 696.0, 0.69, -0.72, 1),
    ("Улица Осипенко", -44.67, 1.99, .887, .462, 0),
    ("Лыжные трамплины", -511.24,-64.52, .868, -.496, 1),
    ("Родник Пушка", -615.192, -241.203, -.3500, .9367, 0),
]
spots = []
for n, x, z, dx, dz, clear in SPOT:
    l = math.hypot(dx, dz)
    spots.append(dict(name=n, x=x, z=z, dx=dx / l, dz=dz / l, view=clear, y=round(float(ht(x, z)), 2)))

bench = []
for r in roads:
    if r["kind"] in ("footway", "path", "pedestrian", "track") and len(r["d"]) > 30 and not str(r["id"]).startswith("sw_"):
        for k in range(18, len(r["d"]) - 8, 42):
            a, b = r["d"][k], r["d"][k + 2]
            t = (b - a) / max(np.hypot(*(b - a)), .01)
            nrm = np.array([-t[1], t[0]])
            if ht(*(a + nrm * 25)) > ht(*(a - nrm * 25)):
                nrm = -nrm
            p = a - nrm * (r["w"] / 2 + .75)
            if not inside(p, 30) or way[int(p[1] - Z0), int(p[0] - X0)] > .4 or bm[int(p[1] - Z0), int(p[0] - X0)] > 0 or wm[int(p[1] - Z0), int(p[0] - X0)] > 0:
                continue
            if min([math.hypot(p[0] - s_["x"], p[1] - s_["z"]) for s_ in spots] + [math.hypot(p[0] - s_["x"], p[1] - s_["z"]) for s_ in bench] + [999]) < 32:
                continue
            bench.append(dict(name="", x=round(float(p[0]), 2), z=round(float(p[1]), 2), dx=float(nrm[0]), dz=float(nrm[1]), view=0))

# Symmetrical park benches along Alleya Neftyanikov
ax_u = np.array([0.682, -0.731])
ax_n = np.array([0.731, 0.682])
for dist_m in (38, 66, 94, 122, 150):
    base_pt = np.array([394.1, 198.1]) - ax_u * dist_m
    for sgn in (-1.0, 1.0):
        bp = base_pt + ax_n * (10.2 * sgn)
        bench.append(dict(name="", x=round(float(bp[0]), 2), z=round(float(bp[1]), 2), dx=round(float(-ax_n[0] * sgn), 3), dz=round(float(-ax_n[1] * sgn), 3), view=0))

# ---------------------------------------------------------------- lamps
lamps = []
for r in roads:
    if str(r["id"]).startswith("sw_"):
        continue
    gap = 0
    if r['id']==24966673:continue
    if (r["surf"] == "stone" and r["kind"] in ("footway", "pedestrian")):
        gap = 15
    elif r["id"] == 94550895:
        gap = 19
    elif r["surf"] == "asphalt" and r["kind"] in ("secondary", "tertiary", "residential"):
        gap = 20
    if not gap:
        continue
    for n, k in enumerate(range(4, len(r["d"]) - 2, gap)):
        a, b = r["d"][k], r["d"][k + 1]
        t = (b - a) / max(np.hypot(*(b - a)), .01)
        s_ = 1 if n % 2 and r["w"] > 5 else -1
        p = a + np.array([-t[1], t[0]]) * s_ * (r["w"] / 2 + .8)
        j, i_ = int(p[1] - Z0), int(p[0] - X0)
        if (
            inside(p, 10) and way[j, i_] < .35 and bm[j, i_] == 0 and wm[j, i_] == 0
            and all(math.hypot(p[0] - q_[0], p[1] - q_[1]) > 13 for q_ in lamps[-60:])
            and all(math.hypot(p[0] - q_["x"], p[1] - q_["z"]) > 2.2 for q_ in bench + spots)
        ):
            lamps.append([round(float(p[0]), 2), round(float(p[1]), 2), round(math.atan2(-t[0] * s_, -t[1] * s_), 3), 1 if r["surf"] == "asphalt" else 0])

# The private frontages are assembled from their measured openings.
for x,z,dx,dz in osipenko.SEATS:
    length=math.hypot(dx,dz)
    bench.append(dict(name="",x=x,z=z,dx=dx/length,dz=dz/length,view=0))

# ---------------------------------------------------------------- trees: x, z, kind, scale
K = dict(birch=0, pine=1, spruce=2, linden=3, maple=4, rowan=5, apple=6, lilac=7)
TALL = [15, 19, 17, 14, 13, 7, 4.5, 3, 9.2, 2.64, 10.96]

def noise(sig, seed):
    n = nd.gaussian_filter(np.random.default_rng(seed).standard_normal((H // 4, W // 4)), sig / 4)
    return np.kron(n / n.std(), np.ones((4, 4)))[:H, :W]

n1, n2, n3 = noise(45, 1), noise(38, 2), noise(18, 3)

# Keep trees off roads, plazas, buildings, ponds, ski jump chute, and the axial vista of Alleya Neftyanikov / ZAGS
vista = np.zeros((H, W), bool)
# Clear axial corridor from (-195, 815) through Oil Monument (394, 198) to ZAGS & dam (525, 65)
ax_p0 = np.array([-195.0, 815.0])
ax_p1 = np.array([525.0, 65.0])
ax_v = ax_p1 - ax_p0
ax_len = float(np.hypot(*ax_v))
ax_dir = ax_v / ax_len
ax_perp = np.array([-ax_dir[1], ax_dir[0]])
dpx = (xx + X0) - ax_p0[0]
dpz = (yy + Z0) - ax_p0[1]
au = dpx * ax_dir[0] + dpz * ax_dir[1]
av = np.abs(dpx * ax_perp[0] + dpz * ax_perp[1])
vista |= (au > -10) & (au < ax_len + 15) & (av < 26.0)
vista |= np.hypot(xx + X0 - 394.1, yy + Z0 - 198.1) < 34.0
vista |= np.hypot(xx + X0 - 462.0, yy + Z0 - 122.0) < 38.0
vista |= np.hypot(xx + X0 - 1028.0, yy + Z0 + 156.0) < 36.0
vista |= np.hypot(xx + X0 - 1031.0, yy + Z0 + 157.0) < 21.0
vista |= CUT

block = (
    nd.binary_dilation(way > .18, iterations=2)
    | nd.binary_dilation(bm > 0, iterations=3)
    | nd.binary_dilation(wm > .05, iterations=3)
    | vista
)

osz = np.zeros((H, W), bool)
osz[-62 - Z0:50 - Z0, -190 - X0:135 - X0] = True

def scatter(gap, prob):
    a, b = np.meshgrid(np.arange(X0 + 6, X0 + W - 6, gap), np.arange(Z0 + 6, Z0 + H - 6, gap))
    a = a.ravel() + rng.uniform(-.45, .45, a.size) * gap
    b = b.ravel() + rng.uniform(-.45, .45, a.size) * gap
    i, j = (a - X0).astype(int), (b - Z0).astype(int)
    k = (rng.random(a.size) < prob[j, i]) & ~block[j, i]
    if gap == 10.5:
        # Keep the former draw on the edited blocks of Kuibysheva, so that
        # species elsewhere stay as they were. See kuibysheva_street.SEEDS.
        k[kuibysheva_street.SEEDS[0]] = True
        k[kuibysheva_street.SEEDS[1]] = False
        kuibysheva_street.lost = {(a[n], b[n]) for n in kuibysheva_street.SEEDS[0]}
    return a[k], b[k], i[k], j[k]

out = []
# 1. Forest trees
a, b, i, j = scatter(5.1, np.where(wood > .5, .84 - .5 * (n3 > 1.15), 0))
for x, z, u, v, r in zip(a, b, n1[j, i], n2[j, i], rng.random(a.size)):
    up_ = u + (-z - 430) * .0022
    k = "pine" if up_ > .95 else "spruce" if up_ > .35 and v > .9 else "birch" if v > .55 else "linden" if r < .62 else "maple"
    if r < .10:
        k = "birch"
    elif r > .95:
        k = "rowan"
    elif r > .925:
        k = "pine"
    out.append((x, z, K[k], rng.uniform(.78, 1.22)))

# 2. Forest edges
edge = (nd.gaussian_filter(wood, 6) > .12) & (wood < .5) | (nd.binary_dilation(way > .2, iterations=5) & (wood > .5))
a, b, i, j = scatter(4.5, np.where(edge & ~osz, .12, 0))
out += [(x, z, K["rowan"] if r < .93 or wood[int(z - Z0), int(x - X0)] > .3 else K["lilac"], rng.uniform(.7, 1.15)) for x, z, r in zip(a, b, rng.random(a.size))]

# 3. Urban trees (moderate green streets & yards, not dense wild forest)
a, b, i, j = scatter(10.5, np.where((wood < .3) & ~osz, np.where(lawn > .5, .42, .48), 0))
out += [(x, z, K[("linden", "birch", "maple", "spruce", "rowan", "apple")[int(r * 6)]], rng.uniform(.65, .98)) for x, z, r in zip(a, b, rng.random(a.size))]

out = [p for p in out if (p[0], p[1]) not in kuibysheva_street.lost]

# Row of spruces at Osipenko park entrance
for i_ in range(11):
    if i_ not in (5, 6):
        out.append((158.5 + i_ * 2.7, -10.5 + i_ * 2.5, K["spruce"], rng.uniform(.40, .54)))

# Ceremonial double rows of tall blue/green spruces (ели) flanking Alleya Neftyanikov & framing the Oil Monument (docs/photos/1.jpg & Google Maps!)
for dist_m in np.arange(26.0, 215.0, 7.2):
    pt = np.array([394.1, 198.1]) - ax_u * dist_m
    for sgn in (-1.0, 1.0):
        sp = pt + ax_n * (18.5 * sgn)
        if bm[int(sp[1] - Z0), int(sp[0] - X0)] == 0 and paved[int(sp[1] - Z0), int(sp[0] - X0)] < .3:
            out.append((float(sp[0]), float(sp[1]), K["spruce"], rng.uniform(.62, .82)))
# Spruces behind/around the Oil Monument plaza semicircle (framing the 33m steel fountain like docs/photos/1.jpg!)
for ang_deg in (-125, -110, -95, -80, -65, 65, 80, 95, 110, 125):
    ang = math.atan2(-0.731, 0.682) + math.radians(ang_deg)
    for rad_m in (27.5, 33.0):
        sx = 394.1 + rad_m * math.cos(ang)
        sz = 198.1 + rad_m * math.sin(ang)
        if paved[int(sz - Z0), int(sx - X0)] < .25 and stone[int(sz - Z0), int(sx - X0)] < .25:
            out.append((sx, sz, K["spruce"], rng.uniform(.65, .88)))
# Spruces flanking ZAGS esplanade & Eternal Flame Alley of Glory
for dist_m in np.arange(32.0, 118.0, 7.8):
    pt = np.array([394.1, 198.1]) + ax_u * dist_m
    for sgn in (-1.0, 1.0):
        sp = pt + ax_n * (22.0 * sgn)
        if bm[int(sp[1] - Z0), int(sp[0] - X0)] == 0 and paved[int(sp[1] - Z0), int(sp[0] - X0)] < .3:
            out.append((float(sp[0]), float(sp[1]), K["spruce"], rng.uniform(.58, .78)))
gl_u = np.array([0.72, 0.694])
gl_n = np.array([-0.694, 0.72])
for dist_m in np.arange(36.0, 265.0, 8.5):
    pt = np.array([394.1, 198.1]) + gl_u * dist_m
    for sgn in (-1.0, 1.0):
        sp = pt + gl_n * (14.5 * sgn)
        j_, i_ = int(sp[1] - Z0), int(sp[0] - X0)
        if 0 <= j_ < H and 0 <= i_ < W and bm[j_, i_] == 0 and way[j_, i_] < .25:
            out.append((float(sp[0]), float(sp[1]), K["spruce"], rng.uniform(.55, .76)))

tr = np.array(out)

# Keep benches, lamps free and open the views
keep = np.ones(len(tr), bool)
pts = [(s_["x"], s_["z"]) for s_ in spots + bench] + [(q_[0], q_[1]) for q_ in lamps]
keep &= cKDTree(np.array(pts)).query(tr[:, :2])[0] > 2.0
g = ht(tr[:, 0], tr[:, 1])
top = g + np.array(TALL)[tr[:, 2].astype(int)] * tr[:, 3]
for s_ in spots:
    if not s_["view"] or s_["name"] in ("Аллея Нефтяников", "Монумент нефти", "Эспланада у ЗАГСа", "Вечный огонь"):
        continue
    dx, dz = tr[:, 0] - s_["x"], tr[:, 1] - s_["z"]
    dd = np.hypot(dx, dz)
    c = (dx * s_["dx"] + dz * s_["dz"]) / np.maximum(dd, .1)
    wide = .48 if "ротонда" in s_["name"] else .78
    street = (tr[:, 1] > -58) & (tr[:, 1] < 40) & (abs(tr[:, 0]) < 190)
    reach = {"Маленький пруд": 38}.get(s_["name"], 210)
    fall = .085 if "ротонда" in s_["name"] else .035
    keep &= street | ~((c > wide) & (dd < reach) & (top > s_["y"] + 1.1 - dd * fall)) | (tr[:, 2] == 7) & (dd > 8) & (top < s_["y"] + .6)

keep &= ~((tr[:,0]>524)&(tr[:,0]<851)&(tr[:,1]>31)&(tr[:,1]<130)&(tr[:,1]<.7*(tr[:,0]-529)+64))
keep &= np.hypot(tr[:, 0] - 422, tr[:, 1] + 299) > 20
# A swath of shorter trees below the upper gallery leaves the skyline visible.
dx,dz=tr[:,0]-1291,tr[:,1]+636
d=np.hypot(dx,dz)
keep &= d>12
sight = ((-.585*dx+.811*dz)>.73*d)&(d<158.)
room = float(ht(1291,-636))+13.45-.18*d-g
small = sight & (top>g+room)
tr[small,3] = np.minimum(tr[small,3], room[small]/np.array(TALL)[tr[small,2].astype(int)])
keep &= ~small | (tr[:,3]>.32)
# Leave the triangular yard open. Taller trees on the perimeter, lilac close to entrances.
keep &= ~((tr[:,0] > -12) & (tr[:,0] < 58) & (tr[:,1] > 28) & (tr[:,1] < 78))
# Clear the east-facing view of the ride and the full entrance width.
keep &= ~((abs(tr[:,0]-9)<14)&(tr[:,1]<-168)&(tr[:,1]>-192))
gu,gv=entry_local(tr[:,0],tr[:,1])
keep &= ~((abs(gu+3)<22)&(abs(gv)<9))
tr = gorky.plant(tr[keep])
tr = centre.trees(tr,bm,way,paved,wm,X0,Z0,spots,bench)
tr = avenues.plant(tr,bm,way,paved,wm,X0,Z0,spots,bench)
# Landscape the terraced slope above the playground and the beach.
shore_trees = []
for j,u in enumerate([-11,-5.5,.4,6.1,13.,18.5,23.,32,38,44,51,55,66,71,77,83,87]):
    x,z=waterfront(u,rng.uniform(37.8,39.4))
    shore_trees.append((x,z,[5,3,4,0][j%4],rng.uniform(.47,.67)))
    for i in range(4):
        x,z=waterfront(u+rng.uniform(-1.9,1.9),rng.uniform(36.8,38.2))
        shore_trees.append((x,z,7,rng.uniform(.31,.53)))
    if j%2==0:
        x,z=waterfront(u,rng.uniform(48,53))
        shore_trees.append((x,z,0,.81))
for i in range(33):
    x=rng.uniform(690,828)
    z=rng.uniform(142,178)
    if 713<x<745 and z<159: continue
    shore_trees.append((x,z,int(rng.choice([5,4,0,3])),rng.uniform(.39,.8)))
for j in range(27):
    x,z=538+j*1.1,59+j*1.083
    if 549<x<554:continue
    shore_trees.append((x,z,7 if j%6 else 3,rng.uniform(.54,.77)))
tr=np.vstack((tr,[(x,z,k,s) for x,z,k,s in shore_trees
                if max(paved[int(z-Z0),int(x-X0)],bm[int(z-Z0),int(x-X0)],stone[int(z-Z0),int(x-X0)])<.15]))
tr = kamyshla.plant(tr,paved,stone,bm,wm,X0,Z0)
tr = frontages.landscape(tr,X0,Z0,stone,paved,bm)
tr = mekhebbet.planting(tr,X0,Z0,stone,paved,bm,wm)
tr = lyzhnaya.landscape(tr,X0,Z0,paved,stone,bm,mask)
tr = western.plant(tr,X0,Z0,paved,stone,bm,wm,mask)
tr = small_squares.plant(tr,paved,wm,X0,Z0)
tr = kuibysheva.clear_trees(geopark.plant(tr,X0,Z0,paved,stone,bm,wm))
bench=[s for s in bench if geopark.free(s['x'],s['z'])]
geo_lamps=[]
for item in lamps:
    x,z=item[:2]
    if not geopark.free(x,z): continue
    if any((x-a)**2+(z-b)**2<43. for a,b in geopark.ROUTE):continue
    if 0.<.621*(x-797.4)-.784*(z-864.)<174. and -2.<.784*(x-797.4)+.621*(z-864.)<24.:continue
    if 735<x<918 and 677<z<878 and any(math.hypot(x-l[0],z-l[1])<7.7 for l in geo_lamps):continue
    geo_lamps.append(item)
lamps=geo_lamps
tr=forest_pond.trees(tr,way,wm,X0,Z0,forest_pond.furniture())
tr=rotunda_walk.cut(tr)
tr=upper_campus.avenue(tr,way,bm,X0,Z0)
tr=park_family.plant(tr,way,X0,Z0)
tr=estrada.plant(tr,way,X0,Z0)
tr=yashlek.plant(tr)
tr=park_west.trees(tr,way,bm,wm,spots+bench,X0,Z0)
tr=park_ridge.trees(tr,way,bm,wm,spots+bench,X0,Z0)
# No planting in the middle of parking aprons or the carriageway.
tr = tr[~((abs(tr[:,0])<155) & (tr[:,1]<82) & (tr[:,1]>-52) & (paved[np.clip((tr[:,1]-Z0).astype(int),0,H-1),np.clip((tr[:,0]-X0).astype(int),0,W-1)] > .26))]
tr = cool_spring.plants(tr,way,bm,X0,Z0)
tr = osipenko.trees(tr,way,bm,spots+bench)
tr = photo_jubilee.landscape(tr,way,bm,spots+bench,X0,Z0)
tr = photo_vahitova.landscape(tr,way,bm,spots+bench,X0,Z0)
tr = photo_tukaya.landscape(tr,way,bm,spots+bench,X0,Z0)
tr = photo_kutuzova.landscape(tr,way,bm,spots+bench,X0,Z0)
tr = photo_chaikovskogo.landscape(tr,way,bm,spots+bench,X0,Z0)
tr = photo_sovetskaya.landscape(tr,way,bm,spots+bench,X0,Z0)
tr = photo_gorky_street.landscape(tr,way,bm,spots+bench,X0,Z0)
tr = photo_avenues.landscape(tr,way,bm,spots+bench,X0,Z0)
tr = kuibysheva_street.clear(tr)
tr = photo_kuibysheva.landscape(tr,way,bm,spots+bench,X0,Z0)
rotunda_walk.finish(gx,gz,hgt,stone,paved,wood,lawn,X0,Z0)
hill_pad.finish(gx,gz,hgt,stone,paved,dirt,wood,lawn,X0,Z0)
g = ht(tr[:, 0], tr[:, 1])
tr = np.column_stack([tr[:, 0], g - .12, tr[:, 1], tr[:, 2], tr[:, 3], place_turn(tr[:, 0], tr[:, 1])]).astype("<f4")
tr=photo_murzina.trees(tr,bl)
tr=shkolnaya.trees(tr,ht,way,bm,X0,Z0)
tr=victory_avenue.trees(tr,ht)
bm=np.maximum(bm,mask(kamyshlinskaya.shapes()+lyzhnaya_homes.shapes()+stadionnaya.shapes()+stadionny.shapes()+west_lanes.shapes()))
tr=kamyshlinskaya.trees(tr,ht,way,bm,X0,Z0)
tr=lyzhnaya_homes.trees(tr,ht,way,bm,X0,Z0)
tr=stadionnaya.core_trees(tr,ht,way,bm,X0,Z0)
tr=stadionny.core_trees(tr,ht,way,bm,X0,Z0)
tr=west_lanes.core_trees(tr,ht,way,bm,X0,Z0)
tr=oil_alley.trees(tr,ht,way,X0,Z0)
tr=photo_gorky_street.outcast(tr)
tr.tofile(D / "trees.bin")
# Gardens of Sovetskaya: same rows, new trees at the end.
tr=sovetskaya_homes.trees(tr,ht,way,bm,X0,Z0)
tr=profsoyuz_homes.trees(tr,ht,way,bm,X0,Z0)
tr=sportivnaya_homes.trees(tr,ht,way,bm,X0,Z0)
tr=druzhby_homes.trees(tr,ht,way,bm,X0,Z0)
# Yards of the wholesale base on Agadullina, also after the seeded planting.
agadullina.settle(bl,hgt,X0,Z0,STEP,ht)
agadullina.pond(hgt,wm,wl,dirt,mask,X0,Z0,STEP,ht)
tr=agadullina.trees(tr,ht,way,bm,X0,Z0)
korchagina.settle(bl,hgt,X0,Z0,STEP,ht)
tr=korchagina.trees(tr,ht,way,bm,X0,Z0)
dobrolyubova.sit(bench)
tr=dobrolyubova.trees(tr,ht,way,bm,X0,Z0)
tr=lesoparkovaya.trees(tr,ht,way,bm,X0,Z0)
tr=promyshlennaya.trees(tr,ht,way,bm,X0,Z0)
bulgakova.settle(bl)
tr=bondarenko.trees(bulgakova.core_trees(tr,ht),ht,way,bm,X0,Z0)
tr=northeast_lanes.trees(tr,ht,way,bm,X0,Z0)
tr=vremya_square.trees(tr,ht,way,bm,X0,Z0)
tr=lesoparkovaya.scrub(tr,ht,way,bm,X0,Z0)
tr.tofile(D / "trees.bin")

# The walks round the first pond change only after all seeded planting, so no
# tree elsewhere in the town moves.
before_=(np.dstack((paved,stone,dirt)).clip(0,1)*255).astype(np.uint8)
old_walk=next(r['pts'] for r in roads if r['id']==embankment_north.WALK)
photo_shore.routes(roads)
shore_layers,*_=photo_shore.surface(roads,PLAZA+aprons,entries,D)
embankment_north.ground(old_walk,stone,paved,dirt,mask)
pond_stair.pitch(gx,gz,hgt,stone,paved,dirt,mask,X0,Z0)
photo_shore.bank(gx,gz,hgt,stone,paved,dirt,mask,X0,Z0,shore_layers)
corner_stair=pond_stair.model(*pond_stair.grade(gx,gz,hgt,X0,Z0))
lower_lake.bed(gx,gz,hgt,wm,wl,mask,X0,Z0)
south_shore.shape(gx,gz,hgt,wm,wl,mask,X0,Z0)
steps=lower_lake.stairs(steps,roads,gx,gz,hgt,ht,rotunda_walk.grade)
steps=south_shore.stairs(steps,roads,gx,gz,hgt,ht,rotunda_walk.grade)
lower_lake.trees(D,ht)
lower_lake.trail(dirt,stone,mask,roads)
south_shore.surfaces(stone,paved,dirt,mask,roads)
ikhlas_yard.ground(gx,gz,hgt,stone,paved,dirt,mask,ht,X0,Z0)
after_=(np.dstack((paved,stone,dirt)).clip(0,1)*255).astype(np.uint8)
Image.fromarray(np.dstack((before_,(before_!=after_).any(2)*np.uint8(255)))).save(D/'planting.bin','PNG')
del before_,after_

# ---------------------------------------------------------------- write height, far, splat masks & paper map
hgt.astype("<f4").tofile(D / "height.bin")
fx, fz = np.meshgrid(np.linspace(-13000, 13000, 261), np.linspace(-13000, 13000, 261))
far = sampler(11)(fx, fz) - BASE
far.astype("<f4").tofile(D / "far.bin")

# Urban / manicured park mask (splat2.g): suppresses wild meadow weeds & ferns in city yards, boulevards, and pond promenades
urban_raw = (
    nd.binary_dilation(bm > 0, iterations=22)
    | nd.binary_dilation(paved > .3, iterations=14)
    | (lawn > .3)
    | vista
) & (wood < .35)
hm = np.clip(nd.gaussian_filter(urban_raw.astype(np.float32), 4), 0, 1)
hm = photo_gorky_street.gorky_carriageway.uncut(hm, X0, Z0)
hm = victory_avenue.uncut(hm, X0, Z0)
hm = northeast_lanes.uncut(hm, X0, Z0)

# Shore sand + wide sandy municipal beach (Городской пляж) on the south shore of Lower Lake (Google Maps lower_pond_z19.jpg)
beach_poly = kamyshla.SAND
beach_mk = nd.gaussian_filter(mask(beach_poly, q=1), 2.5)
sh = np.clip(np.maximum(nd.gaussian_filter(nd.binary_dilation(wm > .5, iterations=2).astype(np.float32), 1.5), beach_mk * (1 - wm * 0.6)), 0, 1)

photo_shore.green_shore(sh,wm,X0,Z0)
sovetskaya_homes.surfaces(paved,stone,dirt,X0,Z0)
profsoyuz_homes.surfaces(paved,stone,dirt,X0,Z0)
sportivnaya_homes.surfaces(paved,stone,dirt,X0,Z0)
druzhby_homes.surfaces(paved,stone,dirt,X0,Z0)
lower_lake.ground(sh,wm,mask,X0,Z0)
south_shore.ground(sh,wm,mask)
u8 = lambda *a: Image.fromarray((np.dstack(a).clip(0, 1) * 255).astype(np.uint8))
forest_pond.soil(dirt,stone,wm,X0,Z0)
shkolnaya.surfaces(paved,stone,dirt,X0,Z0)
victory_avenue.surfaces(paved,stone,dirt,X0,Z0)
kamyshlinskaya.surfaces(paved,stone,dirt,X0,Z0)
lyzhnaya_homes.surfaces(paved,stone,dirt,X0,Z0)
stadionnaya.ground(paved,stone,dirt,X0,Z0)
stadionny.ground(paved,stone,dirt,X0,Z0)
west_lanes.ground(paved,stone,dirt,X0,Z0)
oil_alley.surfaces(paved,stone,dirt,mask)
alley_grass=oil_alley.grass(paved,stone,dirt,X0,Z0)
agadullina.surfaces(paved,stone,dirt,X0,Z0)
agadullina.meadow(hm,X0,Z0)
dobrolyubova.surfaces(paved,stone,dirt,X0,Z0)
promyshlennaya.surfaces(paved,stone,dirt,X0,Z0)
bondarenko.surfaces(paved,stone,dirt,X0,Z0)
korchagina.surfaces(paved,stone,dirt,X0,Z0)
northeast_lanes.surfaces(paved,stone,dirt,X0,Z0)
lesoparkovaya.surfaces(paved,stone,dirt,X0,Z0)
vremya_square.surfaces(paved,stone,dirt,X0,Z0)
u8(paved, stone, dirt).save(D / "splat1.bin", "PNG")
kamyshlinskaya.wild(hm,X0,Z0)
lyzhnaya_homes.wild(hm,X0,Z0)
stadionnaya.wild(hm,X0,Z0)
u8(wood, hm, sh).save(D / "splat2.bin", "PNG")

# Paper map for the player
s4 = nd.gaussian_filter(hgt, 2)
gy_, gx_ = np.gradient(s4, 2.)
shade = np.clip(.92 - gx_ * .8 + gy_ * .5, .7, 1.12)
shade = np.kron(shade, np.ones((2, 2)))[:H, :W][..., None]
c = np.ones((H, W, 3)) * [.90, .86, .75]
for k, col in (
    (wood, [.66, .74, .55]),
    (lawn * (1 - wood), [.76, .82, .61]),
    (beach_mk * (1 - wm), [.92, .84, .66]),
    (nd.gaussian_filter(bm, .8), [.72, .55, .44]),
    (paved, [.97, .95, .89]),
    (stone, [.94, .87, .73]),
    (dirt, [.80, .66, .47]),
    (wm, [.52, .68, .76]),
):
    c = c * (1 - k[..., None]) + np.array(col) * k[..., None]
Image.fromarray(((c * shade).clip(0, 1) * 255).astype(np.uint8)).resize((1300, 1100), Image.LANCZOS).save(R / "tex/map.png")

def under_ride(x,z):
    return (math.hypot(x-597,z-92)<13 or math.hypot(x-624,z-113)<13 or math.hypot(x-654,z-132)<15 or
            not gorky.free(x,z))
bench=[s for s in bench if not under_ride(s['x'],s['z'])]
def at_water(x,z):
    return (mekhebbet.contains(x,z) or (-906<x<-668 and -114<z<116) or (-649<x<-602 and -247<z<-212) or (530<x<883 and -58<z<151 and float(ht(x,z))< -20.88) or
            (296<x<579 and -161<z<4 and float(ht(x,z))< -17.08) or
            (590<x<682 and -5<-.556*(x-603)+.831*(z-67)<12))
lamps=[s for s in lamps if s[3] or not western.in_garden(*s[:2])]
bench=[s for s in bench if not western.in_garden(s['x'],s['z'])]
lamps=[s for s in lamps if not kamyshla.managed(*s[:2]) and not under_ride(*s[:2]) and not at_water(*s[:2]) and not centre.is_public(*s[:2]) and not avenues.precinct(*s[:2])]
bench=[s for s in bench if not kamyshla.managed(s["x"],s["z"]) and not mekhebbet.contains(s["x"],s["z"]) and not centre.is_public(s["x"],s["z"]) and not avenues.precinct(s["x"],s["z"])]
bench=[s for s in bench if not small_squares.near_pad(s['x'],s['z'])]
lamps=[s for s in lamps if not small_squares.near_pad(*s[:2]) and not kamyshlinskaya.post_instead(*s[:2]) and not lyzhnaya_homes.post_instead(*s[:2])]
lamps=[s for s in lamps if not (341<s[0]<373 and -210<s[1]<-168)]
for x,z,dx,dz in [rotunda_walk.SEATS[0],rotunda_walk.SEATS[2],*hill_pad.BENCHES]:
    bench.append(dict(name="",x=x,z=z,dx=dx,dz=dz,view=0))
lamps=[s for s in lamps if not forest_pond.limits(s[0],s[1])]
bench=[s for s in bench if not forest_pond.limits(s['x'],s['z'])]
park_family.fittings(bench,lamps)
park_west.fittings(bench,lamps)
park_ridge.fittings(bench,lamps)
estrada.fittings(bench,lamps)
lamps=[q for q in lamps if not photo_sovetskaya.clear_sight(complex(q[0],q[1]))
       and not photo_vahitova.clear_sight(complex(q[0],q[1]))]
lamps=dobrolyubova.lamps(photo_gorky_street.gorky_carriageway.lamps(lamps))
lamps=[s for s in lamps if lower_lake.free(*s[:2]) and south_shore.free(*s[:2]) and vremya_square.free(*s[:2])]
bench=[s for s in bench if lower_lake.free(s['x'],s['z']) and south_shore.free(s['x'],s['z'])]
# Keep the grassy crest above the north bend empty. The seat below is
# placed with the lower promenade lamps in game/lower_shore.gd.
bench=[s for s in bench if math.hypot(s['x']-598.78,s['z']+68.38)>1.5]
bench=[s for s in bench if lyzhnaya_homes.edge_free(s['x'],s['z'])]
lamps=stadionny.lamps(stadionnaya.lamps([s for s in lamps if not lyzhnaya_homes.path_lamp(s)]))
for s_ in spots + bench:
    s_["y"] = round(float(ht(s_["x"], s_["z"])), 2)
    s_["dx"] = round(s_["dx"], 3)
    s_["dz"] = round(s_["dz"], 3)
for b in bl:
    b.pop("area")

sovetskaya_homes.release(bl)
photo_gorky_street.gorky_carriageway.moryakova.finish(bl)
photo_gorky_street.gorky_carriageway.north_side.finish(bl)
json.dump(
    dict(
        lesoparkovaya=lesoparkovaya.furniture(),
        rows=dict(sovetskaya=sovetskaya_homes.furniture(),agadullina=agadullina.furniture(),bondarenko=bondarenko.furniture(),**profsoyuz_homes.furniture(),**sportivnaya_homes.furniture(),**druzhby_homes.furniture(),**korchagina.furniture(),northeast=northeast_lanes.furniture()),
        x0=X0, z0=Z0, w=W, h=H, step=STEP, nx=NX, nz=NZ,
        houses=bl, water=wl, western=dict(rim=western.QUAY,dock=western.DECK,coves=western.COVES), jumps=lyzhnaya.JUMPS, spots=spots, benches=bench, lamps=lamps,
        steps=steps, osipenko=linden, corner_stair=corner_stair, quay=photo_shore.quay().round(3).tolist(), lower_shore=lower_lake.model(), south_shore=south_shore.MODEL, ikhlas=ikhlas_yard.MODEL,
        park={**gorky.trails(roads,lamps,bench,ht,way,X0,Z0), 'curbs':park_curbs+family_curbs, 'spring':cool_spring.FULL},
        shkolnaya=shkolnaya.furniture(),
        kamyshlinskaya=kamyshlinskaya.furniture(),
        lyzhnaya=lyzhnaya_homes.furniture(),
        suvorova=suvorova.furniture(),
        stadionnaya=stadionnaya.furniture(),
        market_lanes=market_lanes.furniture(),
        vremya=vremya_square.furniture(),
        stadionny=stadionny.furniture(),
        west_lanes=west_lanes.furniture(),
        alley_grass=alley_grass
    ),
    open(D / "world.json", "w", encoding="utf8"),
    ensure_ascii=False,
)
print(
    f"{time.time() - T0:.1f}s height {hgt.min():.0f}..{hgt.max():.0f}, "
    f"trees {len(tr)} {Counter(tr[:, 3].astype(int))}, "
    f"houses {Counter(b['kind'] for b in bl)}, benches {len(bench)}, lamps {len(lamps)}, garages {len(osipenko.GARAGES)}"
)
print([(s_["name"], s_["y"]) for s_ in spots])
