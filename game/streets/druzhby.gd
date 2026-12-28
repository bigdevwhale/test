extends "res://game/streets/shkolnaya.gd"
## Cottages 9-14 of Druzhby Narodov, one by one after the panoramas of
## 25 May 2025. Volumes, openings and sources: tools/druzhby_homes.py.
const HALF_PI := PI*.5
const TRIM := Color("e9e6df")

func replace_house(b: Dictionary) -> bool:
	if not b.has("druzhby"):return false
	# Needed for the cached town as well, before its tiles are mounted.
	if not t.mats.has("amber"):
		# Coloured polycarbonate lets the light through and glows from below.
		var sheet_ := StandardMaterial3D.new()
		sheet_.vertex_color_use_as_albedo=true
		sheet_.vertex_color_is_srgb=true
		sheet_.albedo_color=Color(1.05,1.08,.2,.9)
		sheet_.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		sheet_.backlight_enabled=true
		sheet_.backlight=Color(.5,.17,.0)
		sheet_.roughness=.75
		sheet_.metallic_specular=.08
		t.mats.amber=sheet_
	if not t.mats.has("rubble"):
		preload("res://game/lower_shore.gd").stones(t,"rubble",Color(.92,.84,.7),.12,-400.)
	dice.seed=int(b.id)*31+1145
	var f := frame_of(b.rect,float(b.y))
	var row: Dictionary=b.druzhby
	for p: Dictionary in row.parts:volume(f,p,Color(row.base))
	for q: Array in row.posts:
		var foot := f*Vector3(q[0],0,q[1])
		obstacle(foot,.07,6)
		if not t.restoring:rod(Vector3(foot.x,ground(foot)-.2,foot.z),f*Vector3(q[0],q[2],q[1]),.05,TRIM,"enamel",8)
	if row.has("lean"):lean(f,row)
	if row.has("bay"):bay(f,row)
	if row.has("portal"):portal(f,row.portal)
	if row.has("hood"):hood(f,row.hood)
	if row.has("porch"):porch(f,row.porch)
	if t.restoring:return true
	for q: Array in row.get("slopes",[]):
		sheet(f,Vector3(q[2],q[3],q[4]),Vector3(q[0],q[1],q[4]),Vector3(q[0],q[1],q[5]),Vector3(q[2],q[3],q[5]),Color(row.slope_top))
	if row.has("slope_face"):gable_front(f,row.slope_face)
	if row.has("stack"):
		var q: Array=row.stack
		var g := pos(f,q[0],0,q[1])
		var col := Color(q[3])
		part(g,Vector3(0,float(q[2])-3.2,0),1.,3.2,.66,col,"steel_wall")
		part(g,Vector3(0,q[2],0),1.14,.08,.8,col.darkened(.3),"enamel")
	var at: Array=row.plate
	var g := pos(f,at[0],at[2],float(at[1])+.09)
	preload("res://game/streets.gd").plate(t,g,"улица Дружбы Народов, "+str(b.number),1.05,.24)
	return true

func side_of(f: Transform3D,w: float,d: float,side: int) -> Transform3D:
	match side:
		1:return pos(f,w*.5,0,0,HALF_PI)
		2:return pos(f,0,0,-d*.5,PI)
		3:return pos(f,-w*.5,0,0,-HALF_PI)
	return pos(f,0,0,d*.5)

