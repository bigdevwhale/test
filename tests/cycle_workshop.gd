extends SceneTree
## --headless --script res://tests/cycle_workshop.gd
## Optionally use the shared GPU wrapper with a label after -- for close-ups.
const Bike=preload("res://game/leisure/bicycle.gd")
const Controls=preload("res://game/leisure/cycle_controls.gd")
const Kit=preload("res://game/leisure/cycle_parts.gd")
const DIR:="res://build/novellas/cycle/"
const U:=Vector3.UP
const R:=Vector3.RIGHT
const B:=Vector3.BACK
var scene:=Node3D.new()
var bike:=Bike.new()
var rack:=Bike.new()
var camera:=Camera3D.new()
var checks:=0
var problems:=0
var label:=""

func _initialize()->void:run.call_deferred()

func verify(ok:bool,what:String)->void:
	checks+=1
	if ok:return
	if problems<8:push_error(what)
	problems+=1

func inspect(root_:Node,types:Dictionary)->int:
	var count:=0
	for child:Node in root_.get_children():
		count+=inspect(child,types)
		if child is MeshInstance3D:
			count+=1
			var mesh:Mesh=child.mesh
			verify(mesh.get_surface_count()==1,"one surface per assembly")
			var a:=mesh.surface_get_arrays(0)
			var points:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
			var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
			var tint:PackedColorArray=a[Mesh.ARRAY_COLOR]
			var good:=points.size()>0 and points.size()==normals.size()
			for i in points.size():
				good=good and points[i].is_finite() and normals[i].is_finite()
				types[roundi(tint[i].a*255.)]=true
			verify(good,"finite surface on "+child.name)
	return count

func controls()->void:
	var types:={}
	var riding:=inspect(bike,types)
	for mark in [Kit.LEVER,Kit.INDEX,Kit.THUMB,Kit.STRIKER,Kit.BELL,Kit.COMPASS,Kit.JACKET,Kit.SADDLE,Kit.ROTOR,Kit.SIDEWALL,Kit.CHAIN]:
		verify(mark in types,"missing part %s"%mark)
	types.clear()
	var rental:=inspect(rack,types)
	verify(Kit.COMPASS in types and Kit.PEDAL in types and Kit.PALM not in types,"rental is complete and unoccupied")
	verify(bike.front.mesh==bike.rear.mesh and rack.front.mesh==rack.rear.mesh,"shared wheel buffers")
	verify(rack.lamp==null and not rack.rider and bike.rider.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY,"rider and lamp")
	verify(riding<=15 and rental<=8 and bike.triangles<145000 and rack.triangles<100000,"draw budget")
	var before:=bike.triangles
	bike.build()
	verify(before==bike.triangles,"build once")
	print("Riding / rental ",riding," / ",rental," assemblies, ",bike.triangles," / ",rack.triangles," triangles")
	var flash:=.0
	var max_pedal:=.0
	var trigger:=.0
	var max_magnet:=.0
	bike.feedback(.0,.0,.0,.0)
	for j in 241:
		var t:=j/60.
		var turn:=.59*sin(t*4.29)
		var lean:=.29*sin(t*4.29-.39)
		var crank:=-TAU*t
		bike.rotation=Vector3(.0,1.93*t,lean)
		bike.pose(turn,-9.6*t,crank,j>138,-10.9*t)
		var brake:=.5-.5*cos(t*PI)
		if j==90:bike.strike()
		bike.feedback(1./60.,brake,.59,t*3.)
		var motion:Vector4=bike.k.mat.get_shader_parameter("controls")
		verify(is_equal_approx(motion.x,brake) and (motion.w>.5)==(j>138),"pressure and lighting")
		max_magnet=maxf(max_magnet,absf(motion.z))
		flash=maxf(flash,motion.y)
		trigger=maxf(trigger,absf(bike.striker))
		for i in 2:
			var side:=i*2.-1.
			var pedal:=bike.wheel_crank.transform*Vector3(.137*side,.17*side,.0)
			var platform:Vector3=bike.shoes[i].transform*Vector3(.0,-.068,-.032)
			max_pedal=maxf(max_pedal,pedal.distance_to(platform))
			verify(platform.y>.09,"pedal clearance")
			var knee:Vector3=bike.legs[i][0].transform*U
			verify(knee.distance_to(bike.legs[i][1].position)<.00001,"articulated knee")
	verify(trigger>.98 and flash>.98 and bike.striker==.0,"bell pull and release")
	verify(max_pedal<.00001,"platform locked to spindle")
	verify(max_magnet>.03 and max_magnet<.54,"bounded needle lag")
	for j in 60:bike.feedback(1./60.,.0,.0,.0)
	var final:Vector4=bike.k.mat.get_shader_parameter("controls")
	verify(absf(final.z)<.00001 and final.x==.0 and final.y==.0,"needle settles and brakes release")
	print("Pedal error ",max_pedal*1000.," mm, max needle lag ",rad_to_deg(max_magnet)," degrees")
	bike.rotation=Vector3.ZERO
	bike.pose(.0,.0,.0,false)
	bike.feedback(.0,.0,.0,.0)

