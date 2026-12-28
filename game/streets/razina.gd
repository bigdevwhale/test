extends "res://game/streets/tolstogo_lanes.gd"
## Unpaved Lazo, Fadeeva, Uralskaya, Uralsky lane and the south end of Razina:
## axes and colour from the overhead picture, av_s1100x0, atmos_s1099 and av_s1100.
## The green stair to the attic door of the yellow house is on ks_s1032a.

const RZ_LANES := [
	[5,[Vector2(338,3304),Vector2(372,3307),Vector2(410,3312),Vector2(443,3318)]],
	[4.4,[Vector2(283.5,3297),Vector2(272,3361),Vector2(260,3415),Vector2(247,3468),Vector2(237,3518),Vector2(229.6,3561),Vector2(222,3594),Vector2(219.8,3604)]],
	[4.4,[Vector2(291,3522),Vector2(335,3524),Vector2(389,3530),Vector2(443,3538)]],
	[4.8,[Vector2(406.6,3311),Vector2(404.6,3345),Vector2(399,3422),Vector2(392,3476),Vector2(388.5,3524)]],
	[4.8,[Vector2(386.4,3536),Vector2(383,3568),Vector2(379,3617),Vector2(378.6,3623.6)]],
	[4.8,[Vector2(333.6,3632),Vector2(337,3661),Vector2(341,3707),Vector2(344,3753),Vector2(345,3784),Vector2(339,3815),Vector2(332,3836)]],
	[4.6,[Vector2(293,3838),Vector2(330,3841),Vector2(374,3857),Vector2(420,3878)]],
	[5,[Vector2(399,3632),Vector2(410,3661),Vector2(415,3711),Vector2(420,3745),Vector2(421,3815),Vector2(423,3874)]],
	[4.8,[Vector2(231.5,3618),Vector2(235,3661),Vector2(253,3714),Vector2(274,3784),Vector2(291,3833)]],
]


func finish() -> void:
	for q: Array in RZ_LANES:gravel(q[1],q[0])
	_rz_stair()
	_rz_red_house()
	_rz_pale_house()
	_rz_red_gates()
	_rz_corner_door()
	super.finish()


# Sizes from the picture: landing 3.2 m up and 3 m long, stair to the south.
func _rz_stair() -> void:
	var a := -1.6208
	var f := Transform3D(Basis(U,-a),t.gy(411.77,3859.72))*Transform3D(Basis(),Vector3(0,0,6.05))
	var c := Color("1f7a56")
	part(f,Vector3(1.5,3.11,.62),3.,.09,1.2,c,"enamel")
	part(f,Vector3(1.55,3.2,.03),.95,2.,.06,Color("eef0f0"),"enamel")
	for u: float in [.04,2.96]:
		rod(f*Vector3(u,0,1.18),f*Vector3(u,4.25,1.18),.04,c,"enamel",5)
		rod(f*Vector3(u,2.3,1.18),f*Vector3(u+(.7 if u<1. else -.7),3.12,1.18),.025,c,"enamel",5)
	for y: float in [3.7,4.22]:
		rod(f*Vector3(.04,y,1.18),f*Vector3(2.96,y,1.18),.022,c,"enamel",5)
		rod(f*Vector3(2.96,y,.06),f*Vector3(2.96,y,1.18),.022,c,"enamel",5)
	for z: float in [.3,1.14]:rod(f*Vector3(0,3.12,z),f*Vector3(-3.1,.05,z),.055,c,"enamel",5)
	for i in 12:
		var k := (i+.5)/12.
		part(f,Vector3(-3.1*k,3.1-3.07*k,.72),.27,.035,.84,c,"enamel")
	rod(f*Vector3(.04,4.2,1.18),f*Vector3(-3.1,1.05,1.18),.022,c,"enamel",5)
	for k: float in [.33,.66,1.]:rod(f*Vector3(-3.1*k,3.12-3.07*k,1.18),f*Vector3(-3.1*k,4.2-3.15*k,1.18),.022,c,"enamel",5)


