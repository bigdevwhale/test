extends "res://game/streets/vahitova_towers.gd"
## Open crossing by school 3 on Chaikovskogo. Both stair flights turn to
## the west. Bounded rail heights let people walk on two different levels.
const GU_DECK := 5.13
const GU_HALF := 1.424
const GU_GOLD := Color("d7a646")
const GU_STEEL := Color("3c6996")
const GU_FOOT := Color("afa79a")
const GU_NORTH := -1.41
const GU_SOUTH := 24.7

func _gu_bridge() -> void:
	var direction := Vector2(-7.48,25.9).normalized()
	var f := Transform3D(Basis(U,atan2(direction.x,direction.y)),Vector3(1807.81,GU_DECK,1216.52))
	var start := pos(f,3.9,0,GU_NORTH)
	var end_ := pos(f,3.9,0,GU_SOUTH)
	var length_ := GU_SOUTH-GU_NORTH+2.*GU_HALF
	var centre := pos(start,0,0,(GU_SOUTH-GU_NORTH)*.5)
	part(centre,-U*.221,GU_HALF*2.,.22,length_,GU_FOOT,"stone")
	part(centre,-U*.017,GU_HALF*2.-.081,.018,length_,Color("837c70"),"stone")
	t.add_deck(centre,2*GU_HALF,length_+.016,GU_DECK,true)
	for j in 17:
		var frame := pos(centre,0,0,(j-8.)*1.666)
		part(frame,-U*.586,2.526,.394,.153,GU_STEEL,"steel")
		if not j%4:part(frame,-U*.011,2.531,.015,.029,GRAPHITE,"steel")
	for sign_: int in [-1,1]:
		var girder := pos(centre,sign_*1.09,0,0)
		part(girder,-U*.86,.159,.664,length_-.19,GU_STEEL,"metal")
		for bottom: float in [-.89,-.27]:
			part(girder,U*bottom,.291,.064,length_-.13,GU_STEEL.lightened(.11),"steel")
		for j in 17:
			part(girder,Vector3(sign_*.094,-.82,(j-8.)*1.666),.123,.581,.057,GU_STEEL,"steel")
		var x := sign_*(GU_HALF-.054)
		var a := start*Vector3(x,0,GU_HALF if sign_<0 else -GU_HALF)
		var b := end_*Vector3(x,0,-GU_HALF if sign_<0 else GU_HALF)
		_gu_balustrade(a,b)
		part(centre,Vector3(x,-.282,0),.132,.341,length_,GU_STEEL.lightened(.094),"enamel")
	for landing: Transform3D in [start,end_]:
		var close := landing==start
		var z := -GU_HALF if close else GU_HALF
		_gu_balustrade(landing*Vector3(-GU_HALF,0,z),landing*Vector3(GU_HALF,0,z))
		_gu_support(pos(landing,0,-.911,0),1.713)
		_gu_stairs(pos(landing,0,0,0,-PI*.5),14.82 if close else 15.58,30 if close else 36)
	_gu_revetment(f)

func _gu_balustrade(a: Vector3,b: Vector3) -> void:
	var n := maxi(1,roundi(a.distance_to(b)/1.53))
	for y: float in [.164,.911,1.138]:
		rod(a+U*y,b+U*y,.039 if y>1. else .024,GU_GOLD,"enamel",7)
	for i in n+1:
		var p := a.lerp(b,float(i)/n)
		rod(p-U*.095,p+U*1.147,.038,GU_GOLD,"enamel",7)
		if i>=n:break
		var q := a.lerp(b,float(i+1)/n)
		var m := maxi(3,roundi(p.distance_to(q)/.157))
		for j in range(1,m):
			var picket := p.lerp(q,float(j)/m)
			rod(picket+U*.16,picket+U*.926,.0167,GU_GOLD,"enamel",5,-1.,false)
		t.rail(Town.v2(p),Town.v2(q),minf(p.y,q.y)-.32,maxf(p.y,q.y)+1.222)

func _gu_support(top: Transform3D,width: float) -> void:
	var p := top.origin
	var foot := t.gy(p.x,p.z)
	var h := p.y-foot.y
	if h<.44:return
	var f := Transform3D(top.basis,foot)
	# The broad painted steel post has a stone boot, flange and blade
	# brackets supporting the bearers. Do not extrude its collision upwards.
	var r := width*.5
	part(f,-U*.26,width+.29,.694,.984,GU_FOOT,"stone")
	part(f,U*.389,width+.18,.105,.832,PEWTER,"steel")
	part(f,U*.459,width-.16,h-.439,.642,GU_STEEL,"metal")
	for s: int in [-1,1]:
		part(f,Vector3(s*(r-.148),.464,0),.094,h-.423,.754,GU_STEEL,"enamel")
		part(f,Vector3(0,h-.176,s*.295),2.446,.19,.102,GU_STEEL.lightened(.116),"steel")
		for u: float in [-.77,0.,.77]:
			part(f,Vector3(u*r,.477,s*.369),.063,.059,.074,SILVER,"steel")
	for j in 4:
		var offset := -.406+j*.271
		var a := foot+f.basis.z*offset
		t.rail(Town.v2(a-f.basis.x*r),Town.v2(a+f.basis.x*r),-INF,p.y-.093)

