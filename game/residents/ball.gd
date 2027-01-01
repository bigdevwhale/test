extends RefCounted
## A small, two-person kickabout. The place manager reserves the strip, while
## this object owns one ball. The pair share it without a cycle of references.
const RADIUS:=.107
const GRAVITY:=9.81
const STRIKE:=14.
const RECOVER:=24.
const TRAP:=31.
const PLANT:=35.
const END:=40.
const U:=Vector3.UP
const REST:=0
const WINDUP:=1
const FLY:=2
const RECEIVE:=3

static var sample:AudioStreamWAV
var impact:=.0
var last_frame:=-1
var ready:=false
var owner:=0
var state:=REST
var age:=.0
var waiting:=.817
var frames:=Vector2.ZERO
var rates:=Vector2(25.,25.)
var sizes:=Vector2.ONE
var direction:=Vector2.RIGHT
var spots:=[Vector2.ZERO,Vector2.ZERO]
var catches:=[Vector2.ZERO,Vector2.ZERO]
var marks:=[Transform3D.IDENTITY,Transform3D.IDENTITY]
var rough:=false
var drag:=1.52
var spring:=.46
var charge:=.0
var passes:=0
var returns:=0
var player_lock:=.0
var thanks:=.0
var roll:=Basis.IDENTITY
var position:=Vector3.ZERO
var from:=Vector2.ZERO
var axis:=Vector2.RIGHT
var length:=.0
var speed:=.0
var arrival:=.0
var duration:=.0
var altitude:=.0
var vertical:=.0
var distance:=.0
var field:=PackedFloat32Array()

## A short ball impact. Damped shell resonance under a soft noise burst, no
## loops and no audio node per yard. Footfalls reassign all three parameters.
static func impact_sample()->AudioStreamWAV:
	if sample:return sample
	var hz:=22050
	var frames_count:=int(.146*hz)
	var bytes:=PackedByteArray()
	bytes.resize(frames_count*2)
	var rng:=RandomNumberGenerator.new()
	rng.seed=40173
	var noise:=.0
	for i in frames_count:
		var t:=float(i)/hz
		noise=lerpf(noise,rng.randf_range(-1.,1.),.367)
		var pulse:=TAU*(87.8*t+.552*(1.-exp(-83.*t)))
		var shell:=.47*sin(pulse)*exp(-38.*t)+.19*sin(2.36*pulse)*exp(-54.*t)
		var knock:=noise*(.67*exp(-154.*t)+.148*exp(-43.*t))
		var envelope:=smoothstep(.0,.00084,t)*(1.-smoothstep(.119,.146,t))
		bytes.encode_s16(i*2,roundi(clampf((shell+knock)*envelope,-.97,.97)*32767.))
	sample=AudioStreamWAV.new()
	sample.mix_rate=hz
	sample.format=AudioStreamWAV.FORMAT_16_BITS
	sample.data=bytes
	return sample

func sound(p)->void:
	var force:=impact
	impact=.0
	if force<.15 or DisplayServer.get_name()=="headless" or not p.social.allowed():return
	if p.road_origin.distance_squared_to(Vector2(position.x,position.z))>64.:return
	if force>.61 and p.social.street.hit("kick%d"%(1+passes%4),position,-10.4+5.4*force,.964+.073*sin(charge+passes*4.)):return
	for channel:AudioStreamPlayer3D in p.social.steps:
		if channel.playing or not channel.is_inside_tree():continue
		var view:=channel.get_viewport()
		if not view or not view.get_camera_3d():return
		channel.stream=impact_sample()
		channel.global_position=position
		channel.pitch_scale=(.911 if rough else 1.079)+.068*force+.047*sin(charge+passes*4.)
		channel.volume_db=(-23.5 if rough else -21.2)+12.8*force+p.social.street.outside
		channel.play()
		return

static func at(q:Vector2,y:float)->Vector3:
	return Vector3(q.x,y,q.y)

static func level(p,q:Vector2)->float:
	return p.visible_ground(q) if p.has_method("visible_ground") else p.height(q)

func feet(i:int)->Vector2:
	return direction if i==0 else -direction

func setup(p,a,b)->void:
	direction=a.xz.direction_to(b.xz)
	var middle:Vector2=a.xz.lerp(b.xz,.5)
	var surface:String=p.player.town.surface(middle.x,middle.y,p.height(middle))
	rough=surface=="grass" or surface=="dirt"
	drag=1.87 if rough else 1.24
	spring=.391 if rough else .588
	charge=a.energy*TAU
	waiting=.37+.81*a.energy
	owner=1 if a.energy>.593 else 0
	for i in 2:
		var actor=a if i==0 else b
		var forward:=feet(i)
		var right:=-forward.orthogonal()
		var size:float=p.models.motion.sizes[actor.kind]*actor.size
		sizes[i]=size
		var touch:Vector2=actor.xz+right*(.151*size)+forward*(.347*size+RADIUS)
		spots[i]=touch
		catches[i]=touch+forward*.101*size
		var point:=middle+right*.592
		var slope:float=(level(p,point+forward*.108)-level(p,point-forward*.108))/.216
		var facing:=Basis(U,atan2(forward.x,forward.y))*Basis(Vector3.RIGHT,-atan(slope))
		marks[i]=Transform3D(facing,at(point,level(p,point)+.007))
	position=at(spots[owner],level(p,spots[owner])+RADIUS)
	ready=true

