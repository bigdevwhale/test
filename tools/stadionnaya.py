"""Stadionnaya street from Zavarykina to the end of the rows by the pond.

Yandex panoramas of 25 May 2025 (pan:av_s1091n0, n3, n7, p0, x0) show no. 4 on
its bank, the block with the steep dark roof beside it, the gable of no. 1, the
spruces, the poles and the crossing at the entry. Behind the first bend there
is no picture from the ground: outlines, roofs, sheds, drives and fence lines
follow the orthophoto. Walls, windows, gates and the colours of the fences are
estimates there. Nos. 2, 2A and 4A belong to tools/zavarykina.py.
s - metres from Zavarykina, d - offset, positive on the odd (north-west) side.
"""
import math
import numpy as np
from edge_street import Border,cut

ROAD = Border([(-951.,228.),(-969.,230.),(-974.,234.),(-1149.,484.),(-1242.,620.),(-1275.,670.)],1091)
ROAD.verge_width = 4.4
MAUVE,WINE,POST = "6d4043","5b2a2b","8e4a33"
# id: s, d, width along the street, depth, eaves, roof, rise, wall, fabric, roof colour, details
ROAD.homes = {
    # Seen from the junction: red brick, attic floor in the gable, tall dark flue.
    31140431: (47.2,31.,12.5,13.1,4.2,"d",4.7,"a34a31","brickw","6a2f2e",dict(front=3,left=2,right=2,gable="a34a31",verge="d9d4cb",flues=[[2.6,-3.6,.8,1.3]],stack="3b3233")),
    # Pale brick, red cornice, wide chimney of yellow brick.
    31136236: (55.2,-14.,15.1,16.,4.7,"hip",3.3,"cbbfa8","brickw",MAUVE,dict(front=4,left=3,right=3,cross=(3.6,5.,2.2),gable="cbbfa8",verge="8e4632",long=1,stack="ab8748")),
    31136249: (110.6,-12.2,18.6,13.4,3.7,"hip",3.5,"c4a386","brickw","aeb8b8",dict(front=4,left=3,right=3,cross=(3.2,6.4,2.4),gable="c4a386")),
    31140429: (101.5,22.8,17.4,14.6,5.5,"hip",3.6,"b98a68","brickw","53383a",dict(front=4,left=3,right=3,stack="6b4a3c")),
    427801077: (118.5,22.5,14.1,13.9,5.4,"s",3.7,"cfc3ab","brickw","a8272f",dict(front=3,left=3,right=3,gable="cfc3ab",stack="8d7a68")),
    31140428: (151.,23.6,10.4,10.8,3.1,"hip",3.,"d0c3a8","brickw","2a6ea6",dict(front=2)),
    427801083: (172.,23.1,11.,11.6,3.3,"hip",3.6,"c09374","brickw","553639",dict(front=3,left=2,right=2)),
    # Only a small pinkish roof is left on the plot of no. 11.
    31140427: (199.6,26.6,5.,6.6,2.5,"s",1.5,"b39b86","planks","c4a08e",dict(front=1,left=1,right=0,back=0,gable="b39b86",planks=1)),
    31140425: (225.9,24.5,7.9,13.4,3.,"d",2.9,"b8ab98","brickw","a3b0b1",dict(front=2,gable="b8ab98")),
    31140424: (242.,21.6,14.8,10.8,3.1,"s",3.2,"c4b7a2","brickw","b4bcbb",dict(front=4,gable="c4b7a2")),
    31140423: (268.,21.1,11.9,10.8,3.,"hip",3.2,"b18767","brickw","55393b",dict(front=3)),
    427801080: (292.4,23.9,10.4,11.,3.,"d",3.1,"c2b5a0","brickw","b2bcbb",dict(front=2,gable="c2b5a0")),
    427801073: (304.4,21.4,11.9,12.1,3.1,"d",3.2,"bfa68c","brickw","aab6b6",dict(front=3,gable="bfa68c")),
    427801082: (318.9,31.7,11.6,12.1,3.,"d",3.2,"b99d80","brickw","9dabae",dict(front=2,gable="b99d80")),
    427801071: (342.4,35.5,9.4,7.2,2.7,"s",2.5,"c2b087","planks","b9b7a4",dict(front=2,gable="c2b087",planks=1)),
    # The dark roof runs over the house and its wing.
    31134404: (355.4,15.6,18.,11.6,3.2,"hip",3.7,"b98d6c","brickw","4d3537",dict(front=4,left=2,right=2)),
    427812483: (381.,16.3,9.8,9.,3.,"hip",3.2,"c9bba2","brickw","25399a",dict(front=2)),
    427812486: (425.4,19.8,12.9,13.3,3.3,"hip",3.4,"c6b8a0","brickw","b3bfbf",dict(front=3,left=3,right=3,cross=(-1.4,5.,2.2),gable="c6b8a0")),
    427812489: (450.,18.4,16.9,12.4,3.4,"s",3.8,"bd9a7b","brickw","a9b4b4",dict(front=4,left=2,right=2,gable="bd9a7b")),
    427812500: (473.4,14.8,12.1,12.2,3.1,"d",3.4,"c1ae96","brickw","a3b2b3",dict(front=3,gable="c1ae96")),
    427812502: (498.4,14.8,14.5,12.,3.2,"s",3.4,"c2b29b","brickw","a7b4b5",dict(front=4,gable="c2b29b")),
    427812505: (526.9,22.3,12.1,12.3,3.,"d",3.2,"b8a68f","brickw","a5b1b2",dict(front=3,gable="b8a68f")),
    31136237: (160.,-16.2,12.5,12.8,5.4,"hip",3.2,"bb7c5e","brickw","2a8a88",dict(front=3,left=3,right=3)),
    31136238: (184.4,-15.2,12.4,14.6,3.3,"d",3.7,"c8ab8d","brickw","b4bfbf",dict(front=3,left=3,right=3,gable="c8ab8d")),
    31136239: (220.4,-17.4,12.6,16.2,5.5,"hip",3.6,"b9775c","brickw","4c3335",dict(front=3,left=3,right=3,cross=(3.,4.8,2.1),gable="b9775c",verge="e2ded4")),
    31136240: (258.4,-18.3,20.4,15.2,4.4,"d",4.6,"c9bda8","plaster","c3cbca",dict(front=4,left=3,right=3,gable="c9bda8")),
    31136241: (309.,-17.4,18.2,14.4,5.5,"hip",3.8,"cdb999","brickw","9a6a3c",dict(front=4,left=3,right=3,cross=(-3.6,6.,2.6),gable="cdb999")),
    31136242: (341.4,-10.8,10.4,10.8,3.,"s",3.2,"b9a994","brickw","b8c1bf",dict(front=2,gable="b9a994")),
    427801072: (366.9,-11.6,9.2,10.5,3.1,"hip",2.9,"b47255","brickw","9c3a2f",dict(front=2)),
    427801075: (408.,-14.9,13.6,12.6,5.4,"hip",3.2,"d5cfc0","plaster","5fa6d2",dict(front=3,left=3,right=3,cross=(-2.8,4.6,2.),gable="d5cfc0")),
    427801079: (421.4,-13.6,13.2,13.6,5.5,"hip",3.6,"d5cfc0","plaster","5fa6d2",dict(front=3,left=3,right=3)),
    427801076: (468.6,-12.4,12.8,11.,3.3,"hip",3.4,"b98562","brickw","3f2b2e",dict(front=3,left=2,right=2)),
}
ROAD.extra = [
    (72.6,-13.6,11.6,11.4,3.,"hip",2.7,"bba98f","brickw","a5b1b1",dict(front=2)),
    (95.4,-11.6,11.4,12.,3.1,"s",2.9,"bfa489","brickw","9fadae",dict(front=2,right=0,gable="bfa489")),
    (139.,24.4,11.4,15.6,3.,"d",2.9,"b9b1a2","brickw","b6bfbd",dict(front=2,left=2,right=2,gable="b9b1a2")),
]
GREY,BROWN = "a9b4b5","5a4643"
ROAD.garages = [
    # s, d of the front, width, depth, height, wall, fabric, door, top, kind, bays
    (66.,8.6,6.2,33.,2.7,"a85a42","brickw","7c2f2e","b8403a","shed",1),
    (89.,8.3,7.,18.6,2.8,"b3a68f","brickw","2c5f9e","2c5f9e","shed",1),
    (142.6,10.4,6.8,7.4,2.6,"9aa7a4","siding_wall","2a7272","1f6d72","shed",1),
    (163.6,9.4,6.,28.,2.7,"b08565","brickw",BROWN,"553639","shed",1),
    (184.4,9.4,3.2,6.6,2.4,"8a7360","planks",BROWN,"4d3d3c","shed",1),
    (226.4,9.8,6.8,8.4,2.6,"b8ab98","brickw","6d787a",GREY,"shed",1),
    (256.,11.,9.4,6.8,2.6,"b4ab9c","brickw","6d787a",GREY,"shed",2),
    (284.4,10.8,7.,7.2,2.6,"b4ab9c","brickw","6d787a",GREY,"shed",1),
    (315.,11.6,5.8,9.6,2.6,"a99c88","brickw","6d787a","9aabae","shed",1),
    (340.6,9.2,5.4,12.6,2.6,"b08c6e","brickw",BROWN,"4d3537","shed",1),
    (405.6,6.4,8.6,15.6,2.8,"99a29f","siding_wall","26464d","1f4c58","shed",2),
    (437.8,4.9,4.9,8.,2.5,"8f9a97","siding_wall","26464d","21494f","shed",1),
    (514.4,4.8,4.2,6.8,2.4,"8a7360","planks",BROWN,"5b4a49","shed",1),(519.,4.8,4.4,11.4,2.6,"b9b6ac","siding_wall","8a9292","c3c9c4","shed",1),
    (62.,-4.9,6.6,3.6,2.8,"cbbfa8","brickw",WINE,MAUVE,"shed",1),
    (136.,-8.6,7.6,15.4,2.8,"b8b4a8","brickw","7d8688","ced2cf","shed",1),
    (173.,-4.8,4.8,6.,2.6,"9aa7a4","siding_wall","2a7272","2a7f7c","shed",1),(173.4,-22.,5.4,14.4,2.5,"9aa7a4","siding_wall","2a7272","23838c","shed",1),
    (239.8,-4.9,8.6,8.,2.7,"a98264","brickw",BROWN,"4f3739","shed",2),
    (286.,-5.,11.4,8.6,2.8,"b9b6ac","brickw","8a9292","ccd1cf","shed",2),(296.2,-24.,5.8,13.6,2.5,"8fa39b","siding_wall","2a7272","1f7f72","shed",1),
    (356.4,-5.,5.2,17.,2.8,"b47255","brickw","7c2f2e","a83237","shed",1),
    (418.6,-3.9,7.6,4.6,2.8,"d5cfc0","plaster","6d8ea2","5fa6d2","shed",1),(429.2,-3.9,5.6,4.4,2.5,"7d6a86","siding_wall","4f2f6d","5d2f80","shed",1),
    (435.6,-23.,7.4,10.6,2.6,"99a29f","siding_wall","2c5f9e","2d70b2","shed",1),
]
# Gates of the plots: s, width, height, leaf, post, style. Places from the drives of the image.
ODD_GATES = [(60.,3.6,1.9,"6b7a80","3b4246","flat"),(126.4,3.6,1.9,"8c8f8e","4a4f52","flat"),(178.6,3.6,1.9,BROWN,"33302e","flat"),(232.,3.4,1.8,"6f7f84","353b3e","flat"),(276.,3.4,1.8,"5b423a","33302e","flat")]
EVEN_GATES = [(44.,5.,2.1,WINE,POST,"flat"),(123.6,3.6,1.9,"6b7a80","3b4246","flat"),(192.6,3.6,1.9,"8c8f8e","4a4f52","flat"),(230.6,4.,2.,BROWN,"b9775c","arch"),(273.4,3.6,1.9,"6f7f84","353b3e","flat"),(296.8,4.,2.,"6b4a33","cdb999","arch"),
              (351.4,3.2,1.8,"8c8f8e","4a4f52","flat"),(400.4,3.4,1.9,"5f7f92","d5cfc0","flat"),(480.,4.4,1.9,"4a3a36","b98562","flat")]
