extends "res://game/streets/kamyshlinskaya.gd"
## Bazarny lane and Inkubatornaya from tools/market_lanes.py: rows of private
## houses, the playground with the large greenhouse beside the church and the
## shop at Inkubatornaya 1B with its mast.
const TIMBER := Color("553b30")
const RED_SIDING := Color("8a2a33")
const TEAL_ROOF := Color("2a726d")
const FRAME_WHITE := Color("dfe3e1")
const Weeds := preload("res://game/streets/weeds.gd")
# Unpaved surfaces: stone and earth of the panoramas and of the overhead picture.
const SURFACE := {"red":[Vector3(.485,.295,.18),Vector3(.30,.18,.11)],"pale":[Vector3(.445,.37,.262),Vector3(.28,.225,.155)],"light":[Vector3(.60,.475,.315),Vector3(.41,.33,.225)],"earth":[Vector3(.31,.265,.20),Vector3(.21,.17,.12)]}

func finish() -> void:
	var set_: Dictionary=t.d.market_lanes
	dice.seed=1014
	for row_: Dictionary in set_.rows:
		for item: Dictionary in row_.extra:
			var r: Array=item.rect
			home(frame_of(r,t.world.ground(r[0],r[1])+.12),r[2],r[3],item.kam)
		for g: Dictionary in row_.garages:lockup(g)
		for f: Dictionary in row_.fences:fence(f)
		for g: Dictionary in row_.gates:gate(g)
		for p: Array in row_.pipes:gas(p)
		Grass.plant(self,row_.tufts,1014)
	hothouse(set_.yard)
	for q: Array in set_.yard.tents:tent(q)
	slide(set_.yard.slide)
	for p: Array in set_.poles:timber_post(p,TIMBER)
	for p: Array in set_.concrete:timber_post(p,Color("a9a397"))
	var line := []
	for p: Array in set_.poles:line.append([p[0],p[1],float(p[2])-.05])
	overhead(line)
	mast(set_.mast)
	for row_: Array in set_.posts:
		line=[]
		for p: Array in row_:
			line_post(p)
			line.append([p[0],p[1],float(p[2])-.08])
		overhead(line)
	rubble_heap(set_.rubble)
	bar_frame(set_.frame)
	for q: Array in set_.singles:single(q)
	for q: Array in set_.arcs:arc_lamp(q)
	for r: Array in set_.crossed:crossed(r)
	booth(set_.booth)
	booth(set_.box)
	Grass.plant(self,set_.weeds,1105,1.7)
	Weeds.plant(self,set_.herbs,1106)
	gravel_mats()
	if not t.restoring:
		for q: Array in set_.surfaces:gravel(q[0],q[1])
	for h: Dictionary in t.world.city.houses:
		if int(h.id)==-400024:cellar(h)
	for r: Array in set_.rails:railing(r)
	for r: Array in set_.bars:railing(r,Color("2c3032"))
	for r: Array in set_.yard.fence:railing(r,Color("202225"),true)

# The town restored from its cache looks these up without laying the gravel again.
func gravel_mats() -> void:
	for tone: String in SURFACE:
		var m := ShaderMaterial.new()
		m.shader=preload("res://game/sh/podlesny_gravel.gdshader")
		m.set_shader_parameter("mineral",preload("res://tex/gravel_floor_02_d.jpg"))
		m.set_shader_parameter("relief",preload("res://tex/gravel_floor_02_n.jpg"))
		m.set_shader_parameter("stone",SURFACE[tone][0])
		m.set_shader_parameter("earth",SURFACE[tone][1])
		t.mats["lane_"+tone]=m

# Height of the drawn ground of the outer city: its cells of four metres are
# split into two flat halves, the higher split keeps the gravel above the grass.
func over(x: float, z: float) -> Vector3:
	var a := (x-t.world.WEST)*.25
	var b := (z-t.world.NORTH)*.25
	var x0: float=t.world.WEST+floorf(a)*4.
	var z0: float=t.world.NORTH+floorf(b)*4.
	a-=floorf(a)
	b-=floorf(b)
	var p: float=t.world.ground(x0+.01,z0+.01)
	var q: float=t.world.ground(x0+3.99,z0+.01)
	var r: float=t.world.ground(x0+.01,z0+3.99)
	var s: float=t.world.ground(x0+3.99,z0+3.99)
	var one := p+(q-p)*a+(s-q)*b if a>b else p+(r-p)*b+(s-r)*a
	var two := p+(q-p)*a+(r-p)*b if a+b<1. else s+(r-s)*(1.-a)+(q-s)*(1.-b)
	return Vector3(x,maxf(one,two),z)

