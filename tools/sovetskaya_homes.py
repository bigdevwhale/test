"""Private houses of Sovetskaya between the flats on the shore road and Profsoyuznaya.

Street panoramas of May show the crossing with Pervomayskaya and the west end
at the shore road (data/src/street_sources.json, keys pan:ks_sq_v4...v11, v34,
v36, v39, pan:ks_s1071, pan:av_s1080). Houses 10-35 are known from above only:
roof shape, colour, garages and fence lines follow the orthophoto, their walls,
windows and fence colours are estimates.
s - metres from the shore road, d - offset, positive towards the odd numbers.
"""
import math
import numpy as np
from private_street import Street

ROAD = Street([(1356.61,-161.18),(1317.92,-230.24),(1292.24,-289.81),(1277.83,-313.35),
               (1246.81,-324.55),(1218.95,-335.),(1129.83,-289.12),(1036.01,-240.81),
               (949.8,-196.42),(849.51,-144.78)],1086)

# id: s, d, width along the street, depth, eaves, roof, rise, wall, fabric, roof colour, details
ROAD.homes = {
    528049951: (37.3,-11.9,12.4,9.6,3.,"s",2.9,"c6b7a4","brickw","b0b5b8",dict(front=3,gable="a9a498")),
    528049950: (65.,-10.8,8.2,8.6,2.75,"s",3.5,"cdc7b8","plaster","2f8d8a",dict(front=2,gable="4a3b30",planks=1,verge="c9cdc8",veranda=(1,3.4,6.8,0.,"2f8d8a","cdc7b8"))),
    528049948: (64.6,18.8,8.6,9.2,2.65,"s",4.2,"ddd6c2","siding_wall","6b4a47",dict(front=2,gable="dcdcd4",veranda=(-1,2.8,8.8,0.,"a8574b","d9cfae"))),
    528049953: (94.6,-13.3,11.,10.8,2.85,"s",4.,"9c4a35","brickw","8a3336",dict(front=2,left=2,gable="d3d6d6",verge="7c2a2c",stack="8a3230")),
    528049954: (122.2,-14.6,11.,12.8,3.1,"d",3.9,"aa6640","brickw","4a3a38",dict(front=2,gable="aa6640")),
    528049941: (126.8,14.,13.,12.4,3.35,"s",3.7,"ad5d37","brickw","ad4440",dict(front=3,gable="ad5d37",cross=(-2.8,5.2,2.9))),
    528049956: (289.9,-12.6,11.8,12.6,3.2,"s",4.,"b0664a","brickw","5a3f3e",dict(front=3,gable="b0664a")),
    528049955: (318.2,-13.2,13.6,12.4,3.3,"hip",3.9,"cfad81","brickw","5a3d3e",dict(front=3,cross=(1.4,4.8,2.7),gable="cfad81")),
    528049910: (243.4,18.8,9.4,12.4,3.1,"d",2.9,"cb8e6e","brickw","92959a",dict(front=2,gable="cb8e6e",porch=1)),
    528049959: (355.,-12.8,10.2,10.6,3.,"s",3.2,"c7c6bb","siding_wall","6a5250",dict(front=3,gable="c7c6bb")),
    528049911: (276.,16.8,10.2,10.2,3.,"d",2.8,"b47a5a","brickw","7f756c",dict(front=2,gable="8c6b57",planks=1)),
    528049961: (393.6,-12.4,19.,10.2,3.05,"s",3.1,"d8c2a7","brickw","85888d",dict(front=5,gable="d8c2a7")),
    528049960: (426.,-11.6,13.2,9.4,3.05,"s",3.1,"c2bbb3","brickw","6a6d72",dict(front=4,gable="c2bbb3")),
    528049900: (353.6,19.8,9.6,15.,3.2,"hip",3.5,"d4b88e","planks","5b4344",dict(front=2)),
    528049968: (451.2,-14.,12.2,11.2,3.05,"s",3.6,"c1936c","brickw","6d5b59",dict(front=3,gable="c1936c")),
    528049965: (391.,19.4,12.8,13.4,3.4,"hip",4.1,"cdbca9","brickw","574041",dict(front=3,cross=(2.8,6.,3.),gable="cdbca9")),
    528049969: (483.6,-13.,20.2,11.4,3.2,"s",3.5,"b36847","brickw","b5583f",dict(front=5,cross=(-6.2,7.2,3.6),gable="b36847")),
    528049901: (425.3,17.6,8.6,12.,3.,"s",2.9,"ded5b4","plaster","837f7b",dict(front=2,gable="ded5b4")),
    528049970: (523.2,-12.,12.4,11.,3.05,"s",3.9,"d4be99","brickw","5d3f3e",dict(front=3,gable="d4be99")),
    527846501: (454.4,20.,12.2,13.6,3.3,"s",4.3,"a96246","brickw","6b4c49",dict(front=3,cross=(1.6,6.8,3.3),gable="a96246")),
    528051205: (549.8,-12.8,11.4,8.8,2.9,"s",2.6,"d1b987","planks","7b7472",dict(front=3,gable="d1b987",planks=1)),
    527846500: (484.2,18.2,9.,10.4,2.85,"s",3.,"cba774","planks","81776b",dict(front=3,gable="a88a63",planks=1)),
    528051209: (593.2,-13.6,20.6,9.,3.,"s",2.8,"d0b38b","brickw","6f4c44",dict(front=5,share=.42,halves=("cfb893","brickw","9c9a97"),gable="d0b38b")),
    527846499: (523.2,18.8,9.4,11.6,3.05,"hip",3.3,"d3d0be","plaster","4e5157",dict(front=2,porch=1)),
    528051210: (630.,-14.,12.6,12.8,3.2,"s",4.1,"b58a63","brickw","5b3f3e",dict(front=3,gable="6b4a43",stack="4a2f2d")),
    527846482: (554.,21.8,12.8,17.6,5.6,"d",3.6,"cb895e","brickw","4d3a3a",dict(front=3,gable="cb895e")),
    527846481: (599.,18.8,15.,12.4,3.3,"s",4.3,"c1ae95","plaster","bfc4c7",dict(front=4,cross=(-.4,6.4,3.2),gable="c1ae95")),
    527846480: (631.,20.2,14.8,12.,3.4,"s",4.1,"aa5537","brickw","3f626d",dict(front=3,cross=(-.4,6.4,3.1),gable="aa5537")),
}
# Houses at the crossings: x, z, width, depth, angle in world metres.
ROAD.world = {
    # Bungalow with an attic and an orange boarded veranda, Pervomayskaya 2.
    528049952: ([1292.7,-199.7,11.6,9.4,2.64],2.75,"s",3.7,"7c5a42","planks","5f4640",dict(front=2,gable="6a4a38",planks=1,veranda=(0,2.8,8.,-1.4,"6a4e48","b9713a"))),
    # Two storeys of orange brick, blind arches and a green roof.
    528049942: ([1342.67,-268.09,29.2,15.6,-.497],5.95,"s",3.,"a94f35","brickw","2f8f62",dict(front=6,cross=(-10.2,7.6,3.4),gable="a94f35",verge="2f8f62",porch=1,door=(5.84,"e6e6e0"),shutter=(11.4,2.7,2.9,"2f8f72"),stack="2f8f62")),
    528049933: ([1293.1,-310.2,14.4,10.,1.24],3.1,"s",3.1,"ddd7bd","planks","3f4956",dict(front=3,gable="ddd7bd",planks=1)),
    # Long building with a flat grey roof at Promyslovaya.
    528049912: ([1133.38,-318.21,26.8,11.4,1.107],5.8,"s",.42,"d9cdab","brickw","8b8d92",dict(front=7,back=7,left=2,right=2,plain=1)),
    # White metal roof at the corner of the shore road.
    528051211: ([889.4,-112.,12.6,10.6,-.26],2.9,"s",3.9,"bdb0a2","plaster","e4e7e8",dict(front=3,left=2,gable="bdb0a2",verge="e8e8e4",stack="d8d8d4")),
    528051208: ([925.2,-120.9,22.6,13.,-.234],2.95,"s",3.6,"b99f86","brickw","5f4240",dict(front=6,gable="b99f86",verge="6a4a47")),
    528051207: ([967.7,-130.4,13.4,11.,-.316],2.95,"s",3.6,"6f5a48","planks","2b7a68",dict(front=3,gable="6f5a48",planks=1,verge="d8d6cc")),
    525149591: ([845.9,-117.1,14.2,11.6,-.26],3.3,"jerkin",5.4,"cfb185","brickw","b2322f",dict(front=2,left=3,right=2,gable="cfb185",stack="a5302d",verge="9d2c2b",
                turret=(3.4,8.,4.7,3.3,4.9),flues=((1.2,1.1,1.15,2.),(4.9,1.5,.6,1.5),(-2.6,-1.6,.6,1.3)),glass=(-4.4,6.2,3.))),
    # Two storeys of red brick, arched window in the front gable, next to the garage.
    525149590: ([806.7,-105.3,15.6,14.,-.3],5.9,"s",3.6,"9d4a36","brickw","4c9058",dict(front=4,gable="9d4a36",verge="4c9058",cross=(4.2,6.,3.2))),
    525149592: ([832.3,-144.1,14.6,10.4,-.463],3.3,"s",4.4,"ddd4c4","plaster","bb3b33",dict(front=3,cross=(0,6.,3.2),gable="e2e0da",verge="ece9e2")),
}
ROAD.extra = [
    (52.6,-12.4,9.2,13.,3.05,"d",3.3,"b39a78","brickw","8c3a3a",dict(front=2,gable="d8d2c4")),
    (41.3,15.6,11.,16.4,3.1,"hip",3.3,"c0866a","brickw","a8464a",dict(front=2,left=3,right=3)),
]
BROWN,DARK = "4a322c","37261f"
ROAD.fences = [
    # Number 5 keeps its own wrought front, this is the rest of the line.
    (29.8,35.6,6.2,6.6,"leaf",1.75,"8c4a50","cdc6b4",2.3),
    (57.,76.4,8.4,8.4,"sheet",1.4,"1f5a3c","25382c",2.5),
    (26.,43.6,-2.7,-2.7,"sheet",1.5,BROWN,DARK,2.5),
    (57.6,77.,-2.7,-2.7,"sheet",1.3,BROWN,DARK,2.5),
    (84.8,101.6,-3.4,-3.6,"sheet",1.5,"7a262b","5a1f22",2.5),
    (86.,111.4,6.4,6.,"slats",1.2,"2c8a5b","a85238",4.2),
    (119.4,121.4,5.2,5.2,"sheet",1.7,"77372f","4d2c28",2.5),
    (125.2,143.,5.2,5.2,"sheet",1.7,"77372f","4d2c28",2.5),
    (118.8,141.6,-4.8,-4.8,"sheet",1.55,"6c3e36","432c28",2.5),
    (152.4,163.,4.2,3.8,"sheet",1.5,"446860","30443f",2.5),
    (239.,250.,10.6,10.6,"picket",1.3,"754540","53342f",2.4),
    (254.,284.4,10.6,10.4,"picket",1.3,"6a5a4c","4d4037",2.4),
    (280.6,286.2,-3.2,-3.2,"sheet",1.7,"5f3431","3d2725",2.5),
    (290.2,299.4,-3.2,-3.3,"sheet",1.7,"5f3431","3d2725",2.5),
    (304.6,327.4,-3.4,-3.4,"sheet",1.75,"5b3331","a98a68",3.2),
    (346.,361.6,9.8,9.8,"sheet",1.7,"4a5236","333a29",2.5),
    (365.4,376.8,9.8,9.8,"sheet",1.7,"4a5236","333a29",2.5),
    (351.8,362.,-3.6,-3.6,"picket",1.25,"456c76","36525a",2.4),
    (364.6,370.6,-3.6,-3.6,"picket",1.25,"456c76","36525a",2.4),
    (377.4,402.6,-4.2,-4.2,"sheet",1.4,"557266","3d5049",2.5),
    (419.8,433.6,-4.2,-4.2,"picket",1.3,"7c4944","55352f",2.4),
    (409.6,414.8,10.6,10.6,"picket",1.3,"516b65","3c4f4a",2.4),
    (419.4,433.,10.6,10.6,"picket",1.3,"516b65","3c4f4a",2.4),
    (443.4,464.4,-3.2,-3.2,"sheet",1.5,"6f473b","4a302a",2.5),
    (445.8,461.6,10.2,10.,"sheet",1.7,"6e3c36","a96a4e",3.2),
    (463.,494.4,9.8,9.6,"picket",1.2,"75604f","56463b",2.4),
    (488.,508.,-3.6,-3.6,"sheet",1.55,"78382f","4c2925",2.5),
    (516.4,531.2,-3.2,-3.2,"sheet",1.65,"6b3530","452825",2.5),
    (509.4,528.4,10.2,10.4,"sheet",1.6,"7d473f","53322d",2.5),
    (542.6,559.6,-3.,-3.,"picket",1.3,"7b5a49","574036",2.4),
    (571.4,606.,-4.6,-4.4,"picket",1.3,"4d6f5c","385044",2.4),
    (539.6,563.6,9.,9.,"sheet",1.75,"5c3630","3f2723",2.5),
    (577.4,589.6,10.2,10.2,"sheet",1.6,"763d33","4d2b26",2.5),
    (594.4,607.4,10.4,10.4,"bars",1.4,"2e2b29","b9a68c",3.2),
    (627.4,641.2,10.,10.,"sheet",1.7,"7c3d34","a85a3f",3.2),
    (621.6,643.8,-3.6,-3.6,"sheet",1.55,"7a3b30","c2a877",3.1),
]
ROAD.sides = [
    (26.,-2.7,-24.,"sheet",1.5,BROWN,DARK,2.5),
    (77.,-2.7,-21.,"sheet",1.3,BROWN,DARK,2.5),
    (76.4,8.4,25.,"sheet",1.4,"1f5a3c","25382c",2.5),
    (84.8,-9.8,-26.,"sheet",1.5,"7a262b","5a1f22",2.5),
    (143.,5.2,24.,"sheet",1.7,"77372f","4d2c28",2.5),
    (327.4,-3.4,-29.,"sheet",1.7,"5b3331","a98a68",3.2),
    (346.,9.8,28.,"sheet",1.7,"4a5236","333a29",2.5),
    (433.,10.6,27.,"picket",1.3,"516b65","3c4f4a",2.4),
    (443.4,-3.2,-24.,"sheet",1.5,"6f473b","4a302a",2.5),
    (531.2,-3.2,-26.,"sheet",1.65,"6b3530","452825",2.5),
    (528.4,10.4,28.,"sheet",1.6,"7d473f","53322d",2.5),
    (542.6,-3.,-24.,"picket",1.3,"7b5a49","574036",2.4),
    (539.6,9.,32.,"sheet",1.75,"5c3630","3f2723",2.5),
    (641.2,10.,27.,"sheet",1.7,"7c3d34","a85a3f",3.2),
    (643.8,-3.6,-34.,"sheet",1.55,"7a3b30","c2a877",3.1),
]
RUST,CREAM = "7d3a2d","c9b483"
ROAD.lines = [
    # Pervomayskaya 7: level green sheets between brick posts, gate at the garage.
    ([ROAD.at(86.,6.4),(1340.6,-251.4),(1357.1,-261.2)],"slats",1.2,"2c8a5b","a85238",4.2),
    ([(1357.1,-261.2),(1360.9,-263.3)],"sheet",1.3,"256b4c","a85238",4.),
    ([(1360.9,-263.3),(1368.,-267.3)],"slats",1.2,"2c8a5b","a85238",3.6),
    # Corner of Profsoyuznaya and the shore road, brown sheets between cream brick posts.
    ([(872.4,-112.6),(878.8,-97.4)],"sheet",1.5,RUST,CREAM,3.1),
    ([(878.8,-97.4),(890.6,-99.9)],"sheet",1.5,RUST,CREAM,3.),
    ([(890.6,-99.9),(895.4,-100.9)],"sheet",1.5,RUST,CREAM,2.5),
    # Shore road 30: white pickets, then green sheets.
    ([(911.6,-106.),(919.6,-107.9)],"picket",1.5,"dfe0da","cfd0ca",2.6),
    ([(919.6,-107.9),(945.4,-113.6)],"sheet",1.35,"2a6a50","cbb79b",3.1),
    # Profsoyuznaya 11: claret sheets between rubble posts.
    ([(833.8,-97.3),(851.,-102.4),(859.6,-104.9)],"stone_sheet",1.6,"7c2f31","b79f7c",2.9),
    ([(859.6,-104.9),(851.8,-121.)],"stone_sheet",1.6,"7c2f31","b79f7c",2.9),
    # Pervomayskaya 2, dark brown sheets along the lane.
    ([(1277.6,-200.6),(1290.4,-207.7)],"sheet",1.55,"3d2a24","2c201c",2.5),
    ([(1294.2,-209.8),(1299.6,-212.8)],"sheet",1.55,"3d2a24","2c201c",2.5),
    ([(1277.6,-200.6),(1282.6,-191.4)],"sheet",1.55,"3d2a24","2c201c",2.5),
]
ROAD.gates = [
    (54.6,8.4,4.2,1.55,"1f5a3c","25382c","flat"),
    (123.3,5.2,3.6,1.9,"77372f","4d2c28","arch"),(143.6,-4.8,3.4,1.8,"6c3e36","432c28","arch"),
    (252.,10.6,3.4,1.6,"754540","53342f","flat"),(288.2,-3.2,3.6,1.9,"5f3431","3d2725","arch"),
    (302.,-3.4,4.2,2.,"5b3331","a98a68","arch"),(363.5,9.8,3.4,1.9,"4a5236","333a29","flat"),
    (373.2,-3.6,3.8,1.7,"a1623c","36525a","flat"),(417.1,10.6,4.,1.6,"516b65","3c4f4a","flat"),
    (391.6,10.2,4.,2.,"4f423b","cdbca9","wrought"),(418.4,-4.2,1.4,1.7,"7c4944","55352f","flat"),
    (512.,-3.4,4.4,1.9,"6b3530","452825","arch"),(566.2,9.2,4.4,2.,"5c3630","3f2723","arch"),
    (592.,10.4,3.8,1.8,"2e2b29","b9a68c","wrought"),(609.4,10.4,3.4,1.8,"2e2b29","b9a68c","bars"),
    (625.,10.,3.8,1.9,"7c3d34","a85a3f","arch"),
]
# s, d of the front, width, depth, height, wall, fabric, door, roof, kind, bays
ROAD.garages = [
    (46.5,-2.4,5.2,6.,2.6,"b39a78","brickw","7d4a40","c08a80","shed",1),
    (105.4,-4.8,7.2,8.8,2.6,"b07a5c","brickw","5b3b33","a65c56","pediment",1),
    (111.6,-4.8,4.4,8.,2.5,"6a4c40","planks","5a3a33","5d4644","shed",1),
    (115.3,3.8,5.6,22.6,2.75,"ad5d37","brickw","7c2c2b","ad3631","pediment",1),
    (288.3,9.2,5.8,8.,2.6,"b47a5a","brickw","7c3a30","c65a48","shed",1),
    (294.2,9.2,5.2,8.,2.6,"c9c5ba","plaster","6a6663","aaa6a2","shed",1),
    (409.6,-3.,10.6,9.4,2.7,"d8c2a7","brickw","6b6f70","cbcbc7","flat",2),
    (403.4,8.8,8.,11.6,2.95,"cdbca9","brickw","5f5048","bfc5c3","flat",2),
    (461.4,-5.4,6.4,4.2,2.5,"a5694c","brickw","5a342b","b5603c","shed",1),
    (469.3,-3.,6.4,10.6,2.9,"b36847","brickw","5a2f2b","b8706a","pediment",1),
    (510.6,-6.4,5.,8.4,2.6,"d4be99","brickw","5d3d3c","6d6160","shed",1),
    (499.4,9.2,6.8,9.,2.75,"7d8a99","siding_wall","3a5a9a","2f56a4","shed",1),
    (505.8,9.2,5.,8.6,2.6,"7b6250","planks","59423a","66534f","shed",1),
    (562.,-4.2,3.6,7.,2.5,"d1b987","planks","7b6048","c9c6bc","shed",1),
    (566.8,-4.2,4.6,8.,2.6,"b9b3a6","brickw","6b6460","d2d1cc","shed",1),
    (613.4,-4.,14.8,7.8,2.75,"b58a63","brickw","6b3a30","c5c6c3","flat",3),
    (618.4,9.4,6.6,6.2,2.75,"aa5537","brickw","5b4038","c4c8c7","flat",1),
    (574.8,6.8,4.2,8.,2.6,"9d9488","plaster","6e2f2b","7e6a68","shed",1),
]
ROAD.boxes_world = [
    # Shore road, seen on ks_sq_v39: a brown and a white garage under one slab.
    ([903.6,-107.6,3.7,6.4,-.22],2.6,"b9a689","brickw","5f3a2e","6a5c4c","flat",1),
    ([907.5,-108.5,3.7,6.4,-.22],2.6,"b9a689","brickw","d9dad5","6a5c4c","flat",1),
    # Long carport and red-roofed garage of Profsoyuznaya 11, from above.
    ([842.8,-127.2,6.4,11.,-1.87],2.7,"b9a689","brickw","7c2f31","d3d6d6","shed",1),
    ([841.2,-133.,6.,10.4,-1.87],2.9,"b9a689","brickw","7c2f31","b0453f","pediment",1),
]
ROAD.open = [(840.4,-103.1,2.),(1333.,-233.6,3.6)]
ROAD.blocks = [[828.6,-98.8,8.2,10.6,-.32],[854.2,-99.,5.4,5.4,-.27]]
ROAD.awnings = [(89.,-6.6,7.2,5.2,2.5,"7c3040")]
# Yellow main at the crossing with Pervomayskaya and at the west end.
ROAD.pipes = [
    [(57.,7.6,2.05),(77.6,7.6,2.05),(77.6,7.6,4.5),(77.8,-1.8,4.5),(77.8,-1.8,2.05),(77.8,-21.,2.05)],
    [(77.6,7.6,2.05),(77.6,25.,2.05)],
    [(606.8,-2.7,0.),(606.8,-2.7,3.4),(621.2,-2.7,3.4),(621.2,-2.7,2.),(644.8,-2.7,2.),(644.8,-33.,2.)],
]
ROAD.pipes_world = [[(990.6,-127.4,0.),(990.6,-127.4,2.5),(994.4,-128.4,2.5),(994.4,-128.4,0.)]]
# Kinds: 0 birch, 2 spruce, 3 linden, 4 maple, 5 rowan, 6 apple, 7 lilac, 9 hazel.
ROAD.plants = [
    (74.,-9.4,2,.6),(98.4,-4.6,2,.78),(82.6,-11.5,7,.42),(82.8,-14.,9,.4),(82.6,-17.5,7,.46),(82.8,-22.,7,.4),
    (90.,-24.,6,.95),(71.,-17.,6,.7),(61.,-18.,6,.62),
    *[(s,d,k,q) for s,d,k,q in ((92.,17.5,6,1.15),(97.,13.,6,1.05),(90.4,11.4,7,.72),(95.,9.,7,.66),(100.6,17.4,6,.95),(103.6,10.6,7,.8),(108.4,15.,6,.9),(91.,24.,7,.85),(107.4,8.8,9,.8),(88.6,20.4,9,.7))],
    (84.,12.,7,.4),(83.8,17.,7,.34),(84.,22.6,9,.4),
    (79.6,10.6,7,.35),(27.6,-8.,7,.8),(27.8,-13.,7,.85),(28.,-18.5,6,.8),
    (133.,-9.,6,.75),(140.,-11.,6,.8),(147.,-8.6,7,.75),(161.,-6.4,4,.62),(140.,9.4,6,.62),
    (267.6,-6.4,4,.95),(273.4,-9.,5,.95),(262.,-8.,7,1.),(265.4,7.6,2,.72),
    (258.,15.,6,.8),(265.,18.,6,.85),(280.,7.4,7,.7),(300.,8.,7,.7),(318.,8.6,2,.4),
    (346.6,-5.4,2,.62),(366.,-9.,6,.85),(371.,-12.,6,.8),(341.4,16.,5,.75),(341.,22.,4,.62),(369.,18.,6,.8),
    (405.,-15.6,2,.86),(414.,15.6,6,.62),(379.6,-7.,7,.6),
    (447.,-2.2,7,.36),(453.,-2.2,7,.4),(458.6,-2.3,7,.36),(462.,-15.,6,.75),
    (470.,17.4,6,.9),(474.4,13.,7,.95),(476.,20.,6,.9),(492.6,15.,6,.85),(478.,9.,9,.55),(491.,24.,6,.9),
    (494.6,-20.,2,.78),(500.,-9.4,6,.9),(505.,-13.,6,.8),(497.,-7.,7,.85),(515.,13.,6,.6),
    (577.,-2.9,3,.6),(583.8,-2.7,3,.64),(590.4,-2.6,3,.62),(597.,-2.8,3,.58),(577.,-11.,6,.85),(608.,-16.,2,.55),
    (545.,14.,6,.7),(584.,15.,6,.7),(613.,14.4,4,.55),(640.,17.,6,.55),
]
ROAD.plants_world = [
    (897.,-96.6,6,1.5),(892.6,-95.,6,1.25),(927.4,-106.6,9,1.5),(929.4,-107.2,7,1.45),
    (951.4,-112.2,2,.68),(956.8,-112.9,2,.74),(961.6,-114.2,2,.76),(966.6,-115.5,2,.72),(971.8,-116.8,2,.66),(977.2,-118.2,2,.58),
    (982.,-121.6,0,.55),(980.6,-127.4,5,.95),(849.6,-98.9,4,.42),(1284.6,-207.4,7,.62),(1300.6,-196.4,6,.95),
]
# Lawns, beds and glazed tunnels that the pictures show without tall trees.
ROAD.clear_areas = [(78.,112.,6.8,46.),(77.,94.5,-30.,-4.),(28.,77.6,-33.,-3.),(48.,82.,8.6,30.)]
ROAD.plots = [(32.,44.,-23.5,-18.4),(133.,146.,-24.,-13.),(124.,138.,21.5,31.),(255.,269.,13.,25.),(300.,306.,14.,26.),
              (361.,369.,-24.,-14.),(410.,418.,16.,26.),(470.,480.,-31.,-21.),(577.,587.,13.,28.),(603.,611.,-24.,-17.),(613.,620.,18.,30.)]
