extends "res://game/streets/vahitova_gubkina_court.gd"
## Fire station 66 and the single-storey premises facing it across
## Agadullina. The tower occupies the rear of the appliance court.

const GU_FIRE := Color("9b2825")
const GU_CEMENT := Color("d9d4c6")
const GU_GREEN := Color("30804f")

func _gu_engine_house(b: Dictionary) -> void:
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	const H := 5.34
	rect(f,w,d)
	var c := Color("a92321")
	var white := Color("e6e2d5")
	for j in 4:
		var g := frame_at(f,w,d,j)
		var width := w if j<2 else d
		watertable(g,width,.21,GU_STONE)
		var n := 11 if j<2 else 9
		for i in n:
			var u := (float(i)+.5)/n*width-width*.5
			part(g,Vector3(u,.178,.033),width/n+.004,H-.17,.13,white if i%2==0 else c,"sov_folded")
		if j>1:
			for i in 3:
				window(pos(g,-4.2+i*4.16,1.391,.114),1.53,1.724,2,1.237,IVORY)
		elif j==1:
			for i in 5:window(pos(g,-7.57+i*3.59,1.441,.122),1.61,1.557,2,1.242,IVORY)
	var g := frame_at(f,w,d,0)
	for x: float in [-3.321,1.295]:
		_gu_fire_door(pos(g,x,.023,.163))
	for x: float in [-7.664,7.366]:
		window(pos(g,x,1.311,.123),1.346,1.671,2,1.267,FRAME)
	part(g,Vector3(-1.007,4.076,.234),9.599,1.569,.242,c,"sov_folded")
	shop_strip(pos(g,-1.007,4.91,.413),8.657,.772,"66 ПОЖАРНО-СПАСАТЕЛЬНАЯ ЧАСТЬ",IVORY,GU_FIRE)
	part(g,Vector3(-1.006,4.023,.451),9.856,.094,.764,GU_STONE,"steel")
	porch_marker(g,"АГАДУЛЛИНА","14",5.272,3.257,.253)
	roof(pos(f,0,0,0,PI*.5),d,w,H+.048,1.971,Color("7e7770"),false,GU_CEMENT,.431)
	# Paint the triangular end in the same red and white vertical
	# strips as the wall, raised clear of the metal roof's end cap.
	for j in 11:
		var l := -w*.5+w*j/11.
		var r := l+w/11.
		var y0 := H+1.98*(1.-absf(l)/(w*.5))
		var y1 := H+1.98*(1.-absf(r)/(w*.5))
		var tint := white if not j%2 else c
		t.quad("sov_folded",g*Vector3(l,H,.445),g*Vector3(r,H,.445),
			g*Vector3(r,y1,.445),g*Vector3(l,y0,.445),tint,Rect2(l,0,r-l,2.))
	_gu_concrete_fence(f,Vector2(-39.32,22.64),Vector2(-13.81,22.46))
	_gu_concrete_fence(f,Vector2(-39.34,-10.07),Vector2(-39.32,22.64))
	_gu_concrete_fence(f,Vector2(9.29,22.46),Vector2(39.14,22.46))
	_gu_concrete_fence(f,Vector2(39.14,22.46),Vector2(44.11,-6.47))
	_gu_concrete_fence(f,Vector2(44.11,-6.47),Vector2(44.61,-18.68))
	_gu_fire_tower(ground_frame(f,-24.648,-4.73))
	_gu_fire_admin(f)
	var booth := ground_frame(f,-11.63,20.48)
	rect(booth,4.132,3.629)
	part(booth,-U*.41,4.131,3.293,3.62,white,"sov_folded")
	part(booth,Vector3(0,.0,1.823),1.393,2.93,.171,c,"sov_folded")
	window(pos(booth,0,.931,1.973),1.046,.863,1,.619,FRAME)
	window(pos(booth,2.142,.962,.123,PI*.5),1.468,.831,2,.52,FRAME)
	roof(pos(booth,0,.0,0,PI*.5),3.644,4.171,2.933,1.224,GU_FIRE,false,GU_CEMENT)
	# Right leaf swung back against the wall, leaving the driveway open.
	var gate := ground_frame(f,9.21,22.367)
	var leaf := pos(gate,0,0,-2.61,PI*.5)
	part(leaf,-U*.169,5.291,2.477,.121,IVORY,"sov_folded")
	for x: float in [-1.342,1.342]:
		var rhomb := pos(leaf,x,1.185,.071).rotated_local(B,.785)
		part(rhomb,-U*.391,.781,.781,.075,c,"enamel")
	for y: float in [.099,2.181]:
		part(leaf,U*y,5.338,.093,.162,c,"enamel")
	t.rail(Town.v2(gate.origin),Town.v2(gate*Vector3(.0,.0,-5.27)))

