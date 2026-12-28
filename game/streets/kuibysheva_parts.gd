extends "res://game/commercial.gd"
## Shared forms and joinery, in facade coordinates. +X runs to the right,
## +Z projects outwards. All sizes are metres at the masonry face.

const MILK := Color("deded6")
const IVORY := Color("efebe1")
const GRAPHITE := Color("3b4146")
const SILVER := Color("a6acaf")
const PEWTER := Color("767d80")
const TAUPE := Color("878075")
const COPING := Color("7d878e")
const GAS := Color("cda346")
const BLUE := Color("375b9e")
const INDIGO := Color("284b90")
const VERMILION := Color("a13d31")
const CLAY := Color("995f49")
const PUTTY := Color("beb9ae")
const RIDGE := Color("8a8b8b")
const LEAF := Color("346b55")
const SMOKE := Color("262c32")
const CONCRETE := Color("ada79b")
const CEMENT := Color("a5a197")
const FLAT_H := 2.88

var groups := {}
var foliage := []
var last_lime := -1
const Pollard := preload("res://game/streets/pollard.gd")
var model_sites := {}
var panel_width := 3.08
var wear := RandomNumberGenerator.new()

func start() -> void:
	materials(1979)
	t.wallmat("ks_bark","bark_brown_02",1.49,.18,.363,.832,.0,1.22)
	var precast := ShaderMaterial.new()
	precast.shader = preload("res://game/sh/kuibysheva_panels.gdshader")
	precast.set_shader_parameter("cement",preload("res://tex/concrete_wall_006_d.jpg"))
	precast.set_shader_parameter("pores",preload("res://tex/concrete_wall_006_n.jpg"))
	precast.set_shader_parameter("surface_depth",preload("res://tex/concrete_wall_006_h.jpg"))
	t.world.feed(precast)
	t.mats.ks_precast = precast
	var smoke := ShaderMaterial.new()
	smoke.shader = preload("res://game/sh/kuibysheva_shelter.gdshader")
	t.world.feed(smoke)
	t.mats.ks_smoke = smoke
	for b: Dictionary in t.d.houses:
		if b.has("ks"):
			model_sites[b.ks] = b

func finish() -> void:
	for key: String in groups:
		var dist := 208.
		var shadow := true
		if key.begins_with("pollard"):dist = 228.
		match key:
			"window3","window2","service","grille","cable","potted":
				dist = 134.
				shadow = false
			"closed","vinyl","aluminium","open","slab","bal_top","rail_full":
				dist = 292.
			"branch","crown":
				dist = 228.
			"flue","ventilator","ac_cage":dist = 247.
		t.many(t.shape(_prototype.bind(key)),groups[key],[],dist,shadow)
	t.many(t.hedge,foliage,[],182.)

func add_part(key: String,f: Transform3D) -> void:
	groups.get_or_add(key,[]).append(f)

func block_frame(b: Dictionary) -> Transform3D:
	var r: Array = b.ks_frame
	return Transform3D(Basis(U,-r[4]),Vector3(r[0],b.y,r[1]))

func outline(b: Dictionary) -> PackedVector2Array:
	var poly := PackedVector2Array()
	if b.poly.is_empty():
		var f := block_frame(b)
		var r: Array = b.ks_frame
		for p: Vector2 in [Vector2(-1,1),Vector2(1,1),Vector2(1,-1),Vector2(-1,-1)]:
			poly.append(Town.v2(f*Vector3(p.x*r[2]*.5,0,p.y*r[3]*.5)))
	else:
		for q: Array in b.poly:
			poly.append(Vector2(q[0],q[1]))
	if not Geometry2D.is_polygon_clockwise(poly):
		poly.reverse()
	return poly

func elevations(poly: PackedVector2Array,y: float) -> Array:
	var result := []
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i+1)%poly.size()]
		var mid := (a+b)*.5
		var along := a.direction_to(b)
		if a.distance_to(b)<.04:continue
		var right := Vector3(along.x,0,along.y)
		result.append([Transform3D(Basis(right,U,right.cross(U)),Vector3(mid.x,y,mid.y)),a.distance_to(b)])
	return result

func frame_at(f: Transform3D,w: float,d: float,j: int) -> Transform3D:
	match j:
		0:return pos(f,0,0,d*.5)
		1:return pos(f,0,0,-d*.5,PI)
		2:return pos(f,-w*.5,0,0,-PI*.5)
		_:return pos(f,w*.5,0,0,PI*.5)

