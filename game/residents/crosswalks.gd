extends RefCounted
## A small set of regulars on either pavement. Each retains identity,
## belongings and trip progress across visits, in the same crowd as the
## other neighbours. Only the decision to occupy a traffic lane is shared.
const Traffic=preload("res://game/residents/crosswalk_traffic.gd")
const Paths=preload("res://game/residents/crosswalk_paths.gd")
const Person=preload("res://game/residents/person.gd")
const RANGE:=137.
const BUSY:=[1,3,7,9,16,24,25,26,28,29,32,35,41,43,44,47,55,60,64,66,70,71,72,73,74,75,76]

class Traveller:
	var a
	var id:int
	var stage:="approach"
	var side:=1
	var completed:=0
	var paths:Dictionary={}
	var lane:=.0
	var reach:=.0
	var along:=.0
	var timer:=.0
	var elapsed:=.0
	var hurry:=.0
	var alarm:=.0
	var speed:=.0
	var stroll:=1.29
	var crossing_speed:=1.46
	var job:="walk"
	var blocked:=.0
	var advanced:=INF
	var still:=.0
	var veer:=.0
	var reverse:=false
	var invited:=false
	func path()->Curve2D:
		return paths[side]
	func begin(what:String,duration:=.0)->void:
		stage=what
		elapsed=.0
		timer=duration
		blocked=.0
		advanced=INF
		still=.0
		veer=.0

class Spot:
	var id:int
	var center:Vector2
	var axis:Vector2
	var across:Vector2
	var width:float
	var edge:float
	var directions:Dictionary={}
	var agents:Array[Traveller]=[]
	var neighbours:Array[Traveller]=[]
	var posts:PackedVector2Array=[]
	var gates:Array=[]
	var phase_id:=-1
	var state:=0
	var shift:=.0
	var band:=1.283
	var cooldown:=.0
	var occupied:=false
	func curb(side:float,lane:float)->Vector2:
		return center+axis*lane+across*edge*side

var traffic:=Traffic.new()
var spots:Array[Spot]=[]
var residents:Dictionary={}
var protected:Array[Spot]=[]
var watched:Array[Spot]=[]
var active:=0
var completed:=0
var crossing_count:=0
var braking:=0

func crossing(uid:int)->bool:
	var who:Traveller=residents.get(uid)
	return who and not who.a.off and who.stage=="cross"

func site(uid:int)->int:
	var who:Traveller=residents.get(uid)
	return who.id if who else -1

func build(p)->void:
	var street=p.player.town.streets
	if not street or not street.network.has("crossings"):return
	traffic.build(street)
	var rng:=RandomNumberGenerator.new()
	rng.seed=341326
	for row in street.network.crossings:
		var s:=Spot.new()
		s.id=spots.size()
		spots.append(s)
		s.center=Vector2(row[0],row[1])
		s.axis=Vector2(row[2],row[3]).normalized()
		s.across=Vector2(-s.axis.y,s.axis.x)
		s.width=row[4]
		s.edge=s.width*.5+1.12
		s.phase_id=Traffic.phase(s,street.network.lights)
		for side:int in [-1,1]:
			s.posts.append(s.center+(s.across*(s.width*.5+.613)-s.axis*1.94)*side)
			s.directions[side]=Paths.direction(p,s,side)
		if not s.directions[-1] or not s.directions[1]:
			s.state=-1
			continue
		var busy:=s.id in BUSY
		var count:=2 if busy or (s.id*7)%11<3 else 1
		var faces:=Person.ADULTS.duplicate()
		var start_side:=1 if rng.randi()&1 else -1
		for i in count:
			var r:=Traveller.new()
			r.id=s.id
			r.side=start_side if i==0 or s.id%7==1 else -start_side
			r.lane=signf(s.directions[r.side])*(1. if i==0 else -1.)*.554
			r.reach=rng.randf_range(9.46,15.95)
			r.job=["walk","bag","walk","cup","walk","bag","walk"][rng.randi()%7]
			var kind:int=faces.pop_at(rng.randi()%faces.size())
			var rate:=rng.randf_range(.046,.314) if busy else rng.randf_range(.126,.76)
			if i:rate=rng.randf_range(.373,.78)
			var origin:=s.curb(r.side,r.lane)
			var a=p.neighbour(origin,-s.across*r.side,"cross",kind,rng.randi()%16,rate)
			a.moving=false
			a.job=r.job
			a.phase=a.energy
			r.a=a
			r.stroll=rng.randf_range(1.13,1.51)-(.15 if kind in Person.OLDER else .0)
			r.crossing_speed=r.stroll+rng.randf_range(.126,.27)
			residents[a.uid]=r
			s.agents.append(r)
	# Opposite corners may share a pavement. Their contacts cannot depend
	# on which neighbour has already been appended to the render list.
	for s in spots:
		if s.state<0:continue
		for other in spots:
			if s.center.distance_squared_to(other.center)<46.*46.:
				s.neighbours.append_array(other.agents)