func _gu_fire_door(f: Transform3D) -> void:
	part(f,Vector3.ZERO,4.423,4.101,.079,GU_CARBON,"steel")
	part(f,Vector3(.0,.0,.059),4.122,3.963,.127,Color("7e201d"),"sov_folded")
	window(pos(f,.0,2.541,.126),3.861,1.133,6,.518,GU_CEMENT)
	for x: float in [-2.167,.0,2.167]:
		part(f,Vector3(x,.0,.137),.102,4.026,.108,GU_CEMENT if x else GU_FIRE,"enamel")
	for s: float in [-1.,1.]:
		part(f,Vector3(s*1.022,.0,.129),1.961,.133,.093,GU_CARBON,"steel")
		part(f,Vector3(s*.23,1.143,.156),.111,.271,.104,GU_CARBON,"steel")
		part(f,Vector3(s*1.42,2.047,.149),.442,.159,.074,IVORY,"enamel")

func _gu_concrete_fence(f: Transform3D,a: Vector2,b: Vector2) -> void:
	var n := maxi(1,roundi(a.distance_to(b)/3.448))
	var last := ground_frame(f,a.x,a.y).origin
	for i in n:
		var m := a.lerp(b,float(i+1)/n)
		var p := ground_frame(f,m.x,m.y).origin
		var axis := last.direction_to(p)
		var normal := axis.cross(U).normalized()
		var form := Transform3D(Basis(axis,normal.cross(axis),normal),(p+last)*.5)
		var w := last.distance_to(p)
		part(form,Vector3(.0,-.309,.0),w,2.344,.141,GU_CEMENT,"stone")
		part(form,Vector3(-w*.5,-.35,.0),.142,2.587,.246,IVORY,"stone")
		for j in 4:
			for r in 3:
				var x := lerpf(-w*.5+.121,w*.5-.121,(j+.5)/4.)
				var y := (r+.5)*.599+.156
				var hw := w*.112
				var mid := form*Vector3(x,y,.155)
				var tint := Color("d7d0bc") if (r+j)%2==0 else GU_CEMENT
				var rim := [Vector3(x-hw,y,.073),Vector3(x,y-.273,.073),Vector3(x+hw,y,.073),Vector3(x,y+.273,.073)]
				for k in 4:
					t.quad("stone",form*rim[k],form*rim[(k+1)%4],mid,mid,tint,Rect2(x,y,.39,.31))
		part(form,Vector3(0,1.984,0),w,.118,.253,IVORY,"stone")
		t.rail(Town.v2(last),Town.v2(p))
		last=p

func _gu_fire_tower(f: Transform3D) -> void:
	rect(f,4.36,3.48)
	for j in 4:
		var g := frame_at(f,4.311,3.411,j)
		var width := 4.311 if j<2 else 3.411
		for i in 5:
			var c := GU_FIRE if i<2 else (INDIGO if i==2 else GU_LIGHT)
			var y := i*2.273
			part(g,Vector3(0,y,-.089),width,.316,.271,GU_CARBON,"steel")
			if j==0:
				for x: float in [-1.718,0.,1.718]:
					part(g,Vector3(x,y,.042),.807,2.325,.163,c,"sov_folded")
			else:
				part(g,Vector3(0,y,.0),width,2.325,.139,c,"sov_folded")
	roof(f,4.37,3.453,11.453,.654,GU_CARBON)
	_gu_escape(frame_at(f,4.37,3.453,3),.0,11.43)

