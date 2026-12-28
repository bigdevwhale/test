"""Private houses of Lesoparkovaya and the ends of Nikishina.

ROAD: s - metres south along the mapped line from (-915.06, -331.13), d > 0 is
the even side. FOOT: the leg along the edge of the wood, from (-921.7, -86.52),
d > 0 is south. Fronts, fences, gates and forecourts were read off panoramas of
April 2026 (eight points between -916,-259 and -897,-94), good to 2-3 m along the
street. Numbers 2, 7 and 21, all rear walls and the gardens behind the houses are
known from above only. The carriageway itself is LESOPARK in tools/north_side.py.
"""
import math
import numpy as np
from private_street import Street

LINE = [(-915.06, -331.13), (-928.69, -94.55)]
ROAD = Street(LINE, 246030)
FOOT = Street([(-921.7, -86.52), (-826.07, -133.51)], 246031)
YELLOW, RED, BROWN, DARK = "b8935f", "93432f", "4d3a36", "33302e"
WHITE = "dfdcd3"
ROAD.homes = {
    427836294: (8.8, 17., 14.3, 9.8, 3., "d", 4.6, "74493a", "planks", "46342f", dict(front=3, left=2, right=2, gable="74493a", planks=1, verge=WHITE)),
    427836304: (32.8, 17., 14.3, 9.8, 3., "d", 4.9, "6e4636", "planks", "3f2e2a", dict(front=3, left=2, right=2, gable="6e4636", planks=1, verge=WHITE, skylights=2)),
    427836312: (56.4, 18., 14.3, 11.2, 3.1, "d", 5.2, "7a4a38", "planks", "43302b", dict(front=3, left=2, right=2, gable="7a4a38", planks=1, verge=WHITE, clip=.3)),
    427836323: (78.9, 18.6, 14.4, 9.8, 6.3, "hip", 1.7, "d6bf98", "plaster", "6b5a52", dict(front=4, left=2, right=2, wide=1)),
    427836256: (104.4, 19., 13.7, 11.8, 3.1, "d", 5., YELLOW, "brickw", "4b3b36", dict(front=2, left=3, right=2, gable=YELLOW, verge="463732", clip=.33, porch=1)),
    427836267: (128.6, 18.8, 13.7, 11.8, 3.1, "d", 5., "bf9a66", "brickw", "443330", dict(front=3, left=3, right=3, gable="bf9a66", verge="e4e2dc", clip=.33, porch=1)),
    # The pale blue house on the terrace, two hollow tent roofs.
    427836274: (176.2, 22.4, 15.7, 12.4, 3.3, "hip", 4.1, "9fb6c8", "plaster", "35503c", dict(front=4, left=2, right=2, pagoda=1, verge="e6e6e0", white_frames=1)),
    427836284: (208.6, 16.8, 17., 14.6, 3.6, "swoop", 3., "c4b291", "plaster", "4b3f3c", dict(front=0)),
    427836291: (233.6, 18.4, 9.4, 11.6, 5.9, "s", 4.1, "8c4231", "brickw", "36a09c", dict(front=2, left=2, right=2, gable="8c4231", verge="2f8f8c")),
    427836318: (8.2, -20.6, 12.2, 21., 5.5, "hip", 2.6, "c5a880", "brickw", "5b443f", dict(front=3, left=4, right=4)),
    427836327: (47.4, -18.6, 14.6, 12.2, 5.7, "hip", 2.6, "c2a682", "brickw", "23804f", dict(front=3, left=3, right=2, verge="2a7a50")),
    427836262: (78.4, -18.6, 13.3, 14.2, 3., "d", 7.6, RED, "brickw", "5a423c", dict(front=3, left=3, right=2, gable=RED, verge="e4e2dc")),
    427836271: (121.2, -17., 13.4, 11.9, 3.1, "d", 5.4, "8f4132", "brickw", "2b9a8b", dict(front=3, left=2, right=2, gable="8f4132", verge="2b8c80")),
    427836283: (166.4, -17.2, 12., 12.2, 3.2, "d", 4.7, "bd8757", "brickw", "46342f", dict(front=2, left=2, right=3, gable="bd8757", verge="e4e2dc")),
    427836281: (180.8, -15.8, 12.4, 11.4, 4., "d", 4., "e0ceae", "plaster", "6d6054", dict(front=2, left=2, right=1, gable="e0ceae", verge="3c3330", clip=.42, cond=1)),
    427836287: (212.6, -19.4, 13., 11.8, 3.4, "d", 5.8, "954230", "brickw", "2d48a6", dict(front=0, left=2, right=2, gable="954230", verge="d9d9d6", lop=-1.9)),
}
ROAD.extra = [
    # Low wings and garages that share the brick of their houses.
    (94.6, 17.8, 6.4, 8., 2.8, "hip", 1.9, YELLOW, "brickw", "4b3b36", dict(front=0, left=0, right=1, back=1, verge="463732", door_=(0., 3., "3a2d2a"))),
    (40.9, -13.4, 5.2, 6., 2.9, "hip", 1.4, "c2a682", "brickw", "23804f", dict(front=0, left=1, right=0, back=0, verge="2a7a50", door_=(0., 2.8, "c9c7be"))),
    (88.6, -18.4, 7.2, 6.8, 2.8, "s", 1.8, RED, "brickw", "5a423c", dict(front=2, left=0, right=0, back=2, gable=RED, verge="e4e2dc")),
    (243., 17.6, 9.2, 10.6, 2.9, "s", 3.9, "8c4231", "brickw", "36a09c", dict(front=2, left=1, right=0, gable="8c4231", verge="2f8f8c")),
    (230.4, 11.9, 5.2, 3.6, 2.8, "hip", 2.6, "8c4231", "brickw", "36a09c", dict(front=1, left=0, right=0, back=0, verge="2f8f8c")),
]
ROAD.garages = [
    (95.6, -8.9, 6.2, 14., 3., RED, "brickw", "2f2724", "5a423c", "pediment", 1),
    (110.8, -8.8, 6.6, 15., 2.7, "8f4132", "brickw", "4a3732", "2b9a8b", "pediment", 1),
    (190.6, -8.9, 4.6, 11., 2.7, "e0d0b4", "plaster", "382622", "4b3a38", "flat", 1),
]
OAK, GREEN, TURQ, BLUE = "664639", "1d4638", "237f7c", "22306e"
PIL = "b39a72"
ROAD.fences = [
    (1., 24.6, 8., 8., "picket", 1.7, OAK, DARK, 2.5), (31., 49.6, 7.9, 7.9, "picket", 1.7, OAK, DARK, 2.5),
    (57.6, 71.6, 7.8, 7.8, "stave", 1.75, OAK, "8d8378", 3.3),
    (86.4, 91.2, 8.6, 8.6, "sheet", 1.9, OAK, "6f665c", 2.6),
    (91.2, 101.6, 8.6, 8.6, "based", 1.65, "4b2d28", PIL, 3.), (109.6, 118.4, 8.7, 8.7, "based", 1.65, "4b2d28", PIL, 3.),
    (118.4, 132., 10.2, 10.2, "based", 1.7, "4b2d28", PIL, 3.), (132., 150.2, 10.2, 10.2, "creeper", 1.8, "5b7a3a", PIL, 3.7),
    (155.4, 176.8, 8.7, 8.9, "wave", 1.75, "1c6a50", "1c5a46", 2.6),
    (193.6, 200.4, 8.9, 8.9, "stave", 1.5, "45302c", "8f8780", 2.4), (217.4, 221., 9., 9., "stave", 1.4, "45302c", "8f8780", 2.),
    (228.6, 263., 9.3, 9.3, "based", 1.5, TURQ, "b9ab8c", 2.9),
    (-3., 40.4, -10.4, -10.4, "based", 1.6, OAK, PIL, 3.1), (46.6, 70.6, -10.3, -10.3, "based", 1.65, GREEN, PIL, 3.4),
    (71., 92.2, -10., -9.8, "sheet", 1.65, "3f2b27", DARK, 2.6), (99., 107.2, -9.6, -9.4, "sheet", 1.65, "3f2b27", DARK, 2.6),
    (114.4, 131., -9.8, -10.2, "based", 1.6, "2b7f74", "9a4a38", 3.),
    (145.4, 153., -10.7, -10.7, "brick", 2.1, "bd8f5a", "b5854f", 3.8), (157.6, 159., -10.7, -10.7, "brick", 2.1, "bd8f5a", "b5854f", 1.4),
    (164., 174.2, -10.3, -9.6, "arched", 1.8, "42302c", DARK, 2.6),
    (174.6, 181., -9.3, -9.3, "scroll", 1.8, "3d2a26", "1e1c1c", 2.2), (184.6, 188.2, -9.3, -9.3, "scroll", 1.8, "3d2a26", "1e1c1c", 1.8),
    (193.2, 231.4, -8.7, -8.4, "diamond", 1.75, BLUE, "22242c", 3.2),
]
ROAD.gates = [
    (27.8, 7.9, 6.2, 1.8, OAK, DARK, "flat"), (53.6, 7.8, 7.8, 1.8, OAK, "6f665c", "flat"),
    (105.6, 8.6, 7.8, 1.75, "4b2d28", PIL, "flat"), (152.8, 8.7, 4.6, 2.1, "26282b", DARK, "arch"),
    (43.6, -10.35, 5.8, 1.8, "e0dfd8", PIL, "flat"), (182.8, -9.3, 3.4, 1.9, "3d2a26", "1e1c1c", "flat"),
]
ROAD.sides = [
    (21., 8., 34., "picket", 1.5, OAK, DARK, 2.5), (44.8, 8., 34., "picket", 1.5, OAK, DARK, 2.5), (67.8, 8., 34., "sheet", 1.6, OAK, "6f665c", 2.6),
    (90.4, 9., 34., "sheet", 1.7, OAK, "6f665c", 2.6), (118.4, 8.7, 34., "sheet", 1.7, "4b2d28", "6f665c", 2.6), (150.6, 10.2, 36., "sheet", 1.8, "7a5d4a", "6f665c", 2.6),
    (-3., -10.4, -34., "sheet", 1.6, OAK, "6f665c", 2.6), (37.6, -10.4, -34., "sheet", 1.6, OAK, "6f665c", 2.6),
    (70.8, -10.3, -36., "based", 1.6, GREEN, PIL, 3.2), (102.6, -9.6, -34., "sheet", 1.65, "3f2b27", DARK, 2.6),
    (159.2, -10.7, -34., "sheet", 1.8, "42302c", DARK, 2.6), (174.4, -9.6, -32., "sheet", 1.7, "42302c", DARK, 2.6), (193.2, -20.6, -32., "sheet", 1.7, BLUE, DARK, 2.6),
]
ROAD.tunnels = [(61., -26., 3.2, 8.)]
ROAD.plants = [
    # Blue spruces on the lawn before no. 10 and no. 17, saplings and lilacs beside the fences.
    (88., 5.2, 2, .56), (91., 6., 2, .46), (94., 5.1, 2, .6), (216.6, -6., 2, .34), (221.4, -5.8, 2, .12), (211., -6.4, 5, .5), (206.4, -6.5, 7, .5),
    (231.4, 5., 2, .2), (233.2, 6.2, 2, .25), (235., 5.2, 2, .18), (240., 7.2, 5, .55), (245.5, 7., 5, .5), (249., 7.4, 7, .7), (254., 7.2, 5, .6), (243., 6.6, 2, .11), (251.6, 6., 2, .1),
    (101.6, -7.6, 6, .42), (172.6, 12., 10, .72), (149.4, -17., 3, .95), (153.6, -16.4, 3, 1.), (157., -19., 3, .92), (99.4, 6.8, 7, .28),
]
ROAD.plots = [(52., 62., 26., 34.), (111., 118., 14., 30.), (24., 34., -30., -20.), (99., 106., -26., -14.), (196., 204., -28., -20.)]
ROAD.clear_areas = [(-6., 262., -10.4, 8.6), (166., 192., 8., 16.)]
ROAD.verge_width = 9.

