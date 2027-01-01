extends RefCounted
## Pigeons use one plumage material for every colour and distance level.
## A pose is expressed in metres above the tangent plane under the feet.
const FEATHERS = preload("res://game/sh/pigeon_feathers.gdshader")
const SHADOW = preload("res://game/sh/pigeon_shadow.gdshader")
const LIMIT := 24
const STRIDE := .143
const ROWS := 46
const CHEST := Vector3(.0,.111,-.011)
const NECK := Vector3(.0,.14,.038)
const HEAD := Vector3(.0,.199,.073)
const BILL := Vector3(.0,.1849,.1224)
const REACH := .139
const GROUND := .0008

class Pose:
	var xz := Vector2.ZERO
	var floor_y := .0
	var slope := Vector2.ZERO
	var yaw := .0
	var scale := 1.
	var colour := 0
	var shade := 1.
	var seed_angle := .0
	var stride := .0
	var walk := .0
	var blink := .0
	var turn := .0
	var tilt := .0
	var peck := .0
	var jaw := .0
	var alert := .0
	var crouch := .0
	var wing := .0
	var flap := .0
	var height := .0
	var glide := .0
	var bank := .0
	var lift := .0
	var fan := .0
	var tuck := .0
	var position := Vector3.ZERO
	var head := Vector3.ZERO
	var bill := Vector3.ZERO
	var tail_tip := Vector3.ZERO
	var feet := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
	var tips := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])

var root := Node3D.new()
var plumage := ShaderMaterial.new()
var batches:Array[MultiMesh] = []
var count := PackedInt32Array([0,0,0])
var shade:MultiMesh
var total := 0
var shadows := 0
var poses := PackedVector4Array()

func setup(parent:Node3D) -> void:
	root.name="Голуби"
	parent.add_child(root)
	var file:=FileAccess.open("res://data/pigeon.bin",FileAccess.READ)
	assert(file and file.get_buffer(4).get_string_from_ascii()=="PIG1","Run tools/pigeon_mesh.py")
	plumage.shader=FEATHERS
	poses.resize(ROWS*LIMIT)
	var format:=(Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) \
		| (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) \
		| (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT)
	for lod in 3:
		var n:=file.get_32()
		var size:=file.get_32()
		assert(n>0 and size%3==0)
		var streams:=[]
		streams.resize(Mesh.ARRAY_MAX)
		streams[Mesh.ARRAY_VERTEX]=file.get_buffer(n*12).to_vector3_array()
		streams[Mesh.ARRAY_NORMAL]=file.get_buffer(n*12).to_vector3_array()
		streams[Mesh.ARRAY_TEX_UV]=file.get_buffer(n*8).to_vector2_array()
		streams[Mesh.ARRAY_CUSTOM0]=file.get_buffer(n*4)
		streams[Mesh.ARRAY_CUSTOM1]=file.get_buffer(n*12).to_float32_array()
		streams[Mesh.ARRAY_CUSTOM2]=file.get_buffer(n*4)
		streams[Mesh.ARRAY_INDEX]=file.get_buffer(size*4).to_int32_array()
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,streams,[],{},format)
		mesh.custom_aabb=AABB(Vector3(-.406,-.259,-.303),Vector3(.812,.853,.677))
		mesh.surface_set_material(0,plumage)
		batches.append(batch(mesh,false))
	assert(file.get_position()==file.get_length())
	var floor_mesh:=PlaneMesh.new()
	floor_mesh.size=Vector2(.213,.372)
	var ink:=ShaderMaterial.new()
	ink.shader=SHADOW
	floor_mesh.material=ink
	shade=batch(floor_mesh,true)

func batch(mesh:Mesh,ground:bool) -> MultiMesh:
	var data:=MultiMesh.new()
	data.transform_format=MultiMesh.TRANSFORM_3D
	data.use_custom_data=true
	data.mesh=mesh
	data.instance_count=LIMIT
	data.visible_instance_count=0
	var node:=MultiMeshInstance3D.new()
	node.multimesh=data
	if ground:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)
	return data

func begin() -> void:
	count.fill(0)
	total=0
	shadows=0

func finish() -> void:
	for i in 3:batches[i].visible_instance_count=count[i]
	shade.visible_instance_count=shadows
	if total>0:plumage.set_shader_parameter("poses",poses)
	root.visible=total>0

