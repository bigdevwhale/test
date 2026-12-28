extends "res://game/civic.gd"
## Stone slope, walk edge, lamps and the wooden signpost of the Lower Pond.
## Plan: tools/lower_lake.py, from the satellite picture and the panoramas
## of 25 May 2025. The masonry is drawn by tools/palestone.py.
const TILE_ := Vector2(10.24,5.12)
const EDGE := Color("c9c1b0")
const SOOT := Color("2b2f33")
const BOARD := Color("4d3f35")
const PALE := Color("d9cdb4")
const RUST := Color("8a5230")
var s: Dictionary
var level: float

func build(banks: RefCounted) -> void:
	s=t.d.lower_shore
	level=s.level
	stones(t,"shorestone",Color(1.16,1.13,1.08),0.,float(s.water))
	slope()
	edge()
	var posts := []
	var seats := [0,1,1,2,1,2,2,1,1,1]
	var line: Array=s.wall
	for i in s.lamps.size():
		var p := Vector2(s.lamps[i][0],s.lamps[i][1])
		var f := face_water(p,s.rows)
		posts.append(f)
		t.lamp_pos.append(f*Vector3(0,3.62,0))
		obstacle(f.origin,.07)
		for k in seats[i]:
			var q := f*Vector3(2.5 if k==0 else -2.5,0,.18)
			var a := face_water(Vector2(q.x,q.z),s.rows)
			banks.sit(a)
	t.many(t.shape(hooded),posts,[],260)
	# On the dam to the east the older lamps stand along the inland edge.
	for z: float in [-44.,-26.,-9.,19.,51.]:
		var row: Array=s.rows[nearest(Vector2(882.+z*.06,z),s.rows)]
		var out := Vector2(row[2]-row[0],row[3]-row[1]).normalized()
		var p: Vector2=Vector2(row[2],row[3])+out*(float(row[5])+.25)
		t.d.lamps.append([p.x,p.y,-PI*.5,false])
	signpost(t.gy(s.sign[0],s.sign[1]))

static func stones(town: Town,name_: String,tint: Color,soil: float,tide: float) -> void:
	var m := ShaderMaterial.new()
	m.shader=preload("res://game/sh/bankstone.gdshader")
	m.set_shader_parameter("stones",preload("res://tex/palestone_d.png"))
	m.set_shader_parameter("relief",preload("res://tex/palestone_n.png"))
	m.set_shader_parameter("tint",Vector3(tint.r,tint.g,tint.b))
	m.set_shader_parameter("soil",soil)
	m.set_shader_parameter("tide",tide)
	town.world.feed(m)
	town.mats[name_]=m

func nearest(p: Vector2,rows: Array) -> int:
	var best := 0
	var d := INF
	for i in rows.size():
		var e := p.distance_squared_to(Vector2(rows[i][2],rows[i][3]))
		if e<d:
			d=e
			best=i
	return best

func face_water(p: Vector2,rows: Array) -> Transform3D:
	var row: Array=rows[nearest(p,rows)]
	var out := Vector2(row[0]-row[2],row[1]-row[3]).normalized()
	var z := Vector3(out.x,0,out.y)
	return Transform3D(Basis(U.cross(z),U,z),Vector3(p.x,level,p.y))

## Corners a, b, c, e as in Town.quad, texture place in metres.
static func masonry(town: Town,mat: String,a: Vector3,b: Vector3,c: Vector3,e: Vector3,uv: Array,na: Vector3,nb: Vector3) -> void:
	town.quad(mat,a,b,c,e,Color.WHITE,Rect2(0,0,1,1))
	if town.restoring:return
	var q = town.parts["%s|%d|%d"%[mat,floori(a.x/Town.TILE),floori(a.z/Town.TILE)]]
	var n: int=q.u.size()
	for k in 4:
		q.u[n-4+k]=Vector2(uv[k].x/TILE_.x,1.-uv[k].y/TILE_.y)
		q.n[n-4+k]=na if k==0 or k==3 else nb

