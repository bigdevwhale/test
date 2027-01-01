extends "res://tests/novellas.gd"
## Play through the city without visiting the collection of films.
## --headless --script res://tests/novella_walk.gd
## Visuals: -- --gallery prefix=walk [--skip-path]
func pad(btn:int)->void:
	for down:bool in [true,false]:
		var move:=InputEventJoypadButton.new()
		move.button_index=btn as JoyButton
		move.pressed=down
		move.device=0
		root.push_input(move,true)

func step(dt:=.05)->void:
	d.compass.update(dt)
	d.post.update(dt)

func reel(id:String)->void:
	j.resume(id)
	for part in range(j.at(id),9):
		if part in j.TASKS:j.solved(id)
		else:j.read_page(id,0)

func alley()->bool:
	var w=g.walker
	var dist:=.0
	var idle:=0
	var start:=Town.v2(w.position)
	var end:Vector2=d.finds.arrival("plate").at
	var path=d.path
	var tries:=0
	var good:=false
	var folded:={}
	for k in range(1,path.route.size()):
		var end_k:Vector2=path.route[k]
		var side:=.0
		var reached:=false
		for i in 1550:
			var p:=Town.v2(w.position)
			var remaining:=p.distance_to(end_k)
			if remaining<(.37 if k==path.route.size()-1 else 1.17):
				reached=true
				break
			w.yaw=atan2(p.x-end_k.x,p.y-end_k.y)
			w.pitch=.0
			w.auto=Vector2(.0,-1.).rotated(side)
			w._process(.05)
			var moved:=p.distance_to(Town.v2(w.position))
			dist+=moved
			if i%6==0:
				step(.05)
				var slip=d.compass.pocket
				if slip.signature.begins_with("alley") and slip.flashed:folded[slip.index]=true
				idle=idle+1 if moved<.035 else 0
				side=[.0,.76,-.76,1.26,-1.26][(i/15)%5] if idle>0 else .0
			if idle>38:break
		if not reached:
			print("Gap ",k," at ",w.position," to ",end_k)
			idle=0
			tries+=1
	w.auto=Vector2.ZERO
	w.vel=Vector2.ZERO
	step()
	good=d.within_reach()=="plate"
	check(folded.size()==3,"all three notes on the walk")
	print("From ",start," to ",w.position," / ",end," walked ",dist," m. Missed ",tries)
	return check(good and tries==0 and dist>400 and dist<720,"alley to the pond without fast travel")

