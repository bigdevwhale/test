extends RefCounted
## Flocks share one closed path. Keep a fixed arc distance between birds so
## a duckling can follow the same turn as its mother without cutting a corner.
const Reader=preload("res://game/moving_mesh.gd")
const TRACES:=24
const LIMIT:=41
class Track:
	var path:=Curve2D.new()
	var length:=.0
	var level:=.0
	var order:=[]
	var speed:=.0
	var offset:=.0
	var water:=0
	var center:=Vector2.ZERO
	var radius:=.0
	func point(s:float)->Vector2:
		return path.sample_baked(fposmod(s,length))
	func heading(s:float)->Vector2:
		return point(s-.258).direction_to(point(s+.258))
	func motion(t:float)->float:
		return offset+speed*t+sin(t*.337+offset)*speed*.956+sin(t*.135+offset)*speed*2.087
var routes:Array[Track]=[]
var sets:Array[MultiMesh]=[]
var counts:=PackedInt32Array()
var water:ShaderMaterial
var marks:=PackedVector4Array()
var clock:=.0
var eye:=Vector2(296.2,303.)
var shown:=0
var last:=0

func build(owner:Node,world:World)->void:
	var f:=FileAccess.open("res://data/waterbirds.bin",FileAccess.READ)
	var signature:=f.get_buffer(4).get_string_from_ascii() if f else ""
	assert(signature=="POND","Run tools/waterbirds.py")
	water=world.water_material
	marks.resize(TRACES)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://game/sh/plumage.gdshader")
	for i in 8:
		var mesh:=Reader.read(f,mat)
		mesh.custom_aabb=AABB(Vector3(-.413,-.175,-.79),Vector3(.826,1.04,1.58))
		var m:=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.use_custom_data=true
		m.mesh=mesh
		m.instance_count=LIMIT
		m.visible_instance_count=0
		sets.append(m)
		var node:=MultiMeshInstance3D.new()
		node.multimesh=m
		owner.add_child(node)
	assert(f.get_position()==f.get_length())
	counts.resize(sets.size())
	var data:Array=JSON.parse_string(FileAccess.get_file_as_string("res://data/birdpaths.json"))
	for row in data:
		var a:=Track.new()
		a.path.bake_interval=.38
		var bounds:=Rect2(Vector2(row.xy[0][0],row.xy[0][1]),Vector2.ZERO)
		for p in row.xy:
			var u:=Vector2(p[0],p[1])
			a.path.add_point(u)
			bounds=bounds.expand(u)
		a.center=bounds.get_center()
		a.radius=bounds.size.length()*.5
		a.water=int(row.id)
		a.length=a.path.get_baked_length()
		a.speed=row.v
		a.offset=row.s
		a.level=world.d.water[a.water].y
		var dist:=.0
		var seed_:=routes.size()*17.821
		for j in row.birds.length():
			var kind:="mfys".find(row.birds[j])
			seed_+=7.561
			var young:=kind==2
			var size:float=[1.046,.964,.384,1.06][kind]
			if j:
				if young:
					dist+=.594+.068*cos(seed_)
				else:
					var gap:float=a.length/row.birds.length()
					dist+=maxf(.94,minf(gap*.983,lerpf(gap*.614,gap*.981,.48+.47*sin(seed_))))
			a.order.append([kind,seed_,dist,size+.033*sin(seed_)])
		routes.append(a)
	update(.0)

var frozen:=.0
var autumn:=.0

func update(dt:float)->void:
	clock+=minf(.147,dt)
	var used:=0
	shown=0
	counts.fill(0)
	for a in routes:
		if eye.distance_to(a.center)>a.radius+180.:continue
		if frozen>.151 and (a.water!=3 or a.center.x>815.):continue
		var s:=a.motion(clock)
		for row in a.order:
			var id:int=row[0]
			if id==2 and (autumn>.69 or frozen>.026):continue
			var seed_:float=row[1]
			var sz:float=row[3]
			var at:float=s-row[2]
			var p:=a.point(at)
			var dist:=p.distance_squared_to(eye)
			if dist>(300.*300. if id==3 else 139.*139.):continue
			var d:=a.heading(at)
			var bob:=clock*2.136+seed_
			var lateral:=.0 if id==3 else .129*sin(seed_*.739+.319*clock)
			p-=d.orthogonal()*lateral
			var loc:=Vector3(p.x,a.level+.0056*sz*sin(bob),p.y)
			var yaw:=atan2(d.x,d.y)+.062*sin(bob*.591)
			var rot:=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,.025*sin(bob+.713))*Basis(Vector3.BACK,.028*sin(bob*.74))
			var batch:=2*id+int(dist>(54.*54. if id==3 else 26.*26.))
			var m:=sets[batch]
			var index:=counts[batch]
			if index>=LIMIT:continue
			m.set_instance_transform(index,Transform3D(rot.scaled_local(Vector3.ONE*sz),loc))
			var pace:=sin(clock*.843+seed_)+sin(clock*.548+seed_*3.)*.55
			m.set_instance_custom_data(index,Color(1. if id==3 else .0,seed_,pace,.92+.076*cos(seed_)))
			counts[batch]+=1
			shown+=1
			if used<TRACES and dist<44.*44.:
				var mag:=sz*(1.93 if id==3 else 1.)
				marks[used]=Vector4(p.x,p.y,d.x*mag,d.y*mag)
				used+=1
	for i in sets.size():
		if sets[i].visible_instance_count!=counts[i]:sets[i].visible_instance_count=counts[i]
	if used:water.set_shader_parameter("wakes",marks)
	if used!=last:
		water.set_shader_parameter("wake_count",used)
		last=used