func inspect(p,s:Spot)->bool:
	if s.state!=0:return s.state>0
	traffic.survey(s)
	s.state=-1
	# On corners, wait beyond the full sweep of turning vehicles.
	for gate in s.gates:
		s.edge=maxf(s.edge,maxf(absf(gate.lo),absf(gate.hi))+.14)
	if s.edge>s.width*.5+2.12 and signf(s.directions[-1])==signf(s.directions[1]):
		# Two adjacent zebra crossings at the markets meet a turning lane.
		# Use the far side of the paint only when it clears the actual turn.
		s.shift=signf(s.directions[1])*.834
		s.band=.299
		s.edge=s.width*.5+1.12
		traffic.survey(s)
		for gate in s.gates:s.edge=maxf(s.edge,maxf(absf(gate.lo),absf(gate.hi))+.14)
	var first:Traveller
	for r in s.agents:
		r.a.state=-1
		if s.edge>s.width*.5+2.12:continue
		var desired:float=-signf(first.lane) if first else signf(s.directions[r.side])
		if not Paths.link_paths(p,s,r,desired,first):continue
		if not first:first=r
		s.state=1
		r.a.state=1
		var path:=r.path()
		var fraction:=fposmod(.628*r.id+r.a.energy*.56,1.)
		r.along=lerpf(.147,.863,fraction)*path.get_baked_length()
		if r!=first:r.along=path.get_baked_length()*(.56+.425*r.a.beat)
		r.a.xz=path.sample_baked(r.along)
		r.a.y=p.height(r.a.xz)
		r.a.facing=r.a.xz.direction_to(path.sample_baked(r.along-.32))
		r.a.look=atan2(r.a.facing.x,r.a.facing.y)
	return s.state>0

func reset()->void:
	active=0
	crossing_count=0
	braking=0
	protected.clear()
	watched.clear()
	for s in spots:
		s.occupied=false
		for r in s.agents:
			r.invited=false
			r.a.off=true
			r.a.clear_attention()
			if r.stage not in ["yield","cross"]:continue
			if (r.a.xz-s.center).dot(s.across)*r.side<.0:r.side=-r.side
			r.a.xz=s.curb(r.side,r.lane)
			r.speed=.0
			r.along=.0
			r.begin("look",1.24+r.a.beat)

func tick(p,dt:float,point:Vector2,density:float,night:float)->void:
	active=0
	crossing_count=0
	protected.clear()
	watched.clear()
	if p.level<=0:return
	var street=p.player.town.streets
	traffic.remember(street)
	var rate:float=density*(1.-.41*p.models.rain-.143*p.models.winter)
	rate*=1.-night*.38
	for s in spots:
		if s.state<0:continue
		if not s.occupied and s.center.distance_squared_to(point)>158.*158.:
			for r in s.agents:
				r.invited=false
				r.a.off=true
			continue
		if not inspect(p,s):continue
		s.cooldown=maxf(.0,s.cooldown-dt)
		s.occupied=false
		var waiting:=false
		for r in s.agents:
			var a=r.a
			if a.state<0:continue
			if r.stage not in ["cross","yield"]:
				if not r.invited or (p.check_behind and p.reconsider(a,null,point)):
					if not r.invited:a.y=p.height(a.xz)
					r.invited=true
					var available:bool=a.priority<=rate
					if available and a.off:
						for other in s.neighbours:
							if not other.a.off and other.a.xz.distance_squared_to(a.xz)<.83:
								available=false
								break
					p.admit(a,null,available)
			if a.off:continue
			if dt>0.:_walk(p,s,r,dt,street.cycle)
			if r.stage in ["look","approach"]:waiting=true
			if r.stage in ["yield","cross"]:
				s.occupied=true
				if r.stage=="cross":crossing_count+=1
			var d:float=a.xz.distance_squared_to(point)
			if d<RANGE*RANGE:
				p.nearby_idlers.append(a)
				if d<441. or (p.road_user and p.road_origin.distance_squared_to(a.xz)<441.):
					p.visible_people.append(a)
				active+=1
		if s.occupied:protected.append(s)
		if s.occupied or (s.phase_id>=0 and waiting):watched.append(s)

