extends "res://game/civic.gd"
## White Rotunda and lakeside steps. A single set of nosings determines
## the visible stairs, the rail offsets, the foot collision and the landings.
const TREAD := Color("bcaea1")
const RISER := Color("9d9790")
const CAP := Color("b5aca1")
const POLE := Color("2d3134")
const GREY := Color("91969a")
const EDGE := Color("6c706c")
const DARK_PIPE := Color("515c60")
var ovals := []
var shrubs := []
var posts := {}
# White rails on the two flights to the Lower Pond.
var pale := false
var rng := RandomNumberGenerator.new()

func build() -> void:
	rng.seed = 94550848
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/sh/paver.gdshader")
	m.set_shader_parameter("body",preload("res://tex/concrete_wall_006_d.jpg"))
	m.set_shader_parameter("detail",preload("res://tex/concrete_wall_006_n.jpg"))
	t.mats.paver = m
	var laid := ShaderMaterial.new()
	laid.shader = preload("res://game/sh/stair_paver.gdshader")
	laid.set_shader_parameter("body",preload("res://tex/concrete_wall_006_d.jpg"))
	laid.set_shader_parameter("detail",preload("res://tex/concrete_wall_006_n.jpg"))
	t.mats.stair_paver = laid
	for s in t.d.steps:
		run(s)
	t.many(t.shape(oval),ovals,[],82.)
	t.many(t.hedge,shrubs,[],156.)

func run(s: Dictionary) -> void:
	var pts := PackedVector3Array()
	var sides := PackedVector3Array()
	var width: float = s.w
	var main: bool = s.white
	pale = s.get("pale",false)
	for row in s.pts:
		pts.append(Vector3(row[0],row[2],row[1]))
	for i in pts.size():
		var a := pts[maxi(0,i-1)]
		var b := pts[i]
		var c := pts[mini(i+1,pts.size()-1)]
		var u := U.cross(b-a).normalized()
		var v := U.cross(c-b).normalized()
		var tangent := (u+v).normalized()
		sides.append(tangent/maxf(.55,maxf(tangent.dot(u),tangent.dot(v))))
	var n := 0
	var last_lamp := -6
	# Middle of each pocket added opposite a bench. No shrub grows there.
	var beside := []
	for k in s.get("twin",[]):
		var mid := (pts[int(k)]+pts[int(k)+1])*.5
		beside.append(mid-U.cross(pts[int(k)+1]-pts[int(k)]).normalized()*float(s.bay[int(k)])*2.8)
	for i in pts.size()-1:
		var a := pts[i]
		var b := pts[i+1]
		var across := U.cross(b-a).normalized()
		var along := across.cross(U)
		var total := (b-a).dot(along)
		var count := int(s.n[i])
		var depth := total/maxi(1,count)
		var f := Transform3D(Basis(across,U,along),a)
		for j in maxi(1,count):
			var q := f.translated_local(B*(j+.5)*depth)
			q.origin.y = lerpf(a.y,b.y,float(j+1)/maxi(1,count))
			if b.y<a.y: q.origin.y = lerpf(a.y,b.y,float(j)/count)
			if count>0:
				tread(q,width,depth,1. if b.y>a.y else -1.)
			else:
				landing(q,width,depth,sides[i],sides[i+1])
		for side: int in [-1,1]:
			var p := a+sides[i]*side*(width*.5-.05)
			var q := b+sides[i+1]*side*(width*.5-.05)
			if int(s.bay[i])==side or (int(s.bay[i])==-side and s.get("twin",[]).has(float(i))):
				var ext := across*2.554*side
				landing(Transform3D(f.basis,(p+q+ext)*.5),2.558,total,across,across)
				balustrade(p,p+ext,true)
				balustrade(p+ext,q+ext,true)
				if int(s.bay[i])==side or i==int(s.twin[0]):balustrade(q+ext,q,true)
				else:
					# Upper edge without a rail: a flaking white kerb over a wall
					# with a coat of bitumen, as on the picture down the stairs.
					t.rail(Town.v2(q+ext),Town.v2(q))
					beam(q+ext+U*.05,q+U*.05,.31,.21,Color("cdcac0"),"plaster")
					beam(q+ext-U*.69+along*.02,q-U*.69+along*.02,.29,1.27,Color("24262a"),"stone")
			else:
				balustrade(p,q,main)
		if main:
			if n-last_lamp>=26 or (i==pts.size()-2 and n-last_lamp>9):
				var side := 1. if int(s.bay[i])!=1 else -1.
				if s.get("twin",[]).has(float(i)):
					side=-float(s.bay[i])
					lamp(b+across*4.62*side,-across*side)
				else:lamp(a+across*2.127*side,-across*side)
				last_lamp=n
			if count>0:
				for side: int in [-1,1]:
					for k in ceili(total/.896):
						if n<140 and rng.randf()>.4:continue
						var p := a.lerp(b,k*.896/total)+across*side*rng.randf_range(2.17,2.824)
						var h := rng.randf_range(.783,1.715)
						var m := Transform3D(Basis(U,rng.randf_range(.0,TAU)),t.gy(p.x,p.z)-U*.052)
						if beside.any(func(c:Vector3)->bool:return Vector2(c.x-p.x,c.z-p.z).length()<2.5):continue
						shrubs.append(m.scaled_local(Vector3(h*.886,h*.812,h*.942)))
			n+=count
	if main: assert(n==211)