func _rz_window(f: Transform3D,u: float,y: float,z: float,w: float,h: float,trim: Color) -> void:
	part(f,Vector3(u,y-.12,z),w+.36,h+.3,.05,trim,"enamel")
	part(f,Vector3(u,y,z+.02),w,h,.06,Color("f2f2ee"),"enamel")
	for s: float in [-1.,1.]:part(f,Vector3(u+s*w*.24,y+.08,z+.04),w*.42,h-.16,.06,Color("3b474d"),"enamel")


# One slope from its lower to its upper edge, seen from the side `s` of z.
func _rz_sheet(f: Transform3D,x0: float,x1: float,lo: Vector2,hi: Vector2,c: Color) -> void:
	var a := f*Vector3(x0,lo.x,lo.y)
	var b := f*Vector3(x1,lo.x,lo.y)
	var d := f*Vector3(x1,hi.x,hi.y)
	var e := f*Vector3(x0,hi.x,hi.y)
	var uv := Rect2(0,0,x1-x0,lo.distance_to(hi))
	if lo.y>hi.y:t.quad("steel_wall",a,b,d,e,c,uv)
	else:t.quad("steel_wall",b,a,e,d,c,uv)


# Grey brick house at the corner (atmos_s1099): the north half of the broken
# roof is of bare sheets, a brick room stands on the south end over a white one.
func _rz_red_house() -> void:
	var f := Transform3D(Basis(U,1.6416),t.gy(392.38,3679.09))
	rect(pos(f,-7.9,0,6.85),5.6,1.5)
	if t.restoring:return
	var bare := Color("b4bcbd")
	var red := Color("b8383c")
	for s: float in [-1.,1.]:
		_rz_sheet(f,1.8,11.12,Vector2(2.66,s*6.72),Vector2(5.87,s*4.16),bare)
		_rz_sheet(f,1.8,11.12,Vector2(5.87,s*4.16),Vector2(7.38,0.),bare)
	var brick := Color("b9b6ae")
	part(f,Vector3(-7.9,2.9,3.4),5.6,2.95,5.9,brick,"brickw")
	for u: float in [-10.55,-5.25]:part(f,Vector3(u,3.4,6.36),.36,2.45,.05,Color("8a3a34"),"enamel")
	_rz_window(f,-7.9,4.2,6.36,1.5,1.15,Color("8a3a34"))
	_rz_sheet(f,-11.1,-4.7,Vector2(5.8,6.9),Vector2(7.42,.2),red)
	_rz_sheet(f,-11.1,-4.7,Vector2(5.74,6.9),Vector2(5.8,6.88),red)
	part(f,Vector3(-7.9,-.3,6.85),5.6,3.15,1.4,Color("eceae4"),"siding_wall")
	_rz_sheet(f,-11.2,-4.6,Vector2(2.62,8.5),Vector2(3.62,6.3),red)
	_rz_sheet(f,-11.2,-4.6,Vector2(2.5,8.5),Vector2(2.62,8.48),red.darkened(.12))
	part(f,Vector3(-8.1,.25,7.56),1.5,2.1,.05,Color("4a3230"),"enamel")
	_rz_window(f,-5.95,.95,7.55,.9,1.35,Color("f2f2ee"))


# Pale long north half of the old house, one ridge with the south half (av_s1100).
func _rz_pale_house() -> void:
	var f := Transform3D(Basis(U,1.6616),t.gy(396.23,3720.19))
	heap(412.3,3712.9,1.7,.85,.7)
	rect(pos(f,9.6,0,0),2.2,12.)
	if t.restoring:return
	var pale := Color("dccfae")
	part(f,Vector3(5.4,-.3,0),10.5,6.2,12.,pale,"plaster")
	for s: float in [-1.,1.]:_rz_sheet(f,-.1,11.,Vector2(5.82,s*6.45),Vector2(7.08,0.),Color("8a8172"))
	for u: float in [.15,10.65]:
		var a := f*Vector3(u,5.88,6.)
		var b := f*Vector3(u,5.88,-6.)
		var c := f*Vector3(u,7.04,0)
		if u>1.:t.quad("plaster",a,b,c,c,pale,Rect2(0,0,12.,1.1))
		else:t.quad("plaster",b,a,c,c,pale,Rect2(0,0,12.,1.1))
	part(f,Vector3(.3,.1,6.02),.42,5.6,.06,Color("2a7f78"),"enamel")
	for u: float in [1.9,4.2,6.6]:_rz_window(f,u,4.1,6.01,1.05,1.05,Color("f2f2ee"))
	for u: float in [2.6,6.6]:_rz_window(f,u,1.05,6.01,1.7,1.4,Color("f2f2ee"))
	part(f,Vector3(9.3,2.1,6.02),.5,.4,.06,Color("5a6468"),"enamel")