func ground_frame(f: Transform3D,x: float,z: float) -> Transform3D:
	var p := pos(f,x,0,z)
	p.origin = t.gy(p.origin.x,p.origin.z)
	return p

func plane(f: Transform3D,x0: float,x1: float,y0: float,y1: float,c: Color,mat := "plaster",z := 0.) -> void:
	if t.restoring or x1-x0<.0005 or y1-y0<.0005:return
	var uv := Rect2(x0,-y1,x1-x0,y1-y0)
	if mat=="ks_precast":
		uv = Rect2(x0/panel_width,-(y1-.79)/FLAT_H,(x1-x0)/panel_width,(y1-y0)/FLAT_H)
	t.quad(mat,f*Vector3(x0,y0,z),f*Vector3(x1,y0,z),f*Vector3(x1,y1,z),f*Vector3(x0,y1,z),c,uv)

func watertable(f: Transform3D,w: float,h: float,c: Color,mat := "stone") -> void:
	part(f,Vector3(0,-3.19,.017),w+.062,3.19+h,.084,c,mat)
	part(f,Vector3(0,h-.046,.062),w+.119,.061,.118,c.lightened(.158),"stone")

func porch_marker(f: Transform3D,street: String,num: String,x: float,y: float,z := .09) -> void:
	var a := pos(f,x,y,z)
	var w := .93 if street.length()<9 else 1.24
	part(a,Vector3.ZERO,w+.555,.42,.054,IVORY,"enamel")
	part(a,Vector3(-.25,.028,.029),w,.36,.025,Color("284867"),"enamel")
	part(a,Vector3(w*.5+.011,.028,.031),.431,.36,.026,Color("315773"),"enamel")
	letters(street,pos(a,-.25,.209,.054),w*.89,.133,IVORY,.008)
	letters(num,pos(a,w*.5+.011,.208,.056),minf(.355,.151*num.length()),.213,IVORY,.009)

func glass(f: Transform3D,w: float,h: float,type := 1.) -> void:
	var r := f.basis.x*(w*.5)
	var a := f.origin-r
	var b := f.origin+r
	var c := Color((dice.randi_range(0,8)+.5)/9.,dice.randf(),dice.randf(),type)
	t.quad("rooms",a,b,b+f.basis.y*h,a+f.basis.y*h,c,Rect2(0,0,1,1))

func screen_glass(f: Transform3D,w: float,h: float) -> void:
	var a := f.origin-f.basis.x*(w*.5)
	var b := a+f.basis.x*w
	t.quad("ks_smoke",a,b,b+U*h,a+U*h,IVORY,Rect2(0,0,w,h))

func cobalt_pane(f: Transform3D,w: float,h: float,n: int,tint: Color) -> void:
	var a := f.origin-f.basis.x*(w*.5)
	var b := a+f.basis.x*w
	t.quad("ks_cobalt",a,b,b+U*h,a+U*h,IVORY,Rect2(0,0,n,1.))
	for k in n+1:
		part(f,Vector3(w*(float(k)/n-.5),0,.028),.071,h+.048,.083,tint,"enamel")
	for y in [.0,h]:
		part(f,Vector3(0,y,.041),w+.095,.066,.094,tint,"enamel")

func reveal(f: Transform3D,w: float,h: float,depth: float,c: Color) -> void:
	# Splayed painted reveals. The sill stays outside the recessed glass.
	var r := f.basis.x*(w*.5)
	var a := f.origin-r
	var b := f.origin+r
	var q := -f.basis.z*depth
	var k := U*h
	t.quad("paint",a,a+q,a+q+k,a+k,c,Rect2(0,0,depth,h))
	t.quad("paint",b+q,b,b+k,b+q+k,c,Rect2(0,0,depth,h))
	t.quad("paint",a+k+q,b+k+q,b+k,a+k,c.darkened(.112),Rect2(0,0,w,depth))
	t.quad("enamel",a,b,b+q,a+q,MILK,Rect2(0,0,w,depth))