func volume(house: Transform3D,p: Dictionary,base: Color) -> void:
	var w: float=p.box[2]
	var d: float=p.box[3]
	var h: float=p.h
	var f := pos(house,p.box[0],0,p.box[1])
	var wall := Color(p.wall)
	var open := p.has("hole")
	rect(f,w,d)
	if not t.restoring:
		part(f,Vector3(0,-2.4,0),w+.1,2.4+(.0 if p.has("door") else .55),d+.1,base,"stone")
		walls(f,w,h,d,wall,p.fabric)
		if p.has("belt"):
			for k: int in [0,1,3]:
				var s := side_of(f,w,d,k)
				var long_: float=w if k==0 else d
				part(s,Vector3(0,p.belt,0),long_,.09,.1,wall.lightened(.12),"brickw")
				for i in int(long_/.42):part(s,Vector3(-long_*.5+.3+i*.42,float(p.belt)-.12,0),.13,.12,.09,wall.lightened(.12),"brickw")
		if p.has("trim"):
			for x: int in [-1,1]:part(f,Vector3(x*(w*.5-.16),.1,d*.5-.15),.36,h-.1,.36,Color(p.trim),"plaster")
		if p.has("piers"):
			for x: int in [-1,1]:
				for k in 3:part(f,Vector3(x*(w*.5-.12-k*.2),.0,d*.5+.02),.13,h,.12,Color(p.piers),"brickw")
	match String(p.roof):
		"hip":hipped(f,w,d,h,p.rise,Color(p.top),Color(p.verge),p.get("over",.6))
		"s":clipped(f,w,d,h,p)
		"d":clipped(pos(f,0,0,0,-HALF_PI),d,w,h,p)
	if p.has("flat") and not t.restoring:
		part(pos(f,0,h+.1,0).rotated_local(R,.06),Vector3.ZERO,w+.5,.14,d+.7,Color(p.flat),"steel_wall")
	var frame_ := wall.lightened(.18)
	for q: Array in p.get("win",[]):
		var s := side_of(f,w,d,int(q[0]))
		if not t.restoring and p.fabric=="brickw":
			part(s,Vector3(q[1],float(q[2])-.24,.0),float(q[3])+.46,float(q[4])+.5,.07,frame_ if wall.v>.7 else wall.lightened(.09),"brickw")
		window_at(pos(s,q[1],q[2],.03),q[3],q[4])
	var front := side_of(f,w,d,0)
	if p.has("strip"):
		var q: Array=p.strip
		var one := float(q[2])/int(q[4])
		for i in int(q[4]):window_at(pos(front,float(q[0])+(i-(int(q[4])-1)*.5)*one,q[1],.03),one-.1,q[3])
	if t.restoring:return
	if p.has("door"):
		# Sectional garage door in a coloured frame.
		var q: Array=p.door
		var g := pos(front,q[0],0,0)
		part(g,Vector3(0,-.3,.0),float(q[1])+.4,float(q[2])+.5,.12,Color(q[4]),"paint")
		part(g,Vector3(0,-.3,.05),q[1],float(q[2])+.3,.08,Color(q[3]),"paint")
		for k in range(1,5):part(g,Vector3(0,float(q[2])*k/5.,.095),q[1],.025,.012,Color(q[3]).darkened(.35),"enamel")
	if p.has("leaf"):
		var q: Array=p.leaf
		var g := pos(front,q[0],.35,0)
		part(g,Vector3(0,-.1,.02),float(q[1])+.22,float(q[2])+.22,.1,Color(q[3]).darkened(.3),"paint")
		part(g,Vector3(0,0,.07),q[1],q[2],.06,Color(q[3]),"paint")
		part(g,Vector3(0,.95,.11),float(q[1])*.55,.85,.02,Color("5d686a"),"enamel")
		part(g,Vector3(0,-.75,.6),float(q[1])+1.2,.7,1.2,AGED,"stone")
	if open:
		var q: Array=p.hole
		part(front,Vector3(q[0],-.1,.02),q[1],q[2],.06,Color("2c2824"),"paint")

func walls(f: Transform3D,w: float,h: float,d: float,wall: Color,fabric: String) -> void:
	if fabric!="rubble":
		part(f,Vector3.ZERO,w,h,d,wall,fabric)
		return
	# Flat pale stones of irregular outline, the texture of the pond slope.
	for k in 4:
		var s := side_of(f,w,d,k)
		var half := (w if k%2==0 else d)*.5
		stone_face(s,-half,half,0.,h)

func stone_face(s: Transform3D,x0: float,x1: float,y0: float,y1: float) -> void:
	preload("res://game/lower_shore.gd").masonry(t,"rubble",s*Vector3(x0,y0,0),s*Vector3(x1,y0,0),s*Vector3(x1,y1,0),s*Vector3(x0,y1,0),
		[Vector2(x0+3.,y0),Vector2(x1+3.,y0),Vector2(x1+3.,y1),Vector2(x0+3.,y1)],s.basis.z,s.basis.z)

