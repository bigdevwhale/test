extends "res://game/streets/pugachyova.gd"
## Plant "SHIFA" with its gatehouse, the white house at the station, poles and
## the tracks behind Mira. Sources and places: tools/private_mira.py. Heights and
## the pattern of the blue tiles are read from av_s1132n0 and av_s1132p1, the
## house at the station from atmos_pb5_p5, the rest of their walls is estimated.

const MI_LANES := [
	[4.4,[Vector2(211.5,3630),Vector2(237,3700),Vector2(255.5,3768),Vector2(275.8,3832),Vector2(293,3880),Vector2(312.6,3925)]],
	[3.4,[Vector2(97,3833),Vector2(127,3833),Vector2(152,3828),Vector2(180,3833),Vector2(216,3840),Vector2(242,3837),Vector2(262,3836)]],
	[6.4,[Vector2(157,3751.5),Vector2(163,3730),Vector2(165,3700),Vector2(166,3674)]],
]
const MI_BEIGE := Color("cdb88d")
const MI_TILE := [Color("cdb88d"),Color("7ba6b8"),Color("4d7fb0"),Color("36589a")]


func finish() -> void:
	for q: Array in MI_LANES:gravel(q[1],q[0])
	_mi_plant()
	_mi_gatehouse()
	_mi_gate()
	_mi_white_house()
	_mi_garages()
	_mi_poles()
	for q: Array in [[133.,3640.6],[126.2,3674.4],[119.3,3708.1],[111.6,3748.4],[105.6,3775.2],[98.8,3808.4]]:_mi_lamp(q[0],q[1])
	super.finish()


func _mi_frame(x: float,z: float,a: float) -> Transform3D:
	return Transform3D(Basis(U,-a),t.gy(x,z))


func _mi_skin() -> String:
	if not t.mats.has("ch_tile"):
		var tile := ShaderMaterial.new()
		tile.shader = load("res://game/sh/cladding.gdshader")
		tile.set_shader_parameter("pitch",Vector2(.76,.73))
		tile.set_shader_parameter("joint_tone",.24)
		tile.set_shader_parameter("seam",.026)
		t.mats.ch_tile = tile
	return "ch_tile"


func _mi_face(e: Transform3D,x0: float,x1: float,y0: float,y1: float,c: Color,mat: String,z := 0.) -> void:
	t.quad(mat,e*Vector3(x0,y0,z),e*Vector3(x1,y0,z),e*Vector3(x1,y1,z),e*Vector3(x0,y1,z),c,Rect2(x0,y0,x1-x0,y1-y0))


# Tone of one tile: 0 sand, 1 pale blue, 2 blue, 3 dark blue. u is metres from
# the left end of the 37.6 m front, y metres above the ground.
func _mi_tone(u: float,y: float) -> int:
	var jag := .55*sin(floorf(y/.36)*2.7)+.35*sin(floorf(y/.36)*5.1)
	var r := 37.6-u
	if y<.95+.12*sin(u*1.7):return 3 if y<.5 else 2
	if u<5.4-(y-.9)*1.5+jag and y<4.6:return 3 if fposmod(sin(floorf(u/.6)*7.1+floorf(y/.36)*3.7)*9.,1.)<.55 else 2
	if u<11.2-(y-1.)*1.62+jag and y<7.:return 1 if y>2.4+.2*jag or u>7.4 else 2
	if u<1.2+.5*jag and y<10.:return 1
	if y<1.6+.2*jag and u>10.:return 2 if u<24. else 1
	if y<3.2+.25*jag and u>17.6 and u<20.6:return 1
	if y<3.5+.25*jag and u>21.9 and u<25.4:return 1
	if y<3.7 and r<6.6+jag:return 1
	if y<4.7+.3*jag and r<.9:return 1
	var slant := u-(18.1+(10.-y)*.75)
	if y>6.9 and slant>-.4+.4*jag and slant<1.7+.4*jag:return 2 if slant<1.1 else 1
	return 0


