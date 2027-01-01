extends RefCounted
## Small feeding grounds on the pavement. Only the nearest flocks have live
## poses. Flight paths, foot contacts and the grain list all use world metres.
const Rig = preload("res://game/residents/pigeon_rig.gd")
const Flight = preload("res://game/residents/pigeon_flight.gd")
const COATS := [0,1,0,2,0,4,0,3,1,0]
const RANGE := 39.
const DISTANCE := .361
const MAX_GRAINS := 48

class Grain:
	var point:=Vector2.ZERO
	var age:=.0
	var claimant:=-1

class Bird extends Rig.Pose:
	var index:=0
	var state:="idle"
	var airborne:=false
	var route:Flight
	var speed:=.0
	var velocity:=Vector2.ZERO
	var target:=Vector2.INF
	var look:=.0
	var timer:=.0
	var phase:=.0
	var wait:=.0
	var cool:=.0
	var next_blink:=.0
	var restlessness:=.0
	var panic:=.0
	var fear:=Vector2.INF
	var alarm:=.0
	var urgent:=false
	var sample_at:=Vector2.INF
	var sample_level:=INF
	var dry_y:=.0
	var nibble:=.0
	var swallowing:=false
	var grain:Grain
	var entice:=.0
	var patience:=.0
	var interest:=.0

class Group:
	var birds:Array[Bird]=[]
	var feed:Array[Grain]=[]
	var visible:=false
	var center:=Vector2.ZERO
	var index:=0
	var amount:=0
	var key:=0
	var rng:=RandomNumberGenerator.new()
	var last_launch:=INF
	var last_peck:=INF
	var eaten:=0
	var bites:Array[Vector3]=[]
	var near:=PackedVector3Array()
	var threat:=PackedVector3Array()
	var travel:=PackedVector4Array()
	var sizes:=PackedVector3Array()
	var elapsed:=.0
	var next_check:=.0
	var echo:=.0

var groups:Array[Group]=[]
var active:=0
var flying:=0
var rig:=Rig.new()
var clock:=.0
var player
var eye:=Vector2.ZERO
var motion:=Vector2.ZERO
var listener:=Vector2.ZERO
var attention:=.0
var bicycle:=false
var driving:=false
var vehicle:=Vector2.INF
var forward:=Vector2.UP

func build(walker,parent:Node3D)->void:
	player=walker
	rig.setup(parent)
	rig.root.hide()

func add(center:Vector2,seed:int,count:int=8)->int:
	if not center.is_finite() or not available(center):return -1
	var g:=Group.new()
	g.index=groups.size()
	g.amount=clampi(count,6,10)
	g.center=center
	g.key=seed
	g.rng.seed=seed
	groups.append(g)
	return g.index

func reset()->void:
	for g in groups:clear(g)
	active=0
	flying=0
	if not rig.batches.is_empty():
		rig.begin()
		rig.finish()

func clear(g:Group)->void:
	g.birds.clear()
	g.feed.clear()
	g.bites.clear()
	g.visible=false
	g.elapsed=.0
	g.echo=.0
	g.next_check=.0
	g.last_launch=INF
	g.last_peck=INF
	g.rng.seed=g.key

func available(q:Vector2)->bool:
	if player.world.on(q.x,q.y).r>.61:return false
	var y:float=player.world.ground(q.x,q.y)
	y+=player.town.lift(q.x,q.y,y+.258)
	if player.town.water_at(q.x,q.y)>y-.062:return false
	return player.town.push(player.flora_push(q),y+.06).distance_squared_to(q)<.00001

