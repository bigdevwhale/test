extends "res://game/commercial.gd"
## Oil museum, Lenina 3. The long front with the glazed gable faces the
## avenue. Measured on the May 2025 panorama, scaled to the OSM contour.

const LENGTH := 30.47
const DEPTH := 12.97
const STOREY := 4.18
const EAVE := 12.72
const SAND := Color("cdb592")
const PANEL := Color("a3957c")
const RUST := Color("7d4a3a")
const GREEN := Color("2f6b56")
var hall


func raise(owner_,b: Dictionary) -> void:
	hall = owner_
	materials(int(b.id))
	var f := Transform3D(Basis(U,-2.3118),Vector3(518.34,b.y,175.30))
	var body := pos(f,0.,0.,-.5*DEPTH)
	rect(body,LENGTH,DEPTH)
	part(body,-U*5.,LENGTH+.14,5.42,DEPTH+.14,Color("696561"),"stone")
	part(body,U*.41,LENGTH,EAVE-.41,DEPTH,SAND,"cassette")
	front(f)
	for s: int in [-1,1]:
		var side := pos(f,.5*LENGTH*s,0.,-.5*DEPTH,PI*.5*s)
		hall.back(side,DEPTH,3,3,STOREY)
		for x: float in [-6.3,-2.16,2.16,6.3]:part(side,Vector3(x,.41,.05),.2,EAVE-.6,.2,RUST,"cassette")
	var rear := pos(f,0.,0.,-DEPTH,PI)
	hall.back(rear,LENGTH,3,7,STOREY)
	for i in 8:part(rear,Vector3((i-3.5)*4.33,.41,.05),.2,EAVE-.6,.2,RUST,"cassette")
	# Round glazed stair on the end towards the pond.
	var turret := body*Vector3(-.5*LENGTH-.2,0.,-1.4)
	rod(turret-U*3.,turret+U*(EAVE-1.8),2.3,Color("9ba09f"),"cassette",20)
	for i in 9:
		var q := Transform3D(f.basis*Basis(U,PI+(i-4)*.31),turret)
		window(pos(q,0.,1.4,2.27),.68,8.3,1,2.8)
	rod(turret+U*(EAVE-1.8),turret+U*(EAVE-1.5),2.45,ALU,"enamel",20)
	roof(body)
	# Entrance with the gold letters, below the narrow glass gable.
	flight(f,3.347,1.789,6,.146,Color("916f62"))
	doors(pos(f,0,.876,.316),2.438,3.118,2,FRAME,.136,2.286)
	for s: int in [-1,1]:
		part(f,Vector3(3.014*s,-.6,2.482),1.106,4.75,.663,BURGUNDY,"cassette")
		part(f,Vector3(3.775*s,-.6,2.494),.448,4.76,.728,Color("c7c9c6"),"cassette")
		part(f,Vector3(2.892*s,-.6,1.277),.441,4.85,2.29,COCOA,"cassette")
		rect(pos(f,3.207*s,0,2.46),1.642,.81)
		rect(pos(f,2.892*s,0,1.326),.454,2.364)
	part(f,Vector3(0,3.963,1.613),8.025,.322,2.464,RUST,"cassette")
	part(f,Vector3(0,4.239,1.599),8.058,.813,2.531,Color("b9bcb8"),"cassette")
	part(f,Vector3(0,5.044,1.594),8.098,.088,2.59,ZINC,"metal")
	entry_light(f,0,3.874,1.794)
	inscription(pos(f,0,4.659,2.911),"МУЗЕЙ НЕФТИ",5.383,.448,FRAME)
	part(f,Vector3(3.,1.736,2.872),.977,1.282,.065,Color("d8b578"),"enamel")
	letters("МУЗЕЙ",pos(f,3.,2.484,2.916),.542,.137,SLATE,.012)
	letters("НЕФТИ",pos(f,3.,2.323,2.916),.561,.128,SLATE,.012)
	for j in 3:part(f,Vector3(3.,2.118-.077*j,2.918),.754-j*.086,.023,.014,COCOA)
	var stand := pos(f,-14.3,0.,5.6,-2.32)
	stand.origin.y = t.world.ground(stand.origin.x,stand.origin.z)+.62
	hall.pump(stand)
	railings_(f)


