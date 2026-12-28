extends "res://game/streets/tukaya_homes.gd"
## Individual two-storey houses above Shashina. T30 is a three-part
## residential block. T33 and G42 share a diagonal cadastral boundary.

const T_SMALL := {
	"t4": ["e3c28b","c89c5d","685f57",2.449],
	"t6": ["e1c49f","cdab85","766a5e",2.421],
	"t8": ["dfbf96","c89f76","71675e",2.486],
	"t10":["dfc49f","c5a17e","74706b",2.517],
	"t12":["dfb57b","c8905b","8d9194",2.373],
}

func _t_band(f: Transform3D,l: float,r: float,y: float,span: float,c: Color) -> void:
	if r-l>.008:
		part(f,Vector3((r+l)*.5,y,.023),r-l,span,.058,c,"plaster")

func _t_coloured_end(f: Transform3D,w: float,base: float,fh: float,wall: Color,accent: Color,main: bool) -> void:
	var axis := [-w*.327,.095,w*.338] if main else [-w*.287,w*.245]
	var l := -w*.5
	for i in axis.size():
		var x: float = axis[i]
		var r: float = (x+axis[i+1])*.5 if i+1<axis.size() else w*.5
		var span := 2.013 if i==0 and main else 1.073
		for j in 2:
			var y := base+j*fh
			var h := .649 if main and j==0 and i==2 else 1.557
			var width := 1.229 if i==0 and main else .539
			var sill := y+.896+(1.54-h)*.56
			var a := x-span*.5
			var b := x+span*.5
			plane(f,l,a,y,y+fh,wall)
			plane(f,b,r,y,y+fh,wall)
			opening(f,a,b,y,y+fh,x,sill,width,h,accent,"plaster")
			if j==0 and main:bars(pos(f,x,sill,-.121),width,h)
			part(f,Vector3(x,sill-.089,.041),width+.171,.071,.193,IVORY,"stone")
			for s: float in [-1.,1.]:
				part(f,Vector3(x+s*(width*.5+.054),sill-.04,.022),.098,h+.104,.07,MILK)
			for high in ([1.301,2.117] if j==0 else [1.681,2.327]):
				_t_band(f,l,a,y+high,.261,accent)
				_t_band(f,b,r,y+high,.261,accent)
			if j==1 and i==0 and main:
				part(f,Vector3(x,sill+h+.084,.066),span+.062,.221,.235,IVORY)
				for s: float in [-1.,1.]:
					part(f,Vector3(x+s*(span*.5-.226),sill+h-.021,.082),.165,.133,.155,MILK)
		l=r
	if main:ac(pos(f,-w*.46,base+2.886,.082))

func _t_small_windows(f: Transform3D,b: Dictionary,w: float,j: int,fh: float,base: float,
		wall: Color,trim: Color,high: float) -> void:
	var key: String = b.ks
	var front := j==0
	var back := j==1
	if j>1 and key in ["t4","t12"]:
		_t_coloured_end(f,w,base,fh,wall,trim,(j==3)==(key=="t4"))
		return
	var fixed := []
	if back:
		for u: float in b.ks_doors:fixed.append([-u,2.891,"door"])
	if front and key=="t8":
		fixed.append([-6.77,3.319,"entry"])
		fixed.append([13.85,3.686,"entry"])
	var cols := _slot_plan(w,fixed,3.116 if key=="t8" else 3.282)
	for i in cols.size():
		var bay: Array = cols[i]
		var l: float = bay[0]
		var r: float = bay[1]
		var u: float = bay[2]
		var tag: String = bay[3]
		var span := r-l
		var special := front and key=="t8" and i>1 and i<cols.size()-1
		var width := minf(1.284 if i%4!=3 else 1.443,span-.614)
		for floor_index in 2:
			var y := base+floor_index*fh
			var sill := y+.798
			if floor_index==0 and tag in ["entry","door"]:
				plane(f,l,r,y,y+fh,wall)
				if tag=="door":
					entry(pos(f,u,0,.053),2.185,Color("536359"),2,1.087,Color("544741"),false,0.,false,1.304)
				else:
					entry(pos(f,u,0,.079),2.872,COCOA,3,1.346,COCOA,true,0.,true)
			elif special and floor_index==0 and width>1.:
				plane(f,l,r,y,y+fh,wall)
				var arc := pos(f,u,.612,.059)
				arcade(arc,1.548,2.466,Color("f0dfc4"))
				part(arc,Vector3(0,.143,.024),1.498,1.277,.044,Color("197451"),"enamel")
			elif width<.91:
				plane(f,l,r,y,y+fh,wall)
			else:
				var c := trim if tag=="door" else wall
				if tag=="door":sill=y+.063
				opening(f,l,r,y,y+fh,u,sill,width,1.711,c,"plaster")
				var shade := IVORY if key in ["t6","t8","t10"] else trim
				for s: float in [-1.,1.]:
					part(f,Vector3(u+s*(width*.5+.067),sill-.069,.029),.121,1.928,.078,shade)
				part(f,Vector3(u,sill+1.711,.042),width+.253,.145,.096,shade)
				part(f,Vector3(u,sill-.095,.062),width+.345,.107,.191,MILK)
				if floor_index==0 and key=="t4" and i%2==0:
					bars(pos(f,u,sill,-.115),width,1.711)
			if front and key in ["t6","t8"] and i in [1,cols.size()-1]:
				part(f,Vector3(l+.078,y,.083),.295,fh,.216,IVORY)
		if i%2==0:grating(f,u,base-.278)
	if not front:return
	match key:
		"t6","t8":
			for s: float in [-1.,1.]:
				var u := s*(w*.5-3.68)
				part(f,Vector3(u,base,.081),.251,high-base-.23,.199,IVORY)
				pediment(pos(f,u,high-.037,.68),5.714,1.056,4.234,wall,Color(b.roof))
				vent(pos(f,u,high+.11,.693),.762,.322)
			if key=="t6":
				var a := pos(f,.16,base+fh+.056,.222)
				for s: float in [-1.,1.]:
					balcony(pos(a,1.739*s,0,0),3.49,Color("493832"),"vinyl",true,1.116,fh)
				part(a,Vector3(0,-.126,.565),7.189,.177,1.455,Color("705144"),"stone")
			else:
				balcony(pos(f,13.85,base+fh+.073,.081),3.874,Color("5d4031"),"rail_full",true,1.057,fh)
				part(f,Vector3(13.85,base+fh+.156,1.337),3.77,.91,.086,Color("604536"),"sov_folded")
				for s: float in [-1.,1.]:
					part(f,Vector3(13.85+s*1.874,base+fh+.156,.743),.063,.91,1.196,Color("5e4435"),"sov_folded")
		"t4","t12":
			for h: float in [1.301,2.117,fh+1.681,fh+2.327]:
				for s: float in [-1.,1.]:
					var end := (w*.5-.319)*s
					_t_band(f,end-.326,end+.326,base+h,.265,trim)