ROAD.tunnels = [(40.,-20.9,6.4,2.4),(66.6,-21.,7.,2.6),(97.6,-24.6,7.,3.),(97.6,-28.,7.,3.),(103.,15.4,6.4,2.8),(137.4,27.4,2.8,4.4),(361.,24.4,6.,2.8),(430.,-21.8,6.6,2.6)]
# Photographs show pale trodden ground on Pervomayskaya and asphalt without
# kerbs at both ends of Sovetskaya. Its middle is as warm in tone on the
# aerial picture as Pervomayskaya, so it gets the same ground.
ROAD.lanes = [
    ([ROAD.at(4.,0.),ROAD.at(75.,0.)],2.9,"worn"),
    ([ROAD.at(84.,0.),ROAD.at(144.,0.),ROAD.at(150.,0.)],2.8,"ground"),
    ([ROAD.at(150.,0.),ROAD.at(171.6,0.),ROAD.at(204.6,0.),ROAD.at(238.,0.)],2.9,"worn"),
    ([ROAD.at(238.,0.),ROAD.at(330.,0.)],2.8,"ground"),
    ([ROAD.at(338.,0.),ROAD.at(434.,0.)],2.8,"ground"),
    ([ROAD.at(434.,0.),ROAD.at(537.1,0.),ROAD.at(645.,0.)],2.9,"worn"),
    ([(1221.,-181.6),(1244.25,-189.8),(1317.92,-230.24),(1374.89,-262.24),(1424.,-289.9)],2.8,"ground"),
    ([(875.6,-94.),(849.51,-144.78)],3.,"worn"),
]
ROAD.drives = [
    (54.6,8.4,2.,"dirt"),(38.2,6.4,2.2,"stone"),(46.5,-2.6,2.2,"stone"),(105.4,-5.,2.8,"dirt"),(115.3,4.,2.,"stone"),
    (143.6,-5.,1.6,"dirt"),(252.,10.8,1.6,"dirt"),(288.2,-3.4,1.7,"dirt"),(302.,-3.6,1.9,"stone"),
    (291.,9.4,5.4,"dirt"),(363.5,10.,1.5,"dirt"),(363.3,-3.8,.6,"stone"),(373.2,-3.8,1.7,"dirt"),(397.2,9.6,9.6,"stone"),
    (409.6,-3.2,4.6,"stone"),(418.4,-4.4,.6,"stone"),(417.1,10.8,1.8,"dirt"),(469.3,-3.2,2.4,"stone"),
    (502.,9.4,5.,"dirt"),(512.,-3.6,1.9,"stone"),(566.2,9.4,3.6,"stone"),(554.,7.6,8.,"dirt"),(566.8,-4.4,1.9,"stone"),
    (592.,10.6,1.6,"stone"),(609.4,10.6,1.4,"stone"),(613.4,-4.2,6.4,"stone"),(618.4,9.6,2.4,"stone"),(625.,10.2,2.3,"stone"),
]
ROAD.drives_world = [((834.4,-84.),(830.6,-93.8),3.5,"stone"),((896.8,-91.4),(898.7,-102.6),2.,"dirt"),((903.8,-93.),(905.8,-104.),3.6,"dirt"),
                     ((1292.2,-216.),(1289.8,-205.6),1.3,"stone"),((1311.2,-226.6),(1304.6,-236.4),2.2,"stone"),
                     # Asphalt path with a broken kerb beside Pervomayskaya.
                     ((1258.,-190.8),(1297.6,-212.6),.85,"paved"),
                     ((1361.8,-254.6),(1356.6,-266.),2.2,"stone")]
