"""Mira from Volodarskogo to the station square, the houses behind it, the plant
"SHIFA" with its gatehouse, Volodarskogo between Kamala and Pugachyova and
Zheleznodorozhnaya from the square to Razina.

Panoramas of May 2025: atmos_pb4_m1, m6, m7, atmos_s1162, atmos_s1162_1,
av_sdy_MR2, MR3, MR7, MR8, av_s1132n0, av_s1132p1, atmos_pb5_p5. Places, sizes and
roof colours come from OSM and the overhead picture. Houses without a comment
have estimated walls, windows and fences. The apartment houses, the club and the
post stay with photo_sadrieva.py and photo_chaikovskogo.py.
"""
import math
import numpy as np
from private_homes import Quarter,YARDS,MAPLE,LILAC,HAZEL,ROWAN
from private_street import Street
BIRCH,SPRUCE,APPLE,WILLOW = 0,2,6,8


_ROOFS = [
    (89374964,"VW",174.9,3517.2,37.2,81,0.174,2,"50585a","z"),(304066367,"VW",139.8,3567,14.6,8.6,0.174,1,"2a4fc4","x"),
    (304068307,"YB",185.2,3670,13.4,17,0.1,1,"8fb4c4","z"),(31173749,"YB",189.6,3705.6,17,14,0.2,2,"9a3230","x"),
    (31173751,"YB",179.2,3748.6,14,15,0.2,2,"2f62c8","z"),(304067393,"GA",119,3822.4,15,18.6,0.19,2,"7a4636","z"),
    (-200096,"ZW",130.9,3882.4,15.4,8.2,0.21,1,"85aca5","x"),(-200097,"ZW",160.2,3888.8,17.4,8.2,0.21,1,"dae9d8","x"),
    (-200098,"ZW",188.3,3889.2,14,7.9,0.19,1,"3e4b3b","x"),(-200099,"ZW",250.4,3900.0,21.2,6.8,0.12,1,"466b5a","x"),
    (-200100,"DT",285.1,3903.8,11.6,10.9,-0.05,1,"7a664a","x"),(231141034,"ZW",140.0,3920.2,24.4,12.1,0.19,2,"1d1f1d","x"),
    (231141039,"ZW",164.0,3930.3,13.2,5.9,0.19,1,"3b5d51","x"),
]
_SHEDS = [
    (192.4,3642.8,22.0,4.6,0.12,"d8dcda"),(171.6,3720.4,12.0,7.6,0.10,"8fb0bc"),(156.9,3478.2,7.8,13.8,0.21,"618482"),(84.8,3623.7,5.7,2.7,0.00,"9daea9"),(55.3,3635.2,4.7,4.3,0.00,"5e7671"),
    (68.0,3637.9,10.2,3.7,0.20,"1f3c64"),(63.2,3643.8,6.2,16.4,-1.41,"3e5872"),(65.2,3652.7,2.7,3.7,-1.57,"a9b6aa"),(91.2,3665.5,4.3,3.7,-1.57,"b2c0bf"),
    (54.5,3678.8,8.3,5.0,-1.43,"678781"),(75.7,3678.7,6.5,4.1,-1.37,"94a696"),(62.7,3678.0,2.7,4.0,-1.57,"4d6962"),
    (76.9,3705.5,14.7,6.3,-1.46,"9e9981"),(219.7,3718.3,4.0,6.7,-1.57,"b5c1aa"),(228.4,3724.2,3.0,8.6,-1.33,"adb0a4"),(209.8,3748.7,3.3,5.7,-1.57,"93a898"),
    (43.7,3750.4,5.8,7.0,-1.11,"74918d"),(43.0,3763.7,2.7,5.9,-1.30,"93a492"),(59.7,3764.7,4.7,4.0,-1.57,"6d8882"),(40.8,3772.7,7.3,10.3,-1.57,"4d876a"),
    (190.7,3775.1,5.5,4.6,-1.25,"9fab9c"),(166.1,3779.3,9.1,8.9,-0.61,"759387"),(160.0,3793.8,6.0,5.7,0.00,"5a7c73"),(157.0,3806.5,4.0,3.0,0.00,"5e776e"),
    (45.8,3814.0,3.3,3.7,-1.57,"9ea498"),(173.2,3818.5,2.5,8.1,0.21,"9aad9c"),(132.0,3821.4,2.7,5.3,0.20,"93a28a"),(246.2,3859.4,2.6,7.4,0.27,"91a5a0"),
    (167.2,3865.5,9.7,8.3,0.00,"93a69a"),(139.8,3870.3,3.7,6.0,0.00,"5b7775"),(194.7,3871.6,13.6,3.9,0.18,"9dad98"),(156.8,3879.2,4.3,3.0,0.00,"9fa894"),
    (242.0,3883.4,5.8,5.0,0.17,"95aa99"),(188.6,3896.1,9.3,4.5,0.20,"a7b7a6"),
]
_SOIL = (
    'c-rk)y>5dr5VmCrFDR@GQF#T%43T&hrgmlQP?fw{d6V)8NL?5rC}13Z?5_z*pal6Q#9{k<{_gwE5MpfYmLLZ`ndBIo5n?v+0K{Apz{v{a@XpACC;NmRI2p~6ho%3UW(rH0J*t$&-dU!uAYO4b1zbes'
    'sKK?TuK_{aelX$mmm<aQ?)fmxz*jdY8V+(``ghksl_3v@aC2bz&IUOh>lB9`XYE4DpvSs1%wP~rs#cwbOv)1=6I$MzmIE9ZnRZB+FCW6ON51e9q)y#wOCpi@i7%dNv|Ddn7Dd??&Zyq_i-L)wh0ak)'
    '(^<=obpZMBVA*9ho>jd-Z9ij{sw6dN)_EN(LZupU(u--|3z{}~RYmVeShE7xgeGLlR)``);_0ObEmh7fJz4_I3c^0>rspaEp35*(+0UvqJ|wL0FT#QvP9NSfF4alw&9!FE!eM&Gw`En~g9#u2-m>Yc'
    'ccX<6j_@AEV4NJr>7{73R_79xFyn!Ghc{jRma-k0p}daJ^S(8O*`(n<AcEJo1peZn#q<KS@|l6c$)t;!3v0!PwGtX2t<HV{pr&Jm'
)
YARDS["mira"] = dict(homes=[],sheds=[[x,z,w,d,a,c,"shed"] for x,z,w,d,a,c in _SHEDS],crowns=[[234.6,3747.,2.],[197.,3840.5,1.4],[74.,3729.6,2.4],[84.5,3751.5,1.2]],soil=dict(x0=30,z0=3460,nx=207,nz=238,bits=_SOIL))
LINES = dict(
    MI=Street([(138.2, 3595.0), (108.4, 3737.6), (95.0, 3802.4), (90.0, 3827.0)],1280),
    VW=Street([(-30.0, 3562.0), (12.0, 3569.0), (125.1, 3591.0), (138.2, 3595.0), (161.7, 3599.2), (181.3, 3602.4), (195.0, 3604.8), (217.8, 3608.2), (230.4, 3609.9), (260.0, 3615.0), (283.6, 3620.0), (310.0, 3624.4), (333.0, 3627.0), (378.4, 3627.6), (392.5, 3626.6), (415.0, 3622.8), (440.0, 3618.6), (463.0, 3614.0)],1281),
    ZW=Street([(103.0, 3899.0), (165.0, 3910.0), (233.2, 3920.0), (313.7, 3928.0)],1282),
    GA=Street([(97.0, 3833.0), (127.0, 3833.0), (152.0, 3828.0), (180.0, 3833.0), (216.0, 3840.0), (242.0, 3837.0), (262.0, 3836.0)],1283),
    DT=Street([(211.5, 3630.0), (237.0, 3700.0), (255.5, 3768.0), (275.8, 3832.0), (293.0, 3880.0), (313.7, 3928.0)],1284),
    YB=Street([(157.0, 3751.5), (163.0, 3730.0), (165.0, 3700.0), (166.0, 3674.0)],1285)
)


