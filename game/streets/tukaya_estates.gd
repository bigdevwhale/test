extends "res://game/streets/tukaya_period.gd"
## Smaller civic sites, the set-back municipal building at 7 and
## the playground enclosures. Parcel corners below follow the mapped
## kindergarten grounds, with gaps at paths and service entrances.

const T_GARDENS := {
	"t8a": ["d8c6a9","806450","11","plaster"],
	"t27a":["e5d3b0","8c5045","4","brickw"],
	"l34a":["dbc197","87584a","6","plaster"],
	"l71a":["dfc598","954536","31","plaster"],
	"l73a":["d3bfab","8b5753","20","brickw"],
}

const T_ENCLOSURES := {
	# OSM 303726560. The gap between nos. 6 and 8 is the entrance.
	"t8a":[[[37.25,41.43],[1.84,41.5]],
		[[-2.63,41.5],[-42.3,41.5],[-42.4,-38.2],[44.8,-38.3],[44.9,41.4],[42.64,41.42]]],
	# OSM 95610140, return at the northwest corner.
	"t27a":[[[-1.88,16.0],[-26.7,14.8],[-26.2,6.4],[-36.7,5.8],[-35.8,-53.8],
		[29.2,-52.6],[27.1,17.4],[2.91,16.21]]],
	# OSM 89422242, notch at the eastern side of the court.
	"l34a":[[[-2.19,19.36],[-19.1,19.3],[-30.8,9.0],[-30.8,-45.8],[34.5,-45.5],
		[34.3,-13.7],[32.1,-12.6],[32.0,-7.4],[34.2,-4.8],[34.0,19.5],[2.39,19.39]]],
	# OSM 303753302 and 303753094 share their rear boundary.
	"l71a":[[[33.47,9.93],[35.0,-31.7],[26.1,-32.8],[8.8,-26.2],[-56.7,-28.1],
		[-57.7,45.2],[32.0,46.9],[33.24,14.73]]],
	"l73a":[[[-31.7,53.0],[-1.3,52.6],[25.69,23.58]],
		[[29.49,19.44],[40.2,8.0],[41.1,-22.1],[-35.3,-24.2]]],
}

func _prototype(key: String) -> void:
	if key=="t_cross":
		# Grey tube fence of the Shashina corner: a sturdy post, double top
		# rail and two crosses with an upright between them.
		var grey := Color("a9adb6")
		part(Transform3D.IDENTITY,Vector3(-1.,-.17,0),.11,1.2,.11,grey,"enamel")
		for y: float in [.17,.83,.95]:
			part(Transform3D.IDENTITY,Vector3(0,y,0),2.,.038,.038,grey,"enamel")
		part(Transform3D.IDENTITY,Vector3(0,.18,0),.034,.78,.034,grey,"enamel")
		for x: float in [-.5,.5]:
			for s: float in [-1.,1.]:
				rod(Vector3(x-.47,.51-s*.31,0),Vector3(x+.47,.51+s*.31,0),.014,grey,"enamel",5,-1,false)
		return
	if key not in ["t_wire","t_park"]:
		super._prototype(key)
		return
	var f := Transform3D.IDENTITY
	var tint := Color("365548") if key=="t_wire" else Color("626c71")
	var height := 1.606 if key=="t_wire" else 1.353
	part(f,Vector3(-1.,-.166,0),.069,height+.31,.064,MILK if key=="t_park" else tint,"enamel")
	for y: float in [.177,height-.066]:
		part(f,Vector3(0,y,0),2.05,.053,.051,tint,"enamel")
	for j in 10:
		var x := -1.+(j+.5)*.2
		part(f,Vector3(x,.097,0),.024,height-.035,.027,tint,"enamel")
	if key=="t_park":
		part(f,Vector3(0,-.153,0),2.04,.296,.137,Color("d4d0be"),"stone")
	else:
		pipe([Vector3(-.83,.467,.04),Vector3(-.407,.821,.04),Vector3(.0,.467,.04),
			Vector3(.407,.821,.04),Vector3(.83,.467,.04)],.017,tint,"enamel",5)

