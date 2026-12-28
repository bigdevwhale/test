extends RefCounted
## A short powered flight. Store the arc in world space so the bird doesn't
## follow every bump in the lawn. Ground clearance is checked before takeoff.
const LEAP:=.123
const SETTLE:=.198
var leap:=LEAP
var start:=Vector2.ZERO
var finish:=Vector2.ZERO
var bow:=Vector2.ZERO
var floor0:=.0
var floor1:=.0
var apex:=.0
var duration:=.0
var elapsed:=.0
var rate:=.0
var bias:=.0
var airborne_start:=false
var climb:=.0

func plan(a,end:Vector2,level:float,sweep:float,altitude:float,rhythm:float,urgent:=false)->void:
	leap=.054 if urgent else LEAP
	start=a.xz
	finish=end
	floor0=a.floor_y
	floor1=level
	bow=start.direction_to(finish).orthogonal()*sweep
	apex=altitude
	rate=rhythm
	duration=clampf(.594+start.distance_to(finish)*.147+altitude*.091,.923,2.104)
	airborne_start=a.height>.01
	climb=a.height
	bias=a.flap if airborne_start else .08
	elapsed=leap if airborne_start else .0

func fraction(time:float)->float:
	return clampf((time-leap)/duration,.0,1.)

func place(t:float)->Vector2:
	# Two feet push together. The final braking stroke leaves a little
	# forward motion for the landing step rather than a vertical drop.
	var u:=t*(.507+t*(1.834-1.341*t))
	if airborne_start or leap<LEAP:u=t*(1.06+t*(.708-.768*t))
	return start.lerp(finish,u)+bow*(4.*u*(1.-u))

func altitude(t:float)->float:
	var rise:=4.*t*(1.-t)
	var flare:=1.-.392*smoothstep(.647,.983,t)
	return lerpf(floor0+climb,floor1,t)+rise*apex*flare

func sample(time:float)->Vector3:
	var t:=fraction(time)
	var q:=place(t)
	return Vector3(q.x,altitude(t),q.y)

func update(a,dt:float)->bool:
	elapsed+=dt
	var t:=fraction(elapsed)
	var to_landing:=duration+leap-elapsed
	var q:=place(t)
	var axis:=place(minf(1.,t+.04))-place(maxf(.0,t-.04))
	var desired:=atan2(axis.x,axis.y)
	var rate_yaw:=13.2 if elapsed<leap else 8.44
	var turn:=wrapf(desired-a.yaw,-PI,PI)
	a.yaw=wrapf(a.yaw+clampf(turn,-dt*rate_yaw,dt*rate_yaw),-PI,PI)
	a.velocity=(q-a.xz)/maxf(.00001,dt)
	a.xz=q
	var turn_amount:=smoothstep(.0,.21,t)*(1.-smoothstep(.66,.93,t))
	var bank:=clampf(bow.dot((finish-start).orthogonal().normalized())*.24,-.384,.384)
	a.bank=lerpf(a.bank,-bank*turn_amount,1.-exp(-dt*12.))
	a.airborne=elapsed>leap and to_landing>.0
	if not airborne_start and elapsed<leap+.17:
		a.state="takeoff"
	elif to_landing>.286:a.state="fly"
	else:a.state="land"
	var press:=smoothstep(.0,leap*.63,elapsed)*(1.-smoothstep(leap*.63,leap+.047,elapsed))
	var landing:=smoothstep(-SETTLE,.0,to_landing)
	var braking:=1.-smoothstep(.011,.34,to_landing)
	var on_ground:=smoothstep(.0,.094,-to_landing)*(1.-smoothstep(.094,SETTLE,-to_landing))
	a.crouch=(.89*press if not airborne_start else .0)+.694*on_ground
	a.tuck=smoothstep(.05,.268,elapsed-leap)*(1.-braking)
	if airborne_start:a.tuck=1.-braking
	a.fan=clampf(.337+braking*.783+press*.36,.0,1.)*landing
	a.wing=(1. if airborne_start else smoothstep(.032,leap+.082,elapsed))*landing
	var cycle:=maxf(.0,elapsed-leap+.025)
	a.flap=bias+PI*.5+TAU*(rate*cycle+.24*(1.-exp(-7.23*cycle)))
	a.glide=.712*turn_amount if duration>1.38 else .0
	a.glide*=1.-smoothstep(.28,.62,absf(bow.length()))
	# Crouch before the jump, flare while there is space for the tail,
	# then level off as the toes take the load. Avoid kicking the tail
	# through the ground during the last braking stroke.
	var clearance:=(1. if airborne_start else smoothstep(leap,leap+.104,elapsed))*smoothstep(.0,.135,to_landing)
	a.lift=(-.069-.214*clearance)*(1.-smoothstep(.0,.28,t))*smoothstep(.0,leap,elapsed)
	a.lift-=(.071+.381*clearance)*braking*landing
	a.walk=.0
	a.alert=.0
	if elapsed<duration+leap+SETTLE:return false
	a.crouch=.0
	a.lift=.0
	a.bank=.0
	a.height=.0
	a.velocity=Vector2.ZERO
	return true