## Two slopes along local X. The tops of the gables lean back as small hips,
## cut is their share of the height.
func clipped(f: Transform3D,w: float,d: float,h: float,p: Dictionary) -> void:
	if t.restoring:return
	var tint := Color(p.top)
	var verge := Color(p.verge)
	var rise: float=p.rise
	var cut: float=p.clip
	var over: float=p.get("over",.5)
	var fall := rise/(d*.5)
	var x := w*.5+over
	var z := d*.5+over
	var y0 := h-fall*over+.1
	var yt := h+rise+.1
	var ym := yt-rise*cut
	# Seen from the street the top of no. 11 is level: a low cap, not a point.
	if p.has("cap"):yt=ym+float(p.cap)
	var zm := d*.5*cut
	var xt := x-zm*1.15
	var gable := Color(p.get("gable",p.wall))
	var fabric: String=p.get("gfabric",p.fabric if p.fabric!="rubble" else "siding_wall")
	var thick: float=p.get("edge",.14)
	var low := U*thick
	for s: int in [-1,1]:
		# The slope on the left of the tower in no. 11 runs further down.
		var ez := z
		var ey := y0
		if p.has("extend") and s>0:
			ez=d*.5+float(p.extend)
			ey=h-fall*float(p.extend)*.72+.1
		var a := f*Vector3(-s*x,ey,s*ez)
		var b := f*Vector3(s*x,ey,s*ez)
		var c := f*Vector3(s*x,ym,s*zm)
		var e := f*Vector3(-s*x,ym,s*zm)
		var m := f*Vector3(s*xt,yt,0)
		var n := f*Vector3(-s*xt,yt,0)
		var long_ := Vector2(ez-zm,ym-ey).length()
		t.quad("steel_wall",a,b,c,e,tint,Rect2(0,0,x*2.,long_))
		t.quad("steel_wall",e,c,m,n,tint,Rect2(0,0,x*2.,Vector2(zm,yt-ym).length()))
		t.quad("paint",b-low,a-low,e-low,c-low,verge,Rect2(0,0,x*2.,long_))
		t.quad("paint",a-low,b-low,b,a,verge,Rect2(0,0,x*2.,.14))
		t.quad("paint",b-low,c-low,c,b,verge.darkened(.05),Rect2(0,0,long_,.14))
		t.quad("paint",e-low,a-low,a,e,verge.darkened(.05),Rect2(0,0,long_,.14))
		rod(a+f.basis.z*.06*s,b+f.basis.z*.06*s,.055,verge,"enamel",6)
		# Small hip.
		var q0 := f*Vector3(s*x,ym,zm*s)
		var q1 := f*Vector3(s*x,ym,-zm*s)
		t.quad("steel_wall",q0,q1,m,m,tint,Rect2(0,0,zm*2.,zm*1.5))
		t.quad("paint",q0-low,q1-low,q1,q0,verge,Rect2(0,0,zm*2.,.14))
		t.quad("paint",q1-low,q0-low,f*Vector3(s*(x-over),ym-.14,zm*s),f*Vector3(s*(x-over),ym-.14,-zm*s),verge,Rect2(0,0,zm*2.,over))
		rod(q0,m,.05,tint.darkened(.12),"enamel",6)
		rod(q1,m,.05,tint.darkened(.12),"enamel",6)
		# Wall up to the hip.
		var gx := s*w*.5
		var half := d*.5
		var hb := h-.01
		var hm := h+rise*(1.-cut)
		for k: int in [-1,1]:
			# Left and right halves, brick courses stay level.
			var l0 := f*Vector3(gx,hb,-half*k)
			var r0 := f*Vector3(gx,hb,0)
			var r1 := f*Vector3(gx,hm,0)
			var l1 := f*Vector3(gx,hm,-zm*k)
			var turn := s*k<0
			gable_quad(fabric,l0,r0,r1,l1,half,zm,hb,hm,gable,turn)
	rod(f*Vector3(-xt,yt+.02,0),f*Vector3(xt,yt+.02,0),.075,tint.darkened(.12),"enamel",7)

