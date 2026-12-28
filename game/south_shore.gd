extends "res://game/civic.gd"
## South shore of the Lower Pond: boards beside the slabs, the beach wall, the
## white wall by the lawn, the car park fence, the boat station with its shell
## and the footbridge over the outflow. Plan and sources: tools/south_shore.py.
## What the panoramas hide (undersides, far ends, inner stairs) is estimated.
const WHITE := Color("f3f2ed")
const RAIL := Color("dcdcd6")
const GREYED := Color("9ea29d")
const SLATE := Color("8f9391")
const SLAB := Color("b9b4ab")
const RED := Color("d2402c")
const LEVEL := -20.45
var s: Dictionary

func build() -> void:
	s=t.d.south_shore
	boards()
	slabs()
	beach_wall()
	white_wall()
	lot()
	bridge()
	grasses()
	var steps := preload("res://game/ikhlas_yard.gd").new(t,260)
	steps.flight(s.west,Color("c7b3a4"),true)
	square_steps()

func v3(p: Array,y: float) -> Vector3:
	return Vector3(p[0],y,p[1])

func run(a: Vector3,b: Vector3) -> Transform3D:
	# Local X from a to b, even on a slope, origin in the middle.
	var x := a.direction_to(b)
	var z := x.cross(U).normalized()
	return Transform3D(Basis(x,z.cross(x),z),a.lerp(b,.5))

func handrail(a: Vector3,b: Vector3,col: Color,high := 1.05,rows := 4,gap := 2.4) -> void:
	var n := maxi(1,roundi(a.distance_to(b)/gap))
	for i in n+1:
		var p := a.lerp(b,float(i)/n)
		rod(p-U*.2,p+U*high,.03,col,"enamel",7)
	for i in rows:
		var y := high*(i+1.)/rows
		rod(a+U*y,b+U*y,.028 if i==rows-1 else .017,col,"enamel",7)
	t.rail(Town.v2(a),Town.v2(b))

func boards() -> void:
	# Weathered boards across the length, a low step above the slabs.
	var y := LEVEL+.2
	var a := v3(s.deck[1],y)
	var b := v3(s.deck[2],y)
	var total := a.distance_to(b)
	var along := a.direction_to(b)
	var inland := Vector3(-along.z,0,along.x)
	var gen := RandomNumberGenerator.new()
	gen.seed=6543
	var n := ceili(total/.29)
	var step := total/n
	for i in n:
		var at := (i+.5)*step
		var wide := lerpf(7.6,4.4,clampf(at/38.9,0.,1.))
		var f := Transform3D(Basis(along,U,U.cross(along)*-1.),a+along*at+inland*(wide*.5))
		f.basis=Basis(inland,U,-along)
		part(f,-U*.05,wide,.05,step-.008,GREYED.lightened(gen.randf_range(-.09,.1)),"wood")
		if i%8==0:part(f,-U*.32,wide-.1,.26,.12,GREYED.darkened(.35),"wood")
	for i in 12:
		var from := i/12.*total
		var to := (i+1)/12.*total
		var wide := lerpf(7.6,4.4,clampf((from+to)*.5/38.9,0.,1.))
		var f := Transform3D(Basis(along,U,inland),a+along*(from+to)*.5+inland*(wide*.5))
		t.add_deck(f,to-from+.02,wide,y)
	part(run(a,b),-U*.5+Vector3.ZERO,total,.46,.09,GREYED.darkened(.12),"wood")
	for i in ceili(total/3.):
		var p := a+along*(i*3.+.4)+inland*.2
		rod(p-U*1.9,p-U*.05,.09,GREYED.darkened(.3),"wood",8)
	handrail(a+along*12.4,a+along*34.,RAIL)

