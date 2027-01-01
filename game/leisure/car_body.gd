extends Node3D
## The player claims the same full-resolution body, colour and number shown on the street.
## Body, driver and glass use the road models' +Z convention. The chassis
## and the detailed interior face -Z in the camera's coordinate system.
const Vehicles = preload("res://game/vehicles.gd")
const Damage = preload("res://game/leisure/vehicle_damage.gd")
const Cabin = preload("res://game/leisure/car_interior.gd")
const Door = preload("res://game/leisure/car_door.gd")
const TONE := Color("254966")
const PLATE := 12
var damage:Dictionary = {}
var group := -1
var plate := PLATE
var door_amount := .0
var panel := Door.new()
var hinge:Vector3:
	get:return panel.hinge
var rail:Vector3:
	get:return panel.transform*panel.rail
var door_angle:float:
	get:return panel.angle
var size := Vehicles.measure(0)
var complete:ArrayMesh
var shell:ArrayMesh
var paint := TONE.srgb_to_linear()
var exterior := MultiMeshInstance3D.new()
var tyres := preload("res://game/leisure/car_tyres.gd").new()
var walker:Walker
var rear := MeshInstance3D.new()
var indicators := MeshInstance3D.new()
var tail := SpotLight3D.new()
var headlights:Array[SpotLight3D] = []
var cabin := Cabin.new()
var inside := false
var spray := MeshInstance3D.new()
var mist := ShaderMaterial.new()

func setup(w:Walker) -> void:
	walker = w
	name = "Автомобиль"
	exterior.name = "Кузов"
	add_child(exterior)
	exterior.rotation.y = PI
	build_lights()
	build_spray()
	add_child(cabin)
	add_child(panel)
	cabin.setup()
	cabin.share_driver(self)
	select_model(0,Color(TONE.srgb_to_linear(),float(PLATE)))
	var scene := w.get_parent()
	if scene and "people" in scene and scene.people and "snow_contact" in scene.people and "level" in scene.people:
		tyres.crowd = scene.people
	if scene and "mirrors" in scene:cabin.bind_mirrors(w.world,scene.mirrors)
	hide()

func set_damage(state:Dictionary) -> void:
	damage = state
	cabin.fractures(state.get("glass",Vector4.ZERO),state.get("focus",Vector4.ZERO))

func finish_data() -> Color:
	return Damage.draw(paint,damage,true)

func select_model(index:int,finish:Color) -> void:
	if index not in Vehicles.BODY:return
	set_damage({})
	door_amount = .0
	panel.swing(.0)
	paint=finish
	plate = posmod(floori(finish.a),64)
	paint.a = plate+.0625
	cabin.configure(index,plate)
	size = Vehicles.measure(index)
	tyres.configure(size)
	if group!=index or not complete:
		group = index
		mist.set_shader_parameter("frame",Vector4(tyres.track,size.z,size.x,.218+Vehicles.seat_lift(group)*.58))
		var fleet = walker.town.streets
		if not fleet.models.has(index):return
		if cabin.shared:panel.select(index,fleet.models[index],cabin)
		fit_lamps()
		complete = driving_mesh(fleet.models[index]) if cabin.shared else fleet.models[index]
		if not cabin.shared:shell=complete
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_custom_data = true
		batch.mesh = shell if inside else complete
		batch.instance_count = 1
		batch.set_instance_transform(0,Transform3D.IDENTITY)
		exterior.multimesh = batch
	if exterior.multimesh:exterior.multimesh.set_instance_custom_data(0,paint)
	panel.display(inside,paint)

func door_handle() -> Vector3:
	if panel.ready_to_open:return panel.transform*panel.handle
	return Vector3(-size.y-.02,.76+Vehicles.seat_lift(group),.135)