def _h(wall, fabric, roof, top, eaves=2.9, rise=None, **more):
    out = dict(wall=wall,fabric=fabric,roof=roof,top=top,eaves=eaves,**more)
    if rise:out["rise"] = rise
    return out


_WHITE = "f2f2ee"
SEEN = {
    # Drawn in mira.gd: three floors before a long hall, gatehouse, house at the station.
    89374964: _h("cfb98c","plaster","flat","50585a",9.4,None,own=1,flues=[],front=(-.17,.98)),
    304066367: _h("cfb98c","plaster","hip","2a4fc4",3.2,1.7,own=1,flues=[],front=(-.17,.98)),
    231141034: _h("e8e6e0","plaster","flat","8a8c8a",5.4,None,own=1,flues=[],front=(.19,-.98)),
    # atmos_s1162: pale walls and blue gates under a blue hipped roof, seen past number 8.
    31173751: _h("ddcebc","plaster","hip","2f62c8",4.7,3.4,trim=_WHITE,verge="d8dcdc",flues=[]),
    # atmos_pb5_p5, behind the house at the station.
    231141039: _h("e0ded6","plaster","gableend","a4b4b8",2.8,2.4,trim=_WHITE,verge="c9cdce",flues=[]),
    # atmos_pb4_m7: white attic house under grey sheets.
    304068307: _h("e4e2da","plaster","gableend","a9b4b8",3.,4.2,trim=_WHITE,verge="d5d9da",flues=[]),
    # av_sdy_MR2, right edge: long low building under a brown roof.
    304067393: _h("a2978a","brickw","gable","6a4a3c",2.7,1.7,trim="8a8478",verge="5a4438",flues=[]),
}
FENCE = {89374964:None,304066367:None,231141034:None,304067393:None,231141039:None,31173751:("2f55b8","27427c","sheet",1.7)}
# av_s1132n0: thin black fence before the lawn of the plant, white and blue one beside the gatehouse.
LINES["VW"].lines = [([(147.,3577.4),(157.,3579.4),(167.,3581.4)],"bars",1.5,"2b2e33","2b2e33",2.5),([(172.4,3582.6),(183.,3585.4),(194.2,3588.2)],"bars",1.5,"2b2e33","2b2e33",2.5),
    ([(194.2,3588.2),(196.,3572.),(197.6,3557.)],"bars",1.5,"2b2e33","2b2e33",2.5),([(111.,3562.6),(123.4,3565.)],"sheet",2.,"e4e8ea","3a78b4",2.5)]
