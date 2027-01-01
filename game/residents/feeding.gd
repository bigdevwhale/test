extends RefCounted
## A small flock is tied to a place, not to a camera or a route. The handful in
## the feeder's palm, the loose grain and the birds all use the same positions.
const Pouch=preload("res://game/residents/grain_bag.gd")
const SITES:=[
	["Аллея Нефтяников",Vector2(288.271,293.983),.798,9,13,"nina",9],
	["Беседка на аллее",Vector2(27.648,580.097),1.498,2,10,"timur",7],
	["Дворец культуры",Vector2(71.086,810.208),-.461,19,3,"lida",10],
	["Сквер у кинотеатра",Vector2(149.485,805.863),-1.11,14,15,"timur",7],
	["Набережная",Vector2(592.548,100.537),2.64,17,7,"lena",7],
	["Парк Мэхэббэт",Vector2(1037.566,-4.226),2.16,21,9,"nina",8],
	["Сквер у загса",Vector2(433.474,143.589),-.614,6,6,"lida",8],
	["Двор на Осипенко",Vector2(14.954,45.514),2.916,4,0,"timur",6],
	["Торговая площадь",Vector2(432.897,851.654),-.16,10,8,"nina",10],
	["Сквер у мечети",Vector2(1019.769,-141.186),-1.62,2,13,"youth",7],
	["На Горького",Vector2(299.649,-206.706),.545,19,2,"lena",8],
	["Сквер на Тукая",Vector2(-29.3,741.1),-.825,9,2,"nina",6]]
const CAPACITY:=128
const HANDFUL:=9

class Pitch:
	var id:int
	var actor
	var center:Vector2
	var phase:=.0
	var amount:=1.
	var pause:=.0
	var number:=0
	var released:=0
	var next_coo:=1.7
	var flap:=.0
	var landed:=.0
	var index:=0
	var voice_cooldown:=.0
	var previous:=Vector3.INF

class Seed:
	var id:int
	var from:Vector3
	var to:Vector3
	var elapsed:=.0
	var duration:float
	var food
	var played:=false
	var basis:Basis

var birds:=preload("res://game/residents/pigeons.gd").new()
var packet:=Pouch.new()
var sites:Array[Pitch]=[]
var owners:Dictionary={}
var nearby:Array[int]=[]
var seeds:Array[Seed]=[]
var grain:MultiMesh
var tosses:=0
var served:=0
var in_hand:Pitch
var countdown:=.0
var player_aim:=Vector2.ZERO
var cooldown:=.0
var rng:=RandomNumberGenerator.new()

func build(p)->void:
	rng.seed=90748
	birds.build(p.player,p.models.root)
	for i in SITES.size():
		var row:Array=SITES[i]
		var site:=Pitch.new()
		site.center=row[1]
		site.id=birds.add(site.center,60731+83*i,row[6])
		if site.id<0:
			push_warning("No clear space for pigeons at "+str(row[0]))
			continue
		var face:=Vector2.from_angle(row[2])
		var a=p.neighbour(site.center-face*1.98,face,"feed",row[3],row[4],.15)
		a.voice=row[5]
		a.state=1
		a.job="grain"
		site.actor=a
		site.index=i
		owners[a.uid]=site
		sites.append(site)
	packet.build(p)
	var m:=SphereMesh.new()
	m.radius=.0094
	m.height=.028
	m.radial_segments=6
	m.rings=2
	var material:=StandardMaterial3D.new()
	material.albedo_color=Color("f7c064")
	material.roughness=.91
	m.material=material
	grain=MultiMesh.new()
	grain.transform_format=MultiMesh.TRANSFORM_3D
	grain.mesh=m
	grain.instance_count=CAPACITY
	grain.visible_instance_count=0
	var batch:=MultiMeshInstance3D.new()
	batch.name="Seeds"
	batch.multimesh=grain
	batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.models.root.add_child(batch)

func reset()->void:
	nearby.clear()
	birds.reset()
	packet.finish()
	seeds.clear()
	if grain:grain.visible_instance_count=0
	in_hand=null
	cooldown=.0
	for site in sites:
		var a=site.actor
		a.off=true
		a.clear_attention()
		site.pause=.0
		site.phase=.0
		site.amount=1.
		site.previous=Vector3.INF
		site.voice_cooldown=.0
		site.flap=.0

func open(p,night:float)->bool:
	return p.hour>=6.75 and p.hour<20.25 and night<.69 and p.models.rain<.22

