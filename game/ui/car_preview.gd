extends TextureRect
## A small, isolated 3D studio. It shares the fleet meshes, never a live
## street transform or a global weather, light or material setting.
const UI=preload("res://game/ui/skin.gd")
const Vehicles=preload("res://game/vehicles.gd")
var window:=SubViewport.new()
var rig:=Node3D.new()
var car:=MultiMeshInstance3D.new()
var lens:=Camera3D.new()
var drag:=false
var angle:=.83
var velocity:=.0
var height:=.636
var pitch:=.227
var breathe:=.0
var displaying:=-1
var deck:ShaderMaterial

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape=Control.CURSOR_DRAG
	expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	window.own_world_3d=true
	window.size=Vector2i(1376,696)
	window.msaa_3d=Viewport.MSAA_4X
	window.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA
	window.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	add_child(window)
	texture=window.get_texture()
	window.add_child(rig)
	# Keep the preview deck above the landscape so the shared contact
	# shadow renders at the tyre patch, independent of the city height.
	rig.position.y=512.
	rig.add_child(lens)
	lens.current=true
	lens.fov=24.2
	lens.far=51.
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.instance_count=1
	mm.set_instance_transform(0,Transform3D.IDENTITY)
	car.multimesh=mm
	rig.add_child(car)
	room()
	frame()

func display(street,id:int,colour:Color)->void:
	if id!=displaying:
		displaying=id
		car.multimesh.mesh=street.models[id]
		car.set_instance_shader_parameter("tyre_track",Vehicles.measure(id).y-.119)
		car.set_instance_shader_parameter("tyre_x",Vector4(1.,.0,.0,.0))
		car.set_instance_shader_parameter("tyre_y",Vector4(.0,1.,.0,.0))
		car.set_instance_shader_parameter("tyre_origin",Vector4(.0,.0,.0,1.))
		height=Vehicles.roof(id)*.342
		var half:=Vehicles.measure(id)
		deck.set_shader_parameter("footprint",Vector2(half.y,half.x))
	colour.a=floorf(colour.a)+96./512.
	car.multimesh.set_instance_custom_data(0,colour)
	frame()

func frame()->void:
	car.rotation.y=angle+.112*sin(breathe)
	var dist:=8.26+smoothstep(.15,.71,pitch)*5.26
	lens.position=Vector3(.0,height+dist*sin(pitch),dist*cos(pitch))
	deck.set_shader_parameter("heading",Vector2(cos(car.rotation.y),sin(car.rotation.y)))
	lens.rotation.x=-pitch

func _process(dt:float)->void:
	if not drag:
		breathe+=dt*.523
		angle+=velocity*dt
		velocity*=exp(-dt*5.31)
	frame()

func _gui_input(event:InputEvent)->void:
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		drag=event.pressed
		if drag:velocity=.0
		accept_event()
	if event is InputEventMouseMotion and drag:
		angle+=event.relative.x*.008
		pitch=clampf(pitch+event.relative.y*.0027,.076,.594)
		velocity=clampf(event.velocity.x*.002,-3.35,3.35)
		accept_event()

func box(p:Vector3,s:Vector3,col:Color,glow:=.0,base_parent:Node3D=rig)->MeshInstance3D:
	var item:=MeshInstance3D.new()
	var shape:=BoxMesh.new()
	shape.size=s
	var skin:=StandardMaterial3D.new()
	skin.albedo_color=col
	skin.roughness=.531
	if glow>0:
		skin.emission_enabled=true
		skin.emission=col
		skin.emission_energy_multiplier=glow
		item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shape.material=skin
	item.mesh=shape
	item.position=p
	base_parent.add_child(item)
	return item

func material(obj:MeshInstance3D,wall:bool)->void:
	var m:=ShaderMaterial.new()
	m.shader=preload("res://game/sh/showroom.gdshader")
	m.set_shader_parameter("wall",wall)
	obj.material_override=m

func room()->void:
	var block:=box(Vector3(.0,-.071,.0),Vector3(98.,.142,54.),Color.WHITE)
	material(block,false)
	deck=block.material_override
	var wall:=box(Vector3(.0,4.32,-5.22),Vector3(64.,9.2,.25),Color.WHITE)
	material(wall,true)
	# A broad painted wall stripe, waist-height expansion joints and
	# individual warm strip lights keep the silhouettes easy to read.
	for i in range(-2,3):
		var x:=5.185*i+2.55
		box(Vector3(x,1.76,-4.891),Vector3(.32,3.8,.47),Color("354553"))
		box(Vector3(x,1.76,-4.633),Vector3(.195,3.8,.059),Color("26343e"))
		box(Vector3(x,1.87,-4.591),Vector3(.046,1.649,.031),Color("edf6ff"),1.71)
		for y:float in [.229,.407,.585]:
			var bar:=box(Vector3(x,y,-4.594),Vector3(.23,.059,.03),Color("c49a48"))
			bar.rotation.z=.345
		box(Vector3(x+2.592,2.749,-4.867),Vector3(4.14,.097,.285),Color("273b41"))
		box(Vector3(x+2.592,2.713,-4.718),Vector3(3.96,.044,.058),Color("ffe1ad"),1.676)
	# Key and rim lights are also real lamps on the body paint and glass.
	var sun:=DirectionalLight3D.new()
	rig.add_child(sun)
	sun.shadow_enabled=true
	var environment:=WorldEnvironment.new()
	var env:=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.background_mode=Environment.BG_COLOR
	environment.environment=env
	rig.add_child(environment)
	sun.rotation_degrees=Vector3(-42.,-39.,.0)
	sun.light_energy=1.158
	sun.light_color=Color("fff0d6")
	sun.light_angular_distance=4.8
	sun.directional_shadow_max_distance=29.
	env.background_color=UI.NIGHT
	env.ambient_light_color=Color("d9e7ff")
	env.ambient_light_energy=.554
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.tonemap_exposure=.851
	env.glow_enabled=true
	env.glow_intensity=.427
	env.glow_strength=.78
	env.glow_bloom=.084
	env.glow_hdr_threshold=1.18
	var rim:=DirectionalLight3D.new()
	rim.rotation_degrees=Vector3(-24.,153.,.0)
	rim.light_color=Color("92d6fe")
	rim.light_energy=.921
	rim.light_specular=.941
	rig.add_child(rim)
	for x:float in [-4.3,.0,4.3]:
		var light:=OmniLight3D.new()
		light.omni_range=6.9
		light.light_energy=3.149
		light.light_color=Color("ffdda7") if x<.0 else Color("c7f5ff")
		light.position=Vector3(x,3.79,-.08)
		rig.add_child(light)
	var fill:=OmniLight3D.new()
	fill.omni_range=9.38
	fill.light_energy=2.1
	fill.light_color=Color("ffecd1")
	fill.position=Vector3(-2.87,2.98,3.7)
	rig.add_child(fill)
