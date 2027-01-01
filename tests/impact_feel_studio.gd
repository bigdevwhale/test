extends "res://tests/car_hands_studio.gd"
## Render the same vehicle and contacts under the same lighting.
## --script res://tests/impact_feel_studio.gd -- NAME [fleet]
const Response=preload("res://game/leisure/car_feedback.gd")
var feedback:=Response.new()
var onset:=0

func chassis(group:int)->void:
	var colour:=Color("2d608a").srgb_to_linear()
	colour.a=17.
	drive.body.select_model(group,colour)
	drive.body.door(.0)
	feedback.reset()
	drive.contact.reset()
	drive.body.pose(Transform3D(Basis.IDENTITY,w.position),drive,false,.0)

func contact_event(at:Vector2,speed:float,draft:=.0)->void:
	var normal:=Vector2(-signf(at.x),.0) if absf(at.x)>absf(at.y) else Vector2(.0,signf(at.y))
	var dv:=-normal*speed
	var radius:Vector4=drive.body.size
	var delta:=-dv*.59
	var point:=w.position+Vector3(at.x*radius.y,.51,-at.y*radius.x)
	onset+=1
	drive.contact.event={"kind":"car","at":at,"serial":onset,"normal":normal,
		"point":point,"closing":speed,"slide":draft,"strength":clampf(speed*.068,.0,1.),
		"spin":at.x*.33,"delta":delta,"velocity":dv+normal.orthogonal()*draft,
		"other_velocity":Vector2.ZERO,"other_delta":-delta,"mass":1360.,
		"other_mass":1360.,"loss":324.*speed*speed,"impulse":delta*1360.,
		"other_paint":Color(Color("e6caaa").srgb_to_linear(),33.094)}
	drive.contact.scrape=clampf(draft*.105,.0,1.)
	drive.contact.slide=draft

func impact(at:Vector2,speed:float,draft:=.0)->void:
	contact_event(at,speed,draft)
	var started:=Time.get_ticks_usec()
	feedback.tick(drive,1./60.)
	print(drive.body.group," hit ",at," frame ",(Time.get_ticks_usec()-started)/1000.," ms")
	drive.contact.scrape=.0
	for i in 168:feedback.tick(drive,1./60.)

func inspect(from:Vector3,to:Vector3,fov:=47.)->void:
	w.cam.fov=fov
	w.cam.global_position=w.position+from
	w.cam.look_at(w.position+to)
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	var dest:=prefix+"_%02d.jpg"%number
	verify(image.save_jpg(dest,.974)==OK,"Save "+dest)
	number+=1

func prepare()->void:
	studio()
	sun.rotation_degrees=Vector3(-43.,-27.,.0)
	reset()
	enter()
	stage.add_child(feedback)
	feedback.setup(w,drive.body)
	drive.feedback=feedback
	chassis(0)

func release_stage()->void:
	# All impacts can run inside one render frame. Allow the audio server
	# to retire the final voices after exit, even with physics catching up.
	drive.force_exit(w)
	for i in 14:await physics_frame
	stage.free()
	await process_frame

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or not args[0].is_valid_filename():
		quit(1)
		return
	prefix="res://build/novellas/impact_feel/"
	DirAccess.make_dir_recursive_absolute(prefix)
	prefix+=args[0]
	prepare()
	for i in 7:await process_frame
	var nose:=Vector3(-2.218,1.341,-4.273)
	var front:=Vector3(-.25,.592,-1.941)
	var left:=Vector3(-2.641,1.013,-1.3)
	var centre:=Vector3(-.849,.619,-.27)
	var boot:=Vector3(-2.213,1.264,4.114)
	var back:=Vector3(-.273,.612,1.916)
	if args.size()>1 and args[1]=="fleet":
		for group in Vehicles.BODY:
			chassis(group)
			impact(Vector2(-.45,1.),18.)
			impact(Vector2(-1.,.07),12.8,8.5)
			impact(Vector2(-.343,-1.),16.8)
			await inspect(nose,front)
			await inspect(left,centre)
			await inspect(boot,back)
	else:
		await inspect(nose,front)
		impact(Vector2(-.45,1.),.96)
		await inspect(nose,front)
		impact(Vector2(-.45,1.),18.)
		await inspect(nose,front)
		await inspect(Vector3(-.55,1.057,-3.77),front,44.)
		await inspect(Vector3(-3.482,1.027,-2.047),front)
		impact(Vector2(-1.,.07),12.8,8.5)
		await inspect(left,centre)
		await inspect(Vector3(-2.08,.842,.18),centre,41.)
		drive.body.door(.75)
		await inspect(Vector3(-3.647,1.27,-1.689),centre)
		drive.body.door(.0)
		impact(Vector2(-.343,-1.),16.8)
		await inspect(boot,back)
		await inspect(Vector3(-4.84,2.38,4.43),Vector3(0.,.61,.0),44.)
	await release_stage()
	quit(1 if failures>0 else 0)