func touch()->void:
	# The two fingers have a distal pad of 10.6 mm and the lever has a
	# 5.8 mm half thickness. The shader rotates their shared contact frame
	# around the lever bolt by the same angle on both sides.
	var gap:=.0
	for side:int in [-1,1]:
		var f:=Controls.hand_frame(side)
		for j in 2:
			var x:=(j-1.6)*.021
			var tip:=Vector3(x,-.016-j*.002,-.0815)
			var lever:=Vector3(x,-.016-j*.002,-.065-j*.001)
			for i in 31:
				var pivot:=Controls.PIVOT
				var m:=f*Transform3D(Basis(U,-.299*i/30.),pivot)
				var d:=(m*(lever-pivot)).distance_to(m*(tip-pivot))
				gap=maxf(gap,absf(d-.0164))
				verify(absf(d-.0164)<.0011,"finger on the lever")
	var thumb:=Controls.hand_frame(-1)*Vector3(-.067,.014,.039)
	verify(absf(thumb.distance_to(Controls.STRIKE)-.028)<.005,"thumb reaches the bell")
	print("Maximum pad clearance ",gap*1000.," mm")

func photograph(tag:String,eye:Vector3,subject:Vector3,lens:float)->void:
	camera.position=eye
	camera.look_at(subject)
	camera.fov=lens
	for i in 7:await process_frame
	await RenderingServer.frame_post_draw
	verify(root.get_texture().get_image().save_jpg(DIR+label+"_"+tag+".jpg",.985)==OK,"save "+tag)

func studio()->void:
	DirAccess.make_dir_recursive_absolute(DIR)
	camera.near=.023
	camera.make_current()
	root.msaa_3d=Viewport.MSAA_4X
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-41.,-49.,.0)
	sun.light_energy=2.29
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=7.
	sun.shadow_normal_bias=.337
	sun.shadow_bias=.015
	scene.add_child(sun)
	var env:=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	env.sky.sky_material=ProceduralSkyMaterial.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy=.911
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=.906
	env.ssao_enabled=true
	root.world_3d.environment=env
	var model:=MeshInstance3D.new()
	var base:=PlaneMesh.new()
	base.size=Vector2(45,45)
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("858b85")
	mat.roughness=.914
	base.material=mat
	model.mesh=base
	scene.add_child(model)
	bike.hide()
	await photograph("rack",Vector3(3.13,.91,-.14),U*.592,24.)
	await photograph("wheel",Vector3(-.756,.464,-1.34),Bike.HUB_F+U*.093,37.)
	await photograph("chain",Vector3(.984,.521,.429),Vector3(.0,.314,.363),31.)
	rack.hide()
	bike.show()
	var brake_eye:=Vector3(.38,1.097,-.801)
	var brake_point:=Vector3(.28,1.087,-.519)
	var bell_eye:=Vector3(-.162,1.339,-.267)
	var bell_point:=Vector3(-.242,1.109,-.443)
	await photograph("open",brake_eye,brake_point,24.)
	await photograph("rest",bell_eye,bell_point,23.)
	bike.strike()
	bike.feedback(.066,1.,.0,.0)
	await photograph("held",brake_eye,brake_point,24.)
	await photograph("chime",bell_eye,bell_point,23.)

func run()->void:
	root.add_child(scene)
	scene.add_child(camera)
	scene.add_child(bike)
	scene.add_child(rack)
	bike.build()
	rack.build(false)
	controls()
	touch()
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name()!="headless":
		label=args[0]
		await studio()
	print("Cycle workshop ",checks," checks, ",problems," failures")
	scene.free()
	quit(1 if problems else 0)
