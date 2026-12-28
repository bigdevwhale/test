"""Private houses of Svobody, Devonskaya, the west side of Budyonnogo and the
near part of Khalikova.

Drawn by the common class of tools/private_homes.py; roofs, outbuildings,
crowns and dug beds were measured on the overhead picture. Panoramas of May
2025 (pan:ks_s1179a-f, ks_s1128a-d, atmos_s1029_b1, atmos_s1029_2) show the
crossings only; every house that is not in SEEN is an estimate.
"""
import math
from private_homes import Quarter,YARDS,LILAC,APPLE,HAZEL,MAPLE
from private_street import Street

LINES = dict(
    S=Street([(1933,1288),(1881,1364),(1770,1544),(1653,1728),(1491,1981),(1460,2026),(1386,2130),(1347,2203),(1346,2215),(1406,2242)],2179),
    D=Street([(2007,1309),(1944,1407),(1832,1584),(1718,1767),(1590,1976),(1576,1998),(1529,2076),(1471,2158),(1406,2242)],2029),
    BU=Street([(1984,1430),(1873,1616),(1758,1792),(1618,1995),(1576,2070)],2128),
    KH=Street([(2047,1466),(1965,1613),(1940,1674),(1915,1712),(1822,1833),(1692,2016)],2067),
    C1=Street([(1838,1333),(1881,1364),(1944,1407),(1984,1430),(2047,1466)],3001),
    C2=Street([(1710,1513),(1770,1544),(1832,1584),(1873,1616)],3002),
    C3=Street([(1605,1702),(1653,1728),(1716.4,1769.6),(1758,1792),(1822,1833)],3003),
    C4=Street([(1491,1981),(1535,1993),(1568,2001)],3004),
    C5=Street([(1590,1976),(1618,1995),(1692,2016)],3005))


def _h(wall, fabric, roof, top, eaves=2.95, rise=None, **more):
    out = dict(wall=wall,fabric=fabric,roof=roof,top=top,eaves=eaves,**more)
    if rise:out["rise"] = rise
    return out


