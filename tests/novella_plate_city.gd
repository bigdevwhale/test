extends SceneTree
## Real photographs, walkability and gameplay. Run from the project root.
## Godot --path . --single-threaded-scene --audio-driver Dummy --disable-vsync --windowed --resolution 1920x1080 --script res://tests/novella_plate_city.gd -- verify
## Append "bake" to rebuild data/story_plate.bin from the three staged Godot shots.
## "bake" alone only writes the plates. No user save or external photo is accessed.
const Destination=preload("res://game/destination.gd")
const Optics=preload("res://game/stories/plate/optics.gd")
const Finder=preload("res://game/stories/plate/instrument.gd")
const Driver=preload("res://tests/novella_plate.gd")
var errors:=0
const OUT:="res://build/novellas/plate/"

class Stage:
	extends "res://game/main.gd"
	signal assembled
	func run_tour() -> void:assembled.emit()

var g:Stage

func _initialize() -> void:call_deferred("run")

func place(p:Vector2,yaw:float,pitch:float,angle:float) -> void:
	var w:=g.walker
	w.put(p.x,p.y,yaw,pitch)
	w.cam.global_transform=Transform3D(Basis.from_euler(Vector3(pitch,yaw,0.)),w.position+Vector3.UP*1.66)
	w.cam.fov=angle
	var free:=Destination.clear_point(w,p)
	print("View ",p," safe ",free," shift ",free.distance_to(p)," lift ",g.town.lift(p.x,p.y)," height ",w.position.y," yaw ",rad_to_deg(yaw)," pitch ",rad_to_deg(pitch)," fov ",angle)

func shot(title:String,settle:=6)->Image:
	for i in settle:await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	print(title," → ",img.save_jpg(OUT+title+".jpg",.955))
	return img

func run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	g=Stage.new()
	g.tour.append("test_plate")
	root.add_child(g)
	await g.assembled
	g.hud.close()
	g.hud.root.hide()
	g.hud.black.hide()
	g.walker.set_process(false)
	g.walker.suspended=true
	g.walker.active=false
	g.people.reset()
	g.staging=true
	g.sky.climate.configure(1,2,true)
	g.figures.weather(g.sky.climate)
	g.sky.set_hour(17.37,true)
	g.town.festive.update(g.sky.climate.months.w,g.sky.night)
	var args:=OS.get_cmdline_user_args()
	navigate()
	if errors==0 and args.has("bake"):await bake()
	if not args.has("bake") or args.has("verify"):await showcase(args)
	await create_timer(.14).timeout
	quit(1 if errors else 0)

func bake()->void:
	if DisplayServer.get_name()=="headless":
		push_error("Rendering required for source images")
		errors+=1
		return
	var plates:Array[PackedByteArray]=[]
	for i in 3:
		var site:Dictionary=Optics.sites()[i]
		place(site.at,site.bearing,site.tilt,Optics.angle(site.lens))
		if i==2:rinat()
		var frame:=await shot("source%d"%i,18)
		var h:=roundi(frame.get_height()*Optics.GATE*.25)*4
		var crop:=Vector2i(roundi(h*1.5),h)
		var img:=frame.get_region(Rect2((frame.get_size()-crop)/2,crop))
		img.resize(1200,800,Image.INTERPOLATE_LANCZOS)
		var raw:=img.save_jpg_to_buffer(.909)
		plates.append(raw)
		print("Source ",i," ",crop," ",raw.size()," bytes")
		img.save_jpg(OUT+"plate%d.jpg"%i,.96)
	g.figures.reset()
	g.figures.show()
	var file:=FileAccess.open(Optics.FILE,FileAccess.WRITE)
	file.store_buffer("PLT1".to_ascii_buffer())
	for raw in plates:
		file.store_32(raw.size())
		file.store_buffer(raw)
	file.close()

