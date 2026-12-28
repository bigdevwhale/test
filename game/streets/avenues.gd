extends "res://game/commercial.gd"
## Map-driven assembly of the two historic avenues. Existing civic landmarks
## and the esplanades remain in their own builders.

const Stepnaya = preload("res://game/streets/avenues_stepnaya.gd")
const Flats = preload("res://game/streets/avenues_flats.gd")
const Engelsa = preload("res://game/streets/avenues_engelsa.gd")
const Embankment = preload("res://game/streets/avenues_embankment.gd")
const Classic = preload("res://game/streets/avenues_classic.gd")
const Civic = preload("res://game/streets/avenues_civic.gd")
const Retail = preload("res://game/streets/avenues_retail.gd")
const CLASSIC := ["L14","L16","L17","L18","L19","L21"]
const CIVIC := ["L2a","L4","L10","V6","V8","V22","V22yard"]
const RETAIL := ["L7","L26court","L29a","V11a","V16a","D14a"]

var stepnaya: Stepnaya
var flats: Flats
var engelsa: Engelsa
var embankment: Embankment
var classic: Classic
var civic: Civic
var retail: Retail
var pollards := []
const Pollard := preload("res://game/streets/pollard.gd")
var pickets := []


func start() -> void:
	materials(1955)
	var folded := ShaderMaterial.new()
	folded.shader=preload("res://game/sh/avenues_skin.gdshader")
	t.mats.av_skin=folded
	var glass := ShaderMaterial.new()
	glass.shader=preload("res://game/sh/avenues_glass.gdshader")
	t.mats.av_glass=glass
	t.wallmat("av_bark","bark_brown_02",1.131,.135,.0,.895,.0,1.158)
	stepnaya=Stepnaya.new(t,range_end)
	flats=Flats.new(t,range_end)
	engelsa=Engelsa.new(t,range_end)
	embankment=Embankment.new(t,range_end)
	classic=Classic.new(t,range_end)
	civic=Civic.new(t,range_end)
	retail=Retail.new(t,range_end)


func replace_house(b: Dictionary) -> bool:
	if not b.has("avenue"):return false
	var tag: String=b.avenue.tag
	if tag in CLASSIC:
		classic.build(b)
	elif tag in CIVIC:
		civic.build(b)
	elif tag in ["E3","E5","E5a"]:
		engelsa.build(b)
	elif tag in ["N18","N20","N22"]:
		embankment.build(b)
	elif tag in ["M35","S1a"]:
		stepnaya.build(b)
	elif tag in RETAIL:
		retail.build(b)
	elif Flats.STRIPS.has(tag) or tag in Flats.TOWERS or tag in Flats.SLABS or tag in Flats.TILED or tag in Flats.WHITE_BRICK:
		flats.build(b)
	else:
		return false
	if tag in ["L16","L17","L19","L21","V21"]:gardens(b)
	for row in b.avenue.get("pollards",[]):
		var mid := t.gy(row[0],row[1])
		pollards.append(Transform3D(Basis(U,mid.x*.832+mid.z),mid).scaled_local(Vector3(1.,1.34+.17*sin(mid.x*2.3+mid.z),1.)*row[2]))
		obstacle(mid,.23)
	return true


func finish() -> void:
	flats.display()
	stepnaya.display()
	engelsa.display()
	classic.display()
	preload("res://game/streets/avenues_campus.gd").new(t,range_end).layout()
	preload("res://game/streets/avenues_larch.gd").new(t,range_end).layout()
	if not pickets.is_empty():t.many(t.shape(picket),pickets,[],150.,true)
	if not pollards.is_empty():
		var rows := []
		for k in Pollard.KINDS:rows.append([])
		for i in pollards.size():rows[(i*5+i/3)%Pollard.KINDS].append(pollards[i])
		for k in Pollard.KINDS:
			t.many(t.shape(linden.bind(k)),rows[k],[],119.,true)
			t.many(sprouts(k),rows[k],[],168.,true)