# atmos_pb4_m7: long brown shed behind the lawn of the corner, atmos_s1162: brown garages by the lane.
AREA = [(30, 3578), (112, 3592), (112, 3570), (108, 3560), (128, 3556), (146, 3548), (150, 3466), (203, 3474), (197, 3556), (196, 3594), (222, 3599), (284, 3611), (333, 3618), (378, 3619), (415, 3614), (440, 3610), (440, 3627), (415, 3632), (392, 3636), (333, 3636.5), (284, 3629), (236, 3620), (228, 3622), (249, 3714), (270, 3790), (288, 3838), (316, 3886), (316, 3931), (230, 3927), (166, 3925), (162, 3936), (118, 3932), (112, 3903), (98, 3890), (86, 3862), (92, 3838), (30, 3836)]
_ROOFS = [r if r[0] in SEEN else (*r[:7],1,*r[8:]) for r in _ROOFS]
QUARTER = Quarter("mira",1280,LINES,_ROOFS,SEEN,FENCE,asphalt=("MI","VW","ZW"),bounds=(28,3460,466,3940),fade=(24,3456,470,3944),verges="grass",area=AREA,
    wires=("YB",),short={("ZW",-1):34.,("YB",1):24.,("YB",-1):24.},
    plants=[# av_sdy_MR7: willow and bushes under the windows.
        (102.4,3711.,WILLOW,.55),(101.8,3707.6,LILAC,1.1),(101.4,3705.8,LILAC,.9),(101.9,3703.6,HAZEL,1.2),(102.2,3700.4,MAPLE,.42),(103.2,3698.4,ROWAN,.8),(102.6,3696.,LILAC,1.),
        # av_sdy_MR3: young birch, dark bush at the lane. atmos_s1162_1, av_sdy_MR2.
        (112.8,3647.4,BIRCH,.27),(110.4,3652.4,LILAC,.9),(108.,3655.4,ROWAN,.6),(93.8,3764.9,BIRCH,.25),(108.6,3769.4,HAZEL,1.35),(110.2,3771.,HAZEL,1.1),(105.6,3785.,HAZEL,.6),
        # atmos_pb4_m6: low bushes along the west side.
        (118.,3622.,HAZEL,.7),(116.4,3614.,LILAC,.7),(113.4,3608.,HAZEL,.8),(111.,3618.,LILAC,.6),(121.6,3640.,HAZEL,.45),
        # av_s1132n0, p1: four young spruces inside the black fence.
        (149.2,3575.9,SPRUCE,.17),(152.8,3576.6,SPRUCE,.2),(156.,3577.4,SPRUCE,.19),(163.,3578.9,SPRUCE,.22)])