func _gu_rear_shed(b: Dictionary) -> void:
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	rect(f,w,d)
	for j in 4:
		var g := frame_at(f,w,d,j)
		var span := w if j<2 else d
		watertable(g,span,.45,GU_STONE)
		plane(g,-span*.5,span*.5,.376,5.15,GU_LIME,"brickw")
		part(g,Vector3(0,4.926,.092),span+.147,.237,.256,Color("bfad91"),"stone")
		if j==0:
			for u: float in [-6.87,0.,6.87]:
				part(g,Vector3(u,.04,.133),4.113,3.808,.113,Color("88776c"),"sov_folded")
				part(g,Vector3(u,1.331,.19),.221,.079,.119,SLATE,"steel")
	part(f,U*5.13,w+.441,.181,d+.381,Color(b.roof),"metal")

func _gu_green(f0: Dictionary) -> void:
	var f := block_frame(f0)
	var w: float = f0.ks_frame[2]
	var d: float = f0.ks_frame[3]
	rect(f,w,d)
	for j in 4:
		var g := frame_at(f,w,d,j)
		var span := w if j<2 else d
		watertable(g,span,.492,GU_IVY)
		var layout := [[.0,3.22,"entry"]] if j==2 else []
		_gu_wall(g,span,.492,3.913,1,GU_LIGHT,"sov_folded",layout,4.107,1.665,1.633,0)
		var n := roundi(span/4.127)
		for i in n+1:
			part(g,Vector3(lerpf(-span*.5,span*.5,float(i)/n),.476,.089),
				minf(span/n-1.742,2.782) if i and i<n else .903,3.82,.208,GU_GREEN,"sov_folded")
		part(g,Vector3(0,3.984,.097),span+.273,.504,.196,GU_GREEN,"metal")
		if j==2:_sh_low_door(g,0.,GU_GREEN)
		if j==0:porch_marker(g,"АГАДУЛЛИНА","13",span*.5-1.6,2.763,.184)
	roof(f,w,d,4.519,1.174,Color("a1aaa2"),false,GU_LIGHT)
	_gu_walk_edge(f,Vector2(-14.,12.51),Vector2(14.,12.51),TAUPE)
	_gu_green_yard(f)

func _gu_workshop(b: Dictionary) -> void:
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	rect(f,w,d)
	var office := pos(f,-17.983,0,.217)
	part(office,-U*.962,7.038,7.039,d+.17,GU_LIGHT,"plaster")
	var side := pos(office,0,0,d*.5+.188)
	window(pos(side,-.318,3.991,.064),4.111,1.623,3,1.267,IVORY)
	window(pos(side,-1.342,.924,.064),2.307,1.831,2,1.472,IVORY)
	entry(pos(side,1.731,.0,.068),2.283,PEWTER,2,1.087,IVORY,true,.0,false,1.37)
	porch_marker(side,"ШКОЛЬНАЯ","2",1.631,3.122)
	part(office,U*6.068,7.387,.223,d+.708,PEWTER,"metal")
	var block := pos(f,3.491,.0,-.239)
	var width := w-6.97
	for j in 4:
		if j==2:continue
		var g := frame_at(block,width,d-.528,j)
		var span := width if j<2 else d-.528
		watertable(g,span,.302,GU_STONE)
		plane(g,-span*.5,span*.5,.295,3.782,GU_LIGHT,"brickw")
		if j==0:
			for i in 7:
				var u := -15.52+i*5.077
				var colour := [Color("678196"),GU_CARBON,GU_FIRE,GU_STONE,GU_STONE,SLATE,SLATE][i] as Color
				var width_ := 2.612 if i in [0,2,4,5,6] else 1.641
				part(g,Vector3(u,.0,.049),width_,2.878,.116,colour,"sov_folded")
				part(g,Vector3(u,1.139,.125),.321,.071,.091,SLATE,"steel")
				if i<4:part(g,Vector3(u+1.722,1.917,.057),.631,.504,.141,BLUE,"enamel")
			awning(pos(g,7.813,0,.148),20.03,1.397,2.91,GU_FIRE,true,false,.128)
			for i in 3:downpipe(g,-12.71+14.391*i,3.774)
	roof(block,width,d-.476,3.794,2.128,Color("968873"),false,GU_LIGHT,.598)