ODD = [
    (31.,57.6,9.4,9.4,"sheet",1.8,"b3a49c","6f625c",2.5),(57.6,62.6,9.4,9.4,"sheet",1.8,"b3a49c","6f625c",2.5),(69.4,85.2,9.4,9.4,"sheet",1.8,"8a4a42","3b2c2a",2.5),
    (92.8,112.,9.4,9.4,"sheet",1.9,"5b423a","33302e",2.5),(112.,139.,9.6,10.2,"sheet",1.8,"8c8f8e","4a4f52",2.5),(146.2,160.4,9.8,9.4,"sheet",1.8,"3d6a94","2b3138",2.5),
    (166.8,182.6,9.4,9.4,"sheet",1.8,"6d4a40","33302e",2.5),(186.2,222.8,9.4,9.4,"picket",1.5,"75624e","493e33",2.4),
    (230.,251.,10.4,10.8,"sheet",1.7,"6f7f84","353b3e",2.5),(261.,280.6,10.8,10.8,"sheet",1.8,"5b423a","33302e",2.5),
    (337.8,337.9,9.2,9.2,"sheet",1.8,BROWN,"33302e",2.5),(343.4,373.,5.8,5.6,"sheet",1.9,"5b423a","33302e",2.5),(373.,401.,5.6,5.6,"sheet",1.8,"4a5f86","2b3138",2.5),
    (410.2,435.2,5.6,5.2,"sheet",1.8,"8b9698","4a4f52",2.5),(453.4,466.,4.9,4.9,"picket",1.4,"75624e","493e33",2.4),(478.6,512.,5.,4.8,"sheet",1.8,"7d8a8c","3b4246",2.5),(521.6,550.,4.4,4.,"picket",1.4,"6b5846","45392f",2.4),
]
EVEN = [
    (66.,89.4,-4.8,-4.8,"sheet",1.8,"6b4a40","33302e",2.5),(120.2,132.,-4.8,-4.6,"sheet",1.8,"8c8f8e","4a4f52",2.5),(140.,170.4,-4.6,-4.6,"sheet",1.9,"2c6f6c","26393a",2.5),
    (175.6,199.,-4.6,-4.6,"sheet",1.8,"8c8f8e","4a4f52",2.5),(199.,235.2,-4.6,-4.7,"sheet",2.,BROWN,"b9775c",3.),(244.4,280.,-4.7,-4.8,"sheet",1.8,"8b9698","4a4f52",2.5),
    (292.,328.,-4.6,-4.2,"sheet",2.,"6b4a33","cdb999",3.),(335.,353.6,-4.2,-4.4,"sheet",1.7,"7d8a8c","3b4246",2.5),(359.4,372.,-4.4,-4.5,"sheet",1.8,"7c2f2e","3b2326",2.5),
    (372.,398.,-4.5,-4.4,"mesh",1.6,"8d9492","4f5452",2.7),(398.,414.6,-4.4,-4.4,"sheet",1.9,"5f7f92","d5cfc0",3.),(432.4,460.,-4.2,-4.4,"mesh",1.5,"8d9492","4f5452",2.7),
    (460.,486.,-4.4,-4.8,"sheet",1.9,"4a3a36","b98562",3.),(486.,505.,-4.8,-7.4,"picket",1.4,"75624e","493e33",2.4),(505.,517.,-7.4,-13.4,"picket",1.4,"75624e","493e33",2.4),
]
for line in ODD:
    ROAD.fences += cut(line,[g[:2] for g in ODD_GATES]) if line[1]-line[0]>1. else []
