extends "res://game/streets/volgogradsky.gd"
## Clipped birches of Sadrieva between no. 24A and Griboedova: a white
## stem and a dense egg of leaves on top, panoramas of 25 May 2025. The strip
## of grass and the side are from the photographs, single places estimated.

const LINE := [Vector2(-699.77,1231.88),Vector2(-696.62,1336.2),Vector2(-694.53,1405.79),Vector2(-692.69,1466.79),Vector2(-688.23,1614.51),Vector2(-686.29,1677.36)]
## Offset from the axis, from and to along the street.
const ROWS := [
	[-7.4,1240.,1309.],[-7.4,1319.,1395.],[7.4,1240.,1336.],[7.4,1345.,1396.],
	[-7.4,1424.,1461.],[-7.4,1474.,1503.],[-7.3,1533.,1558.],[-7.3,1576.,1609.],[-7.3,1620.,1664.],
	[7.4,1426.,1664.],
]
## Stems left bare after the crown was cut: x, z, height.
## Apple trees of Griboedova, finer and darker than the clipped bushes.
var thicket := [[],[]]
const TOPPED := [[-697.6,1548.4,4.6],[-697.4,1575.4,4.4],[-695.9,1528.2,4.2]]


func finish() -> void:
	wear.seed = 1178
	var crowns := [[[],[]],[[],[]],[[],[]],[]]
	for row: Array in ROWS:
		var z: float = row[1]
		while z<row[2]:
			var p := t.gy(_street_x(z)+row[0]+wear.randf_range(-.25,.25),z)
			if t.world.on(p.x,p.z).r<.3 and not _topped_near(p):_birch(p,wear.randf_range(5.,7.1),wear.randf_range(2.2,3.3),crowns)
			z += wear.randf_range(5.2,6.4)
	_rows(crowns)
	for q: Array in TOPPED:
		var p := t.gy(q[0],q[1])
		var lean := Vector3(wear.randf_range(-.3,.3),0,wear.randf_range(-.3,.3))
		# Bent stem, grey brown bark, cut flat at the top.
		var last := p-U*.2
		for k in range(1,6):
			var next := p+U*float(q[2])*k/5.+lean*k/5.+f_bend(k/5.)*lean.normalized()
			rod(last,next,.2-.008*(k-1),Color("a99a84"),"ks_bark",10,.2-.008*k)
			last = next
		obstacle(p,.2,7)
	_shelter(-636.3,1832.6,-2.214)
	_drilling_office()
	_garden_fences()
	_thickets()
	_old_yard()
	# Bushes at both sides of the stairs of no. 21.
	for q: Vector2 in [Vector2(-687.6,1184.6),Vector2(-687.8,1186.6),Vector2(-687.5,1193.),Vector2(-687.7,1195.2),Vector2(-687.2,1197.3),Vector2(-685.6,1199.),Vector2(-685.2,1181.6)]:
		_shrub(t.gy(q.x,q.y),wear.randf_range(.38,.6))
	super.finish()


## Dense light bushes of Griboedova: the overgrown strip before no. 11, the
## lawn of no. 19 and the apple trees at nos. 13 and 15. Bearings are from the
## panoramas of 25 and 26 May 2025, single places are estimated.
func _thickets() -> void:
	var spots: Array = []
	for i in 20:
		spots.append([-889.5+i*1.82+wear.randf_range(-1.,1.),1671.1+wear.randf_range(-1.8,1.8),wear.randf_range(.45,1.)*(1.5 if i%4==1 else 1.)])
	for i in 9:
		for z: float in [1667.6,1670.4]:
			spots.append([-676.5+i*2.7+wear.randf_range(-.7,.7),z+wear.randf_range(-.6,.6),wear.randf_range(.5,.8) if i<4 else wear.randf_range(.8,1.35)])
	for q: Vector2 in [Vector2(-680.2,1666.4),Vector2(-677.6,1664.8),Vector2(-674.4,1665.6),Vector2(-678.4,1668.4)]:
		spots.append([q.x,q.y,wear.randf_range(.4,.7)])
	for q: Array in spots:
		if t.world.on(q[0],q[1]).r<.3:_shrub(t.gy(q[0],q[1]),q[2])
	for q: Array in [[-778.,1672.,1.15],[-775.2,1672.6,.95],[-784.4,1672.8,1.05],[-750.6,1670.8,1.1],[-747.2,1670.2,1.2],[-742.8,1670.9,1.25],[-739.6,1670.3,1.1]]:
		var p := t.gy(q[0],q[1])
		var s: float = q[2]
		for k in 3:
			var out := Basis(U,k*TAU/3.+s*9.).x
			rod(p+out*.06-U*.1,p+out*.2*s+U*.6*s,.04,Color("6e6153"),"ks_bark",6,.035)
		# Wide uneven crown of four parts, no clipped ball.
		var turn := wear.randf()*TAU
		for k in 4:
			var out := Basis(U,turn+k*TAU/3.+wear.randf_range(-.4,.4)).x*(wear.randf_range(.75,1.1) if k<3 else .1)*s
			var part_: float = s*(wear.randf_range(.5,.72) if k<3 else .74)
			_crown(p+out+U*s*(wear.randf_range(.55,.95) if k<3 else 1.35),part_,true)
		# Leaves down to the grass, the stems do not show on the panoramas.
		for k in 3:_crown(p+Basis(U,turn+1.+k*TAU/3.).x*.72*s-U*.12,.5*s,true)
		obstacle(p,.3,6)
	bushes(thicket,170.,Color(.9,.95,.62))


