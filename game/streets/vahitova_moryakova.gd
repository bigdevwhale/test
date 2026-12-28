extends "res://game/streets/vahitova_backyards.gd"
## School No. 5. The entrance, pediment, curved fence and row of pollarded
## trees face Moryakova Street. The rear wing turns around a second court.

const M5_ROOF := Color("a34240")
const M5_WALL := Color("bfa78f")
const M5_TRIM := Color("eee3cb")
const M5_BASE := Color("846555")
const M5_IRON := Color("3b3836")

func _m5_panel() -> void:
	var f := Transform3D.IDENTITY
	part(f,Vector3(-1.207,-.256,0),.067,2.139,.067,M5_IRON,"steel")
	for h in [.161,1.816]:
		part(f,Vector3(0,h,0),2.419,.046,.048,M5_IRON,"enamel")
	for i in 12:
		var x := -.992+.184*i
		part(f,Vector3(x,.159,0),.027,1.693,.028,M5_IRON,"enamel")
	for i in 3:
		var arc := PackedVector3Array()
		for j in 11:
			var u := (j-5.)/5.
			arc.append(Vector3(1.193*u,.591+.36*i+.486*u*u,.033))
		for j in 10:rod(arc[j],arc[j+1],.019,Color("dcd4ba"),"enamel",5,-1,false)

func _prototype(key: String) -> void:
	if key=="gu_m5":_m5_panel()
	else:super._prototype(key)

func _m5_front(g: Transform3D,span: float) -> void:
	var centre := 2.45
	var bays := [[centre,4.118,"entry"],[centre-3.146,2.195,"room"],[centre+3.146,2.195,"room"]]
	_gu_wall(g,span,.841,3.588,2,M5_WALL,"brickw",bays,3.487,1.615,1.933,0)
	watertable(g,span,.841,M5_BASE)
	for h in [3.986,4.236,7.764]:
		part(g,Vector3(0,h,.067),span+.205,.136 if h<4.2 else .198,.223,M5_TRIM)
	for s: float in [-1.,1.]:
		for x in [centre+s*4.953,s*(span*.5-.766)]:
			var q := pos(g,x,0,.068)
			part(q,U*.781,.859,7.137,.263,M5_TRIM)
			part(q,U*.719,1.028,.413,.382,M5_BASE,"stone")
			part(q,U*7.386,1.096,.385,.464,M5_TRIM)
		_near_pipe(g,centre+s*5.79,8.107,M5_BASE)
		_near_pipe(g,s*(span*.5-1.37),8.107,M5_BASE)
	var portal := pos(g,centre,0,.0)
	_near_gable(pos(portal,0,0,-2.059),11.29,5.067,8.137,2.116,M5_ROOF,
			M5_TRIM,"plaster",.083,IVORY)
	part(portal,Vector3(0,7.835,.242),11.567,.348,.61,M5_TRIM)
	part(portal,Vector3(0,8.118,.26),11.738,.174,.716,IVORY)
	_near_gable(pos(portal,0,0,-2.079),9.628,5.275,8.368,1.561,M5_ROOF,
			Color("b79178"),"plaster",.054,M5_TRIM)
	flight(portal,5.847,2.239,5,.155,Color("a58e78"))
	doors(pos(portal,0,.774,.168),2.569,2.449,2,IVORY,.268,1.992)
	for s: float in [-1.,1.]:
		_gu_wall_plate(portal,s*1.737,2.127,Color("2d567a"))
		part(portal,Vector3(s*2.174,.727,1.362),.265,2.89,.271,IVORY)
		part(portal,Vector3(s*2.174,.685,1.362),.388,.448,.386,M5_BASE,"stone")
		obstacle(portal*Vector3(s*2.174,.0,1.362),.184,7)
		part(portal,Vector3(s*2.174,3.366,1.362),.528,.27,.546,M5_TRIM)
	part(portal,Vector3(0,3.536,1.021),5.39,.215,2.172,IVORY)
	_near_gable(pos(portal,0,0,1.03),5.331,2.112,3.766,1.29,M5_ROOF,M5_TRIM,"plaster",.09,IVORY)
	inscription(pos(portal,0,4.161,2.143),"ШКОЛА № 5",2.57,.289,Color("665749"))
	entry_light(portal,0,3.449,1.186)
	porch_marker(portal,"МОРЯКОВА","10",6.724,3.757,.086)

