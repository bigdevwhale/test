extends SceneTree
## Survey and review all four physical story props. Run with --single-threaded-scene.
const Destination=preload("res://game/destination.gd")
const Finds=preload("res://game/stories/artifacts/finds.gd")
const OUT:="res://build/novellas/artifacts/"
const STOPS:={
	"plate":Vector3(305.14,-120.63,-1.5882),
	"echo":Vector3(-617.0285,-238.0878,2.616),
	"beacon":Vector3(1174.06,-524.17,1.2),
	"ticket":Vector3(76.9,3884.5,2.827)
}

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
	g.tour.append("test_artifacts")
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
	if args.has("survey") and DisplayServer.get_name()!="headless":await survey()
	var result:=await review(args[0] if not args.is_empty() else "test")
	quit(1 if result else 0)

func survey()->void:
	for id in STOPS:
		var s:Vector3=STOPS[id]
		var at:=Vector2(s.x,s.y)
		for j in 4:
			place(at,s.z+j*PI*.5,deg_to_rad(-38.),71.)
			await shot(str(id)+str(j))
		for j in 16:
			var q:Vector2=at-Vector2(sin(s.z+j*PI*.125),cos(s.z+j*PI*.125))*1.78
			var h:=g.world.ground(q.x,q.y)
			var lift:=g.town.lift(q.x,q.y)
			print(id," ",j," ",q," h ",h," lift ",lift," pushed ",g.town.push(g.walker.flora_push(q)).distance_to(q))

func review(tag:String)->int:
	var gpu:=DisplayServer.get_name()!="headless"
	var finds:=Finds.new()
	g.add_child(finds)
	finds.setup(g)
	var bad:=0
	for id:String in STOPS:
		var s:Vector3=STOPS[id]
		var at:=Vector2(s.x,s.y)
		var view:=finds.arrival(id)
		var centre:=finds.focus(id)
		var delta:=Vector2(centre.x,centre.z).distance_to(at)
		place(view.at,view.yaw,view.pitch,68.)
		var d:=g.walker.cam.global_position.distance_to(centre)
		var safe:=Destination.clear_point(g.walker,view.at)
		print(id," centred ",centre," site ",delta," approach ",view.at.distance_to(at)," focal ",d," clear ",safe.distance_to(view.at))
		if delta<1. or delta>2.6 or view.at.distance_to(at)>2.4 or safe.distance_to(view.at)>.001:bad+=1
		if gpu:
			await shot(tag+"_"+id,14)
			g.walker.cam.fov=27.
			await shot(tag+"_"+id+"_close")
			place(at,view.yaw,view.pitch*.71,67.)
			await shot(tag+"_"+id+"_site")
		finds.taken(id,true)
		if finds.objects[id].visible:bad+=1
		finds.taken(id,false)
	if gpu:
		g.sky.set_hour(22.9,true)
		for id:String in STOPS:
			var view:=finds.arrival(id)
			place(view.at,view.yaw,view.pitch,53.)
			await shot(tag+"_"+id+"_night")
	print("Items and arrivals. Failures ",bad)
	finds.free()
	return bad