func feed(id:int,at:Vector2,amount:int=8)->bool:
	if id<0 or id>=groups.size() or amount<1 or not at.is_finite():return false
	var g:=groups[id]
	if at.distance_squared_to(g.center)>3.25*3.25 or not available(at):return false
	var placed:=false
	for k in mini(amount,MAX_GRAINS):
		if g.feed.size()>=MAX_GRAINS:
			# Never take a crumb away from a bird already reaching for it.
			if k>0:break
			for stale in g.feed:
				if stale.claimant<0:
					g.feed.erase(stale)
					break
			if g.feed.size()>=MAX_GRAINS:break
		var point:=at
		if k>0:
			point+=Vector2.from_angle(k*2.39996+g.elapsed)*(.069+.168*sqrt(float(k)/amount))
			if not available(point):continue
		var kernel:=Grain.new()
		kernel.point=point
		g.feed.append(kernel)
		placed=true
	# Notice the gesture at different times. Birds still handling an older
	# grain finish swallowing it before looking for the next one.
	for a in g.birds:
		if a.grain or a.state=="peck":continue
		a.interest=maxf(a.interest,g.rng.randf_range(3.,7.))
		if a.entice<=.0:a.entice=g.rng.randf_range(.047,.683)
	return placed

static func facing(yaw:float)->Vector2:
	return Vector2(sin(yaw),cos(yaw))

static func aim(v:Vector2)->float:
	return atan2(v.x,v.y)

func near_car(q:Vector2)->bool:
	if not vehicle.is_finite():return false
	var v:=q-vehicle
	return absf(v.dot(forward))<2.68 and absf(v.cross(forward))<1.38

static func moving(g:Group,at:Vector2,v:Vector2,span:float,radius:float,height:float)->void:
	if v.length_squared()<.047:return
	g.travel.append(Vector4(at.x,at.y,v.x,v.y))
	g.sizes.append(Vector3(span,radius,height))

func neighbours(p,g:Group)->void:
	g.near.clear()
	g.threat.clear()
	g.travel.clear()
	g.sizes.clear()
	# Include the feeder, other walkers and approaching wheels. Flight
	# planning reads these once rather than rebuilding the list per bird.
	for a in p.visible_people:
		if a.off or a.xz.distance_squared_to(g.center)>109.:continue
		if absf(a.y-p.height(a.xz))>1.3:continue
		var radius:=.61 if a.role in ["bike","skate","stroller"] else .413
		g.near.append(Vector3(a.xz.x,a.xz.y,radius))
		if a.pace>.143 or radius>.46:
			var gait:=4.76 if a.role in ["bike","skate"] else 1.31
			moving(g,a.xz,a.facing*(gait*minf(1.,a.pace)),.547 if radius>.46 else .0,.428,1.81)
			var q:Vector2=a.xz+a.facing*.238
			g.threat.append(Vector3(q.x,q.y,radius+.554))
	for set_ in [p.pets.dogs,p.pets.cats]:
		for pet in set_.values():
			if pet.pos.distance_squared_to(g.center)>110.:continue
			var radius:=.361 if pet.model.cat else .677
			var q:Vector2=pet.pos+facing(pet.yaw)*(.136 if pet.model.cat else .26)
			moving(g,pet.pos,facing(pet.yaw)*pet.speed,.14 if pet.model.cat else .27,.394,.69)
			g.near.append(Vector3(q.x,q.y,radius))
			g.threat.append(Vector3(q.x,q.y,radius+1.246+minf(.865,.19*pet.speed)))
	if attention>.0:
		moving(g,eye,motion,.725 if bicycle else .0,.435,1.878)
		g.near.append(Vector3(eye.x,eye.y,.474 if not bicycle else .791))
		g.threat.append(Vector3(listener.x,listener.y,attention))

func room(g:Group,q:Vector2,padding:=.0)->bool:
	if near_car(q):return false
	for obstacle in g.near:
		if q.distance_squared_to(Vector2(obstacle.x,obstacle.y))<(obstacle.z+padding)*(obstacle.z+padding):return false
	return true

static func apart(g:Group,bird:Bird,q:Vector2,padding:=.0)->bool:
	for a in g.birds:
		if a==bird:continue
		var size:=DISTANCE+padding
		if a.height<.341 and q.distance_squared_to(a.xz)<size*size:return false
		if a.route and q.distance_squared_to(a.route.finish)<.514*.514:return false
	return true

