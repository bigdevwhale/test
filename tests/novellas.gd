extends SceneTree
## --headless --single-threaded-scene --script res://tests/novellas.gd
## For real screenshots add -- --gallery. Never reads or writes the player's walk.
const Players:={
	"plate":preload("res://tests/novella_plate.gd"),
	"echo":preload("res://tests/novella_echo.gd"),
	"beacon":preload("res://tests/novella_beacon.gd"),
	"ticket":preload("res://tests/novella_ticket.gd")}
const Program=preload("res://game/stories/program.gd")
const Safe=preload("res://game/destination.gd")
const DIR:="res://build/novellas/"
class Stage:
	extends "res://game/main.gd"
	signal assembled
	func run_tour()->void:assembled.emit()
var g:Stage
var d
var j
var checks:=0
var failed:=0
var walked:=.0
var gallery:=false
var play_show:=false
var prefix:="novel"

func _initialize()->void:run.call_deferred()

func check(ok:bool,what:String)->bool:
	checks+=1
	if not ok:
		if failed<30:push_error(what)
		failed+=1
	return ok

func shot(item:String,frames:=19)->void:
	if not gallery:return
	for i in frames:await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	check(img.save_jpg(DIR+prefix+"_"+item+".jpg",.96)==OK,"save "+item)
	print("Shot ",item," kind ",g.hud.kind," time ",g.sky.hour)

func key(code:Key)->void:
	for down in [true,false]:
		var event:=InputEventKey.new()
		event.keycode=code
		event.physical_keycode=code
		event.pressed=down
		root.push_input(event,true)

func mouse(p:Vector2)->void:
	var cursor:=InputEventMouseMotion.new()
	cursor.position=p
	cursor.relative=Vector2(70,50)
	root.push_input(cursor,true)
	for down in [true,false]:
		var tap:=InputEventMouseButton.new()
		tap.position=p
		tap.pressed=down
		tap.button_index=MOUSE_BUTTON_LEFT
		root.push_input(tap,true)

func drive_path(id:String)->bool:
	var w:=g.walker
	var dist:=.0
	var memo:=false
	var leg:int=j.site(id)
	for k in range(1,d.path.route.size()):
		var end:Vector2=d.path.route[k]
		# Neighbours can edge a walker around a corner. Only the last step
		# needs to land on the actual interaction, as verified below with E.
		var radius:=1.04 if k<d.path.route.size()-1 else .27
		var side:=.0
		for i in 650:
			var p:=Town.v2(w.position)
			if p.distance_to(end)<radius:break
			w.yaw=atan2(p.x-end.x,p.y-end.y)
			w.pitch=.0
			w.auto=Vector2(.0,-1.).rotated(side)
			w._process(.05)
			var moved:=p.distance_to(Town.v2(w.position))
			dist+=moved
			d.path.point(p,false)
			if not memo:
				d.compass.update(.05)
				var slip=d.compass.pocket
				if slip.flashed and slip.elapsed>.6:
					memo=true
					check(slip.index==2*(leg-1)+j.rolls[id].a,"branch in pocket")
					await shot(id+"_note"+str(leg),2)
					key(KEY_L)
					check(slip.hide,"putting away")
					key(KEY_L)
					check(slip.pinned and not slip.hide,"re-read while walking")
			check(d.path.aim.is_finite() and d.path.distance>=.0,"non-finite route")
			if i%14==0:
				side=[.0,.62,-.62,1.3,-1.3][(i/14)%5] if moved<.025 else .0
				if moved<.025 and gallery:await process_frame
			if i>84 and p.distance_to(end)<1.55:break
			if i==649:
				w.auto=Vector2.ZERO
				return check(false,"Walker blocked at %s before %s in %s"%[w.position,end,id])
		w.auto=Vector2.ZERO
	w.vel=Vector2.ZERO
	check(memo,"missed halfway paper "+id+str(leg))
	print("On foot ",id," ",roundi(dist*10.)*.1," m, ",w.position)
	walked+=dist
	return true