func gable_quad(mat: String,l0: Vector3,r0: Vector3,r1: Vector3,l1: Vector3,half: float,zm: float,y0: float,y1: float,col: Color,turn: bool) -> void:
	if turn:t.quad(mat,l0,r0,r1,l1,col,Rect2(0,0,half,y1-y0))
	else:t.quad(mat,r0,l0,l1,r1,col,Rect2(0,0,half,y1-y0))
	var q=t.parts["%s|%d|%d"%[mat,floori((l0 if turn else r0).x/Town.TILE),floori((l0 if turn else r0).z/Town.TILE)]]
	var n: int=q.u.size()
	var uv := [Vector2(-half,-y0),Vector2(0,-y0),Vector2(0,-y1),Vector2(-zm,-y1)] if turn else [Vector2(0,-y0),Vector2(half,-y0),Vector2(zm,-y1),Vector2(0,-y1)]
	for k in 4:q.u[n-4+k]=uv[k]

## One roof plane, corners at the eaves and the ridge, with a pale underside.
func sheet(f: Transform3D,a: Vector3,b: Vector3,c: Vector3,e: Vector3,tint: Color) -> void:
	# a, e lie at the eaves; b, c on the ridge. Ribs run down the slope.
	var p := f*a
	var q := f*e
	var m := f*c
	var n := f*b
	if (q-p).cross(n-p).y<0.:
		var s := p
		p=q
		q=s
		s=n
		n=m
		m=s
	var w := p.distance_to(q)
	var run := p.distance_to(n)
	var low := U*.13
	t.quad("steel_wall",p,q,m,n,tint,Rect2(0,0,w,run))
	t.quad("paint",q-low,p-low,n-low,m-low,TRIM,Rect2(0,0,w,run))
	t.quad("paint",p-low,q-low,q,p,TRIM,Rect2(0,0,w,.13))
	t.quad("paint",q-low,m-low,m,q,TRIM,Rect2(0,0,run,.13))
	t.quad("paint",n-low,p-low,p,n,TRIM,Rect2(0,0,run,.13))

func gable_front(f: Transform3D,q: Array) -> void:
	# Brick above the garage door of no. 9, both ends of the building.
	var x0 := minf(q[0],q[1])
	var x1 := maxf(q[0],q[1])
	var col := Color(q[6])
	for z: float in [float(q[2]),float(q[2])-6.8]:
		var a := f*Vector3(x0,q[3],z)
		var b := f*Vector3(x1,q[3],z)
		var tip := f*Vector3(q[4],float(q[5])-.12,z)
		var left := f*Vector3(x0,float(q[5])-(float(q[4])-x0)*.522-.12,z)
		if z==float(q[2]):
			t.quad("brickw",a,b,tip,left,col,Rect2(0,0,x1-x0,2.6))
			var u=t.parts["brickw|%d|%d"%[floori(a.x/Town.TILE),floori(a.z/Town.TILE)]]
			var n: int=u.u.size()
			u.u[n-4]=Vector2.ZERO
			u.u[n-3]=Vector2(x1-x0,0)
			u.u[n-2]=Vector2(float(q[4])-x0,-(float(q[5])-float(q[3])))
			u.u[n-1]=Vector2(0,-(left.y-a.y))
		else:t.quad("brickw",b,a,left,tip,col,Rect2(0,0,x1-x0,2.6))
	# White lining between the brick and the edge of the long slope.
	var z := float(q[2])-.02
	var a := f*Vector3(x0-3.6,float(q[5])-(float(q[4])-x0+3.6)*.522-.14,z)
	var b := f*Vector3(x0,float(q[5])-(float(q[4])-x0)*.522-.14,z)
	var c := f*Vector3(x0,2.95,z)
	t.quad("siding_wall",a,c,b,b,TRIM,Rect2(0,0,3.6,1.8))