for line in EVEN:
    ROAD.fences += cut(line,[g[:2] for g in EVEN_GATES])
_d = lambda lines,s:next((a[2]+(a[3]-a[2])*(s-a[0])/(a[1]-a[0]) for a in lines if a[0]<=s<=a[1]),None)
for lines,gates in ((ODD,ODD_GATES),(EVEN,EVEN_GATES)):
    for s,w,h,c,q,style in gates:
        ROAD.gates.append((s,_d(lines,s) or -4.8,w,h,c,q,style))
ROAD.sides = [
    # s, d0, d1, kind, height, colour, post, section. Seams of the plots in the image.
    (31.,9.4,40.,"sheet",1.8,"b3a49c","6f625c",2.5),(112.,30.,40.,"mesh",1.5,"8d9492","4f5452",2.7),(160.2,10.,16.,"mesh",1.5,"8d9492","4f5452",2.7),(186.2,16.4,40.,"mesh",1.4,"8d9492","4f5452",2.7),
    (222.6,12.,40.,"mesh",1.4,"8d9492","4f5452",2.7),(251.,18.6,40.,"mesh",1.4,"8d9492","4f5452",2.7),(280.6,10.8,40.,"mesh",1.4,"8d9492","4f5452",2.7),
    (325.6,12.,38.,"picket",1.4,"6b5846","45392f",2.4),(337.8,22.,40.,"mesh",1.4,"8d9492","4f5452",2.7),(373.,5.6,36.,"mesh",1.5,"8d9492","4f5452",2.7),(411.,22.4,36.,"mesh",1.4,"8d9492","4f5452",2.7),
    (440.6,13.2,34.,"mesh",1.4,"8d9492","4f5452",2.7),(461.6,5.,34.,"mesh",1.4,"8d9492","4f5452",2.7),(488.,5.,34.,"mesh",1.4,"8d9492","4f5452",2.7),(550.,4.,34.,"picket",1.4,"6b5846","45392f",2.4),
    (85.4,-19.8,-38.,"mesh",1.4,"8d9492","4f5452",2.7),(144.,-4.6,-36.,"mesh",1.5,"8d9492","4f5452",2.7),(199.,-4.6,-36.,"sheet",1.8,BROWN,"33302e",2.5),(246.2,-13.2,-36.,"mesh",1.4,"8d9492","4f5452",2.7),
    (328.4,-4.2,-40.,"sheet",1.9,"4b4240","33302e",2.5),(335.,-4.2,-38.,"mesh",1.4,"8d9492","4f5452",2.7),(372.,-4.5,-36.,"mesh",1.4,"8d9492","4f5452",2.7),(460.,-4.4,-30.,"mesh",1.5,"8d9492","4f5452",2.7),
]
WEB = ("mesh",1.4,"8d9492","4f5452",2.7)
_run = lambda *q:[ROAD.at(s,d) for s,d in q]
ROAD.lines = [
    # Red-brown sheets between brick posts above the grass bank of no. 4.
    ([(-965.4,244.6),(-962.6,247.2),(-960.6,251.4),(-958.8,258.),(-955.4,267.),(-954.4,276.),(-957.,283.)],"sheet",1.9,"612d2e",POST,2.9),
    # Low pale brick wall with posts along the drive of the cafe, panorama n7.
    ([(-938.6,277.4),(-941.,279.4),(-950.,290.),(-955.,296.),(-963.,305.4)],"brick",.85,"cdbb9c","d2c2a4",2.6),
    # Rear line of the gardens towards the pond.
    (_run((85.,-38.),(112.,-36.),(140.,-35.6)),*WEB),(_run((140.,-35.6),(170.,-35.6),(199.,-36.),(246.,-38.),(286.,-35.8),(300.,-35.)),*WEB),
    (_run((335.,-38.),(372.,-38.6)),*WEB),(_run((460.,-30.),(488.,-29.4),(504.,-25.4),(513.,-19.),(517.,-13.4)),*WEB),
]
ROAD.drives = [(s,d,half,"dirt") for s,d,half in [
    (66.,8.6,2.2),(60.,9.4,1.7),(89.,8.3,3.4),(126.4,9.6,2.2),(142.6,10.4,2.4),(163.6,9.4,2.4),(178.6,9.4,1.8),(226.4,9.8,2.8),(232.,10.,1.7),(256.,11.,3.2),(276.,10.8,1.7),(284.4,10.8,2.2),(304.4,14.,6.),(315.,11.6,2.2),
    (437.8,5.,2.),(446.6,11.,3.2),(472.,8.,3.4),(518.,4.8,2.6)]]