func slope() -> void:
	var rows: Array=s.rows
	var cuts := []
	for r: Array in rows:
		var fall: float=float(r[6])-float(s.water)
		var p := Vector3(r[0],s.water,r[1])
		var out := Vector3(r[2]-r[0],0,r[3]-r[1])
		var wide := out.length()
		out/=wide
		var ledge := minf(s.ledge,wide*.25)
		var pitch := fall/(wide-ledge)
		var foot := minf(1.7,1.1/pitch)
		var n := (U-out*pitch).normalized()
		var kink := p+out*(wide-ledge)+U*(fall+.012)
		cuts.append({"foot":p-out*foot-U*foot*pitch,"kink":kink,"top":p+out*wide+U*(fall+.012),"n":n,"out":out,
			"run":float(r[4]),"band":.27+1.6*smoothstep(1.7,.8,wide),"v":.3,"v1":.3+(foot+wide-ledge)*sqrt(1.+pitch*pitch),"wide":ledge})
	for i in cuts.size()-1:
		var a: Dictionary=cuts[i]
		var b: Dictionary=cuts[i+1]
		if outflow(a.top) and outflow(b.top):continue
		var u0: float=a.run
		var u1: float=b.run
		# The shore runs clockwise, so seen from the water b lies to the right.
		var face := concrete if a.top.x>877. and b.top.x>877. else stone_
		face.call(a.foot,b.foot,b.kink,a.kink,[Vector2(u0,a.v),Vector2(u1,b.v),Vector2(u1,b.v1),Vector2(u0,a.v1)],a.n,b.n)
		face.call(a.kink,b.kink,b.top,a.top,[Vector2(u0,a.v1),Vector2(u1,b.v1),Vector2(u1,b.v1+b.wide),Vector2(u0,a.v1+a.wide)],U,U)
		# A flush band of concrete between the stones and the slabs.
		var lift := U*.012
		var p0: Vector3=a.top+a.out*a.band
		var p1: Vector3=b.top+b.out*b.band
		t.quad("stone",a.top+lift,b.top+lift,p1+lift,p0+lift,EDGE,Rect2(.01+fmod(u0,40.),.01,u1-u0,a.band))
		t.quad("stone",p1-U*.13,p0-U*.13,p0+lift,p1+lift,EDGE,Rect2(.01+fmod(u0,40.),.01,u1-u0,.15))
		if i%2==0:
			var c: Dictionary=cuts[mini(i+2,cuts.size()-1)]
			if outflow(a.top) and outflow(c.top):continue
			t.add_paved_polygon(PackedVector2Array([Town.v2(a.kink),Town.v2(c.kink),Town.v2(c.top+c.out*(c.band+.03)),Town.v2(a.top+a.out*(a.band+.03))]),(a.top.y+c.top.y)*.5)
			for k in 2:
				var lo0: Vector3=a.foot.lerp(a.kink,.5*k)
				var lo1: Vector3=c.foot.lerp(c.kink,.5*k)
				var hi0: Vector3=a.foot.lerp(a.kink,.5+.5*k)
				var hi1: Vector3=c.foot.lerp(c.kink,.5+.5*k)
				t.add_paved_polygon(PackedVector2Array([Town.v2(lo0),Town.v2(lo1),Town.v2(hi1),Town.v2(hi0)]),(lo0.y+hi0.y)*.5)
	dam_end(cuts)
	for k in [0,cuts.size()-1]:
		var a: Dictionary=cuts[k]
		var down := U*1.1
		var way: Vector3=(cuts[1].top-cuts[0].top).normalized() if k==0 else (cuts[k-1].top-cuts[k].top).normalized()
		var uv := [Vector2(0,.3),Vector2(2,.3),Vector2(2,1.4),Vector2(0,1.4)]
		if k==0:masonry(t,"shorestone",a.kink-down,a.foot-down,a.foot,a.kink,uv,-way,-way)
		else:masonry(t,"shorestone",a.foot-down,a.kink-down,a.kink,a.foot,uv,-way,-way)

func stone_(a: Vector3,b: Vector3,c: Vector3,e: Vector3,uv: Array,na: Vector3,nb: Vector3) -> void:
	masonry(t,"shorestone",a,b,c,e,uv,na,nb)