func spawn(p,g:Group)->void:
	g.next_check=clock+2.
	g.rng.seed=g.key
	var shift:=posmod(g.key,COATS.size())
	for i in g.amount:
		var point:=Vector2.INF
		for attempt in 30:
			var phi:=i*2.39996+float(g.key)*.063+attempt*1.48
			var reach:=.51+g.rng.randf_range(.0,.68)+(.417 if attempt>6 else .0)
			var q:=g.center+Vector2.from_angle(phi)*reach
			if not room(g,q,.292) or not apart(g,null,q,.099) or not available(q):continue
			if absf(p.height(q)-p.height(g.center))>.38:continue
			point=q
			break
		if not point.is_finite():continue
		var a:=Bird.new()
		a.index=i
		a.xz=point
		a.yaw=aim(g.center-a.xz)+g.rng.randf_range(-1.39,1.39)
		a.colour=COATS[(i+shift)%COATS.size()]
		a.shade=g.rng.randf_range(.92,1.064)
		a.scale=g.rng.randf_range(.933,1.093)
		a.seed_angle=g.rng.randf_range(.1,6.21)
		a.next_blink=g.rng.randf_range(.5,2.4)
		a.restlessness=g.rng.randf_range(.741,1.27)
		a.timer=g.rng.randf_range(.14,1.452)
		a.look=g.rng.randf_range(-.914,.914)
		a.stride=g.rng.randf()
		a.phase=g.rng.randf_range(.0,7.)
		a.dry_y=p.height(point)
		a.floor_y=visible_ground(p,point)
		a.position=Vector3(point.x,a.floor_y+.111,point.y)
		g.birds.append(a)
	if g.birds.size()<4:
		g.birds.clear()
		return
	g.visible=true

static func visible_ground(p,q:Vector2)->float:
	return p.visible_ground(q) if p.has_method("visible_ground") else p.height(q)

func floor_at(p,a:Bird)->void:
	a.dry_y=p.height(a.xz)
	a.floor_y=visible_ground(p,a.xz)
	if a.height>.164:return
	if absf(a.floor_y-a.sample_level)<.006 and a.xz.distance_squared_to(a.sample_at)<.063*.063:return
	a.sample_level=a.floor_y
	a.sample_at=a.xz
	var side:=Vector2.RIGHT*.083
	var up:=Vector2.DOWN*.083
	var slope:=Vector2(visible_ground(p,a.xz+side)-visible_ground(p,a.xz-side),visible_ground(p,a.xz+up)-visible_ground(p,a.xz-up))/.166
	a.slope=slope.limit_length(.37)

static func drop_claim(a:Bird)->void:
	if a.grain:a.grain.claimant=-1
	a.grain=null
	a.patience=.0

# Predict a moving visitor as a capsule. A startled flock must not fly
# straight down the wheel track of the bicycle that frightened it.
static func avoids(g:Group,q:Vector2,clearance:float,when:float,hold:=.0)->bool:
	for i in g.travel.size():
		var size:=g.sizes[i]
		if clearance>size.z:continue
		var m:=g.travel[i]
		var v:=Vector2(m.z,m.w)
		var d:=q-Vector2(m.x,m.y)-v*when
		if hold>.0:d-=v*clampf(d.dot(v)/v.length_squared(),.0,hold)
		var axis:=v.normalized()
		d-=axis*clampf(d.dot(axis),-size.x,size.x)
		if d.length_squared()<size.y*size.y:return false
	return true

func free_arc(p,g:Group,a:Bird,leg:Flight)->bool:
	var samples:=24 if a.urgent else 16
	for k in range(1,samples+1):
		var t:=float(k)/samples
		var q:=leg.place(t)
		var y:=leg.altitude(t)
		var ground:=visible_ground(p,q)
		var when:=leg.duration*t+(0. if leg.airborne_start else leg.leap)
		if not avoids(g,q,y-ground,when,.986 if k==samples else .0):return false
		if y<ground-.007:return false
		if player.world.on(q.x,q.y).r>.665 or near_car(q):return false
		if player.town.push(player.flora_push(q),y+.127).distance_squared_to(q)>.00001:return false
		if y-ground<1.84:
			for obstacle in g.near:
				var pos:=Vector2(obstacle.x,obstacle.y)
				var d:=pos.distance_squared_to(q)
				var r:=obstacle.z+.097
				if d<r*r and (t>.25 or d<a.xz.distance_squared_to(pos)):return false
		for other in g.birds:
			if a==other:continue
			var there:=other.route.sample(other.route.elapsed+when) if other.route else Vector3(other.xz.x,other.floor_y,other.xz.y)
			var safe:=.383+.13*smoothstep(.03,.307,when) if other.route else .322
			if Vector3(q.x,y,q.y).distance_squared_to(there)<safe*safe:return false
	return true