func exercise()->bool:
	var post=d.post
	var w=g.walker
	var tips=g.people.social.tips
	var p:=Town.v2(w.position)
	g.command("walk")
	for i in 117:step()
	check(post.visible and not post.open and w.active,"quiet invitation")
	await shot("invitation",9)
	check(post.visible and not post.open and post.display>.0,"greeting does not suppress the letter")
	key(KEY_N)
	for i in 13:step()
	if not check(post.open and g.hud.kind=="" and j.opened and w.active and not w.suspended,"hold letter in street"):return false
	w.auto=Vector2(0,-1)
	for i in 9:w._process(.05)
	w.auto=Vector2.ZERO
	w.vel=Vector2.ZERO
	check(Town.v2(w.position).distance_to(p)>.35,"keep walking with letter")
	await shot("homeletter",15)
	check(post.remaining("plate",Town.v2(w.position))>525.,"street length on first ticket")
	key(KEY_ESCAPE)
	check(not post.open and g.hud.kind=="","fold in place")
	pad(JOY_BUTTON_DPAD_LEFT)
	if not check(post.open and post.cursor==0,"pad deploy"):return false
	pad(JOY_BUTTON_DPAD_DOWN)
	check(post.cursor==1,"pad next address")
	pad(JOY_BUTTON_A)
	check(not post.open and j.active=="echo" and tips.active==d.pin_name("echo"),"direction by pad")
	key(KEY_N)
	key(KEY_BACKSPACE)
	check(j.active=="" and tips.active=="","free exploration")
	key(KEY_N)
	key(KEY_4)
	step()
	check(d.compass.distance>3500. and d.compass.detail.contains("мин"),"time on foot to the station")
	await shot("distance",8)
	key(KEY_I)
	check(g.hud.kind=="stories" and d.view.index==3,"shortcut to the selected film")
	key(KEY_ESCAPE)
	check(w.active and j.active=="ticket" and Town.v2(w.position).distance_to(p)<3.8,"close without travelling")
	key(KEY_N)
	key(KEY_1)
	if not check(j.active=="plate" and w.active and Town.v2(w.position).distance_to(p)<3.8,"street pin without leaving town"):return false
	step()
	check(absf(post.remaining("plate",Town.v2(w.position))-d.compass.distance)<.2,"ticket and compass agree")
	await shot("first_direction",14)
	key(KEY_M)
	if not check(g.hud.kind=="map" and g.hud.picker.data.get("roll","")=="plate","map to first lead"):return false
	await shot("foot_route",7)
	key(KEY_ESCAPE)
	var args:=OS.get_cmdline_user_args()
	if not args.has("--skip-path"):
		if not alley():return false
	else:
		var q:Dictionary=d.finds.arrival("plate")
		w.put(q.at.x,q.at.y,q.yaw,q.pitch)
		step()
	key(KEY_E)
	if not check(j.at("plate")==1,"start in world"):return false
	key(KEY_ESCAPE)
	d.drop()
	check(d.within_reach()=="plate","pick up unmarked story in place")
	key(KEY_E)
	check(g.hud.kind=="evidence" and j.active=="plate","read without marking again")
	key(KEY_ESCAPE)
	d.drop()
	var next:=d.finds.arrival("echo") as Dictionary
	w.put(next.at.x,next.at.y,next.yaw,next.pitch)
	key(KEY_E)
	check(j.at("echo")==1 and j.at("plate")==1,"simultaneous searches")
	key(KEY_ESCAPE)
	key(KEY_N)
	key(KEY_1)
	check(j.active=="plate" and j.at("echo")==1 and w.active,"switch without moving")
	for id:String in ["plate","echo","beacon","ticket"]:
		reel(id)
		d.refresh()
		d.unpin()
		d.post.report(id)
		var checkpoint:Dictionary=JSON.parse_string(JSON.stringify(j.checkpoint()))
		j.restore(checkpoint)
		check(j.opened and j.at(id)==j.DONE,"save after "+id)
		if id=="plate":
			check(post.display>.0 and post.can_follow,"next address on ticket")
			for i in 38:step()
			await shot("reminder",12)
	key(KEY_N)
	for i in 14:step()
	check(post.open and post.cursor==4,"fifth address")
	await shot("all_seven",12)
	key(KEY_ENTER)
	check(j.pier and j.active=="" and tips.active==d.Home.LABEL,"pier marker")
	check(post.display<=.0,"no reminder behind a new route")
	key(KEY_I)
	check(g.hud.kind=="stories" and d.view.index==4,"projector selected if walking to the pier")
	key(KEY_ESCAPE)
	key(KEY_M)
	check(g.hud.kind=="map" and g.hud.picker.data.get("roll","")=="show","last pin on atlas")
	if g.hud.kind!="map":return false
	g.hud.picker.filter(4)
	await shot("pier_route",7)
	check(g.hud.picker.results.size()==5,"five markers")
	key(KEY_ENTER)
	step()
	if not check(w.active and d.within_reach()=="show" and d.dock!=null,"walk to real stage"):return false
	await shot("dock",24)
	var old:Transform3D=w.cam.global_transform
	key(KEY_E)
	if not check(g.hud.kind=="screening" and d.outside,"projector in city"):return false
	await shot("theatre",25)
	key(KEY_ESCAPE)
	check(g.hud.kind=="" and w.active and w.cam.global_transform.is_equal_approx(old),"stand up at the jetty")
	return true

func run()->void:
	var args:=OS.get_cmdline_user_args()
	gallery=args.has("--gallery") and DisplayServer.get_name()!="headless"
	for a in args:
		if a.begins_with("prefix="):prefix=a.trim_prefix("prefix=")
	DirAccess.make_dir_recursive_absolute(DIR)
	g=Stage.new()
	g.tour.append("test_novel")
	root.add_child(g)
	await g.assembled
	g.hud.root.show()
	g.hud.black.hide()
	d=g.cinema
	j=d.journal
	await process_frame
	await exercise()
	g.queue_free()
	for i in 7:await process_frame
	await create_timer(.48).timeout
	print("Walking story ",checks," checks, ",failed," problems")
	quit(0 if failed==0 else 1)