func _t_boundary(f: Transform3D,points: Array,key := "t_wire") -> void:
	for i in range(1,points.size()):
		var p := Vector2(points[i-1][0],points[i-1][1])
		var q := Vector2(points[i][0],points[i][1])
		var n := maxi(1,roundi(p.distance_to(q)/2.261))
		for j in n:
			var s := p.lerp(q,float(j)/n)
			var e := p.lerp(q,float(j+1)/n)
			var a := ground_frame(f,s.x,s.y).origin
			var b := ground_frame(f,e.x,e.y).origin
			var x := a.direction_to(b)
			var z := x.cross(U).normalized()
			var tr := Transform3D(Basis(x,z.cross(x),z),(a+b)*.5)
			add_part(key,tr.scaled_local(Vector3(a.distance_to(b)/2.,1.,1.)))
			t.rail(Town.v2(a),Town.v2(b),minf(a.y,b.y)-.233,maxf(a.y,b.y)+1.55)

func _t_institution(b: Dictionary) -> void:
	var key: String = b.ks
	var f := block_frame(b)
	var poly := outline(b)
	var garden := T_GARDENS.has(key)
	var palette: Array = T_GARDENS.get(key,["e9e1d3","887060","","plaster"])
	var tone := Color(palette[0])
	var toe := Color(palette[1])
	var trim := Color(b.roof)
	var base := .659
	var fh := 3.362
	var high := base+2.*fh+.527
	var address := {
		"t8a":[-.41,3.83], "t27a":[.48,13.04], "l34a":[.04,3.13],
		"l71a":[2.42,6.54], "l73a":[-.02,4.47], "t7":[-2.87,15.], "t9":[2.4,7.96],
	}
	var door: Array = address[key]
	t.block(poly)
	for edge: Array in elevations(poly,b.y):
		var face: Transform3D = edge[0]
		var w: float = edge[1]
		var local := f.affine_inverse()*face
		var forward := local.basis.z.z
		var approach := forward>.984 and absf(local.origin.z-door[1])<.17
		var axis := []
		if approach:axis.append([door[0]-local.origin.x,3.663,"entry"])
		watertable(face,w,base,toe)
		plane(face,-w*.5,w*.5,high-.527,high,tone,palette[3])
		cornice(face,w,high,IVORY,not garden)
		part(face,Vector3(0,base+fh-.129,.065),w+.082,.169,.212,IVORY)
		if w<3.41:
			plane(face,-w*.5,w*.5,base,base+2.*fh,tone,palette[3])
			continue
		var plan := _slot_plan(w,axis,3.146 if garden else 3.412)
		for i in plan.size():
			var slot: Array = plan[i]
			var l: float = slot[0]
			var r: float = slot[1]
			var x: float = slot[2]
			var entry_bay: bool = slot[3]=="entry"
			var width := minf(2.139 if garden else 1.784,r-l-.71)
			var c := tone
			if garden and i%3==1:c=tone.lightened(.088)
			for j in 2:
				var y := base+j*fh
				if width<.82 or (entry_bay and j==0):
					plane(face,l,r,y,y+fh,c,palette[3])
				else:
					opening(face,l,r,y,y+fh,x,y+.887,width,1.833,c,palette[3],3 if width>1.8 else 0)
					part(face,Vector3(x,y+.791,.064),width+.243,.109,.213,IVORY,"stone")
			if i%2==0:grating(face,x,base-.309)
		if w>11.:
			downpipe(face,-w*.5+.197,high)
			if not garden:downpipe(face,w*.5-.217,high)
	var e := pos(f,door[0],0,door[1]+.109)
	if garden:
		if key in ["t27a","l71a"]:
			roof(f,b.ks_frame[2],b.ks_frame[3],high,1.31,trim,true,tone)
		else:
			t.poly_hip(poly,b.y+high,trim,b.rect)
		entry(e,3.142,trim,3,1.568,MILK,true,0.,true)
		shop_strip(pos(e,0.,2.984,1.82),3.832,.561,"ДЕТСКИЙ САД № "+palette[2],Color("36565a"),MILK)
		porch_marker(e,_t_street(key),_t_number(key),2.64,2.41)
		for line: Array in T_ENCLOSURES[key]:_t_boundary(f,line)
		for s: float in [-1.,1.]:pot(f,door[0]+s*2.88,door[1]+1.628)
	elif key=="t7":
		t.poly_hip(poly,b.y+high,trim,b.rect)
		entry(e,3.876,Color("53615b"),4,1.827,MILK,true,0.,true)
		porch_marker(e,"ТУКАЯ","7",-3.31,2.467)
		_t_boundary(f,[[-23.69,13.1],[-23.69,41.06],[-5.19,41.06]],"t_park")
		_t_boundary(f,[[-.56,41.06],[35.27,41.06],[35.27,26.03]],"t_park")
		_t_parking_sign(f)
	else:
		roof(f,b.ks_frame[2],b.ks_frame[3],high,2.367,trim,true,tone)
		entry(e,3.276,Color("286d4e"),3,1.682,Color("2e6147"),true,0.,true)
		part(e,Vector3(-2.41,3.165,.056),21.903,.423,.216,Color("3b8458"),"enamel")
		porch_marker(e,"ТУКАЯ","9",-3.668,2.314)