func door(amount:float,progress:=1.) -> void:
	door_amount=clampf(amount,.0,1.)
	panel.swing(door_amount)
	if cabin.driver:
		cabin.driver.visible=progress>=.62
		if panel.ready_to_open and progress>=.62 and progress<1.:
			cabin.driver.pull(rail,panel.basis,progress)

func driving_mesh(source:ArrayMesh) -> ArrayMesh:
	var result:=ArrayMesh.new()
	shell=ArrayMesh.new()
	for i in source.get_surface_count():
		var arrays:=source.surface_get_arrays(i)
		panel.opening(arrays,i)
		var material:=source.surface_get_material(i)
		Door.layer(result,arrays,material)
		# The detailed cabin has its own trim and outward-facing glass.
		# Reuse the same CPU arrays for its bonnet, lamps and shadow,
		# avoiding a second GPU readback when changing cars.
		if i not in [1,2]:Door.layer(shell,arrays,material)
	return result

func build_spray() -> void:
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var ids := PackedVector2Array()
	var indices := PackedInt32Array()
	for i in 124:
		var start := vertices.size()
		var effect := .0 if i<16 else (1. if i<48 else 2.)*(1. if i%2 else -1.)
		for uv:Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
			var q := uv*2.-Vector2.ONE
			vertices.append(Vector3(q.x,q.y,.0))
			uvs.append(uv)
			ids.append(Vector2(i+1,effect))
		for k in [0,1,2,2,3,0]:indices.append(start+k)
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_TEX_UV] = uvs
	data[Mesh.ARRAY_TEX_UV2] = ids
	data[Mesh.ARRAY_INDEX] = indices
	var field := ArrayMesh.new()
	field.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	field.custom_aabb = AABB(Vector3(-3.,-.36,-9.6),Vector3(6.,2.94,19.2))
	mist.shader = preload("res://game/sh/car_spray.gdshader")
	field.surface_set_material(0,mist)
	spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spray.mesh = field
	spray.hide()
	add_child(spray)

func build_lights() -> void:
	for i in 2:
		var side := 2.*i-1.
		var beam := SpotLight3D.new()
		preload("res://game/nature/local_shadows.gd").beam(beam)
		beam.position = Vector3(.515*side,.628,-2.253)
		beam.light_color = Color("fff3dc")
		beam.light_volumetric_fog_energy = .137
		beam.spot_range = 46.
		beam.spot_angle = 23.8
		beam.spot_attenuation = .511
		beam.spot_angle_attenuation = 1.69
		beam.basis = Basis.looking_at(Vector3(side*.062,-.117,-1.),Vector3.UP)
		beam.hide()
		add_child(beam)
		headlights.append(beam)
	tail.position = Vector3(.0,.673,2.257)
	tail.basis = Basis.looking_at(Vector3(.0,-.339,1.),Vector3.UP)
	tail.light_volumetric_fog_energy = .037
	tail.spot_angle = 57.
	tail.spot_angle_attenuation = .67
	tail.spot_attenuation = 1.11
	tail.hide()
	add_child(tail)
	for lens in [rear,indicators]:
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.albedo_color = Color(2.84,2.76,2.493) if lens==rear else Color(1.51,.558,.045)
		lens.material_override = material
		lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lens.rotation.y = PI
		lens.hide()
		add_child(lens)

func fit_lamps() -> void:
	var shape := group-30 if group>=35 else group
	var face_y:float = [.628,.668,.0,.73,.611,.641,.727,.580,.744,.712][shape]
	var rear_y:float = [.651,.691,.0,.753,.634,.68,.815,.743,.851,.860][shape]
	for i in 2:
		var ratio:float = [.581,.581,.0,.6,.581,.70,.69,.73,.705,.69][shape]
		headlights[i].position = Vector3(size.y*ratio*(2.*i-1.),face_y,-size.x-.085)
	tail.position = Vector3(.0,rear_y+.022,size.x+.089)
	rear.mesh = panel.reverse
	indicators.mesh = panel.blinkers

