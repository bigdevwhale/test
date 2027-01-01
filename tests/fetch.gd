extends SceneTree
## --headless --script res://tests/fetch.gd  (add -- --paths for mobile visitors)
## Shared real terrain, trunk masks and both animation rigs. No city meshes.
const Crowd=preload("res://game/people.gd")
const Figures=preload("res://game/citizens.gd")
const Fetch=preload("res://game/residents/fetch.gd")
const Pose=Fetch.Pose
const Dog=Fetch.Dog
var stage:=Node3D.new()
var world:=World.new()
var town:=Town.new()
var w:=Walker.new()
var flora:=Flora.new()
var p:=Crowd.new()
var game:=p.fetch
var checks:=0
var failures:=0
var jump:=.0
var jaw:=.0
var grip:=.0
var height_error:=.0
var closest:=INF
var where:=""
var cam:=Vector3.ZERO
var step_count:=0

func _initialize()->void:
	call_deferred("run")

func verify(success:bool,what:String)->void:
	checks+=1
	if success:return
	if failures<12:push_error(what)
	failures+=1

func terrain()->void:
	root.add_child(stage)
	for node in [world,town,w,flora,p.social.overlay,p.social.speech,p.social.pet_sound,
			p.buskers.music.voice,p.buskers.shell,p.feeding.birds.rig.root]:
		stage.add_child(node)
	w.set_process(false)
	w.set_physics_process(false)
	world.d=JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	world.city=JSON.parse_string(FileAccess.get_file_as_string("res://data/city.json"))
	world.s1=Image.new()
	world.s2=Image.new()
	world.s1.load_png_from_buffer(FileAccess.get_file_as_bytes("res://data/splat1.bin"))
	world.s2.load_png_from_buffer(FileAccess.get_file_as_bytes("res://data/splat2.bin"))
	world.nx=world.d.nx
	world.nz=world.d.nz
	world.h=FileAccess.get_file_as_bytes("res://data/height.bin").to_float32_array()
	world.outer_h=FileAccess.get_file_as_bytes("res://data/city_h.bin").to_float32_array()
	town.world=world
	town.d=world.d
	town.restoring=true
	w.world=world
	w.town=town
	w.flora=flora
	w.outing={"drive":preload("res://game/leisure/drive.gd").new(),"mode":""}
	p.player=w
	p.level=2
	p.models=Figures.new()
	p.road_origin=Vector2(70,80)
	p.hour=13.2
	for file in ["trees","city_trees","avenue_trees"]:
		var trees:=FileAccess.get_file_as_bytes("res://data/%s.bin"%file).to_float32_array()
		for i in range(0,trees.size(),6):
			var kind:=int(trees[i+3])
			if kind in [7,9]:continue
			var x:=trees[i]
			var z:=trees[i+2]
			if x< -720. or x>1130. or z< -400. or z>933.:continue
			var key:=Vector2i(floori(x/4.),floori(z/4.))
			var girth:float=Flora.TALL[kind]*.0115*trees[i+4]
			flora.trunks.get_or_add(key,[]).append(Vector3(x,z,.12+girth))
	var routes:Array=JSON.parse_string(FileAccess.get_file_as_string("res://data/footways.json"))
	for row in routes:
		var path:=Crowd.Walk.new()
		path.double=row.side
		for point in row.p:path.curve.add_point(Vector2(point[0],point[1]))
		p.walks.append(path)
	p.scenes.streets(p)

func figures()->void:
	var m:=p.models
	stage.add_child(m.root)
	var file:=FileAccess.open("res://data/pedestrians.bin",FileAccess.READ)
	file.seek(4)
	var bones:=file.get_32()
	var walk:=file.get_32()
	var stand:=file.get_32()
	var sit:=file.get_32()
	m.variants=file.get_32()
	m.seasons=file.get_32()
	m.strides=file.get_buffer(m.variants*4).to_float32_array()
	m.heights=file.get_buffer(m.variants*4).to_float32_array()
	var rows:=m.variants*m.seasons*(walk+stand+sit+4)
	var skin:=Image.create_from_data(bones*3,rows,false,Image.FORMAT_RGBAF,file.get_buffer(bones*3*rows*16))
	var shared:={"skin":ImageTexture.create_from_image(skin)}
	verify(m.motion.setup(skin,m.variants,m.seasons,walk,stand,sit,m.heights,shared),"No fetch hand rig")

func community()->void:
	terrain()
	figures()
	p.pets.build(w,p.models.root)
	p.pets.homes.clear()
	w.active=true
	game.build(p)