# Gravel lanes of Podlesny and Zarechnaya. Rows across the lane: x, z, unit
# normal, half widths, fade.
func gravel(tone: String, rows: Array) -> void:
	var name_ := "lane_"+tone
	var before := []
	var hues := []
	var run := 0.
	var last := Vector2.ZERO
	for q: Array in rows:
		var row := []
		var now := []
		var here := Vector2(q[0],q[1])
		if before.size():run+=here.distance_to(last)
		last=here
		for k: Array in [[-1.,1.1,1.],[-1.,0.,.4],[-.62,0.,0.],[0.,0.,0.],[.62,0.,0.],[1.,0.,.4],[1.,1.1,1.]]:
			var w: float=k[0]*float(q[4] if k[0]<0. else q[5])+signf(k[0])*k[1]
			row.append(over(q[0]+q[2]*w,q[1]+q[3]*w)+U*(.07-.045*k[1]))
			now.append([Color(k[2],1.,q[6]),Vector2(w,run)])
		for k in 6 if before.size() else 0:
			var p := [before[k],before[k+1],row[k+1],row[k]]
			var c := [hues[k],hues[k+1],now[k+1],now[k]]
			if (before[k+1]-before[k]).cross(row[k]-before[k]).y<=0.:
				p=[row[k],row[k+1],before[k+1],before[k]]
				c=[now[k],now[k+1],hues[k+1],hues[k]]
			t.quad(name_,p[0],p[1],p[2],p[3],Color.WHITE,Rect2(0,0,1,1))
			var part_: Town.Batch=t.parts["%s|%d|%d"%[name_,floori(p[0].x/Town.TILE),floori(p[0].z/Town.TILE)]]
			var n := part_.c.size()-4
			for i in 4:
				part_.c[n+i]=c[i][0]
				part_.u[n+i]=c[i][1]
		before=row
		hues=now

# Low see-through fence: two bars and thin wires between dark posts.
func panel(f: Transform3D, w: float, h: float, kind: String, col: Color, post: Color) -> void:
	if kind!="rail":
		super(f,w,h,kind,col,post)
		return
	for y: float in [.3,h-.06]:part(f,Vector3(0,y,0),w+.04,.05,.04,col,"enamel")
	for i in 3:part(f,Vector3(0,.48+i*.19,0),w+.02,.012,.012,col,"enamel")

# Sheds and garages without windows, porch and chimney.
func home(f: Transform3D, w: float, d: float, spec: Dictionary) -> void:
	if not spec.has("shed"):
		super(f,w,d,spec)
		if spec.has("middle"):
			# Double-height window under the gable.
			window_at(pos(f,0,.75,d*.5+.02),2.,2.3)
			window_at(pos(f,0,3.2,d*.5+.02),2.,2.3)
		if spec.has("balcony"):balcony(f,w,d,spec)
		# Garage door in the front wall: place along it, width, colour.
		if spec.has("garage") and not t.restoring:
			part(pos(f,spec.garage[0],0,d*.5),Vector3(0,-.75,.06),float(spec.garage[1])+.24,3.35,.16,Color("8f5a38"),"brickw")
			part(pos(f,spec.garage[0],0,d*.5),Vector3(0,-.7,.12),spec.garage[1],3.1,.12,Color(spec.garage[2]),"steel_wall")
		return
	body(f,w,d,spec.eaves,spec)
	if spec.has("hip"):hipped(f,w,d,spec.eaves,spec.rise,Color(spec.top),Color(spec.top).darkened(.2),.35)
	else:pitched(f,w,d,spec.eaves,[Vector2(1,0),Vector2(0,spec.rise)],spec,Color(spec.top),.3)
	if t.restoring:return
	if spec.has("door_"):
		part(pos(f,float(spec.get("door_at",0.)),0,d*.5),Vector3(0,.12,.03),3.1,2.45,.08,Color(spec.door_),"steel_wall")
		return
	var wide := 2.6 if w>7. else 1.1
	var leaf := Color(spec.wall).darkened(.35)
	part(pos(f,-w*.2,0,d*.5),Vector3(0,.42,.03),wide,2.05,.08,leaf,"planks" if spec.fabric=="planks" else "steel_wall")

# Brick bay with a grey door under a glazed loggia with its own dark gable.
func balcony(f: Transform3D, w: float, d: float, spec: Dictionary) -> void:
	var g := pos(f,0,0,d*.5+.5)
	rect(g,4.2,1.4)
	if t.restoring:return
	var brick := Color("b39a7a")
	part(g,Vector3(0,-1.2,0),4.2,4.1,1.3,brick,"brickw")
	part(g,Vector3(0,2.9,.15),4.3,.95,1.7,Color(spec.wall).darkened(.1),"planks")
	part(g,Vector3(0,3.85,.05),4.1,1.35,1.4,Color("4a5356"),"enamel")
	for i in 7:part(g,Vector3((i/6.-.5)*4.1,3.85,.78),.09,1.35,.1,Color("4a3226"),"planks")
	for y: float in [3.85,4.5,5.12]:part(g,Vector3(0,y,.78),4.2,.09,.1,Color("4a3226"),"planks")
	var cap := {"wall":spec.wall,"gable":"4a3226","fabric":"planks","planks":1,"verge":"3a2a22"}
	pitched(pos(g,0,0,-1.6,-PI*.5),5.,4.4,5.2,[Vector2(1,0),Vector2(0,1.35)],cap,Color("5b4438"),.3)
	part(g,Vector3(.1,.05,.68),1.05,2.1,.06,Color("8e979a"),"steel_wall")