func _m5_ground(f: Transform3D) -> void:
	var gate := pos(f,-34.293,0,2.47,-PI*.5)
	_gu_gate(gate,Vector2.ZERO,4.98,M5_IRON)
	_gu_fence(gate,Vector2(-30.6,0),Vector2(-2.51,0),"gu_m5",5)
	_gu_fence(gate,Vector2(2.51,0),Vector2(27.27,0),"gu_m5",5)
	_gu_fence(gate,Vector2(-31.1,4.77),Vector2(-2.57,4.77),"gu_lawn")
	_gu_fence(gate,Vector2(2.57,4.77),Vector2(26.77,4.77),"gu_lawn")
	_gu_fence(f,Vector2(-34.293,-28.128),Vector2(-13.764,-28.191),"gu_wire",5)
	_gu_fence(f,Vector2(-34.293,29.74),Vector2(-11.82,29.73),"gu_wire",5)
	_gu_walk_edge(gate,Vector2(-30.5,6.818),Vector2(-2.567,6.818),Color("b8ad96"))
	_gu_walk_edge(gate,Vector2(2.52,6.818),Vector2(26.77,6.818),Color("b8ad96"))
	# White rectangular roadside sign visible between two of the pruned trees.
	var stop := ground_frame(gate,8.68,6.188)
	rod(stop.origin-U*.254,stop.origin+U*2.731,.043,PEWTER,"steel",7)
	obstacle(stop.origin,.049,7)
	var plate := pos(stop,0,2.637,.062,-.345)
	part(plate,-U*.221,1.082,.442,.07,GRAPHITE,"enamel")
	part(plate,Vector3(0,-.196,.038),1.031,.393,.021,IVORY,"enamel")
	letters("СТОП",pos(plate,0,0,.071),.835,.281,SMOKE,.014)
	for x in [-23.16,-21.54,-19.92,-18.3,-16.68]:
		plant(f,x,26.36,1.624,1.075)
	for s in [-1.,1.]:
		var bed := ground_frame(f,-31.49,2.47+s*5.141)
		part(bed,-U*.177,2.618,.371,2.428,Color("a57f65"),"stone")
		part(bed,U*.186,2.298,.062,2.148,GU_STONE,"stone")
		for i in 4:
			plant(f,-32.128+1.162*(i%2),1.889+s*5.141+1.172*floorf(i*.5),.734,.684)

func _m5_school(b: Dictionary) -> void:
	var p := outline(b)
	var f := block_frame(b)
	t.block(p)
	for side in elevations(p,b.y):
		var g: Transform3D=side[0]
		var w: float=side[1]
		var delta := f.affine_inverse()*g.origin
		if delta.x< -24.44 and w>38.:
			_m5_front(g,w)
			continue
		var shared := delta.z< -19.63 and delta.x>1.17
		if shared:continue
		var doors_ := []
		var back := absf(delta.x+7.299)<.05 and w>18.
		if back:doors_.append([1.51,3.632,"entry"])
		watertable(g,w,.841,M5_BASE)
		_gu_wall(g,w,.841,3.588,2,M5_WALL,"brickw",doors_,3.348,1.66,1.936,0)
		part(g,Vector3(0,4.219,.071),w+.104,.168,.218,M5_TRIM)
		part(g,Vector3(0,7.865,.072),w+.192,.24,.254,M5_TRIM)
		if w>11.84:_near_pipe(g,-w*.5+.384,8.123,M5_TRIM)
		if back:entry(pos(g,1.51,0,0),2.961,M5_ROOF,5,1.548,MILK)
	_gu_wings(f,[[-16.024,0.,17.542,39.582,3.41],[-3.861,-14.141,16.366,11.38,2.29],
		[3.786,15.224,42.128,9.21,1.903],[13.491,12.024,22.672,15.531,3.19]],8.139,M5_ROOF)
	for p0: Vector2 in [Vector2(-16.29,-10.51),Vector2(-18.11,9.28),Vector2(16.05,12.3)]:
		vent(pos(f,p0.x,9.393,p0.y),.844,2.153)
	pollards(b)
	_m5_ground(f)

func _m5_yardwing(b: Dictionary) -> void:
	var f := block_frame(b)
	var p := outline(b)
	t.block(p)
	for side in elevations(p,b.y):
		var g: Transform3D=side[0]
		var span: float=side[1]
		var delta := f.affine_inverse()*g.origin
		if delta.x< -21.51 and absf(delta.z-.58)<.07:continue
		watertable(g,span,.644,M5_BASE)
		if delta.z>1. and span<15.:
			plane(g,-span*.5,span*.5,.644,7.761,Color("bdad97"),"brickw")
			_ky_vent_row(g,span,4.347,4)
			if delta.z>11.4:entry(pos(g,-3.431,0,0),2.527,M5_ROOF,4,1.175,M5_IRON,false,.0,false,1.328)
		else:
			var stair := absf(delta.z-.563)<.08 and span>29.5
			var layout := [[.124,3.221,"entry"]] if stair else []
			_gu_wall(g,span,.644,3.562,2,Color("c7bba2"),"brickw",layout,3.407,1.832,1.932,3)
			if stair:entry(pos(g,.124,0,0),2.341,M5_ROOF,4,1.38,IVORY)
			if span>19.764:_near_pipe(g,-span*.5+.427,7.893,M5_BASE)
		part(g,Vector3(0,7.612,.088),span+.218,.22,.266,M5_TRIM)
	roof(pos(f,0,0,-6.075),48.041,13.479,7.854,2.538,M5_ROOF,false,M5_WALL,.23)
	roof(pos(f,17.114,0,3.86,PI*.5),17.952,13.687,7.879,1.427,Color("a5acae"))
	for u in [-12.53,7.61]:vent(pos(f,u,8.867,-6.46),.714,1.756)
	# The aerial image shows an elongated paved enclosure, with no reliable
	# court marking discernible. Keep its curved edges and the west entry.
	var edges := [Vector2(30.827,1.53),Vector2(30.821,-28.52),Vector2(31.703,-30.738),
		Vector2(33.841,-32.239),Vector2(49.283,-32.237),Vector2(51.628,-30.68),
		Vector2(52.023,-27.934),Vector2(52.031,9.835),Vector2(51.184,12.14),
		Vector2(49.179,13.978),Vector2(34.062,13.999),Vector2(31.41,12.357),
		Vector2(30.881,9.337),Vector2(30.827,4.891)]
	for i in edges.size()-1:
		_gu_walk_edge(f,edges[i],edges[i+1],TAUPE)
		if i<1 or i==6 or i==9 or i==3:_gu_fence(f,edges[i],edges[i+1],"gu_wire")
