extends SceneTree
## --headless --script res://tests/market.gd
## Loads the real hills, footways, rig and outfits. A few matching collision
## shapes stand in for the large city meshes.
const Crowd=preload("res://game/people.gd")
const Figures=preload("res://game/citizens.gd")
const Market=preload("res://game/residents/market.gd")
const Fittings=preload("res://game/civic.gd")
const Trade=Market.Trade
var stage:=Node3D.new()
var world:=World.new()
var town:=Town.new()
var w:=Walker.new()
var flora:=Flora.new()
var p:=Crowd.new()
var market:=p.market
var checks:=0
var failures:=0
var closest:=INF
var biggest_step:=.0
var worst_grip:=.0
var in_air:={}
var drift:=.0
var grip_at:=""
var touches:=0
var tasters:={}
var counts:={}
var positions:={}
var dialog:={}
var times:={}

func _initialize()->void:
	call_deferred("run")

func verify(success:bool,what:String)->void:
	checks+=1
	if success:return
	if failures<12:push_error(what)
	failures+=1

func terrain()->void:
	root.add_child(stage)
	for node in [world,town,w,flora,p.pets.root,p.social.overlay,p.social.speech,p.social.pet_sound,
			p.buskers.music.voice,p.buskers.shell,p.feeding.birds.rig.root]:
		stage.add_child(node)
	w.set_process(false)
	w.set_physics_process(false)
	world.d=JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	world.city=JSON.parse_string(FileAccess.get_file_as_string("res://data/city.json"))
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
	var shapes:=Fittings.new(town)
	var bazaar:=Transform3D(Basis(Vector3.UP,.82559),Vector3(452.419,2.53,853.138))
	shapes.rect(bazaar,50.932,23.54)
	var f:=bazaar.translated_local(Vector3(0,0,11.771))
	town.add_deck(f.translated_local(Vector3(0,.0,1.6985)),51.26,3.437,2.711)
	for j in 8:shapes.obstacle(f*Vector3((2*j-7.5)*3.147-1.572,.083,3.576),.082,6)
	for j in 4:
		for k in 9:
			if (k==4 and j!=2) or (k==0 and j==0) or (k==8 and j==3):continue
			var kiosk:=f.translated_local(Vector3(-22.74+5.364*k+.31*(j%2),.0,-38.7-12.148*j))
			if j%2:kiosk=kiosk.rotated_local(Vector3.UP,PI)
			kiosk.origin.y=world.ground(kiosk.origin.x,kiosk.origin.z)
			shapes.rect(kiosk.translated_local(Vector3(0,.0,-.157)),4.821,3.98)
	for j in 5:
		var side:=Vector2(cos(.7608),sin(.7608))
		var q:=Vector2(-506.13,254.98)+side*1152.+Vector2(-side.y,side.x)*(-173.6-j*4.7)
		var stall:=Transform3D(Basis(Vector3.UP,PI*.5-.7608),town.gy(q.x,q.y))
		shapes.rect(stall,2.9,1.3)
		for x:float in [-1.35,1.35]:
			for z:float in [-.95,.95]:shapes.obstacle(stall*Vector3(x,.0,z),.02,6)
	shapes.rect(Transform3D(Basis(Vector3.UP,1.037),town.gy(22.84,-223.18)),1.476,.78)
	var cars:Array=JSON.parse_string(FileAccess.get_file_as_string("res://data/transport.json")).parked
	for car in cars:
		var q:=Vector2(car[0],car[1])
		if q.distance_squared_to(Vector2(448.,924.))>14400.:continue
		shapes.rect(Transform3D(Basis(Vector3.UP,atan2(car[2],car[3])),town.gy(q.x,q.y)),1.8,4.6)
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
	verify(m.motion.setup(skin,m.variants,m.seasons,walk,stand,sit,m.heights,shared),"No market hand rig")