func tread(q: Transform3D,w: float,depth: float,uphill: float) -> void:
	# Two courses of brick between the concrete nosing and the next step.
	part(q,-U*.854,w,.802,depth+.003,RISER,"stone")
	var c:=TREAD.darkened(rng.randf_range(.0,.053))
	part(q,-U*.062+B*(.034*uphill),w,.062,depth-.068,c,"stair_paver")
	part(q,-U*.205-B*((depth*.5-.031)*uphill),w,.201,.079,CAP,"stair_paver")
	part(q,-U*.025-B*((depth*.5-.031)*uphill),w,.025,.077,CAP.lightened(.044),"stone")
	t.add_deck(q,w,depth+.002,q.origin.y)

func landing(q: Transform3D,w: float,d: float,s1: Vector3,s2: Vector3) -> void:
	var u := q.basis.z*d*.5
	var a := q.origin+u-s2*w*.5
	var b := q.origin+u+s2*w*.5
	var c := q.origin-u+s1*w*.5
	var e := q.origin-u-s1*w*.5
	t.quad("stair_paver",a,b,c,e,TREAD,Rect2(0,0,w,d))
	for pair in [[a,b],[b,c],[c,e],[e,a]]:
		t.quad("stone",pair[0]-U*1.336,pair[1]-U*1.336,pair[1],pair[0],RISER,Rect2(0,0,pair[0].distance_to(pair[1]),1.336))
	t.add_paved_polygon(PackedVector2Array([Town.v2(a),Town.v2(b),Town.v2(c),Town.v2(e)]),q.origin.y)

func beam(a:Vector3,b:Vector3,w:float,h:float,col:Color,mat:="enamel") -> void:
	var axis := a.direction_to(b)
	var x := U.cross(axis).normalized()
	var y := axis.cross(x)
	var tr := Transform3D(Basis(x,y,axis),a.lerp(b,.5)-y*(h*.5))
	part(tr,Vector3.ZERO,w,h,a.distance_to(b)+.016,col,mat)

func oval() -> void:
	var path := PackedVector3Array()
	for i in 21:
		var a := i*TAU/20.
		path.append(Vector3(0,.271*cos(a),.5*sin(a)))
	pipe(path,.013,GREY,"enamel",6)

func balustrade(a: Vector3,b: Vector3,main: bool) -> void:
	t.rail(Town.v2(a),Town.v2(b))
	var path:=b-a
	var axis:=U.cross(path).normalized()
	var along:=axis.cross(U)
	var span:=path.dot(along)
	var n:=maxi(1,roundi(span/1.94))
	var color:=GREY if main else Color("dfe1de") if pale else DARK_PIPE
	beam(a-U*.201,b-U*.201,.136,.677,RISER,"stone")
	beam(a+U*.141,b+U*.141,.155,.037,CAP,"stone")
	for i in n+1:
		var p := a.lerp(b,float(i)/n)
		var key := Vector3i((p*100.).round())
		if posts.has(key):continue
		posts[key]=1
		var m:=Transform3D(Basis(axis,U,along),p)
		part(m,U*.147,.087,.058,.087,EDGE,"steel")
		part(m,U*.202,.046,.893,.049,color,"enamel")
	if not main:
		for height in [.326,.595,.769,1.072]:
			var h: Vector3=U*height
			rod(a+h,b+h,.036 if height>1 else .018,Color("e3e5e2") if pale else Color("abb3af"),"enamel" if pale else "steel",9)
		return
	beam(a+U*1.098,b+U*1.098,.071,.047,GREY)
	for h in [.303,.873]:
		beam(a+U*h,b+U*h,.034,.033,GREY)
	var pitch:=path.y/span
	var per:=maxi(1,roundi(span/(.408*n)))
	var length_:float=(span/n-.057)/per
	# Shear the vertical iron ovals along the oblique lower rail.
	var skew:=Basis(axis,U,(along+U*pitch)*(length_-.011))
	for i in n:
		for j in per:
			var u:float=(.0285+(j+.5)*length_)/span+float(i)/n
			ovals.append(Transform3D(skew,a.lerp(b,u)+U*.588))

func lamp(p:Vector3,inward:Vector3) -> void:
	# Square anthracite post with an arm folded up over the steps and a strip
	# of light along its underside, as in the photographs of the stairs.
	p.y = maxf(p.y,t.world.ground(p.x,p.z))
	var elbow := p+U*3.92
	var tip := elbow+inward*.93+U*.79
	var side := U.cross(inward).normalized()
	part(Transform3D(Basis(side,U,inward),p),-U*.415,.112,4.355,.112,POLE,"enamel")
	part(Transform3D(Basis(side,U,inward),p),-U*.06,.236,.082,.236,POLE,"enamel")
	beam(elbow-inward*.05-U*.04,tip,.112,.112,POLE)
	var axis := elbow.direction_to(tip)
	var under := axis.cross(side).normalized()
	if under.y>0.:under=-under
	beam(elbow.lerp(tip,.34)+under*.112,tip-axis*.06+under*.112,.074,.014,CHALK,"lamp")
	t.small_lamp(elbow.lerp(tip,.7)+under*.2,.914)
	obstacle(p,.105,7)