func lean(f: Transform3D,row: Dictionary) -> void:
	# Low hipped roof over the garage and the way in, against the main walls.
	if t.restoring:return
	var q: Array=row.lean
	var tint := Color(row.lean_top)
	var x0: float=q[0]
	var x1: float=q[1]
	var front := f*Vector3(x0,q[5],q[2])
	var right := f*Vector3(x1,q[5],q[2])
	var back0 := f*Vector3(x0,q[5],q[4])
	var back1 := f*Vector3(x1,q[5],q[4])
	# Which end meets the house: the one nearer to its middle.
	var house_left := absf(x0)<absf(x1)
	var run := minf(float(q[2])-float(q[3]),(x1-x0)*.6)
	var ridge_far := f*Vector3((x1-run*.9) if house_left else (x0+run*.9),q[6],q[3])
	var ridge_near := f*Vector3(x0 if house_left else x1,q[6],q[3])
	var r0 := ridge_near if house_left else ridge_far
	var r1 := ridge_far if house_left else ridge_near
	var w := x1-x0
	var long_ := front.distance_to(r0)
	t.quad("steel_wall",front,right,r1,r0,tint,Rect2(0,0,w,long_))
	t.quad("steel_wall",back1,back0,r0,r1,tint,Rect2(0,0,w,long_))
	if house_left:t.quad("steel_wall",right,back1,r1,r1,tint,Rect2(0,0,float(q[2])-float(q[4]),long_))
	else:t.quad("steel_wall",back0,front,r0,r0,tint,Rect2(0,0,float(q[2])-float(q[4]),long_))
	var mid := (float(q[2])+float(q[4]))*.5
	part(f,Vector3((x0+x1)*.5,float(q[5])-.15,mid),w,.14,float(q[2])-float(q[4]),TRIM)
	rod(front,right,.06,TRIM,"enamel",6)
	rod(r0,r1,.06,tint.darkened(.1),"enamel",6)
	rod(right if house_left else front,ridge_far,.05,tint.darkened(.1),"enamel",6)

func bay(f: Transform3D,row: Dictionary) -> void:
	# Three-sided bay over both floors.
	var q: Array=row.bay
	var r: float=q[2]
	var h: float=q[3]
	var g := pos(f,q[0],0,float(q[1])-.9)
	obstacle(g.origin,r*.96,8)
	var side := 2.*r*tan(PI/8.)
	for i in [-1,0,1]:
		var s := pos(g,0,0,0,i*PI*.25)
		if not t.restoring:
			part(s,Vector3(0,.4,r-.2),side,h-.4,.4,Color(q[4]),"brickw")
			part(s,Vector3(0,-2.2,r-.18),side+.06,2.6,.44,Color(row.base),"stone")
			for x: int in [-1,1]:part(s,Vector3(x*(side*.5-.1),.4,r-.14),.2,h-.4,.36,Color(q[4]).darkened(.12),"brickw")
		for y: float in [1.05,4.]:window_at(pos(s,0,y,r+.03),1.7 if i==0 else .85,1.6)
	if t.restoring:return
	var peak := g*Vector3(0,h+1.5,-1.2)
	var e := (r+.7)*tan(PI/8.)
	for i in [-1,0,1]:
		var s := pos(g,0,0,0,i*PI*.25)
		var a := s*Vector3(-e,h+.02,r+.7)
		var b := s*Vector3(e,h+.02,r+.7)
		t.quad("steel_wall",a,b,peak,peak,Color(row.parts[0].top),Rect2(0,0,e*2.,r+2.))
		t.quad("paint",a-U*.13,b-U*.13,b,a,TRIM,Rect2(0,0,e*2.,.13))
		t.quad("paint",b-U*.1,a-U*.1,g*Vector3(0,h-.08,0),g*Vector3(0,h-.08,0),TRIM,Rect2(0,0,e*2.,r))