func invite()->void:
	market.build(p)
	verify(market.stalls.size()==10,"Expected the ten open stalls")
	verify(market.kind(0).is_empty() and market.site(0)==-1 and not market.dialogue(0),"Unknown id leaked")
	for t in market.stalls:
		print("%d %s at %s faces %s, route %.2fm"%[t.id,t.kind,t.pos,t.face,t.length])
		for r in t.people:
			var a=r.a
			verify(market.kind(a.uid)==t.kind and market.site(a.uid)==t.id,"Inconsistent group identity")
			verify(a.voice=={"fruit":["timur","nina"],"honey":["nina","timur"],"flowers":["lida","timur"],
				"cotton":["lena","anna"]}[t.kind][0 if r==t.seller else 1],"Wrong dialogue partner")
			a.state=1 if p.roomy(a) else -1
			verify(a.state==1,"Centre inaccessible at %d"%t.id)
			if a.state==1:p.scenes.prepare(p,a)
			positions[a.uid]=a.xz
		for j in 224:
			var q:Vector2=t.trail.sample_baked(t.length*j/223.)
			var free:=p.passable(q,p.height(q))
			var road:=p.scenes.covers(p.scenes.roads,q)
			var path:=p.scenes.covers(p.scenes.paths,q)
			if not free or path or road:
				print("  Blocked ",t.id," #",j," ",q," push ",not free," foot ",path," road ",road)
				verify(false,"Route not on clear paving")
				break

func attendance(hour:float,rain:float,winter:float)->int:
	p.hour=hour
	p.models.rain=rain
	p.models.winter=winter
	p.fresh=true
	var n:=0
	for t in market.stalls:
		var on:=false
		for r in t.people:
			r.a.off=not market.present(p,r.a,1.,.0)
			if r==t.seller:on=not r.a.off
			verify(on!=r.a.off,"Part of a party vanished")
		if on:n+=1
	market.finish()
	return n

func hours()->void:
	verify(attendance(3.,.0,.0)==0,"Market open at 3 a.m.")
	verify(attendance(8.,.0,.0)==6,"Unexpected early trade")
	verify(attendance(8.7,.0,.0)==8,"Honey stall did not open")
	verify(attendance(19.2,.0,.0)==2,"Evening close")
	verify(attendance(21.,.0,.0)==1,"Only candy expected at 21:00")
	verify(attendance(21.,.5,.0)==0,"Rain did not stop the cotton candy")
	verify(attendance(21.,.0,1.)==0,"Cotton candy in the snow")
	verify(attendance(12.,.0,.0)==market.stalls.size(),"Daytime access")
	p.fresh=false
	p.check_behind=true
	p.hour=2.
	var t:=market.stalls[0]
	p.road_origin=t.spot(-3.,.0)
	p.view=p.road_origin.direction_to(t.pos)
	verify(market.present(p,t.seller.a,1.,.0),"Party vanished in front of camera")
	market.finish()
	p.road_origin=t.spot(-12.,.0)
	p.view=t.pos.direction_to(p.road_origin)
	verify(not market.present(p,t.seller.a,1.,.0),"Party never closed behind observer")
	market.finish()
	p.road_origin=Vector2(70,80)
	attendance(12.,.0,.0)
	p.fresh=false
	p.check_behind=false

func bite(r,m,layer:int)->void:
	# Project the lip and nose through the same head pivot used by the skin.
	# At each bite the edge should be at the mouth, with the upper part of
	# the cone below the eye line. Ignore the fraction spent lifting it.
	if r.since<5.4 or r.portion<.16 or r.eating<.99:return
	var part:=fposmod((r.since-4.9)/3.41,1.)
	if part<.39 or part>.522:return
	var a=r.a
	var person:int=a.kind+layer*p.models.variants
	var rows:int=m.walk_samples+m.stand_samples+m.sit_samples+4
	var c:Color=m.source.get_pixel(0,(person+1)*rows-1)
	var pivot:=Vector3(c.r,c.g,c.b)
	var aim:Color=m.states.get_pixel(1,m.row)
	var rotation:=Basis(Vector3.UP,aim.r*.836)*Basis(Vector3.RIGHT,-aim.g*.895)
	var stature:float=p.models.heights[a.kind]/1.748
	var lip:Vector3=pivot+rotation*(Vector3(.0,1.554,.149)*stature-pivot)
	var nose:=lip+rotation*Vector3(.0,.038,.015)*stature
	var eyes:=lip+rotation*Vector3(.0,.075,-.014)*stature
	var size:=sqrt(float(r.portion))
	var center:Vector3=Trade._contact(r,true)+r.carrying.basis.y*(Trade._offset("cotton").y+Trade._floss(size))
	var mouth:Vector3=r.person*m.carried(4,lip)
	var tip:Vector3=r.person*m.carried(4,nose)
	var brow:Vector3=r.person*m.carried(4,eyes)
	verify(mouth.distance_to(center)<.194*size,"Candy too far from mouth")
	verify(tip.y-center.y>.117*size and brow.y-center.y>.15*size,"Cone overlaps upper face")
	tasters[a.kind]=true

