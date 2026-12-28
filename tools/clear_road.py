"""Street lamps must not stand on a carriageway.

Crossings, straightened lanes and moved nodes leave a lamp of one street on the
roadway of another; such a lamp is dropped, tests/scan in build/accepted lists them.
"""
from shapely import LineString, Point, STRtree


def blocked(streets, inside=.4):
    """Function of a point: does it lie on a carriageway, `inside` metres from its edge."""
    rows = [(LineString(s["p"]),(s.get("w") or 5.)*.5-inside) for s in streets if len(s["p"])>1]
    tree = STRtree([g for g,_ in rows])
    return lambda x,z:any(rows[k][0].distance(Point(x,z))<rows[k][1] for k in tree.query(Point(x,z).buffer(8.)))


def lamps(rows, streets):
    on = blocked(streets)
    out = [q for q in rows if not on(q[0],q[1])]
    print("Lamps taken off the carriageways",len(rows)-len(out),flush=True)
    return out