SEEN = {
    # Svobody and the first cross lane (pan:ks_s1179a)
    31505379:_h("8a5f3c","siding_wall","gableend","4a423f",3.,3.6,trim="e6e4dc",verge="4a3a32"),
    31505476:_h("4f7f9c","planks","gableend","5c5a55",2.8,2.7),
    # Budyonnogo (pan:ks_s1128a)
    31505502:_h("d8bd85","brickw","gable","5a443c",3.,2.8,verge="4a3630",porch=0),
    31505500:_h("8a4034","brickw","gable","5e4640",2.9,2.7,verge="d9d6cc"),
    # Devonskaya 66: grey brick garage storey, dark green mansard (pan:atmos_s1029_b1)
    31505384:_h("aaa39a","brickw","gableend","2b4b4b",2.8,2.9,rect=[1880.7,1484.2,12.6,14.,-1.0124],socle="8d877c",quoin="a5482f",trim="a5482f",verge="2b3b3b",porch=0,
        wing=["right",.43,4.2,"33443f","siding_wall","hip",2.75],win=[],bays=[[-3.5,2.9,2.15,"3a2e2c"]],arches=[[-2.8,3.,.95,1.55,"e4e4df"],[-.35,.42,1.05,2.25,"4a3028"]]),
    31505385:_h("3f7fa0","planks","gableend","4f6f88",2.8,2.6,trim="dfe2de"),
    31505383:_h("d9b9a4","plaster","gable","d5d6d3",2.8,2.7),
    # Second cross lane (pan:ks_s1179b)
    31505432:_h("5f4a3a","planks","gable","8d9694",2.8,2.7),
    31505391:_h("d6b673","brickw","gable","56544c",2.8,2.6,verge="3b6a94",trim="3b6a94"),
    # Budyonnogo, white walls with blue frames under a grey mansard (pan:ks_s1128b)
    31505518:_h("e3e5e6","plaster","gambrel","7f93a3",2.9,3.9,gable="8d9ba3",trim="2f55b0",verge="2f55b0"),
    31505520:_h("d9cdb4","plaster","gable","5f4a40",2.7,2.4),
    # Devonskaya 92: crimson and white stripes, crimson pyramid roof (pan:atmos_s1029_2)
    31505444:_h("c5beb4","brickw","hip","9a2436",5.55,4.,rect=[1739.5,1709.4,13.,13.,-1.0008],trim="b03040",verge="8a2032",porch=0,wing=["right",.385,2.9,"c5beb4","brickw","flat"],
        win=[[-4.95,3.85,1.9,1.35],[-2.,3.85,1.9,1.35]],dormer=[-2.5,.85,1.25,1.7],
        shop=dict(x=-2.85,w=9.5,deep=.8,h=2.95,tones=["9a2436","e9e6e2",9],pane=[-3.5,1.35,3.,1.5],hood=["1f97a6",-7.6,-1.95],lean="9a2436",loggia=[2.95,2.9,3.,3.,"3fb5b0","e9e9e4"])),
    # Third cross lane (pan:ks_s1179c)
    31505655:_h("e2e3df","plaster","gableend","2f6a50",2.9,3.4,verge="2f6a50"),
    # Budyonnogo (pan:ks_s1128)
    31505625:_h("e9e6da","siding_wall","gable","a3323a",3.,2.7,verge="efece0",trim="e9e9e4",porch=0),
    31505624:_h("3a7fc0","planks","gableend","a3a8a8",2.7,2.5,verge="3a7fc0"),
    # Svobody 134 and its neighbour (pan:ks_s1179)
    31505639:_h("8b8f8e","planks","gable","5f7488",3.,2.5,rect=[1623.,1887.5,10.5,9.6,-1.0124],trim="e4e2da",socle="dcdcd6",porch=0,win=[[-3.5,1.1,1.15,1.3],[-.5,1.1,1.15,1.3],[3.3,1.1,1.5,1.3]],
        panels=[[-1.85,.62,6.2,2.2,"5e2a1e"],[3.35,.62,3.2,2.2,"5e2a1e"],[-2.,1.12,1.7,1.26,"b09a82"]]),
    31505641:_h("3f7396","planks","gable","6a3f3a",2.8,2.5,trim="dfe2de"),
    # Svobody 140A: long cream house under dark brown tiles (pan:ks_s1179d)
    31505644:_h("e0d3b4","siding_wall","gable","4a3a38",2.9,2.9,rect=[1570.,1967.5,17.,9.5,-1.0124],n=5,trim="4a3c34",verge="3f3230",porch=0),
    # End of Budyonnogo (pan:ks_s1128d)
    31505713:_h("bd6238","brickw","gableend","2a6e50",2.9,4.,gable="a89f90",front=(-1.,-.55),verge="5a3f34",porch=0,veranda=[-3.1,3.4,2.2,"8a4a34","3f2c28"]),
    31505712:_h("bd6238","brickw","gable","6a4236",2.8,2.6),
    # End of Svobody (pan:ks_s1179e)
    31505708:_h("b9a690","brickw","gableend","5a5f66",4.3,3.5,rect=[1458.3,2143.,8.,10.,-.8],front=(.7,.7),trim="efeee8",verge="efeee8",gable="35343a",porch=0,win=[[-2.2,1.1,1.5,1.5],[1.,4.1,2.2,1.25]],veranda=[.6,6.8,2.5,"efeee8","4a4a4e"]),
    31505709:_h("cfd0cc","plaster","gableend","788ca8",2.8,2.4),
    -400353:_h("d9cfae","plaster","gambrel","b9c2bd",3.,3.9),
}
FENCE = {
    31505379:("5a3a2e","3f2a22","sheet",1.7),31505476:("8a8072","6d655a","picket",1.4),
    31505502:("d9c39a","a5673f","block",1.8),31505432:("a9aeae","7d8184","sheet",1.9),
    31505385:("2f9c8c","257a6e","picket",1.4),31505383:("2f5a4a","24463a","sheet",1.4),
    31505518:("4a86c0","3a6a9a","mesh",1.3),31505520:("6f7a78","5a625f","mesh",1.3),
    31505625:("33302e","e0b978/8e2f2c","bars",1.6),31505624:("3a78c0","2f629c","sheet",1.6),
    31505639:("6a7a70","4f5a54","mesh",1.3),31505641:("2f9c8c","257a6e","picket",1.4),
    31505644:("5e2f28","45221e","sheet",1.8),31505713:("2a8a78","a5563a","sheet",1.7),
    31505712:("a9aeae","7d8184","sheet",1.7),31505655:("2a8a5a","24603f","sheet",1.6),31505453:("2f7a5a","24463a","sheet",1.6),31505709:("8c9396","6a6f71","sheet",1.7),31505384:("2b3836","242c2a","sheet",2.),31505708:("5a3230","8a6a52","sheet",1.9),
}
# Garages of the panoramas: two at Svobody 134, a whitewashed one on the third crossing.
LINES["D"].boxes_world = [([1622.9,1900.9,3.7,6.,-1.0124],2.15,"cdc6b4","plaster","4a2a22","7a746a","flat",1),([1625.6,1898.,3.,5.5,-1.0124],2.1,"dcddd8","steel_wall","d9dad5","c9cac6","flat",1),
    ([1714.5,1759.7,3.6,7.2,-.963],2.3,"f0efe8","plaster","2a7a60","7a756c","flat",1)]