func opening(f: Transform3D,left: float,right: float,bottom: float,top: float,
		u: float,sill: float,w: float,h: float,c: Color,mat: String,kind := 0) -> void:
	# The wall is cut at the rebate. Keep UV in facade space across the cuts.
	var l := u-w*.5
	var r := u+w*.5
	plane(f,left,l,bottom,top,c,mat)
	plane(f,r,right,bottom,top,c,mat)
	plane(f,l,r,bottom,sill,c,mat)
	plane(f,l,r,sill+h,top,c,mat)
	var face := pos(f,u,sill,0)
	var depth := .109 if kind!=3 else .155
	reveal(face,w,h,depth,c.lightened(.14))
	var inset := pos(face,0,0,-depth)
	if kind==2:
		glass(inset,w,h)
		add_part("window3",inset.scaled_local(Vector3(w/2.115,h/1.49,1)))
	elif kind==3:
		window(inset,w,h,3,h*.72,MILK)
	else:
		t.blocks.room(inset,w,h,kind==1)

func sill_shadow(f: Transform3D,w: float,h: float) -> void:
	plane(f,-w*.5-.065,w*.5+.065,-.059,h+.065,GRAPHITE,"stone",.006)
	t.blocks.room(pos(f,0,0,.032),w,h,h>1.8)

func gas_pipe(f: Transform3D,w: float,y: float,source := 0) -> void:
	var left := f*Vector3(-w*.5,y,.167)
	var right := f*Vector3(w*.5,y,.167)
	rod(left,right,.039,GAS,"enamel",8,-1,false)
	if source!=0:
		var a := f*Vector3(source*(w*.5-.45),0,.169)
		pipe([a-U*.64,a+U*(y-.18),a+U*y-f.basis.x*(source*.14),
				a+U*y-f.basis.x*(source*.51)],.05,GAS,"enamel",8)
		for height in [.055,.76,y-.231]:
			rod(a+U*height,a+U*(height+.089),.078,COFFEE,"enamel",8)
		part(f,Vector3(source*(w*.5-.45),.811,.237),.204,.064,.036,GAS,"enamel")
	for i in maxi(1,roundi(w/5.77)):
		var x := w*((i+.5)/maxf(1.,roundf(w/5.77))-.5)
		add_part("cable",pos(f,x,y,.169))

func downpipe(f: Transform3D,x: float,h: float) -> void:
	t.blocks.add(5,pos(f,x,.31,.185).scaled_local(Vector3(1.,h-.39,1.)))
	part(f,Vector3(x,h-.41,.19),.227,.252,.237,SILVER,"metal")

func grating(f: Transform3D,u: float,y: float,w := .68,h := .268) -> void:
	add_part("grille",pos(f,u,y,.075).scaled_local(Vector3(w/.68,h/.268,1)))

func _prototype(key: String) -> void:
	var f := Transform3D.IDENTITY
	if key.begins_with("pollard"):
		Pollard.build(self,int(key.trim_prefix("pollard")),"ks_bark",Color("73604c"),Color("dfded2"))
		return
	match key:
		"window3":
			for x in [-1.035,-.353,.353,1.035]:
				part(f,Vector3(x,.0,.028),.064,1.48,.088,IVORY,"enamel")
			for y in [.012,1.429]:
				part(f,Vector3(.0,y,.034),2.139,.073,.088,IVORY,"enamel")
			part(f,Vector3(0,-.045,.082),2.181,.065,.297,MILK,"enamel")
			part(f,Vector3(0,-.083,.217),2.181,.059,.044,ALU,"enamel")
		"grille":
			part(f,Vector3.ZERO,.71,.297,.036,TAUPE,"stone")
			part(f,Vector3(0,.026,.033),.655,.224,.056,SMOKE,"enamel")
			for i in 8:
				part(f,Vector3((i-3.5)*.084,.019,.063),.022,.244,.034,PEWTER,"steel")
			part(f,Vector3(0,.112,.071),.67,.019,.029,PEWTER,"steel")
		"cable":
			part(f,Vector3(0,-.037,-.095),.041,.076,.195,GRAPHITE,"steel")
			ring(Vector3.ZERO,R,.051,.011,GRAPHITE,"steel",7,4)
		"slab","closed","vinyl","aluminium","open","bal_top","rail_full":
			_balcony_piece(key)
		"flue","ventilator":
			var c := CLAY if key=="flue" else CEMENT
			part(f,Vector3.ZERO,.875,1.36,.588,c,"brickw")
			part(f,Vector3(0,1.324,0),.983,.121,.679,PUTTY,"stone")
			part(f,Vector3(0,1.451,0),.786,.228,.529,GRAPHITE,"enamel")
			for i in [-1.,1.]:
				for j in [-1.,1.]:
					part(f,Vector3(.395*i,1.414,.255*j),.063,.292,.061,ALU,"steel")
			part(f,Vector3(0,1.687,0),1.043,.071,.73,COPING,"metal")
		"service":
			part(f,Vector3.ZERO,.41,.62,.148,Color("757b71"),"enamel")
			part(f,Vector3(0,.062,.079),.324,.494,.048,Color("8b8e82"),"enamel")
			for j in 3:
				part(f,Vector3(0,.39+j*.048,.11),.189,.016,.024,GRAPHITE)
			part(f,Vector3(.12,.22,.123),.038,.052,.025,SLATE,"steel")
		"barrier","xbar","xbar_zinc","ribbon","iron":
			_barrier_piece(key)
		"potted":
			lathe(f,[Vector2(.16,0),Vector2(.16,.075),Vector2(.112,.128),
					Vector2(.19,.198),Vector2(.415,.421),Vector2(.427,.495),
					Vector2(.364,.507),Vector2(.323,.38),Vector2(0,.38)],CONCRETE,"stone",12)
		_:
			push_error("Missing facade component " + key)