func _mi_pattern(e: Transform3D,w: float,h: float,skin: String) -> void:
	var rows := ceili(h/.36)
	var n := roundi(w/.6)
	for j in rows:
		var y0 := j*.36
		var y1 := minf(h,y0+.36)
		var start := 0
		var tone := _mi_tone(.3,y0+.18)
		for i in range(1,n+1):
			var k := _mi_tone((i+.5)*w/n*37.6/w,y0+.18) if i<n else -1
			if k==tone:continue
			_mi_face(e,-w*.5+start*w/n,-w*.5+i*w/n,y0,y1,MI_TILE[tone],skin)
			start = i
			tone = k


func _mi_plant() -> void:
	var f := _mi_frame(174.9,3517.2,.174)
	rect(f,37.2,81.)
	rect(pos(f,10.6,0,41.9),4.4,3.)
	if t.restoring:return
	var skin := _mi_skin()
	var blue := Color("2f4fa8")
	# Hall behind, pale sheets, a little lower than the front.
	part(f,Vector3(0,-.6,-4.6),37.,9.2,71.6,Color("a9b8bc"),"siding_wall")
	part(f,Vector3(0,8.6,-4.6),37.4,.32,72.,Color("5b6468"),"enamel")
	part(f,Vector3(19.4,-.4,29.),2.6,9.9,3.4,Color("304f96"),"siding_wall")
	# Front block, 9.2 m deep.
	var h := 9.9
	var g := pos(f,0,0,35.9)
	part(g,Vector3(0,-.7,-.06),37.1,.75,9.1,Color("36589a"),"plaster")
	var e := pos(g,0,0,4.6)
	_mi_pattern(e,37.2,h,skin)
	for s: float in [-1.,1.]:
		var q := pos(g,18.6*s,0,0,PI*.5*s)
		_mi_face(q,-4.6,4.6,0.,1.4,MI_TILE[2],skin)
		_mi_face(q,-4.6,4.6,1.4,3.,MI_TILE[1],skin)
		_mi_face(q,-4.6,4.6,3.,h,MI_BEIGE,skin)
		for y: float in [4.2,7.2]:window(pos(q,1.6*s,y,.03),1.15,1.5,2)
	part(g,Vector3(0,h,0),37.6,.42,9.6,blue,"enamel")
	_mi_face(pos(g,0,0,-4.6,PI),-18.6,18.6,8.,h,MI_BEIGE,skin)
	var columns := [-16.7,-13.3,-6.1,-2.9,.4,3.5,6.4,9.4,15.,17.4]
	for u: float in columns:
		for y: float in [4.15,7.15]:window(pos(e,u,y,.03),1.1,1.5,2)
	for q: Array in [[-9.75,6.15],[-9.65,2.95],[12.35,6.1]]:window(pos(e,q[0],q[1],.03),1.5,.85,2)
	for u: float in [-6.3,-3.1,.3,3.3,6.2]:window(pos(e,u,1.55,.03),2.2,.85,3)
	for q: Array in [[14.9,1.5],[17.35,1.3]]:window(pos(e,q[0],1.6,.03),q[1],.85,2)
	# Porch with a solid left cheek.
	var p := pos(e,10.55,0,0)
	part(p,Vector3(0,-.4,1.5),4.4,.62,3.,Color("a9a79f"),"stone")
	part(p,Vector3(0,3.35,1.5),4.7,.75,3.2,Color("2f3fb4"),"enamel")
	part(p,Vector3(-1.8,.2,1.5),.8,3.2,2.9,Color("2f3fb4"),"enamel")
	part(p,Vector3(2.05,.2,2.8),.24,3.2,.24,Color("2f3fb4"),"enamel")
	letters("SHIFA",pos(p,.2,3.72,3.12),2.2,.3,Color("d8dce6"),.02)
	doors(pos(p,.3,.24,.06),1.8,2.3,2)
	# Name on a frame above the roof.
	var r := pos(e,-9.8,h+.42,-1.2)
	for s: float in [-1.,1.]:part(r,Vector3(1.75*s,0,0),.5,1.1,.3,blue,"enamel")
	part(r,Vector3(0,1.02,0),4.4,.36,.36,blue,"enamel")
	part(r,Vector3(0,.12,-.05),3.1,.8,.08,Color("dfe6e8"),"enamel")
	letters("SHIFA",pos(r,0,2.05,.05),4.4,1.1,Color("74566c"),.08)
	# Outside stair down to the cellar at the left corner.
	rod(e*Vector3(-18.7,3.2,.5),e*Vector3(-15.6,.5,.5),.09,blue,"enamel",5)
	rod(e*Vector3(-18.7,2.1,.5),e*Vector3(-16.6,.3,.5),.06,blue,"enamel",5)
	# White edging of the lawns.
	for q: Array in [[149.,3556.6,170.,3560.4],[170.,3560.4,169.4,3567.4],[169.4,3567.4,148.6,3563.6],[177.,3561.8,191.,3564.6],[177.,3561.8,175.8,3568.8],[175.8,3568.8,190.,3571.6],[190.,3571.6,191.,3564.6],[147.4,3577.,167.4,3581.],[172.2,3582.,194.,3587.6]]:_mi_edge(Vector2(q[0],q[1]),Vector2(q[2],q[3]))