func guard(p,_dt:float)->void:
	braking=0
	if watched.is_empty() or p.level<=0:return
	var street=p.player.town.streets
	traffic.resync(street,protected,p)
	for s in watched:braking+=Traffic.protect(street,s)

func _walk(p,s:Spot,r:Traveller,dt:float,cycle:float)->void:
	r.a.consider(dt)
	var a=r.a
	var prev:Vector2=a.xz
	r.elapsed+=dt
	r.timer=maxf(.0,r.timer-dt)
	r.hurry=maxf(.0,r.hurry-dt)
	r.alarm=maxf(.0,r.alarm-dt)
	var launch:=s.curb(r.side,r.lane)
	var dest:=s.curb(-r.side,r.lane)
	var heading:Vector2=-s.across*r.side
	var near:float=p.road_origin.distance_squared_to(a.xz)
	var horn:bool=p.bell and near<(112. if p.bicycle else 289.)
	if horn:
		r.alarm=1.07+.54*a.energy
		a.aware=r.alarm
		a.heard=r.alarm
		a.yielding=1.76
		if r.stage=="cross":r.hurry=1.64
	a.job=r.job
	match r.stage:
		"look","yield":
			_scan(p,s,r,heading)
			var clear:bool=r.alarm<=.0 and a.held_for<=.0 and s.cooldown<=.0
			var duration:=2.*s.edge/r.crossing_speed+.64
			clear=clear and Traffic.green(s,cycle,duration+(.58 if r.stage=="look" else r.timer))
			clear=clear and not _hazard(p,s,r,launch,dest)
			if not clear:
				if r.stage=="yield":r.begin("look",.73)
			elif r.timer<=.0:
				if r.stage=="yield":
					r.reverse=false
					r.begin("cross")
				elif Traffic.clear(s):
					# Signal the intention first. The leading cars have time
					# to respond before the foot moves off the pavement.
					r.begin("yield",.33+.21*a.beat)
		"cross":
			var to:Vector2=dest-a.xz
			var direction:=to.normalized()
			if near<130. and p.road_user:
				if p.road_speed>1.17 or r.alarm>.0:
					_notice(a,p.road_origin,-.43)
					r.hurry=maxf(r.hurry,.57)
			elif r.elapsed<1.46 or absf((a.xz-s.center).dot(s.across))<.77:
				var lane_sign:=-r.side if r.elapsed<1.46 else r.side
				_notice(a,a.xz+heading*3.86+s.axis*lane_sign*7.6,-.64)
			var speed:=r.crossing_speed
			if r.hurry>.0:speed+=.439 if a.kind in Person.OLDER else .823
			speed+=.096*p.models.rain
			if to.length()<.046:
				r.side=-r.side
				r.along=.0
				r.begin("depart")
				if not r.reverse:
					r.completed+=1
					completed+=1
				r.reverse=false
				# Group walkers who arrived together, then give moving
				# traffic a chance to clear the junction.
				if not _companion(s,r):s.cooldown=2.4+1.54*a.beat
			else:
				_step(p,s,r,direction,speed,to.length(),dt)
				# A sideways step does not count as making headway. If
				# somebody parks across the exit, regain a safe pavement
				# by reversing only once the released lane can stop again.
				if to.dot(heading)<r.advanced-.134:
					r.advanced=to.dot(heading)
					r.still=.0
				else:r.still+=dt
				if (r.blocked>1.52 or r.still>1.93) and Traffic.clear(s):
					r.side=-r.side
					r.reverse=not r.reverse
					r.advanced=INF
					r.blocked=.0
					r.veer=.0
					r.hurry=2.71
		"approach","depart":
			var path:=r.path()
			var sign_:=1. if r.stage=="depart" else -1.
			var end:=path.get_baked_length() if sign_>0. else .0
			var goal:=path.sample_baked(end)
			var distance:=prev.distance_to(goal)
			var look_ahead:=path.sample_baked(clampf(r.along+sign_*.417,.0,path.get_baked_length()))
			heading=prev.direction_to(look_ahead)
			if distance<.059:
				if sign_>0.:
					r.begin("pause",6.84+fposmod((r.completed+.59)*a.beat*23.63,16.3))
				else:
					r.begin("look",1.33+.78*a.energy+.314*p.models.winter)
			elif a.held_for<=.0:
				var speed:=r.stroll*clampf(sqrt(2.74*distance),.316,1.)
				if r.alarm>.0 and r.stage=="approach":speed*=.48
				_step(p,s,r,heading,speed,distance,dt)
				r.along=clampf(path.get_closest_offset(a.xz),.0,path.get_baked_length())
				if r.blocked>3.32:
					# Somebody has stopped on the path. Don't shove them
					# towards traffic or keep walking in place.
					if r.stage=="depart" or r.along>.98:
						r.begin("pause",3.42+3.*a.energy)
		"pause":
			var seed_:float=fposmod(a.energy+.3287*r.completed,1.)
			heading=heading.rotated(.57*(seed_-.5))
			if r.job=="walk" and seed_<.693 and r.timer>1.36:a.job="phone"
			elif r.job=="walk":a.job="watch"
			else:_notice(a,s.center+s.axis*(6.61-13.27*seed_),-.37)
			if r.timer<=.0 and a.held_for<=.0:r.begin("approach")
	var delta:=prev.distance_to(a.xz)
	var walking:=delta/dt
	if delta>.0001:
		heading=prev.direction_to(a.xz)
		a.distance+=delta
		a.last_move=a.age
		a.y=p.height(a.xz)
	else:r.speed=.0
	if heading.length_squared()>.2:
		var yaw:=atan2(heading.x,heading.y)
		a.look=lerp_angle(a.look,yaw,1.-exp(-dt*(6.3 if walking>.37 else 3.79)))
		a.facing=Vector2(sin(a.look),cos(a.look))
	a.pace=move_toward(a.pace,clampf(walking/1.056,.0,1.),dt*7.62)
	a.run=move_toward(a.run,smoothstep(1.81,2.52,walking),dt*4.41)
	var previous:=floori(2.*(a.phase-.081))
	var stride:float=p.models.stride(a.kind,a.run)*a.size
	a.phase=fposmod(a.phase+delta/stride,1.)
	var foot:=floori(2.*(a.phase-.081))
	if foot<0 or foot==previous or near>96.:return
	if near<41. and p.social.game:p.social.foot(a,near)
	var marks=p.player.world.snowpack.marks
	if marks.active:
		var portion:float=a.phase-.5*foot
		var centre:=lerpf(p.models.CENTRE,p.models.RUN_CENTRE,a.run)
		var point:Vector2=a.xz+a.facing*(stride*(centre-portion)+.054*a.size)
		marks.stamp(point,a.facing,1. if foot==0 else -1.,a.size,.913)

