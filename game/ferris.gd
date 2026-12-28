extends "res://game/detail.gd"
## Observation wheel in Gorky Park. Both rim trusses are rigid. Each car hangs
## from its own pivot, maintaining an upright cabin as the rim rotates.
const CENTER := Vector2(-.71,-211.64)
const RADIUS := 11.35
const HEIGHT := RADIUS + 2.85
const COUNT := 16
const STEP := TAU / COUNT
const REVOLUTION := 94.0
const UP := Vector3.UP
const W := Color("e1e1da")
const WHITE := Color("e9ebe3")
const BLUE := Color("345579")
const DARK := Color("424e57")
const CHROME := Color("a1adb1")
const Signs = preload("res://game/streets.gd")
var base := Transform3D.IDENTITY
var rotor := MeshInstance3D.new()
var cabins: Array[MeshInstance3D] = []
var angle := 0.0
var embarked := -1
var return_pose := Transform3D.IDENTITY
var queue := Vector2.ZERO

func build() -> void:
	base = Transform3D(Basis(UP,.595), t.gy(CENTER.x, CENTER.y))
	queue = Town.v2(base * Vector3(0,0,6.6))
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.albedo_color = Color(.39,.61,.72,.26)
	glass.metallic = .0
	glass.roughness = .24
	t.mats.windshield = glass
	t.mats.led = ShaderMaterial.new()
	t.mats.led.shader = Shader.new()
	t.mats.led.shader.code = "shader_type spatial; global uniform float night; void fragment(){ ALBEDO=pow(clamp(COLOR.rgb,vec3(.0),vec3(1.)),vec3(2.2)); ROUGHNESS=.52; EMISSION=ALBEDO * night * 3.2; }"
	structure()
	rotor.mesh = t.shape(rim)
	rotor.visibility_range_end = 2100
	t.add_child(rotor)
	var mesh := t.shape(car)
	for i in COUNT:
		var pod := MeshInstance3D.new()
		pod.mesh = mesh
		pod.visibility_range_end = 2100
		t.add_child(pod)
		cabins.append(pod)
	platform()
	update(0.0)

static func point(a: float, z: float, r := RADIUS) -> Vector3:
	return Vector3(sin(a)*r,-cos(a)*r,z)

func structure() -> void:
	for s in [-1,1]:
		var apex := base*Vector3(0,HEIGHT,s*1.98)
		rod(apex,apex+base.basis.z*.427*s,.52,W,"enamel",24)
		for j in [-1,1]:
			var foot := base*Vector3(j*6.05,0,s*4.97)
			t.box("stone",Transform3D(base.basis,foot-UP*.46),Vector3(1.69,.99,1.316),Color("928d83"))
			rod(foot,apex,.205,W,"enamel",12,.162)
			rod(foot,foot.lerp(apex,.053),.286,DARK,"steel")
			rod(foot.lerp(apex,.08),foot.lerp(apex,.166),.211,WHITE,"led")
			rod(base*Vector3(0,6.174,s*3.69),foot+UP*.356,.058,W)
			rod(foot.lerp(apex,.685),base*Vector3(-j*1.721,10.15,s*2.83),.09,W)
			rod(foot.lerp(apex,.916),base*Vector3(-j*.594,12.77,s*2.27),.108,W)
		rod(base*Vector3(-6.05,.271,s*4.97),base*Vector3(6.05,.271,s*4.97),.099,CHROME,"steel")
		var pivot := base * Vector3(.055,HEIGHT,s*1.986)
		rod(pivot,pivot+base.basis.z*s*.53,.312,CHROME,"steel",24)
	rod(base*Vector3(0,HEIGHT,-2.116),base*Vector3(0,HEIGHT,2.116),.364,DARK,"steel",24)
	# Maintenance ladder down the outer rear leg.
	for j in [-1,1]:
		rod(base*Vector3(.289*j,0,-5.08),base*Vector3(.289*j,HEIGHT,-2.47),.036,W)
	for i in 45:
		var mid := Vector3(0,i*.311,-5.08+i*.057)
		rod(base*(mid-Vector3.RIGHT*.3),base*(mid+Vector3.RIGHT*.3),.019,CHROME)
	for x in [-6,6]:
		rod(base*Vector3(x,.26,-4.9),base*Vector3(x,.26,4.9),.103,CHROME,"steel")

