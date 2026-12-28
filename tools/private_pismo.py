"""Private houses of Pismyanskaya, upper Svetlaya and Zelyony pereulok round the
plots of Molodogvardeisky that tools/lower_lanes.py builds.

Drawn by the common class of tools/private_homes.py; roofs, outbuildings,
crowns and dug beds were measured on the overhead picture. Panoramas of May
2025 stand on Asfaltnaya only (pan:ks_s1038, ks_res10970, atmos_jx1_1074) and
show plots of the other module, so walls, windows and fences are estimates.
"""
import numpy as np
from private_homes import _inside,Quarter,YARDS
from private_street import Street

LINES = dict(
    PS=Street([(2837,851),(2862,877),(2885,903.5),(2916.5,938.5),(2950,963.5),(2976,986),(3005,1005),(3025,1025),(3031,1040),(3025,1060)],7101),
    SU=Street([(2976,986),(2996,962),(3012,945),(3024,930),(3030,922),(3042,907),(3060,889),(3079,870),(3096,848),(3118,818),(3131,795)],7103),
    ZE=Street([(2974,762.5),(2980,771),(2994,788),(3018,806),(3042,834),(3066,856),(3079,870)],7105),
    NR=Street([(3007,751.7),(3029,752.5),(3056,769),(3090,780),(3118,787),(3131,795)],7107))
# Plots of Molodogvardeisky and of the corner at Asfaltnaya.
HOLES = [[(2838,853),(2864,880),(2878,868.5),(2904,853),(2930,870),(2942,886),(2968,907),(2988,928),(3008.7,945.5),(3030,923),(3024,904),(3043.5,881.5),(3003,843),(2982,820),(2963,802),(2938,786),(2925,775),(2880,800),(2836,846)],
    [(2990,776),(2994,771),(3027,759),(3040,776),(3042,787),(3020.5,798.5),(3010,799),(2999,790)]]
HOMES = [tuple(r) for r in YARDS["pismo"]["homes"]]
YARDS["pismo"]["sheds"] = [q for q in YARDS["pismo"]["sheds"] if not any(_inside(np.array([q[:2]]),h)[0] for h in HOLES)]
AREA = [(2863,887.5),(2886,902.5),(2918,938.5),(2977,984.5),(3005,1004.5),(3034,1035.5),(3051,1030.5),(3065.5,1045),(3064.5,1064),(3094,1062),(3099,1030),(3075,1004),(3062,1000),(3046,1016),(3032,1008),(3041,998),(3046,984),(3062,974),(3076,930),(3106,911),(3130,880),(3142,850),(3166,836),(3160,798),(3135,796.5),(3118,789),(3090,782.5),(3056,771.5),(3028,755),(3010,753.5),(2976,763),(2920,794),(2860,835),(2842,850)]
QUARTER = Quarter("pismo",7109,LINES,HOMES,{},{},asphalt=(),
    low=True,
    bounds=(2836,746,3172,1070),fade=(2840,750,3168,1066),wires=("PS","SU","ZE"),verges=True,area=AREA,holes=HOLES,plain=True,
    # Shed of the neighbouring module on the border.
    clear=[[(3035.5,784.5),(3044.5,784.5),(3044.5,793.5),(3035.5,793.5)]])
SITES = QUARTER.sites
# Earth lanes of the picture: two ruts with turf between.
QUARTER.tracks(dict(ZE=.45,SU=.5))
QUARTER.tracks(dict(PS=.4),faint=True)
# No old asphalt along the seam with the plots of the neighbouring modules.
QUARTER.earth = [([(2845,860.),(2862,877),(2885,903.5),(2916.5,938.5),(2950,963.5),(2976,986),(3005,1005),(3025,1025),(3031,1040),(3025,1060)],3.)]
QUARTER.guard = [np.array([(2900,805),(2914,820),(2950,852),(2982,880),(3010,904),(3030,922)])]