## The slope of the dam is plain grey concrete (panorama 868.9,-86.3).
func concrete(a: Vector3,b: Vector3,c: Vector3,e: Vector3,uv: Array,na: Vector3,nb: Vector3) -> void:
	t.quad("stone",a,b,c,e,Color("8e8a7e"),Rect2(0,0,1,1))
	if t.restoring:return
	var q = t.parts["stone|%d|%d"%[floori(a.x/Town.TILE),floori(a.z/Town.TILE)]]
	var n: int=q.u.size()
	for k in 4:
		# Turned and enlarged, so the stains do not repeat as upright stripes.
		q.u[n-4+k]=Vector2(uv[k].y*.4,uv[k].x*.27)
		q.n[n-4+k]=na if k==0 or k==3 else nb

func dam_end(cuts: Array) -> void:
	# Concrete closes the end of the dam beside the footbridge.
	for i in cuts.size()-1:
		var b: Dictionary=cuts[i+1]
		if not outflow(cuts[i].top) or outflow(b.top) or b.top.x<877.:continue
		var n: Vector3=-(b.top-cuts[i].top).normalized()
		var foot: float=b.foot.y
		var lo := Vector3(b.kink.x,foot,b.kink.z)
		var hi := Vector3(b.top.x,foot,b.top.z)
		var far: Vector3=hi+b.out*.9
		var u0: float=b.foot.distance_to(lo)
		var u1: float=u0+lo.distance_to(far)
		concrete(lo,b.foot,b.foot,b.kink,[Vector2(u0,0),Vector2(0,0),Vector2(0,.02),Vector2(u0,b.kink.y-foot)],n,n)
		concrete(far,lo,b.kink,Vector3(far.x,b.top.y,far.z),[Vector2(u1,0),Vector2(u0,0),Vector2(u0,b.kink.y-foot),Vector2(u1,b.top.y-foot)],n,n)

func outflow(p: Vector3) -> bool:
	# The water leaves the pond here, under the footbridge.
	return p.x>877. and p.z>-66.3 and p.z<-57.2

func edge() -> void:
	# A low pale kerb wall holds the foot of the bank along the walk.
	var line: Array=s.wall
	var gen := RandomNumberGenerator.new()
	gen.seed=58
	for i in line.size()-1:
		var a := Vector3(line[i][0],level,line[i][1])
		var b := Vector3(line[i+1][0],level,line[i+1][1])
		var total := a.distance_to(b)
		var n := maxi(1,roundi(total/.8))
		var way := (b-a)/total
		var f := Basis(way,U,way.cross(U))
		for j in n:
			var p := a.lerp(b,(j+.5)/n)
			var shut := true
			for g: Array in s.gates:
				if Vector2(p.x,p.z).distance_to(Vector2(g[0],g[1]))<1.75:shut=false
			if Vector2(p.x,p.z).distance_to(Vector2(520.4,29.3))<1.9 or Vector2(p.x,p.z).distance_to(Vector2(584.7,-53.3))<1.6 or p.z>45.:shut=false
			if shut:part(Transform3D(f,p),U*-.3,total/n-.008,.6+gen.randf_range(-.006,.006),.2,EDGE.lightened(gen.randf_range(-.05,.05)),"stone")

func hooded() -> void:
	# Two wide hoods on short drooping arms, as on the panoramas 691,-82 and 869,-86.
	rod(-U*.1,U*.75,.075,SOOT,"enamel",10,.066)
	rod(U*.75,U*3.86,.047,SOOT,"enamel",9,.04)
	rod(U*3.86,U*4.02,.055,SOOT,"enamel",8,.012)
	for k: int in [-1,1]:
		rod(U*3.86,Vector3(.5*k,3.78,0),.024,SOOT,"enamel",7)
		rod(Vector3(.5*k,3.84,0),Vector3(.5*k,3.74,0),.05,SOOT,"enamel",12,.12)
		rod(Vector3(.5*k,3.74,0),Vector3(.5*k,3.6,0),.12,SOOT,"enamel",14,.25)
		rod(Vector3(.5*k,3.605,0),Vector3(.5*k,3.57,0),.17,Color("fff0d4"),"lamp",12)

