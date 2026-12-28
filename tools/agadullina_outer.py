"""Agadullina street from Promyshlennaya to the filling station and the car base.
This half lies on the map of the outer city (tools/build_city.py).

Seen on street panoramas (keys pan:atmos_s1122_b1, _b4, _b6, _b7, _2, _4 and
pan:ks_s1079h303936915, May 2025, _2 undated autumn): fronts of 18, 20A, 25B,
25V, 15A, the painted hall at the corner. Everything marked `aerial` is known
from the overhead picture only, its walls and heights are estimates.
Records are those of tools/agadullina.py: local z looks out of side 0, local x
runs to the viewer's right.
"""
import math
import numpy as np
import agadullina as north
from agadullina import _row,_inside,corners,GRAVEL,ASPHALT,MAPLE,LINDEN,BIRCH,ROWAN,LILAC,HAZEL
from private_street import Street

ROAD = Street([(1511.,541.7),(1547.,582.),(1624.,670.),(1690.,745.),(1694.,775.),(1672.,854.),(1634.,982.),(1604.,1101.)],1124)
ROAD.verge_width = 5.9
SPRUCE = 2
GREEN,TILE = "3f9a45",("3f7fc4","59a548","e2b93b")


def _doors(side, xs, w, h, tint):
    return [[side,x,.05,w,h,"gate",tint] for x in xs]


