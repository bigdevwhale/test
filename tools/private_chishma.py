"""Private houses of Chishma, Girfanova, Rakhimova and Bikchurina and the
piece of Uralskaya between Chishma and Lazo.

Only Chishma was photographed from the ground, on 25 May 2025: pan:atmos_s1198,
atmos_s1198_1, ks_res11371, ks_s1137, ks_s1137h314567820. SEEN and FENCE hold
what those pictures show. Girfanova, Rakhimova and Bikchurina have no picture
from the street, only a far view across the ravine (pan:av_s1175p0). Their
outlines, ridges, roof colours, outbuildings, crowns and beds were read off
the overhead picture (chishma_yards.json), walls, windows and fences are
estimates of tools/private_homes.py.
"""
import json
import math
from pathlib import Path
import numpy as np
import private_homes
from private_homes import Quarter,MAPLE,LINDEN,LILAC,HAZEL,ROWAN
from private_street import Street

private_homes.YARDS["chishma"] = json.loads((Path(__file__).parent/"chishma_yards.json").read_text())
private_homes.CONCRETE = private_homes.CONCRETE|{"CHI"}
KEYS = dict(C="CHI",G="GIR",R="RAH",BI="BIK",U="URA",LZ="LAZ")
LINES = dict(
    CHI=Street([(413.6,2823.),(409.24,2851.27),(404.1,2890.25),(400.87,2915.98),(397.24,2941.16),(391.76,2970.11),(378.73,3050.81),(371.45,3093.08),(361.44,3147.4),(334.43,3297.68)],3198),
    GIR=Street([(508.11,2858.76),(440.52,3173.86)],3137),
    RAH=Street([(595.61,2871.4),(517.1,3266.46),(491.51,3331.15)],3175),
    BIK=Street([(840.94,2946.73),(692.94,2937.55),(657.7,3101.02),(626.67,3238.9),(614.,3276.72),(601.33,3287.68),(587.94,3294.09)],3125),
    URA=Street([(440.52,3173.86),(410.07,3309.06)],3118),
    LAZ=Street([(334.43,3297.68),(363.04,3298.49),(410.07,3309.06),(491.51,3331.15)],3181),
    # Pale track from Chishma to the end of Bikchurina, the map has no name for it.
    TRK=Street([(370.5,3110.5),(392.5,3125.5),(405.,3136.7),(430,3163),(442.5,3178),(470,3208),(490,3230.5),(510,3250.5),(530,3264),(555,3280.5),(576,3291.8),(587.94,3294.09)],3199))


def _h(wall, fabric, roof, top, eaves=2.95, rise=None, **more):
    out = dict(wall=wall,fabric=fabric,roof=roof,top=top,eaves=eaves,**more)
    if rise:out["rise"] = rise
    return out


SEEN = {
    # Nos. 17/1 and 17/2 under one long roof: brown and grey brick, red and yellow boards.
    304048146: _h("a68f86","brickw","clipped","5e342d",3.,3.7,n=3,trim="8a4a3c",verge="6a3a34",flues=[],porch=0),
    304048147: _h("dccd92","siding_wall","clipped","9e2a31",3.,3.7,n=2,trim="6a3a30",verge="a03036",flues=[],porch=0),
    # No. 13, a long low building of white sheets under a big green hip.
    313783839: _h("d9dcdc","steel_wall","hip","1b6f47",3.3,5.2,ridge=2.6,win=[],verge="195c3e",bays=[[-6.2,1.2,2.2,"b9bfc0"],[-1.6,3.2,2.7,"cfd3d3"],[4.6,1.6,2.4,"3a3634"]],flues=[],porch=0),
    # No. 11, a dark slate gable over pale brick, and the turquoise mansard next to it.
    313783840: _h("9d8f83","brickw","gableend","8d8f8b",3.,4.6,verge="2f3134",win=[[-2.6,1.,1.4,1.5],[2.2,1.,1.4,1.5],[0,3.7,1.1,1.3]],trim="ececea"),
    313783842: _h("cfdde6","siding_wall","gambrel","48c6bd",3.,4.6,verge="e6ecee",trim="4fa9c4",flues=[[2.,-2.,.8,1.1,"5a4a44"]],porch=0),
    # Long grey slope behind the dark fence before Lazo.
    -300894: _h("c0b6a8","brickw","gable","b4b8b8",3.,4.4,verge="d5d7d5",n=4,trim="ecebe6",flues=[[-3.4,1.4,.6,1.5,"8d8f8f"]],porch=0),
    # Dark green roof farther along, seen over the same fence.
    314567824: _h("c9bfa9","brickw","gable","2f6f58",3.1,3.6),
}