func gesture(t,layer:int,dt:float)->void:
	var m:=p.models
	m.motion.begin()
	var eye:=town.gy(t.pos.x,t.pos.y)+Vector3.UP*1.6
	for r in t.people:
		var a=r.a
		var b=a.other
		var interest:Vector2=b.xz if b else Vector2.INF
		var style:Dictionary=a.pose(dt,eye,interest,.0,true)
		market.draw(p,a,style,4.,dt)
		var data:=Color(fposmod(a.phase,1.),a.kind*16+a.dye+512*layer,a.pace,.0)
		m.motion.draw(m,data,r.person,a.kind,a.dye,layer,a.uid,style,false,true)
		if t.kind=="cotton" and r!=t.seller:bite(r,m.motion,layer)
		verify(r.person.is_finite() and style.has("chest"),"Trade animation not evaluated")
		if style.has("trade_r"):verify(style.contact_r.is_finite(),"Invalid palm R")
		if style.has("trade_l"):verify(style.contact_l.is_finite(),"Invalid palm L")
	if t.time>=Trade.READY and t.time<=Trade.GIVEN and not t.inspected:
		var offset:Vector3=t.product.basis*Trade._offset(t.kind)
		var seller:=Trade._contact(t.seller,false)-offset
		var recipient:=Trade._contact(t.front(),true)+offset
		var gap:=seller.distance_to(recipient)
		if gap>worst_grip:
			worst_grip=gap
			grip_at="pitch %d outfit %d u %.3f b=%s"%[t.id,layer,t.time,t.front().a.kind]
		touches+=1

func step(dt:float,index:int)->void:
	p.local_seconds+=dt
	for t in market.stalls:
		for r in t.people:
			var a=r.a
			a.consider(dt)
			market.update(p,a,dt)
			var dist:float=a.xz.distance_to(positions[a.uid])
			biggest_step=maxf(biggest_step,dist)
			verify(dist<=dt*1.46+.0005,"Excessive step or teleport at %d"%t.id)
			positions[a.uid]=a.xz
			if index%29==0:
				verify(p.passable(a.xz,a.y),"Outside route %d"%t.id)
				verify(absf(p.height(a.xz)-a.y)<.003,"Floating shoe")
		for i in t.people.size():
			var a=t.people[i].a
			for j in i:
				var b=t.people[j].a
				closest=minf(closest,a.xz.distance_to(b.xz))
		if market.dialogue(t.seller.a.uid):
			verify(t.seller.a.other==t.front().a,"Conversation with wrong customer")
			verify((1.-t.time)*t.duration>4.5,"Exchange cut short")
			dialog[t.id]=true
		if t.time>=Trade.READY and t.time<=Trade.GIVEN and not t.inspected:
			for layer in 3:gesture(t,layer,dt)
		elif index%13==0:gesture(t,index%3,dt)
		if t.completed>counts.get(t.id,0):
			counts[t.id]=t.completed
			if not times.has(t.id):times[t.id]=p.local_seconds
	market.finish()
	for t in market.stalls:
		if t.inspected or t.time<Trade.READY or t.time>Trade.GIVEN:
			in_air.erase(t.id)
			continue
		var owner=t.seller if t.time<Trade.CHANGE else t.front()
		var key:=t.kind+str(t.id%3) if t.kind=="fruit" else t.kind
		var held:MeshInstance3D=owner.gear[key]
		verify(held.visible and held.transform.is_finite(),"Missing purchase during transfer")
		if in_air.has(t.id):drift=maxf(drift,held.position.distance_to(in_air[t.id]))
		in_air[t.id]=held.position

func nearby(t,steps:int)->void:
	for tick in steps:
		p.local_seconds+=1./30.
		p.nearby_idlers.clear()
		p.visible_people.clear()
		p.stay(1./30.,p.road_origin,1.,.0)
		market.finish()
		verify(p.nearby_idlers.size()==t.people.size(),"A buyer blinked out during a live transaction")
		for r in t.people:
			verify(not r.a.off and r.a.xz.distance_to(p.road_origin)>.685,"Party walked into the player")