func portal(f: Transform3D,q: Array) -> void:
	# Yellow stone front with a flat arch over the way in of no. 12.
	const HONEY_ := Color("d2b57e")
	var w: float=q[1]
	var h: float=q[3]
	var g := pos(f,q[0],0,float(q[2])-.3)
	for s: int in [-1,1]:rect(pos(g,s*(w*.5-.3),0,0),.6,.6)
	rect(pos(g,-w*.5+1.05,0,0),.9,.4)
	if t.restoring:return
	for s: int in [-1,1]:part(g,Vector3(s*(w*.5-.3),-1.2,0),.62,h+1.2,.62,HONEY_,"brickw")
	part(g,Vector3(-w*.5+1.05,-1.2,0),.95,2.75,.5,HONEY_,"brickw")
	part(g,Vector3(w*.5-.85,-1.2,0),.55,2.75,.5,HONEY_,"brickw")
	part(g,Vector3(0,h-.75,0),w-1.2,.75,.55,HONEY_,"brickw")
	# Arch cut into the lintel.
	var half := w*.5-.6
	for i in 10:
		var u0 := lerpf(-1.,1.,i/10.)
		var u1 := lerpf(-1.,1.,(i+1)/10.)
		var y0 := h-1.55+.8*sqrt(maxf(0.,1.-u0*u0))
		var y1 := h-1.55+.8*sqrt(maxf(0.,1.-u1*u1))
		for z: float in [.27,-.27]:
			var a := g*Vector3(u0*half,y0,z)
			var b := g*Vector3(u1*half,y1,z)
			var c := g*Vector3(u1*half,h-.74,z)
			var e := g*Vector3(u0*half,h-.74,z)
			if z>0:t.quad("brickw",a,b,c,e,HONEY_,Rect2(u0*half,0,(u1-u0)*half,.6))
			else:t.quad("brickw",b,a,e,c,HONEY_,Rect2(u0*half,0,(u1-u0)*half,.6))
	part(g,Vector3(.35,.0,0),1.15,1.5,.05,Color("7c2029"),"steel_wall")
	part(g,Vector3(0,h-.35,.3),w*.72,.12,.05,Color("7a4a36"),"paint")
	# Low stone foot of the fence beside it goes on to the south.

func hood(f: Transform3D,q: Array) -> void:
	# Bent sheets of coloured polycarbonate over the door or the car.
	var w: float=q[2]
	var deep: float=q[3]
	var h: float=q[4]
	var rise: float=q[5]
	var tint := Color(q[6])
	var g := pos(f,q[0],0,q[1])
	for x: int in [-1,1]:
		var foot := g*Vector3(x*w*.5,0,deep*.5)
		obstacle(foot,.06,6)
		if not t.restoring:
			for z: float in [-.5,.5]:
				var p := g*Vector3(x*w*.5,h,z*deep)
				rod(Vector3(p.x,ground(p)-.2,p.z),p,.035,IRON_POST,"enamel",7)
	if t.restoring:return
	# Quarter dome: the arch stands at the wall and comes down to a straight
	# front edge. Dark ribs part the clear sheets, each sheet has its own tone.
	var n := 12
	var m := 5
	var at := func(i: int,k: int) -> Vector3:
		var a := PI*i/n
		var u := PI*.5*k/m
		return g*Vector3(-cos(a)*w*.5,h+sin(a)*rise*sin(u),deep*(.5-(1.-cos(u))*sin(a)))
	for i in n:
		for k in m:
			var p0: Vector3=at.call(i,k)
			var p1: Vector3=at.call(i+1,k)
			var p2: Vector3=at.call(i+1,k+1)
			var p3: Vector3=at.call(i,k+1)
			var tone := tint.lerp(Color("ff9d00"),.12+.5*k/m if (i/3)%2==0 else .42*k/m)
			var uv := Rect2(0,0,p0.distance_to(p1),p0.distance_to(p3))
			t.quad("amber",p0,p1,p2,p3,tone,uv)
			t.quad("amber",p1,p0,p3,p2,tone,uv)
	var rib := tint.darkened(.62)
	for i in range(0,n+1,3):
		var bow := PackedVector3Array()
		for k in m+1:bow.append(at.call(i,k)+U*.012)
		pipe(bow,.03 if i%6==0 else .018,IRON_POST if i%6==0 else rib,"enamel",6)
	for k: int in [2,m]:
		var bow := PackedVector3Array()
		for i in n+1:bow.append(at.call(i,k)+U*.012)
		pipe(bow,.03 if k==m else .016,IRON_POST if k==m else rib,"enamel",6)
	rod(g*Vector3(-w*.5,h,deep*.5),g*Vector3(w*.5,h,deep*.5),.03,IRON_POST,"enamel",6)
	if q.size()>7:
		# Small sheet over the bench on the left, slanting braces on the right.
		var a := g*Vector3(-w*.5-1.1,h-.42,deep*.5)
		var b := g*Vector3(-w*.5+.5,h-.42,deep*.5+.2)
		var c := g*Vector3(-w*.5+.8,h+.12,deep*.5-.9)
		var e := g*Vector3(-w*.5-.6,h+.12,deep*.5-.9)
		t.quad("amber",a,b,c,e,tint,Rect2(0,0,1.5,1.))
		t.quad("amber",b,a,e,c,tint.lightened(.1),Rect2(0,0,1.5,1.))
		rod(g*Vector3(w*.5,h,deep*.5),g*Vector3(w*.5+1.1,.4,deep*.5),.03,IRON_POST,"enamel",6)

