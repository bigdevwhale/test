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
	var last_phase:=.0
	var lift_off:=.0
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
	var crossfall:=.0
	var bank:=.0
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
	var speed:=.0
	var drive:=.0
	var turn_rate:=.0
	var spin:=.0
	var phase:=.0
	var rest:=false
	var shifting:Sole
	var start:=Vector2.ZERO
	var turn:=.0
	var target:=Vector2.ZERO
	var heading:=.0
	var elapsed:=.0
	var duration:=.0
	var settling:=false
	var support:=.0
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

func fit_standing(skin:Image,ankles:PackedVector3Array,walk:int,stand:int,sit:int)->void:
	# Some bind soles slope from the ball to a raised heel. Use the
	# measured support curve to find the inclination at which the middle
	# of the tread sits lowest. Only fit the idle rows, once at load.
	for i in ankles.size()/9:
		var centre:=ankles[9*i+8].y
		var first:=i*CURLS*LEVELS+8
		var best:=table[first]
		var pitch:=.0
		var drop:=.0
		for q in range(1,7):
			var angle:=-.06*q
			var level:=table[first-q]-centre*sin(angle)
			if level<best:
				best=level
				pitch=angle
				drop=table[first-q]-table[first]
		if pitch>-.08:continue
		var c:=cos(pitch)
		var s:=sin(pitch)
		var start:=i*(walk+stand+sit+4)+walk+1
		for row in range(start,start+stand+1):
			# Carry the skeleton down as one unit. Rotate both shoe bones
			# around the ankle so the ankle and toe joints stay connected.
			for bone in 21:
				var y:=skin.get_pixel(3*bone+1,row)
				y.a+=drop
				skin.set_pixel(3*bone+1,row,y)
			for side in 2:
				var ankle:=ankles[9*i+4*side+2]
				var foot:=3*(11+side*8)
				for x in range(foot,foot+6):
					var v:=skin.get_pixel(x,row)
					var by:=v.g*c+v.b*s
					var bz:=v.b*c-v.g*s
					v.a+=(v.g-by)*ankle.y+(v.b-bz)*ankle.z
					v.g=by
					v.b=bz
					skin.set_pixel(x,row,v)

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
	var speed:=float(action.get("speed",pace*lerpf(1.23,2.95,run)))
	active=previous.get(who)
	fresh=not active or active.person!=person or active.previous.distance_squared_to(transform.origin)>.84
	if fresh:
		active=Track.new()
		active.person=person
		active.moving=pace
		active.run=run
		active.speed=speed
		active.previous=transform.origin
		active.facing=yaw
		active.bottom=transform.origin.y
	elif dt>.0:
		# Idlers can be asked to leave immediately. Ease their start and
		# stop even when navigation supplied a binary movement weight.
		active.moving=move_toward(active.moving,pace,dt*5.74)
		active.run=move_toward(active.run,run,dt*4.85)
		# Measure the actual root, including a change of heading at a path
		# end. Crossing -PI/+PI must not reverse the lead shoulder.
		var rate:=clampf(angle_difference(active.facing,yaw)/dt,-4.8,4.8)
		active.turn_rate=lerpf(active.turn_rate,rate,1.-exp(-dt*17.))
		active.spin=clampf(active.turn_rate*.363,-1.,1.)*(1.-smoothstep(.06,.9,active.moving))
		# A jogger can accelerate from a walk at full movement weight.
		# Measure the change in metres per second.
		var push:=clampf((speed-active.speed)/dt*.224,-1.,1.)
		active.speed=speed
		active.drive=lerpf(active.drive,push,1.-exp(-dt*10.4))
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
	# The walk has a longer support phase than the run. During braking
	# its advancing cutoff must never catch and re-plant a foot already
	# in flight behind the hips. Re-arm contact on the next heel strike.
	if fresh or phase<foot.last_phase-.5 or active.rest:
		foot.lift_off=off
	else:
		foot.lift_off=minf(foot.lift_off,off)
	foot.last_phase=phase
	var release_early:=off-foot.lift_off
	off=foot.lift_off
	# The leading heel catches a slowing runner before the next complete
	# stride. Once it touches, keep it under load through the phase wrap.
	var braking:=smoothstep(.035,.38,-active.drive)
	var landing:=1.-.089*braking*(1.-smoothstep(.15,.55,active.run))
	var touch:=phase<=off or phase>=landing or (phase>.89 and foot.held and not fresh)
	var partial:=active.moving<.999 or (active.run>.001 and active.run<.999)
	foot.elevation=at.y
	if partial or release_early>.001 or (phase>.81 and (landing<.999 or touch)):
		var bottom:=height(foot.pitch,foot.toe)
		# Both feet stay in the air during a true running flight. During
		# a crossfade, keep the low shoe on the ground until lift-off.
		var press:=1.-smoothstep(off-.019,off+.044,phase)
		if phase>.81:
			if touch:press=1.
			elif landing<.999:press=maxf(press,smoothstep(landing-.081,landing,phase))
		foot.elevation=lerpf(maxf(at.y,bottom),bottom,press)
		if release_early>.0:
			var toe_clearance:=smoothstep(.0,.11,release_early)*smoothstep(off,off+.087,phase)
			toe_clearance*=1.-smoothstep(.543,.69,phase)
			foot.elevation=maxf(foot.elevation,bottom+.033*toe_clearance*active.moving)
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
		foot.bias=(foot.origin-foot.desired).limit_length((.187+.177*braking)*size)
		foot.turn=clampf(angle_difference(foot.aim,foot.heading),-.511,.511)
	else:
		var release:=exp(-dt*39.*smoothstep(.0,.153,phase-off))
		foot.bias*=release
		foot.turn*=release
	foot.held=touch
	foot.origin=foot.desired+foot.bias
	foot.heading=foot.aim+foot.turn

