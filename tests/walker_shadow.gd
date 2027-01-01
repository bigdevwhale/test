extends SceneTree
## --headless --script res://tests/walker_shadow.gd
## Only the player's rows. No city, skin textures or pedestrian population.
const Caster=preload("res://game/residents/walker_shadow.gd")
const Motion=preload("res://game/residents/motion.gd")
const DT:=1./60.
class Cast:
	var motion:=Motion.new()
	var sets:Array[MultiMesh]=[]
	var seasons:=3
	var variants:=1
	var cool:=.0
	var winter:=.0
	var length:=.0
	func stride(_kind:int,run:float)->float:
		return lerpf(length,motion.stride[0],run)

class WalkerStub extends Node3D:
	var seat:={}
	var blend:=.0
	var pitch:=.0
	var yaw:=.0
	var on_tower:=false
	var suspended:=false
	var cam:=Camera3D.new()
	var town:={"wheel":{"embarked":-1}}

class Bridge:
	func ground(_x:float,_z:float)->float:return .0
	func lift(_x:float,_z:float,y:float)->float:return 4.65 if y>4.17 else .0

class Ledge:
	var world:=Bridge.new()
	var town:=world
	var raised:=false
	var cover:=.0
	var split:=INF
	var refresh:=0
	func begin(_eye:Vector3,snow:float)->void:
		refresh+=1
		cover=snow
	func height(point:Vector2,base:=INF)->float:
		if raised:return base if is_finite(base) else .0
		return cover+(.12 if point.x>=split else .0)

class Stage extends Node3D:
	var walker:=WalkerStub.new()
	var staging:=false
	var ready_:=true
	var tour:=PackedStringArray()
	var people:={"level":2,"snow_contact":Ledge.new()}
	var outing:={"mode":""}
	var hud:={"kind":""}
	var sky:={"climate":{"ground":Vector3.ZERO}}

var checks:=0
var failures:=0
var town:=Stage.new()
var w:=town.walker
var cast:=Cast.new()
var body:=Caster.new()

func check(ok:bool,label:String)->void:
	checks+=1
	if ok:return
	if failures<8:push_error(label)
	failures+=1

static func model_rows(f:FileAccess,count:int,size:int)->PackedByteArray:
	var base:=f.get_position()
	var values:=PackedByteArray()
	for season in 3:
		f.seek(base+season*count*size)
		values.append_array(f.get_buffer(size))
	f.seek(base+3*count*size)
	return values

func load_pose()->void:
	var p:=FileAccess.open("res://data/pedestrians.bin",FileAccess.READ)
	var m:=cast.motion
	check(p.get_buffer(4).get_string_from_ascii()=="PED4","PED4")
	var width:=3*p.get_32()
	m.walk_samples=p.get_32()
	m.stand_samples=p.get_32()
	m.sit_samples=p.get_32()
	var n:=p.get_32()
	check(p.get_32()==3,"seasons")
	cast.length=p.get_float()
	p.seek(p.get_position()+4*(n-1))
	m.heights=p.get_buffer(4*n).to_float32_array()
	var rows:=m.walk_samples+m.stand_samples+m.sit_samples+4
	var src:=model_rows(p,n,width*rows*16)
	m.source=Image.create_from_data(width,3*rows,false,Image.FORMAT_RGBAF,src)
	var f:=FileAccess.open(Motion.PATH,FileAccess.READ)
	check(f.get_buffer(4).get_string_from_ascii()=="MOT3" and f.get_32()==n,"MOT3")
	f.seek(16)
	m.run_samples=f.get_32()
	m.lower_samples=f.get_32()
	m.span=m.run_samples+m.lower_samples+f.get_32()+4
	var kick:=f.get_32()
	if kick:m.span+=kick+1
	f.seek(64)
	m.stride=f.get_buffer(n*4).to_float32_array()
	m.joints=model_rows(f,n,96).to_vector3_array()
	f.seek(f.get_position()+12*n)
	var dance:=model_rows(f,n,m.span*63*16)
	m.atlas=Image.create_from_data(63,m.span*3,false,Image.FORMAT_RGBAF,dance)
	check(f.get_buffer(4).get_string_from_ascii()=="STP1","ankles")
	m.ankles=model_rows(f,n,108).to_vector3_array()
	m.soles=model_rows(f,n,100).to_float32_array()
	check(f.get_buffer(4).get_string_from_ascii()=="WLK2","gait")
	var g:=model_rows(f,n,63*(m.walk_samples+1)*16)
	var gait:=Image.create_from_data(63,(m.walk_samples+1)*3,false,Image.FORMAT_RGBAF,g)
	for layer in 3:
		m.source.blit_rect(gait,Rect2i(0,layer*(m.walk_samples+1),63,m.walk_samples+1),Vector2i(0,layer*rows))
	m.feet.table=model_rows(f,n,Motion.Feet.LEVELS*Motion.Feet.CURLS*4).to_float32_array()
	m.enabled=true
	m.has_walk=true
	m.variants=1
	m.props={"book":15,"leaf":16}
	# A deliberately shared material catches accidental crowd-wide changes.
	var material:=ShaderMaterial.new()
	material.shader=Shader.new()
	material.shader.code="shader_type spatial; uniform sampler2D resident_state;"
	var model:=ArrayMesh.new()
	model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,BoxMesh.new().surface_get_arrays(0))
	model.surface_set_material(0,material)
	var mm:=MultiMesh.new()
	mm.mesh=model
	for i in 17:cast.sets.append(mm)

