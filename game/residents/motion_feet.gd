extends RefCounted
## Close walkers remember the point under each planted shoe. A stride may be
## interrupted on a bend, at the edge of a path or while speaking to someone.
## Keep the supporting foot where it landed and bring the other one in first.
## Positions are in world XZ until the two independent leg chains are solved.
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const LEVELS:=33
const CURLS:=6
const WALK_OFF:=29./48.
const RUN_OFF:=.355
const AT_REST:=.146

class Sole:
	var joint:=0
	var origin:=Vector2.ZERO
	var heading:=.0
	var desired:=Vector2.ZERO
	var aim:=.0
	var held:=false
	var bias:=Vector2.ZERO
	var turn:=.0
	var roll:=.0
	var elevation:=.0
	var pitch:=.0
	var toe:=.0
	var upper:=Vector3.ZERO
	var lower:=Vector3.ZERO
	var reach2:=.0
	var hip:=Vector3.ZERO
	var landing:=Vector3.ZERO
	var yaw:=.0
	var grade:=.0
	var surface:=.0
	var probe:=Vector2.INF
	var probe_axis:=Vector2.ZERO
	var sample_level:=.0
	var slope:=.0
	var warm:=.0

class Track:
	var left:=Sole.new()
	var right:=Sole.new()
	var person:=-1
	var previous:=Vector3.ZERO
	var facing:=.0
	var using_clip:=false
	var curved:=.0
	var check_in:=.0
	var moving:=.0
	var run:=.0
	var phase:=.0
	var rest:=false
	var shifting:Sole
	var start:=Vector2.ZERO
	var turn:=.0
	var elapsed:=.0
	var duration:=.0
	var bottom:=.0

var table:=PackedFloat32Array()
var binds:=PackedVector3Array()
var world:=Transform3D.IDENTITY
var previous:={}
var current:={}
var active:Track
var position:=Vector2.ZERO
var size:=1.
var yaw:=.0
var person:=0
var dt:=.0
var fresh:=false
var close:=false
var ground
var incline:=.0
var shape:=Vector3.ZERO

func begin()->void:
	var spare:=previous
	previous=current
	current=spare
	current.clear()
	active=null

func prepare(transform:Transform3D,index:int,who:int,action:Dictionary,nearby:bool,pace:float,run:float,slope:float,phase:float)->Track:
	# Don't retain a reference to the town or to a resident between frames.
	person=index
	close=nearby
	incline=slope
	dt=clampf(float(action.dt),.0,.15)
	size=transform.basis.y.length()
	yaw=atan2(transform.basis.z.x,transform.basis.z.z)
	position=Vector2(transform.origin.x,transform.origin.z)
	active=previous.get(who)
	fresh=not active or active.person!=person or active.previous.distance_squared_to(transform.origin)>.84
	if fresh:
		active=Track.new()
		active.person=person
		active.moving=pace
		active.run=run
		active.previous=transform.origin
		active.facing=yaw
		active.bottom=transform.origin.y
	elif dt>.0:
		# Idlers can be asked to leave immediately. Ease their start and
		# stop even when navigation supplied a binary movement weight.
		active.moving=move_toward(active.moving,pace,dt*5.74)
		active.run=move_toward(active.run,run,dt*4.85)
	if fresh or pace>.0001 or active.moving<.0001:active.phase=phase
	if who!=-1:current[who]=active
	return active

func straight(m,action:Dictionary)->bool:
	# On level ground, at constant speed and heading, the baked stride
	# already locks both soles. Leave these residents on the GPU path.
	var before:=Vector2(active.previous.x,active.previous.z)
	var delta:=position-before
	var forward:=Vector2(sin(yaw),cos(yaw))
	var partial:=active.moving>.001 and active.moving<.999 or active.run>.001 and active.run<.999
	var turning:=absf(angle_difference(yaw,active.facing))>.0019 or absf(delta.cross(forward))>.001
	var uneven:=absf(incline)>.005 or absf(world.origin.y-active.previous.y)>.005
	active.facing=yaw
	active.curved=maxf(.0,active.curved-dt)
	if turning or uneven or partial or active.shifting:
		active.curved=.716
		active.check_in=.0
		return false
	if active.curved>.0:return false
	if not fresh and not active.using_clip:
		if active.left.bias.length_squared()>.0001 or active.right.bias.length_squared()>.0001:return false
		if active.rest and maxf(request(active.left),request(active.right))>AT_REST:return false
	var floor_shape=action.get("ground")
	active.check_in-=dt
	if floor_shape and (dt==.0 or active.check_in<=.0):
		var level:float=world.origin.y-.006
		for side in 2:
			var q:Vector3=binds[person*9+2+side*4]+Vector3(.0,-shape.x,shape.y)
			var centre:Vector3=world*m.carried(11+side*8,q)
			var at:=Vector2(centre.x,centre.z)
			var reach:=forward*(shape.z*.75*size)
			if absf(floor_shape.height(at-reach)-level)>.004 or absf(floor_shape.height(at+reach)-level)>.004:
				active.curved=.443
				return false
		active.check_in=.126 if active.moving<=.001 else .044 if active.run<.05 else .022
	return true

