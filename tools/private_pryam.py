"""Private houses of Pryamoy pereulok between Kooperativnaya and the ravine.

Drawn by the common class of tools/private_homes.py; roofs, outbuildings,
crowns and dug beds were measured on the overhead picture. No open panorama
stands in the lane: walls, windows, heights and fences are estimates. The
corner plots of the cross street belong to the neighbouring modules.
"""
from private_homes import Quarter,YARDS
from private_street import Street

LINES = dict(
    PR=Street([(2662,-240),(2694,-224),(2728,-202),(2752,-186),(2773,-170),(2792,-162),(2814,-146),(2829,-138),(2840,-148),(2852,-160),(2866,-170),(2877,-174),(2898,-172),(2908,-160),(2911,-150)],7301),
    KP=Street([(2797,-220),(2784,-196),(2773,-170),(2750,-134),(2724,-92)],7303))
HOMES = [tuple(r) for r in YARDS["pryam"]["homes"]]
AREA = [(2657,-262),(2722,-256),(2752,-215),(2764,-208),(2760,-196),(2770,-180),(2788,-182),(2792,-200),(2812,-200),(2830,-172),(2878,-192),(2905,-192),(2925,-175),(2946,-150),(2944,-128),(2915,-112),(2885,-112),(2868,-96),(2838,-98),(2822,-112),(2796,-108),(2798,-130),(2786,-142),(2790,-152),(2772,-160),(2757,-172),(2748,-162),(2726,-160),(2702,-172),(2690,-186),(2660,-200),(2655,-232)]
QUARTER = Quarter("pryam",7307,LINES,HOMES,{},{},asphalt=(),
    low=True,
    bounds=(2652,-266,2950,-92),fade=(2656,-262,2946,-96),wires=("PR",),verges=True,area=AREA,plain=True,
    # Borders where tools/lower_lanes.py already draws the fence.
    clear=[[(2733.,-168.),(2738.,-166.),(2736.,-162.),(2731.5,-164.5)],[(2799.,-147.),(2803.8,-147.),(2803.8,-143.),(2797.,-135.),(2793.,-137.5)]])
SITES = QUARTER.sites
QUARTER.tracks(dict(PR=.4))