func bind(ix:int,frame:Transform3D) -> void:
	var j:=total*ROWS+1+ix*3
	var t:=frame.basis
	poses[j]=Vector4(t.x.x,t.y.x,t.z.x,frame.origin.x)
	poses[j+1]=Vector4(t.x.y,t.y.y,t.z.y,frame.origin.y)
	poses[j+2]=Vector4(t.x.z,t.y.z,t.z.z,frame.origin.z)

static func at(rotation:Basis,pivot:Vector3,target:Vector3) -> Transform3D:
	return Transform3D(rotation,target-rotation*pivot)

static func hinge(axis:Vector3,angle:float,pivot:Vector3) -> Transform3D:
	return at(Basis(axis,angle),pivot,pivot)

static func link(a:Vector3,b:Vector3,p:Vector3,q:Vector3) -> Transform3D:
	# Keep both ends of a moving link attached. A rigid rotation alone
	# pinches the throat on the recovery step and leaves a gap at the hock.
	var axis:=a.direction_to(b)
	var delta:=clampf(p.distance_to(q)/a.distance_to(b),.66,1.31)-1.
	var stretch:=Basis(Vector3.RIGHT+axis*(axis.x*delta),Vector3.UP+axis*(axis.y*delta),Vector3.BACK+axis*(axis.z*delta))
	return at(Basis(Quaternion(axis,p.direction_to(q)))*stretch,a,p)

func leg(a:Pose,torso:Transform3D,world:Transform3D,side:int) -> void:
	var sign_:=float(side*2-1)
	var hip:=Vector3(.016*sign_,.083,.003)
	var hock:=Vector3(.019*sign_,.043,-.021)
	var ankle:=Vector3(.02*sign_,.006,.003)
	# Support travels exactly one planted step in the opposite direction
	# to the root. Rock the toe just as the rear foot leaves the surface.
	var cycle:=fposmod(a.stride+.5*side,1.)
	var swing:=clampf((cycle-.584)/.416,.0,1.)
	var toe:=smoothstep(.0,.38,swing)*(1.-smoothstep(.38,1.,swing))
	var target:=ankle
	target.z+=a.walk*STRIDE*(.292-cycle+smoothstep(.0,1.,swing))
	target.y+=a.walk*.019*sin(swing*PI)
	target.x+=sign_*.0038*a.walk*sin(swing*PI)
	var feet_out:=Vector3(.024*sign_,.011,.033)
	target=target.lerp(feet_out,a.wing*(1.-a.tuck)*smoothstep(.0,.079,a.height))
	target=target.lerp(Vector3(.021*sign_,.066,-.078),a.tuck)
	var from:=torso*hip
	var p:=from.direction_to(target)
	var d:=clampf(from.distance_to(target),.011,.091)
	var u:=(.04675*.04675-.04414*.04414+d*d)/(.002+2.*d)
	var outward:=Vector3(sign_*.116,p.z,-p.y)
	if outward.z>.0:outward=-outward
	var knee:=from+p*u+outward.normalized()*sqrt(maxf(.0,.04675*.04675-u*u))
	var index:=5+3*side
	bind(index,link(hip,hock,from,knee))
	bind(index+1,link(hock,ankle,knee,target))
	var foot:=Basis(Vector3.UP,sign_*.173)*Basis(Vector3.RIGHT,toe*.514*a.walk+a.tuck*2.35)
	bind(index+2,at(foot,ankle,target))
	a.feet[side]=world*(target-Vector3.UP*.006)

func flight(a:Pose,torso:Transform3D,world:Transform3D,side:int) -> void:
	var sign_:=float(side*2-1)
	var shoulder:=Vector3(.032*sign_,.142,.028)
	var wrist:=Vector3(.144*sign_,.146,.035)
	var stroke:=a.flap+sign_*.118*a.bank
	var beat:=sin(stroke)
	var lift:=smoothstep(.017,.254,a.height)
	var spread:=a.wing
	# The hand trails the elbow on the upstroke. Fold it slightly on the
	# recovery stroke and pitch the leading edge down on the power stroke.
	var angle:=maxf(-.087-lift*.889,.181+beat*1.061)
	angle=lerpf(angle,.093,a.glide)*spread
	var flex:=spread*lift*(1.-a.glide)*(.574*(sin(stroke-.715)-beat)-.473*maxf(.0,cos(stroke)))
	var turn:=.24*spread*cos(stroke)*(1.-a.glide)
	var sweep:=.316*spread*maxf(.0,cos(stroke))*(1.-a.glide)
	var rotation:=Basis(Vector3.BACK,sign_*angle)*Basis(Vector3.RIGHT,turn)
	var arm:=torso*at(rotation,shoulder,shoulder)
	var hand:=arm*at(Basis(Vector3.BACK,sign_*flex)*Basis(Vector3.UP,sign_*sweep),wrist,wrist)
	bind(11+2*side,arm)
	bind(12+2*side,hand)
	a.tips[side]=world*(hand*Vector3(sign_*.312,.126,.043))