# The panoramas show open lawns here.
QUARTER.sight = [[(30,3578),(112,3592),(112,3560),(146,3548),(198,3556),(196,3594),(284,3611),(333,3618),(415,3614),(463,3606),(463,3622),(415,3632),(392,3636),(333,3636.5),(236,3622),(206,3640),(180,3625),(150,3668),(140,3672),(122,3742),(108,3812),(80,3808),(100,3690),(120,3600),(30,3590)],[(126,3903),(172,3912),(172,3918),(126,3913)]]
_bare = QUARTER.bare
# The kerb before the house at the station is on atmos_pb5_p5.
QUARTER.bare = lambda q:_bare(q) and not (q.imag>3885 and q.real<162)


def unlined(q):
    """No marking on the panoramas of Mira and of Volodarskogo east of it."""
    if not (85<q.real<866 and 3585<q.imag<3850):return False
    return True


def lamps(rows):
    """The steel columns of Mira stand on the east side and are drawn in mira.gd;
    none at the gate of the concrete works, before the plant and at the corner of Fadeeva."""
    away = ((162.8,3602.2),(196.2,3600.4),(226.7,3590.9),(-483.43,2810.8))
    # atmos_jx1_1033: the pole at the mouth of Zavodskaya stands on the grass by the pines.
    rows = [[1680.6,3723.4,*r[2:]] if math.dist(r[:2],(1686.53,3738.66))<1.5 else r for r in rows]
    return [r for r in rows if not (80<r[0]<134 and 3603<r[1]<3850 and abs(r[2]-2.94)<.05) and all(math.dist(r[:2],q)>1.5 for q in away)]


# Trees of the general planting that hide what the panoramas show, and gardens that take them.
OPEN = [[(184,3556),(206,3560),(206,3592),(184,3592)],[(694,3566),(716,3545),(760,3545),(768,3612),(735,3634),(702,3612)],[(-488,2818),(-479,2818),(-479,2839),(-494,2841)],[(-1203.4,1541.4),(-1200.4,1541.4),(-1200.4,1544.4),(-1203.4,1544.4)]]
SPARE = [(45.,3700.),(50.,3735.),(60.,3790.),(215.,3790.),(205.,3765.),(225.,3866.),(175.,3851.),(262.,3872.),(150.,3856.),(40.,3790.),(212.,3815.),(48.,3612.),(55.,3720.),(42.,3725.),(60.,3752.),(52.,3770.),(62.,3775.)]