func at(q:Vector2)->void:
	cam=Vector3(q.x,p.height(q)+1.634,q.y)
	w.position=cam-Vector3.UP*1.634
	p.road_origin=q

func draw(g:Fetch.Game,dt:float,season:int)->void:
	var a=g.a
	var style:Dictionary=a.pose(dt,cam,Vector2.INF,.0,true)
	game.pose(p,a,style)
	var data:=Color(fposmod(a.phase,1.),a.kind*16+a.dye+512*season,a.pace,.0)
	p.models.motion.draw(p.models,data,g.person,a.kind,a.dye,season,a.uid,style,false,true)

func tick(g:Fetch.Game,dt:float,season:int)->void:
	var was:=g.position
	var before:=g.stage
	var prev:Vector2=g.pet.pos if g.pet else Vector2.INF
	p.local_seconds+=dt
	p.nearby_idlers.clear()
	p.visible_people.clear()
	for b in p.locals:
		if not b.off:p.visible_people.append(b)
	p.models.motion.begin()
	game.tick(p,dt,Town.v2(cam),1.,.0)
	p.idlers.assign(p.nearby_idlers)
	for other in game.games:
		if other.running:draw(other,dt,season)
	p.pets.tick(dt,cam,.0,p,[],false)
	if not g.pet:return
	step_count+=1
	verify(g.position.is_finite() and g.ball.visible and g.pet.playing and not g.pet.model.line.visible,"Missing ball, dog or spurious lead")
	verify(g.ball.global_position.distance_to(g.position)<.001,"Detached ball")
	var at_:Vector2=g.pet.pos
	var height:=g.position.y-p.height(Town.v2(g.position))-g.radius_ball
	height_error=maxf(height_error,-height)
	if prev.is_finite():
		verify(prev.distance_to(at_)<dt*4.77+.0002,"Ground speed exceeds real stride")
		var speed:=was.distance_to(g.position)/dt
		if speed>jump:
			where="site %d %s -> %s at %.3f"%[g.id,before,g.stage,g.time]
			jump=speed
	if g.stage=="return" or (g.stage=="take" and g.time>Dog.TAKE) or (g.stage=="lower" and g.time<Dog.DROP):
		jaw=maxf(jaw,g.position.distance_to(g.pet.model.mouth))
	if before=="collect" and g.stage=="collect" and absf(g.time-Pose.GRAB)<.038:
		grip=maxf(grip,Pose.hand(g).distance_to(g.pickup))
	verify(p.passable(at_,p.height(at_)) and not p.scenes.covers(p.scenes.roads,at_) and not p.scenes.covers(p.scenes.paths,at_),"Dog off the field at %d"%g.id)
	verify(absf(g.pet.floor_y-p.height(at_))<.003,"Floating dog")
	closest=minf(closest,minf(at_.distance_to(Town.v2(cam)),at_.distance_to(g.owner)))

func autonomous()->void:
	var count:=0
	for g in game.games:
		if not Fetch.Lawns.inspect(p,g):
			print("Not usable ",g.id)
			continue
		p.pets.reset()
		game.reset()
		at(g.center+g.aim.orthogonal()*(g.radius*.632))
		var t:=.0
		for i in 1680:
			tick(g,.027,g.id%3)
			t+=.027
			if g.rounds>=2:break
		print("Field ",g.id," at ",g.owner," turns ",g.rounds," releases ",g.releases," last ",g.stage," after %.3f"%t," pet ",g.pet.pos if g.pet else Vector2.ZERO," goal ",g.approach)
		verify(g.rounds==2,"Stalled at site %d during %s"%[g.id,g.stage])
		count+=1
	verify(count>=6,"Not enough playable sites")