func _mi_edge(a: Vector2,b: Vector2) -> void:
	var n := maxi(1,ceili(a.distance_to(b)/5.))
	for i in n:
		var p := a.lerp(b,(i+.5)/n)
		part(_mi_frame(p.x,p.y,(b-a).angle()),Vector3(0,-.1,0),a.distance_to(b)/n+.02,.24,.16,Color("dfe1dc"),"stone")


func _mi_gatehouse() -> void:
	var f := _mi_frame(139.8,3567.,.174)
	rect(f,14.,8.)
	if t.restoring:return
	var skin := _mi_skin()
	var h := 3.3
	var blue := Color("2a48b8")
	for i in 4:
		var w := 14. if i%2==0 else 8.
		var q := pos(f,0,0,0,i*PI*.5)
		q = pos(q,0,0,4. if i%2==0 else 7.)
		_mi_face(q,-w*.5,w*.5,-.6,.7,MI_TILE[2],skin)
		_mi_face(q,-w*.5,w*.5,.7,1.42,MI_TILE[1],skin)
		_mi_face(q,-w*.5,w*.5,1.42,h,MI_BEIGE,skin)
	var e := pos(f,0,0,4.)
	for u: float in [6.5,5.9]:_mi_face(e,u-.3,u+.3,1.4,2.8 if u>6. else 2.1,MI_TILE[2 if u>6. else 1],skin,.012)
	roof(f,14.,8.,h,1.85,blue,true,MI_BEIGE,.55)
	for u: float in [-3.4,.9]:window(pos(e,u,1.1,.03),1.7,1.35,3)
	for u: float in [-6.1,4.8]:
		part(e,Vector3(u,.12,.03),1.05,2.15,.08,Color("2440a8"),"enamel")
		part(e,Vector3(u,-.3,.7),1.5,.42,1.4,Color("4a5f8c"),"stone")
	for s: float in [-.7,.7]:rod(e*Vector3(4.8+s,.1,1.35),e*Vector3(4.8+s,1.05,1.35),.025,Color("2f4fa8"),"enamel",5)
	rod(e*Vector3(4.1,1.05,1.35),e*Vector3(5.5,1.05,1.35),.025,Color("2f4fa8"),"enamel",5)


# Sliding leaf and a white beam over the drive beside the gatehouse.
func _mi_gate() -> void:
	t.rail(Vector2(123.4,3565.),Vector2(132.4,3566.8))
	if t.restoring:return
	var f := _mi_frame(127.9,3565.9,.196)
	part(f,Vector3(0,.2,0),9.,1.75,.08,Color("dfe5e8"),"siding_wall")
	for y: float in [.15,1.9]:part(f,Vector3(0,y,0),9.1,.1,.12,Color("2f62b0"),"enamel")
	for s: float in [-1.,1.]:part(f,Vector3(4.6*s,-.3,0),.32,4.2,.32,Color("3a74b8"),"enamel")
	part(f,Vector3(0,3.7,0),9.9,.45,.7,Color("e9ecec"),"enamel")