static func ground_frame(a:Pose,tilt:float) -> Basis:
	var up:=Vector3(-a.slope.x*tilt,1.,-a.slope.y*tilt).normalized()
	var along:=Vector3(sin(a.yaw),.0,cos(a.yaw))
	var across:=up.cross(along).normalized()
	return Basis(across,up,across.cross(up))

func draw(a:Pose,d2:float,t:float,winter:float,forced_lod:=-1) -> void:
	if total>=LIMIT:return
	var lod:=forced_lod if forced_lod>=0 else (0 if d2<29. else 1 if d2<187. else 2)
	var src:=Vector3(a.xz.x,a.floor_y+GROUND,a.xz.y)
	var floor_basis:=ground_frame(a,1.)
	var air:=smoothstep(.0,.18,a.height)
	var root_basis:=ground_frame(a,1.-air)*Basis(Vector3.BACK,a.bank)
	var world:=Transform3D(root_basis.scaled(Vector3.ONE*a.scale),src+Vector3.UP*a.height)
	var phase:=a.stride*TAU
	var sway:=sin(phase)*a.walk
	var dip:=a.peck
	var breath:=sin(5.41*t+a.seed_angle)
	var shift:=Vector3(-.005*sway,.0012*breath+.0036*cos(phase*2.)*a.walk,.0)
	shift.y-=.023*dip+.021*a.crouch
	shift.z+=.014*dip
	var angle:=.578*dip+.25*air-.064*a.alert+.017*breath+a.lift
	var torso:=at(Basis(Vector3.RIGHT,angle)*Basis(Vector3.BACK,sway*.058),CHEST,CHEST+shift)
	bind(0,torso)
	a.position=world*(CHEST+shift)
	var yaw:=a.turn*(1.-dip)
	var nod:=a.walk*sin(phase*2.)*(1.-dip)
	var rotation:=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,lerpf(a.tilt+.059*nod,1.104,dip))
	var target:=HEAD+Vector3(.018*sin(yaw),.011*a.alert+.0017*breath+.003*nod,-.009*a.alert)
	# The eyes pause while the body walks under them, then thrust forward.
	var step:=fposmod(2.*a.stride,1.)
	target.z+=a.walk*.049*(.423-step+smoothstep(.652,1.,step))
	target=target.lerp(Vector3(.0,.153,.132),air)
	target=target.lerp(Vector3(.0,.0015,REACH)-rotation*(BILL-HEAD),dip)
	var skull:=at(rotation,HEAD,target)
	var throat:=link(NECK,HEAD,torso*NECK,target)
	bind(1,throat)
	bind(2,skull)
	bind(3,skull*hinge(Vector3.RIGHT,.106*a.jaw,Vector3(0,.187,.095)))
	a.head=world*target
	a.bill=world*(skull*BILL)
	var tail:=torso*hinge(Vector3.RIGHT,-.31*dip-.135*a.fan*air+.027*breath+.013*nod,Vector3(0,.089,-.077))
	bind(4,tail)
	a.tail_tip=world*(tail*Vector3(.0,.053,-.202))
	for side in 2:
		leg(a,torso,world,side)
		flight(a,torso,world,side)
	poses[total*ROWS]=Vector4(a.wing,a.blink,a.fan,winter*(1.-air))
	var data:=batches[lod]
	data.set_instance_transform(count[lod],world)
	data.set_instance_custom_data(count[lod],Color(total,a.colour,a.seed_angle,a.shade))
	count[lod]+=1
	total+=1
	if d2<441. and a.height<1.53:
		var size:=(1.+a.height*.61)*a.scale
		var point:=src+Vector3.UP*.002-floor_basis.z*.017
		var left:=(a.feet[0]-point).dot(floor_basis.z)/size
		var right:=(a.feet[1]-point).dot(floor_basis.z)/size
		var swing:=(a.feet[1]-a.feet[0]).dot(floor_basis.y)/size
		shade.set_instance_transform(shadows,Transform3D(floor_basis.scaled(Vector3.ONE*size),point))
		shade.set_instance_custom_data(shadows,Color(a.height,left,right,swing))
		shadows+=1

