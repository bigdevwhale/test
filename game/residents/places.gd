extends RefCounted
## Neighbours have a destination off the main footway. Build the invitations
## cheaply, then check the exact floor, walls and sight lines on first visit.
const Life=preload("res://game/residents/routine.gd")
const Person=preload("res://game/residents/person.gd")
const Skate=preload("res://game/residents/skating.gd")
const Ball=preload("res://game/residents/ball.gd")
const WALK_CLEARANCE:=1.23
const PARK:=[
	["play",20.328,-226.988,11.3,-226.0],["exercise",65.4,-303.,70.2,-303.],
	["photo",5.875,-208.125,3.4,-206.],["selfie",43.625,-266.375,39.,-267.],
	["play",69.3,-311.3,61.,-315.],["talk",108.,-237.,99.,-232.],
	["play",18.,65.,15.,64.],["exercise",29.,57.,32.,53.],
	["photo",100.875,819.125,106.4,830.1],["selfie",125.,842.,106.4,830.1],
	["talk",79.,816.,88.,813.],["selfie",294.07,296.66,364.,235.],
	["exercise",313.,287.,364.,235.],["photo",353.875,249.875,365.,235.],
	["photo",589.,82.,588.,90.],["play",641.,139.,642.,137.],
	["talk",614.,109.,612.,112.],["photo",625.,82.,620.,65.],
	["exercise",516.,-133.,505.,-141.],["selfie",389.,-159.,395.,-142.],
	["photo",421.,-300.,405.,-170.],["photo",261.875,-207.875,263.,-209.],
	["photo",251.,-122.,236.,-117.],["selfie",1032.,5.,1018.,1.],
	["photo",888.,18.,888.,14.],["exercise",-540.,43.,-524.,35.],
	["photo",-75.,694.,-75.,696.],["photo",-618.,-241.,-615.,-241.],
	["talk",132.,445.,155.,450.],["photo",676.125,-53.375,669.,-48.],
	["photo",551.,346.,546.,338.],["selfie",404.625,-195.375,421.,-302.]]
var surfaces:=preload("res://game/residents/walkways.gd").new()
var rng:=RandomNumberGenerator.new()
var blockers:={}
var fields:={}
var games:=0
var roads:={}
var paths:={}
var considered:=0
var accepted:=0

const BLOCK:=20.

func register(area:Dictionary,a:Vector2,b:Vector2,width:float,value)->void:
	var lo:=Vector2i(((a.min(b)-Vector2.ONE*width)/BLOCK).floor())
	var hi:=Vector2i(((a.max(b)+Vector2.ONE*width)/BLOCK).floor())
	for x in range(lo.x,hi.x+1):
		for z in range(lo.y,hi.y+1):
			area.get_or_add(Vector2i(x,z),[]).append(value)

func streets(p)->void:
	for street:Dictionary in p.player.world.city.streets:
		var r:float=street.w*.5
		for i in range(1,street.p.size()):
			var a:=Vector2(street.p[i-1][0],street.p[i-1][1])
			var b:=Vector2(street.p[i][0],street.p[i][1])
			register(roads,a,b,r,[a,b,r*r])
	for path in p.walks:
		var r:float=WALK_CLEARANCE if path.double else .94
		# Curves are linear. Store only changes in direction from the source,
		# with the true last point so a hairpin cannot skip a shared block.
		for i in range(1,path.curve.point_count):
			var a:Vector2=path.curve.get_point_position(i-1)
			var b:Vector2=path.curve.get_point_position(i)
			register(paths,a,b,r,[a,b,r*r])

func covers(area:Dictionary,q:Vector2)->bool:
	for row:Array in area.get(Vector2i((q/BLOCK).floor()),[]):
		var check:=Geometry2D.get_closest_point_to_segment(q,row[0],row[1])
		if check.distance_squared_to(q)<row[2]:return true
	return false