func slabs() -> void:
	# Pale slabs with greyer courses, about 6 and 2.5 m long on the picture.
	var y := LEVEL+.022
	var a := Vector3(594.2,y,57.6)
	var b := Vector3(686.,y,123.9)
	var along := a.direction_to(b)
	var side := Vector3(-along.z,0,along.x)
	var total := a.distance_to(b)
	var at := 0.
	var k := 0
	var gen := RandomNumberGenerator.new()
	gen.seed=594
	while at<total-.5:
		var length_ := minf(6.1 if k%2==0 else 2.5,total-at)
		var rows := 4 if k%2==0 else 2
		for i in rows:
			for j in 3:
				var w := 4.4/3.
				var l := length_/rows
				var c := a+along*(at+(i+.5)*l)+side*((j-1)*w)
				var col := (Color("cfcdc4") if k%2==0 else Color("a3a49f")).lightened(gen.randf_range(-.045,.04))
				var f := Transform3D(Basis(along,U,side),c)
				part(f,-U*.16,l-.012,.16,w-.012,col,"stone")
		at+=length_
		k+=1
	var mid := a.lerp(b,.5)
	t.add_deck(Transform3D(Basis(along,U,side),mid),total,4.4,y)
	# Flush kerb on the lawn side.
	part(Transform3D(Basis(along,U,side),mid+side*2.32),-U*.2,total,.29,.18,WHITE,"stone")

func beach_wall() -> void:
	var gen := RandomNumberGenerator.new()
	gen.seed=705
	for i in s.wall.size()-1:
		var a := v3(s.wall[i],LEVEL+.05)
		var b := v3(s.wall[i+1],LEVEL+.05)
		var n := ceili(a.distance_to(b)/2.)
		for j in n:
			var f := run(a.lerp(b,(j+.02)/n),a.lerp(b,(j+.98)/n))
			part(f,-U*.9,a.distance_to(b)/n-.02,1.,.3,SLATE.lightened(gen.randf_range(.0,.1)),"stone")
			part(f,U*.1,a.distance_to(b)/n-.012,.07,.42,SLAB.lightened(gen.randf_range(-.03,.06)),"stone")
		t.rail(Town.v2(a),Town.v2(b))

func square_steps() -> void:
	# Three steps in line with the wall, down to the square by the post.
	var a := v3(s.steps[0],LEVEL)
	var b := v3(s.steps[1],LEVEL)
	var along := a.direction_to(b)
	var up := Vector3(-along.z,0,along.x)
	for i in 3:
		var f := Transform3D(Basis(along,U,up),a.lerp(b,.5)+up*(.45+.85*i)+U*(.157*(i+1)))
		part(f,-U*.4,a.distance_to(b),.4,.85,Color("c6b9ab").darkened(.05*(i%2)),"stone")
		t.add_deck(f,a.distance_to(b),.86,f.origin.y)

func white_wall() -> void:
	# Low white panels between the lawn and the brick walk, seen from 830,154.
	var gen := RandomNumberGenerator.new()
	gen.seed=830154
	var bushes := []
	for i in s.white.size()-1:
		var a := Vector2(s.white[i][0],s.white[i][1])
		var b := Vector2(s.white[i+1][0],s.white[i+1][1])
		var n := roundi(a.distance_to(b)/1.96)
		var dir := (b-a).normalized()
		for j in n:
			var p := a.lerp(b,float(j)/n)
			var q := a.lerp(b,(j+1.)/n)
			# The panels stand clear of the lawn on the side of the street, the
			# bank falls away behind them.
			var up := Vector2(-dir.y,dir.x)
			var y := minf(t.gy(p.x,p.y).y,t.gy(q.x,q.y).y)-.35
			var top := maxf(t.gy(p.x+up.x*4.,p.y+up.y*4.).y,t.gy(q.x+up.x*4.,q.y+up.y*4.).y)+.66
			var f := run(Vector3(p.x,y,p.y),Vector3(q.x,y,q.y))
			part(f,Vector3.ZERO,p.distance_to(q)-.02,top-y,.2,Color(1,1,.985).darkened(gen.randf_range(.0,.035)),"paint")
			if i==1 and gen.randf()<.72:
				var c := p.lerp(q,gen.randf())+Vector2(-dir.y,dir.x)*.55
				var size := gen.randf_range(.3,.55)
				bushes.append(Transform3D(Basis(U,gen.randf()*TAU).scaled_local(Vector3.ONE*size),t.gy(c.x,c.y)))
		t.rail(a,b)
	if t.hedge:t.hedge.call("plant",t,bushes,120.,true)

