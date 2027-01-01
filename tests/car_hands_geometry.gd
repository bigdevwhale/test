extends "res://tests/car_hands_studio.gd"
## Off-screen views of running hands at rest, in turns and in different seasons.
## --script res://tests/car_hands_geometry.gd -- label [all]
## --headless --script res://tests/car_hands_geometry.gd to inspect the mesh only.
func inspect_grip() -> void:
	var mesh:Mesh=hands.arms[0].model.mesh
	var arrays:=mesh.surface_get_arrays(0)
	var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var tags:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
	var nearest:=INF
	var nails:=PackedInt32Array([0,0,0,0,0])
	for i in points.size():
		var point:=points[i]
		if tags[i].x==.0:
			nearest=minf(nearest,Vector2(point.x,point.z).length())
		elif tags[i].x==1.:
			var digit:=4 if tags[i].y<.0 else clampi(roundi((.030-point.y)/.020),0,3)
			nails[digit]+=1
	verify(nearest>.018 and nearest<.021,"Resting palm does not fit the rim")
	for digit in 5:verify(nails[digit]>0,"Missing nail on digit %d"%digit)
	print("Grip surface ",points.size()," vertices, nail plates ",nails)

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	studio()
	reset()
	enter()
	drive.cycle_camera(w)
	var cabin=drive.body.cabin
	hands=cabin.driver
	inspect_grip()
	if DisplayServer.get_name()=="headless" or args.is_empty():
		print("Mesh only, ",checks," checks, ",failures," failures. No frames requested.")
		stage.free()
		quit(1 if failures>0 else 0)
		return
	if not args[0].is_valid_filename():
		push_error("Expected a label")
		stage.free()
		quit(1)
		return
	prefix="res://build/transport/hands_geo/"
	DirAccess.make_dir_recursive_absolute(prefix)
	prefix+=args[0]
	drive.gear=3
	drive.speed=17.
	drive.rpm=3750.
	drive.travelled=16432.
	base=w.cam.global_transform
	var column:Vector3=cabin.wheel.position
	var ahead:=base
	var right:=column+Vector3(.175,.021,.0)
	var left:=column+Vector3(-.175,.021,.0)
	hands.timepiece(14.55)
	RenderingServer.global_shader_parameter_set("season_mix",Vector4(.0,1.,.0,.0))
	await expose("road",.0)
	await expose("wheel",.0,61.,column)
	await expose("right",.0,24.,right)
	await expose("watch",.0,24.,left+Vector3(-.022,-.011,.020))
	await expose("turn",1.01,62.,column)
	await expose("sleeve",-1.02,77.,column+Vector3(.0,-.153,.103))
	base.origin=drive.body.to_global(column+Vector3(.368,.17,.183))
	await expose("side",.0,48.,right)
	base.origin=drive.body.to_global(column+Vector3(.071,.092,-.198))
	await expose("back",.0,47.,right)
	base=ahead
	RenderingServer.global_shader_parameter_set("season_mix",Vector4(.0,.0,1.,.0))
	await expose("autumn",.0,61.,column)
	RenderingServer.global_shader_parameter_set("season_mix",Vector4(.0,.0,.0,1.))
	await expose("winter",.0,61.,column)
	await expose("glove",.0,24.,right)
	RenderingServer.global_shader_parameter_set("season_mix",Vector4(.0,1.,.0,.0))
	if args.size()>1 and args[1]=="all":
		var low:=.0
		var angle:=.0
		for k in 241:
			var target:=Hands.LOCK*(k-120.)/120.
			var lower:=Hands.stroke(1.,Hands.travel(target)).x
			if lower>low:
				angle=target
				low=lower
		await expose("low",angle,22.,column+Vector3(.158,-.073,.011))
		for idx:int in Vehicles.BODY:
			drive.dimensions(idx)
			drive.body.select_model(idx,Color(.11,.2,.3,12.))
			base.origin=drive.body.to_global(drive.body.eye())
			var pivot:Vector3=cabin.wheel.position
			await expose("group"+str(idx),.0,62.,pivot)
			await expose("turn"+str(idx),-.85,62.,pivot)
		drive.dimensions(0)
		drive.body.select_model(0,Color(.11,.2,.3,12.))
		base=ahead
	env.background_color=Color("252932")
	env.ambient_light_energy=.079
	sun.light_energy=.051
	RenderingServer.global_shader_parameter_set("night",1.)
	await expose("night",.0,60.,cabin.wheel.position)
	print("Hand geometry ",number," shots, ",failures," failures")
	stage.free()
	quit(1 if failures>0 else 0)