func timber_post(p: Array, col: Color) -> void:
	var o := t.gy(p[0],p[1])
	obstacle(o,.15,6)
	if t.restoring:return
	var h: float=p[2]
	rod(o-U*.4,o+U*h,.115,col,"stone",8)
	var f := frame_of([o.x,o.z,1.,1.,.497+PI*.5],o.y)
	part(f,U*(h-.35),1.2,.09,.09,col.darkened(.15),"paint")
	for x: float in [-.5,-.17,.17,.5]:rod(f*Vector3(x,h-.27,0),f*Vector3(x,h-.12,0),.032,Color("d8d6cf"),"enamel",6)

# Arched polycarbonate over a red footing, white frame showing through.
func hothouse(v: Dictionary) -> void:
	if not t.mats.has("milk_sheet"):
		var m := ShaderMaterial.new()
		m.shader=preload("res://game/sh/hothouse.gdshader")
		t.mats.milk_sheet=m
	var r: Array=v.house
	var f := frame_of(r,0.)
	f.origin.y=ground(f.origin)-.05
	var w: float=r[2]
	var d: float=r[3]
	rect(f,w,d)
	if t.restoring:return
	var low: float=v.base
	var eave: float=v.eaves
	var rise: float=float(v.top)-eave
	part(f,Vector3(0,-1.2,0),w+.12,1.2+low,d+.12,Color("8c2f2c"),"steel_wall")
	var tint := Color("dfe6e3")
	for s: int in [-1,1]:
		_sheet(f*Vector3(s*w*.5,low,s*d*.5),f*Vector3(s*w*.5,low,-s*d*.5),f*Vector3(s*w*.5,eave,-s*d*.5),f*Vector3(s*w*.5,eave,s*d*.5),tint,d,eave-low)
	var bow := func(i: int) -> Vector2:return Vector2(-cos(PI*i/12.)*w*.5,eave+sin(PI*i/12.)*rise)
	for i in 12:
		var a: Vector2=bow.call(i)
		var b: Vector2=bow.call(i+1)
		_sheet(f*Vector3(a.x,a.y,d*.5),f*Vector3(b.x,b.y,d*.5),f*Vector3(b.x,b.y,-d*.5),f*Vector3(a.x,a.y,-d*.5),tint,.9,d)
		for s: int in [-1,1]:
			var z := d*.5*s
			if s>0:_sheet(f*Vector3(a.x,low,z),f*Vector3(b.x,low,z),f*Vector3(b.x,b.y,z),f*Vector3(a.x,a.y,z),tint,.9,3.)
			else:_sheet(f*Vector3(b.x,low,z),f*Vector3(a.x,low,z),f*Vector3(a.x,a.y,z),f*Vector3(b.x,b.y,z),tint,.9,3.)
		for k in 10:
			var z := d*(k/9.-.5)
			rod(f*Vector3(a.x,a.y,z),f*Vector3(b.x,b.y,z),.045,FRAME_WHITE,"enamel",5)
	for k in 10:
		for s: int in [-1,1]:rod(f*Vector3(s*w*.5,low,d*(k/9.-.5)),f*Vector3(s*w*.5,eave,d*(k/9.-.5)),.045,FRAME_WHITE,"enamel",5)
	for s: int in [-1,1]:
		for y: float in [low+.04,(low+eave)*.5,eave]:rod(f*Vector3(s*w*.5,y,-d*.5),f*Vector3(s*w*.5,y,d*.5),.04,FRAME_WHITE,"enamel",5)
		var z := s*(d*.5+.02)
		rod(f*Vector3(-w*.5,eave,z),f*Vector3(w*.5,eave,z),.04,FRAME_WHITE,"enamel",5)
		for x: float in [-.25,0.,.25]:
			rod(f*Vector3(x*w,low,z),f*Vector3(x*w,eave+sin(acos(absf(x)*2.))*rise,z),.045,FRAME_WHITE,"enamel",5)
		for x: int in [-1,1]:rod(f*Vector3(x*w*.5,eave,z),f*Vector3(x*w*.25,eave+rise*.8,z),.025,FRAME_WHITE,"enamel",5)
		# Two vent sashes over the eaves.
		for x: float in [-.12,.12]:
			for y: float in [.35,1.05]:rod(f*Vector3(x*w-.55,eave+y,z*1.003),f*Vector3(x*w+.55,eave+y,z*1.003),.025,FRAME_WHITE,"enamel",5)

func _sheet(a: Vector3, b: Vector3, c: Vector3, e: Vector3, col: Color, u: float, v: float) -> void:
	t.quad("milk_sheet",a,b,c,e,col,Rect2(0,0,u,v))