func white_fence(a: Vector3,b: Vector3) -> void:
	# Cream posts with a cap and three stout rails, 1.1 m high.
	const CREAM := Color("f2eedd")
	var way := a.direction_to(b)
	for p: Vector3 in [a,b]:
		rod(p-U*.3,p+U*1.12,.045,CREAM,"enamel",8)
		ball(p+U*1.13,Vector3(.055,.04,.055),CREAM,"enamel",7)
	for y: float in [.34,.68,1.02]:rod(a+U*y,b+U*y,.034,CREAM,"enamel",7)
	t.rail(Town.v2(a),Town.v2(b))

func lot() -> void:
	# Light three-rail fence between the car park and the pines, brick shed and
	# the small kiosk under the trees, from 859,140.
	for i in s.fence.size()-1:
		var a := Vector2(s.fence[i][0],s.fence[i][1])
		var b := Vector2(s.fence[i+1][0],s.fence[i+1][1])
		var n := roundi(a.distance_to(b)/2.6)
		for j in n:
			var p := a.lerp(b,float(j)/n)
			var q := a.lerp(b,(j+1.)/n)
			white_fence(t.gy(p.x,p.y),t.gy(q.x,q.y))
	var dir := Vector2(845.,115.).direction_to(Vector2(852.8,109.9))
	var at := Vector2(848.9,112.45)+Vector2(dir.y,-dir.x)*1.7
	var y := t.gy(845.,115.).y
	for c: Vector2 in [Vector2(852.8,109.9),Vector2(843.2,112.2),Vector2(850.9,107.1)]:y=maxf(y,t.gy(c.x,c.y).y)
	var f := Transform3D(Basis(U,-dir.angle()),Vector3(at.x,y,at.y))
	part(f,-U*1.6,9.4,1.65,3.5,Color("8d8377"),"stone")
	part(f,U*.05,9.3,2.25,3.4,Color("b9623c"),"brick")
	part(f,U*2.3,9.7,.14,3.8,Color("514a45"),"enamel")
	for x: float in [-3.1,0.,3.1]:
		part(f,Vector3(x,.75,1.7),1.9,1.15,.05,Color("7b4a33"),"wood")
	rect(f,9.4,3.5)
	var k := Transform3D(Basis(U,.12),t.gy(856.2,108.))
	part(k,-U*.5,3.7,.6,3.1,Color("8d8377"),"stone")
	part(k,U*.1,3.5,2.3,2.9,Color("7a4c35"),"planks")
	part(k,Vector3(0,1.,1.46),2.1,1.05,.06,Color("3a2c25"),"wood")
	part(k,U*2.4,4.,.16,3.4,Color("4d8c93"),"enamel")
	rect(k,3.6,3.)

