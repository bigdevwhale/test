extends Node3D
## Reuse the full-resolution road saloon and all of its weather materials.
## Body, driver and glass use the road models' +Z convention. The chassis
## and the detailed interior face -Z in the camera's coordinate system.
const Cabin = preload("res://game/leisure/car_interior.gd")
const TONE := Color("254966")
const PLATE := 12
var complete:ArrayMesh
var shell:ArrayMesh
var paint := TONE.srgb_to_linear()
var exterior := MultiMeshInstance3D.new()
var rear := MeshInstance3D.new()
var indicators := MeshInstance3D.new()
var tail := SpotLight3D.new()
var headlights:Array[SpotLight3D] = []
var cabin := Cabin.new()
var inside := false
var spray := MeshInstance3D.new()
var mist := ShaderMaterial.new()

func setup(w:Walker) -> void:
	name = "Автомобиль"
	exterior.name = "Кузов"
	add_child(exterior)
	exterior.rotation.y = PI
	build_lights()
	build_spray()
	var fleet = w.town.streets
	if fleet.models.has(0):
		complete = fleet.models[0]
		# The detailed cabin has its own trim and outward-facing glass.
		# Keep the bonnet, wipers, lamps and shadow in both views.
		shell = ArrayMesh.new()
		for i in complete.get_surface_count():
			if i in [1,2]:continue
			shell.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,complete.surface_get_arrays(i))
			shell.surface_set_material(shell.get_surface_count()-1,complete.surface_get_material(i))
		var group := MultiMesh.new()
		group.transform_format = MultiMesh.TRANSFORM_3D
		group.use_custom_data = true
		group.mesh = complete
		group.instance_count = 1
		group.set_instance_transform(0,Transform3D.IDENTITY)
		exterior.multimesh = group
	add_child(cabin)
	cabin.setup()
	if complete and cabin.share_driver(self):
		# One steering wheel follows both sets of hands. Leave the wheel
		# in place in the empty car when the driver goes for a walk.
		complete = without_wheel(complete)
		exterior.multimesh.mesh = complete
	var scene := w.get_parent()
	if scene and "mirrors" in scene:cabin.bind_mirrors(w.world,scene.mirrors)
	hide()

func without_wheel(source:ArrayMesh) -> ArrayMesh:
	var result:=ArrayMesh.new()
	for i in source.get_surface_count():
		var arrays:=source.surface_get_arrays(i)
		if i==1:
			var joints:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
			var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
			var write:=0
			for k in range(0,indices.size(),3):
				if joints[indices[k]].y>.25:continue
				indices[write]=indices[k]
				indices[write+1]=indices[k+1]
				indices[write+2]=indices[k+2]
				write+=3
			indices.resize(write)
			arrays[Mesh.ARRAY_INDEX]=indices
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		result.surface_set_material(i,source.surface_get_material(i))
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
	# Individual reverse lamp prisms follow the curve of the boot lid.
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	for side in [-1.,1.]:
		for i in 11:
			var start := vertices.size()
			for j in 2:
				var u := .527+.0214*(i+j*.836)
				var spot := Vector3(side*.797*u,.651,2.221-.207*pow(u,3.57))
				vertices.append(spot)
				vertices.append(spot+Vector3.UP*.021)
			for k in [0,1,2,1,3,2]:indices.append(start+k)
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_INDEX] = indices
	var lens := ArrayMesh.new()
	lens.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(2.84,2.76,2.493)
	lens.surface_set_material(0,m)
	rear.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rear.mesh = lens
	rear.hide()
	add_child(rear)
	# Four separate corners share an amber material. Parking uses the
	# unoccupied fleet shader state, so the regular blinkers are off.
	vertices.clear()
	indices.clear()
	for side in [-1.,1.]:
		for front in [true,false]:
			for i in 6:
				var start := vertices.size()
				for j in 2:
					var f := (i+j*.91)/6.
					var u := lerpf(.842,.917,f) if front else lerpf(.777,.933,f)
					var place := Vector3(side*(.786 if front else .793)*u,.637 if front else .648,.0)
					place.z = (2.219-.207*pow(u,3.57))*(-1. if front else 1.)
					vertices.append(place)
					vertices.append(place+Vector3.UP*.032)
				for k in [0,1,2,1,3,2]:indices.append(start+k)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_INDEX] = indices
	var strips := ArrayMesh.new()
	strips.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var amber := StandardMaterial3D.new()
	amber.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	amber.cull_mode = BaseMaterial3D.CULL_DISABLED
	amber.albedo_color = Color(1.51,.558,.045)
	strips.surface_set_material(0,amber)
	indicators.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	indicators.mesh = strips
	indicators.hide()
	add_child(indicators)

func park(at:Transform3D,spin:float,night:float) -> void:
	global_transform = at
	inside = false
	cabin.park_driver()
	spray.hide()
	rear.hide()
	for beam in headlights:beam.hide()
	if exterior.multimesh:
		exterior.multimesh.mesh = complete
		# A state below .12 switches off dashboard
		# lighting and wipers, while retaining plate and tyre rotation.
		paint.a = PLATE+(32.+spin*.998)/512.
		exterior.multimesh.set_instance_custom_data(0,paint)
	tail.spot_range = 3.28
	tail.spot_attenuation = 1.116
	tail.light_color = Color("ff9c25")
	hazards(true,night)
	show()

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
	cabin.update_cabin(inside,car.speed,car.wheel_angle/.558,car.rpm,light>.14,car.gear,car.travelled,car.road.vehicles,car.throttle,braking)
	if exterior.multimesh:
		var angle := clampi(roundi(-car.wheel_angle*63.),-31,31)
		var state := 2 if braking else 1
		paint.a = PLATE+(state*64+32+angle+car.spin*.998)/512.
		exterior.multimesh.set_instance_custom_data(0,paint)
	for beam in headlights:
		beam.visible = light>.016
		beam.light_energy = light*11.83
	var dust:float = (1.-car.wet)*(1.-car.snow_cover) if car.texture=="dirt" else .0
	spray.visible = not inside and (car.snow_cover>.047 or absf(car.speed)>2.17 and (car.wet>.184 or dust>.0))
	if spray.visible:
		mist.set_shader_parameter("motion",Vector4(car.ride_time,car.speed,car.yaw_rate,car.throttle))
		mist.set_shader_parameter("contact",Vector4(car.wet,car.snow_cover,dust,float(braking)))
	rear.visible = reverse
	tail.visible = reverse or braking or light>.06
	tail.spot_range = 8.76 if reverse else 3.114
	tail.spot_attenuation = .87 if reverse else 1.11
	tail.light_color = Color("fff8e6" if reverse else "ff2721")
	tail.light_energy = (4.637 if reverse else 1.73 if braking else .284)*(.32+.68*light)
