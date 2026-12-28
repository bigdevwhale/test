extends "res://game/civic.gd"
## Stairs, and the hedge with wire on the low wall (masonry: sportsbank.gd), at the north-east corner of the first pond.
## Plan and heights come from tools/pond_stair.py through world.json.
const STONE := Color("d3c8b0")
const STEP := Color("b9b3a7")
const POST := Color("b4532f")
var rng := RandomNumberGenerator.new()

func build(s: Dictionary) -> void:
	rng.seed=592109
	var foot := Vector3(s.foot[0],s.foot[2],s.foot[1])
	var head := Vector3(s.head[0],s.head[2],s.head[1])
	var flat := Vector3(head.x-foot.x,0,head.z-foot.z)
	var span := flat.length()
	var along := flat/span
	var f := Transform3D(Basis(U.cross(along),U,along),foot)
	var n := int(s.n)
	var w: float = s.w
	var depth := span/n
	var rise := (head.y-foot.y)/n
	for i in n:
		var q := f.translated_local(Vector3(0,rise*(i+1),depth*(i+.5)))
		part(q,-U*.62,w,.575,depth+.004,STEP.darkened(.2),"stone")
		part(q,-U*.045+B*-.012,w,.045,depth+.024,STEP.lightened(rng.randf_range(-.03,.04)),"stone")
		t.add_deck(q,w,depth+.002,q.origin.y)
	# The ground dips under the last steps, a slab closes the way to the path.
	var landing := f.translated_local(Vector3(0,head.y-foot.y,span+.6))
	part(landing,-U*.5,w+.7,.5,1.24,STEP,"stone")
	t.add_deck(landing,w+.7,1.24,landing.origin.y)
	var balusters := []
	for side: float in [-1.,1.]:
		var x := side*(w*.5+.17)
		var a := f*Vector3(x,0,-.15)
		var b := f*Vector3(x,head.y-foot.y,span+.1)
		slab(a-U*.75,b-U*.75,.34,1.0,STONE.darkened(.09))
		slab(a+U*.25,b+U*.25,.4,.07,STONE)
		slab(a+U*.86,b+U*.86,.24,.12,STONE.lightened(.12))
		t.rail(Town.v2(a),Town.v2(b))
		var count := ceili(span/.42)
		for i in count:
			var p := a.lerp(b,(i+.5)/count)
			balusters.append(Transform3D(f.basis,p+U*.3))
		for end: Vector3 in [a,b]:
			part(Transform3D(f.basis,end),-U*.7,.46,1.76,.46,STONE,"stone")
			part(Transform3D(f.basis,end),U*1.06,.56,.09,.56,STONE.lightened(.12),"stone")
	t.many(t.shape(func():part(Transform3D.IDENTITY,Vector3.ZERO,.11,.58,.11,STONE.lightened(.16),"stone")),balusters,[],120)
	# Orange post beside the right parapet.
	var post := Transform3D(f.basis,f*Vector3(-(w*.5+.75),0,-.5))
	if post.origin.x<foot.x:post.origin=f*Vector3(w*.5+.75,0,-.5)
	part(post,-U*.3,.46,2.5,.46,POST)
	part(post,U*2.2,.54,.07,.54,POST.darkened(.25))
	t.rail(Town.v2(post*Vector3(-.23,0,0)),Town.v2(post*Vector3(.23,0,0)))
	wall(s.wall)

func slab(a: Vector3,b: Vector3,w: float,h: float,c: Color) -> void:
	# A beam with upright sides that follows the flight.
	var v := (b-a)
	var x := v.cross(U).normalized()*w*.5
	var top := U*h
	var l := v.length()
	t.quad("stone",a+x,b+x,b+x+top,a+x+top,c,Rect2(0,0,l,h))
	t.quad("stone",b-x,a-x,a-x+top,b-x+top,c,Rect2(0,0,l,h))
	t.quad("stone",a+x+top,b+x+top,b-x+top,a-x+top,c,Rect2(0,0,l,w))
	t.quad("stone",b+x,a+x,a-x,b-x,c,Rect2(0,0,l,w))
	t.quad("stone",a-x,a+x,a+x+top,a-x+top,c,Rect2(0,0,w,h))
	t.quad("stone",b+x,b-x,b-x+top,b+x+top,c,Rect2(0,0,w,h))