FOOT.homes = {427836298: (79.1, -14.7, 17.5, 12.6, 5.3, "d", 3.6, "cdb27e", "brickw", "5a443d", dict(front=3, left=3, right=3, gable="cdb27e"))}
FOOT.world = {427836292: ([-877.4, -121.4, 10.6, 13.4, .063], 5.8, "d", 3.1, "c6a272", "brickw", "6b4740", dict(front=2, left=3, right=3, gable="c6a272", verge="e4e2dc"))}
FOOT.extra = [
    (30.9, -11.6, 9., 9.4, 3., "hip", 2.2, "c6a272", "brickw", "6b4740", dict(front=0, left=1, right=0, back=0, verge="e4e2dc", door_=(-.6, 3.6, "4a342f"), long=1, stack="4a302c")),
    # New grey house with white trim and its garage, both on the south side.
    (26.4, 23., 17., 10., 3., "hip", 2.7, "746d64", "planks", "6a675f", dict(front=4, left=2, right=2, verge="ebe2d2")),
    (11.4, 13., 7.6, 8.6, 2.7, "hip", 1.2, "7a746a", "plaster", "6a675f", dict(front=0, left=0, right=0, back=0, verge="e0d8ca", door_=(0., 3.4, "2f3336"))),
]
FOOT.fences = [
    (-3.6, 7.2, 8.9, 8.9, "lath", 1.15, "e2e2de", "d4d4d0", 2.6),
    (15.4, 20.6, 8.2, 8.2, "sheet", 1.6, "e6dac2", "4a4e52", 2.6), (22., 49., 8.2, 8.2, "sheet", 1.6, "e6dac2", "4a4e52", 2.6),
    (26.4, 31.6, -2.6, -2.6, "wrought", 1.7, "1d1c1e", PIL, 2.6), (35.8, 58., -2.6, -2.6, "wrought", 1.7, "1d1c1e", PIL, 3.),
    (58., 70., -2.8, -3.2, "sheet", 1.7, "6b4d42", "5a4038", 2.6), (74., 96., -3.2, -3.6, "sheet", 1.7, "6b4d42", "5a4038", 2.6),
]
FOOT.sides = [(49., 8.2, 32., "sheet", 1.6, "e6dac2", "4a4e52", 2.6)]
FOOT.gates = [(33.7, -2.6, 4.2, 1.9, "1d1c1e", PIL, "wrought"), (21.3, 8.2, 1.3, 1.8, "5a5450", "4a4e52", "flat"), (72., -3., 4., 1.8, "6b4d42", "5a4038", "flat")]
FOOT.plants = [(s, .25, 2, c) for s, c in ((2.6, .3), (7., .27), (10.4, .29), (13.8, .26), (17., .3), (22.2, .28), (24.9, .31))]
FOOT.plants += [(1.3, -.9, 2, .2), (3.6, 11.6, 0, 1.05), (-4.6, 12.4, 4, .62), (61., 9.6, 0, 1.05), (64.6, 11.2, 0, .98), (68.4, 9.8, 0, 1.1), (72., 11.4, 0, 1.), (57., 10.4, 0, .9)]
FOOT.clear_areas = [(-10., 58., -2.5, 11.), (13., 48., 8., 28.), (4., 27., -9., -2.)]
FOOT.lanes = [([FOOT.at(29., 4.6), FOOT.at(48., 4.4), FOOT.at(70., 3.6), FOOT.at(100., 2.4)], 2.2, "ground")]
FOOT.verge_width = 8.