## Foliage of one part of a crown, as in _shrub() but without collision.
func _crown(p: Vector3,high: float,own := false) -> void:
	var fine := .74 if own else 1.
	for i in 11 if own else 7:
		var level := 0 if i<(6 if own else 4) else 1
		var reach: float = .62 if level==0 else .36
		var out := Basis(U,i*TAU/((6. if own else 4.) if level==0 else (5. if own else 3.))+wear.randf()*.8).x*reach*high
		var place := Transform3D(Basis(U,wear.randf()*TAU),p+out+U*(level*.7+wear.randf_range(-.15,.2))*high)
		(thicket if own else shrubs)[i%2].append(place.scaled_local(Vector3(1.15,1.1,1.15)*high*fine*wear.randf_range(.8,1.1)))


## Grey plank fences, sheds and two old poles at the west end of Griboedova,
## panorama av_s1140p0 of 25 May 2025. Lengths are partly estimated.
func _old_yard() -> void:
	var greys := [Color("7d776f"),Color("6d6862"),Color("8a837a"),Color("757068")]
	for run: Array in [[-1185.,-1164.4,1699.2],[-1157.6,-1144.4,1698.8],[-1133.6,-1104.,1698.4]]:
		var x: float = run[0]
		while x<run[1]:
			var p := t.gy(x,run[2])
			var f := Transform3D(Basis(Vector3(0,0,1),wear.randf_range(-.03,.03)),p)
			part(f,Vector3(0,-.15,0),.135,wear.randf_range(1.85,2.15),.025,greys[wear.randi()%4],"planks")
			x += .165
		var a := t.gy(run[0],run[2]+.05)
		var last := a
		x = run[0]
		while x<run[1]:
			var next: float = minf(x+2.6,run[1])
			var b := t.gy(next,run[2]+.05)
			for y: float in [.45,1.5]:rod(last+U*y,b+U*y,.035,greys[1],"planks",4)
			rod(last-U*.2,last+U*1.8,.06,greys[1],"planks",5)
			last = b
			x = next
		t.rail(Vector2(run[0],run[2]),Vector2(run[1],run[2]))
	# Shed of old boards with a rusty and a light sheet on top.
	for q: Array in [[-1161.,1700.9,6.4,3.4,1.95],[-1174.2,1703.4,4.6,3.2,2.2],[-1128.,1702.,7.,4.4,2.6]]:
		var f := t.gy(q[0],q[1])
		var g := Transform3D(Basis.IDENTITY,f)
		for i in 9:part(g,Vector3(0,-.2+i*(q[4]+.2)/9.,0),q[2],(q[4]+.2)/9.-.02,q[3],greys[i%4],"planks")
		var tilt := Transform3D(Basis(Vector3(1,0,0),.09),f+U*q[4])
		part(tilt,Vector3(-q[2]*.18,.02,0),q[2]*.68,.06,q[3]+.6,Color("a08d7c"),"slate")
		part(tilt,Vector3(q[2]*.33,.03,0),q[2]*.38,.06,q[3]+.5,Color("b9b8b2"),"slate")
		t.block(PackedVector2Array([Vector2(q[0]-q[2]*.5,q[1]-q[3]*.5),Vector2(q[0]+q[2]*.5,q[1]-q[3]*.5),Vector2(q[0]+q[2]*.5,q[1]+q[3]*.5),Vector2(q[0]-q[2]*.5,q[1]+q[3]*.5)]))
	# Weeds and low bushes between the road and the fence.
	for i in 124:
		var x := -1185.+i*.65+wear.randf_range(-.6,.6)
		if x>-1144. and x<-1133.5:continue
		_crown(t.gy(x,wear.randf_range(1695.6,1698.1)),wear.randf_range(.2,.55))
	var poles: Array = []
	for q: Vector2 in [Vector2(-1153.2,1696.2),Vector2(-1148.6,1695.6)]:
		var p := t.gy(q.x,q.y)
		rod(p-U*.3,p+U*8.6,.13,Color("5f564c"),"ks_bark",8,.09)
		part(Transform3D(Basis.IDENTITY,p),Vector3(0,8.1,0),.1,.1,1.5,Color("5f564c"),"planks")
		obstacle(p,.16,6)
		poles.append(p+U*8.2)
	var gable_ := t.gy(-1153.3,1706.)+U*5.2
	for ends: Array in [[poles[0],poles[1],.05],[poles[0],gable_,.35]]:
		var last: Vector3 = ends[0]
		for k in range(1,8):
			var q: Vector3 = (ends[0] as Vector3).lerp(ends[1],k/7.)-U*float(ends[2])*sin(PI*k/7.)
			rod(last,q,.014,Color("2f2f2f"),"steel",3)
			last = q