# ------------------------------------------------------------ footbridge
func bridge() -> void:
	var r: Array=s.bridge
	var a := Vector3(r[0],r[2],r[1])
	var b := Vector3(r[3],r[5],r[4])
	var w: float=r[6]
	var flat := Vector3(b.x-a.x,0,b.z-a.z)
	var total := flat.length()
	var along := flat/total
	var side := U.cross(along)
	var knee := 7.
	var level := func(m: float) -> float:return lerpf(a.y,b.y,m/total)
	var on := func(m: float,off: float) -> Vector3:
		var p: Vector3=a+along*m+side*off
		return Vector3(p.x,level.call(m),p.z)
	var gen := RandomNumberGenerator.new()
	gen.seed=882
	# Bricks on the deck, a little lower at every course for the feet.
	var n := ceili(total/.8)
	for i in n:
		var m0 := total*i/n
		var m1 := total*(i+1)/n
		var f := run(on.call(m0,0.),on.call(m1,0.))
		var span := f.basis.x
		var len_ := (on.call(m0,0.) as Vector3).distance_to(on.call(m1,0.))
		var pink := Color("c99a88") if (i/3)%2==0 else Color("b5aaa2")
		part(f,-U*.07,len_+.004,.07,w,pink.lightened(gen.randf_range(-.03,.03)),"paver")
		for j in 2:
			var q: Vector3=(on.call(lerpf(m0,m1,.25+.5*j),0.))
			t.add_deck(Transform3D(Basis(along,U,along.cross(U)),q),(m1-m0)*.5+.01,w,q.y)
	# Concrete girders and slab between the two abutments.
	for run_: Array in [[0.,12.6],[24.6,total]]:
		# Solid approach walls down into the ground.
		var m: float=run_[0]
		while m<run_[1]-.01:
			var e := minf(m+1.6,run_[1])
			var top := minf(level.call(m),level.call(e))-.07
			var c: Vector3=(on.call(m,0.) as Vector3).lerp(on.call(e,0.),.5)
			c.y=top
			part(Transform3D(Basis(along,U,along.cross(U)),c),-U*(4.9 if m>8. else 2.6),e-m+.01,4.9 if m>8. else 2.6,w-.1,SLAB.darkened(.12),"stone")
			m=e
	for off: float in [-1.,1.]:
		for m: Array in [[0.,knee],[knee,12.6],[24.6,total]]:
			var c: Vector3=on.call(m[0],off*(w*.5-.06))
			var d: Vector3=on.call(m[1],off*(w*.5-.06))
			part(run(c,d),-U*.62,c.distance_to(d),.6,.14,SLAB.darkened(.06),"stone")
		var p: Vector3=on.call(11.8,off*(w*.5-.2))
		var q: Vector3=on.call(25.4,off*(w*.5-.2))
		part(run(p,q),-U*.72,p.distance_to(q),.65,.4,Color("a9aaa5"),"stone")
		# Coping along the whole edge.
		for m: Array in [[0.,knee],[knee,total]]:
			var c: Vector3=on.call(m[0],off*(w*.5-.09))
			var d: Vector3=on.call(m[1],off*(w*.5-.09))
			part(run(c,d),U*.0,c.distance_to(d),.11,.18,SLAB,"stone")
		handrail(on.call(.4,off*(w*.5-.09)),on.call(knee,off*(w*.5-.09)),RAIL,1.08,4,2.2)
		handrail(on.call(knee,off*(w*.5-.09)),on.call(11.4,off*(w*.5-.09)),RAIL,1.08,4,2.2)
		truss(on.call(11.4,off*(w*.5-.09)),on.call(28.4,off*(w*.5-.09)))
	part(run(on.call(11.8,0.),on.call(25.4,0.)),-U*.3,13.7,.24,w-.6,SLAB.darkened(.2),"stone")
	# Face of the far abutment, from the girders down into the bed.
	var pier: Vector3=on.call(24.9,0.)
	pier.y=level.call(24.9)-.35
	part(Transform3D(Basis(along,U,along.cross(U)),pier),-U*4.6,.7,4.6,w-.02,SLAB.darkened(.1),"stone")
	# Weir at the end of the water, stones in the dry bed below it.
	var sill := Transform3D(Basis(U,PI*.5-.08),Vector3(888.2,-21.36,-62.9))
	part(sill,-U*1.4,8.6,1.44,.6,SLAB.darkened(.1),"stone")
	t.add_deck(sill,8.6,.6,-21.32)
	var stones := []
	var tones := []
	for i in 130:
		var u := gen.randf()
		var x := lerpf(889.,902.,u)
		var z := lerpf(-63.2,-65.6,u)+gen.randfn()*1.45
		var q := t.gy(x,z)
		var size := gen.randf_range(.12,.42)
		stones.append(Transform3D(Basis.from_euler(Vector3(gen.randfn()*.3,gen.randf()*TAU,gen.randfn()*.2)).scaled_local(Vector3(1,.7,1.2)*size),q+U*size*.15))
		tones.append(Color("9d9486").lightened(gen.randf_range(-.25,.12)))
	t.many(t.shape(stone_),stones,tones,150)

func stone_() -> void:
	ball(Vector3.ZERO,Vector3(.95,.8,1.05),Color.WHITE,"stone",7)

