extends "res://game/streets/vahitova_osipenko.gd"
## District offices and the matching green-roofed pair along the lane.

const GN_YELLOW := Color("e6bd67")
const GN_RUSSET := Color("bd7650")
const GN_CREAM := Color("f6ead1")
const GN_TILE := Color("543836")
const GN_RED := Color("8a4c42")

func _gn_office_windows(g: Transform3D,w: float,foyer: bool) -> void:
	var axis := []
	if foyer:
		for i in 3:axis.append([-3.76+i*3.76,3.76,"entry" if i==1 else "room"])
	var profile := _slot_plan(w,axis,3.5)
	var base := .866
	for bay: Array in profile:
		var l: float=bay[0]
		var r: float=bay[1]
		var u: float=bay[2]
		var width := minf(1.377,r-l-.87)
		for j in 2:
			var y := base+j*3.375
			var sill := y+.731
			var c := GN_YELLOW if foyer or j else GN_RUSSET
			if width<.82 or bay[3]=="blank" or (bay[3]=="entry" and not j):
				plane(g,l,r,y,y+3.375,c,"plaster")
				continue
			opening(g,l,r,y,y+3.375,u,sill,width,1.647,c,"plaster")
			part(g,Vector3(u,sill-.067,.046),width+.198,.072,.227,GN_CREAM,"enamel")
			if not j and not foyer:
				for x in 7:
					var centre := u+width*(x-3.)/7.
					part(g,Vector3(centre,sill,.012),.021,1.65,.018,SMOKE,"steel")
				for h in [.054,1.59]:
					part(g,Vector3(u,sill+h,.026),width,.047,.034,GRAPHITE,"enamel")
			elif j and int(u*5.)%5==1 and not foyer:
				ac(pos(g,u+.988,sill+.61,.261))
		if not foyer:
			for h in [1.328,2.447,3.538]:
				if bay[3]=="blank" or width<.82 or h<1.53 or h>3.32:
					plane(g,l,r,h,h+.105,GN_CREAM,"plaster",.016)
				else:
					plane(g,l,u-width*.5,h,h+.105,GN_CREAM,"plaster",.016)
					plane(g,u+width*.5,r,h,h+.105,GN_CREAM,"plaster",.016)
	if not foyer:
		part(g,Vector3(0,4.099,.054),w+.061,.183,.154,GN_CREAM,"plaster")
	watertable(g,w,base,Color("58494a"))
	part(g,Vector3(0,7.452,.055),w+.186,.236,.234,GN_CREAM,"plaster")
	part(g,Vector3(0,7.684,.084),w+.222,.122,.31,MILK)