func _t_spot(s: float,n: float,turn := 0.) -> Transform3D:
	# Same street axis as _AXIS in tools/photo_tukaya.py.
	var f := Transform3D(Basis(U,-.7608),Vector3(-506.13,0,254.98))
	var p := ground_frame(f,s,n)
	return p.rotated_local(U,turn)

func _t_triangle(f: Transform3D,side: float,c: Color,z: float) -> void:
	var h := side*.866
	for i in 14:
		var y := h*i/14.
		part(f,Vector3(0,y,z),side*(1.-(i+.5)/14.),h/14.+.002,.012,c,"enamel")

func _t_hump_sign(s: float,n: float,turn: float) -> void:
	# Warning sign 1.17: white triangle in a red border, black hump.
	var p := _t_spot(s,n,turn)
	rod(p.origin-U*.2,p.origin+U*3.12,.034,COPING,"metal",7)
	var face := pos(p,0,2.28,.05)
	_t_triangle(face,.9,Color("b3262a"),0.)
	_t_triangle(face,.9,Color("a3a7a8"),-.013)
	_t_triangle(pos(face,0,.075,0),.67,IVORY,.012)
	for i in 5:
		part(face,Vector3(0,.15+i*.026,.028),.36*sqrt(1.-pow(i/5.,2.)),.028,.012,Color("1c1d1f"),"enamel")
	obstacle(p.origin,.06,6)

func _t_curved_lamp(s: float,n: float) -> void:
	# Tall tube bent over the carriageway in one curve.
	var p := _t_spot(s,n,PI)
	var tint := Color("b4b7b6")
	rod(p.origin-U*.3,p.origin+U*1.6,.095,tint,"enamel",9)
	var line := PackedVector3Array()
	line.append(p*Vector3(0,1.5,0))
	for i in 9:
		var a := i/8.*1.32
		line.append(p*Vector3(0,6.2+2.35*sin(a),2.35*(1.-cos(a))))
	pipe(line,.06,tint,"enamel",8)
	var tip := pos(p,0,8.49,2.05)
	part(tip,Vector3(0,0,.05),.24,.09,.66,Color("6c7071"),"enamel")
	part(tip,Vector3(0,-.04,.06),.18,.05,.5,tint,"lamp")
	obstacle(p.origin,.11,7)
	# The generated standard 13 m further on gives way to this one.
	var at := Vector2(p.origin.x,p.origin.z)
	t.d.lamps = t.d.lamps.filter(func(q: Array) -> bool: return at.distance_to(Vector2(q[0],q[1]))>17.)
	t.lamp_pos.append(tip*Vector3(0,-.25,.06))