func guest()->void:
	var invited:=0
	var throws:=0
	var directions:=0
	for g in game.games:
		if g.state!=1:continue
		p.pets.reset()
		game.reset()
		var start:=g.owner+g.aim*2.166+g.aim.orthogonal()*2.38
		at(start)
		var prev:=g.rounds
		var released:=false
		var side:=Vector3.ZERO
		var dt:float=[.016667,.042,.083][g.id%3]
		tick(g,dt,0)
		if not g.pet:
			verify(false,"Missing guest dog %d"%g.id)
			continue
		var body:Vector3=g.pet.model.body.global_position+Vector3.UP*(.83*g.pet.model.scale)
		side=cam.direction_to(body)
		verify(game.target(p,cam,-side)=="","Greeting from behind")
		verify(game.target(p,cam,side)=="fetch","Missing invitation at %d"%g.id)
		if not game.use(p,cam,side):
			verify(false,"Could not call dog at %s"%g.id)
			continue
		verify(game.last_action=="fetch" and game.last_uid==g.a.uid and game.host(game.last_uid)==g.a,"Wrong handler")
		invited+=1
		verify(not game.use(p,cam,side),"Double call")
		for i in ceili(31./dt):
			tick(g,dt,1)
			if g.stage=="visitor" and not released:
				var target:=g.center+g.aim*(g.radius*.66)
				var aim:=cam.direction_to(Vector3(target.x,cam.y-.3,target.y))
				for angle in 12:
					var v:=Vector3(sin(angle*TAU/12.),.0,cos(angle*TAU/12.))
					if game.target(p,cam,v)=="aim":
						directions+=1
						verify(not game.use(p,cam,v),"Unsafe aim accepted")
						break
				verify(game.target(p,cam,aim)=="throw","No direction into field at %d"%g.id)
				verify(game.use(p,cam,aim),"Could not throw")
				if game.last_action=="throw":
					verify(start.distance_to(Town.v2(g.position))<.863,"Too far away at delivery")
					released=true
					throws+=1
					verify(not game.use(p,cam,aim),"Second throw of same ball")
			if g.rounds>prev:break
		verify(released and g.rounds==prev+1,"Did not play with guest on %d at %s"%[g.id,g.stage])
		if not released or g.rounds<=prev:print("Visitor stuck at ",g.id," ",g.stage," pet ",g.pet.pos," eta ",g.approach," given ",g.given)
	print("Guest invited ",invited,", throws ",throws,", direction prompts ",directions)
	verify(invited>=6 and throws==invited,"Too few returns")

func obstacles()->void:
	var g:=game.games[0]
	var minimum:=INF
	var ahead:=INF
	var passed:=0
	var peer:=Crowd.Resident.new()
	for mode in ["guest","walker","return","stand","ball"]:
		p.pets.reset()
		game.reset()
		var start:=g.owner+g.aim.orthogonal()*2.38
		at(start)
		var count:=g.rounds
		var point:=Vector2.INF
		var stage_:String="return" if mode=="return" else "flight"
		for i in 550:
			tick(g,.041,1)
			if not point.is_finite() and g.stage==stage_:
				point=g.pet.pos.lerp(g.approach,.52)
				if mode in ["guest","stand","ball"]:
					if mode=="stand":point=g.approach
					if mode=="ball":point=g.destination
					at(point)
				else:
					peer.xz=point
					peer.off=false
					p.locals.append(peer)
			if point.is_finite():
				var dog=g.pet
				var head:Vector2=dog.pos+Vector2(sin(dog.yaw),cos(dog.yaw))*dog.model.scale*.704
				minimum=minf(minimum,dog.pos.distance_to(point))
				ahead=minf(ahead,head.distance_to(point))
			if g.rounds!=count:break
		p.locals.clear()
		if g.rounds>count:passed+=1
		else:print("Blocked ",mode," at ",g.stage," after ",g.time," s, dog ",g.pet.pos," obstacle ",point," approach ",g.approach)
		verify(point.is_finite() and g.rounds>count,"Did not pass obstacle "+mode)
	print("Detours ",passed,"/5, minimum body gap %.3f, muzzle %.3f m"%[minimum,ahead])
	verify(minimum>.674 and ahead>.36,"Dog entered space of guest")

func interrupt()->void:
	var g:=game.games[0]
	p.pets.reset()
	game.reset()
	var start:=g.owner+g.aim.orthogonal()*2.38
	at(start)
	var count:=g.rounds
	var canceled:=false
	var released:=g.releases
	var inserted:=false
	for i in 445:
		var old:=g.position
		var stage_:String=g.stage
		if stage_=="windup" and not inserted and g.time>.47:
			at(g.owner.lerp(g.destination,.43))
			inserted=true
		tick(g,.04,0)
		if g.stage=="cancel":
			verify(g.releases==released and g.position.distance_to(old)<.214,"Unsafe release")
			canceled=true
		if g.stage=="ready" and canceled:at(start)
		if g.rounds!=count:break
	verify(inserted and canceled and g.rounds>count,"Did not retry interrupted throw")

