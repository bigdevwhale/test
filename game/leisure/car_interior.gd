extends Node3D
## First-person interior of the road saloon. All distances in local metres.
## tools/car_interior.py writes the meshes and the physical pivots together.
const MeshReader=preload("res://game/moving_mesh.gd")
const Hands=preload("res://game/leisure/car_hands.gd")
const CABIN=preload("res://game/sh/car_interior.gdshader")
const GLASS=preload("res://game/sh/car_interior_glass.gdshader")
const MIRROR=preload("res://game/sh/car_interior_mirror.gdshader")
const FULL_LOCK:=Hands.LOCK
const TRAFFIC_LIMIT:=3
# Half width, roof height and half length in the same order as Vehicles.
const BODIES:=[Vector3(.887,1.464,2.168),Vector3(.884,1.536,2.177),
	Vector3(1.25,3.067,5.943),Vector3(.907,1.633,2.156),Vector3(.874,1.458,2.046)]
var material:=ShaderMaterial.new()
var mirrors:=ShaderMaterial.new()
var glass:=ShaderMaterial.new()
var seat:=Vector3(-.378,1.231,-.023)
var wheel:MeshInstance3D
var driver:Hands
var tach:MeshInstance3D
var speed:MeshInstance3D
var tilt:=Basis.IDENTITY
var panel:=Basis.IDENTITY
var sweep:=2.30
var trip:=.0
var registry
var terrain:World
var loaded:=false
var shared:=false
var frames:=PackedVector4Array()
var sizes:=PackedVector4Array()
var finishes:=PackedVector4Array()
var grades:=PackedVector4Array()
var following:=0

func eye() -> Vector3:
	return seat

static func point(f:FileAccess) -> Vector3:
	return Vector3(f.get_float(),f.get_float(),f.get_float())

func add_part(part:MeshInstance3D,model:ArrayMesh,caption:String) -> void:
	part.name=caption
	part.mesh=model
	# The body already casts the sun shadow. A second dashboard shadow
	# would flicker across the millimetre-high printed scale markings.
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)

static func read_map(f:FileAccess,format:Image.Format,bytes_per_pixel:int) -> ImageTexture:
	var width:=f.get_32()
	var height:=f.get_32()
	var packed:=f.get_buffer(f.get_32())
	var image:=packed.decompress(width*height*bytes_per_pixel,FileAccess.COMPRESSION_DEFLATE)
	return ImageTexture.create_from_image(Image.create_from_data(width,height,false,format,image))

func setup() -> void:
	if loaded:return
	name="Салон"
	var f:=FileAccess.open("res://data/car_interior.bin",FileAccess.READ)
	if not f or f.get_buffer(4).get_string_from_ascii()!="CAB2":
		push_error("Run python tools/car_interior.py")
		return
	# A missing cabin falls back to the full exterior saloon. Allocate
	# children only after validating the asset, including in the editor.
	wheel=MeshInstance3D.new()
	driver=Hands.new()
	tach=MeshInstance3D.new()
	speed=MeshInstance3D.new()
	seat=point(f)
	var column:=point(f)
	var centre:=point(f)
	tilt=Basis(Vector3.RIGHT,f.get_float())
	panel=Basis(Vector3.RIGHT,f.get_float())
	var offset:=f.get_float()
	sweep=f.get_float()
	material.shader=CABIN
	mirrors.shader=MIRROR
	glass.shader=GLASS
	add_part(MeshInstance3D.new(),MeshReader.read(f,material),"Отделка")
	add_part(wheel,MeshReader.read(f,material),"Руль")
	wheel.position=column
	var hand:=MeshReader.read(f,material)
	add_part(tach,hand,"Тахометр")
	add_part(speed,hand,"Спидометр")
	tach.position=centre+panel*Vector3(-offset,.0,.029)
	speed.position=centre+panel*Vector3(offset,.0,.029)
	add_part(MeshInstance3D.new(),MeshReader.read(f,mirrors),"Зеркала")
	add_part(MeshInstance3D.new(),MeshReader.read(f,glass),"Стёкла")
	mirrors.set_shader_parameter("road_grid",read_map(f,Image.FORMAT_RG8,2))
	mirrors.set_shader_parameter("road_parts",read_map(f,Image.FORMAT_RGBAH,8))
	assert(f.get_position()==f.get_length())
	for i in TRAFFIC_LIMIT:
		frames.append(Vector4.ZERO)
		sizes.append(Vector4.ZERO)
		finishes.append(Vector4.ZERO)
		grades.append(Vector4.ZERO)
	add_child(driver)
	driver.setup(column,tilt,seat)
	loaded=true
	update_cabin(true,.0,.0,900.,false)
	hide()

# Keep the driver's hands, the exact rim section and its physical column
# together in both views. The outdoor model provides its own seated body.
func share_driver(with_body:Node3D) -> bool:
	if not loaded or not driver or not driver.loaded or not with_body:return false
	if shared:return driver.get_parent()==with_body and wheel.get_parent()==with_body
	driver.reparent(with_body,false)
	wheel.reparent(with_body,false)
	shared=true
	park_driver()
	return true