func rim() -> void:
	for s in [-1,1]:
		var hub := Vector3(0,0,s*1.305)
		rod(hub-Vector3.BACK*.252,hub+Vector3.BACK*.252,.743,W,"enamel",36)
		ring(hub+Vector3.BACK*s*.261,Vector3.BACK,.526,.062,WHITE,"led",32)
		for i in COUNT:
			var a := i*STEP
			var x := point(a,s*1.311)
			var m := point(a+STEP*.5,s*1.311,RADIUS-1.304)
			var y := point(a+STEP,s*1.311)
			rod(x,y,.067,W)
			rod(x,m,.046,W)
			rod(m,y,.046,W)
			rod(m,point(a+STEP*1.5,s*1.311,RADIUS-1.304),.061,W)
			rod(hub,x,.062,W)
			rod(point(a-STEP,s*1.311,2.438),m,.034,W)
			rod(point(a+2*STEP,s*1.311,2.438),m,.034,W)
			rod(x-Vector3.BACK*.146,x+Vector3.BACK*.146,.159,W)
			var edge := Vector3(0,0,.052*s)
			rod(x+edge,y+edge,.024,Color("d4eef5"),"led",6)
			if i%2==0:
				rod(hub+edge,x+edge,.019,Color("ffe8b1"),"led",6)
			if s==1:
				rod(point(a,-1.47),point(a,1.47),.083,CHROME,"steel")
				rod(point(a,-1.31,2.437),point(a,1.31,2.437),.064,W)
				rod(point(a,-1.31,2.437),point(a+STEP,1.31,2.437),.038,W)

func car() -> void:
	# Two upholstered benches, overhead gearbox, aluminium skins, curved glazing.
	var f := Transform3D.IDENTITY
	t.box("enamel", t.at_(0,-2.434,0), Vector3(1.884,.147,1.793),WHITE,true)
	t.box("paint", t.at_(0,-2.287,0),Vector3(1.779,.023,1.696),DARK)
	t.box("enamel", t.at_(0,-.453,0),Vector3(1.843,.132,1.85),W,true)
	rod(Vector3(0,0,-.84),Vector3(0,0,.84),.149,WHITE)
	for j in [-1,1]:
		rod(Vector3(0,0,j*.677),Vector3(0,-.406,j*.677),.122,W)
		var seat := Transform3D(Basis(UP,j*PI*.5), Vector3(.745*j,-1.89,0))
		t.box("paint",seat,Vector3(1.632,.134,.369),BLUE,true)
		t.box("paint",seat.translated_local(Vector3(0,.122,.138)),Vector3(1.632,.367,.085),BLUE,true)
		for k in [-1,1]:
			rod(Vector3(.747*j,-2.32,k*.675),Vector3(.75*j,-1.855,k*.675),.039,CHROME)
		for side in [0,1]:
			f = Transform3D(Basis(UP, j*PI*.5 + side*PI*.5), Vector3.ZERO)
			var path := [Vector2(-2.418,.905), Vector2(-2.271,.977), Vector2(-1.809,1.033), Vector2(-1.213,1.045), Vector2(-.69,.996), Vector2(-.398,.883)]
			for i in path.size()-1:
				var p: Vector2 = path[i]
				var q: Vector2 = path[i+1]
				var tr := f.translated_local(Vector3(0,(p.x+q.x)/2,(p.y+q.y)/2)).rotated_local(Vector3.RIGHT,atan2(q.y-p.y,q.x-p.x))
				if i<=1:
					t.box("enamel",tr.translated_local(UP*(-.5*p.distance_to(q))),Vector3(1.899,p.distance_to(q)+.002,.068),W,true)
				else:
					t.quad("windshield",f*Vector3(-.94,p.x,p.y),f*Vector3(.94,p.x,p.y),f*Vector3(.94,q.x,q.y),f*Vector3(-.94,q.x,q.y),W,Rect2(0,0,1,1))
				for s in [-1,1]:
					rod(f*Vector3(s*.938,p.x,p.y),f*Vector3(s*.938,q.x,q.y),.047,DARK)
			for k in [2,5]:
				var p: Vector2 = path[k]
				rod(f*Vector3(-.951,p.x,p.y),f*Vector3(.951,p.x,p.y),.047,DARK)
			if side==0:
				rod(f*Vector3(-.953,-1.169,1.039),f*Vector3(.953,-1.169,1.039),.021,DARK)
			else:
				for x in [-.96,.96]:
					rod(f*Vector3(x,-1.799,1.00),f*Vector3(x,-.455,.89),.061,WHITE)
	t.box("led",t.at_(0,-.474,0), Vector3(.509,.041,.092),WHITE,true)

