"""Verkhnyaya, Rabochaya and Nagornaya: private houses, yards and lanes.

Roofs, outbuildings, fences lines, crowns and dug beds are measured on the
overhead picture. Verkhnyaya and Rabochaya run side by side, so their rows are
kept in one frame: s metres along the lanes from Bazarny pereulok, d metres
across, growing towards Rabochaya. Panoramas of May 2025 show the crossing with
Vysokovoltnaya, the south ends at Chaikovskogo and Nagornaya (SEEN, WORLD,
CORNER). Every other wall, window and fence is an estimate.

Outer map only. tools/build_city.py calls foundations, lanes, wild, revise and
outer_trees; the game set goes out with the rows of tools/northeast_lanes.py.
"""
import base64
import json
import math
import zlib
from pathlib import Path
import numpy as np

A = np.array([2294.24,500.92])
U = np.array([-.5499,.8352])
N = np.array([.8352,.5499])
# Axes of the city plan and the middle of the same lanes on the picture.
AXES = dict(
    V=[(2294.24,500.92),(2239.58,586.47),(2175.72,684.54),(2134.66,741.49),(2008.74,934.9),(1890.69,1114.21),(1830.44,1205.6),(1822.63,1231.1)],
    R=[(2357.19,536.6),(2258.65,692.01),(2195.76,784.49),(2073.84,974.13),(1957.18,1156.97),(1907.94,1235.97),(1901.02,1240.79),(1892.74,1248.51)],
    N=[(1666.75,-29.2),(1691.54,-30.88),(1726.32,-42.86),(1759.59,-54.7),(1803.47,-70.32),(1918.85,-111.97),(1945.14,-123.14),(1955.98,-129.93),
       (1973.51,-140.9),(1989.23,-151.91),(2020.13,-173.57),(2049.56,-194.78),(2078.88,-220.74),(2151.9,-289.88),(2172.12,-310.57),(2225.6,-368.31),(2246.,-391.95)])
SEENAT = dict(V=([0,100,200,280,300,320,345,370,420,500,600,740,800,860],[-4,-4,-3.2,-5.5,-10.5,-8,-6,-5,-4.2,-3.5,-2,-2,-4,-4]),
              R=([0,100,200,290,310,400,500,600,700,800,860],[67,68.5,69,70,71,73,74.5,75.5,77,79,79]))
_plan = {k:np.array([((np.array(p)-A)@U,(np.array(p)-A)@N) for p in AXES[k]]) for k in "VR"}


def road(key, s):
    return float(np.interp(s,_plan[key][:,0],_plan[key][:,1]))


def pos(s, d):
    """World place of a point of the picture, kept at its distance from the lane."""
    a = d-np.interp(s,*SEENAT["V"])
    b = np.interp(s,*SEENAT["R"])-d
    k = np.clip(a/(a+b),0,1)
    q = d+(road("V",s)-np.interp(s,*SEENAT["V"]))*(1-k)+(road("R",s)-np.interp(s,*SEENAT["R"]))*k
    p = A+U*s+N*q
    return round(float(p[0]),2),round(float(p[1]),2)


BLOCKS = ((2.,276.),(304.,516.),(527.,731.),(742.,842.))
# Rows of houses: s, d, width along the lane, depth, roof, colour of the sheets
# and what the panoramas or the picture add. Roof: a ridge along the lane,
# c across it, h hipped.
HOUSES = dict(
    # Verkhnyaya, even side.
    VW=[(24,-25,8,12,"c","b9c1bd"),(61,-25,14,11,"a","5f564f"),(89,-21,13,14,"c","aab8b0"),(107,-21,14,13,"a","8b8c7c"),(129,-20.5,14,14,"c","5468b8"),
        (145.5,-20.5,10,14,"c","c9ccca"),(167,-21,10.5,13.5,"c","c4c8c6"),(186,-21,13,14,"c","b8474a"),(204,-22,14,11,"a","4a3f3a"),(222,-21,14,14,"c","5aa892"),
        (260,-18,10,11,"h","a59b80",dict(wall="b9ab8d",fabric="brickw",eaves=5.8,rise=1.9,stack=0)),
        (324.5,-21.5,12,9.5,"a","453b38",dict(wall="8d6d55",fabric="brickw",cross=1)),(355.5,-15.5,15,11,"a","c6cac8"),(369.5,-21,13,14,"c","2e8fa8"),(387.5,-21,14,13,"c","c04b53"),(407,-21,8.5,10,"a","b4605f"),
        (424,-27,13,13,"c","cf4340"),(442.5,-20,9.5,12.5,"c","a3a08a"),(461,-20,13,14,"a","8c6964"),(484.5,-27,11,11,"a","8b9898"),(504.5,-21,11.5,14,"c","bd7a77"),
        (543.5,-20,12,14,"c","a9b4b5"),(562.5,-19.5,11,13,"c","48a572"),(576.5,-20,11,13,"c","b5bcb8"),(600,-18,15,11,"a","93a6ab"),(620.5,-21,8.5,15,"c","cfd3d3"),
        (639,-20,14,13.5,"a","95a5a1"),(653.8,-17.5,13.5,12,"h","277f98"),(678,-20,12,12,"c","7d6763"),(697,-21,10.5,12.5,"c","969283"),(716.5,-20,12,13.5,"c","9faaac")],
    # Verkhnyaya, odd side.
    VE=[(7.5,13,6.5,14,"c","aca28f"),(23,21,13.5,13,"c","b6555a"),(45.5,21.5,8.5,13,"c","b3a998"),(62.5,22,12.5,15,"c","b3bdba"),(82.5,14.5,14.5,11.5,"a","a5b3b3"),(102.5,15,14.5,13,"a","b0282c"),
        (119,15,9,10,"a","84766f"),(136,16,13.5,13,"a","a5b2b3"),(160,20.5,7.5,14,"c","85746b"),(180,20.5,10,12,"c","8f7863"),(201,18.5,12,11,"a","9ba8a8"),(220.5,20.5,10,10,"a","978c80"),(240.5,20.5,13.5,11,"a","aaa399"),
        (343.5,20.5,14,13,"h","2f6ea8"),(361.5,21,14,16,"c","d8c132"),(390.5,18,8,12,"c","a49c8d"),(405.5,14.5,15,12,"a","7790a0"),(427,18.5,8.5,11,"c","918876"),(439,16.5,9,14.5,"c","bcc4c4"),
        (460,17,15,13,"h","c23f3e"),(488,18,13,14,"c","968672"),(507,18.5,13,14,"c","b9c1be"),
        (538,18.5,12,15,"c","80716b"),(556.5,18.5,11,12.5,"a","b3353a"),(580,19,9,11,"c","aea898"),(601,17,11,11,"a","8f7e6f"),(619,19.5,11,13.5,"a","84999c"),(638,14.5,16.5,11,"a","879a9d"),(661,22,8.5,14,"c","d2d4d3"),
        (675,19,9.5,11,"c","cfc7bf"),(694,19.5,10,14,"c","887c73"),(713,21,10,10,"a","a4bcba"),
        (748,23,13.5,14,"a","2d7d76"),(773,23,10,14,"c","cbd0cd"),(794.5,20.5,17,10,"a","84989d"),(814,22,11,14,"c","bcafa3"),(835,22,12,12,"a","b7bebf",dict(wall="4f7d78",fabric="planks",eaves=2.7))],
    # Rabochaya, even side.
    RW=[(9,49,10,14,"c","a3998a"),(39.5,52,13,13,"c","b1b7b5"),(55.5,53,9.5,11,"a","7e664f"),(80,53,12,14,"c","988a82"),(96.5,53,14.5,13,"c","389673"),(116,53,16,16,"h","45854a",dict(eaves=5.2)),(140,54,7.5,12,"c","8c9b9a"),
        (156,52.5,12.5,16,"c","b3bbb8"),(173,54,14.5,15,"c","45935c"),(193,54,11,11.5,"a","1f688a"),(216,53.5,11.5,13,"c","748f90"),(235,52,9.5,13,"c","b34543"),
        (266,51,14,8.5,"a","8f8169",dict(wall="a58447",fabric="planks",eaves=2.7,rise=3.1)),
        (319,53.5,12.5,14.5,"c","2a6656",dict(wall="b4b7b9",fabric="siding_wall",eaves=2.9,rise=4.2,gablet=1)),(337,53,15.5,14.5,"h","5a4a3c"),(370,59,12,15.5,"a","a3aba7"),(388,57.5,11,15.5,"c","8e7d79"),(404,56,7.5,10,"c","988d7e"),(429,60,10,13.5,"c","9a8c8a"),
        (445.5,55.5,10.5,14,"c","3a74b8"),(467,56,10,12,"c","b5b5a8"),(486,55,14.5,13.5,"h","27318a"),(506,55.5,13,13,"a","1f6a6d"),
        (538,62,12,16,"c","c64a43",dict(eaves=5.2)),(558,59.5,17,16.5,"h","ac3035",dict(eaves=5.4)),(582,60.5,9,11.5,"c","a29a8e"),(603,60,9,12,"c","aaa597"),(618,58,8,11,"c","8f877c"),(638,60,12,15,"c","a9b1b1"),(661,60,10.5,12,"c","857b64"),
        (675,65,11.5,14.5,"c","74624f"),(693.5,62,9,17,"c","b4b6b2"),(716.5,64,17.5,15.5,"h","55413d"),
        (750,62,15,10,"a","7d9593"),(772,62.5,14,10,"a","7e9a98"),(795.5,62.5,14,15,"a","5b3f3c",dict(wall="d9c99a",fabric="siding_wall",eaves=4.6,rise=4.2,verge="e6dfc8")),(813.5,63,13,14,"a","5f4340",dict(wall="d9c99a",fabric="siding_wall",eaves=3.,rise=3.9,verge="e6dfc8"))],
    # Rabochaya, odd side. Past Vysokovoltnaya it is the backs of Svobody.
    RE=[(10,90.4,12,11,"a","635248"),(33,90.5,10,12,"c","988a82"),(68,90,18,17,"c","3c93c2",dict(eaves=5.2)),(91,93,8,12,"c","d0d1cf"),(112.5,93,13.5,12,"h","23277a"),(137,88.5,12,11,"a","c5c2bd"),(155.5,92,11,14,"c","d04b46"),(176.5,89.5,10.5,12.5,"c","a7a8ab"),
        (195,91,9.5,13,"c","9b9886"),(219.5,90,11,13,"c","ccd0ce"),(237,91,10.5,14,"c","8d9da2",dict(wall="3f7fc0",fabric="planks",trim="f0f0ea",verge="f0f0ea",eaves=2.9,rise=3.))])