func takeoff(p,g:Group,a:Bird,scare:Vector2,going_home:=false)->bool:
	var away:=scare.direction_to(a.xz)
	var home:=a.xz.direction_to(g.center)
	if away.length_squared()<.04:away=facing(a.yaw)
	if going_home:away=home
	# Try short, forward escape arcs first. If a trunk or an occupied path
	# closes that sector, alternate headings instead of reversing in place.
	for i in 17:
		var angle:float=(1. if i%2 else -1.)*(i+1)/2.*.316
		var distance:=g.rng.randf_range(3.21,6.11)
		var axis:=away.rotated(angle+g.rng.randf_range(-.176,.176))
		var q:=a.xz+axis*distance
		if going_home:q=g.center+Vector2.from_angle(2.4*i+a.seed_angle)*g.rng.randf_range(.91,1.936)
		elif i>=9:q=g.center+axis*g.rng.randf_range(2.2,5.48)
		if q.distance_squared_to(g.center)>7.51*7.51 or q.distance_squared_to(a.xz)<3.15:continue
		if not going_home and q.distance_squared_to(scare)<4.84:continue
		if not apart(g,a,q,.146) or not room(g,q,.253) or not available(q):continue
		var floor1:=visible_ground(p,q)
		if absf(floor1-a.floor_y)>1.21:continue
		var arc:=Flight.new()
		arc.plan(a,q,floor1,g.rng.randf_range(-.591,.591),g.rng.randf_range(1.034,1.882),g.rng.randf_range(5.96,7.26),a.urgent)
		if not free_arc(p,g,a,arc):continue
		drop_claim(a)
		a.route=arc
		a.target=Vector2.INF
		a.speed=.0
		a.panic=.0
		a.alarm=.0
		a.nibble=.0
		a.swallowing=false
		a.state="takeoff"
		g.last_launch=.0
		g.echo=.48
		return true
	return false

func choose_grain(g:Group,a:Bird)->bool:
	if a.grain or g.feed.is_empty():return false
	var best:=INF
	var point:=Vector2.ZERO
	var chosen:Grain
	for grain in g.feed:
		if grain.claimant>=0:continue
		var distance:=grain.point.distance_to(a.xz)
		if distance>4.7:continue
		var toward:=a.xz.direction_to(grain.point)
		if toward.length_squared()<.33:toward=facing(a.yaw)
		for k in 5:
			var face:=toward.rotated((1. if k%2 else -1.)*float((k+1)/2)*.516)
			var q:=grain.point-face*Rig.REACH*a.scale
			var cost:=distance+.069*k+.108*(1.-facing(a.yaw).dot(face))-.035*grain.age
			if cost>=best or not room(g,q) or not apart(g,a,q,-.017):continue
			var reserved:=false
			for b in g.birds:
				if b!=a and b.grain and b.target.distance_squared_to(q)<.129:
					reserved=true
					break
			if reserved or not available(q):continue
			chosen=grain
			point=q
			best=cost
			break
	if not chosen:return false
	chosen.claimant=a.index
	a.grain=chosen
	a.target=point
	a.patience=2.63+3.1*point.distance_to(a.xz)
	a.timer=.0
	a.wait=.0
	a.state="walk"
	return true