# Lean-to porches and sheds at the far end. The image shows their roofs, height,
# walls and doors are estimates. side, depth, length, shift, roof, wall
for _id,_lean in {427812486:[-1,3.2,9.8,.4,"dfe3e2","d9d6cc"],427812483:[-1,3.,7.4,0.,"b9bfbe","a9b0ad"],427812505:[-1,3.2,8.6,1.4,"b9bfbe","b8a68f"],
                  427812500:[0,2.6,4.6,-3.2,"c9cfcd","c1ae96"],31134404:[0,2.4,6.4,2.,"5b4446","b98d6c"],427812502:[0,2.2,4.8,3.4,"a7b4b5","c2b29b"],
                  31136242:[1,2.8,8.2,0.,"b8c1bf","b9a994"],427801073:[-1,2.6,7.,.6,"aab6b6","bfa68c"]}.items():
    ROAD.homes[_id][-1]["veranda"] = _lean
ROAD.garages += [
    (438.4,23.6,5.4,10.4,2.5,"a9aca6","siding_wall","7d8688","c3cbca","shed",1),(463.,22.6,5.8,11.6,2.5,"a99c88","planks",BROWN,"b3babb","shed",1),
    (491.4,25.,4.8,7.2,2.4,"8a7360","planks",BROWN,"b3babb","shed",1),(507.4,5.4,4.6,6.,2.4,"8a7360","planks",BROWN,"6b5350","shed",1),
    (469.4,33.,6.,5.4,2.4,"a2573f","brickw",BROWN,"b8403a","shed",1),(395.6,25.6,6.8,4.6,2.3,"b9b6ac","brickw","8a9292","d3d7d4","shed",2),
    (541.6,25.,14.6,4.6,2.5,"b9b6ac","brickw","8a9292","ccd1cf","shed",3),(435.4,-15.,3.4,4.4,2.3,"8a7360","planks",BROWN,"5b4a49","shed",1),
    (380.8,8.,3.6,4.8,2.3,"8a7360","planks",BROWN,"6d6a62","shed",1),
]
ROAD.plots = [(147.,158.,-30.,-18.),(203.,212.,-30.,-10.),(236.,246.,-34.,-14.),(270.,284.,-33.,-15.),(330.,372.,-36.,-24.),(492.,510.,-24.,-15.),(75.,86.,-34.,-20.),(86.,97.,28.,40.),(206.,222.,24.,40.),(250.,262.,20.,40.),(362.,375.,8.,30.),(412.,418.,10.,34.),(481.,488.,8.,34.),(506.,513.,8.,34.),(540.,550.,6.,24.)]
ROAD.clear_lines = [[ROAD.at(332.,0.),ROAD.at(332.,36.)]]
ROAD.orchard = [(31.,60.,11.,24.),(68.,86.,10.,36.),(92.,112.,10.,14.),(144.,162.,10.,36.),(187.,222.,10.,40.),(230.,280.,11.,40.),(285.,328.,12.,42.),(343.,411.,7.,42.),(412.,460.,6.,36.),(462.,550.,6.,36.),
                (66.,92.,-38.,-6.),(92.,140.,-36.,-19.),(140.,199.,-34.,-7.),(199.,212.,-34.,-6.),(246.,300.,-34.,-7.),(300.,328.,-38.,-6.),(335.,372.,-38.,-6.),(460.,504.,-28.,-6.)]
