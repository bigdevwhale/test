"""Private houses of Gubkina from the church to the school.

Seventeen houses between the church and Vysokovoltnaya and the corner of no. 13
were photographed from the ground on 25 May 2025 (pan:ks_s1141*). SEEN, FENCE
and GARAGES hold what those pictures show. South of Vysokovoltnaya only the
overhead picture is known: places, ridges, roof colours and outbuildings were
read off it, walls, windows and fences are estimates of tools/private_homes.py.
The outlines of the map stand up to 8 m beside the houses and are not used.
"""
import private_homes
from private_homes import MAPLE,LILAC,HAZEL,ROWAN
from private_chishma import _h
from private_street import Street
from strip_quarter import StripQuarter,homes,sheds,boxes,yard

private_homes.CONCRETE = private_homes.CONCRETE|{"GUB"}
SPRUCE = 2
GUB = Street([(2226.8,466.),(2070.5,700.7),(1944.4,896.1),(1824.9,1078.4)],1141)
GUEST = -990141          # no. 1B, the outline of its number on the map belongs to the next house
_ROWS = [
    # North-eastern side.
    (GUEST,77.5,-14.5,13.6,13.4,"1b5c4c",""),(31501936,105.,-20.5,9.6,15.,"9a9a94","z"),(31501944,133.5,-22.,11.,13.4,"8f989a","z"),(31501946,158.,-23.,12.6,13.4,"3a55b0","z"),
    (31501958,177.,-22.,10.6,13.,"aab6b3","x"),(31501961,195.5,-23.,9.6,14.,"a39c8a","z"),(31501980,215.,-23.6,12.4,10.4,"4b302b",""),(31501982,240.,-22.5,17.,9.,"8f8c84","x"),
    (31475300,313.,-22.5,13.,15.6,"2a8496","z"),(31475299,337.,-20.,12.,10.4,"4a3f3a","x"),(31475297,358.5,-22.,8.,10.6,"b9bcb6","z"),(31475296,378.5,-22.,13.,10.6,"9c9078","x"),
    (31475294,402.5,-22.,12.,11.4,"8f8068","z"),(31475293,419.5,-22.5,9.6,12.,"8f8773","z"),(31475291,435.,-21.5,10.4,13.,"b5744f","z"),(31475290,457.,-21.,11.6,9.4,"a3a79a","x"),
    (31475289,482.,-21.5,13.,13.,"3f97a8","z"),(31475288,500.5,-22.,14.,14.6,"5f90ad",""),
    (31475223,530.,-20.,12.,13.,"263a80",""),(31475224,549.,-20.,9.6,10.6,"8c968c","x"),(31475225,572.,-24.,8.,13.,"857e69","z"),(31475226,587.5,-21.,12.4,12.,"b52f2a","x"),
    (31475228,610.,-20.,11.,11.,"a0a6a4","x"),(31475229,628.,-21.,9.6,13.6,"3f629f","z"),(31475230,650.5,-17.,12.,9.,"5d6459","x"),(31475231,668.5,-21.,8.4,11.,"7f887f","z"),
    (31475233,688.5,-24.,10.6,15.6,"96492f","z"),(31475234,715.,-22.,9.4,12.4,"b09c95","z"),
    # South-western side.
    (31501930,73.,15.9,9.6,11.,"6e5a44","z"),(31501935,99.5,20.5,11.4,19.6,"a9adaa","z"),(31501940,123.5,16.8,11.4,12.4,"a2a7a8","z"),(31501941,138.5,17.5,11.6,13.,"4a2c27","z"),
    (31501949,155.5,21.5,14.,14.4,"173f3a","x"),(31501955,184.,17.5,9.6,10.,"77848c","z"),(31501965,202.,17.5,11.,12.,"5c3330","z"),(31501969,217.,18.5,11.6,14.,"26409f","z"),
    (31501972,242.5,19.5,13.,12.4,"3b2a27","z"),
    (31475302,309.5,18.,12.4,13.,"7d8b8c","z"),(31475304,330.,15.5,10.4,12.4,"a7b2b1","z"),(31475306,345.5,16.5,8.,15.,"aeb5af","z"),(31475308,381.,18.5,11.,10.6,"8f8268","x"),
    (31475309,398.5,19.,10.,13.,"a8aba6","z"),(31475312,415.5,18.,9.6,12.,"a0957f","z"),(31475314,436.5,18.5,14.,10.6,"7a6e56","x"),(31475316,456.,19.5,12.,16.4,"2f4ea8","z"),
    (31475318,478.,18.,9.,12.,"b2b6b0","z"),(31475321,500.,17.5,8.,11.,"9a917c","z"),
    (31475246,534.,18.,9.6,13.,"abb2b0","z"),(31475245,551.5,17.5,9.,11.,"a39685","z"),(31475243,571.,17.5,12.,10.8,"85262e","x"),(31475241,597.,17.,9.4,11.,"5fa87e","z"),
    (31475240,614.,17.5,11.,12.4,"a9b0ae","z"),(31475239,632.,20.,13.4,15.6,"23746e","z"),(31475238,657.,18.,11.4,13.6,"8496a0","z"),(31475237,673.,18.,8.,9.4,"94866b","z"),
    (31475236,690.5,18.5,11.,13.4,"b2bab9","z"),(31475235,719.,17.5,11.,11.,"9c9182","z")]