IDS = dict(VW="31502017 31502015 31502009 31502008 31502004 +1 31502000 31501999 31501995 31501993 31501987 31476497 31476496 31476495 31476493 31476492 31476491 31476490 31476489 31476488 31476487 "
              "31475204 31475205 31475206 31475208 31475211 31475213 31475215 31475217 31475219 31475221",
           VE="31502018 31502021 31502022 31502027 31502033 31502037 31502038 31502039 31502041 31502043 31502047 31502050 31502052 31476475 31476476 31476477 31476478 31476479 31476480 31476481 31476483 31476486 "
              "31475203 31475202 31475201 31475200 31475197 31475196 31475195 31475194 31475193 31475192 31475173 31475172 31475171 31475168 31475166",
           RW="31502055 31502059 31502060 31502061 31502064 31502066 31502067 31502068 31502069 31502075 31502078 31502082 31502084 31476459 31476460 31476461 31476463 31476464 31476465 31476466 31476468 31476469 31476471 "
              "31475610 31475608 31475607 31475605 31475611 31475613 31475614 31475615 31475616 31475618 31475174 31475175 31475176 31475177",
           RE="31502111 31502109 31502106 31502104 31502097 31502096 31502095 31502094 31502090 +2 31502089")
# Number 25 of Verkhnyaya is a garden on the picture and on ks_s1021h31476474,
# 31502108 of Rabochaya a yard between two houses.
DROP = {31476474,31502108}
# Outbuildings: s, d, along, across, colour of the roof; glass is a greenhouse.
SHEDS = [(76,-15.5,9,7,"8d8078"),(159,-14,8,6,"b9b2a3"),(265.5,-31,2.6,8,"glass"),(345,-19,5,12,"a69a8a"),(394,-14.5,5.5,5,"b0474a"),(497,-20.5,3,9,"a3393d"),(531,-15,7,8,"8f9a9c"),(588,-21.5,5.5,9,"c9cccb"),
         (665.5,-15.5,7.5,8,"3a93a4"),(687,-15,5,5,"853634"),(20,10.5,8,7,"3b6fae"),(32.5,12,6,7,"8f8a86"),(73,14,3.4,8,"9da6a6"),(147,14,5,8,"b2b6b4"),(153,22.5,4.5,9,"6a808d"),(189,11.5,11,5,"aab1b1"),(178,11,7,5,"967e69"),
         (209.8,14,8,10,"a3abac"),(254.5,16,10,12,"8a6f55"),(272,22.5,3,8,"glass"),(356.5,9.5,6,5.5,"cbb52f"),(387,8,6,6,"a7adab"),(396,33,4,3.4,"8f9a9a"),(455.5,32,7,11,"b84442"),(567,13,6,7,"a3abaa"),(685,14.5,6,9,"a5aca9"),
         (721.5,30.5,5,7,"5cb6bd"),(724.5,16,10,12,"b8b2a6"),(744,35.5,4.6,5,"377d95"),(789,10.6,12,7,"8fa1a1"),(825.5,13,5.6,7,"978d80"),
         (15.5,51,4,9,"b54640"),(72,40,6,9,"bcb8b0"),(125.5,40,4.6,7,"b9bdbd"),(88,34.5,14,4,"98a2a2"),(120,35.5,8,4,"9aa09e"),(145,37,8,6,"8f8b84"),(166,36,8,5,"2f6f92"),(176,37,8,4.6,"9fa7a4"),(191,35.5,10,4,"6d8590"),(210,40,5.4,6.5,"94a5a7"),
         (227,39,3.2,10,"glass"),(205.5,58.5,6,5,"b1b1ac"),(265,40.5,9,4.6,"8d8477"),(316,38,9,4,"93a09f"),(341,37,8,5,"2c61a0"),(355,41,9,8,"9da3a2"),(376,38,6,3.4,"a3a8a8"),(392,36,5,4,"6d8490"),(410,37,8,3.6,"8b9c9c"),
         (441,42.5,8,9,"a88a76"),(479,38,12,5.4,"3a50a0"),(531,35,8,5,"93a3a4"),(546,35,8,4,"9ba7a8"),(558,41,18,6,"b8322f"),(606,36,5,7,"304a80"),(625,37,7,7,"a8adac"),(697,34,8,3.4,"aaa79c"),(702.5,58,7.2,12,"4db5a5"),
         (746,46,8,8,"a9a294"),(764,42,8,5,"6b7680"),(766,53.5,4.6,6,"9ea6a5"),(800,42,15,4,"8d857b"),(806,52.5,4,4,"9ca6a4"),(816,46.5,7,3.4,"7f8f9c"),(822,53.5,2.8,7,"glass"),(759.3,67.5,3.2,8,"6056a0"),
         (4.5,82.5,4.5,8,"a5aaa7"),(125,84.5,6,10,"abb0ae"),(262.5,81,5.4,5,"a9b2b1"),(231,82,9,5.4,"bbbfbd"),
         (353,87.5,8,6,"a79c8b"),(378,87.5,10,4.6,"9ba7a3"),(389,87.5,5,7,"86989b"),(401,87.5,13,5,"b39e8b"),(417,87.5,7,5,"559797"),(426,88,8,7,"749c9b"),(435,88,8,8,"90a7a5"),(451,87.5,18,7,"92a2a2"),(474,87.5,13,6,"869898"),(488.5,88,6,7,"9aa6a3"),
         (497,88,8,8,"b0947f"),(508.5,86,9,6,"a7aeae"),(529,87,9,6,"9fa9a9"),(546,88,5,6,"a2abab"),(584,90,6,7,"9b3b3b"),(592,90,7,6,"98a4a8"),(604,90,11,5,"80705f"),(624,91,8,6,"b5b9b6"),(640,91,14,3.4,"94a4a4"),(666,93,6,5.4,"ab3a37"),(677,92,11,5.4,"82766d"),
         (745,95,7,5,"8d857a"),(774,96,9,6,"b8bcba"),(787,94.5,8,5,"8fa2a4"),(795.5,95,6,4.6,"4d4c4a")]