# Six posts, a pointed roof and a low skirt.
func tent(q: Array) -> void:
	var o := t.gy(q[0],q[1])
	var r: float=float(q[2])*.5
	var h: float=q[3]
	var col := Color(q[4])
	obstacle(o,r*.8,6)
	if t.restoring:return
	for i in 6:
		var a := PI*i/3.
		var b := PI*(i+1)/3.
		var p := o+Vector3(cos(a)*r,0,sin(a)*r)
		var m := o+Vector3(cos(b)*r,0,sin(b)*r)
		rod(p-U*.3,p+U*(h*.52),.045,Color("d5d9d8"),"enamel",6)
		var tone := col if i%2==0 else col.lerp(Color("cfd8d2"),.55)
		t.quad("paint",m*1.+U*(h*.5),p+U*(h*.5),o+U*h,o+U*h,tone,Rect2(0,0,r,r))
		t.quad("paint",p+U*(h*.5),m+U*(h*.5),o+U*(h-.03),o+U*(h-.03),tone.darkened(.2),Rect2(0,0,r,r))
		if i!=1:
			t.quad("paint",m+U*.05,p+U*.05,p+U*1.1,m+U*1.1,col,Rect2(0,0,r,1.))
			t.quad("paint",p+U*.05,m+U*.05,m+U*1.1,p+U*1.1,col.darkened(.2),Rect2(0,0,r,1.))

# Platform with a half-round red hood and a pale chute towards the lane.
func slide(q: Array) -> void:
	var o := t.gy(q[0],q[1])
	var f := Transform3D(Basis(U,2.2),o)
	var h: float=q[2]
	rect(f,1.6,1.6)
	if t.restoring:return
	for x: int in [-1,1]:
		for z: int in [-1,1]:rod(f*Vector3(x*.75,-.3,z*.75),f*Vector3(x*.75,h-.75,z*.75),.05,Color("c9cfd0"),"enamel",6)
	part(f,Vector3(0,2.1,0),1.6,.1,1.6,Color("8d9698"),"enamel")
	for i in 8:
		var a := PI*i/8.
		var b := PI*(i+1)/8.
		var u := Vector2(-cos(a)*.95,h-.8+sin(a)*.8)
		var v := Vector2(-cos(b)*.95,h-.8+sin(b)*.8)
		var col := Color("b51f2e") if i>1 else Color("d9dcda")
		t.quad("enamel",f*Vector3(u.x,u.y,1.),f*Vector3(v.x,v.y,1.),f*Vector3(v.x,v.y,-1.),f*Vector3(u.x,u.y,-1.),col,Rect2(0,0,1.,1.))
		t.quad("enamel",f*Vector3(v.x,v.y,1.),f*Vector3(u.x,u.y,1.),f*Vector3(u.x,u.y,-1.),f*Vector3(v.x,v.y,-1.),col.darkened(.25),Rect2(0,0,1.,1.))
	for i in 6:
		var a := i/6.
		var b := (i+1)/6.
		var y0 := lerpf(2.15,.35,a*a*(3.-2.*a))
		var y1 := lerpf(2.15,.35,b*b*(3.-2.*b))
		var p := f*Vector3(0,y0,.8+a*3.6)
		var m := f*Vector3(0,y1,.8+b*3.6)
		var side := f.basis.x*.36
		t.quad("enamel",p-side,m-side,m+side,p+side,Color("d8cfa6"),Rect2(0,0,.7,.7))
		t.quad("enamel",m-side,p-side,p+side,m+side,Color("b9b08c"),Rect2(0,0,.7,.7))
		for s: int in [-1,1]:rod(p+side*s+U*.12,m+side*s+U*.12,.06,Color("d2a83a"),"enamel",5)