func _t_hoarding(s: float,n: float) -> void:
	# Advertising board beyond no. 8. Its poster is somebody else's, so the
	# field stays plain with the pink strip along the edge.
	var p := _t_spot(s,n,-PI*.5)
	for x: float in [-1.35,1.35]:
		rod(p*Vector3(x,-.4,0),p*Vector3(x,5.1,0),.11,COPING,"metal",8)
		obstacle(p*Vector3(x,0,0),.14,7)
	part(p,Vector3(0,5.,0),6.12,3.12,.24,Color("8c8f90"),"metal")
	part(p,Vector3(0,5.06,.125),6.,3.,.03,Color("343239"),"enamel")
	part(p,Vector3(2.72,5.06,.145),.5,3.,.03,Color("b52f6b"),"enamel")
	part(p,Vector3(0,5.06,-.125),6.,3.,.03,Color("b9bab6"),"enamel")

func _t_globes(b: Dictionary) -> void:
	# Clipped round crowns on one whitewashed stem before no. 5.
	for q: Array in b.get("ks_limes",[]):
		var p := t.gy(q[0],q[1])
		var tr := Transform3D(Basis(U,wear.randf_range(-PI,PI)),p).scaled_local(Vector3.ONE*wear.randf_range(1.16,1.34))
		var top := tr*Vector3(.04,2.15,.02)
		rod(tr*Vector3(0,-.25,0),tr*Vector3(.01,1.12,0),.092,Color("dfded2"),"ks_bark",9,.078)
		rod(tr*Vector3(.01,1.1,0),top,.078,Color("73604c"),"ks_bark",9,.058)
		for i in 4:
			var out := Basis(U,i*1.571+.4).x
			rod(top-U*.1,top+tr.basis*(out*.55+U*.62),.032,Color("73604c"),"ks_bark",5,.014,false)
		obstacle(p,.11,7)
		# The leafy cushion is centred .54 above its origin.
		foliage.append(tr.translated_local(Vector3(.04,1.93,.02)).scaled_local(Vector3(1.75,1.72,1.75)))
		for i in 5:
			var out := Basis(U,i*TAU/5.).x
			foliage.append(tr.translated_local(Vector3(.04,2.25,.02)+out*.42+U*(.13 if i%2 else -.12)).rotated_local(U,i*1.9).scaled_local(Vector3(1.12,1.1,1.12)))

func _t_street_marks(key: String) -> void:
	match key:
		"t1":
			_t_hump_sign(-6.4,-5.7,PI*.5)
			_t_hump_sign(3.5,-5.8,PI*.5)
		"t2":_t_hump_sign(1.,4.9,-2.35)
		"t6":_t_curved_lamp(142.,5.4)
		"t8":_t_hoarding(209.,13.8)

func _t_parking_sign(f: Transform3D) -> void:
	var p := ground_frame(f,17.9,51.3)
	rod(p.origin-U*.121,p.origin+U*2.839,.038,COPING,"metal",7)
	part(p,Vector3(0,2.124,.068),.688,.683,.054,IVORY,"enamel")
	part(p,Vector3(0,2.164,.109),.614,.614,.063,Color("225ba3"),"enamel")
	letters("P",pos(p,0,2.466,.154),.327,.445,IVORY,.02)
	part(p,Vector3(0,1.761,.085),.667,.293,.051,IVORY,"enamel")
	var a := ground_frame(f,14.7,50.4)
	part(a,Vector3(0,-.136,0),1.964,.343,1.13,Color("d4d2cc"),"stone")
	part(a,Vector3(0,.134,0),.241,5.327,.254,MILK,"metal")
	rect(a,1.976,1.13)
	var sign_ := pos(a,0,5.06,.013,PI*.5)
	part(sign_,Vector3.ZERO,3.898,3.192,.174,Color("a7a5a0"),"metal")
	for s: float in [-1.,1.]:
		var side := pos(sign_,0,.078,.099*s,PI if s<0. else 0.)
		plane(side,-1.882,1.882,.01,3.014,Color("3f5a49"),"enamel")
		for height in [.14,2.783]:
			part(side,Vector3(0,height,.034),3.229,.101,.049,Color("8d5a4c"),"metal")