# Garages with doors to the lane: s, d of the front, width, depth, height, wall, cloth, door, roof.
BOXES = [(88.5,64.,8,8.5,2.9,"a7a69f","brickw","6d6a66","a6a6a3"),(145.5,63.,6.5,8,2.7,"9a7b66","brickw","5c6f7c","8f9f9f"),(250.5,61.5,4.4,4.6,2.3,"a88c4c","planks","8a6f3c","b0955a"),(418.5,69.,6.6,8.5,2.8,"b5ad9c","brickw","4c6a80","a5abaa"),
         (455,67.,5.6,6.5,2.6,"a5503f","brickw","7a3430","a3443f"),(476,66.5,5.6,6,2.5,"b9bdb9","plaster","5d8f8a","8ab4b0"),(612,70.,7.4,6.5,2.7,"a08066","brickw","5a4a40","8b7461"),(823.5,71.,6.4,7,2.9,"dedfdb","plaster","3f444a","8c9194"),
         (52.5,77.5,6.6,7.5,2.7,"b9b4a6","brickw","59707e","b2b5b1"),(148.5,77.,10,7.5,2.8,"a69c8c","brickw","4f5f58","a1a8a5"),(251.5,76.5,13,9,2.9,"8f5a4a","brickw","6d5c50","a6978a")]
YARDS = json.loads((Path(__file__).parent/"upper_yards.json").read_text()) if (Path(__file__).parent/"upper_yards.json").exists() else None
WALLS = (("b5ad9c","brickw"),("c0b8a6","brickw"),("9d6450","brickw"),("cbc3b0","plaster"),("aca593","brickw"),("cbbf9c","siding_wall"),("8d6f54","planks"),
         ("bbb4a2","brickw"),("a5aba4","siding_wall"),("8f5e4a","brickw"),("6b8d88","planks"),("c2b590","plaster"),("ad9b7e","siding_wall"),("7a8f6a","planks"),("6f87a0","planks"))
SHEETS = (("8f979a","5f6466"),("8f979a","5f6466"),("5f3e35","45322d"),("2f6350","2a4a40"),("a3a8a8","6a6d6d"),("3f5f8c","33476a"),("4d9a8c","35685e"),("7d3a36","4f2f2c"),("356b48","2c4a38"))
BOARDS = (("8b7f6e","6b6154"),("6f8f86","56685f"),("7d8f9c","5a6670"),("a19683","75695a"),("5f7d58","4a5a42"))
SOCLES = ("8d877c","7a756c","8f604c","71777a","9d978a")
TRIMS = ("e4e4df","e4e4df","dfe4e8","4a7ba6","5a9080","e6ddc0","6a4a36")
ALONG,OPPOSITE = math.atan2(U[1],U[0]),math.atan2(-U[1],-U[0])


def corners(r, grow=0.):
    x,z,w,d,a = r[:5]
    c,s = math.cos(a),math.sin(a)
    w,d = w*.5+grow,d*.5+grow
    return [(x+u*c-v*s,z+u*s+v*c) for u,v in ((-w,-d),(w,-d),(w,d),(-w,d))]


def _volume(i, rect, roof, top, more):
    rng = np.random.default_rng(abs(int(i))+5)
    _,_,w,d,_ = rect
    wall,fabric = WALLS[int(rng.integers(len(WALLS)))]
    wall,fabric = more.get("wall",wall),more.get("fabric",fabric)
    kind = {"a":"gable","c":"gableend","h":"hip"}.get(roof,roof)
    eaves = more.get("eaves",round(2.75+float(rng.uniform(0,.5)),2))
    span = w if kind in ("gableend","mansard") else d
    rise = more.get("rise",round(min(span*(.26 if kind=="hip" else .32),4.6)*float(rng.uniform(.82,1.12)),2))
    trim = more.get("trim",TRIMS[int(rng.integers(len(TRIMS)))] if fabric in ("planks","siding_wall") else TRIMS[int(rng.integers(3))])
    base = round(float(rng.uniform(.35,.6)),2)
    if "socle" in more:base = more["socle"][0]
    wide,high = round(float(rng.uniform(1.1,1.4)),2),round(float(rng.uniform(1.35,1.6)),2)
    # The head of a window stays under the eaves.
    high = max(1.,min(high,round((eaves if eaves<=4.4 else 9.)-base-.84,2)))
    levels = [base+.72]+([base+3.45] if eaves>4.4 else [])
    win = []
    for side,long_ in ((0,w),(1,d),(2,w),(3,d)):
        n = max(1,min(5,round(long_/(3.1 if side in (0,3) else 4.2))))
        # Houses known from above only: a few windows to the lane, one on a side.
        if "plain" in more:n = min(n,3) if side==0 else 1 if side!=2 else 0
        for k in range(n):
            if side==1 and k==n-1 and "plain" not in more:continue
            win += [[side,round(long_*((k+.5)/n-.5)*.92,2),y,wide,high] for y in levels]
    gable = {"gableend":(0,2),"mansard":(0,2),"gable":(1,3)}.get(kind,())
    if rise>2.5:win += [[side,0.,round(eaves+.4,2),1.05,min(1.25,round(rise*.36,2))] for side in gable]
    v = dict(rect=[round(float(q),3) for q in rect],lite=1,eaves=eaves,rise=rise,roof=kind,wall=wall,fabric=fabric,top=top,verge=more.get("verge","d5d3ca" if rng.random()<.5 else "6a645c"),
             trim=trim,socle=[base,SOCLES[int(rng.integers(len(SOCLES)))]],win=win,door=[1,round(d*.5*(1-1/max(1,round(d/4.2)))*.92,2),("5b3b2e","6b5a4b","d2d5d2","3f5a52","54707e")[int(rng.integers(5))]],open=[])
    if more.get("stack",1) and rng.random()<.8:v["flue"] = [round(w*float(rng.uniform(-.2,.2)),2),round(-d*float(rng.uniform(.04,.16)),2),("9c5a45","a59d92","8a4a38","7d8284")[int(rng.integers(4))]]
    if "win" in more:v["win"] = more["win"]
    # A door in the middle of the front without steps.
    if "entry" in more:v["door"],v["plain"] = [0,0.,more["entry"]],1
    if "gable" in more:v["gable"] = more["gable"]
    for key in ("cross","gablet","garage","corners","vivid","slab","slant","plain"):
        if key in more:v[key] = 1
    if "socle" in more:v["socle"] = more["socle"]
    if "door" in more:v["door"] = more["door"]
    if isinstance(more.get("flue"),list):v["flue"] = more["flue"]
    elif "flue" in more:v["flue"] = [round(-w*.1,2),round(-d*.05,2),more["flue"]]
    return v


def _homes():
    out,loose = {},[]
    for row,rows in HOUSES.items():
        ids = IDS[row].split()
        if len(ids)!=len(rows):raise ValueError((row,len(ids),len(rows)))
        for i,(s,d,w,q,roof,top,*more) in zip(ids,rows):
            x,z = pos(s,d)
            front = OPPOSITE if row in ("VW","RW") else ALONG
            v = _volume(int(i) if i[0]!="+" else 900+s,[x,z,w,q,front],roof,top,more[0] if more else {})
            v["row"],v["s"] = row,s
            if i[0]=="+":loose.append(v)
            else:out[int(i)] = [v]
    for i,(rect,roof,top,more) in WORLD.items():out[i] = [_volume(i,rect,roof,top,more)]
    return out,loose


# Nagornaya: x, z, width, depth, angle of the front. The log house 21 and the
# block house with the blue gable are on ks_s1065h1436225810 and ks_s1065b.
_n = lambda x,z,w,d,a,roof,top,**more:([x,z,w,d,a],roof,top,more)
WORLD = {
    -400029:_n(1945.5,-172.,13.,11.,.93,"a","b3a99b"),-400030:_n(1978.,-170.5,15.,12.,-.6,"a","aab5b7"),-400032:_n(2001.5,-181.5,14.5,11.5,-.6,"c","a8a39c"),
    -400034:_n(2016.5,-198.5,12.5,11.,-.6,"a","cdc6c0"),-400035:_n(2033.,-208.,11.,15.5,-.6,"c","b0665f"),-400031:_n(1988.6,-129.,14.,11.,2.54,"a","748d90"),
    -400033:_n(2006.,-143.,16.,13.,2.54,"a","b5b4b0"),-400037:_n(2107.6,-224.5,13.,10.5,2.54,"a","90a2a6"),
    -400036:_n(2076.6,-246.5,17.,13.,-.7,"a","a9b2b2"),-400024:_n(2143.2,-308.8,24.8,13.,-.728,"a","37322f",wall="7d3a2c",fabric="brickw",eaves=7.5,rise=4.4,socle=[3.1,"dcc08e"],verge="2b2627",trim="dcdcd6",stack=0,door=[1,-2.,"3a2a24"],
        win=[[0,round(9.7-2.9*k,2),4.45,.95,1.05] for k in range(8)]+[[0,7.9,1.75,.7,.5],[0,6.4,1.75,.7,.5],[1,-.6,8.9,.6,.8],[2,-7.,4.4,1.1,1.2],[2,0.,4.4,1.1,1.2],[2,7.,4.4,1.1,1.2],[3,-2.6,4.4,1.1,1.2],[3,2.6,4.4,1.1,1.2]]),
    -400038:_n(2182.,-298.,13.,11.5,2.42,"a","47a189"),-300855:_n(2235.,-359.5,15.,14.,2.42,"a","3a45a0",eaves=4.8),-400041:_n(2250.4,-347.4,12.6,9.6,2.42,"a","b1b6b4"),
    1436225810:_n(2106.3,-258.6,8.,6.4,-.75,"c","6c6656",wall="756d60",fabric="planks",eaves=2.7,rise=2.7,verge="6a6152",trim="a39d90",stack=0,
        win=[[0,-1.5,1.05,.72,1.02],[0,1.3,1.05,.72,1.02],[2,0.,1.05,.7,1.],[3,-1.9,1.1,.62,.8]])}