func _gu_stairs(f: Transform3D,run: float,steps: int) -> void:
	var toe := f*Vector3(0,0,run)
	var low := t.world.ground(toe.x,toe.z)+.041
	var rise := (GU_DECK-low)/steps
	var pitch := (run-GU_HALF-3.18)/steps
	var z := GU_HALF
	var y := 0.
	var block_low := false
	for flight_id in 3:
		var a := pos(f,0,y,z)
		for j in int(steps/3):
			var q := pos(f,0,y,z+pitch*.5)
			part(q,-U*(rise+.148),GU_HALF*2.,rise+.146,pitch+.009,GU_FOOT,"stone")
			part(q,-U*.047,GU_HALF*2.+.012,.051,pitch+.026,Color("968f85"),"stone")
			part(q,Vector3(0,-.021,pitch*.462),2.639,.027,.039,PEWTER,"steel")
			t.add_deck(q,GU_HALF*2.,pitch+.026,q.origin.y+.004,true)
			if not block_low and q.origin.y-t.world.ground(q.origin.x,q.origin.z)<3.15:
				t.rail(Town.v2(q.origin-q.basis.x*GU_HALF),Town.v2(q.origin+q.basis.x*GU_HALF),-INF,q.origin.y-1.128)
				block_low=true
			if block_low:
				for s: int in [-1,1]:
					var p := q.origin+q.basis.x*s*(GU_HALF-.1)
					t.rail(Town.v2(p-q.basis.z*pitch*.5),Town.v2(p+q.basis.z*pitch*.5),-INF,p.y-.42)
			z+=pitch
			y-=rise
		var b := pos(f,0,y,z)
		for s: int in [-1,1]:
			var x := f.basis.x*(GU_HALF-.054)*s
			_gu_balustrade(a.origin+x,b.origin+x)
			var p := a.origin+x*.866-U*.33
			var q := b.origin+x*.866-U*.33
			rod(p,q,.17,GU_STEEL,"steel",7)
			rod(p-U*.121,q-U*.121,.097,GU_STEEL.lightened(.131),"steel",7)
		if flight_id==2:break
		var rest := pos(f,0,y,z+.795)
		part(rest,-U*.382,2.*GU_HALF,.38,1.597,GU_FOOT,"stone")
		part(rest,-U*.44,2.*GU_HALF+.03,.113,1.618,GU_STEEL,"steel")
		t.add_deck(rest,2.*GU_HALF,1.612,rest.origin.y,true)
		for s: int in [-1,1]:
			var off := f.basis.x*(GU_HALF-.054)*s
			_gu_balustrade(b.origin+off,b.origin+off+f.basis.z*1.59)
		_gu_support(pos(rest,0,-.43,0),1.253)
		z+=1.59

func _gu_revetment(f: Transform3D) -> void:
	# Sawn cap over coursed limestone below the school lawn. The face is
	# fitted to the falling grade, ending short of the school entrance.
	var last := Vector3.ZERO
	for i in 67:
		var u := -58.+i
		var p := ground_frame(f,u,1.274).origin
		var h := smoothstep(-59.,-44.,u)*minf(1.48,maxf(.53,ground_frame(f,u,-2.61).origin.y-p.y+.267))
		p.y+=h
		if i:
			var centre := (p+last)*.5
			var q := Transform3D(f.basis,centre)
			part(q,Vector3(0,-2.19,0),1.002,2.16,.411,Color("9f8972"),"stone")
			rod(last-U*.044,p-U*.044,.132,Color("c6aa8a"),"stone",6,-1.,false)
			if not t.restoring:
				for row in 5:
					var v := -.126-.366*row
					var corner := wear.randf_range(-.21,.2)
					for s: float in [-1.,1.]:
						var l := -.494 if s<0. else corner+.007
						var r := .494 if s>0. else corner-.007
						var bottom := v-.361+wear.randf_range(.0,.037)
						var z := .217+wear.randf_range(.0,.029)
						var tint := Color("c2a887").darkened(wear.randf_range(.0,.109))
						t.quad("stone",q*Vector3(l,bottom+.042,z),q*Vector3(r,bottom,z),
							q*Vector3(r-.014,v-.043,z),q*Vector3(l+.028,v,z),tint,Rect2(u+l,v,r-l,.36))
			t.rail(Town.v2(last),Town.v2(p),-INF,maxf(last.y,p.y)+.076)
		last=p