func _t_five(b: Dictionary) -> void:
	# Two-storey rear wing and low, green-roofed link to Gorkogo 11.
	var f := block_frame(b)
	var main := pos(f,7.646,0,0)
	var link := pos(f,-10.217,0,8.63)
	var wall := Color("e4ddcd")
	var base := .497
	var fh := 3.259
	for info: Array in [[main,19.408,40.46,2],[link,16.364,23.2,1]]:
		var a: Transform3D = info[0]
		var w: float = info[1]
		var d: float = info[2]
		var n: int = info[3]
		var top := 5.25 if n==1 else 7.573
		rect(a,w,d)
		for j in 4:
			var face := frame_at(a,w,d,j)
			var width := w if j<2 else d
			var offset := (f.affine_inverse()*face.origin).x
			var axis := []
			if j==0:
				if n==1:
					axis.append([3.617,2.6,"entry"])
				else:
					axis.append([6.-offset,2.7,"side"])
					axis.append([14.3-offset,3.541,"entry"])
			var inside := n==1 and j>1
			var plan := _slot_plan(width,axis,5.774 if n==1 else 2.86)
			if j==0 and n==1:
				# One barred-looking window and one door on a blind wall.
				plan = [[-8.182,2.,-3.083,"room"],[2.,8.182,3.617,"entry"]]
			watertable(face,width,base,Color("b8705e"))
			plane(face,-width*.5,width*.5,base+n*fh,top,wall)
			cornice(face,width,top,IVORY,n==2)
			for row: Array in plan:
				var l: float = row[0]
				var r: float = row[1]
				var x: float = row[2]
				for i in n:
					var y := base+i*fh
					if inside or r-l<2.1 or row[3] in ["entry","side"] and i==0:
						plane(face,l,r,y,y+fh,wall)
						if row[3]=="side":
							entry(pos(face,x,0,.117),2.2,Color("4e8ba7"),2,1.1,MILK,true,0.,false)
						elif row[3]=="entry" and i==0:
							var single := n==1
							if single:
								doors(pos(face,x,.106,.114),1.731,2.413,2,COCOA,.612)
							else:
								entry(pos(face,x,0,.117),3.09,Color("4e8ba7"),2,1.329,MILK,true,0.,true)
					else:
						var span := minf(r-l-.669,2.15 if n==1 else 1.52)
						opening(face,l,r,y,y+fh,x,y+(1.2 if n==1 else .807),span,1.45 if n==1 else 1.846,wall,"plaster",3 if n==1 else 0)
				if n==2 and j<2:
					part(face,Vector3(l+.077,base,.047),.164,top-base-.4,.087,IVORY)
			if n==2:
				part(face,Vector3(0,base+fh-.068,.054),width+.117,.178,.217,IVORY)
		if n==2:
			roof(pos(a,0,0,0,PI*.5),d,w,top,2.57,Color("8b7352"),true,wall)
		else:
			roof(pos(a,0,0,0,PI*.5),d,w,top,.97,Color("618983"),true,wall)
			# Upright ribbed sheet hides the flat roof from the street.
			part(frame_at(a,w,d,0),Vector3(0,top-.02,.16),w+.3,1.12,.11,Color("3f8f77"),"sov_folded")
	porch_marker(pos(main,0,0,20.23),"ТУКАЯ","5",7.91,2.252)