func navigate()->void:
	var sites:=Optics.sites()
	for site in sites:
		var p:Vector2=site.at
		var free:=Destination.clear_point(g.walker,p)
		if free.distance_to(p)>.001:errors+=1
		print(site.name," ",p," safe ",free," delta ",free.distance_to(p))
	# Walk from the shore via the iron bridge and along the white stairs.
	path([sites[0].at,Vector2(297,-125),Vector2(290.77,-131.28),Vector2(289.51,-134.53),
		Vector2(288.064,-141.913),Vector2(285.156,-154.707),Vector2(284.36,-156.28),
		Vector2(283.17,-161.51),Vector2(282.15,-166.92),Vector2(291.5,-171.64),Vector2(294.35,-172.19),
		Vector2(299.89,-173.65),sites[1].at])
	path([sites[1].at,Vector2(303.71,-178.92),Vector2(305.79,-179.39),Vector2(308.32,-178.46),Vector2(318.91,-180.05),Vector2(331.19,-181.65),
		Vector2(341.41,-180.16),Vector2(348.83,-179.63),Vector2(352.09,-184.38),Vector2(356.58,-189.67),
		Vector2(360.67,-194.91),Vector2(363.73,-200.51),Vector2(367.71,-207.39),Vector2(379,-219.61),
		Vector2(394.22,-246.12),sites[2].at])

func path(points:Array)->void:
	var total:=0.
	var blocked:=0
	var last:=Vector2.INF
	for i in range(1,points.size()):
		var p:Vector2=points[i-1]
		var q:Vector2=points[i]
		var steps:=ceili(p.distance_to(q)/.14)
		total+=p.distance_to(q)
		for j in steps:
			var v:=p.lerp(q,float(j)/steps)
			if not Destination.dry(g.town,v) or g.town.push(g.walker.flora_push(v)).distance_to(v)>.001:
				if last.distance_to(v)>.625:
					print("Blocked ",v," dry ",Destination.dry(g.town,v)," pushed ",g.town.push(g.walker.flora_push(v)))
					last=v
				blocked+=1
	errors+=blocked
	print("Path ",total," m. Obstructions ",blocked)

func showcase(args:PackedStringArray)->void:
	var layer:=CanvasLayer.new()
	layer.layer=110
	root.add_child(layer)
	var driver:=Driver.new()
	var gpu:=DisplayServer.get_name()!="headless"
	var tag:=args[0] if not args.is_empty() else "test"
	g.sky.climate.configure(1,2,true)
	g.sky.set_hour(15.28,true)
	for i in 3:
		var s:Dictionary=Optics.sites()[i]
		place(s.at,s.yaw,s.pitch,52.)
		var f:=Finder.new()
		layer.add_child(f)
		f.setup(g,i)
		if gpu:
			driver.frames(f,48)
			await shot(tag+str(i)+"_start",8)
			driver.aim(f,i)
			if i==1:driver.dial(f,4)
			if i==2:driver.dial(f,5)
			driver.frames(f,7)
			await shot(tag+str(i)+"_aim")
			driver.key(f,KEY_SPACE,true)
			driver.key(f,KEY_SPACE,false)
			driver.dial(f,[0,3,4][i])
			await shot(tag+str(i)+"_project")
			driver.key(f,KEY_SPACE,true)
			driver.key(f,KEY_SPACE,false)
			driver.frames(f,17)
			await shot(tag+str(i)+"_ready")
			driver.click(f)
			driver.frames(f,48)
			await shot(tag+str(i)+"_bath")
			driver.frames(f,68)
			await shot(tag+str(i)+"_album")
			if i==2:
				driver.click(f)
				driver.motion(f,Vector2(0.,238.))
				driver.frames(f,16)
				await shot(tag+str(i)+"_ink")
			f.finish()
			f.free()
			f=Finder.new()
			layer.add_child(f)
			f.setup(g,i)
		if driver.exercise(f,i):
			print("Solved through ordinary controls ",i)
		else:
			push_error("Camera puzzle failed "+str(i))
			errors+=1
		f.finish()
		f.free()
		await process_frame

func rinat()->void:
	# Rinat on the second landing above the camera, with no prop in his hands.
	# This figure is part of the 1996 print only. No NPC data is modified.
	var along:=12.84
	var across:=.53
	var turn:=26.
	var dye:=12
	var beat:=.29
	var direction:=Vector2(3.51,-20.66).normalized()
	var p:=Vector2(398.32,-256.26)+direction*along+direction.orthogonal()*across
	var base:=Vector3(p.x,g.world.ground(p.x,p.y)+g.town.lift(p.x,p.y),p.y)
	var face:=deg_to_rad(turn)
	var gaze:=atan2(398.32-p.x,-256.26-p.y)-face
	print("Rinat ",base," angle ",turn," gaze ",gaze)
	g.figures.reset()
	g.figures.draw(base,face,.225,1,dye,1.,.0,.0,0,false,96,
		{"mode":"wave","time":beat,"amount":.975,"gaze":gaze,"pitch":-.257,"smile":.66})
	g.figures.show()