# North side of the shore road, open grass on the pictures.
ROAD.clear_lines = [[(846.,-89.),(879.,-95.6),(923.,-104.6),(985.,-119.4)]]


def boxes():
    """Barred gate towards the shore road, drawn like the others."""
    return [dict(x=899.1,z=-101.7,a=-.21,w=4.2,h=1.75,c=RUST,post=CREAM,kind="flat"),
            dict(x=1292.3,z=-208.7,a=2.64,w=3.4,h=1.6,c="3d2a24",post="2c201c",kind="flat")]


def loose(q):
    """Kerbs drawn by tools/highways.py that the pictures do not show."""
    return ROAD.loose(q.real,q.imag)


_old = []


def revise(bl):
    """After street_survey.apply. The wrought front of no. 5 stays as it was."""
    _old[:] = [(b["rect"][0],b["rect"][1],*b["sov_gate"]) for b in bl if b["id"] in ROAD.homes or b["id"] in ROAD.world if "sov_gate" in b]
    ROAD.revise(bl)


def release(bl):
    """Before writing world.json: these are no longer frontages of photo_sovetskaya."""
    for b in bl:
        if "row" in b:
            for key in ("sov","sov_gate","sov_frame","sov_doors"):
                b.pop(key,None)


def furniture():
    out = ROAD.furniture()
    out["gates"] += boxes()
    out["booth"] = [854.2,-99.,5.4,5.4,-.27]
    out["arches"] = ROAD.blocks[:1]
    return out


def surfaces(paved, stone, dirt, x0, z0):
    # Drives of the previous gates are lawns again.
    axis = ROAD._path(0.)
    for x,z,a,outer,length,gate in _old:
        c,s = math.cos(a),math.sin(a)
        cx,cz = x+gate*c-outer*s,z+gate*s+outer*c
        i,j,r = int(cx-x0),int(cz-z0),16
        cut = np.s_[max(j-r,0):j+r,max(i-r,0):i+r]
        zz,xx = np.mgrid[cut]
        u = (xx+x0+.5-x)*c+(zz+z0+.5-z)*s
        v = (zz+z0+.5-z)*c-(xx+x0+.5-x)*s
        near = axis.query(np.stack((xx+x0+.5,zz+z0+.5),-1))[0]
        out = (np.abs(u-gate)<max(2.3,0.))|((np.abs(u-gate*.5)<abs(gate)*.5+1.)&(v<outer))
        k = np.where(out&(near>4.2)&(v<outer+3.4),1.,0.)
        for m in (paved,stone):
            m[cut] *= 1-k
    ROAD.surfaces(paved,stone,dirt,x0,z0)
    dirt[:] = np.minimum(dirt,1.)


trees = ROAD.trees
verge = ROAD.verge