def _lockups(sides, w, n):
    """Garage doors of a cooperative: every bay its own colour."""
    tints = "5b6a63","7a5a48","56606e","6e3f36","4c5a4a","777a78"
    return [[s,round(w*((i+.5)/n-.5),2),.05,2.5,2.15,"gate",tints[(i*5+s*3+i//3)%6]] for s in sides for i in range(n)]


def _tiles():
    """Coloured blocks between white ones on the ground floor of 25B."""
    out = []
    for r in range(5):
        for c in range(14):
            k = (c*7+r*11+c*r*3)%9
            if k<4:
                out.append([0,round(-1.55+c*1.33,2),round(.62+r*.56,2),1.3,.54,.17,TILE[k%3],"enamel"])
    return out


SITES = {
    # Number 18: white panels under a tall green fascia, hipped roof with dormers.
    254907383: [dict(rect=[1682.7,698.46,50.7,21.3,.87],eaves=4.95,wall="dedbd0",fabric="concrete_panel",roof="hip",rise=4.,top="4b9c4d",verge="3a8a3f",socle=[.35,"a09a90"],
        panels=[[s,0.,2.95,w,1.95,.34,GREEN,"steel_wall"] for s,w in ((0,51.4),(1,22.),(2,51.4),(3,22.))]
            +[[0,16.2,1.95,3.6,.6,.06,"a8623c","planks"],[1,2.,1.,3.,1.5,.1,"b3322c"]],
        open=[[0,x,.55,w,1.85,"panes",n] for x,w,n in ((-16.2,3.,3),(-10.8,3.4,3),(-5.1,3.3,3),(.4,3.,3),(5.4,2.4,2),(10.7,2.3,2))]
            +[[0,-20.8,.55,2.8,1.85,"panes",3]]+[[1,-5.,.2,1.7,2.3,"glassdoor","dfe2e1"],[1,5.6,.6,3.,1.8,"panes",3]]+_row(2,6,-23.,23.,.9,1.9,1.4),
        dormers=[[0,x,"tri"] for x in (-13.3,-2.5,8.6)])],
    # Shop of the filling station 20A. The survey outline lies 9 m north of the real one.
    303939782: [dict(rect=[1673.5,937.5,13.2,12.4,.31],eaves=3.75,wall="979c98",fabric="stone",roof="flat",top="6d7470",coping="eceeec",socle=[.2,"8b8d8a"],
        panels=[[3,-4.2,.3,3.6,3.2,.09,"3d4a44","enamel"],[3,-4.7,.9,1.9,1.9,.13,"63b04a","enamel"],[3,0.,3.5,12.8,.26,.2,GREEN,"enamel"],[0,0.,3.5,13.6,.26,.2,GREEN,"enamel"]],
        open=[[3,2.2,.25,7.2,2.95,"panes",6],[0,-1.2,.25,9.2,2.95,"panes",7],[0,4.9,.2,1.8,2.7,"glassdoor","dfe2e1"]])],
    # Two storeys of brown brick, a tiled ground floor on the right.
    303941477: [
        dict(rect=[1605.9,935.5,35.,11.4,-1.29],eaves=7.7,wall="94796a",fabric="brickw",roof="flat",top="3b3537",socle=[.4,"7c756e"],
            panels=[[0,7.,.6,18.8,2.85,.12,"ebeae4"],[0,-10.4,.1,6.6,3.3,.05,"b9b0a8"],[0,-13.9,.2,1.1,2.9,.09,"d8cfc9"],[0,-10.2,3.35,8.,.3,.12,"c0564a"]]+_tiles(),
            open=[[0,x,4.75,1.9,1.55,"window"] for x in (-15.6,-11.9,-6.1,-2.9,.4,3.7,7.,10.4,13.7)]+[[2,x,4.75,1.9,1.55,"window"] for x in (-13.,-8.,-3.,2.,7.,12.)]
                +[[0,-10.4,.15,4.9,2.9,"gate","8d929b"],[0,-4.5,.15,2.9,2.5,"gate","4c4f52"],[0,3.,1.35,2.9,1.2,"panes",3],[0,8.,1.35,2.9,1.2,"panes",3],
                  [0,16.9,.3,1.1,2.2,"door","3c3f45"]],
            lean=[[0,16.6,2.75,2.6,1.1,"4f7d58"]]),
        dict(rect=[1596.6,929.,21.,4.8,-1.29],eaves=3.2,wall="b7b1a5",fabric="stone",roof="shed",top="7e95a0",socle=[.3,"85827b"],
            open=[[2,x,.1,2.6,2.3,"gate","5b6470"] for x in (-6.,0.,6.)],aerial=1),
        # Long workshop behind the car park.
        dict(rect=[1534.,925.8,46.,15.4,.02],eaves=4.7,wall="d9d3c4",fabric="stone",roof="gable",rise=1.3,top="86867d",socle=[.4,"85827b"],
            open=[[0,x,1.6,2.6,1.4,"panes",3] for x in (-19.,-9.,2.,12.)]+_doors(0,(-14.,-3.5,7.,18.),3.2,3.2,"66717a"),aerial=1)],
    # Office of white panels with a blue band; workshops with a teal roof and the
    # long whitewashed garage behind, burnt black round its gates.
    303941338: [
        dict(rect=[1617.,969.3,22.,15.5,-1.31],eaves=4.3,wall="dcddd6",fabric="siding_wall",roof="flat",top="b9b1a0",coping="5a6f9c",socle=[.55,"8b8d93"],
            panels=[[s,0.,3.7,w,.45,.05,"6d86b4","enamel"] for s,w in ((0,22.),(1,15.5),(3,15.5))],
            open=[[0,x,1.35,1.35,1.45,"window"] for x in (-9.2,-6.6,-1.2,1.4,4.,6.6,9.2)]+[[0,-3.9,.3,1.2,2.2,"door","dfe3e4"]]+[[1,4.6,2.2,1.2,.8,"window"]],
            steps=[[0,-3.9,2.2,1.4,.45]]),
        dict(rect=[1611.3,992.,20.,11.5,-1.31],eaves=3.5,wall="9a9c9c",fabric="steel_wall",roof="gable",rise=2.5,top="2f7d86",socle=[.3,"85827b"],verge="5f7476",
            open=[[2,2.,.15,1.3,2.5,"gate","25282b"],[2,-6.,.15,3.2,2.8,"gate","6b7274"],[1,0.,1.2,1.4,1.2,"window"]]),
        dict(rect=[1567.,968.7,64.,23.,.02],eaves=4.1,wall="d8d4c8",fabric="stone",roof="gable",rise=1.5,top="4c4547",socle=[.55,"6d675f"],verge="8f9290",
            panels=[[0,x,.1,4.6,3.45,.03,"4d4744","stone"] for x in (14.4,23.3,-.6)],
            open=[[0,x,.1,3.7,2.95,"gate","2b2928"] for x in (-24.,-9.,-.6,14.4,23.3)]+[[0,16.,.12,1.5,1.9,"plate","b53a36"],[0,25.2,.12,1.2,2.4,"plate","8c2f2c"]]
                +[[0,x,1.25,1.05,1.5,"plate","8f9697"] for x in (-29.,-19.,-15.,5.,7.7,9.7,18.,20.,26.9,30.4)]),
        dict(rect=[1603.6,969.5,10.,20.,.02],eaves=4.9,wall="8f979c",fabric="siding_wall",roof="flat",top="8aa0a8",socle=[.4,"6d675f"],
            open=[[0,2.2,.15,1.1,2.1,"door","4fa39a"],[0,-2.,2.4,1.4,.8,"window"]]),
        dict(rect=[1531.4,969.,7.6,24.4,.02],eaves=4.7,wall="c9c5b9",fabric="stone",roof="flat",top="a5a89d",socle=[.4,"6d675f"],
            open=[[3,0.,.1,3.4,3.2,"gate","5f6a70"]],aerial=1)],
    303941666: [
        dict(rect=[1596.2,1053.5,45.,13.4,-1.3],eaves=4.1,wall="d6cfbf",fabric="plaster",roof="gable",rise=3.1,top="373fa6",socle=[.5,"85827b"],verge="e0ded6",
            open=_row(0,9,-21.5,21.5,1.4,1.5,1.4)+[[2,x,.1,3.,2.9,"gate","5b6a86"] for x in (-15.,-5.,5.,15.)],aerial=1),
        dict(rect=[1539.4,1022.,13.6,9.4,-1.27],eaves=3.6,wall="cdc8bb",fabric="plaster",roof="gable",rise=2.4,top="2b37b4",socle=[.4,"85827b"],
            open=[[0,-3.,1.3,1.4,1.3,"window"],[0,2.6,.1,2.8,2.7,"gate","5b6a86"]],aerial=1)],
    303941667: [dict(rect=[1604.2,1020.4,22.,11.4,-1.3],eaves=3.9,wall="d6cfbf",fabric="plaster",roof="hip",rise=2.7,top="2f3a9e",socle=[.5,"85827b"],
        open=_row(0,5,-10.,10.,1.4,1.4,1.4)+[[1,0.,.3,1.3,2.2,"door","5b6a86"]],aerial=1)],
    # Brick store beside the road, a red board on its end.
    354070604: [dict(rect=[1622.4,902.8,18.,8.8,.27],eaves=4.2,wall="93503d",fabric="brickw",roof="flat",top="4a4244",socle=[.3,"85786c"],
        boards=[[0,2.6,2.,3.2,1.9,"b5312c","ead9d2"]],open=[[0,-5.,.1,2.8,2.6,"gate","5a4038"]])],
    # Number 15A: loggias between brick piers over the whole court side.
    254907443: [dict(rect=[1555.4,805.3,40.,19.,.7316],eaves=17.,wall="b4543a",fabric="brickw",roof="gable",rise=3.4,top="7f999b",socle=[.75,"b7ab98"],verge="cfd2cf",
        open=[[0,x,round(1.45+3.25*k,2),w,1.75,"loggia",n] for k in range(5) for x,w,n in ((-17.8,3.8,3),(-12.,6.2,5),(-5.1,6.3,6),(1.6,6.1,5),(8.4,6.1,5),(15.4,6.3,6))]
            +[[2,round(-17.4+5.8*i,2),round(1.5+3.25*k,2),1.5,1.5,"window"] for k in range(5) for i in range(7) if i not in (1,5)]
            +[[2,x,round(3.1+3.25*k,2),1.2,1.3,"window"] for k in range(4) for x in (-11.6,11.6)]+[[2,x,.2,1.2,2.2,"door","4a4f57"] for x in (-11.6,11.6)]
            +[[s,0.,round(1.5+3.25*k,2),1.4,1.5,"window"] for k in range(5) for s in (1,3)],
        lean=[[2,x,2.55,2.6,1.4,"6d7f82"] for x in (-11.6,11.6)])],
    # Rear half of number 15 under a red roof.
    254907590: [dict(rect=[1564.95,712.37,24.55,16.99,.86],eaves=8.4,wall="d6c8b2",fabric="plaster",roof="gable",rise=2.4,top="b83a32",socle=[.6,"85827b"],
        open=[q for y in (1.4,4.2,6.6) for s in (0,2) for q in _row(s,6,-11.5,11.5,y,1.5,1.3)],aerial=1)],
    # Hall on the corner of Promyshlennaya: turquoise panels with pale ovals.
    303936915: [
        dict(rect=[1512.6,641.3,76.,18.2,2.455],eaves=8.2,wall="8fbf9c",fabric="concrete_panel",roof="gable",rise=1.5,top="4b4447",socle=[.5,"9b9484"],verge="6d655c",
            ovals=[[0,round(-12.1+6.2*i,2),5.4,3.02,1.78,"cdc9bb"] for i in range(-3,8)]
                +[[0,round(-34.+5.3*i+.62*j*(1 if i%2 else -1),2),round(1.6+1.1*(i*7%5)/4.+.34*((i+j*2)%3-1),2),round(.34+.17*((i+j)%4),2),round(.16+.13*((i*2+j)%3),2),"b99a8c"] for i in range(13) for j in range(5)],
            open=[[0,round(-12.1+12.4*i,2),4.95,4.8,1.2,"panes",4] for i in range(-1,4)]+_doors(2,(-24.,-4.,18.),4.,4.2,"6b7672")),
        dict(rect=[1558.3,650.5,53.7,16.8,-2.256],eaves=8.2,wall="a9c1b4",fabric="concrete_panel",roof="gable",rise=1.5,top="4b4447",socle=[.5,"9b9484"],verge="6d655c",
            open=[[0,round(-22.+7.4*i,2),4.95,4.4,1.2,"panes",4] for i in range(7)]+_doors(2,(-12.,6.),4.,4.2,"6b7672"),aerial=1)],
    # Lock-up garages. The survey gives them two to five storeys, the picture
    # from above shows single rows with roofs patched bay by bay.
    583471573: [dict(rect=[1594.93,826.74,47.7,5.6,.27],eaves=2.55,wall="b3aa9b",fabric="stone",roof="patch",bays=13,top="8b8a84",socle=[.15,"7d776d"],open=_lockups((0,),47.7,13),aerial=1)],
    583471468: [dict(rect=[1582.78,857.27,36.1,12.6,-1.25],eaves=2.6,wall="b3aa9b",fabric="stone",roof="patch",bays=10,double=1,top="8b8a84",socle=[.15,"7d776d"],open=_lockups((0,2),36.1,10),aerial=1)],
    583471527: [dict(rect=[1600.72,866.39,42.8,14.4,1.91],eaves=2.6,wall="ada598",fabric="stone",roof="patch",bays=12,double=1,top="8b8a84",socle=[.15,"7d776d"],open=_lockups((0,2),42.8,12),aerial=1)],
    583471672: [dict(rect=[1615.6,877.,54.,6.8,-1.25],eaves=2.55,wall="b3aa9b",fabric="stone",roof="patch",bays=15,top="8b8a84",socle=[.15,"7d776d"],open=_lockups((2,),54.,15),aerial=1)],
    583471690: [dict(rect=[1567.6,896.4,62.,6.6,3.26],eaves=2.8,wall="a79a8a",fabric="brickw",roof="patch",bays=15,top="77706c",socle=[.15,"7d776d"],open=_lockups((0,),62.,15),aerial=1)],
    354067936: [dict(rect=[1639.6,861.2,21.6,11.4,.27],eaves=3.7,wall="d2cbbb",fabric="plaster",roof="hip",rise=2.3,top="2c35a2",socle=[.4,"85827b"],
        open=_row(0,5,-10.,6.,1.3,1.5,1.4)+[[0,8.,.3,1.2,2.2,"door","dfe3e4"]]+_row(1,2,-5.,5.,1.3,1.4,1.4),aerial=1)],
    583471285: [
        dict(rect=[1516.9,827.4,53.6,13.3,.56],eaves=4.3,wall="cdbfaa",fabric="plaster",roof="gable",rise=2.4,top="b01c2a",socle=[.4,"85827b"],
            open=_row(0,8,-26.,10.,1.4,1.5,1.4)+_doors(0,(13.,18.5,24.),3.2,3.,"6b6f74")+_row(2,9,-26.,26.,1.5,1.5,1.3),aerial=1),
        dict(rect=[1548.4,847.2,20.6,13.3,.56],eaves=4.1,wall="bdb5a6",fabric="stone",roof="gable",rise=1.5,top="4a4144",socle=[.4,"85827b"],
            open=_doors(0,(-7.,-1.,5.),3.2,3.,"6b6f74"),aerial=1)],
    # Industrial halls on both sides, one storey each on the overhead picture.
    254907473: [dict(rect=[1603.71,611.91,58.3,13.5,.86],eaves=5.,wall="b48c78",fabric="brickw",roof="gable",rise=1.7,top="5a4f4d",socle=[.5,"8b857b"],
        open=_row(0,13,-28.5,28.5,2.1,1.7,1.5)+_doors(2,(-20.,-7.,7.,20.),3.6,3.6,"66717a"),aerial=1)],
    254907367: [dict(rect=[1687.53,658.58,103.1,19.3,-2.31],eaves=6.2,wall="c3bba9",fabric="concrete_panel",roof="gable",rise=2.2,top="594d4b",socle=[.5,"8b857b"],
        open=[[2,round(-48.+8.*i,1),3.2,5.6,1.5,"panes",4] for i in range(13)]+[[0,round(-46.+18.4*i,1),.1,4.2,4.4,"gate","66717a"] for i in range(6)],aerial=1)],
    254907392: [dict(rect=[1747.77,614.64,80.,14.4,-.71],eaves=5.,wall="b4b7b3",fabric="steel_wall",roof="gable",rise=2.4,top="98a4a4",socle=[.4,"8b857b"],
        open=[[0,round(-32.+16.*i,1),.1,4.2,4.,"gate","5f6a70"] for i in range(5)],aerial=1)],
    254907536: [dict(rect=[1698.27,541.89,47.9,17.4,2.44],eaves=6.,wall="a9b3ac",fabric="steel_wall",roof="gable",rise=2.6,top="8fa39e",socle=[.4,"8b857b"],
        open=[[1,0.,.1,4.6,4.6,"gate","5f6a70"],[3,0.,.1,4.6,4.6,"gate","5f6a70"]],aerial=1)],
    254907363: [dict(rect=[1519.28,716.84,62.1,13.8,-2.32],eaves=6.4,wall="cdc6b8",fabric="plaster",roof="gable",rise=2.6,top="b01c2a",socle=[.5,"8b857b"],
        open=[q for y in (1.4,4.2) for s in (0,2) for q in _row(s,12,-30.,30.,y,1.6,1.4)],aerial=1)],
    254907459: [dict(rect=[1495.09,776.45,72.9,19.5,2.4],eaves=6.,wall="c3bba9",fabric="concrete_panel",roof="flat",top="504a4b",socle=[.5,"8b857b"],
        open=[[s,round(-32.+8.*i,1),3.,5.4,1.5,"panes",4] for s in (0,2) for i in range(9)],aerial=1)],
    # Five storeys behind the spruces, pale walls and a green hipped roof.
    31142277: [dict(rect=[1741.26,821.88,53.8,14.4,2.4],eaves=14.6,wall="cdc8c0",fabric="plaster",roof="hip",rise=3.8,top="62ab78",socle=[.8,"857f78"],verge="5a9a6c",
        open=[[s,round(-24.6+4.1*i,2),round(1.6+2.75*k,2),1.55,1.45,"window"] for s in (0,2) for k in range(5) for i in range(13) if not (s==0 and k==0 and i==6)]
            +[[s,0.,round(1.6+2.75*k,2),1.4,1.45,"window"] for k in range(5) for s in (1,3)]+[[0,0.,.5,1.7,2.4,"glassdoor","dfe2e1"]],
        lean=[[0,0.,3.,4.2,2.,"4f8f63"]],steps=[[0,0.,3.6,1.6,.5]])],
}
# Canopy and pumps, drawn on their own. A yard full of lorries stands on the other site.
DROP = {1047626754,254907627}
FUEL = dict(rect=[1675.,961.,26.,9.4,.31],h=4.7,word="TATNEFT")
MASTS = [[1658.4,948.3,11.5],[1660.4,942.7,8.6],[1663.6,925.6,7.6],[1688.,975.,8.6]]
# White kerbs without collision: the lawn strip of the station, the garden of 18.
EDGES = [([(1664.,922.),(1659.6,936.),(1655.4,951.),(1650.6,968.),(1648.,977.),(1652.,980.)],"e9e7df"),
         ([(1654.6,688.6),(1671.,708.),(1687.6,727.7),(1691.4,724.6)],"d9d6cc"),
         ([(1618.6,952.4),(1624.6,953.6),(1626.6,946.),(1620.4,944.4),(1618.6,952.4)],"d9d6cc")]
POLES = [(1664.6,704.4),(1599.4,986.4)]     # wooden, seen at 18 and at 25V

ROAD.lines = [
    # White walls behind the station and beside 25B.
    ([(1690.4,905.),(1692.6,962.),(1718.4,982.6)],"slab",2.1,"dedacd","c9c4b6",3.),
    ([(1617.6,918.4),(1619.4,912.6)],"slab",1.9,"dedbd0","c9c4b6",3.),
    # Yard walls that the overhead picture shows by their shadow.
    ([(1571.4,909.4),(1567.,956.6)],"slab",2.3,"c4bba7","aba38f",3.),
    ([(1492.4,918.6),(1490.6,942.),(1494.,949.8),(1526.,950.2),(1527.,956.4)],"slab",2.3,"c4bba7","aba38f",3.),
    ([(1470.,991.4),(1510.,997.),(1548.,1008.6),(1546.,1014.)],"slab",2.3,"c4bba7","aba38f",3.),
]
GRASS = ("grass",1.)
YARDS = [
    # Aprons between the road and the car base.
    ([(1621.4,905.),(1652.6,909.),(1643.,948.),(1633.6,983.),(1628.4,1002.),(1612.,1003.6),(1614.6,984.),(1624.,960.),(1611.,955.),(1619.,921.)],ASPHALT),
    ([(1618.6,951.8),(1624.,953.),(1626.,946.6),(1620.,945.)],GRASS),
    ([(1617.,993.),(1624.,995.),(1621.6,1003.4),(1614.6,1003.4)],GRASS),
    ([(1528.,981.),(1601.,981.),(1602.,1003.),(1628.,1003.),(1626.,1010.),(1612.,1011.),(1597.,1008.),(1588.,1040.),(1577.,1078.),(1554.,1077.),(1558.,1040.),(1560.,1012.),(1549.,1007.),(1510.,995.),(1484.,989.),(1488.,962.),(1526.6,958.)],GRAVEL),
    ([(1572.,911.),(1598.,911.),(1600.,918.),(1590.,955.6),(1568.,955.6)],GRAVEL),
    ([(1493.6,934.),(1556.4,934.4),(1558.,912.),(1570.4,911.),(1566.,955.6),(1528.,955.6),(1526.6,949.),(1495.,948.8),(1492.,941.)],ASPHALT),
    # Lanes between the garages and the court of 15A and 17.
    ([(1556.,826.),(1568.,821.6),(1569.,830.),(1616.,843.),(1657.,853.),(1656.,860.),(1626.,853.6),(1607.4,902.4),(1599.,900.),(1530.,890.),(1530.,882.),(1560.,884.),(1573.6,876.),(1583.,845.),(1566.,838.6)],GRAVEL),
    ([(1610.,751.),(1618.,756.),(1650.4,792.),(1643.6,803.),(1634.,846.),(1624.,843.),(1630.,815.),(1609.,801.),(1604.,792.),(1616.4,780.),(1600.,758.)],GRAVEL),
    # Filling station and the training ground beyond it.
    ([(1661.,905.),(1686.6,904.),(1691.4,962.),(1688.,980.),(1672.,985.),(1651.6,981.),(1650.6,976.),(1657.6,951.),(1665.4,922.),(1658.4,918.)],ASPHALT),
    ([(1641.4,1015.6),(1660.,1012.),(1676.,995.),(1693.,968.),(1717.,983.),(1711.,995.),(1698.,1008.),(1681.,1024.),(1668.,1049.),(1635.6,1036.)],ASPHALT),
    # Forecourts at both ends of number 18.
    ([(1692.,729.),(1711.6,712.6),(1727.,719.),(1731.,724.),(1702.,748.)],GRAVEL),
    ([(1642.,683.),(1665.4,664.),(1672.,672.),(1652.,689.)],GRAVEL),
]
# Fronts that the panoramas show without trees.
# Mouth of the concrete works road on Belinskogo, av_s1119p0: broken asphalt from
# the road to the low wall, no pavement and no kerb. The road itself is 8.6 m wide.
_WORKS = [(-512.,2790.),(-498.,2790.),(-488.,2803.),(-470.,2811.),(-452.,2817.),(-456.,2840.),(-491.,2835.),(-495.4,2849.),(-506.,2849.)]
YARDS.append((_WORKS,ASPHALT))
YARDS += [(p,ASPHALT) for p in ([(-504.4,2845.),(-495.8,2845.),(-515.7,2976.),(-524.3,2976.)],[(-524.3,2976.),(-515.7,2976.),(-528.4,3108.),(-537.,3110.6)],
    [(-537.,3110.6),(-528.4,3108.),(-551.8,3149.),(-559.,3156.)],[(-559.,3156.),(-551.8,3149.),(-619.,3206.),(-625.4,3213.)])]
CLEAR = [[(1653.,690.),(1690.,733.),(1693.,722.),(1660.,682.)],[(1666.,804.),(1684.,812.),(1690.,776.),(1676.,764.),(1650.,776.)],
         [(1646.,946.),(1612.,915.),(1606.,955.)],[(1585.,1004.),(1530.,981.),(1535.,978.),(1612.,978.),(1612.,1004.)],
         [(1668.,898.),(1692.,902.),(1700.,986.),(1639.,992.),(1652.,938.)],[(1474.,657.),(1535.,607.),(1526.,597.),(1466.,648.)],
         [(1478.,548.),(1510.,535.),(1517.,556.),(1514.,574.),(1500.,582.),(1480.,570.)],[(1535.,815.),(1531.,796.),(1560.,824.),(1548.,828.)]]


def _belt(points, step, kinds, size, seed):
    rng = np.random.default_rng(seed)
    out = []
    for a,b in zip(points,points[1:]):
        n = max(1,round(math.dist(a,b)/step))
        for i in range(n):
            k = (i+.5)/n
            out.append((a[0]+(b[0]-a[0])*k+rng.uniform(-.5,.5),a[1]+(b[1]-a[1])*k+rng.uniform(-.5,.5),
                        kinds[int(rng.integers(len(kinds)))],size*rng.uniform(.86,1.14)))
    return out


ROAD.plants_world = [
    # Spruces round the car park on Shashina. The five nearest hide the police building.
    *_belt([(1727.,756.),(1737.,747.6)],3.4,[SPRUCE],.74,1),*_belt([(1745.,750.4),(1757.,765.)],4.2,[SPRUCE],.76,2),
    (1750.6,790.6,SPRUCE,.96),(1746.8,793.2,SPRUCE,1.04),(1742.6,790.2,SPRUCE,.92),(1755.4,794.6,SPRUCE,1.),(1739.,796.,SPRUCE,1.02),
    (1735.,779.,SPRUCE,.8),(1722.,794.,SPRUCE,.82),(1718.6,806.,SPRUCE,.86),(1705.,803.,SPRUCE,.78),(1711.,812.,SPRUCE,.8),
    # Dark clump and a round bush on the lawn between 17 and the junction.
    (1657.,740.4,LINDEN,1.),(1662.6,746.,MAPLE,1.08),(1668.,751.6,LINDEN,1.12),(1674.4,757.4,MAPLE,1.05),(1663.,757.4,LINDEN,1.),(1670.4,765.,MAPLE,.98),(1677.,769.6,HAZEL,1.25),(1656.,749.,MAPLE,.95),
    # Old maples at the playground and the grove beside number 15.
    *_belt([(1641.,884.),(1648.6,896.),(1645.,905.)],5.6,[MAPLE,LINDEN],1.16,3),(1651.4,882.,MAPLE,1.1),
    *_belt([(1602.4,668.),(1590.,681.),(1584.,690.)],5.,[MAPLE,LINDEN,BIRCH],1.08,4),*_belt([(1607.,676.),(1594.,700.),(1596.,714.)],5.4,[MAPLE,LINDEN],1.,5),
    # Hedge of bushes before the corner hall, saplings against its wall.
    *_belt([(1552.,611.),(1588.,653.)],3.4,[HAZEL,LILAC,ROWAN],.8,6),*_belt([(1545.,612.),(1581.,658.)],6.,[SPRUCE],.2,7),
    *_belt([(1529.,613.4),(1486.,648.6)],5.5,[HAZEL,LILAC],.42,8),
    # Front garden of number 18.
    (1655.6,681.6,SPRUCE,.92),(1661.4,692.6,SPRUCE,.34),*[(1658.6+4.4*i,692.4+5.2*i,(LILAC,ROWAN,HAZEL)[i%3],.42+.07*(i*3%4)) for i in range(7)],
    # Bushes between 25B and the brick store, the hedge along the blue roofs.
    *_belt([(1612.6,911.6),(1617.6,912.6)],2.2,[LILAC,HAZEL],.8,9),*_belt([(1613.6,1012.),(1611.,1034.)],4.4,[MAPLE,HAZEL],.62,10),*_belt([(1587.6,1032.),(1576.,1074.)],6.4,[MAPLE,LINDEN],.85,11),
]
# x, z and the direction of the bonnet.
CARS = [(1635.4,925.2,.96,.27),(1634.4,930.,-.96,-.27),(1631.6,938.6,.96,.27),(1629.4,963.,.95,.3),(1628.2,967.,-.95,-.3),(1627.,971.4,.95,.3),
        (1668.6,925.6,-.9,.43),(1557.,1000.6,.1,.99),(1561.6,1001.4,-.1,-.99),(1566.2,1001.6,.1,.99),(1571.,1002.,.1,.99),
        (1626.,806.,.96,.28),(1625.,811.,.96,.28),(1628.,801.,.96,.28),(1540.,820.6,.8,.6)]


def rects():
    return [v["rect"] for g in SITES.values() for v in g]+[FUEL["rect"]]


def _ground():
    if not hasattr(_ground,"area"):
        from shapely import Polygon,unary_union
        _ground.area = unary_union([Polygon(p).buffer(0).buffer(2.2) for p,(name,_) in YARDS if name!="grass"])
    return _ground.area


def _open(points):
    from shapely import contains_xy
    q = np.asarray(points,float)
    out = contains_xy(_ground(),q[:,0],q[:,1])
    for poly in CLEAR:
        out |= _inside(points,poly)
    for r in rects():
        out |= _inside(points,corners(r,1.8))
    for p in MASTS+POLES:
        out |= np.hypot(q[:,0]-p[0],q[:,1]-p[1])<2.4
    return out


ROAD._open = _open
ROAD.outlines = lambda: {i:(r,{}) for i,r in enumerate(rects())}
_groups = {}


def _all():
    out = {**SITES,**north.promyshlennaya.OUTER,**north.zavodskaya.SITES}
    for k in north.quarters():out.update(k.sites)
    return out


def foundations(terrain, x0, z0, step, ht):
    """Level ground under every volume, after the other streets."""
    before = terrain.copy()
    north.private_pugach.mound(terrain,x0,z0,step)
    for i,group in _all().items():
        _groups[i] = [north.level(dict(v),terrain,x0,z0,step,ht,ROAD) for v in group]
    import private_sovhoz
    private_sovhoz.ground(terrain,before,x0,z0,step)
    # The inner map keeps its own ground, both meet on its edge.
    zz,xx = np.ogrid[:terrain.shape[0],:terrain.shape[1]]
    out = np.maximum(np.maximum(xx*step+x0-1500.,0),np.maximum(zz*step+z0-950.,0))
    terrain[:] = before+(terrain-before)*np.clip(out/14.,0,1)


def revise(bl, footprints=None):
    """After all seeded planting: records of the houses for the game."""
    sites = _all()
    left = set(sites)
    gone = DROP|north.promyshlennaya.DROP|set().union(*(getattr(k,"drop",()) for k in north.quarters()))
    for i in range(len(bl)-1,-1,-1):
        b = bl[i]
        if b["id"] in gone:
            del bl[i]
            continue
        if b["id"] not in sites:continue
        left.discard(b["id"])
        group = _groups[b["id"]]
        b.update(agd=group,y=group[0]["y"],rect=list(group[0]["rect"]),poly=[[round(q,2) for q in p] for p in corners(group[0]["rect"])],lv=max(1,round(group[0]["eaves"]/3.)))
        if b["kind"]=="flat" and b["id"] not in (254907443,31142277):
            b["kind"] = "hall"
        for key in ("mz","cg"):
            b.pop(key,None)
    if left:
        raise ValueError(("Outlines missing",sorted(left)))


def dropped(q):
    """No raised kerb along the aprons of 25 and 25V."""
    u = complex(.27,-.96)
    p = q+1j*u*0
    if _inside([(q.real,q.imag)],_WORKS)[0]:return True
    return bool(_inside([(p.real-2.2,p.imag)],YARDS[0][0])[0])


def outer_walks(layers, x0, z0, pixel):
    for k in north.quarters():k.lanes(layers,x0,z0,pixel)
    north.bugulminskaya.ground(layers,x0,z0,pixel)
    """Yards over the finished 2 m surface layers."""
    from PIL import Image,ImageDraw
    layer = dict(zip(("paved","stone","dirt"),layers))
    h,w = layer["paved"].shape
    for poly,(name,value) in YARDS+north.promyshlennaya.YARDS+north.private_mira.GROUND+north.private_pugach.GROUND+north.private_lanes.GROUND+north.zavodskaya.GROUND:
        if max(p[0] for p in poly)<1496 and max(p[1] for p in poly)<946:continue
        im = Image.new("L",(200*4,300*4))
        i0,j0 = int((min(p[0] for p in poly)-x0)//pixel)-2,int((min(p[1] for p in poly)-z0)//pixel)-2
        ImageDraw.Draw(im).polygon([(((x-x0)/pixel-i0)*4,((z-z0)/pixel-j0)*4) for x,z in poly],fill=255)
        k = np.asarray(im.resize((200,300),Image.BOX),float)/255.
        cut = np.s_[j0:j0+300,i0:i0+200]
        if name=="dirt":
            k = k*(1-np.clip(layer["paved"][cut]/160.,0,1))
        for key,m in layer.items():
            if key!=name:
                m[cut] = (m[cut]*(1-k)).astype(m.dtype)
        if name!="grass":
            layer[name][cut] = np.maximum(layer[name][cut],(k*value*255).astype(layer[name].dtype))


def verge_grass(near, x0, z0, pixel):
    """The verges are not mown: tall grass on every panorama of the street."""
    for road,(wx,wz,nx,nz) in ((ROAD,(1480,520,140,300)),(north.promyshlennaya.ROAD,(1480,60,330,300)),(north.promyshlennaya.ROAD,(1020,940,60,40))):
        axis = road._path(0.)
        i0,j0 = int((wx-x0)//pixel),int((wz-z0)//pixel)
        zz,xx = np.mgrid[j0:j0+nz,i0:i0+nx]
        d = axis.query(np.stack((xx*pixel+x0+1.,zz*pixel+z0+1.),-1))[0]
        k = np.clip((d-3.8)/1.2,0,1)*np.clip((13.-d)/3.,0,1)
        cut = np.s_[j0:j0+nz,i0:i0+nx]
        near[cut] = (near[cut]*(1-.86*k)).astype(near.dtype)
    for q in north.quarters():q.mown(near,x0,z0,pixel)


def outer_trees(tr, road, building, x0, z0, pixel, sample):
    height = lambda x,z:float(sample(np.array([x]),np.array([z]))[0])
    held = lambda x,z:road[int((z-z0)//pixel),int((x-x0)//pixel)]>40 or building[int((z-z0)//pixel)-1:int((z-z0)//pixel)+3,int((x-x0)//pixel)-1:int((x-x0)//pixel)+3].max()>20
    tr = north.relocate(tr,ROAD,_open,height,held,1503.,None,1125,"outer")
    tr = north.promyshlennaya.outer_trees(tr,held,height)
    tr = north.bugulminskaya.trees(tr,north.private_marx.YARDS['marx']['crowns'])
    for k in north.quarters():tr = k.trees(tr,height)
    import engelsa
    tr = engelsa.trees(tr,height)
    return north.zavodskaya.trees(north.private_mira.clear_view(tr,height),height)


def furniture():
    out = ROAD.furniture()
    out["works"] = dict(fuel=FUEL,masts=MASTS,edges=[[list(map(list,p)),c] for p,c in EDGES],timber=[list(p) for p in POLES])
    return out
