extends "res://game/streets/kuibysheva_parts.gd"
## The college, its separate workshops, and the short frontage on
## Dobrolyubova. Wall openings use the material for occupied rooms.
## No reflection planes or point lights are allocated for the glass.
const LAPIS := Color("356397")
const APRON := Color("524e46")
const BUFF := Color("c4b397")
const CRIMSON := Color("a13d39")
const LIME := Color("bac0b4")
const SEAM := Color("817767")
const WINE := Color("573531")

func start() -> void:
	if not t.mats.has("ks_precast"):super.start()
	else:materials(1912)

func _building(f: Transform3D,b: Dictionary) -> PackedVector2Array:
	var polygon := PackedVector2Array()
	if b.poly.is_empty():
		for p: Vector2 in [Vector2(-1,1),Vector2(1,1),Vector2(1,-1),Vector2(-1,-1)]:
			polygon.append(Town.v2(f*Vector3(p.x*b.jub_frame[2]*.5,0,p.y*b.jub_frame[3]*.5)))
	else:
		for q: Array in b.poly:polygon.append(Vector2(q[0],q[1]))
	if not Geometry2D.is_polygon_clockwise(polygon):polygon.reverse()
	t.block(polygon)
	return polygon

func _base(f: Transform3D,w: float,top: float,sill: float,c: Color) -> void:
	# Continue the rough foot of the wall down to the actual slope.
	var low := -.637
	for u: float in [-w*.5,.0,w*.5]:
		low = minf(low,ground_frame(f,u,0).origin.y-f.origin.y-1.09)
	part(f,Vector3(0,low,-.086),w+.042,sill-low,.237,c,"stone")
	part(f,Vector3(0,sill-.067,.019),w+.092,.074,.129,c.lightened(.086),"stone")
	part(f,Vector3(0,top-.109,-.061),w+.125,.123,.291,PEWTER,"metal")

func _classroom(f: Transform3D,u: float,y: float,w: float,h: float,piece: String) -> void:
	# A narrow ledge, a real recess and jambs, then the sash and mullions.
	var q := pos(f,u,y,0.)
	reveal(q,w,h,.148,MILK)
	glass(pos(q,0,0,-.148),w,h)
	add_part(piece,pos(q,0,0,-.119).scaled_local(Vector3(w/2.115,h/1.49,1.)))

func _flag(f: Transform3D,local_x: float,local_y: float,local_z: float,second: bool) -> void:
	var p := f*Vector3(local_x,local_y,local_z)
	rod(p,p+U*2.381,.031,SILVER,"steel",7)
	var low := p+U*1.562
	var bands := [CRIMSON,INDIGO,MILK] if not second else [CRIMSON,MILK,Color("3d7552")]
	for j in 3:
		var y := [.0,.253,.509,.767] if not second else [.0,.347,.408,.767]
		for k in 6:
			var a := low+f.basis.x*(k*.157)+f.basis.z*(.122*sin(1.43*k))-U*(.036*k)
			var b := low+f.basis.x*((k+1)*.157)+f.basis.z*(.122*sin(1.43*(k+1)))-U*(.036*(k+1))
			var rise: Vector3 = U*(y[j+1]-y[j])
			a+=U*y[j]
			b+=U*y[j]
			t.quad("paint",a,b,b+rise,a+rise,bands[j],Rect2(0,0,.16,rise.length()))
			t.quad("paint",b,a,a+rise,b+rise,bands[j],Rect2(0,0,.16,rise.length()))

func _pediment(f: Transform3D,w: float,rise: float,d: float,c: Color,edge: Color) -> void:
	var dx := f.basis.x*w*.5
	var dz := f.basis.z*d
	var a := f.origin+dz-dx
	var b := a+dx*2.
	var top := a+dx+U*rise
	t.quad("plaster",a,b,top,top,c,Rect2(0,0,w,rise))
	for p: Vector3 in [a,b]:
		rod(p,top,.083,edge,"enamel",7)
		rod(p,p-dz,.093,edge,"enamel",7)
		t.quad("metal",p,top,top-dz,p-dz,edge,Rect2(0,0,.5*w,d))
		t.quad("metal",p-dz,top-dz,top,p,edge,Rect2(0,0,d,.5*w))
	part(f,Vector3(0,-.137,d*.5),w,.144,d,c,"paint")
	part(f,Vector3(0,.0,d),w+.117,.082,.122,edge,"enamel")