func visitor_wait()->void:
	var g:=game.games[0]
	p.pets.reset()
	game.reset()
	var start:=g.owner+g.aim*2.166+g.aim.orthogonal()*2.38
	at(start)
	var count:=g.rounds
	var given:=g.given
	var waited:=.0
	var crossed:=false
	var interrupted:=false
	var peer:=Crowd.Resident.new()
	for i in 790:
		tick(g,.05,1)
		if not i:
			var body:Vector3=g.pet.model.body.global_position+Vector3.UP*(.83*g.pet.model.scale)
			verify(game.use(p,cam,cam.direction_to(body)),"No invitation")
		if g.stage=="visitor" and not crossed:
			var target:=g.center+g.aim*(g.radius*.66)
			var aim:=cam.direction_to(Vector3(target.x,cam.y-.3,target.y))
			verify(game.use(p,cam,aim),"No second player's turn")
			peer.xz=start.lerp(g.destination,.53)
			peer.off=false
			p.locals.append(peer)
			crossed=true
		elif g.stage=="put_back":
			p.locals.clear()
			interrupted=true
		elif g.stage=="visitor":
			waited+=.05
			# Wait until the dog sits, then let the invitation expire.
			if waited>2.66:verify(g.pet.model.sit>.66,"Dog did not settle down")
		if g.rounds!=count:break
	p.locals.clear()
	verify(interrupted,"Did not interrupt a blocked player throw")
	verify(waited>=9.94 and given<g.given and g.rounds>count,"Lost ball on unclaimed turn")
	print("Unclaimed turn ",waited," s, dog returned to handler")

func collision(cat:=false)->void:
	var g:=game.games[0]
	p.pets.reset()
	game.reset()
	at(g.owner+g.aim.orthogonal()*2.38)
	tick(g,.04,0)
	var dog=g.pet
	if cat:
		p.pets.reset()
		p.pets.nav=p
		dog=p.pets.join(-141,g.center,Vector2.RIGHT,true,61)
		p.pets.cats[-141]=dog
		p.pets.nav=null
	dog.pos=g.center
	dog.floor_y=p.height(g.center)
	var runs:=0
	var min_slide:=INF
	for bike_ in [false,true]:
		var st:=.116 if bike_ else .079
		for i in 12:
			dog.yaw=TAU*i/12.
			for offset:float in [.0,.31,-.34,.622,-.812]:
				var pos:=g.center+Vector2(-3.64,offset)
				var minimum:=INF
				for it in 140:
					var requested:=pos+Vector2.RIGHT*st
					var next:=p.constrain(pos,requested,dog.floor_y,bike_)
					var slide:=next.distance_to(pos)/st
					min_slide=minf(min_slide,slide)
					verify(slide<=1.0006 and next.x>=pos.x-.0001,"Artificial speed at corner")
					pos=next
					minimum=minf(minimum,pos.distance_to(g.center))
					if pos.x>g.center.x+2.42:break
				verify(pos.x>g.center.x+2.42,"Got stuck walking around pet")
				verify(minimum>(.428 if cat else .605)+(.267 if bike_ else .0),"Contact during pass")
				runs+=1
			for i_ in 8:
				var away:=Vector2.from_angle(i_*PI*.25)
				var start:=g.center+away*.213
				var next:=start+away*.124
				verify(p.constrain(start,next,dog.floor_y,bike_)==next,"Blocked retreat from animal")
	verify(min_slide>.51,"Stopped at pet instead of passing")
	print("Walking and riding ",("cat " if cat else "dog "),runs," detours, min speed %.2f of requested stride"%min_slide)

func yield_bike()->void:
	var g:=game.games[0]
	p.pets.reset()
	game.reset()
	var course:=g.aim.orthogonal()
	var pos:=g.start-course*6.37
	at(pos)
	w.outing["ride"]={"speed":5.3}
	w.outing.mode="bike"
	p.bicycle=true
	p.road_user=true
	p.road_direction=course
	var gap:=INF
	var aside:=.0
	for i in 78:
		tick(g,.032,0)
		var next:=p.constrain(pos,pos+course*(.032*5.3),p.height(pos),true)
		verify(next!=pos,"Hard stop on bike")
		pos=next
		at(pos)
		aside=maxf(aside,absf((g.pet.pos-g.start).cross(course)))
		gap=minf(gap,g.pet.pos.distance_to(pos))
	print("Passing bike, dog moved %.2f aside, clearance %.2f m"%[aside,gap])
	verify(aside>.77 and gap>.57,"Dog did not yield to bicycle")
	p.bicycle=false
	p.road_user=false
	p.road_direction=Vector2.ZERO
	w.outing.mode=""