## Low blue fences around the beds at Griboedova 13 and 15.
func _garden_fences() -> void:
	var blue := Color("3f9dbd")
	for line: Array in [[Vector2(-786.,1670.6),Vector2(-773.4,1670.6)],[Vector2(-752.4,1669.2),Vector2(-737.6,1668.9)]]:
		var a: Vector2 = line[0]
		var b: Vector2 = line[1]
		var n := roundi(a.distance_to(b)/1.8)
		for i in n:
			var p := t.gy(lerpf(a.x,b.x,float(i)/n),lerpf(a.y,b.y,float(i)/n))
			var q := t.gy(lerpf(a.x,b.x,float(i+1)/n),lerpf(a.y,b.y,float(i+1)/n))
			rod(p-U*.1,p+U*.78,.026,blue,"enamel",5)
			for y: float in [.2,.62]:rod(p+U*y,q+U*y,.018,blue,"enamel",4)
			for j in range(1,9):
				var m := p.lerp(q,j/9.)
				rod(m+U*.1,m+U*.72,.012,blue,"enamel",3)


func _drilling_office() -> void:
	# No. 22 behind its terrace: rubble wall at the pavement, glazed entrance
	# under a pale fascia, posts with a chain along the lawn. The lettering on
	# the fascia is not legible and left out. Panorama of 25 May 2025.
	if not t.mats.has("fieldstone"):
		var rubble := ShaderMaterial.new()
		rubble.shader = preload("res://game/sh/boulder_wall.gdshader")
		rubble.set_shader_parameter("diffuse",preload("res://tex/concrete_wall_006_d.jpg"))
		rubble.set_shader_parameter("bump",preload("res://tex/concrete_wall_006_n.jpg"))
		rubble.set_shader_parameter("painted",false)
		t.world.feed(rubble)
		t.mats["fieldstone"] = rubble
	var stones := [Color("77726c"),Color("85796f"),Color("6a6765"),Color("8d7a70")]
	var line := [Vector2(-732.,1108.6),Vector2(-722.8,1109.4),Vector2(-720.4,1112.),Vector2(-720.4,1158.),Vector2(-722.8,1160.6),Vector2(-732.,1161.4)]
	for i in line.size()-1:
		var a: Vector2 = line[i]
		var b: Vector2 = line[i+1]
		var n := maxi(1,ceili(a.distance_to(b)/2.3))
		for j in n:
			var p := a.lerp(b,(j+.5)/n)
			var dir := (b-a).normalized()
			var f := Transform3D(Basis(Vector3(dir.x,0,dir.y),U,Vector3(-dir.y,0,dir.x)),Vector3(p.x,0,p.y))
			var span := a.distance_to(b)/n
			part(f,Vector3(0,25.2,0),span+.03,2.12,.5,stones[i%2],"fieldstone")
			part(f,Vector3(0,27.3,0),span+.03,.1,.62,Color("8f8c86"),"stone")
		t.rail(a,b,25.2,27.6)
	var e := Transform3D(Basis(U,PI*.5),Vector3(-744.55,27.25,1134.5))
	var dark := Color("3d3f42")
	part(e,Vector3(0,-.5,.8),8.6,.62,2.6,Color("77746e"),"stone")
	part(e,Vector3(0,3.05,.75),8.6,1.05,1.6,Color("c5cbd0"),"cassette")
	for y: float in [2.95,4.1]:part(e,Vector3(0,y,.78),8.8,.1,1.75,dark,"enamel")
	for s: float in [-1.,1.]:part(e,Vector3(s*3.7,.1,.6),1.1,2.9,1.2,dark,"stone")
	for k in 6:
		glass(pos(e,(k-2.5)*1.02,.2,.42),.98,2.7)
		part(e,Vector3((k-2.5)*1.02+.51,.12,.45),.07,2.8,.09,Color("e4e4df"),"enamel")
	part(e,Vector3(0,2.2,.46),6.1,.08,.09,Color("e4e4df"),"enamel")
	var last := Vector3.ZERO
	for k in 14:
		var p := t.gy(-708.5,1121.6+k*3.05)
		var f := Transform3D(Basis.IDENTITY,p)
		part(f,Vector3(0,-.2,0),.2,.86,.2,Color("8b8178"),"stone")
		part(f,Vector3(0,.66,0),.24,.07,.24,Color("b9b5ab"),"stone")
		obstacle(p,.14,6)
		var top := p+U*.56
		if k>0:
			var from := last
			for m in range(1,6):
				var c := last.lerp(top,m/5.)-U*.16*sin(PI*m/5.)
				rod(from,c,.016,Color("3a3a3a"),"steel",4)
				from = c
		last = top