func _gn_portico(g: Transform3D) -> void:
	# Four flat pilasters with a timber-faced porch directly in front.
	for x in [-5.64,-1.88,1.88,5.64]:
		var pier := pos(g,x,0,.127)
		part(pier,U*.743,.984,6.56,.379,GN_CREAM)
		part(pier,U*.735,1.226,.392,.573,GN_TILE,"stone")
		part(pier,U*1.126,1.121,.122,.521,GN_CREAM,"stone")
		part(pier,U*7.07,1.148,.294,.506,GN_CREAM)
		part(pier,U*7.36,1.281,.17,.592,IVORY)
	part(g,Vector3(0,7.449,.214),12.59,.583,.668,GN_CREAM)
	part(g,Vector3(0,8.023,.278),12.866,.148,.796,IVORY)
	_near_gable(pos(g,0,0,-1.811),12.78,4.701,8.18,1.821,GN_TILE,GN_CREAM,"plaster",.086)
	# Fine relief bar near the pilaster heads. The two plaques flank the door.
	for s in [-1,1]:
		var q := pos(g,s*3.76,4.098,.041)
		part(q,-U*.336,1.686,.687,.118,GN_CREAM)
		for i in 7:
			var a := pos(q,.193*(i-3),0,.087)
			part(a.rotated_local(B,.785),-U*.075,.151,.151,.084,IVORY)
		_gu_wall_plate(g,s*1.196,2.071,Color("82552c"))
	flight(g,5.775,2.422,6,.145,Color("80756a"))
	doors(pos(g,.0,.87,.084),1.914,2.551,2,Color("4b3127"),1.511,2.1)
	var post_colour := Color("693d2d")
	for x in [-2.526,2.526]:
		for z in [.81,2.446]:
			var p := g*Vector3(x,.798,z)
			rod(p,p+U*3.241,.077,post_colour,"enamel",9)
			rod(p,p+U*.213,.105,GN_TILE,"steel",8)
			obstacle(p,.084,6)
		var a := g*Vector3(x,.746,.474)
		var d := g*Vector3(x,.773,2.514)
		for y in range(3):rod(a+U*(y*.243+.36),d+U*(y*.243+.36),.022,post_colour,"steel",6)
	part(g,Vector3(0,3.784,1.675),5.973,.247,3.49,GN_CREAM)
	_near_gable(pos(g,0,0,1.651),5.965,3.468,4.01,1.027,GN_TILE,GN_CREAM,"plaster",.093)
	entry_light(g,0,3.726,2.447)
	for x in [-3.352,3.352]:
		var q := ground_frame(g,x,3.842)
		rod(q.origin,q.origin+U*.131,.228,GN_CREAM,"stone",12,.152)
		rod(q.origin+U*.123,q.origin+U*.438,.134,GN_CREAM,"stone",12,.332)
		rod(q.origin+U*.424,q.origin+U*.502,.349,GN_CREAM,"stone",12,.354)
		rod(q.origin+U*.495,q.origin+U*.511,.267,GU_STONE,"stone",12)
		obstacle(q.origin,.273,6)

func _gn_office(b: Dictionary) -> void:
	var f := block_frame(b)
	var p := outline(b)
	t.block(p)
	for side in elevations(p,b.y):
		var g: Transform3D = side[0]
		var span: float=side[1]
		var delta := f.affine_inverse()*g.origin
		if delta.x>25.52:
			var centre := -1.571
			for s: float in [-1.,1.]:
				var w := span*.5-s*centre-6.268
				var wing := pos(g,centre+s*(6.268+w*.5),0,0)
				_gn_office_windows(wing,w,false)
				_near_pipe(wing,s*(w*.5-.366),7.766,GN_CREAM)
				_near_pipe(wing,-s*(w*.5-.421),7.766,GN_CREAM)
			var porch := pos(g,centre,0,0)
			_gn_office_windows(porch,12.536,true)
			_gn_portico(porch)
			porch_marker(porch,"ГОНЧАРОВА","1",8.509,3.825)
		elif delta.z>1. and delta.x<1.:
			watertable(g,span,.392,Color("836654"))
			plane(g,-span*.5,span*.5,.392,4.08,Color("c5bfb3"),"brickw")
			if delta.z<2.1 and delta.x< -6.:
				for i in 6:_near_roller(pos(g,-12.031+4.581*i,0,0),3.48,3.128,Color("75615b"),GN_TILE)
			elif span>9.:
				for j in 4:sill_shadow(pos(g,span*(j-1.5)/4.,2.6,.02),1.609,.651)
		elif delta.x<13.35 and span<10.:
			plane(g,-span*.5,span*.5,-1.16,4.08,Color("cdbda7"),"brickw")
			if delta.z< -1. and absf(delta.x-10.67)<1.17:
				entry(pos(g,-.89,0,0),2.02,GN_TILE,2,1.161,GN_RED,false,.0,false,1.125)
		else:
			_gn_office_windows(g,span,false)
	# The low service passage and garage roof stop below the rear windows.
	var passage := pos(f,7.9,0,2.859)
	part(passage,U*4.081,12.392,.214,9.78,SILVER,"metal")
	part(pos(f,-13.441,0,7.51),U*4.092,25.137,.211,13.04,SILVER,"metal")
	roof(pos(f,19.561,0,0,PI*.5),51.33,12.436,7.803,2.341,GN_TILE)
	part(pos(f,13.539,0,2.868),U*4.21,.171,3.576,9.526,GN_YELLOW)
	for x in [-18.81,-7.411,10.994,20.338]:
		vent(pos(f,18.733,8.488,x),.667,1.88)
	_gu_walk_edge(f,Vector2(34.15,-6.741),Vector2(34.15,-18.475),PEWTER)
	for j in 6:plant(f,29.88,-22.12-j*.716,1.3,1.319)