func wall(rows: Array) -> void:
	Shore.stones(t,"palestone",Color(1.2,1.12,.97),.8,-1000.)
	var panels := []
	var bushes := []
	var run := 0.
	for i in rows.size()-1:
		var a := Vector3(rows[i][0],rows[i][2],rows[i][1])
		var b := Vector3(rows[i+1][0],rows[i+1][2],rows[i+1][1])
		var way := Vector3(b.x-a.x,0,b.z-a.z)
		var l := way.length()
		way/=l
		var inland := Vector3(way.z,0,-way.x)
		if inland.z>0:inland=-inland
		blocks(a,b,-inland,run)
		t.rail(Town.v2(a),Town.v2(b))
		run+=l
		var n := maxi(1,roundi(l/2.05))
		for j in n:
			var p := a.lerp(b,(j+.5)/n)+inland*.44+U*1.0
			var rise := (b.y-a.y)/l
			panels.append(Transform3D(Basis(way*(l/n)+U*rise*l/n,U,way.cross(U)),p))
		# Separate clumps with grass between them (627.9,-86 and 659.5,-85.4).
		for q: Vector2 in CLUMPS:
			for j in ceili(q.y/.74):
				var x := q.x+(j-.5*(ceili(q.y/.74)-1))*.74
				if x<minf(a.x,b.x) or x>=maxf(a.x,b.x):continue
				var p := a.lerp(b,(x-a.x)/(b.x-a.x))+inland*rng.randf_range(1.25,1.7)
				var h := rng.randf_range(.8,1.2)
				bushes.append(Transform3D(Basis(U,rng.randf_range(0,TAU)),p+U*.7).scaled_local(Vector3(.98,h,.98)))
	t.many(t.shape(hoops),panels,[],150.)
	t.many(t.hedge,bushes,[],156.)

const Shore := preload("res://game/lower_shore.gd")
## Middle x and length of every clump.
const CLUMPS := [Vector2(626.5,1.2),Vector2(641.5,3.),Vector2(646.6,2.3),Vector2(651.,3.4),Vector2(656.2,2.4),Vector2(660.6,3.),Vector2(669.,1.6),Vector2(674.4,2.)]
const WIRE := Color("b9bab3")

func hoops() -> void:
	# One panel, a unit long: a post, two wires and overlapping hoops.
	rod(Vector3(-.5,-.3,0),Vector3(-.5,.93,0),.015,WIRE,"enamel",6)
	for y: float in [.12,.5]:rod(Vector3(-.5,y,0),Vector3(.5,y,0),.007,WIRE,"enamel",4,-1.,false)
	# Seen from the street they are wide loops laid over one another.
	for i in 5:
		var line := PackedVector3Array()
		for k in 13:
			var a := -.5+(PI+1.)*k/12.
			line.append(Vector3(-.4+i*.2-cos(a)*.17,.46+.35*sin(a)+(.06 if i%2 else -.02),.011*(i%2)))
		pipe(line,.0065,WIRE,"enamel",4)

func blocks(a: Vector3,b: Vector3,out: Vector3,run: float) -> void:
	# The crest follows the stones: every one ends at its own height.
	const HALF := .21
	var l := Vector2(b.x-a.x,b.z-a.z).length()
	var at := 0.
	var last := -1.
	while at<l-.01:
		var w := rng.randf_range(.34,.86)
		if at+w>l-.3:w=l-at
		var p := a.lerp(b,at/l)
		var q := a.lerp(b,(at+w)/l)
		var h0 := 1.05+rng.randf_range(-.055,.045)
		var h1 := h0+rng.randf_range(-.03,.03)
		var crown := rng.randf_range(.02,.06)
		for side: float in [1.,-1.]:
			var o := out*HALF*side
			# Seen from outside b is on the right when a, b and up turn left.
			var flip := (q-p).cross(U).dot(o)<0.
			var c0 := q if flip else p
			var c1 := p if flip else q
			var k0 := h1 if flip else h0
			var k1 := h0 if flip else h1
			var u0 := run+at+(w if flip else 0.)
			var u1 := run+at+(0. if flip else w)
			var uv := [Vector2(u0,.3),Vector2(u1,.3),Vector2(u1,.9+k1),Vector2(u0,.9+k0)]
			if flip:uv=[Vector2(-u0,.3),Vector2(-u1,.3),Vector2(-u1,.9+k1),Vector2(-u0,.9+k0)]
			var n := o.normalized()
			Shore.masonry(t,"palestone",c0+o-U*.6,c1+o-U*.6,c1+o+U*k1,c0+o+U*k0,uv,n,n)
			var top := (n*.25+U).normalized()
			Shore.masonry(t,"palestone",c0+o+U*k0,c1+o+U*k1,c1+U*(k1+crown),c0+U*(k0+crown),
				[Vector2(u0,2.2),Vector2(u1,2.2),Vector2(u1,2.4),Vector2(u0,2.4)],top,top)
		# The step up or down to the next stone, closed on both sides.
		if last<0.:last=-.6
		var lo := minf(last,h0)
		var hi := maxf(last,h0)+.05
		var way := (q-p).normalized()
		var face_ := -way if h0>last else way
		var r := face_.cross(U)*HALF*-1.
		Shore.masonry(t,"palestone",p-r+U*(lo-.02),p+r+U*(lo-.02),p+r+U*(hi-.05),p-r+U*(hi-.05),[Vector2(3.1,3.),Vector2(3.52,3.),Vector2(3.52,3.4),Vector2(3.1,3.4)],face_,face_)
		last=h1
		at+=w
	if b.x>677.:
		var e := (b-a).normalized()
		var r := e.cross(U)*HALF*-1.
		Shore.masonry(t,"palestone",b-r-U*.6,b+r-U*.6,b+r+U*last,b-r+U*last,[Vector2(3.1,3.),Vector2(3.52,3.),Vector2(3.52,4.6),Vector2(3.1,4.6)],e,e)