func truss(a: Vector3,b: Vector3) -> void:
	# White frame with sloping ends, about 1.5 m high.
	const H_ := 1.5
	var n := 9
	var at := func(i: float) -> Vector3:return a.lerp(b,i/n)
	var top := func(i: float) -> Vector3:return a.lerp(b,i/n)+U*H_
	rod(a+U*.12,b+U*.12,.05,WHITE,"enamel",8)
	rod(top.call(1.5),top.call(n-1.5),.05,WHITE,"enamel",8)
	rod(a+U*.12,top.call(1.5),.05,WHITE,"enamel",8)
	rod(b+U*.12,top.call(n-1.5),.05,WHITE,"enamel",8)
	for i in range(1,n):
		var high := H_ if i>1 and i<n-1 else H_*.667
		rod(at.call(i)+U*.12,at.call(i)+U*high,.034,WHITE,"enamel",7)
	for i in range(1,n-1):
		var lo: Vector3=at.call(i if i%2 else i+1)+U*.12
		var hi: Vector3=at.call(i+1 if i%2 else i)+U*(H_ if (i+1 if i%2 else i)>1 and (i+1 if i%2 else i)<n-1 else H_*.667)
		rod(lo,hi,.026,WHITE,"enamel",7)
	for y: float in [.42,.74,1.05]:rod(at.call(.35+y*.62)+U*y,at.call(n-.35-y*.62)+U*y,.016,WHITE,"enamel",6)
	t.rail(Town.v2(a),Town.v2(b))

# ------------------------------------------------------------ tall grass
func blade_tuft(gen: RandomNumberGenerator) -> void:
	for i in 17:
		var turn := gen.randf()*TAU
		var root := Vector3(cos(turn*3.1),0,sin(turn*1.7))*gen.randf_range(.0,.2)
		var lean := Vector3(cos(turn),0,sin(turn))*gen.randf_range(.06,.3)
		var high := gen.randf_range(.38,.82)
		var side := U.cross(lean.normalized())*gen.randf_range(.006,.011)
		var tone := Color("71813f").lerp(Color("a39a62"),gen.randf()*.55)
		var mid := root+lean*.35+U*high*.6
		var tip := root+lean+U*high
		t.quad("bulrush",root-side,root+side,mid+side*.8,mid-side*.8,tone,Rect2(0,.4,1,.6))
		t.quad("bulrush",mid-side*.8,mid+side*.8,tip+side*.1,tip-side*.1,tone,Rect2(0,0,1,.4))

func grasses() -> void:
	# The uncut strip along the top of the bank, between the walk and the slope.
	if not t.mats.has("bulrush"):
		var leaves := ShaderMaterial.new()
		leaves.shader=preload("res://game/sh/bulrush.gdshader")
		t.world.feed(leaves)
		t.mats["bulrush"]=leaves
	var gen := RandomNumberGenerator.new()
	gen.seed=77676
	var sets := [[],[],[]]
	for x in range(606,872):
		for k in 11:
			var px := x+gen.randf()
			var pz := -INF
			var line: Array=s.verge
			for i in line.size()-1:
				if px>=line[i][0] and px<=line[i+1][0]:pz=lerpf(line[i][1],line[i+1][1],(px-line[i][0])/(line[i+1][0]-line[i][0]))
			if pz==-INF:continue
			pz+=gen.randf_range(-.1,2.5)
			var ok := true
			for g: Array in [[684.9,-67.5],[783.8,-62.]]:
				if absf(px-g[0])<1.75:ok=false
			var on := t.world.on(px,pz)
			if not ok or maxf(on.r,on.g)>.2:continue
			var size := gen.randf_range(.65,1.15)
			sets[gen.randi()%3].append(Transform3D(Basis(U,gen.randf()*TAU).scaled_local(Vector3(size,size*gen.randf_range(.8,1.15),size)),t.gy(px,pz)-U*.03))
	for i in 3:
		gen.seed=410+i
		t.many(t.shape(blade_tuft.bind(gen)),sets[i],[],95.,false)