SEEN = {
    # Pale yellow-green plaster under a dark green hip, windows to the street, a white canopy at the corner.
    GUEST: _h("dfe3b0","plaster","hip","1b5c4c",3.1,3.4,win=[[-3.6,1.1,1.5,1.5],[-.2,1.1,1.5,1.5],[3.6,1.1,1.5,1.5]],trim="efefea",socle="96604a",flues=[],verge="e6e6e0"),
    # White brick with orange corners and casings, a rust edge along a steep gable.
    31501936: _h("e3e1da","brickw","gableend","8a7c72",2.9,5.,win=[[-2.2,.95,1.25,1.3],[2.4,.95,1.9,1.35],[0.,3.7,1.3,1.3]],trim="c8683f",verge="7a3a2c",quoin="c8683f",flues=[[-2.6,-3.,.8,1.1,"a9a49a"]],porch=0),
    31501944: _h("e2ded6","brickw","gableend","8f989a",2.9,4.2,win=[[-3.4,1.,1.3,1.4],[0.,1.,1.4,1.4],[3.4,1.,1.3,1.4]],trim="c06a4a",verge="5a5f60",quoin="c06a4a",porch=0),
    31501946: _h("e6e6e0","siding_wall","gableend","3a55b0",3.,4.4,trim="e8e8e4",verge="3a55b0"),
    # Old planks in the gable over white walls.
    31501961: _h("e4e4de","plaster","gableend","9b978c",2.8,4.2,win=[[-2.4,1.,1.1,1.3],[0.,1.,1.1,1.3],[2.4,1.,1.1,1.3],[0.,3.2,2.2,1.2]],trim="b08a7c",gable="8f9088",verge="8c8a82",porch=0),
    # Steep brown roof with small gables.
    31501980: _h("d8d0bd","plaster","hip","4b2c27",3.,5.2,trim="efe9dc",verge="e2ddd0",flues=[]),
    # Slate over old white brick, half hidden by a maple and a hazel.
    31501982: _h("cfcabd","brickw","gable","8a7d63",2.9,3.2,trim="8a7a64",verge="6a5f4c",porch=0),
    31475300: _h("e9e9e5","plaster","gableend","2a8496",3.3,3.9,n=2,flues=[],trim="efefea",verge="e4e4e0"),
    # Teal boards with white casings and shutters, brown slate.
    31501930: _h("1f7f7c","planks","gableend","6e5a44",3.,3.9,win=[[-3.,1.1,1.05,1.5],[0.,1.1,1.05,1.5],[3.,1.1,1.05,1.5],[0.,3.6,1.1,1.1]],trim="dfe6e4",verge="1f6f6c",porch=0),
    # Long house of orange brick under grey sheets.
    31501935: _h("a5583a","brickw","gableend","8e9294",2.9,3.8,trim="d9d5cc",verge="7a3f2e",flues=[]),
    31501940: _h("d2d3d2","plaster","gableend","9b9fa0",3.,4.2,win=[[-3.2,1.05,1.5,1.4],[2.6,1.05,1.7,1.4],[-1.3,3.5,.95,1.4],[1.3,3.5,.95,1.4]],trim="8a5a4c",verge="6f4a40",flues=[[3.4,-1.,.9,1.2,"a9aaa8"]]),
    # Dark red brick, brown broken roof, white window in the gable.
    31501941: _h("8f3f30","brickw","gambrel","4a2c27",3.,4.8,win=[[-3.2,1.05,1.4,1.5],[2.8,1.05,1.5,1.5],[0.,3.7,2.2,1.5]],trim="efece4",verge="4a2c27",flues=[]),
    # Long dark green roof, white gable with a narrow window.
    31501949: _h("e4e6e4","plaster","gable","173f3a",3.,4.8,trim="efefea",verge="e8e8e4",porch=0),
    # Blue-grey boards with white frames.
    31501955: _h("77848f","siding_wall","gableend","66737b",2.9,2.9,win=[[-2.6,.9,2.1,1.6],[2.2,.9,1.8,1.6]],trim="efefec",verge="e4e6e6",porch=0),
    # Grey boards, red casings with white rims, a rhomb in the gable.
    31501965: _h("8f928f","siding_wall","gableend","4f2f2b",2.9,3.7,win=[[-3.6,1.05,1.,1.4],[-1.2,1.05,1.,1.4],[1.2,1.05,1.,1.4],[3.6,1.05,1.,1.4]],trim="9a3f34",verge="dcdcd6",porch=0),
    31501969: _h("dfe3e6","siding_wall","gableend","26409f",3.,4.6,win=[[-2.6,1.05,1.4,1.4],[2.6,1.05,1.4,1.4],[0.,3.9,.8,1.3]],trim="efefec",verge="dfe3e6"),
    # New house: orange-brown plaster, low dark gable.
    31501972: _h("a5623a","plaster","gableend","33241f",3.1,3.,win=[[-4.,1.,1.5,1.6],[4.1,.5,2.,2.1]],trim="3a2a24",verge="2f211d",flues=[]),
}
def _f(pair, h, kind="sheet"):return pair[0],pair[1],kind,h
FENCE = {
    GUEST:_f(("7f8a90","5a4a40"),1.1,"picket"),31501936:_f(("1f9279","2a6f7a"),1.55),31501944:_f(("b4babd","2a64b8"),1.45),31501946:_f(("2a46b8","26398a"),1.35,"picket"),
    31501958:_f(("6a7a6a","4a524c"),1.3,"picket"),31501961:_f(("a7a9a4","8f918c"),1.25,"picket"),31501980:_f(("5a2a25","3f2320"),1.7),31501982:_f(("582a26","3f2320"),1.7),
    31475300:_f(("8a2430","77736c"),1.7),
    31501930:_f(("22282a","1a1e20"),1.3,"picket"),31501935:_f(("5a332a","8a4a38"),1.5),31501940:_f(("4a2a26","9a4f3c"),1.2),31501941:_f(("bfc6c8","84402f"),1.35),
    31501949:_f(("8a5a44","6a4a3a"),1.1,"picket"),31501955:_f(("8f9698","9a9f9e"),1.2,"picket"),31501965:_f(("adb1ae","8f9390"),1.3,"picket"),31501969:_f(("3a3a98","2c2c70"),1.55),31501972:_f(("38281f","241a16"),1.8),
}
GREY,RUST = "8a8880","7a3f33"
# s, front offset, width, depth, height, wall, fabric, doors, roof, shape, bays.
_BOXES = {
    31501936:[(93.5,-9.6,5.2,7.,2.7,"1f8a72","steel_wall","b9b4a8","8f8c7e","pediment",1)],
    31501944:[(148.6,-9.6,6.4,6.4,2.7,"e8e8e4","plaster","2f6fb4","d5d7d5","flat",1)],
    31501961:[(188.6,-10.6,5.2,6.,2.6,"5fb8b0","steel_wall","6fc4ba","4fa89f","flat",2),(205.,-9.8,7.6,7.,2.7,"e4e4df","plaster","dcdcd6","2f56b4","flat",1)],
    31501980:[(225.6,-10.4,5.6,6.,2.4,"5a2a25","steel_wall","4f2622","4b302b","flat",1)],
    31501982:[(255.,-10.,6.4,6.,2.6,"d9d6cc","plaster","4fa8c4","b9b6ac","flat",2)],
    31475300:[(324.6,-9.6,7.,6.6,2.7,"b9b5a9","brickw","7a2430","a9b6b2","flat",1)],
    31501930:[(82.6,9.4,6.4,7.,2.8,"97948b","brickw","6e3a2e","6f6a62","flat",1)],
    31501935:[(110.,8.8,5.6,8.,2.5,"5a2830","steel_wall","d5d5cf","8fb09c","pediment",1),(115.2,9.4,4.2,6.,2.6,"b08f66","brickw","3f2a24","6a5a4a","flat",1)],
    31501949:[(148.4,9.,7.4,5.,2.9,"8f4434","brickw","3a4048","2c4a42","pediment",2),(164.6,8.8,5.,7.,2.7,"8f4434","brickw","d9d9d3","9aa09c","flat",1),(170.4,8.8,5.6,7.,2.7,"b0a894","brickw","2f5fa8","9aa09c","flat",1)],
    31501969:[(227.2,8.8,5.8,7.6,2.8,"c4ad8e","brickw","2f5a98","2c3f8a","flat",1,dict(trim="8f5a44"))],
    31475306:[(353.6,9.4,4.6,7.,2.6,"b0a58f","brickw",RUST,GREY,"flat",1)],31475309:[(406.2,9.4,5.,6.,2.6,"b7b3a8","brickw","4a4f50",GREY,"flat",1)],
    31475289:[(469.6,-10.,12.6,6.6,2.7,"b7b3a8","brickw","5f6a70","c4c8c6","flat",3)],31475318:[(468.,8.8,8.4,9.,2.8,"c9c9c2","brickw","3f5f8a","c4cac8","flat",2)],
    31475224:[(541.,-10.4,4.2,9.,2.6,"b0a58f","brickw","4a4644","c9cccb","flat",1)],31475245:[(560.8,8.8,7.,8.,2.7,"b7b3a8","brickw","6a4038","b9c0bd","flat",1)],
    31475241:[(581.,8.8,6.,8.6,2.7,"b0a58f","brickw","4a4f50","b5bbb7","flat",1),(587.2,8.8,5.,8.6,2.7,"7fbf98","steel_wall","6fae88","74b590","flat",1)],
    31475239:[(622.7,9.,4.6,6.4,2.7,"b7b3a8","brickw","5a3a32","c9cfcd","flat",1),(643.4,9.4,6.6,6.,2.6,"9a5a48","brickw","4a4644","a8584a","flat",2)],
    31475230:[(641.,-10.4,4.6,7.,2.6,"b0a58f","brickw","4a4f50","c9cccb","flat",1)],31475234:[(702.6,-11.,7.,7.,2.7,"a2937f","brickw",RUST,"b9a9a0","flat",2)],
    31475235:[(702.4,8.6,4.,6.6,2.6,"c9c9c2","plaster","5a3a32","cfd2d0","flat",1)],
}
yard("gubkina",GUB,sheds(GUB,[(90.,-31.,4.,9.,"8d8f8a"),(84.,-31.,4.,9.,"c4c6c2"),(74.,-32.,5.,8.,"b5463c"),(97.,-25.,4.4,9.,"b3a78c"),(85.,31.,4.,12.,"b9b3a2"),(133.5,32.,4.,11.,"b7a999"),(141.5,32.,4.,8.,"c4c6c6"),(150.,35.5,10.,5.,"2a5a55"),
    (170.,28.,4.,9.,"b9b9b0"),(209.,30.,3.6,9.,"c9b79a"),(337.,31.,9.,4.,"b9ab94"),(365.,33.,8.,5.,"5a6468"),(346.,-26.,4.,5.,"c4c0b4"),(391.,-13.5,11.,5.4,"b5705a"),(443.,-34.,6.,6.,"8fb0a8"),(449.,-34.,4.4,6.,"b3a88f"),
    (438.,38.,4.,4.,"3f5a94"),(486.5,-32.,4.,6.,"b9b9ad"),(469.5,-28.,4.,6.,"b9b4a4"),(471.5,33.,4.4,9.,"a4957c"),(526.,-34.5,9.,8.,"2a3a80"),(565.,-13.6,4.,7.,"b9b3a2"),(602.,-24.,3.4,7.,"c4c6c2"),(620.5,-14.,5.,7.,"c4c2b8"),(600.,-13.,6.,6.,"6f5f52"),(584.6,-32.,3.,5.,"c9cbc8"),
    (609.,33.,14.,6.,"3f8fb4"),(543.,31.,10.,8.,"9a8a78"),(657.4,-25.2,5.,6.,"b9bcb8"),(674.4,-23.,3.6,9.,"a89c80"),(680.,-14.,5.,6.,"8f7568"),(645.,37.,6.,4.,"a59a8a"),(721.5,-31.,3.6,10.,"b3a88f")]))