# Two blocks with roofs falling to the railway, seen from the square.
func _mi_white_house() -> void:
	var f := _mi_frame(140.,3920.2,.19+PI)
	rect(f,24.4,12.1)
	if t.restoring:return
	var white := Color("e3e1da")
	for q: Array in [[-12.2,-.8,8.2,6.6],[-.8,12.2,6.3,4.9]]:
		var x0: float = q[0]
		var x1: float = q[1]
		var w := x1-x0
		var c := (x0+x1)*.5
		var hi: float = q[2]
		var lo: float = q[3]
		_mi_face(f,x0,x1,-.4,hi,white,"plaster",6.05)
		_mi_face(pos(f,0,0,0,PI),-x1,-x0,-.4,lo,white,"plaster",6.05)
		var a := f*Vector3(x1,-.4,6.05)
		var b := f*Vector3(x1,-.4,-6.05)
		t.quad("plaster",a,b,b+U*(lo+.4),a+U*(hi+.4),white,Rect2(0,0,12.1,hi))
		a = f*Vector3(x0,-.4,-6.05)
		b = f*Vector3(x0,-.4,6.05)
		t.quad("plaster",a,b,b+U*(hi+.4),a+U*(lo+.4),white,Rect2(0,0,12.1,hi))
		# Slab of the roof with its white fascia.
		var tilt := atan2(hi-lo,12.1)
		var g := pos(f,c,(hi+lo)*.5,0)
		g.basis = g.basis*Basis(Vector3.RIGHT,-tilt)
		part(g,Vector3(0,0,0),w+.9,.42,13.4,Color("d9dad6"),"enamel")
		part(g,Vector3(0,.42,0),w+1.,.06,13.5,Color("55524e"),"enamel")
	part(f,Vector3(0,-.5,0),24.5,1.05,12.2,Color("5a3a30"),"stone")
	var e := pos(f,0,0,6.05)
	for q: Array in [[10.5,3.5,1.25,1.7,1],[6.1,3.5,1.,1.6,1],[3.65,3.5,1.9,1.5,3],[.6,3.5,1.9,1.5,3],[5.8,1.05,1.05,1.7,1],[.1,1.1,.7,1.45,1],[-1.7,1.1,.7,1.45,1],[-6.8,1.1,.7,1.3,1],
			[-1.6,5.3,.75,2.,1],[-2.8,5.3,.75,2.,1],[-4.,5.3,.75,2.,1],[-5.2,6.4,.55,.4,1],[-6.3,6.4,.55,.4,1],[-7.4,6.4,.55,.4,1],[-4.2,3.7,.55,.4,1],[-5.3,3.7,.55,.4,1],[-6.4,3.7,.55,.4,1],[-7.5,3.7,.55,.4,1]]:
		window(pos(e,q[0],q[1],.03),q[2],q[3],q[4])
	part(e,Vector3(3.9,.05,.03),1.05,2.3,.08,Color("3c2f2c"),"enamel")
	var side := pos(f,12.2,0,0,PI*.5)
	for u: float in [1.4,1.85]:rod(side*Vector3(u,2.4,.22),side*Vector3(u,6.6,.22),.02,Color("6a5a50"),"enamel",4)
	for i in 9:rod(side*Vector3(1.4,2.7+i*.42,.22),side*Vector3(1.85,2.7+i*.42,.22),.014,Color("6a5a50"),"enamel",3)
	downpipe(e,11.9,5.9)


# atmos_s1162: brown timber sheds with a rusty gate at the lane behind number 8.
func _mi_garages() -> void:
	for q: Array in [[130.4,3756.,5.6,4.6,2.2,"6f675c"],[136.4,3757.2,5.2,4.8,2.3,"7d6a58"],[142.4,3758.4,5.8,4.8,2.5,"8a8070"],[148.8,3759.6,6.,5.,2.4,"6a2e2a"],[155.2,3760.8,5.4,4.8,2.3,"75706a"]]:
		var f := _mi_frame(q[0],q[1],.2+PI)
		rect(f,q[2],q[3])
		if t.restoring:continue
		part(f,Vector3(0,-.4,0),q[2],float(q[4])+.4,q[3],Color(q[5]),"planks" if q[2]<6. else "siding_wall")
		part(f*Transform3D(Basis(Vector3.RIGHT,-.05),Vector3(0,q[4],0)),Vector3.ZERO,float(q[2])+.4,.1,float(q[3])+.6,Color("6d665c"),"steel_wall")
		part(f,Vector3(0,0,float(q[3])*.5+.02),2.4,1.95,.06,Color(q[5]).darkened(.25),"enamel")