func park(at:Transform3D,spin:float,night:float) -> void:
	global_transform = at
	inside = false
	cabin.park_driver()
	spray.hide()
	rear.hide()
	for beam in headlights:beam.hide()
	if exterior.multimesh:
		exterior.multimesh.mesh = complete
		tyres.park(exterior,at)
		# A state below .12 switches off dashboard
		# lighting and wipers, while retaining plate and tyre rotation.
		paint.a = plate+(32.+spin*.998)/512.
		var colour := finish_data()
		exterior.multimesh.set_instance_custom_data(0,colour)
		panel.display(inside,colour)
	tail.spot_range = 3.28
	tail.spot_attenuation = 1.116
	tail.light_color = Color("ff9c25")
	hazards(true,night)
	show()

# The chassis is already parked during an exit. Keep the detailed
# interior until the camera crosses the sill without restarting the car.
func exit_view(enabled:bool) -> void:
	if inside==enabled:return
	inside=enabled
	if exterior.multimesh:exterior.multimesh.mesh=shell if inside else complete
	panel.display(inside,finish_data())
	if inside:cabin.update_cabin(true,.0,.0,.0,false)
	else:cabin.park_driver()

func hazards(on:bool,night:float) -> void:
	indicators.visible = on
	tail.visible = on and night>.08
	tail.light_energy = night*.726

func eye() -> Vector3:
	return cabin.eye()

func pose(at:Transform3D,car,view:bool,night:float) -> void:
	global_transform = at
	indicators.hide()
	var reverse:bool = car.gear<0
	var braking:bool = car.braking or car.blocked
	var light := smoothstep(.052,.411,night)
	if view!=inside:
		inside = view
		if exterior.multimesh:exterior.multimesh.mesh = shell if inside else complete
	cabin.update_cabin(inside,car.speed,car.wheel_angle/.558,car.rpm,light>.14,car.gear,car.travelled,car.road.vehicles,car.throttle,braking,car.road.reactions)
	if exterior.multimesh:
		if "hubs" in car.road and "rear_spin" in car:
			tyres.update(exterior,at,car,walker.position)
		var angle := clampi(roundi(-car.wheel_angle*63.),-31,31)
		var state := 2 if braking else 1
		paint.a = plate+(state*64+32+angle+car.spin*.998)/512.
		var colour := finish_data()
		exterior.multimesh.set_instance_custom_data(0,colour)
		panel.display(inside,colour)
	var lamps:Vector4 = damage.get("lamps",Vector4.ZERO)
	for i in headlights.size():
		var beam := headlights[i]
		beam.visible = light>.016
		beam.light_energy = light*11.83*(1.-.86*lamps[i])
	var dust:float = (1.-car.wet)*(1.-car.snow_cover) if car.texture=="dirt" else .0
	var scrub:float = car.skid if "skid" in car and car.texture in ["asphalt","stone"] else .0
	scrub *= 1.-smoothstep(.0,.32,car.wet+car.snow_cover*3.)
	spray.visible = not inside and (car.snow_cover>.047 or absf(car.speed)>2.17 and (car.wet>.184 or dust>.0 or scrub>.08))
	if spray.visible:
		mist.set_shader_parameter("motion",Vector4(car.ride_time,car.speed,car.yaw_rate,car.throttle))
		mist.set_shader_parameter("shear",Vector2(car.slip if "slip" in car else .0,scrub))
		mist.set_shader_parameter("contact",Vector4(car.wet,car.snow_cover,dust,float(braking)))
	rear.visible = reverse
	tail.visible = reverse or braking or light>.06
	tail.spot_range = 8.76 if reverse else 3.114
	tail.spot_attenuation = .87 if reverse else 1.11
	tail.light_color = Color("fff8e6" if reverse else "ff2721")
	tail.light_energy = (4.637 if reverse else 1.73 if braking else .284)*(.32+.68*light)*(1.-.43*(lamps.z+lamps.w))