func _shelter(x: float,z: float,turn: float) -> void:
	# Bus stop before no. 60: blue ends, glazed back, a round brown roof.
	var f := Transform3D(Basis(U,-turn),t.gy(x,z))
	var blue := Color("2358a6")
	part(f,Vector3(0,-.4,0),4.3,.5,1.9,Color("8c8a84"),"stone")
	for s: float in [-1.,1.]:
		part(f,Vector3(s*2.,.1,-.1),.07,2.05,1.3,blue,"metal")
		t.rail(Town.v2(f*Vector3(s*2.,0,-.75)),Town.v2(f*Vector3(s*2.,0,.55)))
	part(f,Vector3(0,.1,-.76),4.,.5,.05,blue,"metal")
	for k in 3:
		part(f,Vector3((k-1)*1.32,.62,-.75),1.26,1.45,.02,Color("b4c3c8"),"enamel")
		part(f,Vector3((k-1)*1.32+.66,.1,-.75),.05,2.05,.06,Color("c9cccc"),"enamel")
	t.rail(Town.v2(f*Vector3(-2.,0,-.76)),Town.v2(f*Vector3(2.,0,-.76)))
	for k in 6:
		var a := PI*k/6.
		var b := PI*(k+1)/6.
		t.quad("metal",f*Vector3(-2.2,2.14+.42*sin(a),.85*cos(a)),f*Vector3(2.2,2.14+.42*sin(a),.85*cos(a)),
				f*Vector3(2.2,2.14+.42*sin(b),.85*cos(b)),f*Vector3(-2.2,2.14+.42*sin(b),.85*cos(b)),Color("5d4d45"),Rect2(0,0,4.4,.45))
	part(f,Vector3(0,.5,-.5),3.2,.07,.36,Color("8a6b4b"),"planks")
	part(f,Vector3(-2.35,.0,.6),.38,.6,.38,Color("c0532d"),"enamel")


func _street_x(z: float) -> float:
	for i in LINE.size()-1:
		var a: Vector2 = LINE[i]
		var b: Vector2 = LINE[i+1]
		if z<=b.y or i==LINE.size()-2:return lerpf(a.x,b.x,(z-a.y)/(b.y-a.y))
	return 0.


func f_bend(k: float) -> float:
	return -.38*sin(PI*k)


func _topped_near(p: Vector3) -> bool:
	for q: Array in TOPPED:
		if Vector2(p.x-q[0],p.z-q[1]).length()<2.4:return true
	return false