# Ribbed slender tube, a caged ladder beside it and three rows of aerials on top.
func mast(q: Array) -> void:
	var o := t.gy(q[0],q[1])
	obstacle(o,.7,8)
	if t.restoring:return
	var h: float=q[2]
	var f := Transform3D(Basis(U,.31),o)
	part(f,Vector3(0,-.6,0),2.2,.8,2.2,Color("8f8c84"),"stone")
	var zinc := Color("aab0b2")
	var top := h-2.6
	for i in 5:
		var y0 := top*i/5.
		var y1 := top*(i+1)/5.
		rod(o+U*y0,o+U*y1,.3-.02*i,zinc,"enamel",12)
	for i in int(top/1.2):rod(o+U*(i*1.2+.6),o+U*(i*1.2+.64),.335-.016*i/3.,zinc.darkened(.28),"enamel",12)
	# Ladder with hoops, open to the sky.
	var side := f.basis.x*-1.
	var back := f.basis.z
	var foot := o+side*.42
	for z: float in [-.21,.21]:
		rod(foot+back*z+U*.3,foot+back*z+U*(top+.6),.026,zinc.darkened(.3),"enamel",5)
		rod(foot+side*.62+back*z+U*2.6,foot+side*.62+back*z+U*(top+.6),.02,zinc.darkened(.3),"enamel",4)
	for i in int(top/.34):
		var y := .5+i*.34
		rod(foot-back*.21+U*y,foot+back*.21+U*y,.016,zinc.darkened(.3),"enamel",4)
	for i in int((top-2.6)/.9):
		var y := 2.6+i*.9
		for z: float in [-.21,.21]:rod(foot+back*z+U*y,foot+side*.62+back*z+U*y,.018,zinc.darkened(.3),"enamel",4)
		rod(foot+side*.62-back*.21+U*y,foot+side*.62+back*.21+U*y,.018,zinc.darkened(.3),"enamel",4)
	# Platform ring, sector aerials and whips.
	ring(o+U*top,U,.86,.035,zinc.darkened(.2),"enamel")
	ring(o+U*(top+1.5),U,.86,.03,zinc.darkened(.2),"enamel")
	rod(o+U*top,o+U*(top+2.1),.11,zinc,"enamel",10)
	for i in 6:
		var a := f.rotated_local(U,i*PI/3.)
		for y: float in [top,top+1.5]:rod(o+U*y,a*Vector3(0,y,.86),.025,zinc.darkened(.2),"enamel",5)
		rod(a*Vector3(0,top-.1,.9),a*Vector3(0,top+(2.6 if i%2==0 else 1.9),.9),.028,zinc.darkened(.25),"enamel",5)
		part(a,Vector3(0,top-.05,1.02),.3,1.75 if i%2==0 else 1.3,.14,Color("d9dcd9"),"enamel")
		if i%2==1:part(a,Vector3(.3,top+.2,.95),.26,.5,.18,Color("8e9596"),"enamel")
	# White cabinet on a low deck between the bars and the wall.
	var c := pos(f,1.6,0,-3.3)
	c.origin.y=ground(c.origin)
	part(c,Vector3(0,-.2,0),2.2,.45,1.3,Color("8b8a86"),"stone")
	part(c,Vector3(.2,.25,0),.95,1.75,.75,Color("e3e5e2"),"steel_wall")
	part(c,Vector3(-.7,.25,.05),.4,1.,.6,Color("cfd3d1"),"enamel")
	rect(c,2.2,1.3)

# Broken brick and concrete banked along the track: x, z, length, width, turn.
func rubble_heap(q: Array) -> void:
	if t.restoring:return
	var rng := RandomNumberGenerator.new()
	rng.seed=1046
	var shades := [Color("cbc1b2"),Color("b8afa3"),Color("c59a85"),Color("ddd3c3"),Color("a59c90")]
	var place := func(k: float,side: float) -> Vector3:
		# The bank sways a little and thins out at both ends.
		var broad := (.86+.14*sin(k*11.+.6))*sqrt(maxf(0.,1.-pow(absf(k)*2.,3.)))
		var u := Vector2(k*float(q[2]),side*broad*.5*float(q[3])).rotated(q[4])
		return t.gy(float(q[0])+u.x,float(q[1])+u.y)
	for i in 620:
		var k := rng.randf_range(-.5,.5)
		var side := rng.randf_range(-1.,1.)
		var o: Vector3=place.call(k,side)
		var lift := .62*(1.-side*side)*(1.-pow(absf(k)*2.,4.))*(.7+.3*sin(k*21.))
		var s := rng.randf_range(.07,.24)
		var turned := Basis(U,rng.randf()*TAU)*Basis(Vector3.RIGHT,rng.randf_range(-.6,.6))*Basis(B,rng.randf_range(-.5,.5))
		part(Transform3D(turned,o+U*(lift-s*.3)),-U*s*.3,s*1.3,s*.75,s,shades[rng.randi()%5].darkened(rng.randf()*.2),"stone")
	for i in 15:
		var k := (i/14.-.5)*.88
		part(Transform3D(Basis(U,i*1.3),place.call(k,0.)),-U*.3,.55,.34+.2*(1.-pow(absf(k)*2.,4.)),.5,Color("8f8779"),"stone")

# Climbing lattice of yellow bars, its back against the fence.
func bar_frame(q: Array) -> void:
	var o := t.gy(q[0],q[1])
	var f := Transform3D(Basis(U,-.53),o)
	rect(f,q[2],q[3])
	if t.restoring:return
	var h: float=q[4]
	var col := Color("cda61c")
	for z: float in [-.5,.5]:
		for i in 9:rod(f*Vector3((i/8.-.5)*q[2],-.2,z*q[3]),f*Vector3((i/8.-.5)*q[2],h,z*q[3]),.034 if i%8==0 else .02,col,"enamel",5)
		for y: float in [.25,h*.62,h]:rod(f*Vector3(-.5*q[2],y,z*q[3]),f*Vector3(.5*q[2],y,z*q[3]),.026,col,"enamel",5)
	for x: float in [-.5,.5]:
		for i in range(1,6):rod(f*Vector3(x*q[2],-.2,(i/6.-.5)*q[3]),f*Vector3(x*q[2],h,(i/6.-.5)*q[3]),.02,col,"enamel",5)
		for y: float in [.25,h*.62,h]:rod(f*Vector3(x*q[2],y,-.5*q[3]),f*Vector3(x*q[2],y,.5*q[3]),.026,col,"enamel",5)

func single(q: Array) -> void:
	var o := t.gy(q[0],q[1])
	obstacle(o,.17,6)
	if not t.restoring:rod(o-U*.5,o+U*float(q[2]),.15,Color(q[3]),"stone",8,.1)