# Lean-to of boards on its yard side, the earth drive beside it.
ANNEX = [2106.3,-258.6,-.75,-5.3,1.2,2.6,3.2,2.15]
EARTH = [[(2101.6,-243.6),(2099.4,-250.),(2096.2,-258.),(2091.8,-266.),(2086.,-274.)]]
SITES,LOOSE = _homes()
NAG_BARNS = [[1953.5,-157.5,7.,15.,-.6,"9ca5a5","shed"],[1976.,-128.5,7.5,7.5,-.55,"929b9b","shed"],[2015.2,-186.,7.5,7.,-.6,"929d9d","shed"],[2028.5,-160.2,22.,4.6,-.6,"4d4b48","shed"],[2046.,-213.5,11.,5.6,-.75,"ae4340","shed"],
             [2094.6,-226.8,7.,7.5,-.75,"b34f45","shed"],[2234.,-337.,13.,8.,-.75,"bcc2bf","shed"],[2178.,-337.5,12.,6.,-.75,"3548a0","shed"]]
# Row of lock-ups beside the log house and the shell of blocks with the blue gable.
NAG_BOXES = [dict(rect=[2121.5,-275.6,18.,6.,-.77],h=2.6,wall="8f8374",fabric="brickw",door="6e6455",top="8d8a80",kind="shed",bays=5),
             # Garage of patterned brick on the corner of Vysokovoltnaya (atmos_s1082_b8).
             dict(rect=[*pos(270.6,88.6),8.6,8.6,.5823],h=2.9,wall="7f4236",fabric="brickw",door="d6cba8",top="8f9999",kind="flat",bays=1,rhomb=1)]
SHELL = [2186.7,-313.5,8.6,17.,-2.31]
# Red fence of the oil workers' yard, half a metre between its panels, above a
# bank held by foundation blocks (ks_s1065h88734731, ks_s1065, ks_s1065a).
YARD = [(1827.,-90.4),(1850.,-98.4),(1878.,-108.6),(1906.,-120.4),(1924.,-128.4),(1935.,-135.2)]
BLOCKWALL = [[(1671.,-37.4),(1691.,-39.6),(1712.,-46.6),(1733.,-54.),(1746.,-58.4),(1758.,-62.2)],[(1822.,-83.4),(1836.,-88.4),(1850.,-93.6),(1861.,-97.8)]]
RIG = [1825.,-119.5,1835.6,-116.4,13.2]
GATES_BLUE = [2194.4,-321.8,.748,5.4]

# Ends of the blocks, seen from the crossings: points s, d.
CORNER = [([(275.6,8.),(275.6,34.),(275.6,61.)],"sheet",1.75,"8f989c","686d70"),
          ([(272.,-10.6),(272.,-29.)],"sheet",1.5,"6f8cb4","5d6f88"),
          ([(307.,6.),(307.,35.)],"picket",1.2,"6d6459","5a5148"),
          ([(309.,44.),(309.,62.6)],"sheet",1.7,"8f989c","686d70"),
          ([(275.4,77.),(275.4,85.)],"picket",1.25,"2f7f4c","dedfda"),([(275.4,93.4),(275.4,98.)],"sheet",1.9,"2d8a4a","2f6b45"),
          ([(515.5,6.),(515.5,34.)],"sheet",1.6,"8b7f6e","6b6154"),([(515.5,37.),(515.5,64.)],"sheet",1.6,"8f979a","5f6466"),
          ([(528.,6.),(528.,34.)],"sheet",1.6,"7d3a36","4f2f2c"),([(528.,37.),(528.,68.)],"picket",1.2,"8b7f6e","6b6154"),
          ([(730.5,7.),(730.5,34.)],"sheet",1.6,"8f979a","5f6466"),([(730.5,37.),(730.5,54.)],"sheet",1.6,"5f3e35","45322d"),
          ([(741.5,7.),(741.5,54.)],"sheet",1.6,"8f979a","5f6466"),
          ([(842.,8.),(842.,21.)],"sheet",1.7,"9aa1a3","686d70"),([(836.,45.),(836.,56.)],"sheet",1.3,"6f4334","4f3228"),([(838.,56.),(838.,74.5)],"sheet",1.6,"8f979a","6d5a48")]
FRONT = dict(VW=lambda s:-10.7,VE=lambda s:6.6 if s<735 else 7.4,RW=lambda s:61.6 if s<300 else 64.6 if s<520 else 69.2 if s<735 else 72.4,
             RE=lambda s:76.6 if s<300 else 82.6 if s<580 else 84.6 if s<735 else 88.)
# Plots of the panoramas: colour, posts, kind, height of the front fence.
SEEN = {("VW",260):("6f8cb4","5d6f88","sheet",1.5),("VW",324.5):("6b6157","554d45","picket",1.2),("RW",319):("1f4c42","24433b","sheet",1.9),("RW",337):("1f4c42","24433b","sheet",1.7),
        ("RW",266):("8f989c","686d70","sheet",1.75),("RW",813.5):("8f979a","6d5a48","sheet",1.6),("RW",795.5):("5f3e35","45322d","sheet",1.7),("VE",835):("9aa1a3","686d70","sheet",1.7)}
POLES = [[280.5,-37],[279.4,7.],[283.6,55.5],[281.6,92.]]
SMALL = [[281.7,13.],[281.8,44.5],[281.5,79.],[280.8,85.]]
# White brick pillars of the low green fence on the corner; the white ones of Svobody 2 stand in tools/private_svoboda_north.py.
PILLARS = [76.9,79.7,82.4,85.1]


# Houses of Svobody behind the plots, as they stand in the map: x, z, angle.
NEIGHBOURS = [(1962.8,1181.7,3.7),(1953.7,1196.4,.5),(1941.5,1216.2,.5),(2003.8,1120.7,.6),(2025.3,1088.5,3.7),(2034.1,1075.8,3.7),(2044.5,1060.5,3.7),(2057.2,1042.4,3.7)]


class _Cut:
    """Obstacles for fences, trees and grass."""
    def __init__(self):
        from shapely import Polygon,unary_union,LineString
        self.homes = unary_union([Polygon(corners(v["rect"])) for g in SITES.values() for v in g]+[Polygon(corners(v["rect"])) for v in LOOSE]+[Polygon(corners(SHELL))])
        self.boxes = [dict(rect=[*pos(s,d+(depth*.5 if d>74 else -depth*.5)),w,depth,ALONG if d>74 else OPPOSITE],h=h,wall=wall,fabric=fabric,door=door,top=top,kind="flat",bays=2 if w>9 else 1) for s,d,w,depth,h,wall,fabric,door,top in BOXES]
        barns = []
        self.area = unary_union([self.homes]+[Polygon(corners(b["rect"])) for b in self.boxes+NAG_BOXES])
        behind = unary_union([Polygon(corners((x,z,10.8,10.2,a),.6)) for x,z,a in NEIGHBOURS])
        for s,d,w,q,top in SHEDS:
            r = [*pos(s,d),w,q,round(ALONG,4),top if top!="glass" else "ccd6d0","glass" if top=="glass" else "shed"]
            if Polygon(corners(r)).buffer(-.35).intersects(self.area.union(behind)):
                continue
            barns.append(r)
        self.barns = barns+NAG_BARNS
        self.area = unary_union([self.area]+[Polygon(corners(r)) for r in self.barns])
        self.lanes = unary_union([LineString(AXES[k]) for k in AXES])
        self.cross = unary_union([LineString([pos(s,d) for d in (-45.,120.)]) for s in (289.5,521.5,736.5)])

    def free(self, points, gap=.2):
        from shapely import contains_xy
        q = np.asarray(points,float)
        g = self.__dict__.setdefault("grown",{})
        if gap not in g:g[gap] = self.area.buffer(gap)
        return ~contains_xy(g[gap],q[:,0],q[:,1])