func _balcony_piece(key: String) -> void:
	var f := Transform3D.IDENTITY
	if key=="slab":
		part(f,Vector3(0,-.139,.547),3.39,.161,1.31,CONCRETE,"stone")
		part(f,Vector3(0,-.148,1.15),3.423,.159,.124,PUTTY,"stone")
		return
	if key=="bal_top":
		part(f.rotated_local(R,.052),Vector3(0,.033,.585),3.471,.079,1.357,COPING,"metal")
		part(f,Vector3(0,-.062,1.235),3.47,.117,.077,SILVER,"enamel")
		return
	if key in ["open","rail_full"]:
		var iron := GRAPHITE if key=="open" else Color("554442")
		for s: float in [-1.,1.]:
			var edge := pos(f,s*1.564,0,.549)
			for j in 6:
				part(edge,Vector3(0,.022,(j-2.5)*.216),.024,1.034,.022,iron,"enamel")
			part(edge,Vector3(0,1.019,0),.076,.066,1.136,iron,"enamel")
			part(edge,Vector3(0,.184,0),.043,.044,1.099,iron,"enamel")
		for j in 19:
			var x := (j-9)*.171
			part(f,Vector3(x,.022,1.099),.031,1.024,.029,iron,"enamel")
			if key=="rail_full" and j%2==1:
				part(f,Vector3(x,.473,1.112),.087,.168,.055,BRASS,"steel")
		for y: float in [.19,.838,1.029]:
			part(f,Vector3(0,y,1.099),3.191,.061,.071,iron,"enamel")
		return
	var c := IVORY if key=="closed" else (Color("675849") if key=="vinyl" else PEWTER)
	for s: float in [-1.,1.]:
		part(f,Vector3(s*1.601,.063,1.104),.075,2.638,.092,c,"enamel")
		part(f,Vector3(s*1.6,.167,.053),.069,2.502,.083,c,"enamel")
		part(f,Vector3(s*1.619,1.007,.59),.051,1.688,.056,c,"enamel")
		for y in [.065,1.003,2.664]:
			part(f,Vector3(s*1.619,y,.552),.075,.076,1.142,c,"enamel")
		if key!="closed":
			part(f,Vector3(s*1.627,2.208,.55),.054,.051,1.119,c,"enamel")
	for i in (3 if key=="closed" else 4):
		var x := (i-1)*.79 if key=="closed" else (i-1.5)*.633
		part(f,Vector3(x,1.027,1.122),.066 if key=="closed" else .042,1.677,.078,c,"enamel")
	for y in [1.01,2.633]:
		part(f,Vector3(0,y,1.143),3.269,.081,.099,c,"enamel")
	if key!="closed":
		part(f,Vector3(0,2.208,1.138),3.22,.058,.081,c,"enamel")
	part(f,Vector3(0,.969,1.184),3.273,.055,.162,c,"enamel")
	part(f,Vector3(0,.044,1.135),3.32,.066,.094,c,"enamel")