func build(p)->void:
	surfaces.load_sites()
	streets(p)
	rng.seed=417364
	for a:Array in p.player.town.streets.network.stops:
		var pos:=Vector2(a[0],a[1])
		var front:=Vector2(a[3],-a[2]).normalized()
		var faces:={}
		var dyes:={}
		for i in (3 if a[5] else 2):
			var q:Vector2=pos+front*(.59+.14*i)+front.orthogonal()*([-1.66,.25,1.67][i])
			# Keep people waiting together recognisably different. Several
			# variants share the same haircut and coat at walking distance.
			var kind:int=p.adult(rng)
			var dye:=ink()
			var count:int=p.models.variants-p.models.CHILDREN
			for turn in count:
				var profile:int={17:5,18:6,19:7,20:8,21:10,11:0,16:1}.get(kind,kind)
				if not faces.has(profile):
					faces[profile]=true
					break
				kind=(kind+7)%count
			while dyes.has(dye):dye=(dye+5)%16
			dyes[dye]=true
			var citizen=p.neighbour(q,front.rotated(.188*i-.11),"wait",kind,dye,[.065,.421,.778][i])
			citizen.shelter=a[5]
			citizen.target_place=q+front*6.-front.orthogonal()*8.
	var yards:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/yards.json"))
	var invites:={}
	for a:Array in yards.items:
		if a[0] not in ["playset","sandbox","swing","workout","carousel","slide","gazebo","seesaw"]:continue
		var how:="exercise" if a[0]=="workout" else ("talk" if a[0]=="gazebo" else "play")
		var key:=str(a[6])+how
		if invites.has(key):continue
		invites[key]=true
		var target:=Vector2(a[1],a[2])
		var dir:=Vector2.from_angle(a[3]+PI*.5)
		var origin:=target+dir*maxf(2.4,float(a[5])*.52+1.33)
		place(p,how,origin,target,rng.randf_range(.04,.77))
	for a:Array in PARK:
		place(p,a[0],Vector2(a[1],a[2]),Vector2(a[3],a[4]),rng.randf_range(.025,.328))
	# Anchors at shop entrances use the actual pavement and wall points.
	var shops:Array=JSON.parse_string(FileAccess.get_file_as_string("res://data/places.json"))
	var taken:={}
	for a:Array in shops:
		if a.size()<5:continue
		var pos:=Vector2(a[1],a[2])
		var dir:=Vector2(a[3],a[4]).direction_to(pos)
		var key:=Vector2i((pos/37.).floor())
		if taken.has(key) or dir.length_squared()<.86 or rng.randf()>.72:continue
		taken[key]=true
		place(p,["bag","call","talk","cup","phone"][rng.randi_range(0,4)],pos+dir*1.03,pos+dir*4.8,rng.randf_range(.09,.9))

	# Catch a game of football at the school grounds, the sports court by
	# Osipenko, in the park, and in a rotating selection of larger yards.
	for site in [Vector2(-17.5,867.1),Vector2(11.925,55.65),Vector2(172.,181.),Vector2(256.,254.),
			Vector2(56.,-299.),Vector2(93.,-229.),Vector2(631.,132.),Vector2(-504.,35.),
			Vector2(1038.,13.),Vector2(381.,432.),Vector2(-668.,731.)]:
		invite(p,site,.071)
	var claimed:={}
	for a:Array in yards.items:
		if a[0]!="playset" or claimed.has(a[6]):continue
		claimed[a[6]]=true
		if rng.randf()>.35:continue
		var candidate:Vector2=Vector2(a[1],a[2])+Vector2.from_angle(a[3]+PI*.5)*(4.75+a[5]*.5)
		invite(p,candidate,rng.randf_range(.15,.64))
	Skate.invite(p)

func invite(p,at:Vector2,priority:float)->void:
	var direction:=Vector2.from_angle(rng.randf()*TAU)
	var a=p.neighbour(at-direction*2.35,direction,"ball",Life.ensemble(p,Person.ATHLETES,rng),ink(),priority)
	var b=p.neighbour(at+direction*2.35,-direction,"ball",p.child(rng),ink(),priority,true,a)
	a.ball=Ball.new()
	b.ball=a.ball

func field_clear(p,a,q:Vector2,dir:Vector2,half:float)->bool:
	var y:float=p.height(q)
	# The margins also cover feet and a pair of small cones.
	var n:=ceili((half*2.+1.06)/.41)
	for i in n+1:
		var center:=q+dir*lerpf(-half-.53,half+.53,float(i)/n)
		if covers(paths,center) or covers(roads,center) or reserved(center,a):return false
		var h:float=p.height(center)
		if absf(h-y)>.115:return false
		for side in [.0,.38,-.38,.75,-.75]:
			var test:Vector2=center+dir.orthogonal()*side
			if not p.passable(test,h) or absf(p.height(test)-h)>.067:return false
			if side!=.0 and (covers(paths,test) or covers(roads,test)):return false
	return true