ROAD.plants = [
    # Lilacs, limes and birches of the image on the verge.
    (117.,7.,6,1.1),(121.,7.4,7,.8),(100.,7.4,7,.6),
    (156.,6.6,7,.7),(190.,7.,7,.85),(194.4,6.8,9,1.05),(199.,7.,7,.85),(213.6,7.,9,1.1),(218.,7.2,7,.95),(222.,7.,9,1.),(240.,7.6,3,.4),(245.,7.8,7,1.1),(266.,7.6,7,1.),(270.6,8.,3,.38),
    (74.4,-6.6,3,.42),(71.,-20.,6,1.2),(74.6,-22.,6,1.1),(78.,-21.4,6,1.2),(70.6,-26.,6,1.1),(72.,-30.6,6,1.),
    (459.,6.2,7,1.1),(463.6,7.6,6,1.25),(496.,3.9,7,.6),(533.4,6.6,3,.46),(537.4,7.4,3,.42),
    (246.6,33.,7,1.1),(385.,25.,6,1.2),(379.,27.,6,1.1),
    # Wild garden before the blue house and the belt between 429 and 460.
    *[(375.+3.3*i,-8.-6.2*j-1.1*((i*7+j*3)%4),(6,9,7,3,6)[(i*2+j)%5],(1.25,1.2,1.2,.5,1.35)[(i*2+j)%5]) for i in range(8) for j in range(4)],
    *[(436.6+3.1*i,-6.6-5.6*j-1.*((i*5+j*3)%4),(9,6,7,6,3)[(i+j*2)%5],(1.15,1.3,1.1,1.2,.45)[(i+j*2)%5]) for i in range(8) for j in range(3)],
]
ROAD.plants_world = [
    # Two blue spruces and the broad crowns above the bank of no. 4, panorama n3.
    (-958.5,254.3,2,.47),(-958.1,252.,2,.5),
    (-958.6,266.6,4,.55),(-961.6,263.6,4,.6),(-963.4,268.4,4,.55),(-957.6,273.,4,.45),(-961.4,274.4,3,.45),(-957.6,279.2,6,1.4),
    # Willow shrubs at the bend of the kerb.
    (-963.2,238.4,8,.36),(-965.8,240.,8,.32),(-961.6,241.4,9,1.),(-967.6,238.,9,1.1),(-960.,243.6,9,.9),
    # Three spruces at the corner of no. 1,
    # behind its fence, panorama x0.
    (-991.6,241.4,2,.62),(-996.8,247.2,2,.72),(-1003.5,255.6,2,.66),
]
# Closed thicket on the slope between no. 4 and the drive of the cafe, panorama
# n7: hazel stands for the bird cherry and ash-leaved maple of the picture.
SLOPE = [(-942.4,277.6),(-951.4,288.6),(-956.6,294.6),(-964.6,303.6),(-973.,297.6),(-959.4,285.4),(-954.2,276.4),(-951.4,267.6),(-944.8,270.4)]