func _t_two_storey(b: Dictionary) -> void:
	var key: String = b.ks
	var spec: Array = T_SMALL[key]
	var wall := Color(spec[0])
	var stripe := Color(spec[1])
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	var base := .532
	var fh := 3.153
	var high := base+2.*fh+.498
	rect(f,w,d)
	for j in 4:
		var e := frame_at(f,w,d,j)
		var width := w if j<2 else d
		watertable(e,width,base,Color(spec[2]))
		plane(e,-width*.5,width*.5,high-.498,high,wall)
		cornice(e,width,high,IVORY,true)
		part(e,Vector3(0,base-.046,.08),width+.183,.094,.256,IVORY)
		_t_small_windows(e,b,width,j,fh,base,wall,stripe,high)
		if j<2:
			for s: float in [-1.,1.]:downpipe(e,s*(width*.5-.24),high)
	roof(f,w,d,high,spec[3],Color(b.roof),true,wall,.541)
	for s: float in [-1.,1.]:
		var flue := pos(f,s*w*.281,high+.984,-.748)
		# At no. 8 two tall green flues stand on the slope to the street.
		if key=="t8":
			flue = pos(f,-3.9 if s<0. else 11.,high+.7,1.9)
			part(flue,Vector3.ZERO,.95,4.2,.86,Color("2f5b4e"),"metal")
			part(flue,Vector3(0,4.2,0),1.12,.14,1.03,Color("2a4f45"),"metal")
			continue
		part(flue,Vector3.ZERO,.756,2.047,.75,Color("4c645e"),"metal")
		part(flue,Vector3(0,2.056,0),.923,.156,.932,PEWTER,"metal")
	var a := frame_at(f,w,d,0)
	porch_marker(a,"ТУКАЯ",_t_number(key),w*.5-1.159,2.451)
	if key=="t4":
		var e := frame_at(f,w,d,3)
		# Low side extension beyond the line of barred windows.
		var annex := pos(f,w*.5-1.776,0,-d*.5-1.014)
		rect(annex,3.598,2.093)
		part(annex,Vector3(0,-1.994,0),3.598,2.467,2.093,Color(spec[2]),"stone")
		part(annex,Vector3(0,.472,0),3.598,2.238,2.093,wall,"plaster")
		part(annex,Vector3(0,2.708,0),3.834,.246,2.319,Color(b.roof),"metal")
		porch_marker(e,"ГОРЬКОГО","13",-4.2,3.761)
		pediment(pos(e,0,high+.93,-1.13),1.941,.831,1.619,IVORY,Color(b.roof))
		vent(pos(e,0,high+1.021,-1.092),.754,.31)
	elif key=="t12":
		var side := frame_at(f,w,d,2)
		barrier(side,-6.86,5.67,6.94)
		barrier(side,8.94,15.41,6.94)