func story(id:String,n:int)->bool:
	key(KEY_I)
	if not check(g.hud.kind=="stories","I opens box "+id):return false
	key(KEY_1+n)
	if not check(d.view.keys[d.view.index]==id,"selected "+id):return false
	await shot(id+"_box",26)
	if n==0:
		key(KEY_X)
		if not check(g.hud.kind=="" and j.active==id and g.people.social.tips.pin,"guide and map marker"):return false
		key(KEY_M)
		check(g.hud.kind=="map" and g.hud.picker.data.title==d.pin_name(id),"story on map")
		await shot("route")
		key(KEY_ESCAPE)
		key(KEY_I)
	if not check(g.hud.kind=="stories","reopen "+id):return false
	key(KEY_ENTER)
	await process_frame
	if not check(g.hud.kind=="" and d.within_reach()==id,"arrival "+id+" "+str(g.walker.position)):return false
	await shot(id+"_found",20)
	var at:Vector2=d.finds.arrival(id).at
	check(Safe.resolve(g.walker,at).distance_to(at)<.03,"arrival safety")
	key(KEY_E)
	if not check(g.hud.kind=="evidence" and j.at(id)==1,"letter "+id):return false
	await shot(id+"_intro",20)
	if n==0:
		mouse(d.view.areas[0].get_center())
	else:key(KEY_ENTER)
	for stage in 3:
		if stage>0:
			if not await drive_path(id):return false
			if not check(d.within_reach()==id,"E within range "+id):return false
			await shot(id+"_goal"+str(stage),8)
			key(KEY_E)
		if not check(g.hud.kind=="puzzle","start "+id+" %d"%stage):return false
		var point:Vector2=d.path.sites[id][stage].at
		check(Safe.resolve(g.walker,point).distance_to(point)<.03,"safe puzzle "+id)
		var sim=Players[id].new()
		if gallery:
			sim.pose(d.view,stage)
			await shot(id+"_act"+str(stage),13)
		var before:Dictionary=d.lens.duplicate(true)
		key(KEY_ESCAPE)
		if not check(g.hud.kind=="" and j.at(id)==2+stage*2 and g.walker.active,"cancel "+id):return false
		check(g.walker.cam.global_transform.is_equal_approx(before.matrix) and is_equal_approx(g.walker.cam.fov,before.fov),"camera restored "+id)
		check(is_equal_approx(g.sky.hour,before.hour) and g.sky.climate.season==before.climate.season,"clock restored "+id)
		key(KEY_E)
		if not check(g.hud.kind=="puzzle","return to puzzle"):return false
		if not check(sim.exercise(d.view,stage),"solve "+id+str(stage)):return false
		await process_frame
		await process_frame
		if not check(g.hud.kind=="evidence" and j.at(id)==3+stage*2,"after solving "+id):return false
		if stage==0:
			key(KEY_ESCAPE)
			var saved:Dictionary=j.checkpoint()
			j.restore({})
			j.restore(JSON.parse_string(JSON.stringify(saved)))
			d.refresh()
			key(KEY_I)
			key(KEY_ENTER)
			if not check(g.hud.kind=="evidence" and j.at(id)==3,"reopen unanswered choice"):return false
		await shot(id+"_choice"+str(stage),20)
		if stage==1:
			key(KEY_F)
			check(d.view.viewing,"open photograph "+id)
			key(KEY_SPACE)
			d.view.tick(.5)
			check(d.view.flip>=.99,"hint on the back of "+id)
			key(KEY_ESCAPE)
			check(g.hud.kind=="evidence" and not d.view.viewing,"return to paper")
		if stage==2:
			key(KEY_RIGHT)
			if id=="echo":
				key(KEY_R)
				check(d.view.slate.preview.playing,"listen to the cut")
			await shot(id+"_option",9)
			key(KEY_LEFT)
		key(KEY_ENTER if stage==1 else KEY_2 if n%2==stage/2 else KEY_1)
		if stage==2:
			if not check(g.hud.kind=="evidence" and j.at(id)==8,"ending %s step %d kind %s"%[id,j.at(id),g.hud.kind]):return false
			await shot(id+"_end")
			key(KEY_1)
		if not check(g.hud.kind=="" and g.walker.active,"back to street %s stage %d part %d kind %s"%[id,stage,j.at(id),g.hud.kind]):return false
		if stage<2:
			check(d.path.route.size()>1,"walk guide "+id)
			await shot(id+"_walk"+str(stage),19)
	if not check(j.at(id)==9 and j.found()==n+1,"stored "+id):return false
	key(KEY_I)
	key(KEY_ENTER)
	if not check(g.hud.kind=="evidence" and d.view.browse,"review letters"):return false
	key(KEY_LEFT)
	await shot(id+"_reread",15)
	key(KEY_ESCAPE)
	if not check(g.hud.kind=="stories","review to box"):return false
	key(KEY_I)
	return check(g.hud.kind=="","box to walk")