func walk_to(q:Vector2)->void:
	var old:=Town.v2(cam)
	var desired:=old.move_toward(q,.176)
	var next:=p.constrain(old,desired,p.height(old))
	verify(next.distance_to(old)<=desired.distance_to(old)+.0001,"Player slide added speed")
	at(next)

func mobile()->void:
	var played:=0
	var left:=0
	const DT:=.072
	for g in game.games:
		if g.state!=1:continue
		for mode in 5:
			p.pets.reset()
			game.reset()
			var across:=g.aim.orthogonal()
			var origin:=g.owner+g.aim*2.166+across*2.38
			at(origin)
			var count:=g.rounds
			var given:=g.given
			var hold:=.0
			for i in 740:
				tick(g,DT,mode%3)
				var t:=i*DT
				if i==0:
					var body:Vector3=g.pet.model.body.global_position+Vector3.UP*(.83*g.pet.model.scale)
					verify(game.use(p,cam,cam.direction_to(body)),"No moving invitation")
				match mode:
					0:walk_to(origin-across*1.6*smoothstep(2.4,6.9,t))
					1:walk_to(origin+g.aim*1.83*smoothstep(4.5,8.9,t))
					2:walk_to(origin-across*6.41*smoothstep(5.1,10.2,t))
					3:walk_to(origin+g.aim*.77*sin(t*.812)-across*1.34*sin(t*.719))
					4:walk_to(origin+across*10.86*smoothstep(2.5,6.8,t))
				if g.stage=="visitor":
					hold+=DT
					if hold>1.41:
						var target:=g.center+g.aim*(g.radius*.66)
						var aim:=cam.direction_to(Vector3(target.x,cam.y-.3,target.y))
						game.use(p,cam,aim)
				if g.rounds!=count:break
			verify(g.rounds>count,"Lost moving visitor at %d, path %d"%[g.id,mode])
			if g.given>given:played+=1
			else:left+=1
	print("Moving visits ",played," delivered, ",left," left the lawn early")
	verify(played>=29 and left>=6,"Lost moving players")

func conditions()->void:
	var g:=game.games[0]
	p.pets.reset()
	game.reset()
	var start:=g.owner+g.aim*2.166+g.aim.orthogonal()*2.38
	at(start)
	p.models.rain=.88
	tick(g,.05,1)
	verify(not g.running and not game.active,"Heavy rain")
	p.models.rain=.0
	game.reset()
	p.hour=22.3
	tick(g,.05,1)
	verify(not g.running and not game.active,"Late exercise")
	p.hour=12.1
	game.reset()
	p.models.winter=.93
	tick(g,.05,2)
	verify(g.running and game.active==1,"Winter exercise")
	var body:Vector3=g.pet.model.body.global_position+Vector3.UP*(.83*g.pet.model.scale)
	for mode in ["bike","car"]:
		w.outing.mode=mode
		verify(game.target(p,cam,cam.direction_to(body))=="","Prompt from moving vehicle")
	w.outing.mode=""
	p.models.winter=.0
	g.a.held_for=3.24
	for i in 41:tick(g,.063,0)
	verify(g.stage=="ready","Handler threw in the middle of a conversation")
	g.a.held_for=.0
	p.bell=true
	tick(g,.044,0)
	p.bell=false
	verify(g.alert>.68,"No reaction to a bell")
	at(g.center+Vector2(70.,.0))
	tick(g,.05,1)
	verify(not g.running and not game.active and not g.ball.visible and not g.pet,"Out of range")
	p.pets.reset()
	game.reset()
	p.level=0
	at(start)
	tick(g,.04,1)
	verify(not g.running and not game.active,"Crowd disabled")
	p.level=2

func run()->void:
	community()
	autonomous()
	guest()
	visitor_wait()
	interrupt()
	obstacles()
	conditions()
	collision()
	collision(true)
	yield_bike()
	if "--paths" in OS.get_cmdline_user_args():mobile()
	verify(closest>.662,"Player overlap during dynamic pass")
	verify(jump<13. and jaw<.001 and grip<.001 and height_error<.002,"Discontinuous motion or missed pickup")
	print("Dog games ",step_count," steps, min clearance %.3f m, peak speed %.2f m/s ("%[closest,jump],where,"), largest mouth drift %.2f mm, hand offset %.2f mm, below terrain %.2f mm"%[1000.*jaw,1000.*grip,1000.*height_error])
	p.pets.reset()
	game.reset()
	p.release()
	stage.queue_free()
	await process_frame
	print("Fetch ",checks," checks, ",failures," failures")
	quit(1 if failures>0 else 0)