func pecking(p,g:Group,a:Bird,dt:float)->void:
	a.nibble+=dt
	var t:=a.nibble*a.restlessness
	a.peck=smoothstep(.0,.188,t)*(1.-smoothstep(.231,.418,t))
	a.jaw=smoothstep(.119,.176,t)*(1.-smoothstep(.19,.235,t))+.41*smoothstep(.284,.37,t)*(1.-smoothstep(.377,.45,t))
	if t>=.193 and not a.swallowing:
		a.swallowing=true
		g.last_peck=.0
		if a.grain:
			var hit:=a.grain.point
			g.bites.append(Vector3(hit.x,visible_ground(p,hit),hit.y))
			g.eaten+=1
			g.feed.erase(a.grain)
			drop_claim(a)
	if t<.469:return
	a.state="idle"
	a.peck=.0
	a.jaw=.0
	a.nibble=.0
	a.swallowing=false
	a.timer=g.rng.randf_range(.208,.911)
	a.entice=g.rng.randf_range(.11,.497)
	a.look=g.rng.randf_range(-.619,.619)

func amble(p,g:Group,a:Bird)->void:
	var home:=g.center
	if not g.feed.is_empty():home=g.feed[0].point
	var distance:=home.distance_to(a.xz)
	if distance>(3.34 if a.interest>.0 else 4.4) and a.cool<=.0 and takeoff(p,g,a,a.xz,true):return
	var approach:=a.xz.direction_to(home)
	for k in 6:
		var q:=a.xz+facing(a.yaw+g.rng.randf_range(-1.85,1.85))*g.rng.randf_range(.24,.763)
		if distance>1.92:q=a.xz+approach.rotated(g.rng.randf_range(-.59,.59))*minf(distance-.593,g.rng.randf_range(.873,1.474))
		if room(g,q,.042) and apart(g,a,q,.019) and available(q):
			a.state="walk"
			a.target=q
			a.wait=.0
			return
	a.timer=.25+g.rng.randf()*.376

func step(p,g:Group,a:Bird,dt:float)->void:
	var distance:=a.target.distance_to(a.xz)
	var angle:=a.yaw
	if distance>.003:angle=aim(a.target-a.xz)
	elif a.grain:angle=aim(a.grain.point-a.xz)
	var delta:=wrapf(angle-a.yaw,-PI,PI)
	a.turn=lerp_angle(a.turn,clampf(delta,-.688,.688),1.-exp(-dt*12.3))
	a.yaw=wrapf(a.yaw+clampf(delta,-dt*5.42,dt*5.42),-PI,PI)
	if distance<.003:
		a.speed=.0
		if absf(delta)>.056:return
		a.target=Vector2.INF
		a.state="peck" if a.grain else "idle"
		a.nibble=.0
		a.timer=g.rng.randf_range(.216,1.16)
		return
	var pace:=(.412 if a.grain or distance>.894 else .283)*a.restlessness
	if a.panic>.0:pace=.674
	var want:=minf(pace,sqrt(3.43*distance))*(1.-smoothstep(.59,1.33,absf(delta)))
	a.speed=move_toward(a.speed,want,dt*2.39)
	if a.speed<=.0001:return
	var amount:=minf(a.speed*dt,distance)
	for trial in 5:
		var angle_off:float=[.0,.62,-.62,1.28,-1.28][trial]
		if a.index%2:angle_off=-angle_off
		var heading:=a.yaw+angle_off
		var q:=a.xz+facing(heading)*amount
		if trial==0 and distance<.038:q=a.xz.move_toward(a.target,amount)
		if not apart(g,a,q) or not room(g,q):continue
		if not available(q) or absf(p.height(q)-a.dry_y)>.056:continue
		a.yaw=wrapf(a.yaw+angle_off*dt*3.2,-PI,PI)
		a.stride=fposmod(a.stride+amount/(Rig.STRIDE*a.scale),1.)
		a.velocity=(q-a.xz)/dt
		a.xz=q
		a.wait=move_toward(a.wait,.0,dt)
		return
	a.speed*=.46
	a.wait+=dt
	if a.wait>.3:
		a.wait=.0
		drop_claim(a)
		a.state="idle"
		a.timer=.17
		a.target=Vector2.INF