# East mouth of Nikishina, panoramas -681,-297 and -662,-272 of May 2025. The dark
# fence and the houses on the south side belong to photo_lyzhnaya_houses. The rest
# of the lane has no pictures from the ground and keeps its old look.
NIKI = Street([(-749.8, -280.1), (-663.42, -273.07)], 246032)
UNDER = [(-713., -278.7, 9, .5), (-709.6, -278.2, 5, .34), (-706., -278., 9, .62), (-702.2, -277.6, 7, .5), (-698.8, -277.4, 9, .55), (-695., -277., 5, .4), (-691.4, -276.8, 7, .55),
         (-686.2, -280.8, 9, .6), (-688.2, -283.8, 7, .62), (-690.2, -289.2, 9, .7), (-692.8, -292.6, 5, .5), (-694.2, -296., 9, .66), (-695.6, -301., 7, .6), (-696.4, -305., 9, .7)]
NIKI.lines = [
    ([(-716., -280.8), (-687.4, -278.2)], "slabs", 2., "7b705a", "6d634f", 2.6),
    ([(-687.4, -278.2), (-691.6, -286.6), (-696., -296.6), (-698., -308.)], "slabs", 2., "7b705a", "6d634f", 2.6),
]
NIKI.plants_world = [(-692.4, -299., 4, .95), (-689.6, -292., 4, .8), (-685.6, -285.6, 2, .62)] + UNDER
NIKI.verge_width = 6.
# Sportivny Posyolok. Its northern part is on panoramas of May 2025 (-973,-351),
# (-944,-351), (-917,-365), (-900,-389), (-883,-415). The southern branch has no
# pictures from the ground: outlines, roofs and fences come from the overhead
# picture, walls and windows there are estimates.
SPORT = Street([(-986., -353.), (-966., -351.), (-938., -352.), (-921., -362.), (-899., -395.), (-890., -410.), (-866., -447.)], 246033)
SOUTH = Street([(-983.5, -347.), (-985., -310.), (-989.5, -262.), (-992.5, -240.), (-985., -205.), (-970., -178.)], 246034)
CORAL, ORANGE, PALE = "d2493f", "c2502c", "d9d5cb"
SPORT.world = {
    # Number 8: light brick with rust-red corners and belt, gable to the road, red canopies.
    427836324: ([-1000.2, -331.6, 13.3, 12.2, -1.57], 6., "s", 2.7, "d3c9b6", "brickw", "a5443a", dict(front=4, left=2, right=3, gable="d3c9b6", verge="e4e2dc", porch=1)),
    # Number 6: green tent roof over the garage row.
    427836314: ([-968.4, -332.4, 15., 13., 0.], 5.6, "hip", 4.4, PALE, "brickw", "37a565", dict(front=4, left=3, right=3, verge="2f8f57")),
    # Number 17: orange brick, two storeys, brown hip roof, arched pediment to the forecourt.
    427836289: ([-882.6, -364.4, 15.4, 12.4, 2.36], 6.4, "hip", 2.4, ORANGE, "brickw", "6a4038", dict(front=4, left=3, right=3, verge="e4e2dc")),
    # Number 16: grey-white walls, long coral roof, red lean-to over the entrance.
    427836285: ([-858.6, -388.4, 16.6, 11., 2.36], 3.4, "s", 4.1, "cfccc4", "brickw", CORAL, dict(front=2, left=2, right=2, gable="cfccc4", verge="e4e2dc")),
    427836275: ([-849.8, -357.1, 17., 13., .78], 5.6, "hip", 3.2, "d8c4a0", "plaster", "43302e", dict(front=4, left=3, right=3, verge="3a2a28")),
    427836272: ([-832., -374.9, 14.5, 10.4, .8], 5.6, "s", 3., "b9653f", "brickw", "2f5560", dict(front=3, left=2, right=2, gable="b9653f", verge="28454e")),
}
SOUTH.world = {
    427836308: ([-971.6, -294.6, 15.5, 11.4, 1.57], 5.6, "hip", 3.4, "d6b98c", "plaster", "4a302c", dict(front=4, left=3, right=3, verge="3a2826")),
    427836305: ([-974.8, -253.8, 16.1, 12., 1.57], 5.6, "s", 2.6, "d2cdc2", "plaster", "a9bac2", dict(front=4, left=2, right=3, gable="d2cdc2", verge="8b989e")),
    427836331: ([-970.2, -215.6, 13.7, 9.6, 1.57], 3.2, "d", 4.6, "c9a981", "brickw", "55413f", dict(front=2, left=2, right=2, gable="c9a981", verge="3c2e2c")),
    427836295: ([-1005.4, -204.4, 16.8, 13.6, -2.09], 5.8, "hip", 3., "c08a66", "brickw", "8fa4a8", dict(front=4, left=3, right=3, verge="6f8286")),
    427836250: ([-996., -185.1, 16.7, 10.1, -2.07], 5.4, "hip", 2.6, "d5c9b8", "plaster", "93a7ad", dict(front=4, left=2, right=2, verge="73868c")),
    427836300: ([-1020.7, -230.5, 16.7, 14.3, -2.2], 5.6, "hip", 3.4, "c49672", "brickw", "2f5a62", dict(front=3, left=3, right=3, verge="28484f")),
    # On the overhead picture there is a low red building instead of number 7.
    427836319: ([-999.2, -305.2, 13.6, 6.2, 3.14], 2.7, "s", 1.5, "c49672", "brickw", CORAL, dict(front=2, left=0, right=1, gable="c49672", verge="e4e2dc")),
}
# Buildings beside the houses: outline, eaves, roof, rise, walls, roof colour, details.
WORLD_EXTRA = [
    # The garage row of number 6: blank grey brick under corrugated sheets, steel door by the green fence.
    ([-966.6, -342.4, 20., 4.6, 3.14], 2.9, "s", .9, "a8a297", "brickw", "c3cacc", dict(front=0, left=0, right=0, back=0, gable="a8a297", verge="a3aaac", blank=1)),
    ([-864.2, -396.4, 7., 6.2, 2.36], 2.6, "s", .6, "dcdad2", "plaster", CORAL, dict(front=0, left=0, right=0, back=0, gable="dcdad2", verge="e4e2dc", door_=(0., 5., "d9dcdb"))),
    # Brown-roofed shed on the lawn by the bend, a pale wall to the lawn.
    ([-869.8, -414.4, 13., 7.4, .79], 2.5, "s", 1.5, "cdc4ae", "plaster", "553a38", dict(front=0, left=0, right=0, back=0, gable="4d3733", verge="432e2c")),
    ([-1011.8, -338., 11., 7., 1.57], 2.8, "s", .5, "b08a68", "brickw", "a9b3b4", dict(front=0, left=0, right=0, back=0, gable="b08a68", verge="8b9496")),
    ([-951.6, -335.4, 5., 4.6, 0.], 2.3, "s", 1.9, "6b3528", "planks", "4d2f28", dict(front=1, left=0, right=0, back=1, gable="6b3528", verge="4d2f28")),
]
# Wall of maple, lilac and hazel along the garden opposite the birches, closed from the
# ground up: x, z, kind, size. Low shoots in front, crowns behind. Panorama (-944,-351).
def _hedge():
    rng = np.random.default_rng(944)
    line = np.array([(-960.6, -359.2), (-943., -358.6), (-934., -361.2), (-927.6, -367.4), (-921.6, -376.4)])
    out = []
    for off, step, lo, hi, kinds in ((0., 1.25, .5, .85, (9, 9, 7)), (1.3, 1.35, .95, 1.4, (9, 9, 7)), (2.9, 1.7, 1.5, 2., (9, 9, 4)), (4.6, 2.6, 1.8, 2.3, (9, 4, 4))):
        for n, (a, b) in enumerate(zip(line, line[1:])):
            # Towards the bend the shoots are lower, the block of flats stands above them.
            if n > 1 and off > 4.:
                continue
            low = .62 if n > 1 and off > 1. else 1.
            l = float(np.hypot(*(b-a)))
            u = (b-a)/l
            for s in np.arange(rng.uniform(0, step), l, step):
                x, z = a+u*s+np.array((u[1], -u[0]))*(off+rng.uniform(-.3, .3))
                k = int(rng.choice(kinds))
                out.append((round(float(x), 2), round(float(z), 2), k, round(float(rng.uniform(lo, hi))*low*(.44 if k == 4 else 1.), 2)))
    return out