CUT = _Cut()


def _runs(line, kind, h, c, post, gap=2.6, spare=.15):
    """Pieces of a fence that touch neither a house nor an outbuilding."""
    q = []
    for a,b in zip(line,line[1:]):
        n = max(1,round(math.dist(a,b)/.65))
        q += [(a[0]+(b[0]-a[0])*k/n,a[1]+(b[1]-a[1])*k/n) for k in range(n)]
    q.append(line[-1])
    ok,out,run = CUT.free(q,spare),[],[]
    for p,free in zip(q,ok):
        if free:run.append(p)
        if (not free or p is q[-1]) and run:
            if math.dist(run[0],run[-1])>1.1:
                step = max(1,round(gap/.65))
                keep = run[::step]
                if math.dist(keep[-1],run[-1])>.9:keep.append(run[-1])
                elif len(keep)>1:keep[-1] = run[-1]
                out.append([kind,h,c,post,[round(float(v),2) for w in keep for v in w]])
            run = []
    return out


def _fences():
    fences,gates,drives,plots = [],[],[],[]
    line = lambda pts:[pos(*p) for p in pts]
    for row in HOUSES:
        front,side = FRONT[row],1 if row in ("VE","RE") else -1
        for b0,b1 in BLOCKS:
            homes = sorted((r[0],r[2],r[1],r[3]) for r in HOUSES[row] if b0<r[0]<b1)
            if not homes:
                if row=="RE":
                    # Backs of the plots of Svobody.
                    rng,s = np.random.default_rng(int(b0)+77),b0+4.
                    while s<min(b1,806.)-6:
                        e = min(s+float(rng.uniform(15,23)),min(b1,806.))
                        c,post = SHEETS[int(rng.integers(len(SHEETS)))] if rng.random()<.6 else BOARDS[int(rng.integers(len(BOARDS)))]
                        fences += _runs(line([(t,front(t)) for t in np.linspace(s,e,5)]),"sheet" if rng.random()<.7 else "picket",1.55,c,post)
                        s = e
                continue
            if row=="VW" and b0==304.:b0 = 313.
            if row=="VE" and b0==304.:b0 = 307.
            if row=="RW" and b0==304.:b0 = 309.
            for k,(s,w,d,q) in enumerate(homes):
                lo = b0 if k==0 else (homes[k-1][0]+homes[k-1][1]*.5+s-w*.5)*.5
                hi = b1 if k+1==len(homes) else (s+w*.5+homes[k+1][0]-homes[k+1][1]*.5)*.5
                if row=="RW" and b0==742.:hi = min(hi,838.)
                rng = np.random.default_rng(int(s*10)+len(row)*7+ord(row[0]))
                if (row,s) in SEEN:c,post,kind,h = SEEN[row,s]
                elif rng.random()<.7:c,post = SHEETS[int(rng.integers(len(SHEETS)))];kind,h = "sheet",round(float(rng.uniform(1.6,1.95)),2)
                else:c,post = BOARDS[int(rng.integers(len(BOARDS)))];kind,h = "picket",round(float(rng.uniform(1.1,1.35)),2)
                # The gate opens into the wider gap beside the house.
                left,right = s-w*.5-lo,hi-s-w*.5
                g = lo+left*.5 if left>right else hi-right*.5
                gw = 3.2
                g = float(np.clip(g,lo+gw*.5+.25,hi-gw*.5-.25))
                x,z = pos(g,front(g))
                clear = CUT.free([pos(g+t,front(g)+side*u) for t in (-1.5,0,1.5) for u in (0,1.6)],.15).all()
                if clear and hi-lo>5.5:
                    gates.append(dict(x=x,z=z,a=round(ALONG if side>0 else OPPOSITE,4),w=gw,h=h if kind=="sheet" else 1.35,c=c,post=post))
                    drives.append((g,front(g),row))
                    parts = [(lo,g-gw*.5),(g+gw*.5,hi)]
                else:parts = [(lo,hi)]
                for a,b in parts:
                    if b-a>.6:fences += _runs(line([(t,front(t)) for t in np.linspace(a,b,max(2,int((b-a)/5)+2))]),kind,h,c,post)
                back = -38.5 if row=="VW" else 35.6 if row!="RE" else 99.5
                plots.append((row,s,lo,hi,front(s),back,int(rng.integers(1<<30))))
                low = min(h,1.5) if kind=="sheet" else 1.15
                if k+1<len(homes):fences += _runs(line([(hi,front(hi)+side*.1),(hi,(front(hi)+back)*.5),(hi,back)]),kind,low,c,post)
                if row!="RW":fences += _runs(line([(lo,back),((lo+hi)*.5,back),(hi,back)]),"picket" if kind=="picket" else "sheet",low,c,post)
    for pts,kind,h,c,post in CORNER:
        fences += _runs(line(pts),kind,h,c,post)
    # Nagornaya: low yards towards the road on both sides.
    for pts,kind,h,c,post in (
            ([(1957.,-150.5),(1966.5,-157.),(1984.,-161.)],"sheet",1.6,"8f979a","5f6466"),([(1992.,-168.),(2008.,-177.6),(2021.,-187.)],"picket",1.2,"6f8f86","56685f"),
            ([(2028.,-191.5),(2042.,-202.5),(2054.,-213.)],"sheet",1.7,"7d3a36","4f2f2c"),([(1970.,-126.),(1981.,-134.8),(1997.6,-146.6)],"sheet",1.6,"4d9a8c","35685e"),
            ([(2060.,-228.),(2072.,-234.)],"picket",1.2,"8b7f6e","6b6154"),([(2087.4,-243.2),(2093.6,-250.4),(2096.4,-257.4)],"picket",1.35,"5b554c","4c463e"),
            ([(2098.6,-233.),(2113.,-232.8)],"sheet",1.6,"8f979a","5f6466"),([(2166.,-291.),(2175.,-306.6)],"sheet",1.7,"356b48","2c4a38"),
            ([(2203.,-335.6),(2217.,-350.4),(2228.,-368.)],"sheet",1.8,"3f5f8c","33476a"),([(2152.,-319.6),(2160.,-327.)],"sheet",1.7,"5f3e35","45322d")):
        fences += _runs(pts,kind,h,c,post)
    return fences,gates,drives,plots


# Streets of the plan that cut the ends of the blocks: half of the road, points.
CROSSING = [(4.5,[(2115.3,405.54),(2226.83,465.98),(2294.24,500.92),(2357.19,536.6)]),
            (3.9,[(2404.1,567.74),(2237.93,808.7),(2121.21,1003.92),(2034.08,1128.75),(1972.55,1226.96)]),
            (3.9,[(2178.75,1043.33),(2121.21,1003.92),(2114.57,1001.46),(2073.84,974.13),(2008.74,934.9),(1944.37,896.06)]),
            (3.9,[(2020.75,-468.79),(2157.42,-325.77),(2172.12,-310.57)])]


def _open(fences, gates, drives):
    """No fence and no gate stands on a road, its own lane included."""
    from shapely import LineString,Point,unary_union
    roads = unary_union([LineString(q).buffer(r) for r,q in CROSSING]+[LineString(AXES["N"]).buffer(4.),
                        *(LineString([A+U*s+N*road(k,s) for s in np.arange(0.,846.,6.)]).buffer(3.6) for k in "VR")]
                        # Corner house of Svobody 2 that tools/private_svoboda_north.py draws at its real place.
                        +[LineString([(2226.6,779.4),(2238.2,779.4)]).buffer(8.)])
    out = []
    for *kind,line in fences:
        rest = LineString(np.array(line).reshape(-1,2))
        if rest.intersects(roads):
            rest = rest.difference(roads)
            for q in getattr(rest,"geoms",[rest]):
                if q.length>.8:out.append([*kind,[round(v,2) for p in q.coords for v in p]])
        else:out.append([*kind,line])
    keep = [k for k,g in enumerate(gates) if roads.distance(Point(g["x"],g["z"]))>.6]
    return out,[gates[k] for k in keep],[drives[k] for k in keep]


FENCES,GATES,DRIVES,PLOTS = _fences()
FENCES,GATES,DRIVES = _open(FENCES,GATES,DRIVES)


def _solid():
    """Points of every fence, gate and lane for trunks and grass."""
    from scipy.spatial import cKDTree
    pts = []
    for *_,line in FENCES:
        q = np.array(line).reshape(-1,2)
        for a,b in zip(q,q[1:]):
            n = max(1,math.ceil(math.dist(a,b)/.5))
            pts += [a+(b-a)*k/n for k in range(n+1)]
    return cKDTree(np.array(pts))