func _gu_fire_admin(f: Transform3D) -> void:
	# Two floors between the tall appliance bay and the lower brick
	# garage facing the side road. The extra eight metres occupy the
	# gap in the mapped building footprints.
	var admin := pos(f,14.781,.0,.372)
	var red := Color("ab342d")
	var white := Color("e1dfd2")
	const H := 7.116
	rect(admin,8.269,13.269)
	for j in [0,1,3]:
		var g := frame_at(admin,8.269,13.269,j)
		var width := 8.269 if j<2 else 13.269
		var n := 2 if j<2 else 4
		watertable(g,width,.436,GU_STONE)
		for i in n:
			var l := -width*.5+width*i/n
			var r := l+width/n
			var x := (l+r)*.5
			for floor_ in 2:
				var y := .436+floor_*3.34
				if j==0 and not i and not floor_:
					plane(g,l,r,y,y+3.34,white,"sov_folded")
					entry(pos(g,x,.0,.061),2.247,red,2,1.171,SLATE,false,.0,false,1.45)
				else:
					opening(g,l,r,y,y+3.34,x,y+.899,1.44,1.659,white,"sov_folded",3)
			part(g,Vector3(l,.384,.046),1.265,H-.381,.176,red,"sov_folded")
		part(g,Vector3(width*.5,.384,.074),1.038,H-.381,.168,red,"sov_folded")
		part(g,Vector3(.0,H-.091,.041),width+.445,.276,.25,white,"metal")
	part(admin,U*H,8.739,.187,13.742,PEWTER,"metal")
	# The narrow multipoint aerial visible behind the tower on the left.
	var stem := ground_frame(f,-15.268,-14.91)
	obstacle(stem.origin,.613,6)
	for i in 3:
		var a := i*TAU/3.
		var q := pos(stem,0,0,0,a)
		var p := q*Vector3(0,.0,.641)
		var t0 := q*Vector3(0,21.242,.164)
		rod(p-U*.417,t0,.051,PEWTER,"steel",7,.033)
		var next := pos(q,0,0,0,TAU/3.)
		var b0 := next*Vector3(0,0,.641)
		var b1 := next*Vector3(0,21.242,.164)
		for j in 17:
			var l := p.lerp(t0,j/17.)
			rod(l,b0.lerp(b1,j/17.),.022,ZINC,"steel",6)
			rod(l,b0.lerp(b1,(j+1)/17.),.017,PEWTER,"steel",6)
	rod(stem.origin+U*21.087,stem.origin+U*23.731,.031,PEWTER,"steel",6,.013)

func _gu_green_yard(f: Transform3D) -> void:
	# Painted rolling gates and an open-sided corrugated canopy are
	# visible through the break in the frontage of No.13.
	for row in [[-37.15,-28.3],[-25.51,-22.77],[-22.59,-15.362]]:
		var l: float=row[0]
		var r: float=row[1]
		var g := ground_frame(f,(l+r)*.5,4.676)
		var w := r-l
		part(g,Vector3(0,-.394,.0),w,2.986,.112,GU_GREEN,"sov_folded")
		for y: float in [.176,2.429]:part(g,Vector3(.0,y,.041),w,.102,.107,GU_IVY,"steel")
		for s: float in [-1.,1.]:
			part(g,Vector3(s*(w*.5-.061),-.418,.0),.147,3.141,.186,GU_STONE,"enamel")
		t.rail(Town.v2(g*Vector3(-w*.5,.0,.0)),Town.v2(g*Vector3(w*.5,.0,.0)))
	var roof_ := ground_frame(f,-19.576,-9.489)
	for h: float in [-4.47,4.47]:
		for z: float in [-10.2,-4.21,2.87,9.58]:
			var p := roof_*Vector3(h,.0,z)
			var q := t.gy(p.x,p.z)
			rod(q-U*.19,p+U*4.072,.083,GU_CARBON,"steel",8)
			obstacle(q,.093,6)
			rod(p+U*3.071,p+U*4.122-roof_.basis.x*signf(h)*.986,.042,ZINC,"steel",6)
	for v in [-10.22,-4.21,2.87,9.58]:
		var center := roof_*Vector3(0,4.959,v)
		rod(roof_*Vector3(-4.6,4.011,v),roof_*Vector3(4.6,4.011,v),.112,GU_STONE,"steel",7)
		for s: float in [-1.,1.]:
			rod(center,roof_*Vector3(s*4.596,4.012,v),.088,GU_STONE,"steel",7)
	for s: float in [-1.,1.]:
		var side := pos(roof_,s*2.431,4.461,-.31)
		side.basis=side.basis.rotated(side.basis.z,-s*.208)
		part(side,Vector3.ZERO,5.041,.121,20.724,Color("586063"),"sov_folded")