HEDGE = _hedge()
MAROON = ("4b2b29", "3a2422")
SPORT.lines = [
    # Dark boards along the birches between the green fence and the lane of Lesoparkovaya.
    ([(-954.4, -343.4), (-944., -342.8), (-932., -343.), (-925.8, -345.)], "sheet", 1.8, *MAROON, 2.6), ([(-925.8, -345.), (-923.4, -341.), (-922.4, -334.)], "sheet", 1.8, *MAROON, 2.6),
    ([(-956.5, -344.2), (-954.4, -343.4)], "sheet", 1.8, "1f7a52", "1a6644", 2.6), 
    # Brick posts and dark panels before number 17, the gate stands open to the concrete forecourt.
    ([(-908.6, -349.4), (-900.6, -357.8)], "based", 1.6, "4a2c2a", "b04a2c", 3.), ([(-896.2, -362.4), (-890.4, -368.6), (-886.6, -372.6)], "based", 1.6, "4a2c2a", "b04a2c", 3.), ([(-886.6, -372.6), (-878.4, -381.4)], "picket", 1.1, "8f8c80", "6f6b60", 2.6),
    ([(-993.4, -344.), (-993.2, -322.4), (-992.6, -309.)], "sheet", 1.7, "7e3b36", "5f2e2b", 2.6), ([(-993.4, -344.), (-1006.4, -345.)], "sheet", 1.7, "7e3b36", "5f2e2b", 2.6),
]
SOUTH.lines = [
    # East side, traced by its shadow on the overhead picture.
    ([(-978.8, -341.6), (-979.2, -329.4)], "sheet", 1.9, "4b3b36", "3a3230", 2.6), ([(-979.4, -324.8), (-980.2, -312.), (-981.4, -300.)], "sheet", 1.9, "5a4038", "4a3a34", 2.6),
    ([(-981.8, -295.6), (-983.2, -283.), (-984.4, -274.4)], "sheet", 1.9, "5a4038", "4a3a34", 2.6), ([(-985., -266.), (-985.6, -258.)], "sheet", 1.9, "6a6f70", "565b5c", 2.6),
    ([(-985.8, -253.6), (-985.8, -240.), (-985.6, -224.6)], "sheet", 1.9, "6a6f70", "565b5c", 2.6), ([(-984.2, -220.8), (-981.6, -211.), (-976.8, -199.4), (-973.6, -192.4), (-963.4, -194.4)], "sheet", 1.9, "4b2d28", "3a2a26", 2.6),
    ([(-979.4, -304.6), (-960., -303.8)], "sheet", 1.7, "5a4038", "4a3a34", 2.6), ([(-984.4, -266.6), (-962.2, -264.8)], "sheet", 1.7, "5a4038", "4a3a34", 2.6), ([(-985.6, -224.6), (-964.6, -223.4)], "sheet", 1.7, "4b2d28", "3a2a26", 2.6),
    # West side: number 3, then numbers 2 and 1 with their backs to the bend.
    ([(-1011.4, -222.6), (-1004.4, -229.4), (-1000.4, -236.)], "sheet", 1.7, "3f6a6e", "33565a", 2.6), ([(-998., -217.4), (-992.2, -209.), (-988.8, -200.4)], "sheet", 1.7, "8f9a9c", "6f7a7c", 2.6),
    ([(-986.8, -193.6), (-980.4, -182.4)], "sheet", 1.7, "7c6a58", "5f5146", 2.6),
]
# Gates in world metres: x, z, angle, width, height, leaf, posts, style.
WORLD_GATES = [(-898.4, -360.1, 2.36, 6.2, 1.7, "3a2422", "b04a2c", "flat"), (-979.3, -327.1, 1.57, 4.4, 1.9, "4b3b36", "3a3230", "flat"), (-981.6, -297.8, 1.57, 4.2, 1.9, "4b2d28", "3a2a26", "flat"),
               (-985.7, -255.8, 1.57, 4.2, 1.9, "6a6f70", "565b5c", "flat"), (-985., -222.7, 1.4, 3.8, 1.9, "4b2d28", "3a2a26", "flat"), (-988., -197., -1.2, 5.4, 1.8, "8f9a9c", "6f7a7c", "flat")]