func park_driver() -> void:
	hide()
	if not loaded:return
	wheel.basis=tilt
	material.set_shader_parameter("engine",Vector4(.0,.0,.0,.0))
	if shared:driver.hide()

func bind_mirrors(world,reflections) -> void:
	if not loaded or registry==reflections:return
	release_mirrors()
	registry=reflections
	terrain=world
	world.feed(mirrors)
	registry.surfaces.append(mirrors)
	# The city's block table only refreshes after a few metres of travel.
	# Force one refresh if the player entered a parked vehicle.
	registry.last=Vector2(INF,INF)

func release_mirrors() -> void:
	if registry:
		registry.surfaces.erase(mirrors)
		registry=null
		terrain=null

func _exit_tree() -> void:
	release_mirrors()

func traffic(vehicles:Array) -> void:
	# The contact solver already filters the fleet to vehicles within 40 m.
	# Send the three nearest behind us, including cars just passing a mirror.
	var count:=0
	if registry and registry.limit>0 and not vehicles.is_empty():
		var p:=Vector2(global_position.x,global_position.z)
		var rear:=Vector2(global_basis.z.x,global_basis.z.z).normalized()
		var nearest:=[]
		var scores:=PackedFloat32Array()
		for other in vehicles:
			var delta:Vector2=other.position-p
			var along:=delta.dot(rear)
			var width:=absf(delta.cross(rear))
			if along<.72-other.half or width>along*.92+other.half+1.84:continue
			var score:=delta.length_squared()+width*width*.66
			var slot:=scores.bsearch(score)
			if slot>=TRAFFIC_LIMIT:continue
			nearest.insert(slot,other)
			scores.insert(slot,score)
			if nearest.size()>TRAFFIC_LIMIT:
				nearest.pop_back()
				scores.resize(TRAFFIC_LIMIT)
		count=nearest.size()
		for i in count:
			var car=nearest[i]
			var q:Vector2=car.position
			var d:Vector2=car.ahead
			var body:Vector3=BODIES[car.group]
			var paint:Color=car.finish
			var head:=q+d*1.34
			var tail:=q-d*1.34
			var a:=terrain.ground(head.x,head.y)
			var b:=terrain.ground(tail.x,tail.y)
			var state:=floori(fposmod(paint.a,1.)*8.)
			var brake:=state==2 or state>=5
			# Match the slope and camber of Streets.aligned() at both axles.
			var lateral:=Vector2(d.y,-d.x)*.806
			var right:=q+lateral
			var left:=q-lateral
			var cant:=(terrain.ground(right.x,right.y)-terrain.ground(left.x,left.y))/1.612
			frames[i]=Vector4(q.x,q.y,d.angle(),cant)
			sizes[i]=Vector4(body.x,body.y,body.z,(a+b)*.5)
			finishes[i]=Vector4(paint.r,paint.g,paint.b,float(car.group))
			grades[i]=Vector4((a-b)/2.68,float(brake),car.steer,fmod(floorf(paint.a),64.))
	if count!=following:
		following=count
		mirrors.set_shader_parameter("vehicle_count",count)
	if count>0:
		mirrors.set_shader_parameter("vehicle_frames",frames)
		mirrors.set_shader_parameter("vehicle_sizes",sizes)
		mirrors.set_shader_parameter("vehicle_colours",finishes)
		mirrors.set_shader_parameter("vehicle_states",grades)

func update_cabin(enabled:bool,speed_mps:float,steering:float,rpm:float,lights:bool,gear:=0,distance_m:=-1.,vehicles:Array=[],throttle:=.0,braking:=false) -> void:
	if not loaded:return
	var entering:=not driver.visible if shared else enabled and not visible
	visible=enabled
	trip=fposmod(distance_m*.001,1000.) if distance_m>=.0 else fposmod(trip+absf(speed_mps)*get_process_delta_time()*.001,1000.)
	if not enabled and not shared:return
	if shared:
		driver.show()
		driver.lap.visible=enabled
	var kmh:=absf(speed_mps)*3.6
	var turn:=clampf(steering,-1.,1.)
	wheel.basis=tilt*Basis(Vector3.BACK,-turn*FULL_LOCK)
	var dt:=.0 if entering else get_process_delta_time()
	driver.turn(turn*FULL_LOCK,dt)
	var scene:=get_tree().current_scene if is_inside_tree() else null
	if scene and "sky" in scene:driver.timepiece(scene.sky.hour)
	if enabled:driver.support(throttle,braking,dt)
	material.set_shader_parameter("engine",Vector4(kmh,rpm,turn,1. if lights else .0))
	if not enabled:return
	traffic(vehicles)
	speed.basis=panel*Basis(Vector3.BACK,sweep*(1.-2.*clampf(kmh/180.,0.,1.)))
	tach.basis=panel*Basis(Vector3.BACK,sweep*(1.-2.*clampf(rpm/7000.,0.,1.)))
	material.set_shader_parameter("gear",gear)
	material.set_shader_parameter("trip",trip)



