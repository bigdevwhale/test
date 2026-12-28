"""Young private houses east of Kamala, between the red warehouse and the slab yard.

No ground picture shows these lanes. Lanes, outlines, ridges, roof colours and the
long dark fence behind the plots were read off the overhead picture; walls, windows
and front fences are estimates of tools/private_homes.py.
"""
import base64
import math
import zlib
import numpy as np
import private_homes
from private_homes import Quarter,HAZEL,ROWAN
from private_street import Street

# id, lane, x, z, width, depth, turn, storeys, roof, ridge ("" for a hip)
_HOMES = [
    (-300874,"KN",109.6,3094.6,13.4,10.8,.2443,1,"c5323a",""),(771847995,"KN",156.1,3103.8,13.,12.,.2152,1,"8fa9b2",""),(771847994,"KN",186.1,3107.5,12.1,10.9,.1925,1,"4a3a36",""),
    (-300875,"KN",97.5,3130.4,16.6,12.4,1.7628,1,"41342f","x"),(771847996,"KN",125.5,3136.2,13.6,12.9,.2251,2,"3f4650",""),(771847997,"KN",145.9,3141.,11.2,10.9,.2645,1,"33302f",""),
    (1514325120,"KN",173.4,3149.9,11.4,11.3,.1614,1,"8f9290","x"),(-300876,"KN",98.6,3168.4,17.4,13.6,.192,1,"4d3a37",""),(1480969313,"KN",172.5,3183.6,11.6,10.,1.7354,1,"c9c6be","x"),
    (771847998,"KS",137.3,3194.5,13.3,11.4,.2131,1,"3a3d42","x"),(771848002,"KL",117.1,3314.5,11.2,8.7,.2173,1,"5a4038","x"),(771848003,"KL",113.9,3332.5,13.2,10.9,1.7601,1,"4b3a37",""),
    (771848004,"KL",108.9,3357.3,20.2,9.9,.1795,2,"5b4640","x"),(771848005,"KL",95.3,3415.2,15.1,10.9,1.755,1,"3f3532",""),(771848000,"KE",203.5,3231.7,13.4,7.9,1.7499,1,"8b9496","x")]
_bits = np.zeros((190,130),np.uint8)
for x,z,w,d in ((118.,3239.,26.,7.),(112.,3180.,8.,9.),(103.,3340.,9.,10.)):
    _bits[int((z-d*.5-3070)/2):int((z+d*.5-3070)/2),int((x-w*.5-60)/2):int((x+w*.5-60)/2)] = 1
private_homes.YARDS["kamala"] = dict(homes=[],sheds=[[154.,3177.,16.,6.,1.77,"4a3b39","shed"],[185.,3153.,12.,6.6,1.75,"3a3432","shed"],[173.4,3239.7,5.5,4.2,.17,"6d6a63","shed"]],
    crowns=[[92.,3208.,1.6],[128.,3256.,1.8],[141.,3262.,1.5],[76.,3420.,2.]],soil=dict(x0=60,z0=3070,nx=130,nz=190,bits=base64.b85encode(zlib.compress(np.packbits(_bits).tobytes())).decode()))
LINES = dict(
    KN=Street([(66.5,3150.4),(87.,3154.),(109.,3157.),(153.,3162.5),(188.,3168.5)],1149),
    KE=Street([(188.,3168.5),(185.,3210.),(179.,3220.6),(153.,3221.)],1150),
    KS=Street([(96.,3207.),(120.,3213.),(147.6,3219.4)],1151),
    KL=Street([(149.6,3221.),(147.5,3251.6),(141.,3278.),(135.,3300.),(130.,3326.),(124.4,3357.),(120.,3388.),(114.5,3417.),(112.4,3422.)],1152),
    KR=Street([(150.,3254.6),(179.,3261.),(209.,3270.),(240.,3271.5),(285.,3287.),(328.,3296.)],1153))
QUARTER = Quarter("kamala",1149,LINES,_HOMES,fence={771848000:None},bounds=(66,3076,328,3432),area=[(66,3076),(212,3076),(212,3262),(328,3284),(328,3300),(200,3276),(140,3300),(116,3432),(66,3432)],
    wires=(("KN",1),("KL",1)),plants=[(133.,3148.,HAZEL,.7),(160.,3170.,ROWAN,.7),(119.,3345.,HAZEL,.8)])
# The long dark fence behind the plots, towards the old cars and the yard of the grey house.
QUARTER.extra += [([(107.,3215.4),(102.,3251.6),(91.6,3300.),(82.6,3348.),(69.4,3400.)],"sheet",2.,"2f4a40","24332d"),
    ([(143.6,3222.),(142.4,3243.)],"sheet",1.8,"5a3f38","3a2a26"),([(107.,3215.4),(124.,3219.2)],"sheet",1.8,"5a3f38","3a2a26"),([(136.8,3262.),(131.4,3286.)],"sheet",1.8,"4a3a36","2f2624")]
SITES = QUARTER.sites