func _sculpture(f: Transform3D) -> void:
	# Freestanding check mark with a red heart at the college entrance.
	var q := ground_frame(f,7.651,3.151).rotated_local(U,-.221)
	rect(q,1.917,.709)
	part(q,Vector3(.191,-.638,0),1.117,.912,.631,PUTTY,"stone")
	part(q,Vector3(.181,.273,0),1.158,.085,.682,IVORY,"stone")
	for side: int in [-1,1]:
		var alpha := .469 if side>0 else -.479
		var m := pos(q,.0,.349,0.).rotated_local(B,-alpha)
		var h := 2.873 if side>0 else 1.171
		part(m,Vector3.ZERO,.419,h,.219,MILK,"enamel")
		part(m,Vector3(.196*side,0,.0),.043,h,.257,INDIGO,"enamel")
		if side<0:
			letters("Я",pos(m,0,.717,.149),.309,.39,INDIGO)
		else:
			letters("ЛПК",pos(m,.0,1.801,.148).rotated_local(B,PI*.5),1.391,.267,INDIGO)
	var p := pos(q,0,1.644,.027)
	var ring_ := PackedVector2Array()
	for i in 36:
		var theta := TAU*i/36.
		var a := sin(theta)
		var b := 13.*cos(theta)-5.*cos(theta*2.)-2.*cos(theta*3.)-cos(theta*4.)
		ring_.append(Vector2(.544*a*a*a,b*.035))
	var ix := Geometry2D.triangulate_polygon(ring_)
	var col := Color("bd3d37")
	for j in range(0,ix.size(),3):
		var a := ring_[ix[j]]
		var b := ring_[ix[j+1]]
		var c := ring_[ix[j+2]]
		for depth: float in [-.112,.112]:
			var r0 := p*Vector3(a.x,a.y,depth)
			var r1 := p*Vector3(b.x,b.y,depth)
			var r2 := p*Vector3(c.x,c.y,depth)
			if depth>0:t.quad("enamel",r0,r1,r2,r2,col,Rect2(0,0,.39,.39))
			else:t.quad("enamel",r0,r2,r1,r1,col,Rect2(0,0,.39,.39))
	for i in ring_.size():
		var a := ring_[i]
		var b := ring_[(i+1)%ring_.size()]
		var x := p*Vector3(a.x,a.y,-.112)
		var y := p*Vector3(b.x,b.y,-.112)
		var dz := p.basis.z*.224
		t.quad("enamel",x,x+dz,y+dz,y,Color("91302e"),Rect2(0,0,.224,a.distance_to(b)))