def _f(c, h=1.75, kind="sheet"):
    return (*c,kind,h)


BLUE = ("2a46b4","26324f")
FENCE = {
    304048146:_f(BLUE,1.75),304048147:_f(("6a2420","3a1f1c"),1.7),
    313783839:None,313783838:_f(("a9b0b2","6f777a"),1.5),
    313783840:_f(("1f7488","235a68"),1.5,"picket"),313783842:None,
    -300894:_f(("3c4347","2b3033"),1.75),
}
# Metres to the viewer's right of the house, width, depth, height, wall, fabric, doors, roof, shape, bays.
GARAGES = {
    # Yellow boards under a brown gable at the drive of no. 17.
    304048146:(-9.6,5.6,6.4,2.7,"dccd92","siding_wall","4a342c","6a4438","pediment",1,dict(off=10.2)),
    # Brick with a green edge and its neighbour between turquoise and white courses.
    313783840:[(-15.2,5.,6.2,2.75,"a89080","brickw","cfc9bd","2f8f5e","flat",1,dict(off=13.2)),(-20.3,4.9,6.2,2.8,"dfe8ea","plaster","e2e2dc","2f9fa8","flat",1,dict(trim="2a93a2",off=13.2))],
    # Yellow stone garage right of no. 13.
    313783839:(13.6,4.8,5.6,2.7,"bda67c","brickw","4a4644","8a8376","flat",1),
}
def fill(polys, layers, x0, z0, pixel):
    """Polygons of "paved", "stone", "dirt" or "grass" over the finished surface layers."""
    from PIL import Image,ImageDraw
    layer = dict(zip(("paved","stone","dirt"),layers))
    for poly,(name,value) in polys:
        xs,zs = [p[0] for p in poly],[p[1] for p in poly]
        i0,i1 = int((min(xs)-x0)//pixel)-1,int((max(xs)-x0)//pixel)+2
        j0,j1 = int((min(zs)-z0)//pixel)-1,int((max(zs)-z0)//pixel)+2
        im = Image.new("L",((i1-i0)*4,(j1-j0)*4))
        ImageDraw.Draw(im).polygon([(((x-x0)/pixel-i0)*4,((z-z0)/pixel-j0)*4) for x,z in poly],fill=255)
        k = np.asarray(im.resize((i1-i0,j1-j0),Image.BOX),float)/255.
        cut = np.s_[j0:j1,i0:i1]
        if name=="dirt":k = k*(1-np.clip(layer["paved"][cut]/160.,0,1))
        for key,m in layer.items():
            if key!=name:m[cut] = (m[cut]*(1-k)).astype(m.dtype)
        if name!="grass":layer[name][cut] = np.maximum(layer[name][cut],(k*value*255).astype(layer[name].dtype))


class Chishma(Quarter):
    def _fronts(self):
        """The blue fence of no. 17 runs on along the garden to the corner."""
        super()._fronts()
        street = self.lines["CHI"]
        k = next(k for k,f in enumerate(street.fences) if f[6]==BLUE[0] and f[2]<0)
        self.corner = street.at(float(street.fences[k][0]),-10.6)
        street.fences[k] = (317.,*street.fences[k][1:])

    def _yards(self):
        super()._yards()
        street = self.lines["CHI"]
        street.lines = [r for r in street.lines if min(math.dist(r[0][0],self.corner),math.dist(r[0][-1],self.corner))>1.6]
        street.lines.append(([street.at(317.,-10.5),(387.6,3139.8),(401.,3142.6),(399.2,3150.),(397.4,3158.)],"sheet",1.5,"dfe3e2","9aa0a2",2.6))

    def lanes(self, layers, x0, z0, pixel):
        super().lanes(layers,x0,z0,pixel)
        at = self.lines["CHI"].at
        # Trodden yard of no. 13 up to its doors, asphalt before the gate and garage of no. 17.
        fill([([(385.6,3010.),(400.,3013.),(395.6,3041.),(381.2,3040.)],("dirt",.95)),
              ([at(325.6,-3.),at(325.6,-10.4),at(344.4,-10.4),at(344.4,-3.)],("paved",.8))],layers,x0,z0,pixel)
        # No pavement on either side of Lazo.
        i0,j0 = int((326-x0)//pixel),int((3280-z0)//pixel)
        zz,xx = np.mgrid[j0:j0+34,i0:i0+90]
        q = self.foot["LAZ"]
        from scipy.spatial import cKDTree
        far = cKDTree(q[:,:2]).query(np.stack((xx*pixel+x0+pixel*.5,zz*pixel+z0+pixel*.5),-1))[0]
        k = np.clip((far-3.)/1.,0,1)*np.clip((12.-far)/2.,0,1)
        cut = np.s_[j0:j0+34,i0:i0+90]
        layers[1][cut] = (layers[1][cut]*(1-k)).astype(layers[1].dtype)

    def bare(self, q):
        return super().bare(q) or self.unlined(q)

    def unlined(self, q):
        """Lazo is a village road on av_s1181x0: neither kerb nor painted line."""
        p = self.foot["LAZ"]
        return 326<q.real<500 and 3285<q.imag<3342 and float(np.hypot(p[:,0]-q.real,p[:,1]-q.imag).min())<7.

    def unplanted(self, x, z):
        """The panoramas of Chishma show no planted roadside row."""
        p = self.foot["CHI"]
        return bool(self.keep(x,z)) and float(((p[:,0]-x)**2+(p[:,1]-z)**2).min())<16.**2

    def poles(self):
        """The street is wide, its poles stand half a metre farther out."""
        out = super().poles()
        for p in out["poles"]:
            x,z,s = self._foot("CHI",*p[:2])
            r = ((p[0]-x)**2+(p[1]-z)**2)**.5
            if r<5.6:p[0],p[1] = round(float(x+(p[0]-x)*5.6/r),2),round(float(z+(p[1]-z)*5.6/r),2)
        return out


_ROOFS = [(r[0],KEYS[r[1]],*r[2:]) for r in private_homes.YARDS["chishma"]["homes"]]
QUARTER = Chishma("chishma",3198,LINES,_ROOFS,SEEN,FENCE,asphalt=("CHI","LAZ"),bounds=(334,2838,862,3336),
    garages=GARAGES,area=[(334,2838),(862,2838),(862,3100),(720,3336),(491,3329),(410,3306.6),(363,3296),(334,3295.2)],
    doors={313783840:(-9.6,4.6,2.,"24473a","15191a","wrought"),304048146:(-15.2,3.4,1.75,"2a46b4","26324f","flat")},
    stand={(697.,2939.2):(699.,2942.7)},
    wires=(("CHI",1),("GIR",-1),("RAH",-1),("BIK",-1),("URA",-1)),
    # Lawns lie before these fences, 10 to 11 m from the axis.
    face={304048146:("CHI",10.5),304048147:("CHI",10.5),313783840:("CHI",11.),-300894:("CHI",10.5)},
    bald=[[(376,3010),(399,3012),(393,3047),(372,3046)],[(358,3158),(385,3161),(380,3194),(354,3190)]],
    # Bushes before the turquoise fence of no. 11 and low planting along the blue one of no. 17.
    plants=[(408.,2993.8,MAPLE,.62),*[(*LINES["CHI"].at(s,-d),k,v) for s,d,k,v in ((174.2,9.6,LILAC,.62),(176.2,9.2,HAZEL,.8),(177.9,9.5,LILAC,1.),(179.4,9.,HAZEL,1.15),(181.,9.4,LILAC,1.3),(182.6,8.9,HAZEL,1.3),(184.3,9.3,HAZEL,1.42),(186.,9.,LILAC,1.3),(187.8,9.4,HAZEL,1.2),
        (318.6,9.,HAZEL,.45),(320.,9.4,LILAC,.3),(321.3,9.2,LILAC,.34),(322.6,9.5,HAZEL,.3),(323.9,9.2,LILAC,.36))],(355.2,3268.4,ROWAN,1.),(354.,3273.6,ROWAN,.9)],
    clear=[[(414,2838),(500,2838),(503,2851),(480,2856),(452,2873),(412,2861)],
        [(372,3078),(392,3084),(418,3126),(452,3130),(452,3164),(446,3176),(410,3134),(371,3110)],
        [(448,3176),(470,3180),(512,3224),(516,3262),(500,3240),(478,3214)]])
for _i,_more in {304048146:dict(clip=[-1,1.5,2.3]),304048147:dict(clip=[1,1.5,2.3]),
    313783839:dict(monitor=[6.4,5.2,1.35,"14523a"],plates=[[6.6,3.1,2.3,.85,"e6e2de"],[9.2,3.1,2.6,.85,"b8323a"]])}.items():
    QUARTER.sites[_i][0].update(_more)
SITES = QUARTER.sites
