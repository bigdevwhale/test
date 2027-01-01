extends SceneTree
## --headless --script res://tests/anglers.gd
## Actual ponds, collision decks, floor heights and footways. No city meshes.
const Crowd=preload("res://game/people.gd")
const Figures=preload("res://game/citizens.gd")
const Cast=preload("res://game/residents/angler_cast.gd")
const Kit=preload("res://game/residents/angler_kit.gd")
const Banks=preload("res://game/banks.gd")
const West=preload("res://game/western.gd")
var stage:=Node3D.new()
var town:=Town.new()
var map:=World.new()
var w:=Walker.new()
var flora:=Flora.new()
var people:=Crowd.new()
var angles:=people.anglers
var checks:=0
var failures:=0
var fishers:Array=[]

func _initialize()->void:
	call_deferred("run")

func verify(ok:bool,what:String)->void:
	checks+=1
	if ok:return
	if failures<18:push_error(what)
	failures+=1

func terrain()->void:
	root.add_child(stage)
	for node in [town,map,w,flora]:stage.add_child(node)
	stage.add_child(people.pets.root)
	stage.add_child(people.social.overlay)
	stage.add_child(people.social.speech)
	stage.add_child(people.social.pet_sound)
	for node in [people.buskers.music.voice,people.buskers.shell,people.feeding.birds.rig.root]:
		stage.add_child(node)
	map.d=JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	map.city=JSON.parse_string(FileAccess.get_file_as_string("res://data/city.json"))
	map.nx=map.d.nx
	map.nz=map.d.nz
	map.h=FileAccess.get_file_as_bytes("res://data/height.bin").to_float32_array()
	town.d=map.d
	town.world=map
	w.world=map
	w.flora=flora
	w.town=town
	for zone:Dictionary in map.d.water:
		var poly:=PackedVector2Array()
		for q in zone.poly:poly.append(Vector2(q[0],q[1]))
		var bounds:=Rect2(poly[0],Vector2.ZERO)
		for point in poly:bounds=bounds.expand(point)
		town.pools.append([bounds,poly,zone.y,zone.get("start",.0),zone.get("slope",.0)])
	town.restoring=true
	var banks:=Banks.new(town)
	var high:float=map.d.water[1].y
	var low:float=map.d.water[0].y
	banks.stage(389.21,-151.65,9.86,5.842,-.564,high+.774,0)
	banks.stage(477.11,-110.34,11.67,5.951,-.305,high+.785,0)
	banks.stage(406.06,-54.07,8.46,4.695,2.504,high+.787,0)
	banks.stage(680.25,-48.,6.4,13.43,-.201,low+.774,1)
	banks.stage(787.7,-41.9,6.33,13.64,.16,low+.774,1)
	banks.stage(666.65,93.65,12.2,6.4,2.489,low+1.04,1)
	West.new(town).boardwalk()
	people.player=w
	people.models=Figures.new()
	stage.add_child(people.models.root)
	var file:=FileAccess.open("res://data/pedestrians.bin",FileAccess.READ)
	file.seek(20)
	people.models.variants=file.get_32()
	file.get_32()
	file.get_buffer(people.models.variants*4)
	people.models.heights=file.get_buffer(people.models.variants*4).to_float32_array()
	people.models.motion.heights=people.models.heights
	var routes:Array=JSON.parse_string(FileAccess.get_file_as_string("res://data/footways.json"))
	for row in routes:
		var path:=Crowd.Walk.new()
		path.double=row.side
		for point in row.p:path.curve.add_point(Vector2(point[0],point[1]))
		people.walks.append(path)
	people.scenes.streets(people)