func interruptions()->void:
	var t:=market.stalls[0]
	p.idlers.clear()
	for r in t.people:p.idlers.append(r.a)
	p.road_origin=t.spot(-4.4,.51)
	for tick in 1390:
		nearby(t,1)
		if t.time>Trade.CHANGE and t.time<Trade.GIVEN:break
	var before:=t.time
	var client:=t.front()
	var serving:=client.since
	verify(before>Trade.CHANGE and before<Trade.GIVEN,"No handover to interrupt")
	t.seller.a.react("nod",1.76,p.road_origin,1.457)
	client.a.react("nod",1.625,p.road_origin,1.12)
	nearby(t,30)
	verify(t.time==before and serving==client.since,"Item advanced through a frozen handoff")
	p.road_origin=t.trail.sample_baked(2.42)
	nearby(t,196)
	var wait:=client.along
	verify(wait+t.length<1.83,"Did not wait for pedestrian to clear the exit")
	p.road_origin=t.spot(-4.4,.51)
	nearby(t,75)
	verify(client.along-wait>1.13,"Queue failed to resume")
	var last:Vector2=client.a.xz
	market.reset()
	p.fresh=true
	nearby(t,1)
	verify(last.distance_to(client.a.xz)<.05,"Reset teleported a customer to a different anchor")

func centre()->void:
	# Several nearby stalls share a square. Camera at the map marker for
	# Trading Rows. Drive their actual attendance, update and visibility loops.
	p.road_origin=Vector2(417.91,824.02)
	p.idlers.clear()
	var before:=[]
	for t in market.stalls:
		if t.kind!="fruit":continue
		before.append(t.completed)
		for r in t.people:p.idlers.append(r.a)
	p.fresh=true
	for i in 720:
		var dt:=.047+.017*sin(i*1.36)
		p.local_seconds+=dt
		p.visible_people.clear()
		p.nearby_idlers.clear()
		p.stay(dt,p.road_origin,1.,.0)
		market.finish()
		var seen:=p.nearby_idlers
		for j in seen.size():
			for k in j:
				closest=minf(closest,seen[j].xz.distance_to(seen[k].xz))
		verify(seen.size()==p.idlers.size(),"An entire stall disappeared on a clear day")
	for j in before.size():verify(market.stalls[j].completed>before[j],"Shared aisle stalled")
	p.scenes.blockers.clear()
	var blocked:=market.stalls[0]
	var q:Vector2=blocked.trail.sample_baked(2.81)
	p.scenes.register(p.scenes.roads,q,q+Vector2.RIGHT,.36,[q,q+Vector2.RIGHT,.1296])
	blocked.state=0
	verify(not market.check(p,blocked.seller.a),"Rejected route moved into live traffic")

func run()->void:
	terrain()
	figures()
	invite()
	hours()
	for j in 2400:step(1./24.,j)
	for t in market.stalls:
		print(t.id," ",t.kind,": ",t.completed," sales, first in ",times.get(t.id,-1.),"s")
		verify(t.completed>=t.line.size(),"Line stalled at %d"%t.id)
		verify(dialog.has(t.id),"Missing trade cue")
		for r in t.line:verify(r.visits>0,"Customer left out")
	verify(tasters.size()==3,"Each candy customer should get a turn")
	print("Sugar tried by ",tasters.keys())
	print("Touches ",touches,", worst separation %.1fmm, "%(worst_grip*1000.),grip_at)
	interruptions()
	centre()
	print("Order displacement across grips %.3fmm"%(drift*1000.))
	verify(drift<.003,"Order popped between palms")
	print("Nearest neighbours %.3fm, largest step %.3fm"%[closest,biggest_step])
	verify(touches>280 and worst_grip<.026,"Inaccurate handover")
	verify(closest>.779,"Shoulder clash in line")
	market.reset()
	verify(market.stock.shown.is_empty(),"Visible props after disabling crowd")
	p.release()
	stage.queue_free()
	await process_frame
	print("Market ",checks," checks, ",failures," failures.")
	quit(1 if failures>0 else 0)