func porch(f: Transform3D,q: Array) -> void:
	var g := pos(f,q[0],0,float(q[1])+float(q[3])*.5)
	for x: int in [-1,1]:
		var foot := g*Vector3(x*(float(q[2])*.5-.2),0,float(q[3])*.5-.2)
		obstacle(foot,.15,8)
		if not t.restoring:part(Transform3D(g.basis,foot),Vector3(0,-1.,0),.26,float(q[4])+1.,.26,Color("6b4238"),"plaster")
	hipped(g,float(q[2]),float(q[3]),q[4],.95,Color(q[5]),Color("6b4238"),.3)
	if t.restoring:return
	part(g,Vector3(0,-1.,0),float(q[2])-.4,1.3,q[3],AGED,"stone")
	t.add_deck(g,float(q[2])-.4,q[3],g.origin.y+.3)

## Flower bed kerbs and the clipped thujas along the fence of no. 12.
func finish_set(set_: Dictionary) -> void:
	var gen := RandomNumberGenerator.new()
	gen.seed=1145
	for line: Array in ([] if t.restoring else set_.kerbs):
		var a := Vector2(line[0][0],line[0][1])
		var b := Vector2(line[1][0],line[1][1])
		var n := maxi(1,roundi(a.distance_to(b)))
		for i in n:
			var p: Vector2=a.lerp(b,float(i)/n)
			var q: Vector2=a.lerp(b,(i+1.)/n)
			var u := t.gy(p.x,p.y)
			var v := t.gy(q.x,q.y)
			var x := u.direction_to(v)
			var z := x.cross(U).normalized()
			part(Transform3D(Basis(x,z.cross(x),z),u.lerp(v,.5)),-U*.2,u.distance_to(v)-.008,.34,.13,Color("eeece4").darkened(gen.randf()*.1),"stone")
	# Sprays are nodes of their own, planted for the cached town as well.
	if not t.hedge:return
	var sprays := []
	for q: Array in set_.thujas:
		var p := t.gy(q[0],q[1])
		var h: float=q[2]
		obstacle(p,.3,8)
		if not t.restoring:rod(p-U*.2,p+U*h*.8,.05,Color("5d4a3c"),"wood",7,.015)
		for i in 7:
			var k := i/6.
			var r := lerpf(.3,.07,k*k)
			var n: int=[5,5,5,4,4,3,1][i]
			var size := lerpf(.62,.42,k)
			for j in n:
				var out := Basis(U,j*TAU/n+i*.8).x*(r if n>1 else 0.)
				sprays.append(Transform3D(Basis(U,j*2.1+i),p+out+U*(h*(.03+.76*k))).scaled_local(Vector3(size,size*1.35,size)))
	var leaf: ArrayMesh=t.hedge.sprays[0].duplicate()
	var paint: ShaderMaterial=leaf.surface_get_material(0).duplicate()
	paint.set_shader_parameter("tint",Color(.5,.72,.36))
	leaf.surface_set_material(0,paint)
	t.many(leaf,sprays,[],150.)
