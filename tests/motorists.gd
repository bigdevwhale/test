extends "res://tests/car_hands_studio.gd"
## Use the full game skeleton and the actual road meshes on a small road.
## --headless --script res://tests/motorists.gd
## GPU closeups: --script res://tests/motorists.gd -- series_name
const Cast=preload("res://game/citizens.gd")
const Drivers=preload("res://game/residents/motorists.gd")
const Streets=preload("res://game/streets.gd")
var cast:=Cast.new()
var riders:=Drivers.new()
var traffic_model:=MultiMeshInstance3D.new()
var car:=Streets.Driver.new()
var filming:=false
var placement:=Transform3D.IDENTITY

func weather(season:int)->void:
	var months:=[Vector4(.0,1.,.0,.0),Vector4(.0,.0,1.,.0),Vector4(.0,.0,.0,1.)]
	RenderingServer.global_shader_parameter_set("season_mix",months[season])
	cast.cool=1. if season else .0
	cast.winter=1. if season==2 else .0

func snap(label:String,from:Vector3,target:Vector3,fov:=33.)->void:
	if not filming:return
	w.cam.fov=fov
	w.cam.near=.023
	w.cam.global_position=placement*from
	w.cam.look_at(placement*target)
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	var file:=prefix+"_"+label+".jpg"
	verify(img.save_jpg(file,.986)==OK,"Save "+file)
	number+=1

func show_player(season:int,angle:float)->void:
	weather(season)
	drive.wheel_angle=angle
	drive.body.pose(drive.body.global_transform,drive,false,.0)
	drive.body.cabin.driver.timepiece(14.55)
	drive.body.cabin.driver.turn(angle/.558*Hands.LOCK,.0)
	placement=drive.body.global_transform*Transform3D(Basis(Vector3.UP,PI),Vector3.ZERO)
	traffic_model.hide()
	riders.begin(.016)
	riders.player(drive.body,angle,.0)
	riders.finish()
	verify(riders.count==1 and riders.actual[0]==0,"Driver number")
	verify(drive.body.cabin.shared and drive.body.cabin.driver.is_visible_in_tree(),"Shared hands")
	verify(riders.used.size()==1,"Single driver")
	var anchor:=placement*Vector3(.378,.0,.023)
	verify(riders.used[0].bounds.position.distance_to(anchor)<.001,"Seat anchor")
	if filming:verify(riders.used[0].mesh.get_instance_transform(0).origin.distance_to(anchor)<.001,"Driver render transform")

func show_road(group:int,id:int,turn:float,season:int)->void:
	weather(season)
	traffic_model.show()
	drive.body.hide()
	placement=Transform3D.IDENTITY
	var mm:=traffic_model.multimesh
	mm.mesh=town.streets.models[group]
	car.group=group
	car.v=5.81
	car.steer=turn
	car.index=id
	var paint:=Color("8f9691").srgb_to_linear()
	paint.a=6.+((192. if group==2 else 64.)+roundf(turn*63.)+32.)/512.
	mm.set_instance_custom_data(0,paint)
	riders.begin(.033)
	riders.vehicle(car,placement,0,Vector3(.5,1.58,2.),.033)
	riders.finish()
	verify(riders.count>=1 and riders.street_drivers==1,"Road driver")
	verify(riders.passenger[riders.actual[0]]==0,"Hands on the steering wheel")
	for i in range(1,riders.actual.size()):
		verify(riders.passenger[riders.actual[i]]==1,"Passenger pose in correct seat")
	verify(group!=2 or riders.bus_riders==Drivers.PASSENGERS.size(),"Bus passenger count")