func court(p,who)->bool:
	var a=who if who.joint_order==0 else who.other
	var b=a.other
	if a.court_ready:return true
	var mid:Vector2=a.anchor.lerp(b.anchor,.5)
	if not p.models.motion.enabled or p.models.motion.kick_samples<=0:return false
	var original:Vector2=a.anchor.direction_to(b.anchor)
	for i in 19:
		var q:=mid+Vector2.from_angle(a.energy*TAU+2.399963*i)*(sqrt(float(i))*1.84)
		var heading:=original.rotated(1.91*i)
		var half:=2.04+.76*fposmod(i*.618+a.beat,1.)
		if covers(paths,q) or covers(roads,q) or not field_clear(p,a,q,heading,half):continue
		for person in [a,b]:
			var sign_:=1. if person==a else -1.
			person.anchor=q-heading*half*sign_
			person.entrance=person.anchor
			person.xz=person.anchor
			person.y=p.height(person.xz)
			person.facing=heading*sign_
			person.home=atan2(person.facing.x,person.facing.y)
			person.look=person.home
			person.court_ready=true
		for j in 8:
			var center:Vector2=a.xz.lerp(b.xz,j/7.)
			fields.get_or_add(_cell(center),[]).append([center,a])
		games+=1
		return true
	return false

func ink()->int:
	return rng.randi_range(0,15)

func place(p,how:String,origin:Vector2,target:Vector2,priority:float)->void:
	var dir:=origin.direction_to(target)
	if dir.length_squared()<.81:dir=Vector2.RIGHT
	var cast:Array=Person.ADULTS
	if how=="play":cast=Person.PARENTS
	elif how=="exercise":cast=Person.ATHLETES
	elif how in ["photo","selfie"]:cast=Person.ACTIVE
	var a=p.neighbour(origin,dir,how,Life.ensemble(p,cast,rng),ink(),priority)
	a.target_place=target
	if how=="selfie" and origin.distance_squared_to(Life.ENTRANCE)<25.:a.clock=3.97
	if how not in ["play","talk"]:return
	var play:=how=="play"
	var kind:int=p.child(rng) if play else Life.ensemble(p,cast,rng,a.kind)
	var gap:=1.65 if play else 1.22
	var q:=origin+dir.orthogonal()*gap
	var b=p.neighbour(q,dir if play else -dir.orthogonal(),how,kind,ink(),priority,play,a)
	b.target_place=target
	a.home=atan2(q.x-origin.x,q.y-origin.y)
	a.look=a.home
	if not play:b.home=a.home+PI

func _cell(q:Vector2)->Vector2i:
	return Vector2i((q/5.).floor())

func floor_clear(p,q:Vector2,ref_y:float,margin:=.27)->bool:
	if not p.passable(q,ref_y):return false
	for offset:Vector2 in [Vector2.RIGHT,Vector2.DOWN,Vector2.UP,Vector2.LEFT]:
		if not p.passable(q+offset*margin,ref_y):return false
	return true

func reserved(q:Vector2,except)->bool:
	var cell:=_cell(q)
	for i in range(-1,2):
		for j in range(-1,2):
			var here:=cell+Vector2i(i,j)
			for item in fields.get(here,[]):
				if item[1]!=except and item[1]!=except.other and q.distance_squared_to(item[0])<2.1:return true
			for a in blockers.get(here,[]):
				if a==except or a==except.other:continue
				if a.anchor.distance_squared_to(q)<1.02:return true
				if a.entrance.distance_squared_to(q)<.95:return true
	return false

func room(p,q:Vector2,a,allow_road:=false)->bool:
	if reserved(q,a) or p.painters.reserved(q) or p.keepers.reserved(q):return false
	# Keep the edge clear of pedestrians, traffic lanes and moving traffic.
	if covers(paths,q) or not allow_road and covers(roads,q):return false
	return floor_clear(p,q,p.height(q))