func balcony(f: Transform3D,w: float,colour: Color,kind: String,last: bool,d := 1.,rise := FLAT_H) -> void:
	var shell := f.scaled_local(Vector3(w/3.28,rise/FLAT_H,d))
	add_part("slab",shell)
	add_part(kind,shell)
	if kind in ["open","rail_full"]:return
	if last:add_part("bal_top",pos(shell,0,2.705,0))
	plane(shell,-1.62,1.62,.077,1.034,colour,"metal",1.109)
	for side: int in [-1,1]:
		var edge := pos(shell,side*1.605,.072,.568,side*PI*.5)
		plane(edge,-.567,.567,0,.977,colour.darkened(.029),"metal")
		glass(pos(edge,0,.967,.001),1.097,1.646)
	# Reuse one interior across each paired bay. Keep the end pane separate.
	var origin := shell*Vector3(0,1.04,1.099)
	var along := shell.basis.x*1.599
	var height := shell.basis.y*1.657
	for i in 2:
		var a := origin+along*(i-1.)
		var b := a+along
		var tint := Color((dice.randi_range(0,8)+.5)/9.,dice.randf(),dice.randf())
		t.quad("rooms",a,b,b+height,a+height,tint,Rect2(0,0,1,1))

func _barrier_piece(key: String) -> void:
	var f := Transform3D.IDENTITY
	var tint := MILK if key=="xbar" else Color("a3a8a6") if key=="xbar_zinc" else (Color("28547b") if key=="ribbon" else GRAPHITE)
	var h := 1.65 if key=="ribbon" else (.57 if key=="barrier" else .914)
	for sign_: float in [-1.,1.]:
		var x := .969*sign_
		part(f,Vector3(x,-.173,0),.064,h+.239,.064,tint,"enamel")
		if key=="ribbon":
			ball(Vector3(x,h+.083,0),Vector3(.089,.146,.089),tint,"enamel",8)
	for y in [.18,h-.04]:
		part(f,Vector3(0,y,0),1.95,.047,.046,tint,"enamel")
	match key:
		"xbar","xbar_zinc":
			for s: float in [-1.,1.]:
				rod(Vector3(-.924,.531-s*.333,.0),Vector3(.924,.531+s*.333,.0),.018,tint,"enamel",6,-1,false)
		"ribbon":
			for i in 5:
				var x := (i-2)*.37
				part(f,Vector3(x,.18,0),.023,h-.18,.024,tint,"enamel")
				for j in 2:
					for s: float in [-1.,1.]:
						var p := Vector3(x+.071*s,.443+j*.762,0)
						ring(p,B,.073,.012,tint,"enamel",9,4)
						rod(p+U*.072,p+Vector3(s*.078,.206,0),.013,tint,"enamel",5,-1,false)
			for s: float in [-1.,1.]:
				pipe([Vector3(s*.92,.309,0),Vector3(0,.968,0),Vector3(s*.92,1.516,0)],.017,tint,"enamel",6)
				pipe([Vector3(s*.92,.968,0),Vector3(0,.309,0),Vector3(-s*.92,.968,0)],.014,tint,"enamel",6)
		_:
			for i in (12 if key=="barrier" else 9):
				var count := 12 if key=="barrier" else 9
				var x := (float(i)+.5)/count*1.913-.9565
				part(f,Vector3(x,.124,0),.023,h-.115,.021,tint,"enamel")

func barrier(f: Transform3D,u0: float,u1: float,v: float,key := "xbar") -> void:
	var n := maxi(1,roundi(absf(u1-u0)/2.018))
	for i in n:
		var a := ground_frame(f,lerpf(u0,u1,float(i)/n),v).origin
		var b := ground_frame(f,lerpf(u0,u1,float(i+1)/n),v).origin
		var x := a.direction_to(b)
		var z := x.cross(U).normalized()
		var tr := Transform3D(Basis(x,z.cross(x),z),(a+b)*.5)
		add_part(key,tr.scaled_local(Vector3(a.distance_to(b)/2.,1.,1.)))
		t.rail(Town.v2(a),Town.v2(b),minf(a.y,b.y)-.23,maxf(a.y,b.y)+(1.78 if key=="ribbon" else .93))

