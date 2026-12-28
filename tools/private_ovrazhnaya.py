"""The far Ovrazhnaya of the south-eastern settlement: broad gravel along the
ravine between open meadows and one plot at its lower end.

Drawn by the common class of tools/private_homes.py; the road, the meadow, roofs
and dug beds were measured on the overhead picture. One panorama stands 45 m from
the upper end (pan:atmos_jx1_1045, atmos_jx2_1068a): gravel without kerbs or
walks. The houses east of the meadow belong to the streets they stand on:
Klenovaya, Beryozovaya, Sirenevaya (tools/podlesny.py), Energetikov and
Solnechnaya (tools/private_far.py). Walls, windows and fences are estimates.
"""
from private_homes import Quarter,YARDS
from private_street import Street

LINES_OV = [(4218,1932),(4201.5,1968),(4185.5,2000),(4169.5,2027),(4160,2045),(4144.5,2077),(4133,2108),(4123.5,2140),(4111.5,2168),(4092,2193),(4060,2234),(4025,2282),(4000,2303),(3984,2322),(3965,2353),(3945,2385),(3918,2437),(3894,2489)]
LINES = dict(OV=Street(LINES_OV,7421))
HOMES = [tuple(r) for r in YARDS["ovrdal"]["homes"] if r[0] in (771857447,771857448)]
WEST = [(4178,1930),(4168,1965),(4145,2010),(4122,2050),(4104,2100),(4085,2160),(4040,2216),(3998,2266),(3960,2308),(3938,2342),(3890,2425),(3866,2485)]
EAST = [(4217,1989.5),(4202,2018),(4187.5,2046),(4183,2058),(4176,2062),(4146,2120),(4120,2162),(4113,2172),(4120,2184),(4140,2206),(4156,2214),(4126,2250),(4086,2222),(4061,2250.5),(4040,2281),(4026,2280)]
AREA = [(4218,1932),*EAST,(4008,2328),(3962,2400),(3930,2445),(3985,2470),(3965,2520),(3925,2512),(3880,2496),*WEST[::-1]]
YARDS["ovrdal"]["sheds"] = [q for q in YARDS["ovrdal"]["sheds"] if q[1]>2400]
QUARTER = Quarter("ovrdal",7429,LINES,HOMES,{},{},asphalt=(),
    low=True,bounds=(3862,1926,4222,2526),fade=(3866,1930,4218,2522),wires=("OV",),verges=True,area=AREA,
    # The crossing itself belongs to Solnechnaya, the plots by the lower bend to Energetikov.
    holes=[[(4199.5,1963.1),(4213.1,1935.8),(4214.2,1935.3),(4218.4,1936.7),(4221.5,1927.2),(4219.6,1926.5),(4219.2,1925.2),(4224.8,1917.1),(4231,1898.2),(4230.6,1897.5),(4216.8,1892),(4179,1892),(4177,1930),(4170,1953.9)],
        [(4021.1,2288.5),(4022.9,2289.7),(4023,2291),(4015.6,2298.1),(4004,2318.3),(4004.2,2319.1),(4179.1,2419.8),(4082.6,2272),(4082.1,2270.4),(4089.3,2258.2),(4089.4,2255.9),(4088.1,2254.3),(4073.1,2245.6),(4071.3,2245.3),(4069.5,2246.3),(4061.7,2259.3),(4060.6,2259.3),(4052.6,2255.1),(4031.3,2281.8),(4030.1,2282.1),(4026.1,2279.8)]],plain=True,
    # Open meadow on both sides of the road.
    clear=[[*WEST,*LINES_OV[::-1]],[(4201.5,1968),*EAST,(4025,2282),*LINES_OV[2:12][::-1]],
        [(3984,2324),(4006,2326),(3990,2350),(3960,2400),(3935,2445),(3918,2437),(3945,2385),(3965,2353)],[(3890,2486),(3918,2437),(3950,2452),(3935,2486),(3922,2506)]])
QUARTER.sweep = QUARTER.clear
SITES = QUARTER.sites
QUARTER.tracks(dict(OV=.8),faint=True)