func danger(g:Group,a:Bird,bell:bool,dt:float)->void:
	a.urgent=false
	var source:=Vector2.INF
	var level:=.0
	for obstacle in g.threat:
		var point:=Vector2(obstacle.x,obstacle.y)
		var d:=a.xz.distance_to(point)
		var ratio:=d/maxf(.16,obstacle.z)
		if level<1.46-ratio:
			level=1.46-ratio
			source=point
	for i in g.travel.size():
		var m:=g.travel[i]
		var v:=Vector2(m.z,m.w)
		var rel:=a.xz-Vector2(m.x,m.y)
		var time:=rel.dot(v)/v.length_squared()
		var width:=g.sizes[i].x
		if time<-.1 or time>1.17+width/v.length():continue
		var offset:=rel-v*time
		if offset.length_squared()>.99:continue
		# Turn the bird to the nearer side of the projected path before
		# unfurling its wings. Keep clear even on a recent landing.
		if offset.length_squared()<.004:offset=v.normalized().orthogonal()*(1. if a.index%2 else -1.)
		if time-width/v.length()<.66:a.urgent=true
		level=maxf(level,1.34+.23*(1.-time))
		source=a.xz-offset.normalized()
	if bell and eye.distance_squared_to(a.xz)<121. and level<1.08:
		level=1.08
		source=eye
	if near_car(a.xz):
		level=1.7
		source=vehicle
	if level<.02 and g.echo>.26 and a.cool<=.0 and a.alarm<=.0 and a.panic<=.0 and a.xz.distance_squared_to(g.center)<4.:
		level=.231
		source=g.center
	if level>.0:
		a.fear=source
		a.panic=.36
		if level>.43 and (a.cool<=.0 or level>1.02):
			var lag:=maxf(.014,.198-.161*level)+.061*absf(sin(a.seed_angle))
			if a.urgent:lag=.012
			if a.alarm<=.0 or a.alarm>lag:a.alarm=lag
		elif a.state=="idle":
			a.state="alert"
			a.timer=.497
	a.panic=move_toward(a.panic,.0,dt)
	a.alert=lerpf(a.alert,1. if a.panic>.0 else .0,1.-exp(-dt*10.9))

func advance(p,g:Group,a:Bird,dt:float,bell:bool)->void:
	a.phase+=dt
	a.next_blink-=dt
	if a.next_blink<-.079:a.next_blink=g.rng.randf_range(1.63,4.73)
	a.blink=1.-smoothstep(.0,.071,absf(a.next_blink))
	a.cool=move_toward(a.cool,.0,dt)
	a.timer=move_toward(a.timer,.0,dt)
	a.velocity=Vector2.ZERO
	a.interest=move_toward(a.interest,.0,dt)
	a.entice=move_toward(a.entice,.0,dt)
	if not a.route:
		danger(g,a,bell,dt)
		if a.alarm>.0:
			a.alarm-=dt
			if a.alarm<=.0 and not takeoff(p,g,a,a.fear):
				drop_claim(a)
				a.cool=.267
				a.state="walk"
				a.target=a.xz+a.fear.direction_to(a.xz)*.79
				a.nibble=.0
				a.swallowing=false
	if a.state!="peck":
		a.peck=move_toward(a.peck,.0,dt*7.7)
		a.jaw=move_toward(a.jaw,.0,dt*9.1)
	if a.route:
		var r:=a.route
		var remains:=r.duration+r.leap-r.elapsed
		if remains<.48 and remains>.148 and (not room(g,r.finish,.052) or not avoids(g,r.finish,.0,remains,.734)):
			if takeoff(p,g,a,r.finish,true):r=a.route
		a.turn=lerp_angle(a.turn,.0,1.-exp(-dt*12.7))
		a.tilt=lerpf(a.tilt,.004,1.-exp(-dt*10.4))
		if r.update(a,dt):
			a.state="idle"
			a.route=null
			a.cool=1.27
			a.timer=g.rng.randf_range(.41,1.43)
			a.look=g.rng.randf_range(-.97,.97)
		floor_at(p,a)
		if a.route:
			a.height=maxf(.0,r.altitude(r.fraction(r.elapsed))-a.floor_y)
		return
	if a.grain:
		a.patience-=dt
		if a.patience<.0 and a.state!="peck":
			drop_claim(a)
			a.state="idle"
			a.target=Vector2.INF
			a.entice=.571
	if a.state!="peck" and not a.grain and a.alarm<=.0 and not g.feed.is_empty() and a.entice<=.0:
		if not choose_grain(g,a):
			a.entice=g.rng.randf_range(.34,.81)
	if a.state=="peck":pecking(p,g,a,dt)
	elif a.state=="walk":step(p,g,a,dt)
	elif a.timer<=.0 and a.alarm<=.0:
		a.state="idle"
		var dice:=g.rng.randf()
		if a.xz.distance_squared_to(g.center)>5. or dice<.458:amble(p,g,a)
		elif dice<.753 and a.panic<=.0:
			a.state="peck"
			a.nibble=.0
		else:
			a.timer=g.rng.randf_range(.291,1.171)
			a.look=g.rng.randf_range(-1.138,1.138)
	if a.state!="walk":
		a.speed=.0
		if a.panic>.0 and a.fear.is_finite():a.look=clampf(wrapf(aim(a.fear-a.xz)-a.yaw,-PI,PI),-1.11,1.11)
		a.turn=lerp_angle(a.turn,a.look+.056*sin(5.91*a.phase),1.-exp(-dt*11.87))
	a.tilt=lerpf(a.tilt,.049+.053*sin(a.phase*3.23)-.168*a.alert,1.-exp(-dt*7.62))
	a.walk=move_toward(a.walk,smoothstep(.011,.231,a.speed),dt*8.46)
	floor_at(p,a)