def _thicket():
    from shapely import Point,Polygon
    area = Polygon(SLOPE)
    rng = np.random.default_rng(10917)
    out = []
    for _ in range(4000):
        p = (rng.uniform(-974,-941),rng.uniform(267,304))
        if area.contains(Point(p)) and min((math.dist(p,q) for q in out),default=9.)>2.1:
            out.append(p)
    return [(round(x,2),round(z,2),8 if i%9==4 else 9,round(float(rng.uniform(.34,.42) if i%9==4 else rng.uniform(1.15,1.6)),2)) for i,(x,z) in enumerate(out)]


ROAD.plants_world += _thicket()
# The gable of no. 1 is open to the junction, panorama x0.
ROAD.bare = [(-1008.,-982.,222.,247.)]
ROAD.clear_areas = [(-12.,36.,-34.,-8.),(-14.,6.,-60.,-34.),(30.,42.,5.,13.),(34.,62.,-41.,-28.),(28.,64.,9.6,26.),(38.,78.,-53.,-39.),(28.,300.,3.,9.),(338.,550.,-4.,5.)]
ROAD.guard = math.inf
# Block with the steep dark roof, its ridge across the street. No windows on
# the two sides seen from Zavarykina.
BLOCK = dict(rect=[*ROAD.at(35.6,-11.2),12.6,11.4,round(math.atan2(-.5735,-.8192),4)],
             kam=dict(eaves=3.3,roof="mansard",rise=4.3,wall="cdc6b8",fabric="brickw",top="4f3239",front=0,left=0,right=0,back=2,gable="cdc6b8",verge="8e4632",plain=1,stack="33292a"))