func height(pitch:float,toe:float)->float:
	# Bilinear sample of the actual lowest vertex at this partial flex.
	var a:=clampf(8.+pitch/.06,.0,31.9999)
	var b:=clampf(-toe*5./maxf(.001,pitch),.0,4.9999)
	var i:=(person*CURLS+floori(b))*LEVELS+floori(a)
	var da:=a-floorf(a)
	var low:=lerpf(table[i],table[i+1],da)
	var high:=lerpf(table[i+LEVELS],table[i+LEVELS+1],da)
	return lerpf(low,high,b-floorf(b))

func sample(m,foot:Sole,side:int,phase:float)->void:
	var j:=person*9+side*4
	var bone:=11+side*8
	var ankle:Vector3=binds[j+2]
	var toe:Vector3=binds[j+3]
	var at:Vector3=m.carried(bone,ankle)
	var front:Vector3=(m.carried(bone,ankle+Z)-at).normalized()
	var tip:Vector3=(m.carried(bone+1,toe+Z)-m.carried(bone+1,toe)).normalized()
	if fresh:
		foot.joint=j
		foot.upper=binds[j+1]-binds[j]
		foot.lower=binds[j+2]-binds[j+1]
		var reach:=foot.upper.length()+foot.lower.length()
		foot.reach2=reach*reach*.998
	foot.hip=m.carried(0,binds[j])
	foot.pitch=-asin(clampf(front.y,-1.,1.))
	foot.toe=-asin(clampf(tip.y,-1.,1.))-foot.pitch
	var arm:=toe.z-ankle.z+.004 if phase>=.202 else shape.y-shape.z+.009
	if phase<.202 and foot.pitch>.0:arm=toe.z-ankle.z+.004
	foot.roll=arm*(1.-cos(foot.pitch))+shape.x*sin(foot.pitch)
	foot.aim=yaw+atan2(front.x,front.z)
	var placed:=world*at
	foot.desired=Vector2(placed.x,placed.z)-Vector2(sin(foot.aim),cos(foot.aim))*(foot.roll*size)
	var off:=lerpf(WALK_OFF,RUN_OFF,active.run)
	var touch:=phase<=off
	var partial:=active.moving<.999 or (active.run>.001 and active.run<.999)
	foot.elevation=at.y
	if partial:
		var bottom:=height(foot.pitch,foot.toe)
		# Both feet stay in the air during a true running flight. During
		# a crossfade, keep the low shoe on the ground until lift-off.
		var press:=1.-smoothstep(off-.019,off+.044,phase)
		foot.elevation=lerpf(maxf(at.y,bottom),bottom,press)
	if fresh:
		foot.origin=foot.desired
		foot.heading=foot.aim
		foot.held=touch
	if active.rest:
		foot.bias=foot.origin-foot.desired
		foot.turn=angle_difference(foot.aim,foot.heading)
	if active.moving<.044:return
	if touch:
		if not foot.held:
			foot.origin=foot.desired
			foot.heading=foot.aim
		# A turn too tight for a planted foot must pivot on the ball,
		# rather than stretching an ankle away from its shin.
		foot.bias=(foot.origin-foot.desired).limit_length(.187*size)
		foot.turn=clampf(angle_difference(foot.aim,foot.heading),-.511,.511)
	else:
		var release:=exp(-dt*39.*smoothstep(.0,.153,phase-off))
		foot.bias*=release
		foot.turn*=release
	foot.held=touch
	foot.origin=foot.desired+foot.bias
	foot.heading=foot.aim+foot.turn

func request(foot:Sole)->float:
	var distance:=foot.origin.distance_to(foot.desired)/size
	var rotation:=absf(angle_difference(foot.heading,foot.aim))
	return maxf(distance/.057,rotation/.359)

func settle()->void:
	var a:=active.left
	var b:=active.right
	if active.moving>=.044:
		active.shifting=null
		active.rest=false
		return
	if not active.shifting:
		var da:=request(a)
		var db:=request(b)
		# While turning, wait for a full step. As the turn finishes,
		# even a short final half-step can bring the feet to rest.
		var threshold:=AT_REST if active.rest and active.curved<.599 else 1.
		if maxf(da,db)>threshold:
			# During the last half-step recover the airborne shoe first.
			if not active.rest and a.held!=b.held:
				active.shifting=b if a.held else a
			else:
				active.shifting=a if da>=db else b
			active.elapsed=.0
			active.duration=.175+.066*smoothstep(.86,3.8,maxf(da,db))
			active.start=active.shifting.origin
			active.turn=active.shifting.heading
	active.rest=true
	a.held=true
	b.held=true
	var foot:=active.shifting
	if not foot:return
	active.elapsed+=dt
	var f:=clampf(active.elapsed/active.duration,.0,1.)
	var shift:=smoothstep(.0,1.,f)
	var step:=active.start.distance_to(foot.desired)/size
	foot.origin=active.start.lerp(foot.desired,shift)
	foot.heading=lerp_angle(active.turn,foot.aim,shift)
	var rise:=clampf(.012+step*.173,.021,.057)
	var pivot:=absf(angle_difference(active.turn,foot.aim))
	rise*=.29+.71*smoothstep(.008,.066,maxf(step,.16*pivot))
	foot.elevation+=sin(PI*f)*rise
	if f>=1.:active.shifting=null