# Tall tapered steel column, its arm bends over the road to the west (av_sdy_MR8).
func _mi_lamp(x: float,z: float) -> void:
	var f := _mi_frame(x,z,.204)
	obstacle(f.origin,.12,6)
	var tip := f*Vector3(-1.7,8.6,0)
	t.lamp_pos.append(tip-U*.15)
	if t.restoring:return
	var c := Color("8f979b")
	rod(f.origin-U*.2,f.origin+U*7.2,.085,c,"steel",7,.05)
	part(f,Vector3(0,-.05,0),.32,.12,.32,Color("a6a49c"),"stone")
	var last := f*Vector3(0,7.2,0)
	for i in range(1,6):
		var a := i/5.*PI*.5
		var p := f*Vector3(-1.5*(1.-cos(a)),7.2+1.45*sin(a),0)
		rod(last,p,.045,c,"steel",6,-1.,false)
		last = p
	part(f,Vector3(-1.75,8.58,0),.62,.09,.24,Color("6f777b"),"enamel")
	part(f,Vector3(-1.8,8.55,0),.42,.03,.17,Color("e8ebe6"),"lamp")
	for y: float in [5.2,5.5]:part(f,Vector3(0,y,0),.34,.05,.05,Color("6b6a66"),"enamel")


func _mi_wire(a: Vector3,b: Vector3,sag: float) -> void:
	var last := a
	for i in range(1,7):
		var k := i/6.
		var p := a.lerp(b,k)-U*sag*4.*k*(1.-k)
		rod(last,p,.013,Color("33363a"),"enamel",3,-1.,false)
		last = p


# Concrete pole with three insulators; `lean` is the way to the foot of a strut.
func _mi_pole(x: float,z: float,along: float,lean := Vector2.ZERO,h := 9.) -> Transform3D:
	var f := _mi_frame(x,z,along)
	obstacle(f.origin,.17,6)
	if t.restoring:return f
	var c := Color("b9b6ab")
	rod(f.origin-U*.4,f.origin+U*h,.15,c,"stone",6,.1)
	part(f,Vector3(0,h-.45,0),.09,.09,1.5,Color("6b6a66"),"enamel")
	for v: float in [-.65,.65]:part(f,Vector3(0,h-.36,v),.07,.16,.07,Color("ded9cc"),"enamel")
	part(f,Vector3(0,h,0),.07,.18,.07,Color("ded9cc"),"enamel")
	if lean!=Vector2.ZERO:
		var o: Vector3 = t.gy(x+lean.x,z+lean.y)
		rod(o-U*.3,f.origin+U*(h-1.6),.13,c.darkened(.05),"stone",6,.1)
	return f


func _mi_span(row: Array,h: float) -> void:
	if t.restoring:return
	for i in row.size()-1:
		var a: Transform3D = row[i]
		var b: Transform3D = row[i+1]
		for v: float in [-.65,.65]:_mi_wire(a*Vector3(0,h-.2,v),b*Vector3(0,h-.2,v),.55)
		_mi_wire(a*Vector3(0,h+.18,0),b*Vector3(0,h+.18,0),.55)


# av_s1132n0, atmos_s1191, atmos_pb4_m7; the poles between them follow the overhead picture.
func _mi_poles() -> void:
	_mi_span([_mi_pole(107.,3581.4,.19),_mi_pole(149.4,3589.6,.19),_mi_pole(196.8,3596.6,.17,Vector2(-1.9,.2)),_mi_pole(242.,3602.4,.16)],9.)
	_mi_span([_mi_pole(180.2,3611.6,.17,Vector2(1.9,1.4)),_mi_pole(221.,3618.4,.17)],9.)
	# atmos_s1162: timber pole at the lane behind number 8.
	var o: Vector3 = t.gy(114.,3745.8)
	obstacle(o,.15,6)
	if not t.restoring:
		rod(o-U*.4,o+U*8.6,.14,Color("6d5f50"),"planks",6,.1)
		part(_mi_frame(114.,3745.8,1.77),Vector3(0,8.2,0),.09,.09,1.4,Color("6d5f50"),"planks")