func opening()->bool:
	g.hud.home(true)
	await shot("home",31)
	key(KEY_M)
	if not check(g.hud.kind=="map" and g.hud.picker.intro,"title to map"):return false
	var picker=g.hud.picker
	check(picker.map.reels.size()==4 and picker.categories.size()==5,"film tab")
	await process_frame
	mouse(picker.categories[4].get_global_rect().get_center())
	if not check(picker.data.get("roll","")=="plate" and picker.map.pick_category=="film","open film tab"):return false
	await shot("map",4)
	picker.filter(0)
	picker.find_places("август")
	check(picker.results.size()>=4,"find reels by name")
	key(KEY_ESCAPE)
	check(g.hud.kind=="title","back to title from map")
	key(KEY_I)
	if not check(g.hud.kind=="stories","title to story box"):return false
	await shot("rolls",20)
	key(KEY_LEFT)
	await shot("locked",25)
	key(KEY_ESCAPE)
	if not check(g.hud.kind=="title","box returns to title"):return false
	key(KEY_UP)
	key(KEY_ENTER)
	if not check(g.walker.active and g.hud.kind=="","start walk"):return false
	key(KEY_ESCAPE)
	if not check(g.hud.kind=="pause","pause from walk"):return false
	key(KEY_I)
	key(KEY_ESCAPE)
	if not check(g.hud.kind=="pause","box returns to pause"):return false
	key(KEY_ESCAPE)
	return check(g.hud.kind=="" and g.walker.active,"unpause")