func platform() -> void:
	rect(base, 19.2, 11.84)
	t.box("stone",base.translated_local(Vector3(0,-.52,0)),Vector3(19.2,.644,11.774),Color("8e8d85"))
	for i in 3:
		t.box("enamel",base.translated_local(Vector3(0,.109+.097*i,2.38-i*.27)),Vector3(4.4,.109,5.75-i*.54),CHROME,true)
	for j in [-1,1]:
		for z in [-5.9,5.9]:
			var x0 := 1.75 if z>0 else 0.0
			fence(Vector3(x0*j,.1,z),Vector3(j*9.59,.1,z))
		fence(Vector3(9.59*j,.1,-5.9),Vector3(9.59*j,.1,5.9))
		var tr := base.translated_local(Vector3(j*1.65,0,4))
		rod(tr.origin,tr.origin+UP*1.201,.055,DARK)
		rod(tr.origin+UP*1.2,tr*Vector3(0,1.20,-2.5),.041,W)
		t.d.lamps.append([tr.origin.x, tr.origin.z,0,false])
	var booth := base.translated_local(Vector3(-3.674,0,6.615))
	rect(booth,2.415,1.854)
	t.box("planks",booth.translated_local(Vector3(0,-.228,0)),Vector3(2.396,2.873,1.831),Color("d4d7cc"))
	for i in 4:
		var s := booth.rotated_local(UP,i*PI*.5)
		var d := .924 if i%2==0 else 1.211
		var w := 2.15 if i%2==0 else 1.58
		t.box("enamel",s.translated_local(Vector3(0,.984,d)),Vector3(w,1.259,.041),BLUE)
		for j in [-1,0,1]:
			t.box("paint",s.translated_local(Vector3(.329*w*j,1.049,d+.039)),Vector3(w*.322,1.13,.052),Color("344a53"))
		t.box("paint",s.translated_local(Vector3(0,.955,d+.108)),Vector3(w+.079,.07,.29),WHITE,true)
	t.box("enamel",booth.translated_local(UP*2.568), Vector3(2.78,.208,2.184),BLUE,true)
	Signs.plate(t,booth.translated_local(Vector3(0,2.452,1.135)),"КАССА",1.389,.432)
	t.lamp_pos.append(booth*Vector3(0,2.33,1.259))

func fence(a: Vector3,b: Vector3) -> void:
	var start := base*a
	var end := base*b
	var n := ceili(start.distance_to(end)/1.983)
	for i in n*10+1:
		var p := start.lerp(end,float(i)/(n*10))
		rod(p,p+UP*1.79, .024 if i%10==0 else .008, W, "enamel",6)
	for i in 9:
		var p := UP*(i*.214+.059)
		rod(start+p,end+p,.018 if i==8 or i==0 else .006,W,"enamel",6)

func update(dt: float) -> void:
	angle = fposmod(angle + TAU * dt/REVOLUTION,TAU)
	var center := base.translated_local(UP*HEIGHT)
	rotor.transform = center.rotated_local(Vector3.BACK,angle)
	for i in COUNT:
		var a := angle + i*STEP
		cabins[i].transform = center.translated_local(point(a,0)).rotated_local(Vector3.BACK, .003*sin(a*8.0+i))

func toggle(walker: Walker) -> void:
	if embarked >= 0:
		leave(walker)
		return
	return_pose = Transform3D(Basis.from_euler(Vector3(walker.pitch,walker.yaw,0)),walker.position)
	embarked = posmod(-roundi(angle/STEP), COUNT)
	walker.yaw = base.basis.get_euler().y + PI
	walker.pitch = -.182
	walker.vel = Vector2.ZERO
	view(walker)

func view(walker: Walker) -> void:
	var eye := cabins[embarked].transform * Vector3(-.395,-.85,.156)
	walker.cam.global_transform = Transform3D(Basis.from_euler(Vector3(walker.pitch,walker.yaw,0)),eye)

func leave(walker: Walker) -> void:
	embarked = -1
	var dir := return_pose.basis.get_euler()
	walker.put(return_pose.origin.x,return_pose.origin.z,dir.y,dir.x)