func signpost(p: Vector3) -> void:
	# Heights from the panorama 859,140: boarded foot 2 m, pale shaft to 7.1 m,
	# dark cap, weather vane at 10.4 m. The words are from the project drawing.
	var f := Transform3D(Basis(U,-.75),p)
	rod((p+U*(-.25)),(p+U*(.1)),.86,RUST,"wood",8,.84)
	for j in 11:
		var y := .1+j*.177
		var r := lerpf(.79,.62,j/11.)
		rod((p+U*(y)),(p+U*(y+.17)),r,BOARD.lightened(.05*sin(j*2.3)),"wood",8,r-.013)
	rod((p+U*(2.05)),(p+U*(2.13)),.625,Color("a9a69c"),"steel",8,.62)
	rod((p+U*(2.13)),(p+U*(7.)),.55,PALE,"wood",8,.27)
	rod((p+U*(7.)),(p+U*(7.08)),.4,SOOT,"enamel",8,.4)
	rod((p+U*(7.08)),(p+U*(7.78)),.4,SOOT,"enamel",8,.05)
	ball((p+U*(7.86)),Vector3(.1,.1,.1),SOOT,"enamel",10)
	rod((p+U*(7.9)),(p+U*(10.4)),.028,SOOT,"enamel",7,.012)
	for k in 4:
		var d := Vector3.RIGHT.rotated(U,k*PI*.5+.4)
		pipe(PackedVector3Array([p+U*8.95+d*.03,p+U*8.5+d*.1,p+U*8.2+d*.22,p+U*8.05+d*.2,p+U*8.08+d*.1]),.014,SOOT,"enamel",5)
	# The vane: a bird on an arrow.
	var v := Transform3D(Basis(U,.35),p+U*9.72)
	rod(v*Vector3(-.5,0,0),v*Vector3(.62,0,0),.014,SOOT,"enamel",6)
	rod(v*Vector3(.6,0,0),v*Vector3(.78,0,0),.07,SOOT,"enamel",4,.004)
	ball(v*Vector3(-.3,.12,0),Vector3(.2,.1,.03),SOOT,"enamel",10,v.basis)
	pipe(PackedVector3Array([v*Vector3(-.4,.14,0),v*Vector3(-.5,.27,0),v*Vector3(-.47,.36,0),v*Vector3(-.56,.34,0)]),.024,SOOT,"enamel",6)
	for k in 3:pipe(PackedVector3Array([v*Vector3(-.14,.13,0),v*Vector3(0,.2+.07*k,0),v*Vector3(.1,.18+.12*k,0)]),.013,SOOT,"enamel",5)
	# Height, word, length, side of the tip, turn round the shaft, colour, letters.
	var signs := [[5.95,"КАФЕ",1.7,-1.,0.,Color("2d2c2c"),.17],[5.45,"ПИРС",1.6,1.,2.9,Color("5a4033"),.17],[4.95,"ПИРС",1.75,1.,.35,Color("5a4033"),.17],
		[4.45,"КАФЕ",1.6,1.,-2.5,Color("2d2c2c"),.17],[3.95,"ДЕТСКАЯ ПЛОЩАДКА",2.15,-1.,-.2,Color("43332b"),.105]]
	for q: Array in signs:
		var side: float=q[3]
		var w: float=q[2]
		var z := lerpf(.55,.27,(q[0]-2.13)/4.87)+.03
		var b := f.translated_local(U*q[0]).rotated_local(U,q[4]).translated_local(B*z).rotated_local(B,.05*side)
		part(b,Vector3(-.12*side,-.2,0),w-.25,.4,.05,q[5],"wood")
		var tip := b*Vector3(side*(w*.5+.16),0,0)
		var up := b*Vector3(side*(w*.5-.25),.33,0)
		var dn := b*Vector3(side*(w*.5-.25),-.33,0)
		for face: float in [1.,-1.]:
			var o := b.basis.z*.026*face
			if side*face>0.:t.quad("wood",dn+o,tip+o,up+o,up+o,q[5],Rect2(0,0,.5,.6))
			else:t.quad("wood",tip+o,dn+o,up+o,up+o,q[5],Rect2(0,0,.5,.6))
		letters(q[1],b.translated_local(Vector3(-.1*side,0,.03)),w-.55,q[6],Color("e4dfd0"),.012)
	obstacle(p,.88)
	t.block(PackedVector2Array([Vector2(p.x-.8,p.z-.8),Vector2(p.x+.8,p.z-.8),Vector2(p.x+.8,p.z+.8),Vector2(p.x-.8,p.z+.8)]))