func screening()->bool:
	g.sky.climate.configure(3,8,true)
	g.sky.set_hour(8.42,true)
	key(KEY_I)
	key(KEY_5)
	await shot("bonus",27)
	key(KEY_ENTER)
	if not check(g.hud.kind=="screening" and is_instance_valid(d.view.room),"cinema opens"):return false
	var room=d.view
	if not check(room.editor!=null,"personal film at the pier"):return false
	await shot("sync",15)
	var desk_=room.editor
	for i in 19:key(KEY_LEFT)
	for i in 49:room.tick(.05)
	check(desk_.phase==desk_.Phase.REVEAL and j.aligned,"two simultaneous views")
	await shot("match",2)
	for i in 177:room.tick(.05)
	await shot("question",6)
	key(KEY_1 if OS.get_cmdline_user_args().has("--alternate") else KEY_2)
	if not check(room.editor==null and room.machine and j.cut in [0,1],"chose final edit"):return false
	var before:Dictionary=d.lens.duplicate(true)
	check(is_equal_approx(g.sky.hour,20.55) and g.sky.climate.season==1,"summer at the jetty")
	key(KEY_SPACE)
	if not check(room.paused,"pause projector"):return false
	key(KEY_SPACE)
	if play_show:
		check(room.film.video.stream!=null,"missing film")
		var moments:=[1.71,3.8,6.,8.55,12.05,16.3,21.2,25.4,29.,34.,40.7,45.2,48.9,52.59]
		if j.cut==1:moments.append_array([54.91,59.42])
		for t in moments:
			for i in 6000:
				if room.time>=t or room.present:break
				await process_frame
			await shot("film_"+str(roundi(t*10)),1)
			print("Projector ",room.time," film ",room.film.video.stream_position)
	else:
		for i in 609:room.tick(.1)
	check(room.present and j.watched,"keepsake")
	await shot("company",28)
	key(KEY_SPACE)
	room.tick(.53)
	await shot("back",5)
	check(room.flipping and room.progress>=.99,"turn picture")
	key(KEY_ENTER)
	await process_frame
	await process_frame
	if not check(g.hud.kind=="stories","end of film"):return false
	check(g.walker.cam.global_transform.is_equal_approx(before.matrix),"camera after film")
	check(is_equal_approx(g.sky.hour,8.42) and g.sky.climate.season==3 and g.sky.climate.weather==8,"restore blizzard")
	key(KEY_F)
	if not check(g.hud.kind=="screening" and d.view.present,"direct to print"):return false
	key(KEY_Z)
	check(g.hud.kind=="screening","photographs wait behind the window")
	check(j.answer(),"knock on the window")
	key(KEY_Z)
	if not check(g.hud.kind=="darkroom","open darkroom from print"):return false
	var desk=d.view
	await shot("after",13)
	key(KEY_SPACE)
	desk.tick(.52)
	for k in [KEY_1,KEY_2,KEY_2,KEY_4,KEY_3,KEY_4]:key(k)
	if not check(j.order==j.TOGETHER,"join drawing"):return false
	key(KEY_ENTER)
	check(desk.phase==desk.Phase.WATER,"tray")
	key(KEY_ESCAPE)
	if not check(g.hud.kind=="stories","leave puzzle"):return false
	key(KEY_Z)
	if not check(g.hud.kind=="darkroom" and d.view.phase==desk.Phase.FIT,"resume from reels"):return false
	key(KEY_ENTER)
	var event:=InputEventKey.new()
	event.pressed=true
	event.keycode=KEY_SPACE
	event.physical_keycode=KEY_SPACE
	root.push_input(event,true)
	for i in 550:d.view.tick(.02)
	event.pressed=false
	root.push_input(event,true)
	check(j.developed,"secret exposed")
	await shot("portrait",20)
	key(KEY_ENTER)
	if not check(g.hud.kind=="stories","leave print"):return false
	key(KEY_I)
	return check(g.hud.kind=="" and g.walker.active,"leave show")

func run()->void:
	var args:=OS.get_cmdline_user_args()
	gallery=args.has("--gallery") and DisplayServer.get_name()!="headless"
	play_show=args.has("--project")
	for a in args:
		if a.begins_with("prefix="):prefix=a.trim_prefix("prefix=")
	DirAccess.make_dir_recursive_absolute(DIR)
	g=Stage.new()
	g.tour.append("test_novellas")
	root.add_child(g)
	await g.assembled
	g.hud.root.show()
	g.hud.black.hide()
	d=g.cinema
	j=d.journal
	await process_frame
	if args.has("--film-only"):
		for id:String in Program.IDS:
			j.resume(id)
			for part in range(1,9):
				if part in j.TASKS:j.solved(id)
				else:j.read_page(id,0 if args.has("--alternate") else 1)
		d.refresh()
	else:
		if await opening():
			for i in Program.IDS.size():
				if not await story(Program.IDS[i],i):break
	if check(j.unlocked(),"four films open screening"):await screening()
	g.queue_free()
	for i in 5:await process_frame
	await create_timer(.41).timeout
	print("Novel integration ",checks," checks, ",failed," problems. Walked ",snappedf(walked,.01)," m.")
	quit(0 if failed==0 else 1)