# Red gates with arched leaves and a wicket between brick posts (atmos_s1099).
func _rz_red_gates() -> void:
	var a := Vector2(406.36,3684.9)
	var b := Vector2(407.06,3692.1)
	var way := (b-a).normalized()
	t.rail(a,b)
	if t.restoring:return
	var red := Color("b23a2e")
	var dark := Color("4f1f1c")
	var at := func(s: float) -> Transform3D:
		var p := a+way*s
		return Transform3D(Basis(U,-way.angle()+PI),t.gy(p.x,p.y))
	for s: float in [0.,.95,2.4,3.85,5.55,7.2]:
		var g: Transform3D = at.call(s)
		part(g,Vector3(0,-.3,0),.3,2.35,.3,Color("8a4a3a"),"brickw")
		part(g,Vector3(0,2.05,0),.38,.08,.38,Color("5a3a34"),"stone")
	for q: Array in [[.15,.8],[1.1,2.38],[2.42,3.7],[4.,5.4],[5.7,7.05]]:
		var g: Transform3D = at.call((q[0]+q[1])*.5)
		var w: float = q[1]-q[0]
		var last := Vector2(-w*.5,1.62)
		for i in range(1,9):
			var u := -w*.5+w*i/8.
			var next := Vector2(u,1.62+.34*sin(PI*i/8.))
			for s: float in [-1.,1.]:
				var lo := g*Vector3(last.x if s>0. else next.x,.12,.03*s)
				var hi := g*Vector3(next.x if s>0. else last.x,.12,.03*s)
				t.quad("steel_wall",lo,hi,hi+U*((next.y if s>0. else last.y)-.12),lo+U*((last.y if s>0. else next.y)-.12),red,Rect2(last.x,0,w/8.,1.6))
			rod(g*Vector3(last.x,last.y,0),g*Vector3(next.x,next.y,0),.028,dark,"enamel",4,-1.,false)
			last = next
		for s: float in [-1.,1.]:
			part(g,Vector3(0,1.3,.045*s),w,.05,.03,dark,"enamel")
			# Forged leaves under the arch.
			for k in 5:part(g,Vector3((k-2)*w*.17,1.42+.13*sin(PI*(k+1)/6.),.05*s),.13,.07,.02,Color("b9862f"),"enamel")


# Small dark door in the ochre box at the corner of Volodarskogo (atmos_s1191).
func _rz_corner_door() -> void:
	if t.restoring:return
	var f := Transform3D(Basis(U,-.17),t.gy(211.5,3586.2))
	part(f,Vector3(-1.2,.05,4.02),.85,2.,.07,Color("3a2c28"),"enamel")
	part(f,Vector3(-1.2,2.05,4.02),1.1,.14,.09,Color("a98a58"),"stone")
	# Two heaps before it, reddish earth and yellow sand.
	for q: Array in [[205.4,3594.6,1.5,.62,"8f7262"],[209.6,3593.4,1.2,.5,"c9b083"]]:
		var o: Vector3 = t.gy(q[0],q[1])-U*.06
		var r: float = q[2]
		for i in 12:
			var a := TAU*i/12.
			var b := TAU*(i+1)/12.
			var p := o+Vector3(cos(a)*r*(1.+.16*sin(a*3.)),0,sin(a)*r*.8)
			var n := o+Vector3(cos(b)*r*(1.+.16*sin(b*3.)),0,sin(b)*r*.8)
			t.quad("stone",n,p,o+U*float(q[3]),o+U*float(q[3]),Color(q[4]),Rect2(0,0,.8,r))