SPORT.plants_world = [
    # Small white hut with a green edge of the roof beside number 17.
    *HEDGE,
    # Birches behind the dark fence, the spruces of the lawn before number 17, two by the drive of 16.
    *[(x, z+3.4, 0, c) for x, z, c in ((-954., -343.4, .9), (-950., -340.6, 1.), (-946.4, -343.6, 1.05), (-942.4, -341., .95), (-938.6, -343.8, 1.1), (-934., -341.4, 1.), (-930.4, -344., 1.05), (-927., -340.6, .95), (-940., -336.6, 1.), (-933., -336., .95), (-948.4, -336.4, .95))],
    (-906.4, -355., 2, .3), (-911., -352.2, 2, .2), (-904.6, -359., 9, .7), (-906.4, -357.4, 9, .8), (-901.8, -361., 7, .55), (-876., -391.6, 2, .46), (-879.2, -389.4, 2, .4), (-873.4, -394., 9, 1.),
    (-971.8, -346.4, 9, .75),
    # Maples and lilacs round the vegetable garden opposite.
    (-961.4, -363., 0, .6),
    (-900.6, -402., 9, .9), (-884.8, -431.6, 9, 1.2),
]
SOUTH.plants_world = [(-966.4, -231.4, 6, .9), (-962.6, -227.4, 6, .8), (-975.6, -233.6, 6, .7), (-984.4, -237., 7, .7), (-995., -318., 6, .7), (-976., -242.4, 7, .8)]
SPORT.verge_width = 6.
SPORT.drives_world = [((-908.6, -372.), (-898.8, -360.6), 4.4, "paved")]  # concrete forecourt of number 17
SOUTH.verge_width = 5.
SPORT.clear_lines, SOUTH.clear_lines = [LINE, [tuple(p) for p in SOUTH.axis]], [[tuple(p) for p in SPORT.axis]]
SPORT.clear_areas = [(0., 62., -13., 6.), (62., 74., -6., 20.), (76., 150., -4., 17.)]
SPORT.open = [(*SOUTH.at(s, 0), 4.) for s in range(0, 180, 3)] + [(*ROAD.at(s, 0), 6.) for s in range(-20, 40, 3)] + [(*r[0][:2], 5.5) for r in WORLD_EXTRA]
SOUTH.open = [(*SPORT.at(s, 0), 5.) for s in range(0, 60, 3)]
SOUTH.lanes = [([(-983.5, -345.), (-985., -310.), (-989.5, -262.), (-992.5, -240.), (-985., -205.), (-971., -180.)], 2.4, "ground")]
# Street furniture: yellow pipe frames over the wells, the garden with tyres and a
# plastic greenhouse, the gas pipe before 17, railings on the lawn, concrete posts.
FRAMES = [(-977.6, -358.8), (-945., -345.4)]
GREENHOUSE = [-969.6, -366.4, 9., 3., .5]
# The garden between numbers 4 and 5 of Lyzhnaya: outline and greenhouses of the overhead
# picture, stakes, planks and tyres of the panorama (-973,-351).
GARDEN = [(-982., -361.), (-976., -359.4), (-966., -359.), (-961., -361.6), (-946., -366.), (-934., -370.), (-925., -380.), (-932., -386.), (-949., -402.), (-960., -396.)]
PLASTIC = [[-961.4, -372.8, 7., 2.8, .5], [-943.8, -379.8, 7., 2.6, -.8], [-952., -371.4, 6., 2.4, .5], [-966.6, -388.4, 8., 2.8, -.86]]
STAKES = [(-979.6, -362.8, 1.7), (-976.4, -363.4, 1.3), (-975.8, -365., 1.6), (-964.2, -362.4, 1.8), (-963.2, -364.6, 1.7), (-961.8, -366.6, 1.6), (-968.6, -362.4, 1.5), (-981.4, -364.6, 1.6), (-980.2, -360.4, 1.4), (-977.6, -359.8, 1.7), (-974.2, -360., 1.3), (-971.4, -360.4, 1.6), (-967.2, -359.8, 1.5),
          (-964.8, -360.6, 1.8), (-977.8, -366.2, 1.7), (-974.6, -363.6, 1.2), (-972.2, -362.6, 1.5), (-965.6, -364.2, 1.4), (-962.6, -368.4, 1.7), (-976.6, -368.8, 1.6)]