func front(f: Transform3D) -> void:
	for x: float in [2.7,5.4,7.1,9.9,11.2,13.8]:
		for s: int in [-1,1]:
			part(f,Vector3(s*x,.41,.09),.24,EAVE-.62,.24,RUST,"cassette")
	for s: int in [-1,1]:
		for x: float in [4.05,8.5,12.5]:
			var w := 2.08
			part(f,Vector3(s*x,.41,.02),w+.24,EAVE-.62,.06,PANEL,"cassette")
			for k in 3:
				window(pos(f,s*x,1.2+k*STOREY,.06),w-.1,2.26,3,1.62)
	# Projecting gable: white portal round a tall green glass strip.
	var top := EAVE+.95
	var g := pos(f,0.,0.,.34)
	part(g,Vector3(0.,5.,-.2),4.9,EAVE-5.,.5,SAND,"cassette")
	var a := g*Vector3(-5.3,EAVE-.1,.1)
	var b := g*Vector3(5.3,EAVE-.1,.1)
	var c := g*Vector3(0.,EAVE+2.55,.1)
	t.quad("cassette",a,b,c,c,SAND,Rect2(0,0,10.6,2.65))
	part(g,Vector3(0.,EAVE+.9,.12),1.7,.95,.05,RUST,"cassette")
	for i in 2:
		pipe([g*Vector3(-.5+i*.1,EAVE+1.18+i*.16,.18),g*Vector3(0.,EAVE+1.42+i*.16,.18),g*Vector3(.5,EAVE+1.12+i*.16,.18)],
			.05,Color("c23a3a"),"enamel",6)
	for s: int in [-1,1]:
		part(g,Vector3(s*1.42,5.13,.16),.52,top-5.13,.42,Color("d9dbd8"),"cassette")
	part(g,Vector3(0.,top-.3,.16),3.36,.42,.42,Color("d9dbd8"),"cassette")
	part(g,Vector3(0.,5.13,.1),2.34,top-5.4,.1,SLATE)
	var teal := Color("2f8f8d")
	var rows := 5
	var h := (top-.32-5.2)/rows
	for i in rows:
		for s: int in [-1,1]:
			part(g,Vector3(s*.58,5.2+i*h+.03,.15),1.1,h-.06,.05,teal.darkened(.06*((i+s+1)%3)),"av_glazed" if t.mats.has("av_glazed") else "enamel")
		part(g,Vector3(0.,5.2+i*h,.18),2.3,.05,.05,ALU,"enamel")
	part(g,Vector3(0.,5.2,.18),.05,top-5.5,.05,ALU,"enamel")
	for s: int in [-1,1]:
		var edge := pos(g,s*2.73,EAVE+1.2,.02)
		edge.basis = edge.basis*Basis(B,-s*atan2(2.65,5.3))
		part(edge,Vector3(0.,.02,-.3),6.2,.2,1.2,FRAME,"enamel")
		part(edge,Vector3(0.,.22,-.3),6.26,.07,1.26,GREEN,"metal")


func roof(body: Transform3D) -> void:
	# Low gabled sheet roof along the avenue with a cross gable.
	var hx := .5*LENGTH+.55
	var hz := .5*DEPTH+.6
	var rise := 2.5
	var y := EAVE
	part(body,Vector3(0.,y-.16,0.),2.*hx,.18,2.*hz,FRAME,"enamel")
	for s: int in [-1,1]:
		var a := body*Vector3(-s*hx,y+.02,s*hz)
		var b := body*Vector3(s*hx,y+.02,s*hz)
		var c := body*Vector3(s*(hx-1.9),y+rise,0.)
		var d := body*Vector3(-s*(hx-1.9),y+rise,0.)
		t.quad("metal",a,b,c,d,GREEN,Rect2(0,0,2.*hx,7.5))
		t.quad("metal",b,body*Vector3(s*hx,y+.02,-s*hz),c,c,GREEN,Rect2(0,0,2.*hz,3.2))
	# The cross gable runs back into the main slope.
	var front_ := pos(body,0.,y-.1,.5*DEPTH+.4)
	var ridge := front_*Vector3(0.,2.55,0.)
	var back_ := body*Vector3(0.,y+2.45,0.)
	for s: int in [-1,1]:
		var foot := front_*Vector3(s*5.3,0.,0.)
		var heel := body*Vector3(s*5.3,y+.02,hz)
		if s<0:t.quad("metal",foot,heel,back_,ridge,GREEN,Rect2(0,0,6.,4.7))
		else:t.quad("metal",heel,foot,ridge,back_,GREEN,Rect2(0,0,6.,4.7))


func railings_(f: Transform3D) -> void:
	# Black sectional fence on the grass bank. Panels rise in an arc towards
	# paired posts. The gate stands open at the stairs from the avenue.
	var black := Color("26282a")
	var line := [Vector2(-25.,9.6),Vector2(13.2,9.6),Vector2(16.2,9.6),Vector2(27.5,9.6)]
	for part_ in [0,2]:
		var a: Vector2=line[part_]
		var b: Vector2=line[part_+1]
		var n := maxi(1,roundi(a.distance_to(b)/2.95))
		for i in n:
			var pa := f*Vector3(lerpf(a.x,b.x,float(i)/n),0.,a.y)
			var pb := f*Vector3(lerpf(a.x,b.x,float(i+1)/n),0.,a.y)
			if t.world.on(pa.x,pa.z).r>.35 or t.world.on(pb.x,pb.z).r>.35:continue
			pa.y = t.world.ground(pa.x,pa.z)
			pb.y = t.world.ground(pb.x,pb.z)
			t.rail(Town.v2(pa),Town.v2(pb))
			var along := pa.direction_to(pb)
			for p: Vector3 in [pa+along*.09,pb-along*.09]:
				rod(p-U*.3,p+U*1.92,.036,black,"enamel",6)
			var arc := PackedVector3Array()
			for j in 11:
				var u := j/10.
				arc.append(pa.lerp(pb,.03+.94*u)+U*(1.42+.38*pow(2.*u-1.,2.)))
			pipe(arc,.02,black,"enamel",5)
			for y: float in [.2,1.18]:rod(pa+along*.09+U*y,pb-along*.09+U*y,.017,black,"enamel",5)
			for j in range(1,18):
				var u := j/18.
				var p := pa.lerp(pb,.03+.94*u)
				rod(p+U*.2,p+U*(1.42+.38*pow(2.*u-1.,2.)),.009,black,"enamel",4)