func check(p,a)->bool:
	considered+=1
	if a.skate:return a.skate.check(p,a)
	if a.ball:return court(p,a)
	if a.activity=="angler":return p.anglers.check(p,a)
	if a.activity=="painter":return p.painters.check(p,a)
	if a.activity=="keeper":return p.keepers.check(p,a)
	if a.activity=="chess":return p.chess.check(p,a)
	if a.activity in ["vendor","customer"]:return p.market.check(p,a)
	var key:String=a.activity
	# Never move a visitor far enough to change their intended destination.
	var shooting:=key in ["photo","selfie"]
	var limit:=2 if key=="wait" else (87 if shooting else 13)
	for i in limit:
		var q:Vector2=a.anchor
		if i>0:
			# Sample the pavement just outside a busy footway before
			# trying the next view. A narrow edge can fit between railings.
			var r:=.56*sqrt(float(i)) if shooting else 1.12+.293*(i-1)
			q+=Vector2.from_angle(i*2.39996+a.beat*TAU)*r
		if a.other and a.joint_order==1:
			var start:Vector2=a.other.xz
			if i>0:q=start+Vector2.from_angle(i*2.4+1.41)*(.99 if key=="talk" else 1.61)
			if not a_joint(p,q,start):continue
		if (shooting or key in ["talk","cup","phone","call","bag"]) and not surfaces.paved(q):continue
		if not room(p,q,a):continue
		if shooting:
			# Leave room for both shoes when the photographer turns.
			var beside:Vector2=q.direction_to(a.target_place).orthogonal()*.22
			if not surfaces.paved(q-beside) or not surfaces.paved(q+beside):continue
		if key=="wait" and q.distance_squared_to(a.anchor)>1.5:continue
		a.xz=q
		a.anchor=q
		a.entrance=q
		a.y=p.height(q)
		if a.joint_order==1 and a.other:
			a.other.home=atan2(q.x-a.other.xz.x,q.y-a.other.xz.y)
			if key=="talk":a.home=a.other.home+PI
			a.other.look=a.other.home
			a.look=a.home
		elif a.other==null and a.target_place!=Vector2.ZERO and key!="wait":
			var toward:Vector2=a.xz.direction_to(a.target_place)
			if key=="selfie":toward=-toward
			a.home=atan2(toward.x,toward.y)
			a.look=a.home
		accepted+=1
		return true
	return false

func a_joint(p,x:Vector2,y:Vector2)->bool:
	var gap:=x.distance_to(y)
	if gap<.97 or gap>2.43:return false
	return p.passable(x.lerp(y,.5),p.height(y)) and absf(p.height(x)-p.height(y))<.178

func prepare(p,a)->void:
	if a.skate:return
	blockers.get_or_add(_cell(a.anchor),[]).append(a)
	a.facing=Vector2(sin(a.home),cos(a.home))
	if a.seat or a.activity in ["wait","angler","painter","vendor","customer","keeper"] or a.ball:return
	# Each entrance is kept only after sweeping the whole approach. Pairs
	# come from opposite sides and drift apart after their conversation.
	var dir:Vector2=-a.facing
	if a.activity=="play":dir=dir.orthogonal()
	if a.activity=="play" and not a.young:return
	if a.activity!="play" and not surfaces.approach(a,a.anchor):return
	for turn:float in [.0,.63,-.63,1.34,-1.34]:
		var steps:=11 if a.young else 8
		for i in range(1,steps+1):
			var q:Vector2=a.anchor+dir.rotated(turn)*(.37*i)
			if not room(p,q,a):break
			if a.activity!="play":
				var axis:=dir.rotated(turn)
				if not surfaces.approach(a,q) or not surfaces.approach(a,q-axis*.185):break
				if a.activity in ["photo","selfie"]:
					var side:=axis.orthogonal()*.19
					if not surfaces.paved(q-side) or not surfaces.paved(q+side):break
					var half:=q-axis*.185
					if not surfaces.paved(half-side) or not surfaces.paved(half+side):break
			if a.other and Geometry2D.get_closest_point_to_segment(a.other.anchor,a.anchor,q).distance_to(a.other.anchor)<.88:break
			if absf(p.height(q)-a.y)>.21:break
			if i>=3:
				a.entrance=q
				a.travel=.37*i
		if a.travel>.0:break
	a.travel=a.entrance.distance_to(a.anchor)
	if a.travel>0.:
		a.approach=a.travel/1.04
		if a.young:a.period=13.7+a.energy*5.7