PLANKS = [[-979.6, -362.6, -969.4, -361.9], [-964.4, -362.2, -961.4, -367.4], [-975.6, -363.8, -970., -363.2]]
# Low bar of pipe with two tyres leaning on it, before number 17.
SWING = [-898.3, -382.7, -894.5, -384.9]
HUT = [-882.6, -377.4, 4.6, 3.8, .72]
TYRES = [(-976.4, -361.2, "4c86a8"), (-973.4, -361.4, "e4e4df"), (-970.6, -361., "e4e4df"), (-966.2, -360.8, "e0b04a"), (-963.6, -361.4, "4a9a62"),]
GAS = [[(-887., -378.2, .2), (-887., -378.2, 1.9), (-898.2, -381.5, 1.9), (-898.9, -381.9, 1.9), (-898.9, -381.9, 5.3), (-905.6, -387.6, 5.1), (-913.4, -393.6, 4.9)]]
GAS_FEET = [(-898.9, -381.9, 5.3), (-898.2, -381.5, 1.9), (-905.6, -387.6, 5.1), *[(-887.-1.87*k, -378.2-.55*k, 1.9) for k in range(6)]]
RAILS = [[(-878.6, -409.2), (-874.4, -405.2), (-869.4, -409.4)]]
LINE_POSTS = [[(-990.4, -350.8, 8.6), (-959.4, -347.8, 8.4), (-926.4, -353.2, 8.6), (-909.4, -364.6, 8.8), (-889., -388.6, 8.8), (-875.8, -424.6, 8.6)], [(-990.4, -350.8, 8.6), (-989.6, -318., 8.4), (-992.4, -284., 8.4), (-996.6, -250., 8.4), (-994.4, -216., 8.4)]]
KERB = []  # the kerb at the mouth of Lesoparkovaya is there already
STREETS = (ROAD, FOOT, NIKI, SPORT, SOUTH)
# Verges and the front garden of the grey house stay free of the garden shrubs.
ROAD.open = [(*ROAD.at(s, d), 2.) for s in range(-4, 262, 2) for d in (-7., -4.5, 5., 7.)]
FOOT.open = [(*FOOT.at(s, d), 2.2) for s in range(12, 49, 2) for d in range(9, 20, 2)]
# Trees moved out of the lane must not land by the roadway at the corner.
FOOT.open += [q for q in ROAD.open if math.dist(q[:2], FOOT.at(0., 0.)) < 35.]
TERRACE = 28.15