func tick(p,dt:float,point:Vector2,night:float)->void:
	nearby.clear()
	cooldown=maxf(.0,cooldown-dt)
	var welcome:=open(p,night)
	for site in sites:
		var a=site.actor
		var d:=point.distance_squared_to(site.center)
		if d>64.*64.:
			if not a.off:
				a.off=true
				a.clear_attention()
			continue
		if p.fresh or p.preview_schedule or d>55.*55. or p.check_behind and p.reconsider(a,null,point):
			if a.off and welcome and not p.near_vehicle(a) and p.road_origin.distance_squared_to(a.xz)>.8:
				a.off=false
				a.y=p.height(a.xz)
				site.phase=.247*a.beat
				site.released=0
				site.previous=Vector3.INF
				site.next_coo=1.3+1.6*a.energy
			elif not welcome and not a.off:
				a.off=true
				a.clear_attention()
		if a.off:continue
		a.consider(dt)
		p.nearby_idlers.append(a)
		if d<42.*42.:nearby.append(site.id)
		if d<23.*23.:p.visible_people.append(a)
		site.voice_cooldown=maxf(.0,site.voice_cooldown-dt)
		var watching:bool=a.greet_left>.0 or a.aware>.12 or a.heard>.2
		site.amount=move_toward(site.amount,.0 if watching else 1.,dt*2.85)
		if not watching and site.amount>.95:
			if site.pause>.0:site.pause-=dt
			else:
				var previous:=site.phase
				site.phase+=dt/(3.1+.47*a.energy)
				if previous<.78 and site.phase>=.78:
					site.pause=rng.randf_range(1.94,5.17)
				if site.phase>=1.:
					site.phase-=1.
					site.number+=1
					site.released=0

func pose(p,a,style:Dictionary)->void:
	var site:Pitch=owners[a.uid]
	packet.pose(p,a,style,site.phase,site.amount,site.number)
	style.reply_time=a.wave_time
	if site.pause>.0:
		# Follow one bird, then another, while waiting to take more grain.
		var group=birds.groups[site.id]
		if not group.birds.is_empty():
			var bird=group.birds[(site.number+floori(a.age*.542))%group.birds.size()]
			var offset:Vector2=bird.xz-a.xz
			var turn:=wrapf(atan2(offset.x,offset.y)-a.look,-PI,PI)
			style.gaze=lerpf(float(style.gaze),clampf(turn,-.71,.71),site.amount*.48)

func draw(p,a,style:Dictionary,distance_squared:float)->void:
	var at:=packet.draw(p,a,style,distance_squared)
	var site:Pitch=owners[a.uid]
	var release:=clampf((site.phase-Pouch.OPEN)/(Pouch.EMPTY-Pouch.OPEN),.0,1.)
	var count:=floori(smoothstep(.0,1.,release)*HANDFUL+.5)
	var flock=birds.groups[site.id]
	if count>site.released and site.amount>.92 and site.phase<Pouch.EMPTY+.096:
		if flock.visible and distance_squared<19.*19.:
			var end:Vector2=site.center+a.facing.rotated(1.6)*sin(2.39*site.number+a.uid*1.63)*.516
			for i in range(site.released,count):
				var t:=float(i+1-site.released)/float(count-site.released)
				var hand:=site.previous.lerp(at,t) if site.previous.is_finite() else at
				kernel(p,site,hand,end,.685)
		site.released=count
	site.previous=at

func kernel(p,site:Pitch,origin:Vector3,aim:Vector2,spread:float)->void:
	if seeds.size()>=CAPACITY:return
	var q:=aim+Vector2.from_angle(rng.randf_range(.0,TAU))*sqrt(rng.randf())*spread
	var seedling:=Seed.new()
	seedling.id=site.id
	seedling.from=origin
	seedling.to=Vector3(q.x,birds.visible_ground(p,q)+.012,q.y)
	seedling.duration=rng.randf_range(.516,.717)+.033*origin.distance_to(seedling.to)
	seedling.basis=Basis(Vector3.UP,rng.randf_range(.0,TAU))*Basis(Vector3.RIGHT,rng.randf_range(1.24,1.58))
	seeds.append(seedling)

func pick(p,cam:Vector3,dir:Vector3,actor=null)->Pitch:
	if nearby.is_empty():return null
	if actor and owners.has(actor.uid):
		var site:Pitch=owners[actor.uid]
		if birds.groups[site.id].visible:return site
	# Point anywhere inside the flock, including a gap between two birds.
	if dir.y>-.036:return null
	for id in nearby:
		var group=birds.groups[id]
		if not group.visible or group.birds.is_empty():continue
		var floor_y:float=birds.visible_ground(p,group.center)+.149
		var offset:=Vector3(group.center.x,floor_y,group.center.y)-cam
		if offset.length_squared()>35.:continue
		var hit:=cam+dir*clampf(offset.dot(dir),.1,5.7)
		var close:=absf(hit.y-floor_y)<.5 and Vector2(hit.x,hit.z).distance_squared_to(group.center)<2.06
		if not close:
			for bird in group.birds:
				if not bird.airborne and hit.distance_squared_to(bird.position)<.49:
					close=true
					break
		if close and p.social.clear_path(cam,offset+cam):return sites[id]
	return null