func frame(step:=Vector3.ZERO)->void:
	w.position+=step
	body._process(DT)
	check(body.transform.is_finite(),"pose")
	check(body.cast_shadow==Caster.ONLY and body._book.cast_shadow==Caster.ONLY,"no visible geometry")
	check(cast.motion.active==0 and cast.motion.feet.current.is_empty(),"no state in the crowd")
	check(body._motion.active==1 and body._motion.row<=2,"private rows")
	check(body._phase>=.0 and body._phase<1.,"phase")

func _initialize()->void:
	call_deferred("run")

func run()->void:
	root.add_child(town)
	town.add_child(w)
	w.set_process(true)
	w.add_child(w.cam)
	w.cam.make_current()
	load_pose()
	body.build(town,cast)
	frame()
	check(body.visible and body._pace==.0,"rest")
	check(body.process_priority>w.process_priority,"camera updated before shadow")
	check(body.multimesh.mesh.surface_get_material(0)!=cast.sets[3].mesh.surface_get_material(0),"private material")
	check(body._motion.source==cast.motion.source and body._motion.atlas==cast.motion.atlas,"no copies")
	check(body._motion.states.get_height()==3,"small state")
	for layer in 3:
		cast.cool=1. if layer else .0
		cast.winter=1. if layer==2 else .0
		frame()
		check(body._layer==layer and body.multimesh.mesh==body._wardrobe[layer],"outfit")
		var planted:=Vector3.INF
		for i in 72:
			frame(Vector3.FORWARD*(2.5*DT))
			# The flat-foot portion of each half step must remain in the
			# same world position while the camera advances over it.
			if i>25 and body._phase>.11 and body._phase<.33:
				var ankle:=body._motion.ankles[layer*9+2]
				var now:=body.transform*body._motion.carried(11,ankle)
				if planted.is_finite():check(planted.distance_to(now)<.004,"flat sole drift")
				planted=now
			else:planted=Vector3.INF
		var phase:=body._phase
		frame(Vector3.FORWARD*(2.5*DT))
		check(absf(fposmod(body._phase-phase,1.)*cast.length*Caster.SCALE-2.5*DT)<.00001,"stride")
		for i in 90:frame(Vector3.BACK*(2.5*DT))
		phase=body._phase
		frame(Vector3.BACK*(2.5*DT))
		check(body._reverse and fposmod(phase-body._phase,1.)<.08 and body.basis.z.z<-.95,"reverse walk")
		for i in 32:frame()
		check(body._pace==.0 and not body._reverse,"wall")
		for i in 60:
			var before:=body._heading
			frame(Vector3.RIGHT*(5.4*DT))
			check(absf(angle_difference(before,body._heading))<=DT*Caster.TURN_RATE+.00001,"turn")
		check(body.basis.z.x>.95 and body._run>.999 and body._motion.extra>.999,"run")
		for i in 32:frame()
		w.yaw+=PI
		for i in 40:
			var prior:=body._heading
			frame()
			check(absf(angle_difference(prior,body._heading))<=DT*Caster.TURN_RATE+.00001,"spin")
		check(cos(body._heading-w.yaw)<-.997,"view")
		w.yaw=.0
		w.position=Vector3.ZERO
		frame()
		check(body._pace==.0 and body.basis.z.z<-.95,"teleport")
	var field:Ledge=town.people.snow_contact
	field.cover=.084
	field.split=.01
	for i in 54:frame()
	var contacts=body._motion.feet.active
	check(not contacts.using_clip,"step IK")
	check(absf(contacts.left.sample_level-contacts.right.sample_level)>.10,"separate treads")
	check(absf(body.position.y-.09)<.00001,"snow")
	field.raised=true
	# Acceleration bends the knees even on level ground. Replay the same
	# stride on both floors and compare local pose and actual foot samples.
	var deck_motion:=PackedFloat32Array()
	for floor_y in [4.65,.0]:
		w.position=Vector3(.0,floor_y,.0)
		for i in 12:
			frame(Vector3.FORWARD*(2.5*DT))
			check(absf(body.height(Vector2.ZERO)-floor_y)<.00001,"bridge deck" if floor_y else "underpass")
			if floor_y:deck_motion.append(body._motion.lift_y)
			else:check(absf(body._motion.lift_y-deck_motion[i])<.00001,"bridge stride")
			if i==0:continue
			var track=body._motion.feet.active
			check(not track.using_clip,"bridge foot contacts")
			for foot in [track.left,track.right]:
				check(absf(foot.sample_level-floor_y)<.00001,"foot on correct floor")
	field.raised=false
	w.on_tower=true
	w.position.y=14.
	frame()
	check(absf(body.position.y-14.006)<.00001,"elevated floor")
	w.on_tower=false
	w.position=Vector3.ZERO
	town.people.level=0
	frame()
	check(body.visible and field.refresh==1,"population disabled")
	w.seat={"x":.2,"y":.13,"z":.71,"dx":1.,"dz":.0}
	for i in 90:
		w.blend=(i+1.)/90.
		frame()
	check(body.position.distance_to(Vector3(.2,.13,.71))<.0001 and body.basis.z.x>.97 and body._motion.seat==1.,"bench")
	town.hud.kind="reader"
	w.suspended=true
	for i in 30:frame()
	check(body._book.visible and body._motion.arm_mask==3 and body._book.transform.is_finite(),"book")
	w.suspended=false
	town.hud.kind=""
	w.seat.clear()
	for i in 30:frame()
	check(not body._book.visible and body._seat<.0,"stand")
	for mode in ["bike","car","rest","fish"]:
		town.outing.mode=mode
		body._process(DT)
		check(not body.visible,mode)
	town.outing.mode=""
	w.town.wheel.embarked=0
	body._process(DT)
	check(not body.visible,"wheel")
	w.town.wheel.embarked=-1
	town.tour.append("shots")
	body._process(DT)
	check(not body.visible,"cinema")
	body.preview=true
	frame()
	check(body.visible,"preview")
	town.staging=true
	body._process(DT)
	check(not body.visible,"staged")
	town.staging=false
	var camera:=Camera3D.new()
	town.add_child(camera)
	camera.make_current()
	body._process(DT)
	check(not body.visible,"external camera")
	town.free()
	print("Walker shadow ",checks-failures,"/",checks,", static peak ",OS.get_static_memory_peak_usage()/1048576.," MiB")
	quit(1 if failures else 0)