static func _companion(s:Spot,traveller:Traveller)->bool:
	for r in s.agents:
		if r!=traveller and not r.a.off and r.stage in ["yield","cross"]:return true
	return false

static func _notice(a,target:Vector2,pitch:float)->void:
	a.observation=.37
	a.look_at=target
	a.look_pitch=pitch

static func _scan(p,s:Spot,r:Traveller,facing:Vector2)->void:
	var a=r.a
	# First the lane nearest this kerb, then the opposite lane. While the
	# traffic light is against us alternate the signal and glances up-road.
	var t:=fposmod(r.elapsed,3.46+.64*a.energy)
	var toward:=-float(r.side)
	if t>.66 and t<1.52:toward=-toward
	if r.alarm>.0:
		_notice(a,p.road_origin,-.58)
	elif t>1.52 and s.phase_id>=0:
		_notice(a,s.center+facing*s.edge+s.axis*r.side*1.838,.92)
	else:
		var reach:=9.6 if t<=1.52 or t>2.91 else 2.48
		_notice(a,a.xz+facing*3.71+s.axis*toward*reach,-.72)

static func _hazard(p,s:Spot,r:Traveller,start:Vector2,end:Vector2)->bool:
	# Player-controlled vehicles do not take part in the fleet's automatic
	# give-way logic. Wait for a clear approach even when our signal is green.
	var drive=p.player.outing.drive
	if p.road_user and p.road_speed>.438:
		var normal:float=p.road_direction.dot(s.axis)
		if absf(normal)>.12:
			var to:float=(s.center-p.road_origin).dot(s.axis)/normal
			var caution:float=p.road_speed*1.254+p.road_speed*p.road_speed*.089+4.43
			if to> -2.76 and to<caution:
				var near:Vector2=p.road_origin+p.road_direction*to
				if absf((near-s.center).dot(s.across))<s.edge+1.632:
					_notice(r.a,p.road_origin,-.48)
					return true
	var q:=Geometry2D.get_closest_point_to_segment(p.road_origin,start,end)
	if q.distance_squared_to(p.road_origin)<(1.41 if p.bicycle else .727):return true
	if drive.active or drive.parked:
		var origin:Vector2=p.road_origin if drive.active else drive.parked_at
		var point:=Geometry2D.get_closest_point_to_segment(origin,start,end)
		if point.distance_squared_to(origin)<11.56:
			for i in range(-5,6):
				var x:=Geometry2D.get_closest_point_to_segment(point+s.across*(i*.52),start,end)
				if drive.obstructs(origin+Vector2.ONE*10.,x,origin,.813):return true
	return false

