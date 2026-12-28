extends "res://game/civic.gd"
## Shared masonry and entrance details for civic buildings and street shops.
const CREAM := Color("e2d5bf")
const COCOA := Color("67433a")
const COFFEE := Color("846055")
const ALU := Color("a6b0b0")
const FRAME := Color("ededeb")
const SLATE := Color("3c393a")
const BURGUNDY := Color("762d31")
const PINE := Color("164537")
var dice := RandomNumberGenerator.new()

func materials(seed_value: int) -> void:
	dice.seed = seed_value
	if t.mats.has("cassette"): return
	var sheet := ShaderMaterial.new()
	sheet.shader = preload("res://game/sh/cladding.gdshader")
	t.mats.cassette = sheet
	var glazing := ShaderMaterial.new()
	glazing.shader = preload("res://game/sh/curtain_wall.gdshader")
	glazing.set_shader_parameter("atlas",preload("res://tex/rooms.png"))
	t.mats.glazing = glazing

func pos(f: Transform3D,x: float,y: float,z: float,a := 0.) -> Transform3D:
	return Transform3D(f.basis*Basis(U,a),f*Vector3(x,y,z))

func pane(f: Transform3D, w: float, h: float, kind := 0., style := -1.) -> void:
	var a := f.origin - f.basis.x*(w*.5)
	var b := a + f.basis.x*w
	var c := Color(kind,dice.randf() if style<0. else style,dice.randf())
	t.quad("glazing",a,b,b+U*h,a+U*h,c,Rect2(0,0,1,1))

func window(f: Transform3D,w: float,h: float,divisions: int,bar_h := .0,c := FRAME,style := 0.) -> void:
	part(f,Vector3.ZERO,w+.13,h+.074,.087,SLATE)
	pane(pos(f,0,.048,.057),w,h-.062,style)
	for j in divisions+1:
		part(f,Vector3(w*(float(j)/divisions-.5),0,.074),.06,h+.039,.072,c)
	for y in [0.,h,bar_h]:
		if y==0. and bar_h==0.:continue
		part(f,Vector3(0,y,.085),w+.08,.061,.071,c)
	part(f,Vector3(0,-.038,.112),w+.16,.073,.265,c)

func doors(f: Transform3D,w: float,h: float,n: int,c := FRAME,base := .58,bar := 2.24) -> void:
	# Two pivot doors and a transom under the canopy.
	part(f,Vector3.ZERO,w+.046,h,.08,SLATE)
	pane(pos(f,0,.02,.052),w,h-.04)
	for i in n+1:
		part(f,Vector3(w*(float(i)/n-.5),0,.09),.082,h,.081,c,"enamel")
	for y in [.012,base,bar,h-.077]:
		part(f,Vector3(0,y,.089),w,.072,.076,c)
	if base > .14:part(f,Vector3(0,.067,.074),w-.085,base-.052,.048,c,"enamel")
	for s: int in [-1,1]:
		var a := f*Vector3(.145*s,.883,.133)
		var b := a+U*.445
		pipe([a,a+f.basis.z*.078,b+f.basis.z*.078,b],.021,ALU,"steel",7)
		part(f,Vector3(s*(w*.5-.057),.353,.14),.071,.144,.052,ZINC,"steel")

func ac(f: Transform3D) -> void:
	var p := f*Vector3(-.093,.29,.232)
	part(f,Vector3.ZERO,.855,.57,.422,MARBLE)
	part(f,Vector3(.266,.17,.22),.156,.046,.023,Color("3a7b88"))
	rod(p,p-f.basis.z*.024,.233,SLATE,"enamel",16)
	for j in 4:ring(p,f.basis.z,.232-.051*j,.009,ALU,"steel",14,5)
	for s: int in [-1,1]:
		part(f,Vector3(s*.326,-.068,.022),.06,.062,.524,ZINC,"steel")
		part(f,Vector3(s*.326,-.17,-.193),.065,.184,.078,ZINC,"steel")
		var d := f.basis.x*(.207*s)+U*.119
		rod(p-d,p+d,.01,ALU,"steel",6)

func flight(f: Transform3D,w: float,landing: float,n: int,rise: float,c: Color,railing := true) -> void:
	var d := landing+n*.328
	for i in n:
		var depth := d-i*.328
		var b := pos(f,0,rise*i,depth*.5)
		part(b,-U*(1.55 if i==0 else .03),w,rise-.03+(1.55 if i==0 else .03),depth,c,"stone")
		part(b,U*(rise-.03),w+.035,.03,depth+.045,c.lightened(.226),"stone")
		t.add_deck(b,w+.03,depth+.04,b.origin.y+rise)
	if not railing:return
	for s: int in [-1,1]:
		var x := s*(w*.5-.134)
		var a := f*Vector3(x,n*rise,.264)
		var b := f*Vector3(x,n*rise,landing+.143)
		var c1 := f*Vector3(x,rise,d-.16)
		for p in [a,a.lerp(b,.5),b,c1]:
			rod(p,p+U*.916,.034,ALU,"steel")
			rod(p,p+U*.061,.073,ZINC,"steel")
		for height: float in [.15,.37,.59,.924]:
			var h := U*height
			pipe([a+h,b+h,c1+h],.039 if height>.8 else .017,FRAME,"steel")
		t.rail(Town.v2(a),Town.v2(c1))

func entry_light(f: Transform3D,x: float,y: float,z: float) -> void:
	part(f,Vector3(x,y,z),1.16,.042,.32,CHALK,"lamp")
	t.small_lamp(f*Vector3(x,y-.185,z),.58)

func vent(f: Transform3D,w: float,h: float) -> void:
	part(f,Vector3.ZERO,w,h,w*.66,Color("9e9186"),"brickw")
	part(f,U*h,w+.12,.105,w*.66+.125,CHALK)
	for s: int in [-1,1]:
		for m in [-1,1]:
			part(f,Vector3(s*(w*.5-.05),h,m*(w*.33-.04)),.087,.39,.073,SLATE)
	part(f,U*(h+.353),w+.17,.072,w*.66+.168,SLATE,"metal")

func inscription(f: Transform3D,word: String,w: float,h: float,c: Color) -> void:
	# A dark return catches the shadow even at noon.
	letters(word,pos(f,.017,-.022,.0),w,h,Color("423735"),.028)
	letters(word,pos(f,0,0,.032),w,h,c,.038)