func linden(kind := 0) -> void:
	# Narrow cut-back lime, one of six. Its leaves come from sprouts().
	Pollard.build(self,kind,"av_bark",Color("58483c"),Color("ccccc1"),true)


func sprouts(kind := 0) -> ArrayMesh:
	# Dense yearly shoots on the cut heads and along the stem. Each lime is
	# a narrow leafy column in the panoramas, without a natural crown.
	var flora := Flora.new()
	flora.world=t.world
	var b := Flora.Buf.new()
	var rng := RandomNumberGenerator.new()
	rng.seed=1716+kind
	var heads := []
	var tips := Pollard.crowns(kind,true)
	for tip: Array in tips:
		heads.append([tip[0]+U*.10,.33*tip[1],roundi(27*6./tips.size())])
	for j in 5:heads.append([Basis(U,j*2.1+kind).x*.13+U*(2.0+j*.24),.22,13])
	for head: Array in heads:
		for i: int in head[2]:
			var az: float = i*2.39996+head[0].y*7.
			var up := rng.randf_range(-.42,.96)
			var dir := Vector3(cos(az)*sqrt(1.-up*up),up,sin(az)*sqrt(1.-up*up))
			var axis := (dir+U*.34).normalized()
			var side := axis.cross(Vector3(.31,.2,.93)).normalized().rotated(axis,rng.randf()*3.14)
			flora.card(b,head[0]+dir*head[1]*rng.randf_range(.12,.71),axis,side,rng.randf_range(.29,.43),i%3,Vector2(2,2),false,
				U*3.,Vector3(.76,1.42,.76),rng,4.,.19 if i%3==0 else .0)
	var m := ArrayMesh.new()
	var leaf := flora.shader("leaf")
	leaf.set_shader_parameter("tex",preload("res://tex/tilia.png"))
	leaf.set_shader_parameter("tint",Color(.892,.969,.883))
	leaf.set_shader_parameter("thin",.41)
	leaf.set_shader_parameter("wind",.38)
	leaf.set_shader_parameter("species",3)
	leaf.set_shader_parameter("seasonal",preload("res://tex/twigs.png"))
	b.add(m,leaf)
	flora.free()
	return m


func gardens(b: Dictionary) -> void:
	var walls: Array=b.avenue.walls
	var tag: String=b.avenue.tag
	for j in walls.size():
		var a: Array=walls[j]
		var c: Array=walls[(j+1)%walls.size()]
		var side := int(a[2])
		if side!=0 and not (tag=="L21" and side==1):continue
		var start := Vector3(a[0],0.,a[1])
		var stop := Vector3(c[0],0.,c[1])
		var right := start.direction_to(stop)
		var f := Transform3D(Basis(right,U,right.cross(U)),start.lerp(stop,.5))
		var extent := start.distance_to(stop)*.5
		match tag:
			"L16":
				fence(f,-extent,-8.664,10.451,1)
				fence(f,-4.58,extent,10.451,1)
			"L19":
				# Brown sheet on both sides of the pavilion. How far it runs
				# is estimated, the panorama only shows the first metres.
				sheet(f,-extent-12.4,-extent,-.42)
				sheet(f,extent,extent+10.6,-.42)
			"L17":
				slabs(f,extent,extent+12.7,-.42)
			"L21":
				if side==0:
					fence(f,-extent,-13.02,4.299)
					fence(f,-8.024,3.546,4.299)
					fence(f,7.648,11.67,4.299)
					fence(f,16.108,extent,4.299)
				else:
					fence(f,-extent+.68,extent-.79,3.816)
			"V21":
				fence(f,-extent-.77,extent+.42,3.81,2)


func picket() -> void:
	# Thin upright bars on the white wall in front of 16.
	for i in 14:part(Transform3D.IDENTITY,Vector3((i-6.5)*.154,.46,0.),.018,1.02,.018,Color("2b2e2f"),"enamel")