# Flat shapes of the overhead picture that belong to the houses themselves or are bushes.
YARDS["svoboda"]["sheds"] = [q for q in YARDS["svoboda"]["sheds"] if min(math.dist(q[:2],p) for p in ((1881.,1487.9),(1882.6,1481.5),(1624.6,1888.3),(1943.5,1392.2),(1462.7,2147.5),(1454.3,2136.1)))>1.]
QUARTER = Quarter("svoboda",5179,LINES,[tuple(r) for r in YARDS["svoboda"]["homes"]],SEEN,FENCE,
    low=True,
    bounds=(1300,1255,2055,2265),fade=(1304,1259,2051,2261),wires=("S","D","BU","KH"),verges=True,
    # Grass before the grey corner fence (pan:ks_s1179b) and beside the whitewashed garage.
    clear=[[(1830.,1590.),(1824.2,1590.2),(1797.,1572.6),(1800.,1567.)],[(1711.,1773.4),(1707.4,1770.9),(1684.,1755.6),(1686.4,1752.)],
        # Drive before the two garages (pan:ks_s1179).
        [(1631.5,1899.6),(1626.2,1907.6),(1620.,1903.5),(1625.8,1894.6)],
        # Lawn round the chestnuts (pan:ks_s1128b) and the corner before number 31505713 (pan:ks_s1128d).
        [(1808.,1609.),(1824.,1606.5),(1829.,1611.),(1819.,1633.),(1805.,1633.)],[(1566.,2002.),(1584.,1990.),(1589.,1996.),(1581.,2008.),(1578.,2021.),(1566.,2022.)]],
    # Open before the houses that the panoramas show whole.
    bald=[[(1455,2146),(1462,2139),(1476,2146),(1467,2160),(1457,2156)],[(1585,1980),(1588,1968),(1572,1956),(1560,1972),(1568,1990)],[(1829,1592),(1812,1579),(1801,1592),(1812,1604)],[(1895,1489),(1893,1476),(1876,1470),(1870,1488),(1880,1499)]],
    plants=[(1819.2,1620.3,APPLE,1.2),(1813.6,1625.2,APPLE,1.1),(1585.4,2003.6,MAPLE,.8),(1938.,1397.,HAZEL,1.4),(1934.5,1394.,LILAC,1.3),(1941.,1394.,HAZEL,1.1)],
    # Concrete poles where the panoramas show them.
    stand={(1911.5,1466.3):(1916.,1474.5,1),(1892.8,1495.9):(1876.,1505.4,1),(1838.8,1581.3):(1821.,1588.5,1),(1762.7,1703.4):(1749.6,1706.5,1),
           (1725.65,1762.85):(1715.5,1761.5,1),(1652.5,1882.2):(1654.9,1879.,1),(1634.2,1912.):(1622.3,1908.4,1),(1462.3,2176.3):(1454.3,2161.7,1)})
SITES = QUARTER.sites
QUARTER.extra = [([(1821.6,1593.3),(1823.5,1590.1),(1812.,1582.7),(1800.,1574.9)],"sheet",1.8,"a9aeae","7d8184",1),
    ([(1707.4,1771.2),(1696.,1763.7),(1684.6,1756.2)],"picket",1.3,"7a6a58","5a4c3f",1),([(1709.9,1758.4),(1697.4,1750.2)],"sheet",1.7,"2f8a5c","2a6a4a",1),
    ([(1887.1,1487.2),(1890.,1481.9)],"sheet",2.4,"2b3836","242c2a",1)]
# Guards of the chestnuts, mesh and gate behind them (pan:ks_s1128b).
for _x,_z in ((1819.2,1620.3),(1813.6,1625.2)):
    QUARTER.extra.append(([(_x-.3,_z-.3),(_x+.3,_z-.3),(_x+.3,_z+.3),(_x-.3,_z+.3),(_x-.3,_z-.3)],"picket",1.05,"3fa3a8","338a90"))
QUARTER.extra += [([(1829.4,1607.6),(1823.8,1615.8)],"mesh",1.3,"3f6fc0","33589a",1),([(1823.8,1615.8),(1818.2,1622.4)],"mesh",1.3,"5a5f5c","4a4e4c",1),([(1816.9,1624.),(1814.2,1627.9),(1811.4,1632.4)],"mesh",1.3,"5a5f5c","4a4e4c",1),
    # Grey sheets up to the corner, teal gates between brick posts (pan:ks_s1128d).
    ([(1591.8,1983.6),(1583.2,1996.1),(1580.1,2005.),(1575.5,2009.9)],"sheet",1.75,"a3a8a8","7d8184",1),([(1573.6,2017.4),(1572.2,2021.),(1569.8,2026.6)],"sheet",1.7,"1f8f80","a5563a",1)]
QUARTER.leaves += [(1817.5,1623.2,2.28,1.35,1.3,"c08f45","8a6a3a","picket"),(1575.4,2011.2,1.62,1.3,1.75,"1f8f80","a5563a","sheet"),(1574.6,2014.8,1.85,4.,1.75,"1f8f80","a5563a","sheet")]
for _g in QUARTER.boxes:
    if _g["wall"]=="f0efe8":_g["flake"] = 1
QUARTER.tracks(dict(S=.35,D=.7,BU=.5,C1=.4,C2=.4,C3=1.))