func shore()->void:
	angles.build(people)
	var origins:Array=[]
	for cell in people.corners.values():origins.append_array(cell)
	for a in origins:
		verify(a.activity=="angler" and a.role=="angler" and not a.young,"Wrong actor")
		var q:Vector2=a.anchor
		if not people.scenes.check(people,a):
			print("Shore rejected ",q)
			continue
		people.scenes.prepare(people,a)
		var trip:Cast=angles.trips[a.uid]
		verify(not angles.reserved(people,a.xz) and people.passable(a.xz,a.y),"Spawn or player lane occupied")
		verify(people.scenes.room(people,Town.v2(trip.bag),a),"Case is in the pedestrian lane")
		for i in 15:
			var at:=trip.hole.lerp(trip.mark,i/14.)
			verify(angles.open_water(people,Town.v2(at),at.y),"Float crosses dry ground")
		if OS.is_stdout_verbose() or "--list" in OS.get_cmdline_user_args():print("Fisher ",a.uid," ",a.xz," -> ",trip.mark)
		fishers.append(a)
	verify(fishers.size()>=20,"Too few locations for fishing")
	for spot:Vector2 in [Vector2(389.,-151.),Vector2(477.,-110.),Vector2(406.,-54.),Vector2(-749.,243.),Vector2(678.,-42.)]:
		var found:=false
		for a in fishers:
			if a.xz.distance_to(spot)<10.:found=true
		verify(found,"Unoccupied platform near "+str(spot))
	var dry:=people.neighbour(Vector2(312.,295.),Vector2.LEFT,"angler",0,1,.1)
	verify(not angles.check(people,dry),"Fisher on the avenue")
	print("Checked ",fishers.size(),"/",origins.size()," fishing spots")

func sample(a,dt:float,d:float)->Kit:
	a.consider(dt)
	var style:Dictionary=a.pose(dt,w.cam.global_position,Vector2.INF,.0,d<70.)
	angles.draw(people,a,style,d,dt)
	var kit:Kit=angles.active[a.uid]
	angles.finish()
	return kit

func outing(a,winter:bool)->void:
	people.models.winter=1. if winter else .0
	var trip:Cast=angles.trips[a.uid]
	trip.clock=.0
	trip.index=0
	var seen:={}
	var old:=Vector3.INF
	var longest:=.0
	var max_bend:=.0
	var dips:=0
	var steps:=0
	var speed:=.0
	var peak_step:=""
	w.cam.global_position=Vector3(a.xz.x+1.5,a.y+1.6,a.xz.y-2.)
	while steps<7200 and (steps<2 or trip.clock>.017):
		var kit:=sample(a,1./60.,4.)
		steps+=1
		var how:=angles.activity(a)
		seen[how]=true
		verify(kit.rod.visible and not kit.far.visible and kit.crank.visible,"Missing near tackle")
		verify(a.anim.mode=="angler" and kit.tip.is_finite() and kit.bait.is_finite(),"Invalid pose")
		verify(kit.filament.visible and kit.line.get_surface_count()>=1,"Missing filament")
		if old!=Vector3.INF:
			var delta:=kit.bait.distance_to(old)
			if delta>speed:peak_step=how
			speed=maxf(delta,speed)
		old=kit.bait
		max_bend=maxf(max_bend,trip.bend)
		if how in ["drift","bite"]:
			verify(angles.open_water(people,Town.v2(kit.bait),trip.mark.y),"Float moved off water")
			longest=maxf(longest,kit.bait.distance_to(trip.bank))
			if kit.bait.y<trip.mark.y-.085:dips+=1
		if how=="caught":
			verify(kit.fish and kit.fish.visible and a.anim.care>.99,"Missed catch")
			verify(kit.mouth.distance_to(kit.bait)<.85,"Fish detached from hook")
		if winter:verify(kit.water.visible,"Ice hole is missing")
	verify(steps<7200 and seen.size()==7,"Incomplete cast")
	verify(max_bend>.211 and dips>4,"No tug or rod never bent")
	verify(longest<2.66 if winter else longest>5.33,"Wrong casting distance")
	verify(speed<.37,"Float jumps %.3f m at %s"%[speed,peak_step])
	var distant:=sample(a,.04,86.*86.)
	verify(distant.far.visible and not distant.rod.visible and not distant.filament.visible,"Lost rod at distance")
	trip.clock=.42
	a.react("wave",1.3,a.xz+a.facing,.71)
	sample(a,.04,3.)
	var t:=trip.clock
	sample(a,.04,3.)
	verify(t==trip.clock and a.anim.mode=="angler","Greeting lost rod or triggered a cast")
	a.held_for=.0
	a.greet_left=.0
	angles.finish()
	verify(angles.active.is_empty(),"Unused tackle survived visibility change")
	print("Winter " if winter else "Summer ",steps," frames. Peak float step %.3f m at %s, max bend %.3f m"%[speed,peak_step,max_bend])