# Concrete post, a tube bent over its top and a small lamp: x, z, bearing of the arm.
# With a height the post is a tall tapering steel mast of one piece with the arm.
func arc_lamp(q: Array) -> void:
	var o := t.gy(q[0],q[1])
	var steel := q.size()>3
	var high: float=q[3] if steel else 5.4
	obstacle(o,.15,7)
	var f := Transform3D(Basis(U,PI-deg_to_rad(float(q[2]))),o)
	var line := []
	for i in 8:
		var a := i/7.*1.2
		line.append(f*Vector3(0,high-.1+1.95*sin(a),(3.1 if steel else 2.)*(1.-cos(a))))
	var tip := Transform3D(f.basis,line[7])
	if not t.restoring:
		if steel:rod(o-U*.4,o+U*high,.1,Color("b4babb"),"enamel",10,.052)
		else:rod(o-U*.4,o+U*high,.13,Color("a7a297"),"stone",8,.09)
		pipe(line,.045 if steel else .036,Color("b4babb") if steel else Color("8b9092"),"enamel",7)
		part(tip,Vector3(0,-.05,.2),.2,.12,.5,Color("c3c8c8"),"enamel")
		part(tip,Vector3(0,-.08,.22),.15,.04,.36,Color("dfe3e0"),"lamp")
	t.lamp_pos.append(tip*Vector3(0,-.3,.2))

# Low zinc rail with a cross in every bay.
func crossed(points: Array) -> void:
	var zinc := Color("9ba1a3")
	for i in points.size()-1:
		var a := Vector2(points[i][0],points[i][1])
		var b := Vector2(points[i+1][0],points[i+1][1])
		t.rail(a,b)
		if t.restoring:continue
		var n := maxi(1,roundi(a.distance_to(b)/2.))
		for k in n+1:
			var p := a.lerp(b,float(k)/n)
			var u := t.gy(p.x,p.y)
			if k<n or i==points.size()-2:rod(u-U*.3,u+U*1.08,.034,zinc,"enamel",6)
			if k==n:continue
			var q := a.lerp(b,(k+1.)/n)
			var w := t.gy(q.x,q.y)
			for y: float in [.2,1.02]:rod(u+U*y,w+U*y,.024,zinc,"enamel",5)
			rod(u+U*.2,w+U*1.02,.014,zinc,"enamel",4)
			rod(u+U*1.02,w+U*.2,.014,zinc,"enamel",4)

# Grey ribbed box of a transformer on blocks, pipes and insulators over it.
func booth(q: Array) -> void:
	var f := frame_of([q[0],q[1],q[2],q[3],q[4]],0.)
	f.origin.y=ground(f.origin)
	var w: float=q[2]
	var d: float=q[3]
	var h: float=q[5]
	rect(f,w,d)
	var rng := RandomNumberGenerator.new()
	rng.seed=2262
	var weeds := []
	for i in 70:
		var o := f*Vector3(rng.randf_range(-.75,.75)*w,0,d*.5+rng.randf_range(.25,2.2))
		weeds.append_array([o.x,o.z])
	Grass.plant(self,weeds,2262,1.9)
	if t.restoring:return
	var grey := Color("8f979c")
	part(f,Vector3(0,-.6,0),w-.2,1.,d-.2,Color("8f8c84"),"stone")
	part(f,Vector3(0,.4,0),w,h-.4,d,grey,"enamel")
	part(f,Vector3(0,h-.62,d*.5+.005),w-.1,.55,.03,grey.darkened(.42),"steel_wall")
	for i in 4:part(f,Vector3((i-1.5)*w*.2,1.28,d*.5+.01),w*.17,.09,.02,Color("2b2d2f"),"enamel")
	part(f,Vector3(0,h,0),w+.14,.09,d+.14,grey.darkened(.2),"enamel")
	for y: float in [h-.66]:part(f,Vector3(0,y,d*.5+.02),w+.02,.09,.05,grey.darkened(.18),"enamel")
	for i in 5:part(f,Vector3((i/4.-.5)*(w-.1),.42,d*.5+.02),.06,h-.45,.05,grey.darkened(.18),"enamel")
	var rust := Color("5b4436")
	for x: int in [-1,1]:
		for z: int in [-1,1]:rod(f*Vector3(x*w*.4,h,z*d*.35),f*Vector3(x*w*.4,h+1.,z*d*.35),.042,rust,"enamel",5)
		rod(f*Vector3(x*w*.4,h+1.,-d*.35),f*Vector3(x*w*.4,h+1.,d*.35),.042,rust,"enamel",5)
	for z: int in [-1,1]:
		rod(f*Vector3(-w*.4,h+1.,z*d*.35),f*Vector3(w*.4,h+1.,z*d*.35),.042,rust,"enamel",5)
		for x: float in [-.8,0.,.8]:rod(f*Vector3(x,h+1.,z*d*.35),f*Vector3(x,h+1.22,z*d*.35),.04,Color("7a3a28"),"enamel",6)

