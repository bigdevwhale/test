"""Private houses of Lesopitomnik between the edge of the wood and Khalikova.

Drawn by the common class of tools/private_homes.py; roofs, outbuildings,
crowns and dug beds were measured on the overhead picture, partial roofs were
completed by hand. No open panorama stands here: walls, windows, heights and
fences are estimates. Between the two rows runs a green lane without houses.
"""
from private_homes import Quarter,YARDS
from private_street import Street

LINES = dict(
    LC=Street([(1782.5,2000),(1784,2025),(1787,2062),(1789.3,2100),(1793,2137),(1796.6,2175),(1799.5,2212),(1800.5,2260)],7401),
    LE=Street([(1851,1950),(1861,1967),(1865,2000),(1868.5,2035),(1870.5,2062),(1875.3,2095),(1879.5,2125),(1886,2157),(1883.5,2187),(1887.5,2222),(1884,2250),(1876,2264)],7403),
    LB=Street([(1876,2264),(1840,2265),(1800.5,2260),(1762.5,2257.5),(1737,2254),(1727,2246)],7405),
    LW=Street([(1727,2246),(1725,2225),(1723,2192),(1719,2168),(1715,2132),(1710,2105),(1707,2080),(1710,2052)],7407),
    LT=Street([(1710,2052),(1737,2041),(1762,2017),(1782.5,2000),(1791,1986.5),(1820,1970),(1851,1950)],7409),
    LG=Street([(1819.5,1978),(1823.7,2002),(1827,2045),(1831,2081),(1836,2113.6),(1841,2152),(1843,2181)],7411))
HOMES = [tuple(r) for r in YARDS["lesop"]["homes"]]
AREA = [(1702,2058),(1709,2046),(1736,2037),(1759,2014),(1779,1998),(1788.5,1984),(1818,1966),(1849,1946),(1866,1948),(1886,2010),(1900,2110),(1905,2190),(1905,2240),(1890,2280),(1840,2273),(1728,2264),(1716,2246),(1711,2180),(1700,2100)]
QUARTER = Quarter("lesop",7413,LINES,HOMES,{},{},asphalt=(),
    low=True,
    bounds=(1696,1942,1909,2284),fade=(1700,1946,1905,2280),wires=("LC","LE"),verges=True,area=AREA,plain=True,
    # Mown edge between the eastern road and the wood.
    clear=[[(1857,1950),(1865,1966),(1869,2000),(1872.5,2035),(1874.5,2062),(1879.3,2095),(1883.5,2125),(1890,2157),(1887.5,2187),(1891.5,2222),(1888,2251),(1880,2267),(1890,2279),(1904,2240),(1904,2190),(1899,2110),(1885,2010),(1866,1949)]])
QUARTER.green = {"LG"}
QUARTER.sweep = QUARTER.clear
SITES = QUARTER.sites
# Two ruts on the earth roads, the broad pale middle road shows only faint bands.
QUARTER.tracks(dict(LE=.55,LW=.35,LB=.4))
QUARTER.tracks(dict(LC=.4,LT=.4),faint=True)