_line = lambda s,d0,d1,n=6:[GUB.at(s,d0+(d1-d0)*k/n) for k in range(n+1)]
_poly = lambda *q:[GUB.at(s,d) for s,d in q]
QUARTER = StripQuarter("gubkina",1141,dict(GUB=GUB),homes(GUB,"GUB",_ROWS),SEEN,FENCE,asphalt=("GUB",),bounds=(1780,440,2260,1110),verges=True,
    guests={GUEST:31501936},garages=boxes(_ROWS,_BOXES),wires=(("GUB",-1),),
    face={r[0]:("GUB",10.6 if r[2]<0 else 8.6) for r in _ROWS if abs(r[2])-r[4]*.5>10.},short={("GUB",1):33.,("GUB",-1):33.},
    area=_poly((62.5,-37),(62.5,-4),(64,6),(66,38),(200,38),(365,38),(550,38),(727,37),(727,-37),(550,-37),(365,-37),(200,-37)),
    # Lawns at Vysokovoltnaya and the crossing of Agadullina stay open.
    clear=[_poly((259.5,-46),(301.5,-46),(301.5,46),(259.5,46)),_poly((509.6,-46),(520.4,-46),(520.4,46),(509.6,46))],
    cap=165,open_=((60,262,-15.6,15.6),),lawns=[_poly((262.,-34),(300.,-34),(300.,34),(262.,34))],
    doors={31501936:(-7.6,3.4,1.75,"17463a","10201c","wrought"),31501965:(-7.,2.6,1.6,"3a3a98","2c2c70","wrought"),31501940:(6.4,3.,1.4,"4a2a26","6a4a3c","sheet")},
    plants=[(*GUB.at(s,d),k,q) for s,d,k,q in (
        # Spruces on the lawns of the corner, the maple and the hazels before the grey house.
        (294.,-12.,SPRUCE,.42),(297.,-19.,SPRUCE,.3),(295.,-27.,SPRUCE,.4),(299.,-33.,SPRUCE,.34),
        (296.4,17.,MAPLE,1.15),(297.4,23.4,HAZEL,1.7),(299.,11.6,HAZEL,1.6),(295.,29.,SPRUCE,.36),(291.4,12.,SPRUCE,.34),(292.,8.6,SPRUCE,.3),(298.,31.,SPRUCE,.4),
        # Bushes seen before the fences.
        (68.,-8.4,MAPLE,.55),(71.4,-6.8,HAZEL,.9),(63.6,8.8,SPRUCE,1.),(112.,-14.,HAZEL,1.1),(116.,-13.,LILAC,1.),(136.,-12.6,HAZEL,.95),(139.,-13.,LILAC,1.1),
        (168.,-7.6,HAZEL,1.25),(171.6,-8.6,LILAC,1.4),(175.,-12.,HAZEL,1.5),(180.,-13.,LILAC,1.2),*[(229.4+1.5*k,-8.6,LILAC if k%2 else HAZEL,.95) for k in range(3)],(243.6,-8.2,HAZEL,1.5),(134.,11.6,ROWAN,.6),(142.4,11.8,ROWAN,.6),(186.,11.4,LILAC,1.))])
# Fences of the corner plots along the cross streets.
_SIDES = ((301.6,-10.,-33.,"8a2430","77736c",1.7),(301.6,10.,33.,"6f777c","5a5f62",1.7),(509.4,-10.,-33.,"5a5f62","4a4f50",1.7),(509.4,10.,33.,"6b5f50","4a4038",1.6),(520.6,-10.,-33.,"2f4f86","33476a",1.7),(520.6,10.,33.,"6f777c","5a5f62",1.7),
    (259.4,-10.,-30.,"582a26","3f2320",1.6),(258.,10.,30.,"38281f","241a16",1.8))
QUARTER.extra += [(_line(s,a,b),"sheet",h,c,p) for s,a,b,c,p,h in _SIDES]
# No. 9: the gable of its front half stands before the hip.
_x,_z = GUB.at(218.4,-17.8)
_main = QUARTER.sites[31501980][0]
QUARTER.sites[31501980].append(dict(_main,rect=[round(_x,1),round(_z,1),6.4,6.,_main["rect"][4]],roof="gableend",rise=3.3,win=[[0,0.,1.1,1.5,1.4],[0,0.,3.7,.7,1.1]]))
SITES = QUARTER.sites