# Corner house of Lesnaya and Nagornaya: garage in the plinth, stair with a
# plastered parapet up to the door in the gable. Panorama of 25.05.2025.
func cellar(h: Dictionary) -> void:
	var r: Array=h.rect
	var f := frame_of(r,float(h.y))
	var w: float=r[2]
	var d: float=r[3]
	var plinth := Color("dcc08e")
	if not t.restoring:
		var g := pos(f,w*.5-2.,0,d*.5)
		var low := minf(0.,ground(g*Vector3(0,0,1.))-f.origin.y)
		part(g,Vector3(0,low+.02,.03),2.7,2.3-low*.5,.06,Color("e2e5e4"),"enamel")
		for i in 4:part(g,Vector3(0,low+.5+i*.5,.065),2.66,.025,.02,Color("b9bebe"),"enamel")
		part(f,Vector3(0,3.02,0),w+.2,.14,d+.2,plinth.lightened(.12),"stone")
	# Stair along the gable towards Nagornaya.
	var e := pos(f,w*.5,0,0,PI*.5)
	var x := 2.-1.
	var top := 3.05
	var steps := 0
	while steps<24:
		var foot := e*Vector3(x-(steps+1)*-.3,0,.62)
		if top-(steps+1)*.17<=ground(foot)-f.origin.y+.05:break
		steps+=1
	for i in steps:
		var y := top-(i+1)*.17
		var s := pos(e,x+(i+.5)*.3,0,.62)
		t.add_deck(s,.3,1.2,f.origin.y+y)
		if t.restoring:continue
		part(s,Vector3(0,y-.9,0),.3,.9,1.2,Color("a7a196"),"stone")
	var long_ := steps*.3
	t.rail(Vector2((e*Vector3(x,0,1.3)).x,(e*Vector3(x,0,1.3)).z),Vector2((e*Vector3(x+long_,0,1.3)).x,(e*Vector3(x+long_,0,1.3)).z))
	if t.restoring:return
	for i in steps:
		var y := top-(i+.5)*.17
		part(pos(e,x+(i+.5)*.3,0,1.3),Vector3(0,y-2.6,0),.302,3.45,.16,plinth,"stone")

# Dark red bars without a footing on the lane side of the shop, black ones on a
# red footing round the playground.
func railing(points: Array, col := Color("5b2528"), foot := false) -> void:
	for i in points.size()-1:
		var a := t.gy(points[i][0],points[i][1])
		var b := t.gy(points[i+1][0],points[i+1][1])
		t.rail(Vector2(a.x,a.z),Vector2(b.x,b.z))
		if t.restoring:continue
		var n := maxi(1,roundi(a.distance_to(b)/2.4))
		if foot:
			for k in n:
				var u := a.lerp(b,float(k)/n)
				var v := a.lerp(b,float(k+1)/n)
				var q := u.lerp(v,.5)
				var turn_ := Basis(U,atan2(-(v.z-u.z),v.x-u.x))
				part(Transform3D(turn_,Vector3(q.x,minf(u.y,v.y),q.z)),Vector3(0,-.4,0),Vector2(v.x-u.x,v.z-u.z).length()+.02,.4+absf(v.y-u.y)+.16,.2,Color("7c2f2c"),"stone")
		for k in n+1:
			var p := a.lerp(b,float(k)/n)
			if foot:part(Transform3D(Basis(U,.497),p),Vector3(0,-.3,0),.1,2.2,.1,col,"enamel")
			rod(p-U*.3,p+U*1.9,.04,col,"enamel",6)
		for y: float in [.25,1.65]:rod(a+U*y,b+U*y,.025,col,"enamel",5)
		var m := roundi(a.distance_to(b)/.19)
		for k in m:
			var p := a.lerp(b,(k+.5)/m)
			rod(p+U*.2,p+U*1.7,.011,col,"enamel",3)