# Lamps of the regular row next to the entry and their places in the pictures.
LAMPS = {(-959.3,233.1):(-960.6,247.6),(-991.9,253.1):(-982.6,238.6),(-954.4,239.5):None}


def lamps(rows):
    out = []
    for row in rows:
        near = next((k for k in LAMPS if math.dist(k,row[:2])<1.5),None)
        if near is None:
            out.append(row)
        elif LAMPS[near]:
            row = list(row)
            row[:2] = LAMPS[near]
            out.append(row)
    return out


def furniture():
    out = ROAD.set_()
    out["extra"].append(BLOCK)
    # High grass of the bank between the fence and the walk, panorama n3.
    import zavarykina
    rng = np.random.default_rng(10911)
    out["high"] = []
    from shapely import Point,Polygon
    walk = [zavarykina.point(q,-6.9) for q in np.arange(624.,662.,2.)]
    bank = Polygon([(p.real,p.imag) for p in walk]+[(-961.6,247.4),(-960.,251.6),(-958.2,258.2),(-954.8,267.1),(-953.8,276.),(-947.,277.)]).buffer(0)
    lo,hi = np.array(bank.bounds[:2]),np.array(bank.bounds[2:])
    while len(out["high"])<3400:
        p = rng.uniform(lo,hi)
        if bank.contains(Point(p)):
            out["high"] += [round(float(p[0]),2),round(float(p[1]),2)]
    # Concrete pole at the drive of the cafe.
    out["poles"] = [[-940.4,280.9,6.7,0.,0.]]
    out["wires"] = [[-940.4,280.9,6.78],[*LAMPS[(-959.3,233.1)],6.78],[*LAMPS[(-991.9,253.1)],6.78],[-1008.84,290.23,6.78],[-1037.91,318.88,6.78]]
    return out


def shapes():
    from kamyshlinskaya import _shape
    return ROAD.shapes()+[_shape(BLOCK["rect"])]


ROAD.blocks = [BLOCK["rect"]]
settle,core_trees,outer_ground,verge = ROAD.settle,ROAD.core_trees,ROAD.outer_ground,ROAD.verge
# Wide asphalt mouth at Zavarykina and the kerb under the willow shrubs.
MOUTH = [(-951.,219.),(-960.,224.),(-970.,228.6),(-978.,236.),(-973.6,240.6),(-968.4,237.4),(-962.,235.4),(-955.,237.4),(-950.,240.)]
# Drive between that wall and the cafe.
COURT = [(-938.4,278.4),(-940.6,280.2),(-949.6,290.7),(-954.6,296.7),(-962.6,306.),(-957.4,306.),(-951.,300.4),(-945.6,296.),(-940.,292.6),(-932.6,289.),(-934.4,281.4)]
KERB = [(-953.7,238.35),(-955.2,237.7),(-958.6,236.),(-962.,235.5),(-965.4,236.2),(-968.6,237.7),(-973.4,240.9)]