func sheet(f: Transform3D,left: float,right: float,z: float) -> void:
	var n := maxi(1,roundi((right-left)/2.4))
	var w := (right-left)/n
	for i in n:
		var a := f*Vector3(left+i*w,0.,z)
		var b := f*Vector3(left+(i+1)*w,0.,z)
		a.y=t.world.ground(a.x,a.z)
		b.y=t.world.ground(b.x,b.z)
		var brown := Color(Color("4f2a22"),.53)
		for s: int in [0,1]:
			var p := a if s==0 else b
			var q := b if s==0 else a
			t.quad("av_skin",p+U*.05,q+U*.05,q+U*2.,p+U*2.,brown,Rect2(0.,0.,w,1.95))
		rod(a-U*.2,a+U*2.02,.04,brown,"enamel",6)
		rod(a+U*2.01,b+U*2.01,.03,brown,"enamel",5)
		t.rail(Town.v2(a),Town.v2(b))


func slabs(f: Transform3D,left: float,right: float,z: float) -> void:
	# Pale precast rails between posts beyond the corner of 17.
	var n := maxi(1,roundi((right-left)/2.5))
	var w := (right-left)/n
	var pale := Color("cfcabd")
	for i in n+1:
		var a := f*Vector3(left+i*w,0.,z)
		a.y=t.world.ground(a.x,a.z)
		part(Transform3D(f.basis,a),Vector3(0.,-.2,0.),.16,1.42,.16,pale,"stone")
		if i==n:break
		var b := f*Vector3(left+(i+1)*w,0.,z)
		b.y=t.world.ground(b.x,b.z)
		var x := (b-a).normalized()
		var q := Transform3D(Basis(x,f.basis.z.cross(x),f.basis.z),a.lerp(b,.5))
		for y: float in [.08,.47,.86]:part(q,Vector3(0.,y,0.),a.distance_to(b),.29,.07,pale.darkened(.05),"stone")
		t.rail(Town.v2(a),Town.v2(b))


func fence(f: Transform3D,left: float,right: float,z: float,kind := 0) -> void:
	# Leave each known entrance open. Rails follow the footway grade,
	# including the small fall towards the junctions.
	var n := maxi(1,roundi((right-left)/2.156))
	var color := [Color("50443d"),Color("353936"),Color("518293")][kind] as Color
	var prev := Vector3.ZERO
	for i in n+1:
		var x := lerpf(left,right,float(i)/n)
		var p := f*Vector3(x,0.,z)
		p.y=t.world.ground(p.x,p.z)
		var h := .798 if kind==2 else (1.52 if kind==1 else .892)
		rod(p-U*.12,p+U*h,.034,color,"enamel",7)
		if i:
			t.rail(Town.v2(prev),Town.v2(p))
			for y in [.52 if kind==1 else .146,h-.08]:rod(prev+U*y,p+U*y,.027,color,"enamel",6)
			if kind==1:
				var run := p-prev
				run.y=0.
				pickets.append(Transform3D(Basis(run/2.156,U,run.normalized().cross(U)),prev.lerp(p,.5)))
			else:
				rod(prev+U*.164,p+U*(h-.096),.015,color,"enamel",6)
				rod(p+U*.164,prev+U*(h-.096),.015,color,"enamel",6)
			if kind==1:
				var level := minf(prev.y,p.y)
				var d := prev.distance_to(p)
				var q := Transform3D(f.basis,prev.lerp(p,.5))
				q.origin.y=level-.43
				part(q,Vector3.ZERO,d+.038,.896,.247,MARBLE,"stone")
				part(q,Vector3(0.,.877,0.),d+.032,.068,.282,CHALK)
			if kind==2:
				ring(prev.lerp(p,.5)+U*.411,f.basis.z,.172,.021,color,"enamel",12,5)
		prev=p