func _t_fabric(b: Dictionary) -> void:
	var f := block_frame(b)
	var poly := outline(b)
	var base := .641
	var fh := 3.873
	var high := 8.86
	t.block(poly)
	for edge: Array in elevations(poly,b.y):
		var face: Transform3D = edge[0]
		var w: float = edge[1]
		var front := face.basis.z.dot(f.basis.z)>.953
		var axis := []
		if front:axis.append([10.43,4.367,"entry"])
		watertable(face,w,base,Color("69635f"))
		plane(face,-w*.5,w*.5,base+fh*2.,high,Color("b89b80"),"brickw")
		cornice(face,w,high,Color("dacec4"),false)
		var bays := _slot_plan(w,axis,3.456)
		for i in bays.size():
			var bay: Array = bays[i]
			var l: float = bay[0]
			var r: float = bay[1]
			var x: float = bay[2]
			for j in 2:
				var y := base+j*fh
				if bay[3]=="entry" and j==0 or r-l<2.1:
					plane(face,l,r,y,y+fh,Color("cbc4b7"))
					continue
				var width := minf(2.48,r-l-.468)
				var h := 2.364 if j else 2.126
				var wall := Color("bca58b") if j else Color("b6afa4")
				opening(face,l,r,y,y+fh,x,y+.51,width,h,wall,"brickw" if j else "cassette",3)
				if j==1:
					part(face,Vector3(l+.063,y,.091),.128,fh+.113,.166,Color("d5bdab"),"brickw")
				elif front and i%3==0:
					plane(face,x-width*.462,x+width*.462,y+.688,y+1.106,Color("983929"),"enamel",.017)
		if front:
			part(face,Vector3(0,3.334,.171),w+.08,1.173,.272,Color("ae3628"),"cassette")
			part(face,Vector3(0,4.464,.196),w+.209,.145,.422,Color("c14b38"),"metal")
			entry(pos(face,10.43,0,.137),4.384,Color("ad382c"),3,2.073,MILK,true,0.,true)
			porch_marker(face,"ТУКАЯ","34",7.36,2.586)
			barrier(f,-36.4,8.4,19.6,"xbar_black")
			barrier(f,12.8,36.6,19.6,"xbar_black")
		if w>11.:
			for s: float in [-1.,1.]:downpipe(face,s*(w*.5-.19),high)
	t.poly_hip(poly,b.y+high,Color(b.roof),b.rect)
	for i in 4:
		var x := -29.8+i*18.6
		add_part("ventilator",pos(f,x,high+2.55,3.56).scaled_local(Vector3(1.626,.836,1.275)))

func _t_timber(b: Dictionary) -> void:
	# The short return facing the boulevard has a steep turquoise
	# gable and a distinct row of small windows in a reddish wood wall.
	var f := block_frame(b)
	var poly := outline(b)
	var tint := Color("a55339")
	var metal := Color(b.roof)
	t.block(poly)
	var high := 3.716
	for edge: Array in elevations(poly,b.y):
		var face: Transform3D = edge[0]
		var w: float = edge[1]
		var local := f.affine_inverse()*face
		var main := local.origin.z>7.23
		var forward := local.basis.z.z>.96
		watertable(face,w,.425,Color("6c4a3c"))
		plane(face,-w*.5,w*.5,.425,high,tint,"wood")
		for i in 16:
			part(face,Vector3(0,.492+i*.196,.049),w+.082,.149,.124,tint.lightened(.018*(i%3)),"wood")
		for s: float in [-1.,1.]:
			part(face,Vector3(s*(w*.5-.067),.437,.052),.246,high-.418,.246,Color("582d25"),"wood")
		if main:
			entry(pos(face,.02,0,.114),2.511,metal,2,1.213,Color("513429"),false,0.,false,1.28)
			porch_marker(face,"ЛЕНИНГРАДСКАЯ","38А",1.56,2.294,.211)
		elif w>4.756:
			var n := maxi(2,roundi(w/2.677))
			for j in n:
				var a := pos(face,w*((j+.5)/n-.5),1.481,.166)
				window(a,1.079,1.33,2,.878,IVORY)
				for s: float in [-1.,1.]:
					part(a,Vector3(s*.667,-.109,.012),.187,1.552,.126,Color("247774"),"wood")
				part(a,Vector3(0,1.329,.046),1.691,.181,.171,IVORY,"wood")
				part(a,Vector3(0,-.139,.043),1.633,.131,.156,Color("347573"),"wood")
		if forward:downpipe(face,w*.5-.272,high)
	roof(pos(f,0.,0,-4.032),18.391,6.949,high,2.93,metal,false,tint,.371)
	roof(pos(f,-2.433,0,3.256,PI*.5),8.888,5.646,high,3.021,metal,false,tint,.438)
	for x: float in [-6.796,3.06,6.323]:
		dormer(pos(f,x,0,-.462),high+.557,1.466,1.168,metal)
	var apex := pos(f,-2.433,high,8.161)
	pediment(apex,5.904,3.082,1.057,tint,metal)
	vent(pos(apex,0,.834,.097),.651,.756)
	barrier(f,-12.1,-3.15,15.92,"xbar_black")
	barrier(f,2.43,12.46,15.92,"xbar_black")