func _t_walk_block(b: Dictionary) -> void:
	var key: String = b.ks
	var twin := key=="t33" and model_sites.has("g42")
	var f := block_frame(b)
	var g := block_frame(model_sites.g42) if twin else f
	var poly := outline(b)
	if twin:
		var joined := Geometry2D.merge_polygons(poly,outline(model_sites.g42))
		if joined.size()==1:poly=joined[0]
		else:
			# Shared way endpoints may differ by one export digit.
			poly=PackedVector2Array()
			for i in [0,1,2,3,4,5]:
				poly.append(Vector2(b.poly[i][0],b.poly[i][1]))
			for i in [1,2]:
				poly.append(Vector2(model_sites.g42.poly[i][0],model_sites.g42.poly[i][1]))
	if not Geometry2D.is_polygon_clockwise(poly):poly.reverse()
	t.block(poly)
	var base := .789
	var fh := 2.946
	var high := 10.078
	var wall := Color("dbad86") if twin else Color("e3cb99")
	var toe := Color("834f3d") if twin else Color("955849")
	for row: Array in elevations(poly,b.y):
		var face: Transform3D = row[0]
		var w: float = row[1]
		var forward := f.basis.z.dot(face.basis.z)
		var turn := g.basis.z.dot(face.basis.z)
		var side := twin and absf(turn)>.938 and w>14.1
		var direct := turn if side else forward
		var anchor := g if side else f
		var street_side := direct>.93
		var rear := direct<-.93
		var offset := (anchor.affine_inverse()*face.origin).x
		var hands: Dictionary = model_sites.g42 if side else b
		var cols := []
		if rear:
			for u: float in hands.ks_doors:
				if absf(offset-u)<w*.5-1.23:
					cols.append([offset-u,3.013,"door"])
		watertable(face,w,base,toe)
		plane(face,-w*.5,w*.5,base+3.*fh,high,IVORY)
		cornice(face,w,high,CREAM,true)
		var slots := _slot_plan(w,cols,3.091 if twin else 3.217)
		for i in slots.size():
			var spec: Array = slots[i]
			var l: float = spec[0]
			var r: float = spec[1]
			var u: float = spec[2]
			var stair: bool = spec[3]=="door"
			if stair:
				t.blocks.stairwell(pos(face,u,0,.071),false)
			for j in 3:
				var y := base+j*fh
				var tint := IVORY if j==2 and twin else (Color("ecdfc4") if j==1 and twin else wall)
				if stair:tint = Color("ead6b6")
				if r-l<2.1 or (stair and j==0):
					plane(face,l,r,y,y+fh,tint)
				elif not twin and j>0 and street_side and i%4==2:
					plane(face,l,r,y,y+fh,tint)
					balcony(pos(face,u,y+.065,.018),r-l-.116,PEWTER,"closed" if i%3 else "aluminium",j==2,.99,fh)
				else:
					var wid := 1.377 if i%3 else 1.521
					var sill := y+(.106 if stair else .782)
					opening(face,l,r,y,y+fh,u,sill,wid,1.543,tint,"plaster")
					if twin and j==1 and not stair:
						# Peach only around the windows of the middle floor.
						for s: float in [-1.,1.]:
							plane(face,u+minf(s*wid*.5,s*(wid*.5+.36)),u+maxf(s*wid*.5,s*(wid*.5+.36)),y,y+fh,wall,"plaster",.02)
						plane(face,u-wid*.5,u+wid*.5,y,sill-.02,wall,"plaster",.02)
						plane(face,u-wid*.5,u+wid*.5,sill+1.6,y+fh,wall,"plaster",.02)
					if twin and j==0 and street_side:
						bars(pos(face,u,sill,-.147),wid,1.54)
					if twin and j<2:
						part(face,Vector3(u,sill-.102,.063),wid+.284,.097,.171,IVORY)
			if twin and street_side and i%2==0:
				part(face,Vector3(l+.17,base,.053),.321,2.*fh,.121,IVORY)
			if i%3==0:grating(face,u,base-.444)
		for y: float in [base+fh-.103,base+2*fh-.167]:
			part(face,Vector3(0,y,.054),w+.22,.187,.182,IVORY)
		if w>11.:
			downpipe(face,-w*.5+.281,high)
			if w>25.:downpipe(face,w*.5-.29,high)
		if street_side and w>21. and (twin or w>40.):
			porch_marker(face,_t_street(hands.ks),_t_number(hands.ks),w*.5-1.317,2.819)
		if rear and w>9.:gas_pipe(face,w,2.94,-1)
	t.poly_hip(poly,b.y+high,Color(b.roof),b.rect)
	for anchor: Transform3D in [f,g] if twin else [f]:
		var n := 2 if anchor==g and twin else (3 if twin else 5)
		var width: float = model_sites.g42.ks_frame[2] if anchor==g and twin else b.ks_frame[2]
		for i in n:
			var x := width*((i+.5)/n-.5)
			var flue := pos(anchor,x,high+1.417,.727)
			part(flue,Vector3.ZERO,.784,1.902,.713,Color("9c3e31"),"metal")
			part(flue,Vector3(0,1.879,0),.912,.125,.819,PEWTER,"metal")
	if twin:
		barrier(g,-19.56,14.5,10.35,"xbar_black")