func pollards(b: Dictionary) -> void:
	for q: Array in b.get("ks_limes",[]):
		var p := t.gy(q[0],q[1])
		var scale_ := wear.randf_range(.876,1.124)
		var tr := Transform3D(Basis(U,wear.randf_range(-PI,PI)),p).scaled_local(Vector3(scale_,scale_*(.94+.12*absf(sin(q[0]*3.1+q[1]))),scale_))
		# Next trees of a row are never of the same kind.
		var kind := posmod(hash(Vector2i(roundi(q[0]*7.),roundi(q[1]*7.))),Pollard.KINDS)
		if kind==last_lime:kind=(kind+1)%Pollard.KINDS
		last_lime = kind
		add_part("pollard%d"%kind,tr)
		obstacle(p,.183,7)
		var heads := Pollard.crowns(kind)
		var sizes := [wear.randf_range(.96,1.3),wear.randf_range(.96,1.3),wear.randf_range(.96,1.3),wear.randf_range(.96,1.3)]
		for i in heads.size():
			var size: float = sizes[i%4]*heads[i][1]
			var growth := tr.translated_local(heads[i][0]-U*.12).rotated_local(U,i*1.949+q[0])
			foliage.append(growth.scaled_local(Vector3(size,size*1.28,size)))
			foliage.append(growth.translated_local(Vector3(.321,.317,.123)*heads[i][1]).scaled_local(Vector3(.78,1.11,.96)*heads[i][1]))

func plant(f: Transform3D,x: float,z: float,w: float,h: float) -> void:
	var base := ground_frame(f,x,z)
	foliage.append(base.rotated_local(U,wear.randf()*TAU).scaled_local(Vector3(w,h,w*.874)))

func pot(f: Transform3D,x: float,z: float) -> void:
	var base := ground_frame(f,x,z)
	add_part("potted",base)
	obstacle(base.origin,.272,7)
	foliage.append(pos(base,0,.379,0).scaled_local(Vector3(.74,.481,.67)))

func roof(f: Transform3D,w: float,d: float,h: float,rise: float,colour: Color,hip := true,
		wall := MILK,eave := .391) -> void:
	var hx := w*.5+eave
	var hz := d*.5+eave
	var ridge := maxf(hx-hz*.864,.33) if hip else hx
	var slope := hypot2(hz,rise)
	var r := pos(f,0,h,0)
	for s: float in [-1.,1.]:
		var a := r*Vector3(-s*hx,0,s*hz)
		var b := r*Vector3(s*hx,0,s*hz)
		var c := r*Vector3(s*ridge,rise,0)
		var e := r*Vector3(-s*ridge,rise,0)
		var j := r*Vector3(s*hx,0,-s*hz)
		t.quad("metal",a,b,c,e,colour,Rect2(0,0,hx*2,slope))
		if hip:
			t.quad("metal",b,j,c,c,colour,Rect2(0,0,hz*2,slope))
			rod(b,c,.063,colour.lightened(.128),"enamel",6,-1,false)
			rod(j,c,.063,colour.lightened(.128),"enamel",6,-1,false)
		else:
			t.quad("brickw",b,j,c,c,wall,Rect2(0,0,d,rise))
			rod(b,c,.075,colour,"enamel",6)
			rod(j,c,.075,colour,"enamel",6)
		rod(a,b,.071,colour.lightened(.136),"enamel",7,-1,false)
	part(r,Vector3(0,-.107,0),hx*2,.104,hz*2,MILK)
	rod(r*Vector3(-ridge,rise,0),r*Vector3(ridge,rise,0),.089,colour.lightened(.159),"enamel",8)

func hypot2(a: float,b: float) -> float:
	return sqrt(a*a+b*b)

func flat_cap(poly: PackedVector2Array,y: float,colour: Color) -> void:
	var ix := Geometry2D.triangulate_polygon(poly)
	for i in range(0,ix.size(),3):
		var a := Vector3(poly[ix[i]].x,y,poly[ix[i]].y)
		var b := Vector3(poly[ix[i+1]].x,y,poly[ix[i+1]].y)
		var c := Vector3(poly[ix[i+2]].x,y,poly[ix[i+2]].y)
		if (b-a).cross(c-a).y<0.:
			t.quad("stone",a,c,b,b,colour,Rect2(0,0,a.distance_to(c),a.distance_to(b)))
		else:
			t.quad("stone",a,b,c,c,colour,Rect2(0,0,a.distance_to(b),a.distance_to(c)))