# If the planted toe trails a shortening stride, raise the heel around
# the ball. Keep it up until the foot itself arrives under the hip, even
# when the route has stopped and the stored walk phase has been reset.
func brake_heel(foot:Sole)->void:
	var forward:=Vector2(sin(foot.heading),cos(foot.heading))
	var lag:=(foot.desired-foot.origin).dot(forward)/size
	if lag<.062:return
	var behind:=(position-foot.origin).dot(forward)/size
	var push:=.39*smoothstep(.062,.21,lag)*smoothstep(.139,.32,behind)
	push=minf(push,1.12-foot.pitch)
	if push<=.0:return
	var bottom:=height(foot.pitch,foot.toe)
	foot.pitch+=push
	foot.toe-=.68*push
	foot.elevation+=height(foot.pitch,foot.toe)-bottom
	var arm:=binds[foot.joint+3].z-binds[foot.joint+2].z+.004
	foot.roll=arm*(1.-cos(foot.pitch))+shape.x*sin(foot.pitch)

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
		# Open the turn on the same side as the new heading. Start while
		# the planted feet still straddle the hips, before they cross.
		var rotating:=smoothstep(.24,1.08,absf(active.turn_rate))
		var threshold:=lerpf(1.,.232,rotating)
		if active.rest and active.curved<.599:threshold=AT_REST
		if maxf(da,db)>threshold:
			# During the last half-step recover the airborne shoe first.
			active.settling=not active.rest and a.held!=b.held
			if active.settling:
				active.shifting=b if a.held else a
			elif rotating>.24 and absf(da-db)<.18:
				active.shifting=a if active.turn_rate>.0 else b
			else:
				active.shifting=a if da>=db else b
			active.elapsed=.0
			active.duration=lerpf(.18+.069*smoothstep(.86,3.8,maxf(da,db)),.274-.04*absf(active.spin),rotating)
			if active.settling:
				active.duration*=lerpf(.53,1.,smoothstep(.38,1.81,request(active.shifting)))
			active.start=active.shifting.origin
			active.turn=active.shifting.heading
	active.rest=true
	a.held=true
	b.held=true
	var foot:=active.shifting
	if not foot:return
	var starting:=active.elapsed==.0
	active.elapsed+=dt
	if active.duration-active.elapsed<dt*.36:active.elapsed=active.duration
	var f:=clampf(active.elapsed/active.duration,.0,1.)
	# Preload the supporting leg, then carry the free shoe to where the
	# hip will be a moment AFTER landing. Reduce the forecast during the
	# swing so the shoe is already slowing as the heel meets the ground.
	var shift:=smoothstep(.115,.99,f)
	if starting or f<.887:
		var lead:=clampf(active.turn_rate*((1.-f)*active.duration+.083),-.82,.82)
		active.target=position+(foot.desired-position).rotated(-lead)
		active.heading=foot.aim+lead
	var step:=active.start.distance_to(active.target)/size
	foot.origin=active.start.lerp(active.target,shift)
	foot.heading=lerp_angle(active.turn,active.heading,shift)
	foot.turn=angle_difference(foot.aim,foot.heading)
	var pivot:=absf(angle_difference(active.turn,active.heading))
	var rise:=clampf(.016+step*.196+.025*smoothstep(.2,1.47,pivot),.019,.084)
	rise*=.29+.71*smoothstep(.008,.066,maxf(step,.16*pivot))
	# Don't bounce a descending foot straight back up just to remove
	# the last few millimetres of its stride.
	if active.settling:rise*=smoothstep(.026,.108,step)
	# Start by peeling off the heel, swing around the supporting ankle,
	# and land heel first. Account for the rotated sole under the ankle.
	var arc:=sin(PI*smoothstep(.084,1.,f))
	var side:=1. if foot==a else -1.
	var transfer:=smoothstep(.013,.079,maxf(step,.13*pivot))
	var width:=.014+.034*absf(active.spin)
	foot.origin+=Vector2(cos(foot.heading),-sin(foot.heading))*(side*arc*width*size*transfer)
	var bottom:=height(foot.pitch,foot.toe)
	var roll:=.17*sin(TAU*shift)*transfer
	foot.pitch+=roll
	foot.toe-=.68*maxf(roll,.0)
	foot.elevation+=arc*rise+height(foot.pitch,foot.toe)-bottom
	active.support=-side*transfer*sin(PI*f)
	if f>=1.:active.shifting=null