# Plot of no. 4 on its bank: the fence stands well above the eye of the camera
# in the panorama n3. The height of the ground behind it is an estimate.
PLOT = [(-971.,243.4),(-963.4,247.),(-961.2,251.2),(-959.4,258.),(-956.,267.),(-957.,276.),(-972.,284.),(-983.,283.),(-991.,272.),(-987.,261.),(-978.,249.)]
TOP = 20.35


def raise_bank(hgt, x0, z0, step, bl):
    """Before the ground is levelled under the houses."""
    from shapely import Point,Polygon
    plot = Polygon(PLOT)
    cafe = [b["rect"] for b in bl if b["id"] in (427812490,)]
    for j in range(int((228-z0)/step),int((300-z0)/step)):
        for i in range(int((-1005-x0)/step),int((-940-x0)/step)):
            x,z = x0+i*step,z0+j*step
            away = plot.distance(Point(x,z))
            if away<7.2 and hgt[j,i]<TOP:
                k = 1-away/7.2
                hgt[j,i] += (TOP-hgt[j,i])*k*k*(3-2*k)
    for b in bl:
        if b["id"]==31136236:
            b["y"] = TOP
    # Even fall of the drive along the cafe, the slope begins behind its wall.
    drive = Polygon(COURT)
    a,q = np.array([-934.,282.]),np.array([-957.,305.])
    u = (q-a)/np.hypot(*(q-a))
    for j in range(int((272-z0)/step),int((314-z0)/step)):
        for i in range(int((-972-x0)/step),int((-926-x0)/step)):
            p = np.array([x0+i*step,z0+j*step])
            away = drive.distance(Point(p))
            wall = min(math.hypot(max(abs((p-r[:2])@(math.cos(r[4]),math.sin(r[4])))-r[2]/2,0),max(abs((p-r[:2])@(-math.sin(r[4]),math.cos(r[4])))-r[3]/2,0)) for r in cafe)
            if away<4. and wall>1.5:
                k = (1-away/4.)*min(1.,(wall-1.5)/2.)
                t = float(np.interp((p-a)@u,(0.,9.,18.,32.),(15.35,14.7,13.9,13.4)))
                hgt[j,i] += (t-hgt[j,i])*k*k*(3-2*k)


def fill(shape, paved, stone, dirt, x0, z0):
    """Asphalt inside a polygon."""
    p = np.array(shape)
    lo,hi = p.min(0)-2,p.max(0)+2
    c = np.s_[int(lo[1]-z0):int(hi[1]-z0),int(lo[0]-x0):int(hi[0]-x0)]
    zz,xx = np.mgrid[c]
    x,z = xx+x0+.5,zz+z0+.5
    odd = np.zeros(x.shape,bool)
    for a,b in zip(shape,[*shape[1:],shape[0]]):
        odd ^= ((a[1]>z)!=(b[1]>z))&(x<(b[0]-a[0])*(z-a[1])/(b[1]-a[1]+1e-9)+a[0])
    for m,v in ((paved,1.),(stone,0.),(dirt,0.)):
        m[c] = np.where(odd,v,m[c])


def ground(paved, stone, dirt, x0, z0):
    ROAD.ground(paved,stone,dirt,x0,z0)
    fill(MOUTH,paved,stone,dirt,x0,z0)
    fill(COURT,paved,stone,dirt,x0,z0)


def outer_trees(tr, *args):
    return ROAD.outer_trees(tr,*args,226000-len(tr))


def wild(urban, x0, z0):
    """Uncut herbs of the bank below no. 4."""
    for x,z,r in [(-955.,246.,8.),(-949.,258.,7.),(-944.,270.,7.),(-962.,238.,5.)]:
        i,j,q = int(x-x0),int(z-z0),int(r+3)
        cut_ = np.s_[j-q:j+q,i-q:i+q]
        zz,xx = np.mgrid[cut_]
        k = np.clip((np.hypot(xx+x0-x,zz+z0-z)-r)/3.+.5,.35,1)
        urban[cut_] = np.minimum(urban[cut_],k)