func run()->void:
	var args:=OS.get_cmdline_user_args()
	filming=DisplayServer.get_name()!="headless" and args.size()>0 and args[0].is_valid_filename()
	if filming:
		prefix="res://build/drivers/"
		DirAccess.make_dir_recursive_absolute(prefix)
		prefix+=args[0]
	studio()
	reset()
	enter()
	var ref:Mesh=town.streets.models[0]
	verify(ref.surface_get_array_index_len(1)>drive.body.complete.surface_get_array_index_len(1),"Only one wheel")
	cast.build(stage)
	riders.build(stage,cast)
	verify(riders.palettes.size()==2 and riders.rows>3,"Pose buffer and straps")
	stage.add_child(traffic_model)
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=town.streets.models[0]
	mm.instance_count=1
	mm.set_instance_transform(0,Transform3D.IDENTITY)
	traffic_model.multimesh=mm
	for layer in [0,1,2]:
		show_player(layer,.0)
		await snap("front_%d"%layer,Vector3(.42,1.54,2.52),Vector3(.378,1.08,.015),17.)
		await snap("side_%d"%layer,Vector3(1.6,1.246,.21),Vector3(.378,1.097,.099))
		await snap("pupil_%d"%layer,Vector3(.463,1.23,.54),Vector3(.378,1.171,.015),48.)
		if layer==0:
			await snap("outside",Vector3(1.952,1.54,3.682),Vector3(.05,.87,.365),32.)
			await snap("shoulder",Vector3(-.337,1.286,.139),Vector3(.352,1.022,.119),54.)
			drive.body.exterior.hide()
			await snap("body",Vector3(1.51,1.17,1.92),Vector3(.378,.795,.142),41.)
			drive.body.exterior.show()
		show_player(layer,.446)
		await snap("curve_%d"%layer,Vector3(.773,1.27,1.827),Vector3(.378,1.143,.052),22.)
		drive.body.pose(drive.body.global_transform,drive,true,.0)
		riders.begin(.016)
		riders.player(drive.body,.0,.0)
		riders.finish()
		verify(riders.count==0 and riders.used.is_empty(),"No head through first-person camera")
		verify(drive.body.cabin.driver.is_visible_in_tree(),"Hands remain inside")
	drive.body.park(drive.body.global_transform,.0,.0)
	verify(not drive.body.cabin.driver.is_visible_in_tree(),"No arms after parking")
	await snap("empty",Vector3(1.617,1.345,.19),Vector3(.378,1.11,.106),39.)
	for series in [[0,5,.12,0],[1,1,-.28,1],[3,15,.43,0],[4,2,-.4,2],[2,9,-.31,0]]:
		show_road(series[0],series[1],series[2],series[3])
		var target:=Drivers.seat(placement,series[0]).origin
		await snap("car_%d"%series[0],target+Vector3(.183,1.531,2.51),target+Vector3(.0,1.073,.04),18.1)
		await snap("door_%d"%series[0],target+Vector3(1.53,1.24,.17),target+Vector3(.0,1.1,.105),32.)
		if series[0]==2:
			await snap("service",Vector3(2.14,1.617,7.53),Vector3(.5,1.81,5.25),37.)
			await snap("passengers",Vector3(3.72,2.02,1.26),Vector3(.95,1.932,1.21),42.)
			await snap("aisle",Vector3(.06,2.135,3.537),Vector3(.16,1.919,-1.82),64.)
		elif series[0]==0:
			await snap("both",Vector3(.046,1.53,2.48),Vector3(.0,1.072,.081),23.)
			traffic_model.hide()
			await snap("seat",Vector3(.4,1.54,1.37),Vector3(.383,.942,.122),38.)
			await snap("grip",Vector3(1.35,1.196,.58),Vector3(.39,.931,.23),39.)
	for k in 5:
		for season in 3:
			for id in 37:show_road(k,id,-.46+.92*id/36.,season)
	riders.begin(.016)
	for id in 30:
		car.index=id
		riders.vehicle(car,placement,2,Vector3(0.,2.,3.),.016)
	riders.finish()
	verify(riders.count>30,"Grouped occupants")
	riders.begin(.016)
	riders.finish()
	verify(riders.used.is_empty(),"Occupants leave with vehicles")
	print("Cabin ",number," shots ",checks," checks ",failures," failures")
	stage.free()
	quit(1 if failures>0 else 0)