func plant(foot:Sole)->void:
	var axis:=Vector2(sin(foot.heading),cos(foot.heading))
	var mid:=foot.origin+axis*(size*shape.y)
	foot.warm-=dt
	if ground:
		if foot.warm<=.0 or dt==.0 or foot.probe.distance_squared_to(mid)>.000009 or foot.probe_axis.dot(axis)<.9987:
			foot.warm=.146
			foot.probe=mid
			foot.probe_axis=axis
			if close:
				var half:=shape.z*.75*size
				var heel:float=ground.height(mid-axis*half)
				var toe:float=ground.height(mid+axis*half)
				var edge:=smoothstep(.063,.107,absf(heel-toe))
				# Either side of a kerb is flat. Don't invent a steep ramp
				# between the upper and lower tread of a single shoe.
				foot.sample_level=lerpf(.5*(toe+heel),maxf(toe,heel),edge)
				foot.slope=clampf((toe-heel)/(2.*half),-.34,.34)*(1.-edge)
			else:
				foot.sample_level=ground.height(mid)
				foot.slope=incline
		foot.grade=foot.slope
	else:
		foot.grade=incline
		foot.sample_level=world.origin.y-.006+incline*(mid-position).dot(Vector2(sin(yaw),cos(yaw)))
	var base:=clampf((foot.sample_level+.004-world.origin.y)/size,-.214,.214)
	var angle:=atan(foot.grade)
	var along:=foot.roll-shape.y
	var forward:=(cos(angle)*along-sin(angle)*foot.elevation)*size
	var raised:=sin(angle)*along+cos(angle)*foot.elevation
	foot.yaw=angle_difference(yaw,foot.heading)
	var local:=(mid-position).rotated(yaw)/size
	foot.surface=base-local.dot(Vector2(sin(foot.yaw),cos(foot.yaw)))*foot.grade
	var where:=(mid-position+axis*forward).rotated(yaw)/size
	foot.landing=Vector3(where.x,base+raised,where.y)

func limit(foot:Sole)->float:
	var d:=foot.landing-foot.hip
	return d.y+sqrt(maxf(.001,foot.reach2-d.x*d.x-d.z*d.z))

func write(m,foot:Sole,side:int)->void:
	var j:=foot.joint
	var slot:=6+side*4
	var top:=foot.hip
	var end:Vector3=foot.landing-Y*m.lift_y
	var first:=foot.upper
	var last:=foot.lower
	var axis:=(end-top).normalized()
	var length:=maxf(.01,end.distance_to(top))
	var along:=(length*length+first.length_squared()-last.length_squared())/(2.*length)
	var lift:=sqrt(maxf(.0,first.length_squared()-along*along))
	var pole:=Vector3(.094 if side==0 else -.094,.0,1.).rotated(Y,foot.turn*.6)
	var knee:=top+axis*along+pole.slide(axis).normalized()*lift
	var rotation:=Basis(Y,foot.yaw)*Basis(X,foot.pitch-atan(foot.grade))
	var toe:Vector3=end+rotation*(binds[j+3]-binds[j+2])
	m.write_joint(slot,top,binds[j],m.leg_joint(first,knee-top,pole))
	m.write_joint(slot+1,knee,binds[j+1],m.leg_joint(last,end-knee,pole))
	m.write_joint(slot+2,end,binds[j+2],rotation)
	m.write_joint(slot+3,toe,binds[j+3],rotation*Basis(X,foot.toe))

func adjust(m,phase:float,action:Dictionary)->bool:
	binds=m.ankles
	world=m.m
	shape=binds[person*9+8]
	if straight(m,action):
		active.previous=world.origin
		active.bottom=world.origin.y
		active.using_clip=true
		return false
	if active.using_clip:
		active.using_clip=false
		fresh=true
	var a:=active.left
	var b:=active.right
	sample(m,a,0,phase)
	sample(m,b,1,fposmod(phase+.5,1.))
	settle()
	ground=action.get("ground")
	plant(a)
	plant(b)
	ground=null
	var centre:float=world.origin.y
	var cap:=minf(limit(a),limit(b))
	# Only lower the pelvis if a foot would otherwise be unreachable.
	# Filter the upward recovery after a ledge but respect a new contact
	# immediately on the downward part of the movement.
	var desired:=clampf(.5*(a.surface+b.surface),-.12,.12)
	var height_now:=centre+size*minf(desired,cap)
	if not fresh and dt>.0:
		height_now=minf(height_now,active.bottom+dt*1.04)
	active.bottom=height_now
	active.previous=world.origin
	m.lift_y=(height_now-centre)/size
	write(m,a,0)
	write(m,b,1)
	m.states.set_pixel(46,m.row,Color(m.lift_y,a.surface,b.surface,-1.))
	m.states.set_pixel(47,m.row,Color(a.grade,b.grade,.0,.0))
	return true