func matrix()->void:
	# Several banks have a 1.06 m rail. Hoist the catch over it before
	# bringing it inward, and clear the railing on the way back out.
	var high:=.0
	var low:=INF
	var widest:=.0
	var variants:={}
	var species:={}
	var iterations:=0
	var order:=0
	for a in fishers:
		var trip:Cast=angles.trips[a.uid]
		var floor_at:=Vector3(a.xz.x,a.y+.006,a.xz.y)
		var frame:=Transform3D(Basis(Vector3.UP,a.look).scaled(Vector3.ONE*a.size),floor_at)
		var fwd:=frame.basis.z.normalized()
		a.kind=order%(people.models.variants-Figures.CHILDREN)
		order+=1
		variants[a.kind]=true
		species[trip.species]=true
		people.models.winter=float(order%2)
		w.cam.global_position=floor_at+Vector3(1.,1.5,-1.)
		var t:=.0
		for i in 4:t+=trip.duration[i]
		var old:=Vector3.INF
		for i in range(4,7):
			for j in 121:
				trip.clock=t+trip.duration[i]*(j/121.)
				var kit:=sample(a,.0,5.)
				iterations+=1
				var grip:Transform3D=frame*people.models.motion.rod_pose(a.kind,a.anim)
				var pivot:=grip*Vector3(.0,-.091,.055)
				var crank:=grip*Vector3(.072,-.091+.048*cos(trip.reel),.055+.048*sin(trip.reel))
				verify(kit.crank.position.distance_to(pivot)<.0002,"Reel failed to track rod")
				verify((kit.crank.transform*Vector3(-.072,.048,.0)).distance_to(crank)<.0002,"Crank rotation reversed")
				if not kit.fish or not kit.fish.visible:continue
				var point:=kit.fish.position
				var dist:float=fwd.dot(point-floor_at)
				high=maxf(high,point.y-floor_at.y)
				if old!=Vector3.INF:widest=maxf(widest,point.distance_to(old))
				old=point
				if dist>.87 and dist<1.38:
					low=minf(low,point.y-floor_at.y)
					verify(point.y-floor_at.y>1.17,"Catch hit the railing")
				if i==5:
					var height:=grip.basis.y.length()
					var hand:=floor_at+frame.basis.orthonormalized()*Vector3(.16,1.185,.43)*height
					var belly:Vector3=point-Vector3.UP*(Kit.Fish.DEPTH[trip.species]*trip.size)
					verify(hand.distance_to(belly)<.023,"Fish floating above palm")
			t+=trip.duration[i]
	angles.finish()
	verify(species.size()==3 and variants.size()>=17,"Too little variety in catches or bodies")
	verify(widest<.23,"Catch jumped %.3f m between adjacent samples"%widest)
	print("Hand and rail ",iterations," poses on ",variants.size()," adults. Lowest passing fish %.3f m, apex %.3f m"%[low,high])

func run()->void:
	terrain()
	shore()
	if not fishers.is_empty():
		outing(fishers.front(),false)
		outing(fishers.front(),true)
		matrix()
		for a in fishers:angles.draw(people,a,a.anim,4.,.03)
		verify(angles.active.size()==fishers.size(),"Tackle shared by two anglers")
		angles.reset()
		verify(angles.active.is_empty(),"Tackle survived teleport")
	stage.queue_free()
	await process_frame
	print("Anglers ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)