func _college(f: Transform3D,w: float,d: float) -> void:
	var h := 14.294
	for side in 4:
		var m := frame_at(f,w,d,side)
		var width := w if side<2 else d
		var columns := 16 if side<2 else 3
		var pitch := width/float(columns)
		_base(m,width,h,.582,Color("4a5360"))
		for j in 4:
			var y := .582+j*3.426
			for i in columns:
				var u := -.5*width+pitch*(i+.5)
				var tint := LAPIS if j==0 else Color("c8b692")
				if not side and not j and absf(u-2.03)<3.54:
					plane(m,u-pitch*.5,u+pitch*.5,y,y+3.426,tint,"cassette")
				else:
					opening(m,u-pitch*.5,u+pitch*.5,y,y+3.426,u,y+.821,2.214,1.75,tint,"cassette",2)
			if not side:
				for i: int in [-4,-2,1,3]:
					var col := i*pitch
					if i in [-4,3] and j<=1:continue
					if j==1:
						part(m,Vector3(col,y+.667,.036),1.032,2.759,.089,LAPIS,"cassette")
					elif j>1:
						part(m,Vector3(col,y,.036),1.032,3.427,.089,LAPIS,"cassette")
				if j==3:
					for k in range(-7,8):
						if k in [-4,-2,1,3]:continue
						part(m,Vector3(k*pitch,y+1.754,.031),.623,1.321,.079,BLUE,"cassette")
		for s: float in [-1.,1.]:downpipe(m,(width*.5-.4)*s,h)
		part(m,Vector3(0,h-.427,.058),width+.21,.434,.158,INDIGO,"metal")
		if side<2:
			for k in 7:grating(m,(k-3.)*6.66,.214)
	roof(f,w,d,h,1.52,Color("2e5594"),true,MILK,.394)
	for i in 4:add_part("ventilator",pos(f,-23.6+i*15.61,h+.773,-2.62))
	var p := pos(f,2.03,0,d*.5)
	flight(p,10.96,2.816,3,.151,Color("b1aca1"),false)
	part(p,Vector3(0,.412,.631),7.641,2.876,1.388,Color("d4be96"),"cassette")
	rect(pos(p,0,0,.643),7.57,1.368)
	part(p,Vector3(0,.413,1.342),7.652,.473,.101,LAPIS,"cassette")
	doors(pos(p,0,.454,1.419),1.962,2.647,2,FRAME,1.197,2.178)
	for s: float in [-1.,1.]:
		window(pos(p,1.693*s,1.451,1.348),1.241,1.331,1,1.018)
		var shield := pos(p,2.794*s,1.81,1.362)
		part(shield,-U*.341,.528,.791,.043,INDIGO,"enamel")
		part(shield,U*.322+B*.024,.208,.063,.029,GOLD,"enamel")
		for j in 3:
			part(shield,U*(.067-j*.099)+B*.024,.391,.019,.022,MILK,"enamel")
		part(p,Vector3(s*5.132,.389,2.692),.172,3.024,.173,LAPIS,"enamel")
		part(p,Vector3(s*5.132,.462,2.692),.258,.144,.247,IVORY,"stone")
		part(p,Vector3(s*5.132,3.199,2.692),.326,.181,.323,IVORY)
		_flag(p,s*3.278,3.764,2.491,s>0.)
		var planter := pos(p,s*3.99,.453,1.349)
		add_part("potted",planter)
		obstacle(planter.origin,.277)
		foliage.append(pos(planter,0,.389,0).scaled_local(Vector3(.739,.404,.711)))
	part(p,Vector3(0,3.102,1.327),7.817,.174,.276,INDIGO,"metal")
	_pediment(pos(p,0,3.423,0),11.63,1.835,3.011,Color("c8b692"),LAPIS)
	inscription(pos(p,0,3.714,3.046),"ЛЕНИНОГОРСКИЙ ПОЛИТЕХНИЧЕСКИЙ КОЛЛЕДЖ",8.104,.289,INDIGO)
	var medallion := p*Vector3(0,4.402,3.073)
	rod(medallion,medallion+p.basis.z*.078,.337,LAPIS,"enamel",21)
	ring(medallion+p.basis.z*.092,p.basis.z,.241,.021,GOLD,"enamel",23,5)
	letters("ЛПК",pos(p,0,4.418,3.241),.401,.144,IVORY)
	entry_light(p,0,3.246,1.931)
	for s: int in [-1,1]:
		var wreath := p*Vector3(1.812*s,4.064,3.073)
		for j in 7:
			var arm := p.basis.x.rotated(p.basis.z,j*TAU/7.)*.209
			rod(wreath,wreath+arm,.043,Color("b49f6f"),"enamel",5,.023)
	_sculpture(p)
	for side: int in [-1,1]:
		var a := pos(p,6.574*side,0,.614)
		plant(a,.0,.47,1.131,.778)
		barrier(f,side*11.74,side*26.53,16.31,"xbar")