static func _blocked(p,s:Spot,r:Traveller,q:Vector2)->bool:
	var a=r.a
	var drive=p.player.outing.drive
	var delta:Vector2=q-s.center
	if r.stage=="cross":
		if absf(delta.dot(s.axis)-s.shift)>s.band:return true
	else:
		if delta.dot(s.across)*r.side<s.edge-.115:return true
		if Paths.road(p,q) or not p.scenes.surfaces.paved(q):return true
	for post in s.posts:
		if q.distance_squared_to(post)<.296:return true
	if not p.passable(q,a.y):return true
	var d:=q.distance_squared_to(p.road_origin)
	if drive.active and d<16. and drive.obstructs(a.xz,q,p.road_origin,.576):return true
	if drive.parked and q.distance_squared_to(drive.parked_at)<16. and drive.obstructs(a.xz,q,drive.parked_at,.576):return true
	var gap:=1.117 if p.bicycle else .734
	if d<gap*gap and d<p.road_origin.distance_squared_to(a.xz):return true
	for b in s.neighbours:
		if b!=r and not b.a.off and b.a.xz.distance_squared_to(q)<.55 and p.closing(a,b.a,q):return true
	# The full-detail walking simulation extends to 137 m. A pause on a
	# far pavement must remain solid, even when the nearby list is sparse.
	if d>(RANGE+8.)*(RANGE+8.):return false
	for b in p.nearby_idlers:
		if b!=a and not b.off and b.xz.distance_squared_to(q)<7.72 and p.closing(a,b,q):return true
	if d<17.*17.:
		for b in p.visible_people:
			if b.moving and b.xz.distance_squared_to(q)<7.72 and p.closing(a,b,q):return true
	else:
		for b in p.locals:
			if not b.off and b.xz.distance_squared_to(q)<7.72 and p.closing(a,b,q):return true
	return false

static func _step(p,s:Spot,r:Traveller,dir:Vector2,speed:float,distance:float,dt:float)->void:
	r.speed=move_toward(r.speed,speed,dt*3.86)
	var delta:=minf(r.speed*dt,distance)
	var start:Vector2=r.a.xz
	var next:=start+dir*delta
	if not _blocked(p,s,r,next):
		r.a.xz=next
		r.blocked=.0
		r.veer=.0
		return
	r.blocked+=dt
	if r.blocked<.171 or distance<.133:return
	# Keep the chosen side until clear so a standing player can be passed
	# without a left/right oscillation. Stay within the painted width.
	if not r.veer:r.veer=1. if r.a.beat>.5 else -1.
	for angle:float in [.762,1.28,1.623]:
		for side:float in [1.,-1.]:
			var test:=start+dir.rotated(angle*side*r.veer)*delta*.832
			if _blocked(p,s,r,test):continue
			r.a.xz=test
			r.veer*=side
			return