def _axis(keys="VR", step=.5):
    from scipy.spatial import cKDTree
    out = []
    for k in keys:
        q = np.array(AXES[k])
        for a,b in zip(q,q[1:]):
            n = max(1,math.ceil(math.dist(a,b)/step))
            out += [a+(b-a)*j/n for j in range(n)]
    return cKDTree(np.array(out))


FENCE_TREE,LANES,ROADS = _solid(),_axis(),_axis("VRN")


class ROAD:
    @staticmethod
    def _path(spare):return ROADS


def strip(points):
    q = np.asarray(points,float)-A
    return q@U,q@N


def bare(q):
    """No kerb stones along Verkhnyaya, Rabochaya and the south side of Nagornaya."""
    return bool(LANES.query((q.real,q.imag))[0]<4.8) or roadside(q)


NAGORNAYA = _axis("N")


def unlined(q):
    """Nagornaya and the crossings of Vysokovoltnaya have no lane marking on the panoramas."""
    s = float(strip(np.array([(q.real,q.imag)]))[0][0])
    return 268<s<318 and open_view(q.real,q.imag) or bool(NAGORNAYA.query((q.real,q.imag))[0]<4.)


def roadside(q):
    """Nagornaya: gravel and grass, neither kerb nor walk. Only the foot of the
    bank below the red fence has both, on the north side (ks_s1065)."""
    away,i = NAGORNAYA.query((q.real,q.imag))
    if away>9.:return False
    near_ = NAGORNAYA.data[i]
    return not (1846<q.real<1950 and (q.real-near_[0])*.55+(q.imag-near_[1])*.835<0)