# ------------------------------------------------------------ boat station
func station(banks: RefCounted) -> void:
	# Raised platform behind the plaza of the wedding hall; white panels, a red
	# framed portal with a ribbed shell (537,79 and 514,57 in May 2025).
	const W := 13.1
	const D := 6.6
	const TOP := -13.72
	const LOW := -20.6
	var f := Transform3D(Basis(U,-.694),Vector3(538.2,TOP,56.))
	t.add_deck(f,W,D,TOP)
	part(f,-U*.16,W+.2,.16,D+.2,WHITE,"plaster")
	var gen := RandomNumberGenerator.new()
	gen.seed=5379
	var rows := 44
	for i in rows:
		part(f,Vector3(0,0,(i+.5)*D/rows-D*.5),W,.02,D/rows-.008,Color("a79684").lightened(gen.randf_range(-.07,.07)),"wood")
	# Body: white above, stone where it stands on the bank.
	part(f,-U*3.2,W-.1,3.05,D-.1,WHITE,"plaster")
	part(f,U*(LOW-TOP-.6),W+.1,-3.2-(LOW-TOP-.6),D+.1,Color("968c80"),"stone")
	# Face towards the plaza: a panel with a drawing, dark slats, the flight.
	var land := at_(f,0,0,D*.5)
	part(land,Vector3(-4.35,-1.5,.03),4.2,1.4,.06,Color("eef0ee"),"enamel")
	for i in 3:
		var hue: Color=[Color("7fb0c4"),Color("4f7f95"),Color("b9cfd4")][i]
		part(land,Vector3(-5.5+i*1.15,-1.2+.12*i,.065),1.25-.2*i,.28,.012,hue,"enamel")
	for i in 22:part(land,Vector3(1.75+i*.2,-1.6,.05),.13,1.5,.05,Color("5c4a3e"),"wood")
	var tread := .3
	for i in 9:
		var y := -.178*(i+1)
		var q := at_(land,-.65,y,.15+tread*i)
		part(q,-U*.09,2.1,.09,tread+.02,SLAB,"stone")
		t.add_deck(q,2.1,tread+.01,TOP+y)
	for x: float in [-1.75,.45]:
		var hi := land*Vector3(x,0,.05)
		var lo := land*Vector3(x,-1.6,2.85)
		handrail(hi,lo,WHITE,1.,4,1.4)
		part(run(hi-U*.25,lo-U*.25),Vector3.ZERO,hi.distance_to(lo),.2,.09,WHITE,"enamel")
	# Edge of the forecourt above the lower walk, with the cream rails.
	for line: Array in [[[541.,63.],[540.9,67.]],[[543.3,69.6],[545.2,71.6],[542.8,75.6]],[[523.6,58.6],[527.3,55.2]],[[529.1,56.2],[531.2,54.7]]]:
		for i in line.size()-1:
			var a := Vector3(line[i][0],-15.24,line[i][1])
			var b := Vector3(line[i+1][0],-15.24,line[i+1][1])
			var g := run(a,b)
			part(g,-U*4.4,a.distance_to(b)+.1,4.4,.3,SLAB.darkened(.1),"stone")
			handrail(a,b,Color("ece6d3"),1.05,4,2.)
	# White rails round the platform with a gap at the flight.
	var c := [Vector3(-W*.5,0,-D*.5),Vector3(W*.5,0,-D*.5),Vector3(W*.5,0,D*.5),Vector3(-W*.5,0,D*.5)]
	handrail(f*c[0],f*c[1],WHITE)
	handrail(f*c[1],f*c[2],WHITE)
	handrail(f*c[3],f*c[0],WHITE)
	handrail(f*c[2],land*Vector3(.45,0,0),WHITE)
	handrail(land*Vector3(-1.75,0,0),f*c[3],WHITE)
	# Hire kiosk under it, towards the water.
	var kiosk := at_(f,0,LOW-TOP,-D*.5).rotated_local(U,PI)
	for i in 7:
		var part_ := at_(kiosk,(i-3)*1.7,0,.06)
		part(part_,U*.35,1.5,2.2,.1,Color("1a3a43"),"steel")
		part(part_,Vector3(-.3,.5,.06),.62,1.9,.011,Color("456975"),"steel")
		for x: float in [-.81,.81]:part(part_,Vector3(x,0,.06),.1,3.2,.24,HONEY,"post")
		part(part_,Vector3(0,.33,.28),1.6,.1,.5,CEDAR_,"wood")
	preload("res://game/streets.gd").plate(t,at_(kiosk,0,3.1,.2),"ПРОКАТ ЛОДОК      •      КАФЕ",6.83,.572)
	portal(at_(f,.2,0,-.6))
	for x: float in [-4.6,4.6]:
		var seat := at_(f,x,0,-D*.5+.9)
		banks.sit(seat.rotated_local(U,PI))
	t.lamp_pos.append(f*Vector3(0,3.4,1.2))