def _uncut():
    """Long grass where the pictures show it: under the maples of Nikishina and by the wood."""
    rng = np.random.default_rng(246033)
    out = []
    for a, b, wide, step in (((-714., -278.6), (-688., -276.6), 1.5, .5), ((-685.4, -279.6), (-695., -306.), 2.6, .3), ((-715., -271.6), (-678., -268.8), 1.6, .45),
                             (FOOT.at(-13., 6.), FOOT.at(-2., 12.), 3.4, .17), (FOOT.at(50., 7.6), FOOT.at(94., 7.), 2.2, .3)):
        n = int(math.dist(a, b)/step)
        for i in range(n):
            k, e = (i+rng.random())/n, rng.uniform(-1., 1.)*wide
            u = (b[0]-a[0], b[1]-a[1]); m = math.hypot(*u)
            out += [round(a[0]+u[0]*k-u[1]/m*e, 2), round(a[1]+u[1]*k+u[0]/m*e, 2)]
    return out


def revise(bl):
    for v in STREETS:
        v.revise(bl)
    own = {i for v in STREETS for i in (*v.homes, *v.world)}
    for b in bl:
        if b["id"] in own:
            b["row"]["leso"] = 1
        if b["id"] == 427836274:
            b["y"] = TERRACE


def garden_beds():
    """Dug ground of the garden, 2 m cells for yanitskogo.gd."""
    from agadullina import _inside, corners
    from yasnaya import weights
    x0, z0 = -986, -406
    zz, xx = np.mgrid[0:24, 0:36]
    q = np.column_stack((xx.ravel()*2+x0+1., zz.ravel()*2+z0+1.))
    big = _inside(q, GARDEN)
    for r in (GREENHOUSE, *PLASTIC):
        big &= ~_inside(q, corners(r, .4))
    # Grass paths between the plots, some of them overgrown.
    u, v = q[:, 0]*.68+q[:, 1]*.73, q[:, 0]*-.73+q[:, 1]*.68
    big &= ~((u % 13. < 1.7) | (v % 17. < 1.7)) & (Street._grain(q[:, 0]*.3, q[:, 1]*.3) < .72)
    # 16 marks weeded beds, darker than the soil of the private plots.
    out = weights(big.reshape(xx.shape), x0, z0)
    return [v+16 if k % 3 == 2 else v for k, v in enumerate(out)]