def clear_view(tr, height):
    """Those trees become garden bushes behind Mira, their number and order stay."""
    from private_homes import _inside
    m = np.zeros(len(tr),bool)
    for q in OPEN:m |= _inside(tr[:,[0,2]].astype(float),q)
    k = np.flatnonzero(m)
    print("Mira: trees off the views",len(k),flush=True)
    for i,(x,z) in zip(k,SPARE):
        tr[i,:5] = x,height(x,z)-.12,z,HAZEL,.8
    if len(k)>len(SPARE):raise ValueError(("no garden left",len(k)))
    return tr


ASPHALT,DIRT,TILES,LAWN = ("paved",.92),("dirt",.86),("stone",.9),("grass",1.)
# Laid after the lanes, from the overhead picture.
GROUND = [
    # Plan's pavement on both sides of Mira, grass on every panorama.
    ([(131.,3601.),(134.4,3601.6),(105.,3740.),(91.4,3802.),(88.6,3801.4),(100.,3740.)],LAWN),([(133.,3602.),(124.,3600.),(94.,3738.),(82.,3796.),(89.,3800.),(103.6,3740.)],LAWN),
    # Before the plant: forecourt, two lawns, the path to the road, the earthen place of the cars.
    ([(148.,3556.),(185.,3562.5),(193.,3556.),(197.,3557.),(194.,3588.),(147.,3577.)],ASPHALT),([(149.,3556.6),(170.,3560.4),(169.4,3567.4),(148.6,3563.6)],LAWN),([(177.,3561.8),(191.,3564.6),(190.,3571.6),(175.8,3568.8)],LAWN),
    ([(168.2,3581.),(172.,3582.),(171.4,3595.),(173.6,3597.8),(164.,3596.),(167.,3594.)],ASPHALT),
    ([(110.,3567.),(131.,3568.),(132.,3572.),(146.4,3575.),(145.6,3583.),(144.2,3592.6),(120.,3588.4),(121.,3577.)],ASPHALT),
    # atmos_s1191: footway before the box, round its right side into Razina.
    ([(196.,3593.6),(205.,3595.6),(213.,3596.4),(217.6,3594.6),(219.6,3589.6),(221.4,3590.2),(219.4,3596.),(213.6,3598.2),(204.6,3597.4),(195.6,3595.4)],ASPHALT),
    # atmos_pb4_m7: parking before the club.
    ([(144.,3600.),(178.8,3606.),(177.,3617.6),(142.,3614.6)],ASPHALT),([(179.4,3607.2),(200.,3610.6),(203.,3614.),(195.,3620.4),(177.6,3617.4)],LAWN),
    # atmos_pb4_m6, m1: footway along the fence of the club. av_sdy_MR7, atmos_s1162_1: the western one.
    ([(143.,3613.),(145.,3613.6),(141.6,3628.),(133.4,3664.),(131.6,3663.6),(139.8,3627.6)],ASPHALT),
    ([(110.4,3660.),(111.9,3660.4),(94.8,3740.4),(93.3,3740.)],ASPHALT),([(89.8,3747.6),(91.3,3748.),(80.2,3791.6),(78.7,3791.2)],ASPHALT),
    # av_sdy_MR8: trodden way to the middle entrance. atmos_s1162: lane to the house behind.
    ([(119.6,3706.),(131.2,3708.4),(130.8,3711.),(119.,3708.8)],DIRT),([(108.4,3738.6),(130.,3743.8),(158.,3750.),(157.2,3753.6),(129.,3747.4),(107.8,3742.6)],ASPHALT),
    # atmos_pb5_p5: tiles round the white house.
    ([(126.,3910.4),(153.,3915.6),(153.4,3918.),(127.6,3913.2),(125.6,3931.),(123.,3930.)],TILES)]
# atmos_pb4_m7: three cars before the club.
CARS = [(174.4,3611.2,.17,-.98),(170.6,3610.8,.17,-.98),(167.,3610.4,.17,-.98)]
SITES = QUARTER.sites