func tick(p,dt:float,cam:Vector3,bell:bool,sites:Array)->void:
	var elapsed:=clampf(dt,.0,.147)
	clock+=elapsed
	rig.begin()
	active=0
	flying=0
	eye=Vector2(player.position.x,player.position.z)
	var lens:=Vector2(cam.x,cam.z)
	motion=player.vel
	bicycle=player.outing.mode=="bike"
	driving=player.outing.mode=="car"
	var drive=player.outing.drive
	vehicle=eye if driving else drive.parked_at if drive.parked else Vector2.INF
	forward=Vector2(-sin(drive.heading),-cos(drive.heading))
	var speed:=motion.length()
	var radius:=.602+minf(2.49,.46*speed)
	if bicycle:radius+=.95
	if driving:radius+=2.78
	listener=eye+motion.limit_length(12.)*.154
	var pending_listener:=true
	for g in groups:
		g.bites.clear()
		g.last_launch+=elapsed
		g.last_peck+=elapsed
		var distance:=lens.distance_squared_to(g.center)
		if p.level<=0 or distance>RANGE*RANGE or active+g.amount>Rig.LIMIT:
			if g.visible or not g.feed.is_empty():clear(g)
			continue
		if not sites.has(g.index):
			# A change of weather should not erase the flock at our feet.
			if not g.visible or (distance>14.*14. and not player.cam.is_position_in_frustum(Vector3(g.center.x,p.height(g.center),g.center.y))):
				if g.visible:clear(g)
				continue
		if not g.visible and clock<g.next_check:continue
		if pending_listener:
			attention=radius if absf(player.position.y-p.height(eye))<1.46 else .0
			pending_listener=false
		g.elapsed+=elapsed
		g.echo=move_toward(g.echo,.0,elapsed)
		neighbours(p,g)
		if not g.visible:
			spawn(p,g)
			if not g.visible:continue
		for i in range(g.feed.size()-1,-1,-1):
			var grain:=g.feed[i]
			grain.age+=elapsed
			if grain.age>17. and grain.claimant<0:g.feed.remove_at(i)
		var steps:=maxi(1,ceili(elapsed*31.))
		if elapsed>.0:
			for step_index in steps:
				for a in g.birds:advance(p,g,a,elapsed/steps,bell and step_index==0)
		for a in g.birds:
			var d2:float=cam.distance_squared_to(a.position)*p.distance_scale
			rig.draw(a,d2,clock,p.models.winter)
			if a.airborne:flying+=1
			active+=1
	if active or rig.root.visible:rig.finish()
