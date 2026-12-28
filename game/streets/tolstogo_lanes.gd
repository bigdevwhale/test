extends "res://game/streets/narodnaya.gd"
## Pereulok Tolstogo and pereulok Dostoevskogo: crushed stone past the asphalt
## of the first block, the brown canopy of the cream house on Chaikovskogo
## (av_s1116). The colour of the lanes is read from the overhead picture.

const DL_LANES := [
	[Vector2(-422.8,2241.8),Vector2(-397,2283),Vector2(-367,2323),Vector2(-333,2368),Vector2(-307,2398),Vector2(-285.9,2417.6)],
	[Vector2(-563.0,2167.0),Vector2(-548,2190),Vector2(-528,2223),Vector2(-507,2253),Vector2(-487.4,2277.5)],
	[Vector2(-479.1,2288.8),Vector2(-460,2317),Vector2(-437,2347),Vector2(-413,2377),Vector2(-387,2413),Vector2(-367,2440),Vector2(-351.6,2461.5)],
	[Vector2(-663.0,2193.0),Vector2(-655,2217),Vector2(-637,2243),Vector2(-610,2278),Vector2(-590,2305),Vector2(-571.7,2330.5)],
	[Vector2(-561.1,2345.1),Vector2(-548,2363),Vector2(-530,2392),Vector2(-510,2423),Vector2(-483,2460),Vector2(-463,2490),Vector2(-439.8,2520.6)],
	[Vector2(-280,2423),Vector2(-313,2447),Vector2(-347,2468),Vector2(-387,2490),Vector2(-420,2513),Vector2(-435,2527)],
]


func finish() -> void:
	for line: Array in DL_LANES:gravel(line,4.4)
	_dl_canopy()
	_dl_gables()
	_dl_pipe()
	super.finish()


## Two dark arched sheets on posts between the front and the gates.
func _dl_canopy() -> void:
	var out := Vector2(sin(1.07),-cos(1.07))
	var p := Vector2(-356.72,2238.46)+out*7.
	var z := Vector3(out.x,0,out.y)
	var f := Transform3D(Basis(U.cross(z),U,z),t.gy(p.x,p.y))
	var c := Color("4a2f2a")
	for k: float in [-1.,1.]:
		var x := k*2.7
		for i in 5:
			var u := (i+.5)/5.
			part(f,Vector3(x,2.35+.75*cos(u*PI*.42),.1+u*3.4),5.2,.04,.72,c,"metal")
		for s: float in [-1.,1.]:
			var q := f*Vector3(x+s*2.5,0,3.4)
			rod(q-U*.3,q+U*2.55,.035,Color("2b2523"),"enamel",6)
			obstacle(q,.06,3)


## Gas pipe over Chaikovskogo at the red-roofed corner house (av_s1116n0, p0).
## The posts stand on the verge, their place is within three metres.
func _dl_pipe() -> void:
	var c := Color("8f6a35")
	var post := Color("3a3330")
	var a := t.gy(-268.6,2322.9)
	var b := t.gy(-267.4,2322.1)
	var e := t.gy(-259.4,2313.2)
	for g: Vector3 in [a,b,e]:
		rod(g-U*.3,g+U*5.4,.07,post,"enamel",7)
		obstacle(g,.09,6)
	_gz_line([a+U*.5,a+U*5.2,b+U*5.4,e+U*5.4,e+U*2.4],c,.06)
	part(Transform3D(Basis.IDENTITY,b.lerp(e,.55)+U*5.2),Vector3.ZERO,.34,.34,.34,Color("d8a72c"),"enamel")
	for s: float in [-.5,.5]:
		rod(b+Vector3(s-1.4,-.2,1.6),b+Vector3(s-1.4,.75,1.6),.03,post,"enamel",5)
	rod(b+Vector3(-1.9,.75,1.6),b+Vector3(-.9,.75,1.6),.03,post,"enamel",5)


## Two gables of the yellow house over its street front (av_s1116n19, p1).
func _dl_gables() -> void:
	if t.restoring:return
	var f := Transform3D(Basis(U,2.1732),t.gy(-439.01,2123.16))
	for u: float in [-6.1,3.4]:roof_gable(f,u,5.6,3.,2.35,4.6,.55,Color("ecd08c"),Color("8f9aa0"),"plaster")
	for u: float in [-9.,9.]:part(f,Vector3(u,.4,4.62),.18,2.6,.1,Color("4a62a0"),"enamel")
	# n19: the green boarded garage stands at the end of this house, its roof falls to the right.
	var g := Transform3D(Basis(U,2.17),t.gy(-442.4,2111.4))
	var green := Color("1f6a54")
	part(g*Transform3D(Basis(Vector3.BACK,-.06),Vector3(0,2.92,.1)),Vector3.ZERO,4.9,.1,6.7,Color("8d979b"),"steel_wall")
	part(g,Vector3(0,2.4,2.98),4.6,.46,.1,green,"planks")
	for u: float in [-1.75,-.75]:part(g,Vector3(u,.1,3.05),.06,2.3,.04,green.darkened(.35),"enamel")
	part(g,Vector3(-1.25,1.1,3.06),.22,.05,.05,Color("c8ccca"),"enamel")


## Small gable standing on the front of a roof: middle, width, foot, rise, the
## front wall and the line where its ridge meets the roof behind.
func roof_gable(f: Transform3D,u: float,w: float,y: float,rise: float,z: float,back: float,wall: Color,top: Color,mat: String) -> void:
	var x := w*.5
	var peak := f*Vector3(u,y+rise,z+.02)
	t.quad(mat,f*Vector3(u-x,y,z+.02),f*Vector3(u+x,y,z+.02),peak,peak,wall,Rect2(0,0,w,rise))
	var o := x+.35
	var drop := rise/x*.35
	for s: float in [-1.,1.]:
		var a := f*Vector3(u+s*o,y-drop+.08,z)
		var b := f*Vector3(u+s*o,y-drop+.08,z+.4)
		var c := f*Vector3(u,y+rise+.08,z+.4)
		var e := f*Vector3(u,y+rise+.08,back)
		if s>0:t.quad("steel_wall",b,a,e,c,top,Rect2(0,0,z-back,o*1.3))
		else:t.quad("steel_wall",a,b,c,e,top,Rect2(0,0,z-back,o*1.3))
		var low := U*.14
		if s>0:t.quad("enamel",b-low,c-low,c,b,Color("d9d3c4"),Rect2(0,0,o*1.3,.14))
		else:t.quad("enamel",c-low,b-low,b,c,Color("d9d3c4"),Rect2(0,0,o*1.3,.14))