def furniture():
    out = ROAD.furniture()
    for more in (FOOT.furniture(), NIKI.furniture(), SPORT.furniture(), SOUTH.furniture()):
        for k in ("fences", "gates", "garages", "extra", "tunnels"):
            out[k] = out[k]+more[k]
    r = ROAD.rect
    f = FOOT.rect
    out["extra"] += [dict(rect=r[0], row=SPORT.spec((0, 0, 0, 0, *r[1:]))) for r in WORLD_EXTRA]
    out["gates"] += [dict(x=x, z=z, a=b, w=w, h=h, c=c, post=q, kind=k) for x, z, b, w, h, c, q, k in WORLD_GATES]
    out["posyolok"] = dict(frames=FRAMES, greenhouse=GREENHOUSE, tyres=TYRES, gas=GAS, rails=RAILS, gas_feet=[list(p) for p in GAS_FEET], plastic=PLASTIC, stakes=[list(p) for p in STAKES], planks=PLANKS, swing=SWING, hut=HUT, posts=LINE_POSTS, kerb=KERB, house17=SPORT.world[427836289][0], house16=SPORT.world[427836285][0], house8=SPORT.world[427836324][0], garage=WORLD_EXTRA[0][0])
    out["tufts"] = _uncut()
    out["works"] = dict(
        carport=r(161.4, -10.9, 6.2, 6.4), annex=r(222.6, -16.4, 8.4, 7.),
        deck=r(79.2, 11.4, 12.4, 4.6), cellar=[*r(186., 10.4, 10., 4.2), TERRACE], stair=[*r(179.2, 6.4, 3.4, 7.2), TERRACE],
        buttress=[*r(191.3, 18., .5, 19.), TERRACE], modern=r(139.8, -17.6, 11., 12.), hood=r(155.3, -10.7, 5.4, 3.), lean=r(226., 12.2, 5.6, 6.4),
        shed=f(16., -5.1, 21., 5.), porch=f(24., 16.6, 7.6, 2.8), pavilion=f(40.4, 14.4, 8., 7.),
        tiles=[[*r(134.6, 5.8, 31., 8.4)], [*r(184., 5.2, 12.6, 5.6)]],
        pits=[ROAD.at(s, 5.2) for s in (127., 135.4, 140.4, 145.2)],
        poles=[[[*ROAD.at(*p), h] for *p, h in run] for run in (
            [(40., 6., 8.), (72.9, 6.2, 8.4), (87.2, 7.6, 8.2), (100.4, 7.2, 8.2), (158.3, 6.6, 8.4), (191.6, 7.5, 8.2), (221.8, 7.3, 8.6)],
            [(67.7, -8.8, 8.4), (106., -6.4, 8.4), (141.2, -8.4, 8.), (156.4, -9.4, 8.4), (194., -6.4, 8.4), (208., -6., 8.2)])]
            + [[[x, z, h] for x, z, h in ((-665.8, -268.4, 8.4), (-675.4, -267.4, 8.4), (-702., -270., 8.2), (-728., -272.2, 8.2))]]
            + [[[*FOOT.at(*p), h] for *p, h in ((-12.4, 3.6, 8.6), (-.6, -1.9, 8.6), (18.8, .1, 8.4), (28.2, -1.8, 8.2), (58., -1.6, 8.2), (92., -1.8, 8.2))]],
        braces=[[-664.6, -266.9, -665.8, -268.4], [-674.2, -265.9, -675.4, -267.4], [*FOOT.at(2.4, -1.5), *FOOT.at(-.6, -1.9)], [*FOOT.at(-9.8, 4.6), *FOOT.at(-12.4, 3.6)]],
        gas=[[*FOOT.at(26.6, -1.9), .2], [*FOOT.at(26.6, -1.9), 5.4], [*FOOT.at(26.9, 7.4), 5.4], [*FOOT.at(26.9, 7.4), .2]])
    return out


def surfaces(paved, stone, dirt, x0, z0):
    for v in STREETS:
        v.surfaces(paved, stone, dirt, x0, z0)


def trees(tr, *rest):
    # One street must not move what another has just planted.
    fresh = []
    for v in STREETS:
        out = v.trees(tr, *rest)
        fresh.append(out[len(tr):])
        tr = out[:len(tr)]
    return np.vstack((tr, *fresh))


def verge(rows, clear, near, height):
    """Rows of highways.py keep six values."""
    for v in STREETS:
        rows = [p if len(p) == 6 else (p[0], height(complex(p[0], p[1]))-.122, *p[1:]) for p in v.verge(rows, clear, near)]
    return rows


def scrub(tr, ht, way, bm, x0, z0):
    """Light green wall of scrub along the path opposite Rizy Fakhretdina 15,
    panorama (-648,-245) of May 2025. New rows go to the end of the table."""
    from scipy.spatial import cKDTree
    line = np.array([(-641.3, -243.2), (-642.1, -244.9), (-658.1, -273.9), (-670.3, -290.8)])  # the path
    rng = np.random.default_rng(648)
    near = tr[np.hypot(tr[:, 0]+651, tr[:, 2]+270) < 50]
    placed, out = [tuple(p) for p in near[:, [0, 2]]], []
    for off in (3.3, 5.2, 7.6):
        for a, b in zip(line, line[1:]):
            u = (b-a)/np.linalg.norm(b-a)
            n = np.array((-u[1], u[0]))
            for s in np.arange(rng.uniform(0, 2.), np.linalg.norm(b-a), 2.7):
                x, z = a+u*s+n*(off+rng.uniform(-.4, .4))
                j, i = int(z-z0), int(x-x0)
                if way[j-1:j+2, i-1:i+2].max() > 40 or bm[j-1:j+2, i-1:i+2].max() > 20 or min(math.dist((x, z), p) for p in placed) < 1.45:
                    continue
                placed.append((x, z))
                kind, size = ((9, 1.7), (9, 1.9), (8, .5), (9, 1.6))[int(rng.integers(4))]
                y = float(np.ravel(ht(np.array([x]), np.array([z])))[0])-.12
                out.append((x, y, z, kind, size*rng.uniform(.9, 1.1), rng.uniform(0, 6.283)))
    print("Scrub on Lyzhnaya:", len(out), flush=True)
    return np.vstack((tr, np.array(out))).astype("<f4")