func offer(p,site:Pitch,eye:Vector3,dir:Vector3)->void:
	if cooldown>.0:return
	var a=site.actor
	if a.off:return
	var q:=Vector2(eye.x,eye.z)
	var front:Vector2=Vector2(dir.x,dir.z).normalized()
	var y:float=birds.visible_ground(p,site.center)
	var at:=q+front*clampf((y-eye.y)/minf(-.125,dir.y),.5,5.2)
	player_aim=site.center+(at-site.center).limit_length(.86) if dir.y<-.29 else site.center
	var first:=site.voice_cooldown<=.0
	var wait:=.0
	if first:
		p.social.say(a,"seeds",true)
		if p.social.pending_line=="seeds":wait=p.social.speaking_now
		a.greet_count+=1
		a.seen_at=p.local_seconds
		p.social.interactions+=1
		site.voice_cooldown=13.+wait
	a.react("nod",1.56+wait if first else 1.07,q,.0)
	a.aware=1.69+wait if first else .86
	in_hand=site
	countdown=.71+wait if first else .14
	cooldown=2.42+wait if first else 1.34

func cancel()->void:
	in_hand=null
	cooldown=.0

func airborne(p,dt:float,audible:bool)->void:
	if in_hand:
		countdown-=dt
		if countdown<=.0:
			var cam:Camera3D=p.player.cam
			var q:=Vector2(cam.global_position.x,cam.global_position.z)
			if birds.groups[in_hand.id].visible and q.distance_squared_to(player_aim)<7.3*7.3:
				var front:=q.direction_to(player_aim)
				var throw_pos:=cam.global_position+Vector3(.384*front.x,-.581,.384*front.y)+cam.global_basis.x*.143
				tosses+=1
				for _i in HANDFUL:kernel(p,in_hand,throw_pos,player_aim,.556)
			in_hand=null
	var used:=0
	for i in range(seeds.size()-1,-1,-1):
		var grainlet:=seeds[i]
		var group=birds.groups[grainlet.id]
		if not group.visible:
			seeds.remove_at(i)
			continue
		grainlet.elapsed+=dt
		var t:=grainlet.elapsed
		var span:=grainlet.duration
		# The loose surface can settle under old kernels while the user
		# changes seasons, or when a nearby terrain page changes detail.
		grainlet.to.y=birds.visible_ground(p,Vector2(grainlet.to.x,grainlet.to.z))+.012
		var point:=grainlet.from.lerp(grainlet.to,minf(t/span,1.))
		if t<span:
			point.y+=4.905*t*(span-t)
		else:
			if not grainlet.played:
				grainlet.played=true
				var target:=Vector2(point.x,point.z)
				if not birds.feed(grainlet.id,target,1):
					seeds.remove_at(i)
					continue
				grainlet.food=group.feed.back()
				served+=1
				var site:=sites[grainlet.id]
				if audible and site.landed<=.0:
					p.social.street.hit("grain1",point,-9.6,rng.randf_range(.93,1.16))
					site.landed=.51
			elif not group.feed.has(grainlet.food):
				seeds.remove_at(i)
				continue
			var bounce:=t-span
			if bounce<.146:point.y+=4.905*bounce*(.146-bounce)
		grain.set_instance_transform(used,Transform3D(grainlet.basis,point))
		used+=1
	if grain.visible_instance_count!=used:grain.visible_instance_count=used

func finish(p,dt:float,cam:Vector3,bell:bool)->void:
	packet.finish()
	birds.tick(p,dt,cam,bell,nearby)
	var audible:bool=p.social.allowed() and dt>.0
	if in_hand and (not p.social.allowed() or p.road_user or p.player.outing.mode!=""):cancel()
	for id in nearby:
		var site:=sites[id]
		var group=birds.groups[id]
		if not group.visible or group.birds.is_empty():continue
		site.landed=maxf(.0,site.landed-dt)
		site.flap=maxf(.0,site.flap-dt)
		site.next_coo-=dt
		if not audible:continue
		if group.last_launch<dt+.001 and site.flap<=.0:
			p.social.street.hit("flapping1",group.birds[0].position,-5.7,rng.randf_range(.89,1.128))
			site.flap=2.7
			site.next_coo=4.2
		elif site.next_coo<=.0:
			var bird=group.birds[rng.randi_range(0,group.birds.size()-1)]
			if not bird.airborne and cam.distance_squared_to(bird.position)<181.:
				p.social.street.hit("coos"+str(rng.randi_range(1,3)),bird.position,-8.25,rng.randf_range(.92,1.12))
			site.next_coo=rng.randf_range(5.41,12.37)
	if in_hand or not seeds.is_empty():airborne(p,dt,audible)
	else:grain.visible_instance_count=0