# Shop: long red front, sheet parapet leaning back, brick porch under a gable.
func shop(b: Dictionary) -> void:
	var f := frame_of(b.rect,float(b.y))
	var w: float=b.rect[2]
	var d: float=b.rect[3]
	var main := 13.2
	var g := pos(f,0,0,-d*.5,PI)
	var body := pos(g,0,0,-main*.5)
	rect(body,w,main)
	rect(pos(g,-4.4,0,-main-(d-main)*.5),w-10.,d-main)
	rect(pos(g,0,0,.7),4.6,1.4)
	if t.restoring:return
	part(body,Vector3(0,-1.6,0),w+.08,1.78,main+.08,Color("6f6a64"),"stone")
	part(body,Vector3(0,.18,0),w,2.72,main,RED_SIDING,"siding_wall")
	part(pos(g,-4.4,0,-main-(d-main)*.5),Vector3(0,-1.4,0),w-10.,4.1,d-main,Color("9b9791"),"brickw")
	part(pos(g,-4.4,0,-main-(d-main)*.5),Vector3(0,2.7,0),w-9.6,.12,d-main+.3,Color("a4adb0"),"steel_wall")
	# Parapet on four sides and the pale deck behind it.
	var y0 := 2.78
	var y1 := 4.05
	for i in 4:
		var q := pos(body,0,0,0,i*PI*.5)
		var x := (w if i%2==0 else main)*.5
		var z := (main if i%2==0 else w)*.5
		t.quad("steel_wall",q*Vector3(-x-.32,y0,z+.32),q*Vector3(x+.32,y0,z+.32),q*Vector3(x-.18,y1,z-.18),q*Vector3(-x+.18,y1,z-.18),TEAL_ROOF,Rect2(0,0,x*2.,1.4))
		part(q,Vector3(0,y0-.1,z+.17),x*2.+.6,.1,.34,TEAL_ROOF.darkened(.3),"enamel")
	part(body,Vector3(0,3.5,0),w-.2,.42,main-.2,Color("b0b8ba"),"steel_wall")
	# Porch.
	var p := pos(g,0,0,1.4)
	var brick := Color("8c4c38")
	part(p,Vector3(0,-1.4,-.7),4.6,4.5,1.4,brick,"brickw")
	t.quad("brickw",p*Vector3(-2.3,3.1,.0),p*Vector3(2.3,3.1,.0),p*Vector3(0,4.75,.0),p*Vector3(0,4.75,.0),brick,Rect2(0,0,4.6,1.7))
	for s: int in [-1,1]:
		var a := p*Vector3(s*2.62,2.92,.25)
		var c := p*Vector3(s*2.62,2.92,-4.4)
		var m := p*Vector3(0,4.86,-4.4)
		var n := p*Vector3(0,4.86,.25)
		if s>0:t.quad("steel_wall",a,c,m,n,TEAL_ROOF,Rect2(0,0,4.6,3.2))
		else:t.quad("steel_wall",c,a,n,m,TEAL_ROOF,Rect2(0,0,4.6,3.2))
	part(p,Vector3(-.55,.08,.03),1.5,2.15,.08,Color("28384e"),"paint")
	part(p,Vector3(-.55,.5,.08),1.1,1.5,.02,Color("56636b"),"enamel")
	window_at(pos(p,1.35,.75,.0),1.15,1.5)
	part(p,Vector3(0,2.5,.04),.9,.4,.05,Color("c9c6bd"),"paint")
	part(p,Vector3(0,-.5,.75),3.4,.55,1.5,Color("9b978f"),"stone")
	# Glazed trading front to the right of the porch, a blind door after it.
	for i in 4:window_at(pos(g,3.35+i*1.36,.45,.0),1.24,1.95)
	part(g,Vector3(8.8,.1,.03),1.2,2.15,.07,Color("6b4a3a"),"paint")
	# Weathered canvas over the parapet and blue boards on the edge of the roof.
	t.quad("paint",g*Vector3(2.5,y0+.03,.37),g*Vector3(9.5,y0+.03,.37),g*Vector3(9.5,y1+.02,-.12),g*Vector3(2.5,y1+.02,-.12),Color("a7aba9"),Rect2(0,0,7.,1.4))
	# Cut-out blue letters on two rails run over the whole canvas. The words
	# are not legible in the pictures, so only their rhythm is given.
	var x0 := 2.
	for i in 19:
		var wide := .34+.09*sin(i*2.7)
		if i!=4:
			part(g,Vector3(x0+wide*.5,y1+.14,-.3),wide,.17,.1,Color("2b63ad"),"paint")
			part(g,Vector3(x0+.06,y1+.14,-.3),.12,.78,.1,Color("2b63ad"),"paint")
			if i%3!=1:part(g,Vector3(x0+wide-.06,y1+.14,-.3),.12,.78,.1,Color("2b63ad"),"paint")
			if i%3!=0:part(g,Vector3(x0+wide*.5,y1+.75,-.3),wide,.17,.1,Color("2b63ad"),"paint")
			if i%2==0:part(g,Vector3(x0+wide*.5,y1+.45,-.3),wide,.14,.1,Color("2b63ad"),"paint")
		x0+=wide+.08
	for y: float in [.22,.8]:rod(g*Vector3(1.9,y1+y,-.38),g*Vector3(x0,y1+y,-.38),.025,IRON,"enamel",5)
	for i in 5:rod(g*Vector3(lerpf(2.1,x0-.2,i/4.),y1-.3,-.4),g*Vector3(lerpf(2.1,x0-.2,i/4.),y1+.9,-.4),.03,IRON,"enamel",5)
	# Closed openings and boards to the left.
	for q: Array in [[-4.6,2.2,"6d3a38"],[-8.2,2.4,"6d3a38"],[-13.6,2.4,"59403c"]]:part(g,Vector3(q[0],.25,.03),q[1],2.,.07,Color(q[2]),"steel_wall")
	part(g,Vector3(-5.6,y0+.35,.36),3.4,.5,.06,Color("c4c8c6"),"paint")
	part(g,Vector3(-5.8,2.25,.08),3.6,.42,.05,Color("b23a3a"),"paint")
	rod(g*Vector3(w*.5-.14,-.2,.1),g*Vector3(w*.5-.14,y0,.1),.055,Color("c9cdcb"),"enamel",7)