func awning(f: Transform3D,width: float,depth: float,h: float,colour: Color,
		posts := false,light := true,thickness := .213) -> void:
	part(f,Vector3(0,h,depth*.5),width,thickness,depth,colour,"metal")
	part(f,Vector3(0,h-.021,depth*.497),width+.047,.058,depth+.045,ALU,"enamel")
	part(f,Vector3(0,h+thickness-.039,depth*.495),width+.081,.062,depth+.073,colour.lightened(.143),"enamel")
	for s: float in [-1.,1.]:
		var x := s*(width*.5-.173)
		if posts:
			var a := f*Vector3(x,-.17,depth-.232)
			var b := f*Vector3(x,h,depth-.232)
			rod(a,b,.063,GRAPHITE,"steel",8)
			obstacle(a,.075,6)
		else:
			rod(f*Vector3(x,h-.63,.059),f*Vector3(x,h-.06,depth*.723),.039,GRAPHITE,"enamel",7)
	if light:entry_light(f,0,h-.061,depth*.544)

func side_ramp(f: Transform3D,side: int,start_x: float,length_: float,
		d: float,height: float,colour: Color,metal := SILVER) -> void:
	# A shallow inclined landing. Walk collision follows the rise in small
	# increments, including the junction with the main flight.
	var width := minf(1.37,d-.16)
	var center := start_x+side*length_*.5
	var mid := d*.5
	var delta := ground_frame(f,start_x+side*length_,mid).origin.y-f.origin.y+.028
	var rise := height-delta
	var length3 := hypot2(length_,rise)
	var surface := pos(f,center,delta+rise*.5,mid).rotated_local(B,-side*atan2(rise,length_))
	part(surface,Vector3(0,-.152,0),length3,.157,width,colour,"stone")
	for i in maxi(1,ceili(length_/.34)):
		var n := maxi(1,ceili(length_/.34))
		var t0 := (float(i)+.5)/n
		var point := pos(f,start_x+length_*t0*side,height-t0*rise,mid)
		t.add_deck(point,length_/n+.021,width,point.origin.y+.009)
	for s: int in [-1,1]:
		var z := mid+s*(width*.5-.047)
		var a := f*Vector3(start_x,height,z)
		var b := f*Vector3(start_x+side*length_,delta,z)
		for y: float in [.15,.647,.905]:
			rod(a+U*y,b+U*y,.029 if y>.61 else .016,metal,"steel",7)
		var n := maxi(1,ceili(length_/1.53))
		for j in n+1:
			var p := a.lerp(b,float(j)/n)
			rod(p-U*.009,p+U*.907,.028,metal,"steel",7)
			rod(p-U*.052,p+U*.061,.065,ZINC,"steel",6)
			if s==1:
				var ground := t.gy(p.x,p.z)
				if p.y-ground.y>.09:
					rod(ground-U*.146,p,.057,GRAPHITE,"steel",7)
		t.rail(Town.v2(a),Town.v2(b))

func entry(f: Transform3D,width: float,canopy: Color,steps := 3,depth := 1.65,
		trim := IVORY,glass_doors := true,arm := 0.,post := false,trim_width := 1.93) -> void:
	var rise := steps*.157
	flight(f,width,depth,steps,.157,TAUPE,arm==0. and steps>1)
	if arm!=0.:
		var s := int(signf(arm))
		side_ramp(f,s,s*width*.5,absf(arm),depth,rise,TAUPE)
		var x := -s*(width*.5-.096)
		var a := f*Vector3(x,rise,.148)
		var b := f*Vector3(x,rise,depth+.11)
		var c := f*Vector3(x,.171,depth+steps*.328-.101)
		for p in [a,b,c]:
			rod(p,p+U*.942,.033,SILVER,"steel",7)
		for y: float in [.172,.626,.921]:
			pipe([a+U*y,b+U*y,c+U*y],.03,SILVER,"steel",7)
		t.rail(Town.v2(a),Town.v2(c))
	if glass_doors:
		doors(pos(f,0,rise,.071),trim_width,2.38,2,trim,.32,2.032)
	else:
		part(f,Vector3(0,rise,.051),trim_width,2.263,.187,SMOKE,"enamel")
		part(f,Vector3(0,rise+.047,.179),trim_width-.117,2.151,.095,trim,"enamel")
		part(f,Vector3(-.337,rise+1.062,.236),.053,.312,.107,ALU,"steel")
		part(f,Vector3(.0,rise+1.612,.243),.446,.118,.023,IVORY)
		add_part("service",pos(f,-trim_width*.5-.331,rise+1.11,.156))
	awning(f,width+.448,depth+.288,rise+2.581,canopy,post)