func plant(foot:Sole)->void:
	var axis:=Vector2(sin(foot.heading),cos(foot.heading))
	var lateral:=Vector2(axis.y,-axis.x)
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
				# Halfway through a turn on a slope the gradient runs
				# across the shoe. Fit the sole to both edges of the tread.
				var width:=.043*size
				var outer:float=ground.height(mid+lateral*width)
				var inner:float=ground.height(mid-lateral*width)
				var lip:=smoothstep(.032,.067,absf(outer-inner))
				foot.crossfall=clampf((outer-inner)/(2.*width),-.31,.31)*(1.-maxf(lip,edge))
			else:
				foot.sample_level=ground.height(mid)
				foot.slope=incline
				foot.crossfall=.0
		foot.grade=foot.slope
	else:
		foot.grade=incline
		foot.warm=.0
		foot.crossfall=.0
		foot.sample_level=world.origin.y-.006+incline*(mid-position).dot(Vector2(sin(yaw),cos(yaw)))
	var base:=clampf((foot.sample_level+.004-world.origin.y)/size,-.214,.214)
	var angle:=atan(foot.grade)
	foot.bank=atan(foot.crossfall*cos(angle))
	var along:=foot.roll-shape.y
	var up:=cos(foot.bank)*foot.elevation
	var forward:=(cos(angle)*along-sin(angle)*up)*size
	var sideways:=-sin(foot.bank)*foot.elevation*size
	var raised:=sin(angle)*along+cos(angle)*up
	foot.yaw=angle_difference(yaw,foot.heading)
	foot.surface=base-(mid-position).dot(axis*foot.grade+lateral*foot.crossfall)/size
	var where:=(mid-position+axis*forward+lateral*sideways).rotated(yaw)/size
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
	var rotation:=Basis(Y,foot.yaw)*Basis(X,-atan(foot.grade))*Basis(Z,foot.bank)*Basis(X,foot.pitch)
	var toe:Vector3=end+rotation*(binds[j+3]-binds[j+2])
	m.write_joint(slot,top,binds[j],m.leg_joint(first,knee-top,pole))
	m.write_joint(slot+1,knee,binds[j+1],m.leg_joint(last,end-knee,pole))
	m.write_joint(slot+2,end,binds[j+2],rotation)
	m.write_joint(slot+3,toe,binds[j+3],rotation*Basis(X,foot.toe))

func adjust(m,phase:float,action:Dictionary)->bool:
	binds=m.ankles
	world=m.m
	shape=binds[person*9+8]
	active.support=.0
	var facing_before:=active.facing
	if straight(m,action):
		active.previous=world.origin
		active.bottom=world.origin.y
		active.using_clip=true
		return false
	var from_idle:=active.using_clip and active.moving<.044
	if active.using_clip:
		active.using_clip=false
		fresh=true
	var a:=active.left
	var b:=active.right
	sample(m,a,0,phase)
	sample(m,b,1,fposmod(phase+.5,1.))
	if from_idle:
		# The first frame of IK still owns last frame's footprints.
		# Seeding the shoes at this frame's heading makes both toes slide.
		var delta:=angle_difference(facing_before,yaw)
		for foot in [a,b]:
			foot.origin=position+(foot.desired-position).rotated(delta)
			foot.heading=foot.aim-delta
			foot.turn=-delta
	settle()
	if active.drive<-.001 or active.rest:
		brake_heel(a)
		brake_heel(b)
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
	# Unlock both knees to absorb braking and the change of support.
	desired-=.018*absf(active.spin)+.012*absf(active.drive)+.007*active.support*active.support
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