func _birch(p: Vector3,high: float,wide: float,crowns: Array) -> void:
	# Slightly crooked white stem, bare branches in the lower third of the
	# crown, then loose shoots with one or two sides missing.
	var bend := Basis(U,wear.randf()*TAU).x*wear.randf_range(.06,.24)
	var lean := Basis(U,wear.randf()*TAU).x*wear.randf_range(.04,.2)
	var last := p-U*.25
	var top := high-.6
	for k in range(1,6):
		var m := k/5.
		var next := p+U*top*m+lean*m+bend*sin(PI*m*1.3)
		rod(last,next,lerpf(.115,.035,(k-1)/5.),Color("dedcd3") if k<4 else Color("8b8071"),"ks_bark",8,lerpf(.115,.035,m))
		if k<3:
			for j in 3:
				# Dark scars, short and at different heights.
				var c := last.lerp(next,wear.randf_range(.15,.95))
				var side := Basis(U,wear.randf()*TAU)
				part(Transform3D(side,c+side.z*lerpf(.105,.08,m)),Vector3.ZERO,wear.randf_range(.05,.13),wear.randf_range(.025,.07),.02,Color("4a453d"),"ks_bark")
		last = next
	obstacle(p,.14,7)
	var low := high*wear.randf_range(.36,.43)
	var hole := wear.randf()*TAU
	var gap := wear.randf_range(.5,.95)
	for j in 6:
		var out := Basis(U,TAU*j/6.+wear.randf()*.7).x
		var m := lerpf(low-.35,low+.9,wear.randf())/top
		var from := p+U*top*m+lean*m+bend*sin(PI*m*1.3)
		rod(from,from+out*wide*.36+U*wear.randf_range(.45,.95),.028,Color("7a6f61"),"ks_bark",5,.012)
	var y := low+.25
	var i := 0
	while y<high-.3:
		var k := (y-low)/(high-low)
		# Widest a little below the middle, ragged from ring to ring.
		var r := maxf(wide*.5*sin(PI*pow(.12+.82*k,.85))-.28,.06)*wear.randf_range(.78,1.18)
		var n := maxi(1,roundi(TAU*r/1.5))
		var centre := p+U*(y-.35)+lean*(y/high)
		for j in n:
			var a := TAU*j/n+i*1.3+wear.randf()*.5
			var off := absf(wrapf(a-hole-y*.5,-PI,PI))
			if r>.4 and off<gap and wear.randf()<.8:continue
			var s := wear.randf_range(.72,1.2)
			var place := Transform3D(Basis(U,wear.randf()*TAU),centre+Basis(U,a).x*r)
			place = place.rotated_local(R,wear.randf_range(-.4,.4)).scaled_local(Vector3(s,s*1.2,s))
			crowns[0][(i+j)%2].append(place)
			if (i+j)%2==0:crowns[1][(i+j)/2%2].append(place.scaled_local(Vector3(1.32,1.25,1.32)))
		y += .66
		i += 1
	# Far crown: four big sparse shoots. The simple body only casts shade.
	for k in 4:
		var s: float = wide*[.62,.7,.6,.42][k]
		var place := Transform3D(Basis(U,wear.randf()*TAU),p+lean+U*lerpf(low-.1,high-1.25,k/3.)+Basis(U,k*2.4).x*wide*.1)
		crowns[2][k%2].append(place.scaled_local(Vector3(s,s*.95,s)))
	crowns[3].append(Transform3D(Basis(U,wear.randf()*TAU).scaled(Vector3(wide*.42,(high-low)*.47,wide*.42)),p+lean+U*(high+low)*.5))


## Crowns in short cells of the street, since the engine measures the range
## from the middle of a batch. Full shoots up to NEAR, half of them up to FAR,
## four big ones beyond. Past NEAR only the simple body throws a shadow.
const CELL := 18.
const NEAR := 50.
const FAR := 120.

func _rows(crowns: Array) -> void:
	var tint := Color(.9,.98,.62)
	for k in 2:
		var full: ArrayMesh = t.hedge.sprays[k].duplicate()
		var paint: ShaderMaterial = full.surface_get_material(0).duplicate()
		paint.set_shader_parameter("tint",tint)
		full.surface_set_material(0,paint)
		var a := full.surface_get_arrays(0)
		var all: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var kept := PackedInt32Array()
		for i in range(0,all.size(),48):kept.append_array(all.slice(i,i+24))
		a[Mesh.ARRAY_INDEX] = kept
		var thin := ArrayMesh.new()
		thin.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		thin.surface_set_material(0,paint)
		_cells(full,crowns[0][k],0.,NEAR,GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
		_cells(full,crowns[1][k],NEAR,FAR,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_cells(thin,crowns[2][k],FAR,340.,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	var body := SphereMesh.new()
	body.radius = 1.
	body.height = 2.
	body.radial_segments = 7
	body.rings = 4
	_cells(body,crowns[3],NEAR,170.,GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)


func _cells(mesh: Mesh,places: Array,begin: float,end: float,shade: int) -> void:
	var tiles := {}
	for q: Transform3D in places:tiles.get_or_add(floori(q.origin.z/CELL),[]).append(q)
	for list: Array in tiles.values():
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.mesh = mesh
		m.instance_count = list.size()
		for i in list.size():m.set_instance_transform(i,list[i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = m
		node.visibility_range_begin = begin
		node.visibility_range_end = end
		node.cast_shadow = shade
		t.add_child(node)