func update(p,a,dt:float)->void:
	a.consider(dt)
	if a.activity in ["vendor","customer"]:
		p.market.update(p,a,dt)
		return
	if a.activity=="chess":
		p.chess.update(p,a,dt)
		return
	if a.activity=="keeper":
		p.keepers.update(p,a,dt)
		return
	if a.activity=="painter":
		p.painters.update(p,a,dt)
		return
	if a.skate:
		a.skate.update(p,a,dt)
		return
	if a.activity=="angler":return
	if a.ball:
		a.ball.tick(p,a,dt)
		return
	var t:float=a.clock
	if a.held_for<=.0 and (not a.other or a.other.held_for<=.0):t=fposmod(t+dt,a.period)
	a.clock=t
	a.pace=.0
	a.run=.0
	var how:String=a.activity
	if a.seat:
		# Stay on the free end of a shared bench. A short stand and change of
		# posture lets the reader stretch, with feet checked on the lower step.
		var part:float=fposmod(t+a.beat*4.,a.period)
		var sitting:=1.
		if a.activity!="read" and a.energy<.63 and part<7.:
			var front:Vector2=a.anchor+a.facing*.56
			if p.passable(front,a.y) and p.road_origin.distance_squared_to(front)>1.07:
				sitting=1.-smoothstep(.0,1.66,part)+smoothstep(4.65,6.35,part)
		a.sit=move_toward(a.sit,sitting,dt*.91)
		if a.sit<.998:a.job="sit"
		elif how=="rest":a.job="watch" if t<4.2 else "idle"
		elif how=="call":a.job="phone" if t>7. else "call"
		elif how=="read":a.job="read"
		else:a.job=how
		return
	var face:float=a.home
	var segment:float=fposmod(t,a.period)
	var dest:Vector2=a.anchor
	if a.travel>.1:
		var duration:float=a.approach
		var wait:=1.25
		if a.young:duration*=.58
		var travel_at:float=.0
		if segment<wait:travel_at=1.
		elif segment<wait+duration:travel_at=1.-smoothstep(.0,duration,segment-wait)
		elif segment>a.period-duration-.78:travel_at=smoothstep(.0,duration,segment-(a.period-duration-.78))
		dest=a.anchor.lerp(a.entrance,travel_at)
		var to:Vector2=dest-a.xz
		var far:bool=to.length_squared()>.00014
		if far and a.held_for<=.0:
			face=atan2(to.x,to.y)
			var difference:=absf(wrapf(face-a.look,-PI,PI))
			var vmax:float=1.96 if a.young else 1.21
			var q:Vector2=a.xz.move_toward(dest,vmax*dt*(1.-smoothstep(.53,1.54,difference)))
			var player_gap:float=q.distance_squared_to(p.road_origin)
			if player_gap<.59 and player_gap<a.xz.distance_squared_to(p.road_origin):q=a.xz
			for c in p.visible_people:
				if c!=a and c.xz.distance_squared_to(q)<.49 and c.xz.distance_squared_to(q)<c.xz.distance_squared_to(a.xz):
					q=a.xz
					break
			var delta:float=a.xz.distance_to(q)
			var speed:=delta/maxf(.001,dt)
			a.pace=clampf(speed/1.06,.0,1.)
			a.run=smoothstep(1.34,1.89,speed) if a.young else .0
			a.phase=fposmod(a.phase+delta/(p.models.stride(a.kind,a.run)*a.size),1.)
			a.xz=q
			a.y=p.height(q)
			a.distance+=delta
	a.look=lerp_angle(a.look,face,1.-exp(-dt*5.3))
	a.facing=Vector2(sin(a.look),cos(a.look))
	var near_partner:bool=a.other!=null and a.other.xz.distance_squared_to(a.xz)<6.31
	if a.pace>.14:
		a.job=how if how in ["bag","cup"] else "walk"
		return
	match how:
		"wait":
			var line=p.player.town.streets.line
			var boarding:bool=line and line.online and line.position.distance_squared_to(a.xz)<290.
			if boarding:
				a.observation=.44
				a.look_at=line.position
			var slot:float=fposmod(a.age+17.*a.beat,22.)
			a.job="wait" if boarding or slot>13. else ("watch" if slot>10. or slot<2. else ("phone" if a.energy>.32 else "bag"))
		"play":
			if a.young:a.job="point" if fposmod(t,9.)<2.12 else "idle"
			else:
				a.observation=.33
				a.look_at=a.other.xz
				a.look_pitch=a.other.eyes_high-a.eyes_high
				a.job="wave" if not near_partner and fposmod(t,6.)<1.6 else ("talk" if t<3. else "listen")
		"talk":
			if not near_partner:
				a.job="phone" if a.joint_order==0 else "wait"
			else:
				var beat:float=fposmod(t,8.74)
				var speaker:bool=(beat<3.45) if a.joint_order==0 else (beat>3.95 and beat<7.8)
				a.job="talk" if speaker else "listen"
				if t<1.6+a.approach:a.job="wave"
				elif t>a.period-a.approach-2.6:a.job="nod"
		"photo","selfie":
			var cycle:float=fposmod(t,15.4)
			a.job=how if cycle<6.4 else ("phone" if cycle<10.5 else "idle")
		"exercise":a.job="stretch" if fposmod(t,16.)<11. else "watch"
		"call":a.job="call" if fposmod(t,21.)<14. else "phone"
		_:a.job=how