func _annex(f: Transform3D,w: float,d: float,hall: bool) -> void:
	var h := 8.44 if hall else 4.65
	var levels := 2 if hall else 1
	for side in 4:
		var e := frame_at(f,w,d,side)
		var length_ := w if side<2 else d
		var n := maxi(2,floori(length_/3.198))
		var pitch := length_/n
		_base(e,length_,h,.855,TAUPE)
		for j in levels:
			var rise := (h-.855)/levels
			var y := .855+rise*j
			for i in n:
				var u := (i-(n-1)*.5)*pitch
				var blank := side==0 and hall and (j==0 or absf(u)<6.13)
				if blank or (not hall and side>1) or i==0:
					plane(e,u-.5*pitch,u+.5*pitch,y,y+rise,Color("b8b09d"),"brickw")
				else:
					opening(e,u-.5*pitch,u+.5*pitch,y,y+rise,u,y+.832,2.18,2.037,
							Color("b8b09d"),"brickw",2)
		part(e,Vector3(0,h-.332,0),length_+.13,.23,.124,INDIGO,"enamel")
		if hall:downpipe(e,-length_*.5+.384,h)
	roof(f,w,d,h,1.484 if hall else .884,INDIGO)
	if hall:
		var m := pos(f,9.42,0,d*.5)
		entry(m,3.09,BLUE,3)
		for s: int in [-1,1]:
			for i in 4:plant(f,s*(2.246+i*1.534),d*.5+1.249,1.832,.761)

func _workshop(f: Transform3D,w: float,d: float) -> void:
	for i in 4:
		var e := frame_at(f,w,d,i)
		var width := w if i<2 else d
		_base(e,width,6.68,.74,Color("767971"))
		plane(e,-width*.5,width*.5,.74,6.68,Color("c7cace"),"metal")
		part(e,Vector3(0,.736,.055),width+.07,.428,.133,LAPIS,"enamel")
		for s: int in [-1,1]:
			part(e,Vector3(s*(width*.5-.539),.76,.051),1.097,5.932,.126,BLUE,"metal")
			downpipe(e,s*(width*.5-.343),6.76)
		if i<2:
			for j in 13:
				var u := (j-6)*4.273
				if i==0 and absf(u)<7.:
					_gate(e,u,3.987,4.12,j)
				else:
					var v := pos(e,u,4.069,.046)
					plane(v,-1.47,1.47,-.088,1.531,PEWTER,"paint",.022)
					_classroom(pos(v,0,0,.19),0,0,2.757,1.374,"window3")
	roof(f,w,d,6.75,1.114,Color("949da0"),false,MILK,.283)
	for j in 3:
		var q := pos(f,(j-1)*16.128,7.36,0)
		part(q,Vector3.ZERO,2.714,1.309,1.784,LAPIS,"metal")
		part(q,U*1.285,2.974,.145,1.986,SILVER,"metal")

func _gate(f: Transform3D,u: float,w: float,h: float,num: int) -> void:
	var tint: Color = [Color("35373c"),Color("3d3638"),Color("35343a"),Color("443e37")][num%4]
	var q := pos(f,u,.0,.035)
	part(q,Vector3.ZERO,w+.157,h+.131,.162,SLATE,"steel")
	for side: int in [-1,1]:
		var p := pos(q,side*w*.251,.057,.118)
		part(p,Vector3.ZERO,w*.49,h-.053,.096,tint,"enamel")
		for j in 3:
			part(p,Vector3(side*w*.221,.19+j*.407*h,.064),.075,.211,.073,ZINC,"steel")
		if side>0:
			part(p,Vector3(w*.133,.167,.059),.037,h*.74,.047,tint.lightened(.21),"steel")
			part(p,Vector3(0,h*.74+.166,.059),w*.28,.062,.047,tint.lightened(.21),"steel")
	part(q,Vector3(0,1.019,.219),.194,.127,.066,APRON,"steel")