func _gn_pair(b: Dictionary) -> void:
	var f := block_frame(b)
	var w: float=b.ks_frame[2]
	var d: float=b.ks_frame[3]
	var near_park: bool = b.ks=="gon5"
	var coat := Color("d6b568") if near_park else Color("dabb70")
	var tile := Color("2c7d7a") if near_park else Color("358883")
	t.block(outline(b))
	for j in 4:
		var span := w if j<2 else d
		var g := frame_at(f,w,d,j)
		var door: float=-b.ks_doors[0]
		var cuts := [[door,3.037,"entry"]] if j==1 else []
		if j>1:cuts.append([1.895,4.688,"blank"])
		watertable(g,span,.79,Color("80503c"))
		_gu_wall(g,span,.79,3.142,2,coat,"plaster",cuts,3.444,1.495,1.633,0)
		part(g,Vector3(0,3.86,.047),span+.035,.117,.123,Color("e2d2b6"))
		for s in [-1.,1.]:
			var x: float = s*(span*.5-.269)
			part(g,Vector3(x,.731,.051),.464,6.188,.141,Color("decca5"))
			for i in range(2,19,3):
				part(g,Vector3(x,.66+i*.333,.095),.448,.066,.059,coat)
			if j<2:_near_pipe(g,x-s*.287,7.126,tile)
		part(g,Vector3(0,6.813,.052),span+.206,.182,.264,Color("e6d3b4"))
		part(g,Vector3(0,6.981,.06),span+.355,.145,.388,Color("ac9271"))
		if j==1:
			entry(pos(g,door,0,0),2.48,tile,4,1.345,Color("5e4d3e"),false,.0,false,1.287)
			gas_pipe(g,span,3.465,-1)
			porch_marker(g,"ГОНЧАРОВА",b.number,door+2.123,3.085)
			for x in [-7.518,-.274,8.946]:grating(g,x,.271)
		if j==0:
			porch_marker(g,"ГОНЧАРОВА",b.number,-8.59,3.38)
			if near_park:ac(pos(g,6.215,4.742,.267))
	roof(f,w,d,7.158,3.098,tile)
	for u in [-6.346,4.257,7.139]:
		vent(pos(f,u,8.193,1.48 if u>0 else -.78),.778,2.47)
	# Individual green panels are interrupted where the access lane crosses.
	var left := -13.625 if near_park else -12.06
	var right := 12.756 if near_park else 13.104
	# Along the front only short green panels between white posts by the lane.
	var gate := left if near_park else right
	var inner := gate+(4.2 if near_park else -4.2)
	for u: float in [gate,inner]:
		var post_ := ground_frame(f,u,8.715)
		part(post_,-U*.4,.6,1.98,.6,Color("dcd9cf"),"plaster")
		part(post_,U*1.58,.7,.08,.7,Color("c9c5ba"),"stone")
		obstacle(post_.origin,.24,6)
	var middle := ground_frame(f,(gate+inner)*.5,8.715)
	part(middle,U*.1,3.76,1.16,.06,Color("2c7a58"),"metal")
	t.rail(Town.v2(f*Vector3(gate,0.,8.715)),Town.v2(f*Vector3(inner,0.,8.715)))
	_gu_fence(f,Vector2(left,8.715),Vector2(left,-9.954),"gu_wire",3)
	if not near_park:
		_gu_fence(f,Vector2(right,8.715),Vector2(right,-9.94),"gu_wire",3)
	for j in 5:plant(f,-10.03+j*4.43,9.53,1.527,.982)