func _t_huts(b: Dictionary) -> void:
	var key: String = b.ks
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	var e := frame_at(f,w,d,0)
	var metal := Color(b.roof)
	rect(f,w,d)
	if key=="l75a":
		part(f,Vector3(0,-2.079,0),w,2.291,d,Color("79716b"),"stone")
		part(f,Vector3(0,.179,0),w,2.752,d,Color("b8ad96"),"sov_folded")
		part(e,Vector3(0,.19,.148),2.327,2.558,.366,Color("bd6842"),"cassette")
		flight(pos(e,0,0,.211),2.713,1.037,1,.131,CONCRETE,false)
		doors(pos(e,0,.131,.341),1.158,2.241,1,IVORY,.619,1.953)
		part(e,Vector3(0,2.63,.068),w+.443,.661,.284,Color("264990"),"enamel")
		part(e,Vector3(0,2.569,.234),w+.621,.123,.414,Color("335c9f"),"metal")
		for s: float in [-1.,1.]:
			window(pos(e,1.532*s,.923,.059),.834,1.067,1,.095,IVORY)
			var side := frame_at(f,w,d,2 if s<0. else 3)
			for i in 2:
				window(pos(side,(i-.5)*2.918,.844,.062),2.241,1.218,2,.987,MILK)
		roof(f,w,d,2.927,.469,metal)
		_t_boundary(f,[[-9.21,6.34],[-2.15,6.34]],"t_park")
		_t_boundary(f,[[2.15,6.34],[9.21,6.34]],"t_park")
		return
	var tint := Color("b8a892") if key=="t26a" else Color("ae9480")
	part(f,Vector3(0,-1.89,0),w,2.237,d,Color("77695e"),"stone")
	part(f,Vector3(0,.285,0),w,2.894,d,tint,"brickw")
	var n := 6 if key=="t26a" else 4
	for j in n:
		var x := w*((j+.5)/n-.5)
		var size := w/n-.354
		var a := pos(e,x,.08,.048)
		part(a,Vector3.ZERO,size,2.672,.117,GRAPHITE,"enamel")
		for s: float in [-1.,1.]:
			var u := s*size*.247
			var c := [Color("705149"),Color("5a6468"),Color("486156"),Color("786964")][j%4] as Color
			part(a,Vector3(u,.061,.092),size*.481,2.55,.123,c,"sov_folded")
			for h: float in [.473,2.051]:
				part(a,Vector3(u,h,.167),size*.456,.084,.056,c.darkened(.177),"metal")
		add_part("latch",pos(a,-.08,.287,.178).scaled_local(Vector3(.776,.803,1.)))
	roof(f,w,d,3.156,.386,metal,false,tint,.269)
	porch_marker(e,"ТУКАЯ",_t_number(key),w*.5-1.228,2.749,.226)