def bank(terrain, x0, z0, step):
    """The yard of the oil workers lies on a steep bank above the blocks
    (ks_s1065h88734731): a metre and a half within four metres."""
    q = np.array(YARD)
    i0,i1 = int((1800-x0)//step),int((1960-x0)//step)+1
    j0,j1 = int((-190-z0)//step),int((-76-z0)//step)+1
    gz,gx = np.mgrid[j0:j1,i0:i1]*float(step)
    gx,gz = gx+x0,gz+z0
    line = np.interp(gx,q[:,0],q[:,1])
    up = (line-gz)*.94                      # metres behind the fence
    k = np.clip((up+4.2)/4.2,0,1)*np.clip((44.-up)/26.,0,1)*np.clip((gx-1812.)/14.,0,1)*np.clip((1946.-gx)/14.,0,1)
    terrain[j0:j1,i0:i1] += 1.7*k*k*(3-2*k)


def lamps(rows):
    """Without two street lamps that the panoramas of Nagornaya and Rabochaya do not show."""
    return [q for q in rows if min(math.dist(q[:2],p) for p in ((1749.3,-45.),(1894.55,1241.6),(239.53,2207.89),(251.02,2160.48),(-882.82,1909.93)))>1.5]


def open_view(x, z):
    """Lawns of the panoramas without street trees: the crossings with
    Vysokovoltnaya and the ends at Chaikovskogo."""
    s,d = strip(np.array([(x,z)]))
    s,d = float(s[0]),float(d[0])
    return 268<s<318 and -75<d<130 or 826<s<890 and -25<d<85


# Panoramas x, z, bearing, half of the open angle, distance free of tall crowns.
SIGHTS = [(1842.38,-83.62,-16.8,44,21),(2104.47,-241.97,-6,46,24),(2175.78,769.06,-158.2,46,38),(2202.15,785.52,45.4,46,17),
          (2175.78,769.06,37.1,46,22),(2123.94,735.7,-142.8,46,20),(2150.25,752.82,-146.6,46,20),(2150.25,752.82,32.6,46,20),(2123.94,735.7,27.1,46,22),(2169.7,-307.9,-20.,52,46)]


def seen(x, z):
    for a,b,turn,half,far in SIGHTS:
        away = math.dist((x,z),(a,b))
        if away<far and abs((math.degrees(math.atan2(x-a,b-z))-turn+180)%360-180)<half:return True
    return False


# ------------------------------------------------------------------ map build
_groups = {}


def foundations(terrain, x0, z0, step, sample):
    import agadullina
    bank(terrain,x0,z0,step)
    for i,g in SITES.items():
        _groups[i] = [agadullina.level(dict(v),terrain,x0,z0,step,sample,ROAD) for v in g]


def revise(bl):
    left = set(SITES)
    for i in range(len(bl)-1,-1,-1):
        b = bl[i]
        if b["id"] in DROP:
            del bl[i]
            continue
        if b["id"] not in SITES:continue
        left.discard(b["id"])
        g = _groups[b["id"]]
        b.update(agd=g,y=g[0]["y"],rect=list(g[0]["rect"]),poly=[[round(q,2) for q in p] for p in corners(g[0]["rect"])],lv=2 if g[0]["eaves"]>4.4 else 1)
        b.setdefault("survey",{}).update(wall=g[0]["wall"],roof=g[0]["top"],shape="hip" if g[0]["roof"]=="hip" else "gable")
    if left:raise ValueError(("Outlines missing",sorted(left)))


def _grid(box, x0, z0, pixel, shape):
    i0,j0 = max(int((box[0]-x0)//pixel),0),max(int((box[1]-z0)//pixel),0)
    i1,j1 = min(int((box[2]-x0)//pixel)+1,shape[1]),min(int((box[3]-z0)//pixel)+1,shape[0])
    zz,xx = np.mgrid[j0:j1,i0:i1]
    return np.s_[j0:j1,i0:i1],xx*pixel+x0+pixel*.5,zz*pixel+z0+pixel*.5


BOX = (1780.,450.,2430.,1260.)


def lanes(layers, x0, z0, pixel):
    """Worn asphalt with a gravel edge and no pavements, drives of the yards,
    dug beds. The south ends are washed gravel on atmos_s1082_b6."""
    from scipy.spatial import cKDTree
    paved,stone,dirt = layers
    cut,x,z = _grid(BOX,x0,z0,pixel,paved.shape)
    d = LANES.query(np.stack((x,z),-1))[0]
    s,q = strip(np.stack((x,z),-1).reshape(-1,2))
    s,q = s.reshape(x.shape),q.reshape(x.shape)
    inside = (s>4)&(s<846)&(abs(s-289.5)>9)
    keep = np.where(inside,np.clip((3.3-d)/1.3,0,1),1.)
    near = (np.clip((24.-d)/4.,0,1)*inside)
    south = 0*np.clip((s-742.)/30.,0,1)*(d<4.4)*inside
    was = paved[cut].astype(float)
    paved[cut] = np.where((d<9)&inside,np.minimum(was,was*keep*(1-.7*south)),was).astype(paved.dtype)
    stone[cut] = (stone[cut]*(1-near)).astype(stone.dtype)
    edge = np.clip(1-abs(d-3.3)/1.3,0,1)*inside*.62
    drive = np.zeros(x.shape)
    for g,front,row in DRIVES:
        a = np.array(pos(g,front))
        axis = "V" if row[0]=="V" else "R"
        b = A+U*g+N*road(axis,g)
        v = b-a
        t = np.clip(((x-a[0])*v[0]+(z-a[1])*v[1])/(v@v),-.25,1)
        drive = np.maximum(drive,np.clip((2.3-np.hypot(x-a[0]-v[0]*t,z-a[1]-v[1]*t))/1.1,0,1))
    total = np.maximum.reduce([edge,drive*.66,south*.8])*(1-paved[cut].astype(float)/255.)
    dirt[cut] = np.maximum(np.where(near>0,dirt[cut]*(1-near*.5),dirt[cut]),total*255).astype(dirt.dtype)
    _nagornaya(layers,x0,z0,pixel)
    if YARDS:
        g = YARDS["soil"]
        bits = np.unpackbits(np.frombuffer(zlib.decompress(base64.b85decode(g["bits"])),np.uint8))[:g["n"]]
        p = np.array([pos(g["s0"]+(k%g["ns"])*2.+1.,g["d0"]+(k//g["ns"])*2.+1.) for k in np.flatnonzero(bits)])
        near_ = cKDTree(p).query(np.stack((x,z),-1))[0]
        soil = np.clip((1.9-near_)/1.,0,1)*(paved[cut]<30)
        dirt[cut] = np.maximum(dirt[cut],soil*165).astype(dirt.dtype)


def _nagornaya(layers, x0, z0, pixel):
    """Six metres of asphalt between earth edges, the drive beside number 21."""
    paved,stone,dirt = layers
    cut,x,z = _grid((1662.,-400.,2260.,6.),x0,z0,pixel,paved.shape)
    q = np.stack((x,z),-1)
    d,i = NAGORNAYA.query(q)
    a = NAGORNAYA.data[np.minimum(i,NAGORNAYA.n-1)]
    walk = (x>1846)&(x<1950)&((x-a[...,0])*.55+(z-a[...,1])*.835<0)
    near = np.clip((15.-d)/3.,0,1)
    paved[cut] = np.where(d<9,paved[cut]*np.clip((3.6-d)/1.2,0,1),paved[cut]).astype(paved.dtype)
    stone[cut] = np.where(walk,stone[cut],stone[cut]*(1-near)).astype(stone.dtype)
    edge = np.clip(1.1-abs(d-3.9)/1.3,0,1)*.66*(d<9)
    for line in EARTH:
        for m,n in zip(line,line[1:]):
            m,v = np.array(m),np.array(n)-np.array(m)
            t = np.clip(((x-m[0])*v[0]+(z-m[1])*v[1])/(v@v),0,1)
            edge = np.maximum(edge,np.clip((2.4-np.hypot(x-m[0]-v[0]*t,z-m[1]-v[1]*t))/1.1,0,1))
    dirt[cut] = np.maximum(dirt[cut],edge*(1-paved[cut]/255.)*255).astype(dirt.dtype)


def wild(near, x0, z0, pixel):
    """Uncut verges between the fences and the lanes, no meadow flowers in the yards."""
    cut,x,z = _grid(BOX,x0,z0,pixel,near.shape)
    d = LANES.query(np.stack((x,z),-1))[0]
    s,q = strip(np.stack((x,z),-1).reshape(-1,2))
    s,q = s.reshape(x.shape),q.reshape(x.shape)
    yard = (s>2)&(s<842)&(q>-40)&(q<100)
    near[cut] = np.where(yard,np.maximum(near[cut],158),near[cut]).astype(near.dtype)
    k = np.clip((d-3.4)/1.2,0,1)*np.clip((9.-d)/2.,0,1)*yard
    near[cut] = (near[cut]*(1-.72*k)).astype(near.dtype)


def spots():
    """Crowns of the picture first, then fruit trees and bushes along the fences."""
    MAPLE,LINDEN,BIRCH,ROWAN,APPLE,CHERRY,HAZEL = 4,3,0,5,6,7,9
    out = []
    def put(x, z, kind, size, gap, clear=1.):
        if FENCE_TREE.query((x,z))[0]<.75 or ROADS.query((x,z))[0]<5.4:return False
        if not CUT.free([(x,z)],clear)[0] or any(abs(x-p[0])<gap and abs(z-p[1])<gap and math.dist((x,z),p[:2])<gap for p in out):return False
        out.append((round(x,2),round(z,2),kind,round(size,2)));return True
    # Bushes and firs of the panoramas.
    for s,d,kind,size in [(845.,24.,LILAC_,1.5),(844.6,27.,LILAC_,1.6),(845.,30.,LILAC_,1.5),(844.,33.,HAZEL,1.4),(841.6,38.,HAZEL,1.9),(840.8,42.,LILAC_,1.2),(833.,52.,HAZEL,1.),(276.8,20.,LILAC_,1.2),(277.,24.,HAZEL,1.3),(276.8,28.,LILAC_,1.1),
                          (277.2,46.,LILAC_,.9),(277.,50.,LILAC_,.9),(312.,12.,APPLE,1.3),(311.,18.,APPLE,1.25),(311.4,25.,APPLE,1.1),(309.5,8.,LILAC_,.9),(314.,-14.,HAZEL,1.2),(312.,-19.,LILAC_,1.2),(311.,-27.,HAZEL,1.1),
                          (270.,49.,MAPLE,.8),(296.5,44.5,2,.1),(298.,47.,2,.08),(299.,50.5,2,.12),(300.,54.,2,.08),(301.,57.6,2,.09)]:
        put(*pos(s,d),kind,size,1.,.4)
    # Bushes on the slope over the lower row of blocks (ks_s1065a).
    rng = np.random.default_rng(1752)
    for x in np.arange(1684.,1806.,2.3):
        foot = float(np.interp(x,[1671.,1691.,1712.,1733.,1822.],[-37.4,-39.6,-46.6,-54.,-83.4]))
        for up in (2.6,5.2,8.,11.4):
            k = int(rng.integers(3))
            # Hidden from the road by the rows in front.
            if up>6. and int(round((x-1684.)/2.3))%2:continue
            put(x+float(rng.uniform(-.9,.9)),foot-up+float(rng.uniform(-.8,.8)),(HAZEL,HAZEL,8)[k],(2.1,2.5,.46)[k]*float(rng.uniform(.88,1.15)),1.5,.6)
    # Taller crowns over them and behind the red fence: from the road the photos
    # show no house there. Kinds and places are a guess.
    for x,z in [(1724.,-65.3),(1724.,-69.8),(1729.,-67.1),(1729.,-71.6),(1734.,-68.8),(1734.,-73.3),(1739.,-75.)]:put(x,z,8,.62,1.6,.6)
    for n,(x,z) in enumerate([(1812.5,-108.),(1812.5,-103.),(1812.5,-98.),(1812.5,-93.),(1812.5,-88.),(1817.,-106.),(1817.,-100.5),(1817.,-95.)]):put(x,z,(MAPLE,2)[n%2],(1.1,1.)[n%2],2.4,.6)
    c,s_ = math.cos(-.6396),math.sin(-.6396)
    for b,first in ((15.,-54.),(20.5,-51.)):
        for n,a in enumerate(np.arange(first,55.,5.4)):
            put(1837.5+c*a-s_*b,-181.8+s_*a+c*b,(MAPLE,2,MAPLE,LINDEN)[n%4],(1.25,1.15,1.15,1.2)[n%4],2.4,.6)
    if YARDS:
        for x,z,r in YARDS["crowns"]:
            if seen(x,z):continue
            k = int(abs(x*7.3+z*3.1)*10)
            if r>=3.4:kind,size = (MAPLE,LINDEN,BIRCH,MAPLE)[k%4],min(.72+(r-3.4)*.1,1.1)
            elif r>=2.2:kind,size = (APPLE,ROWAN,APPLE,MAPLE)[k%4],(1.05,.8,1.15,.55)[k%4]
            else:kind,size = (APPLE,LILAC_,CHERRY,HAZEL)[k%4],.85+(r-1.2)*.25
            put(x,z,kind,size,2.4)
        for x,z,r in YARDS["wood"]:
            k = int(abs(x*7.3+z*3.1)*10)
            road_ = ROADS.query((x,z))[0]
            # Young ash-leaved maples and willows hide the foot of the slope.
            if seen(x,z):continue
            if road_>12. and k%3==1:continue
            if road_<17:
                put(x,z,(MAPLE,HAZEL,8,MAPLE,HAZEL)[k%5],(.62,1.9,.5,.7,2.1)[k%5],1.6,.6)
                if not seen(x+.4,z-1.7):put(x+.4,z-1.7,(HAZEL,MAPLE)[k%2],(1.7,.5)[k%2],1.4,.6)
                if road_<9. and not seen(x+1.5,z+1.1):put(x+1.5,z+1.1,(HAZEL,MAPLE,HAZEL)[k%3],(1.8,.55,2.)[k%3],1.5,.6)
                if not seen(x-1.2,z+1.6):put(x-1.2,z+1.6,(MAPLE,HAZEL,8)[k%3],(.6,1.7,.45)[k%3],1.5,.6)
            else:put(x,z,(MAPLE,BIRCH,8,MAPLE)[k%4],.6+.12*(k%5),3.2,.6)
    placed = np.array([p[:2] for p in out])
    for row,s,lo,hi,front,back,seed in PLOTS:
        rng = np.random.default_rng(seed)
        a,b = sorted((front,back))
        mid = pos((lo+hi)*.5,(a+b)*.5)
        reach = math.hypot(hi-lo,b-a)*.45
        here,want = int((np.hypot(placed[:,0]-mid[0],placed[:,1]-mid[1])<reach).sum()) if len(placed) else 0,int(rng.integers(5,9))
        for _ in range(70):
            if here>=want:break
            t,v = rng.uniform(lo+1,hi-1),rng.uniform(a+1.2,b-1.2)
            # Along the fences, the beds in the middle stay open.
            if min(t-lo,hi-t,v-a,b-v)>3.2:continue
            kind,size = [(APPLE,1.05),(CHERRY,.95),(APPLE,.95),(LILAC_,1.05),(HAZEL,.95),(CHERRY,.8)][int(rng.integers(6))]
            here += put(*pos(t,v),kind,size*float(rng.uniform(.85,1.2)),2.6)
    return out


LILAC_ = 7


def outer_trees(tr, height):
    """Seeded trees of the plots and lanes go to the places of the picture, rows
    keep their order. Crowns that are left over are added at the end."""
    rng = np.random.default_rng(1082)
    rows = spots()
    s,d = strip(tr[:,[0,2]])
    away,along = _axis("N").query(tr[:,[0,2]])
    zone = (s>-2)&(s<848)&(d>-40)&(d<101)|(away<26.)&(tr[:,0]>1668)&(tr[:,2]>-388)
    zone |= ~CUT.free(tr[:,[0,2]],1.2)
    idx = np.flatnonzero(zone)
    for i,(x,z,k,size) in zip(idx,rows):tr[i] = x,height(x,z)-.12,z,k,size,rng.uniform(0,6.283)
    for n,i in enumerate(idx[len(rows):]):
        x,z,*_ = rows[n%len(rows)]
        tr[i] = x+.8,height(x+.8,z)-.12,z,LILAC_,.5,rng.uniform(0,6.283)
    more = [(x,height(x,z)-.12,z,k,size,rng.uniform(0,6.283)) for x,z,k,size in rows[len(idx):]]
    print("Upper lanes:",len(SITES),"houses,",len(rows),"plants on",len(idx),"old places,",len(more),"added",flush=True)
    return np.vstack((tr,np.array(more))).astype("<f4") if more else tr


def undergrowth():
    """Shoots from the ground up at the edge of the thickets: x, z, reach, height."""
    rng,out = np.random.default_rng(1065),[]
    wood = [(x,z) for x,z,r in YARDS["wood"] if NAGORNAYA.query((x,z))[0]<12.] if YARDS else []
    for x in np.arange(1676.,1808.,1.7):
        foot = float(np.interp(x,[1671.,1691.,1712.,1733.,1822.],[-37.4,-39.6,-46.6,-54.,-83.4]))
        # The second row stands behind the first: every other bush is enough.
        for up in (1.2,3.4):
            if up>2. and int(round((x-1676.)/1.7))%2:continue
            p = (x+float(rng.uniform(-.5,.5)),foot-up+float(rng.uniform(-.3,.3)))
            if CUT.free([p],.8)[0]:out.append([round(p[0],2),round(p[1],2),round(float(rng.uniform(1.,1.35)),2),round(float(rng.uniform(1.6,2.4)),2)])
    for x,z in wood:
        if seen(x,z) or not CUT.free([(x,z)],1.4)[0] or FENCE_TREE.query((x,z))[0]<1.2:continue
        a = NAGORNAYA.data[NAGORNAYA.query((x,z))[1]]
        u = (np.array([x,z])-a)/math.dist((x,z),a)
        p = a+u*float(rng.uniform(5.9,7.3))
        if any(math.dist(p,o[:2])<2.1 for o in out):continue
        out.append([round(float(p[0]),2),round(float(p[1]),2),round(float(rng.uniform(1.,1.5)),2),round(float(rng.uniform(1.5,2.6)),2)])
    return out


# ----------------------------------------------------------------- game set
def _tufts():
    rng = np.random.default_rng(1021)
    rows = []
    for kind,h,c,post,line in FENCES:
        q = np.array(line).reshape(-1,2)
        for a,b in zip(q,q[1:]):
            long_ = math.dist(a,b)
            u = (b-a)/max(long_,.01)
            for t in np.arange(rng.uniform(0,.8),long_,.8):
                if rng.random()<.2:continue
                o = float(rng.choice([-1,1])*rng.uniform(.18,.75))
                rows.append((a[0]+u[0]*t-u[1]*o,a[1]+u[1]*t+u[0]*o))
    # Drifts on the wide verges and at the crossing.
    for key,a,b in (("V",3.6,9.),("R",3.6,7.6)):
        for s in np.arange(6.,840.,.8):
            if abs(s-289.5)<8:continue
            for side in (-1,1):
                if rng.random()<.55:continue
                off = side*float(rng.uniform(a,b if side>0 or key=="R" else 6.))
                rows.append(tuple(A+U*s+N*(road(key,s)+off)))
    # Nagornaya: weeds up to the edge of the asphalt.
    line = _axis("N").data
    for a,b in zip(line[4:-4:2],line[6:-2:2]):
        u = (b-a)/max(math.dist(a,b),.01)
        for side in (-1,1):
            for _ in range(3):
                o = side*(3.3+abs(float(rng.normal(0,1.6))))
                t = float(rng.uniform(0,1))
                rows.append((a[0]+(b[0]-a[0])*t-u[1]*o,a[1]+(b[1]-a[1])*t+u[0]*o))
    for s0,s1,d0,d1,n in ((277.,284.,8.,62.,420),(296.,307.,4.,30.,260),(297.,312.,-34.,-14.,320),(277.,284.,-32.,-14.,200),(843.,850.,20.,72.,380)):
        for _ in range(n):rows.append(pos(float(rng.uniform(s0,s1)),float(rng.uniform(d0,d1))))
    q = np.array(rows)
    gates = np.array([(g["x"],g["z"]) for g in GATES])
    from scipy.spatial import cKDTree
    ok = CUT.free(q,.1)&(ROADS.query(q)[0]>3.2)&(cKDTree(gates).query(q)[0]>1.9)
    return [round(float(v),2) for p in q[ok] for v in p]


def _wires():
    """Concrete poles along the lanes; the picture shows their shadows on the east side of both."""
    out = []
    for key,off in (("V",5.),("R",-5.6)):
        for a,b in ((8.,272.),(312.,512.),(531.,728.),(746.,838.)):
            n = max(1,round((b-a)/38.))
            line = []
            for k in range(n+1):
                s = a+(b-a)*k/n
                for ds in (0,1.6,-1.6,3.2,-3.2,4.8,-4.8):
                    p = A+U*(s+ds)+N*(road(key,s+ds)+off)
                    if CUT.free([p],.5)[0] and FENCE_TREE.query(p)[0]>.4 and min(math.dist(p,(g["x"],g["z"])) for g in GATES)>2.3:
                        line.append([round(float(p[0]),2),round(float(p[1]),2)]);break
            if len(line)>1:out.append(line)
    # Nagornaya: one row on the side of the thickets.
    q,line,left = np.array(AXES["N"]),[],20.
    for a,b in zip(q,q[1:]):
        long_ = math.dist(a,b);u = (b-a)/long_
        while left<long_:
            p = a+u*left+np.array([-u[1],u[0]])*5.1
            if CUT.free([p],.5)[0] and FENCE_TREE.query(p)[0]>.4:line.append([round(float(p[0]),2),round(float(p[1]),2)])
            left += 37.
        left -= long_
    # The pole by the shell of blocks stands past its gates (ks_s1065b).
    out.append([[2198.9,-332.] if math.dist(p,(2190.8,-323.2))<2 else p for p in line])
    return out


def _strips():
    """Surfaces laid over the ground map: points, width, kind. Pale worn asphalt
    of Nagornaya, washed sand at the feet of Verkhnyaya and Rabochaya."""
    def fine(line, step=2.):
        q,out = np.array(line,float),[]
        for a,b in zip(q,q[1:]):
            n = max(1,round(math.dist(a,b)/step))
            out += [a+(b-a)*k/n for k in range(n)]
        return [[round(float(v),2) for v in p] for p in out+[q[-1]]]
    out = [[fine(AXES["N"]),6.4,"pale"]]
    for key,a,b in (("V",748.,846.),("R",748.,846.)):
        out.append([fine([A+U*s+N*road(key,s) for s in np.arange(a,b+1,7.)]),5.6,"sand"])
    return out


def furniture():
    at = lambda s,d:list(pos(s,d))
    return dict(fences=FENCES,gates=GATES,garages=CUT.boxes+NAG_BOXES,barns=CUT.barns,homes=LOOSE,wires=_wires(),grass=_tufts(),
                high=[at(*p) for p in POLES],posts=[at(*p) for p in SMALL],pylon=[*at(297.4,48.5),round(ALONG,4)],well=[*at(298.,57.),round(ALONG,4)],
                transformer=[*at(300.5,10.6),round(ALONG,4)],braced=[*at(298.,17.4),round(ALONG,4)],
                cages=[[*at(842.,2.6),round(ALONG,4),3.4,2.],[*at(822.,88.),round(ALONG,4),3.2,2.]],
                strips=_strips(),shoots=undergrowth(),annex=ANNEX,pillars=[at(275.4,d) for d in PILLARS],yard=[list(p) for p in YARD],blocks=[[list(p) for p in q] for q in BLOCKWALL],rig=RIG,shell=SHELL,blue=GATES_BLUE)