func launch(p,target:int,returned:bool)->void:
	owner=target
	state=FLY
	age=.0
	from=Vector2(position.x,position.z)
	length=from.distance_to(catches[owner])
	axis=from.direction_to(catches[owner])
	# End on the receiving foot with just enough speed to cushion the ball.
	# Launch velocity follows from rolling resistance and pass length.
	var energy:=.5+.5*sin(passes*3.747+charge)
	arrival=.73+.248*energy
	speed=sqrt(arrival*arrival+2.*drag*length)
	duration=2.*length/(speed+arrival)
	distance=.0
	altitude=maxf(.0,position.y-level(p,from)-RADIUS)
	vertical=minf(1.81 if returned else .328+1.327*energy*energy,duration*1.67)
	# Sample the same walkable ground as the players. Reuse this compact
	# profile for all physics substeps, even on a long or slow frame.
	field.resize(1+maxi(3,ceili(length/.169)))
	for j in field.size():
		var q:Vector2=from.lerp(catches[owner],float(j)/(field.size()-1))
		field[j]=level(p,q)
	passes+=1
	impact=maxf(impact,clampf(speed*.241,.632,1.))

func bounce(dt:float)->void:
	if altitude<=.00001 and vertical<=.0:return
	var time_to_floor:=(vertical+sqrt(vertical*vertical+2.*GRAVITY*altitude))/GRAVITY
	var air:=minf(dt,time_to_floor)
	altitude=maxf(.0,altitude+vertical*air-.5*GRAVITY*air*air)
	vertical-=GRAVITY*air
	if time_to_floor<=dt:
		altitude=.0
		impact=maxf(impact,clampf(-vertical*.318,.0,.68))
		vertical=-vertical*spring
		if vertical<.234:vertical=.0
		elif dt-air>.00001:bounce(dt-air)

func spin(q:Vector2,ground:float,step:Vector2,slip:float)->void:
	var path:=step.length()
	if path>.000001:
		var around:=Vector3(step.y,.0,-step.x)/path
		roll=(Basis(around,slip*path/RADIUS)*roll).orthonormalized()
	position=at(q,ground+RADIUS+altitude)

func travel(dt:float)->void:
	bounce(dt)
	var progress:=clampf(age/duration,.0,1.)
	var old:=distance
	distance=minf(length,age*(speed-.5*drag*age))
	if progress>=1.:distance=length
	var f:=distance/maxf(.001,length)*(field.size()-1)
	var j:=mini(floori(f),field.size()-2)
	var ground:=lerpf(field[j],field[j+1],f-j)
	var anticipation:=minf(.309,duration*.43)
	var lift:=smoothstep(.0,anticipation,age+anticipation-duration)
	frames[owner]=lerpf(RECOVER,TRAP,lift)
	# Dampen the very last small bounce against the receiving instep.
	altitude=minf(altitude,maxf(.0,duration-age)*.764)
	spin(from+axis*distance,ground,axis*(distance-old),.66 if altitude>.006 else 1.)
	if progress>=1.:
		state=RECEIVE
		age=.0
		vertical=.0
		altitude=.0
		frames[owner]=TRAP
		impact=maxf(impact,.34)

func advance(p,a,dt:float)->void:
	age+=dt
	thanks=maxf(.0,thanks-dt)
	player_lock=maxf(.0,player_lock-dt)
	for i in 2:
		if frames[i]>=STRIKE and frames[i]<RECOVER:
			frames[i]=minf(RECOVER,frames[i]+dt*rates[i])
	match state:
		REST:
			if age<waiting or a.held_for>.0 or a.other.held_for>.0:return
			state=WINDUP
			frames[owner]=.0
			rates[owner]=clampf(24.6/sizes[owner],21.,32.)
			age=.0
		WINDUP:
			frames[owner]=age*rates[owner]
			if frames[owner]>=STRIKE:
				frames[owner]=STRIKE
				launch(p,1-owner,false)
		FLY:
			travel(dt)
		RECEIVE:
			var pull:=sizes[owner]*.202/arrival
			var t:=clampf(age/pull,.0,1.)
			var u:=1.-(1.-t)*(1.-t)
			frames[owner]=lerpf(TRAP,PLANT,u)
			var q:Vector2=catches[owner].lerp(spots[owner],u)
			var step:=q-Vector2(position.x,position.z)
			spin(q,level(p,q),step,1.)
			if age>pull:
				frames[owner]=lerpf(PLANT,END,smoothstep(.0,.303,age-pull))
			if age>pull+.303:
				frames[owner]=.0
				state=REST
				age=.0
				waiting=.249+.869*pow(.5+.5*sin(passes*4.29+charge),2.)