const CEDAR_ := Color("ba8152")

func at_(f: Transform3D,x: float,y: float,z: float) -> Transform3D:
	return f.translated_local(Vector3(x,y,z))

func portal(f: Transform3D) -> void:
	const HW := 4.5
	const TALL := 6.
	const T_ := .5
	var inside := func(x: float) -> float:return 5.05*sqrt(maxf(0.,1.-pow(absf(x)/3.95,2.2)))
	# White cassettes above the arch, both faces, in narrow upright strips.
	var n := 28
	for i in n:
		var x0 := lerpf(-HW,HW,float(i)/n)
		var x1 := lerpf(-HW,HW,float(i+1)/n)
		var y0: float=inside.call(x0)
		var y1: float=inside.call(x1)
		for z: float in [T_*.5,-T_*.5]:
			var a := f*Vector3(x0,y0,z)
			var b := f*Vector3(x1,y1,z)
			var c := f*Vector3(x1,TALL,z)
			var e := f*Vector3(x0,TALL,z)
			if z>0:t.quad("enamel",a,b,c,e,WHITE,Rect2(0,0,x1-x0,TALL-y0))
			else:t.quad("enamel",b,a,e,c,WHITE,Rect2(0,0,x1-x0,TALL-y0))
		t.quad("enamel",f*Vector3(x0,y0,-T_*.5),f*Vector3(x1,y1,-T_*.5),f*Vector3(x1,y1,T_*.5),f*Vector3(x0,y0,T_*.5),WHITE.darkened(.1),Rect2(0,0,x1-x0,T_))
	for x: float in [-HW,HW]:part(f,Vector3(x,0,0),.34,TALL+.17,T_+.12,RED,"enamel")
	part(f,Vector3(0,TALL,0),HW*2+.34,.34,T_+.12,RED,"enamel")
	# Square opening in the upper corner and the joints of the cassettes.
	for z: float in [T_*.5,-T_*.5]:
		part(f,Vector3(3.45,4.25,z),.95,.95,.03,Color("2f3f4a"),"enamel")
		for y: float in [2.4,4.,5.2]:
			for x: float in [-1.,1.]:
				var from := 3.95*pow(maxf(0.,1.-pow(y/5.05,2.)),1./2.2) if y<5.05 else 0.
				part(f,Vector3(x*(from+HW)*.5,y,z),maxf(.05,HW-from),.02,.02,Color("a9aaa8"),"enamel")
	for x: float in [-4.22,4.22]:obstacle(f*Vector3(x,0,0),.32,8)
	# Shell: ribs from the portal to a wider arch that leans out to the plaza.
	var ribs := 8
	var bows := []
	for k in ribs:
		var u := float(k)/(ribs-1)
		var bow := PackedVector3Array()
		for j in 25:
			var a := PI*j/24.
			var half := lerpf(3.95,4.3,u)
			var x := -half*cos(a)*(1.-.0*u)
			var y := pow(sin(a),.86)*lerpf(5.05,5.75,u)
			var reach := 3.3*u*pow(sin(a),.75)
			bow.append(f*Vector3(x-.5*u*sin(a),y,reach+.2))
		bows.append(bow)
		pipe(bow,.13 if k==ribs-1 else .045,WHITE if k==ribs-1 else Color("c9cac6"),"enamel",8)
	for k in ribs-1:
		var p: PackedVector3Array=bows[k]
		var q: PackedVector3Array=bows[k+1]
		for j in 24:
			var uv := Rect2(0,0,p[j].distance_to(p[j+1]),p[j].distance_to(q[j]))
			t.quad("enamel",p[j],p[j+1],q[j+1],q[j],Color("d9dad6"),uv)
			t.quad("enamel",p[j+1],p[j],q[j],q[j+1],Color("c3c5c2"),uv)
	for j in range(3,22,3):
		var line := PackedVector3Array()
		for k in ribs:line.append(bows[k][j])
		pipe(line,.035,Color("b7b9b6"),"enamel",6)