func on_foot(p)->bool:
	return p.player.active and not p.road_user and p.player.outing.mode=="" and not p.player.on_tower and p.player.seat.is_empty() and p.player.town.wheel.embarked<0

func can_return(p,_a,eye:Vector3,direction_to_ball:Vector3)->bool:
	if not ready or state!=FLY or player_lock>.0 or not on_foot(p):return false
	if distance<.224 or length-distance<.224:return false
	var ray:=position-eye
	if ray.length_squared()>6.25 or ray.y>-.36:return false
	if p.road_origin.distance_squared_to(Vector2(position.x,position.z))>1.82:return false
	return direction_to_ball.dot(ray.normalized())>.939

func return_pass(p,a,eye:Vector3,direction_to_ball:Vector3)->bool:
	if not can_return(p,a,eye,direction_to_ball):return false
	give_back(p,a if a.joint_order==0 else a.other)
	return true

func give_back(p,a,deflect:=false)->void:
	var xz:=Vector2(position.x,position.z)
	var next:=0 if xz.distance_squared_to(catches[0])>xz.distance_squared_to(catches[1]) else 1
	if deflect and xz.distance_squared_to(catches[1-owner])>.729:next=1-owner
	frames[owner]=.0
	player_lock=1.37
	launch(p,next,true)
	returns+=1
	a.react("nod",.93,p.road_origin)
	if thanks<=.0 and p.social.priority<=.0:
		p.social.say(a,"thanks",true)
		thanks=12.

func auto_pass(p,a)->void:
	if state!=FLY or player_lock>.0 or distance<.204 or length-distance<.204:return
	var q:=Vector2(position.x,position.z)
	if p.road_origin.distance_squared_to(q)>.183 or not on_foot(p):return
	var dy:float=position.y-p.player.position.y
	if dy<-.126 or dy>.536 or altitude>.317:return
	if p.player.vel.length()>.24:give_back(p,a)
	elif p.road_origin.distance_squared_to(q)<.068:give_back(p,a,true)

func show(p,id:int)->void:
	var motion=p.models.motion
	var tint:=motion.COLOURS[(id&7)].srgb_to_linear() as Color
	tint.a=-1.
	# Manual weather changes also move a resting ball and both court markers.
	if p.has_method("visible_ground"):
		position.y=p.visible_ground(Vector2(position.x,position.z))+RADIUS+altitude
		for i in 2:
			var q:Vector3=marks[i].origin
			marks[i].origin.y=p.visible_ground(Vector2(q.x,q.z))+.007
	p.models.add(motion.props.football,Transform3D(roll,position),tint,id)
	var prop:int=motion.props.marker if rough else motion.props.chalk
	for i in 2:p.models.add(prop,marks[i],tint,id^(0x10000000*i))

func tick(p,a,dt:float)->void:
	if not a.other or not p.models.motion.enabled or p.models.motion.kick_samples<=0:return
	# Update the pair exactly once even if the second player enters view first.
	if last_frame!=p.models.tick:
		last_frame=p.models.tick
		var adult=a if a.joint_order==0 else a.other
		if not ready:setup(p,adult,adult.other)
		var left:=clampf(dt,.0,.313)
		while left>.00001:
			var step:=minf(left,.016)
			advance(p,adult,step)
			auto_pass(p,adult)
			left-=step
		if impact>.0:sound(p)
		show(p,adult.get_instance_id())
	a.job="ball"
	a.pace=.0
	a.run=.0
	a.facing=feet(a.joint_order)
	a.look=atan2(a.facing.x,a.facing.y)

func pose(a,style:Dictionary)->void:
	if not ready:return
	var toward:Vector2=Vector2(position.x,position.z)-a.xz
	var yaw:=wrapf(atan2(toward.x,toward.y)-a.look,-PI,PI)
	var pitch:=clampf(atan2(position.y-a.y-a.eyes_high,toward.length())*.729,-.629,-.05)
	var glance:=smoothstep(.0,.42,a.greet_left)
	style.mode="ball"
	style.strike=frames[a.joint_order]/END
	style.pitch=lerpf(pitch,a.tilt,glance)
	style.gaze=lerpf(clampf(yaw,-.675,.675),a.gaze,glance)
	style.smile=maxf(float(style.get("smile",.0)),.22+.429*glance)
	a.body_yaw=.0

