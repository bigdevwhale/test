extends RefCounted
## The locomotion atlas is immutable. A narrow, transient texture contains only
## the people who are doing something, including their arm and stair contacts.
## No skeleton nodes, AnimationPlayers or cameras per person.
const Props=preload("res://game/residents/props.gd")
const Feet=preload("res://game/residents/motion_feet.gd")
const PATH:="res://data/resident_motion.bin"
const SKATING:="res://data/resident_skate.bin"
const SKATE_FRAMES:=131
const R:=Vector3.RIGHT
const U:=Vector3.UP
const B:=Vector3.BACK
const O:=Vector3.ZERO
const ACTIVE:=192
const WIDTH:=48 # 3 state, 18 arm, 1 torso, 24 leg and 2 floor samples
const CLASP_RADIUS:=.0285
const LEFT:=0
const RIGHT:=1
const COLOURS:=[
	Color("4f8379"),Color("c67853"),Color("a75050"),Color("738398"),
	Color("39475c"),Color("c0986e"),Color("877897"),Color("536046")]
var enabled:=false
var has_walk:=false
var feet:=Feet.new()
var stride:=PackedFloat32Array()
var joints:=PackedVector3Array()
var sizes:=PackedFloat32Array()
var ankles:=PackedVector3Array()
var soles:=PackedFloat32Array()
var lift_y:=.0
var heights:=PackedFloat32Array()
var source:Image
var atlas:Image
var poses:=preload("res://game/residents/pose_atlas.gd").new(WIDTH,ACTIVE)
var states:=poses.image
var texture:ImageTexture
var walk_samples:=48
var stand_samples:=32
var sit_samples:=16
var run_samples:=48
var lower_samples:=24
var bike_samples:=32
var kick_samples:=0
var riders:=PackedInt32Array()
var boards:=PackedVector3Array()
var skate_rows:=PackedInt32Array()
var span:=0
var variants:=0
var props:={}
var active:=0
var pointing:={}
var last_points:={}
var clock:=.0
# Temporary values during a single draw. Not retained by the crowd.
var row:=0
var bind:=0
var walking:=.0
var resting:=.0
var pace:=.0
var other:=.0
var extra:=.0
var seat:=-1.
var arm_mask:=0
var umbrella:=false
var umbrella_hand:=RIGHT
var paired_hand:=-1
var curl:=Vector2.ZERO
var arm_bend:=O
var grip_change:=Basis.IDENTITY
var wrist:=O
var forearm:=U
var tint:=Color.WHITE
var who:=-1
var m:=Transform3D.IDENTITY
var stature:=1.
var clearance:=.0
var left_space:=.0

func setup(skin:Image,people:int,seasons:int,walk:int,stand:int,sit:int,tall:PackedFloat32Array,shared:Dictionary)->bool:
	source=skin
	heights=tall
	variants=people
	walk_samples=walk
	stand_samples=stand
	sit_samples=sit
	texture=ImageTexture.create_from_image(states)
	shared.resident_state=texture
	shared.postures=shared.skin
	shared.posture_rows=Vector4.ONE
	if not FileAccess.file_exists(PATH):return false
	var f:=FileAccess.open(PATH,FileAccess.READ)
	if not f:return false
	var signature:=f.get_buffer(4).get_string_from_ascii()
	if signature not in ["MOT2","MOT3"]:return false
	if f.get_32()!=people or f.get_32()!=seasons or f.get_32()!=21:return false
	run_samples=f.get_32()
	lower_samples=f.get_32()
	bike_samples=f.get_32()
	kick_samples=f.get_32() if signature=="MOT3" else 0
	span=run_samples+lower_samples+bike_samples+4
	if kick_samples>0:span+=kick_samples+1
	var rows:=span*people*seasons
	var bytes:=rows*63*16
	var header:=64 if signature=="MOT3" else 60
	var base_bytes:=header+people*4+seasons*people*100+bytes
	var feet_bytes:=base_bytes+4+people*seasons*208
	var walk_bytes:=(walk+1)*people*seasons*63*16
	var fitted:=feet_bytes+4+walk_bytes+people*seasons*Feet.LEVELS*Feet.CURLS*4
	if rows<1 or rows>16384 or f.get_length() not in [base_bytes,feet_bytes,fitted]:return false
	var digest:=HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	digest.update(source.get_data())
	var skin_id:=digest.finish()
	if f.get_buffer(32)!=skin_id:return false
	stride=f.get_buffer(people*4).to_float32_array()
	joints=f.get_buffer(seasons*people*96).to_vector3_array()
	sizes=f.get_buffer(seasons*people*4).to_float32_array()
	var pixels:=f.get_buffer(bytes)
	# A MOT3 without the optional sole table falls back to the walking cycle
	# on stairs. Earlier pedestrian packs can still use their embedded gait.
	if f.get_length()>base_bytes:
		if f.get_buffer(4).get_string_from_ascii()!="STP1":return false
		ankles=f.get_buffer(people*seasons*108).to_vector3_array()
		soles=f.get_buffer(people*seasons*100).to_float32_array()
	# Override just the walking rows. All shader paths, wrist targets and
	# contact shadows still address the same immutable texture and phase.
	if f.get_length()>feet_bytes:
		if f.get_buffer(4).get_string_from_ascii()!="WLK2":return false
		var gait:=Image.create_from_data(63,(walk+1)*people*seasons,false,Image.FORMAT_RGBAF,f.get_buffer(walk_bytes))
		feet.table=f.get_buffer(people*seasons*Feet.LEVELS*Feet.CURLS*4).to_float32_array()
		for i in people*seasons:
			skin.blit_rect(gait,Rect2i(0,i*(walk+1),63,walk+1),Vector2i(0,i*(walk+stand+sit+4)))
		has_walk=true
	if FileAccess.file_exists(SKATING):
		var riding:=skate_pixels(skin_id,rows,seasons)
		if not riding.is_empty():
			pixels.append_array(riding)
			rows+=riders.size()*seasons*SKATE_FRAMES
	atlas=Image.create_from_data(63,rows,false,Image.FORMAT_RGBAF,pixels)
	shared.postures=ImageTexture.create_from_image(atlas)
	shared.posture_rows=Vector4(run_samples,lower_samples,bike_samples,kick_samples)
	enabled=true
	return true

func skate_pixels(skin_id:PackedByteArray,base:int,seasons:int)->PackedByteArray:
	var f:=FileAccess.open(SKATING,FileAccess.READ)
	var none:=PackedByteArray()
	if not f or f.get_length()<56 or f.get_buffer(4).get_string_from_ascii()!="SKT1":return none
	if f.get_32()!=variants or f.get_32()!=seasons or f.get_32()!=21:return none
	var n:=f.get_32()
	if n<1 or n>variants or f.get_32()!=SKATE_FRAMES or f.get_buffer(32)!=skin_id:return none
	var rows:=n*SKATE_FRAMES*seasons
	var bytes:=rows*63*16
	if base+rows>16384 or f.get_length()!=56+4*n+12*SKATE_FRAMES+bytes:return none
	var cast:=f.get_buffer(n*4).to_int32_array()
	var offsets:=PackedInt32Array()
	offsets.resize(variants*seasons)
	for i in cast.size():
		if cast[i]<0 or cast[i]>=variants or offsets[cast[i]]!=0:return none
		for layer in seasons:offsets[cast[i]+layer*variants]=base+(layer*n+i)*SKATE_FRAMES
	skate_rows=offsets
	riders=cast
	boards=f.get_buffer(SKATE_FRAMES*12).to_vector3_array()
	return f.get_buffer(bytes)

func can_skate(kind:int)->bool:
	return enabled and kind>=0 and kind<skate_rows.size() and skate_rows[kind]>0

func begin()->void:
	poses.begin(Engine.get_frames_drawn())
	active=0
	feet.begin()
	var old:=last_points
	last_points=pointing
	pointing=old
	pointing.clear()
	clock=fmod(Time.get_ticks_msec()*.001,3600.)

func finish()->void:
	if active>0:texture.update(states)

static func hand_busy(mode:String)->bool:
	return mode in ["phone","photo","selfie","call","cup","leash","read","bag","watch","stroller","bike","ball","angler","on_bus","skate","painter","vendor","customer","keeper","fetch","chess","guitar","applaud","grain"]

static func leash_grip()->Vector3:
	return Vector3(-.302,1.103,.308)

func leash_point(position:Vector3,yaw:float,kind:int,k:float)->Vector3:
	var h:=heights[kind]/1.748
	return position+Basis(U,yaw)*((leash_grip()*h+Props.LEAD)*k)

## Rod and reel share this transform with the fishing scene. The origin is at
## the cork grip and local +Z follows the pole. Include model height here so
## animation and tackle use the same scale before the person's world matrix.
func rod_pose(kind:int,action:Dictionary)->Transform3D:
	var h:=heights[kind]/1.748
	var axis:=Basis(U,float(action.get("rod_yaw",.0)))*Basis(R,-float(action.get("rod_pitch",.18)))
	var p:=Vector3(-.074,1.137,.317)
	p=p.lerp(Vector3(-.183,1.534,.203),float(action.get("cast",.0)))
	p=p.lerp(Vector3(-.063,1.315,.437),float(action.get("flick",.0)))
	p=p.lerp(Vector3(-.154,1.376,.213),float(action.get("hook",.0)))
	return Transform3D(axis.scaled(Vector3.ONE*h),p*h)

static func at(image:Image,index:int,pose:float,p:Vector3)->Vector3:
	var i:=floori(pose)
	var f:=pose-i
	var x:=index*3
	var a:=image.get_pixel(x,i).lerp(image.get_pixel(x,i+1),f)
	var b:=image.get_pixel(x+1,i).lerp(image.get_pixel(x+1,i+1),f)
	var c:=image.get_pixel(x+2,i).lerp(image.get_pixel(x+2,i+1),f)
	return Vector3(a.r*p.x+a.g*p.y+a.b*p.z+a.a,b.r*p.x+b.g*p.y+b.b*p.z+b.a,c.r*p.x+c.g*p.y+c.b*p.z+c.a)

func carried(index:int,p:Vector3)->Vector3:
	var result:=O
	if extra<.999:
		if pace>.001:result+=at(source,index,walking,p)*pace
		if pace<.999:result+=at(source,index,resting,p)*(1.-pace)
	if extra>.001:return result.lerp(at(atlas,index,other,p),extra)
	return result

func write_joint(slot:int,p:Vector3,at_bind:Vector3,basis:Basis)->void:
	var d:=p-basis*at_bind
	var x:=3+slot*3+(1 if slot>=6 else 0)
	states.set_pixel(x,row,Color(basis.x.x,basis.y.x,basis.z.x,d.x))
	states.set_pixel(x+1,row,Color(basis.x.y,basis.y.y,basis.z.y,d.y))
	states.set_pixel(x+2,row,Color(basis.x.z,basis.y.z,basis.z.z,d.z))

## A hip bag projects beyond the coat. Rotate the resting arm as one chain
## about the shoulder, preserving wrist roll and sleeve length at every stride.
static func bag_space(kind:int,layer:int,swing:float)->float:
	if layer==1 and kind in [5,7,19]:return .211+.063*swing
	if layer!=0:return .0
	match kind:
		5:return .132+.054*swing
		7:return .244+.052*swing
		10,19,21:return .223+.061*swing
		16:return .079+.077*swing
	return .0

func free_sleeve(hand:=RIGHT)->void:
	var shoulder:=carried(5+hand*8,joints[bind+hand*3])
	var rotation:=Basis(B,left_space if hand==LEFT else -clearance)
	for i in 3:
		var j:=6+hand*8+i
		var p:=joints[bind+hand*3+i]
		var at_p:=carried(j,p)
		var orientation:=Basis(carried(j,p+R)-at_p,carried(j,p+U)-at_p,carried(j,p+B)-at_p)
		write_joint(hand*3+i,shoulder+rotation*(at_p-shoulder),p,rotation*orientation)
	arm_mask|=1<<hand

## Solve a shoulder/elbow/wrist chain for a target at the crease of the palm.
## Unreached targets return the point actually in the hand. Objects use it too.
func hold(hand:int,target:Vector3,fingers:Vector3,thumb:Vector3,close:float,amount:=1.,elbow_hint:=O,radius:=.026,axial:=false,pinch:=O,handle:=.0,offset:=Vector3.INF,keep_axis:=false)->Vector3:
	var s:=1. if hand==LEFT else -1.
	var slot:=hand*3
	var j:=bind+slot
	var local:=joints[j]
	var upper:=joints[j+1]-local
	var lower:=joints[j+2]-joints[j+1]
	var shoulder:=carried(5+hand*8,local)
	var knuckle:=joints[bind+6]
	knuckle.x=-s*knuckle.x
	var grip:=knuckle-joints[j+2]+(offset if offset!=Vector3.INF else Vector3(-s*radius,.005,.0)*stature)
	var y:=-fingers.normalized()
	var x:=y.cross(thumb).normalized()
	var facing:=Basis(x,y,x.cross(y))
	var intended:=facing
	var pole:=Vector3(s*.42,-.75,-.89) if elbow_hint==O else elbow_hint
	if amount<.999:
		var a:=carried(8+hand*8,joints[j+2])
		var b:=carried(7+hand*8,joints[j+1])
		var fx:=carried(8+hand*8,joints[j+2]+R)-a
		var fy:=carried(8+hand*8,joints[j+2]+U)-a
		var rest:=Basis(fx,fy,fx.cross(fy)).orthonormalized()
		var space:=left_space if hand==LEFT else -clearance
		if absf(space)>.001:
			var outside:=Basis(B,space)
			a=shoulder+outside*(a-shoulder)
			b=shoulder+outside*(b-shoulder)
			rest=outside*rest
		if -facing.y.y>.79 and rest.y.y>.15:
			# Raise the palm through the forward arc. A near half-turn has
			# two equally short solutions, one of them behind the shoulder.
			var halfway:=Basis(R,-1.552)
			facing=rest.slerp(halfway,amount*2.) if amount<.5 else halfway.slerp(facing,amount*2.-1.)
		else:
			facing=rest.slerp(facing,amount)
		var lift:=smoothstep(-.116,.118,target.y-shoulder.y)
		var arc:=.084+.175*lift*(1.-smoothstep(.078,.39,target.z-shoulder.z))
		target=(a+facing*grip).lerp(target,amount)+sin(PI*amount)*Vector3(s*.071,.0,arc)*stature
		pole=(b-shoulder).normalized().lerp(pole,amount)
	var l1:=upper.length()
	var l2:=lower.length()
	var elbow:=O
	if pinch!=O:
		# For a brush the target is its tip. Include the hand and brush in the
		# distal segment and solve for the elbow. This preserves the channel
		# through the fingers and allows the wrist to stay almost straight.
		grip=knuckle-joints[j+2]+pinch*stature
		var shaft:=Vector3(.0,-.47,1.).normalized()
		var arm_local:=Vector3(.123,-.933,.301).normalized()
		var distal:=arm_local*l2+grip+shaft*handle*stature
		var delta:=target-shoulder
		var d:=clampf(delta.length(),absf(distal.length()-l1)+.001,distal.length()+l1-.001)
		var length:=(d*d+l1*l1-distal.length_squared())/(2.*d)
		var along:=delta.normalized()
		var side:=pole.slide(along).normalized()
		elbow=shoulder+along*length+side*sqrt(maxf(.0,l1*l1-length*length))
		var goal_axis:=(shoulder+along*d-elbow).normalized()
		var local_axis:=distal.normalized()
		var local_side:=shaft.slide(local_axis).normalized()
		var stroke:=thumb.slide(goal_axis).normalized()
		if stroke.length_squared()<.95:stroke=U.slide(goal_axis).normalized()
		var from_pen:=Basis(local_axis,local_side,local_axis.cross(local_side))
		facing=Basis(goal_axis,stroke,goal_axis.cross(stroke))*from_pen.transposed()
		forearm=facing*arm_local
		wrist=elbow+forearm*l2
	for step in (2 if pinch==O else 0):
		if hand==paired_hand:
			# As shoulders counter-rotate, offer the palm a little farther
			# forward before the limiting arm would lose its partner's hand.
			var room:=(target-facing*grip).distance_to(shoulder)-(l1+l2)*.983
			if room>.0:
				var toward:=(target-shoulder).normalized()
				var present:=(facing*grip).normalized()
				var axis:=present.cross(toward)
				if axis.length_squared()>.0001:
					var adjust:=minf(.487,atan2(axis.length(),present.dot(toward)))
					facing=Basis(axis.normalized(),adjust*smoothstep(.0,.016,room)*amount)*facing
		var goal:=target-facing*grip
		var axis:=goal-shoulder
		var d:=clampf(axis.length(),(l1+l2)*.224,(l1+l2)*.996)
		axis=axis.normalized()
		var length:=(d*d+l1*l1-l2*l2)/(2.*d)
		var outward:=pole.slide(axis).normalized()
		elbow=shoulder+axis*length+outward*sqrt(maxf(.0,l1*l1-length*length))
		wrist=shoulder+axis*d
		forearm=(wrist-elbow).normalized()
		# A chosen grip may require an impossible wrist angle. Tilt the hand
		# towards the forearm, then resolve the elbow at the same target.
		var flexion:=forearm.slide(facing.x) if hand==paired_hand else forearm
		var separation:=(-facing.y).angle_to(flexion)
		if keep_axis or step>0 or separation<(.392 if axial else .589):break
		var normal:=(-facing.y).cross(flexion).normalized()
		if normal.length_squared()<.95:break
		facing=Basis(normal,separation-(.318 if axial else .51))*facing
	if amount<.999:
		grip_change=facing*intended.transposed()
		grip_change=grip_change.slerp(Basis.IDENTITY,smoothstep(.727,1.,amount))
	else:grip_change=Basis.IDENTITY
	arm_bend=elbow
	var arm_axis:=(elbow-shoulder).normalized()
	var first:=Basis(Quaternion(upper.normalized(),arm_axis))
	# Flex about a consistent elbow hinge. Rotating a hanging forearm directly
	# onto a nearly vertical one (phone to ear) can flip its roll by half a turn.
	var hinge:=forearm.cross(arm_axis)
	var bend:=smoothstep(.049,.347,hinge.length())
	if bend>.0:
		var turn:=first.x.slide(arm_axis).signed_angle_to(hinge,arm_axis)
		first=Basis(arm_axis,clampf(turn,-1.47,1.47)*bend*.864)*first
	var last:=Basis(Quaternion(first*lower.normalized(),forearm))*first
	# Carry pronation onto the radius. Preserve the wrist's cross-section in a
	# high grip and let the hand absorb a small, bounded remainder.
	var from:=last.z.slide(forearm)
	var toward:=facing.z.slide(forearm)
	var roll:=from.signed_angle_to(toward,forearm)
	last=Basis(forearm,roll-clampf(.24*roll,-.529,.529))*last
	write_joint(slot,shoulder,local,first)
	write_joint(slot+1,elbow,joints[j+1],last)
	write_joint(slot+2,wrist,joints[j+2],facing)
	arm_mask|=1<<hand
	curl[hand]=close*amount
	return wrist+facing*grip

func attach(figures,name:String,point:Vector3,orientation:=Basis.IDENTITY,who_id:=-1)->void:
	var world:=m*Transform3D(orientation,point)
	var paint:=tint
	paint.a=world.origin.y-m.origin.y
	figures.add(props[name],world,paint,who if who_id<0 else who_id)

func pram(figures,action:Dictionary,slope:float,phase:float,kind:int)->void:
	var scale:=clampf(stature,.862,1.072)
	var tilt:=Basis(R,-atan(slope))
	var chassis:=tilt.scaled(Vector3.ONE*scale)
	# Tilt about a point near the rear axle, placing both pairs of tyres on
	# the sampled incline without shearing them into ellipses.
	var pivot:=Vector3(.0,.0,.712)
	var off:=(pivot+U*(pivot.z*slope)-tilt*pivot)*scale-U*lift_y
	var turn:=float(action.get("distance",phase*figures.strides[kind]))/(Props.WHEEL_R*scale*m.basis.y.length())
	for hand in 2:
		var s:=1. if hand==LEFT else -1.
		var at_bar:=off+chassis*(Props.BAR*Vector3(s,1.,1.))
		hold(hand,at_bar,Vector3(-s*.075,-.48,.88),Vector3(-s,.19,.09),.78)
	attach(figures,"stroller",off,chassis)
	var wheels:=chassis*Basis(R,turn)
	attach(figures,"wheels",off+chassis*Props.HUB_REAR,wheels)
	# Use different slots for the two axles even if other prams arrive or leave.
	attach(figures,"wheels",off+chassis*Props.HUB_FRONT,wheels,who^0x10000000)

static func bike_distance(scale:float)->float:
	# A compact 42:20 gear covers about 4.47 m per pedal revolution.
	return TAU*Props.TYRE*scale*(42./20.)

static func bike_axes(slope:float,action:Dictionary)->Basis:
	var speed:=float(action.get("speed",3.9))
	var lean:=clampf(float(action.get("lean",.0)),-.21,.21)*smoothstep(.42,1.76,speed)
	return Basis(R,-atan(slope))*Basis(B,-lean)

func bicycle(figures,action:Dictionary,phase:float,scale:float)->void:
	var size:=Basis.IDENTITY.scaled(Vector3.ONE*scale)
	var angle:=phase*TAU
	var steer:=clampf(float(action.get("steer",.0)),-.36,.36)
	var steering:=Basis((Props.HEAD-Props.FRONT).normalized(),steer)
	var offset:=(Props.FRONT-steering*Props.FRONT)*scale
	var rollout:=scale*m.basis.y.length()
	var turn:=float(action.get("distance",phase*bike_distance(rollout)))/(Props.TYRE*rollout)
	var wheel:=Basis(R,turn)
	var crank:=Basis(R,angle)
	attach(figures,"cycle",O,size)
	attach(figures,"fork",offset,size*steering)
	attach(figures,"rim",Props.REAR*scale,size*wheel)
	attach(figures,"rim",Props.FRONT*scale,size*steering*wheel,who^0x10000000)
	attach(figures,"crank",Props.CRANK*scale,size*crank)
	for hand in 2:
		var s:=1. if hand==LEFT else -1.
		var at_bar:=offset+steering*(Props.GRIP*Vector3(s,1.,1.)*scale)
		var grip:=steering*Vector3(-s*.083,-.587,.81)
		var thumb:=steering*Vector3(-s,.119,.08)
		hold(hand,at_bar,grip,thumb,.873,1.,Vector3(s*.492,-.68,-.782))
		var pedal:=(Props.CRANK+crank*Props.PEDAL*s)*scale
		var tilt:=.061-.136*s*cos(angle-.92)
		attach(figures,"pedal",pedal,size*Basis(R,tilt),who if hand==LEFT else who^0x10000000)

## The line, float and reel all follow the same pole as the hands. Solve
## in the unbent torso frame so the back can follow a cast without pulling
## fingers off the grip. During release the free palm cradles the catch.
func angling(kind:int,action:Dictionary)->Vector2:
	var rod:=rod_pose(kind,action)
	var cast:=float(action.get("cast",.0))
	var flick:=float(action.get("flick",.0))
	var hook:=float(action.get("hook",.0))
	var care:=float(action.get("care",.0))
	var reel:=float(action.get("reel",.0))
	var lean:=.078-.232*cast+.171*flick-.116*hook+.042*care
	var twist:=-.185*cast+.109*flick-.083*hook+.092*care
	var pivot:=U*(.958*stature)
	var undo:=(Basis(U,twist)*Basis(R,lean)).transposed()
	states.set_pixel(21,row,Color(lean,twist,pivot.y,.0))
	var right:=pivot+undo*(rod.origin-pivot)
	var wrap:=rod.basis*Vector3(.512,-.709,.46)
	hold(RIGHT,right,undo*wrap,undo*rod.basis.z,.949,1.,Vector3(-.82,-.59,-.57))
	var crank:=rod*Vector3(.086,-.091+.048*cos(reel),.055+.048*sin(reel))
	var palm:=Vector3(.16,1.185,.43)*stature
	var target:=crank.lerp(palm,care)+R*(.055*stature*sin(PI*care))
	var left:=pivot+undo*(target-pivot)
	var fingers:=Vector3(-.43,-.34,.81).lerp(Vector3(-.205,.075,.966),care)
	var thumb:=Vector3(-.47,.882,.0).lerp(R,care)
	hold(LEFT,left,undo*fingers,undo*thumb,.934-.735*care,1.,Vector3(.736,-.752,-.371))
	return Vector2(-.84*twist,.92*lean)

## The handle is carried clear of a coat before the runner goes up.
## Only then does the canopy sweep in over the head. Reverse the same path
## to close, with the left or right hand chosen once for the walk.
func rain_cover(figures,action:Dictionary,kind:int,dye:int,open:float,phase:float,own:float,nearby:bool)->void:
	var head:=carried(4,joints[bind+7])
	var s:=1. if umbrella_hand==LEFT else -1.
	var scale:=clampf(stature,.929,1.04)*(.978+.047*own)
	var t:=float(action.get("time",clock))
	var lift:=smoothstep(.0,1.,float(action.get("umbrella_raise",.0)))
	var roof:=smoothstep(.237,.762,open)
	var settle:=smoothstep(.631,1.,open)
	var beat:=pace*sin(phase*TAU+.617)
	var turn:=.027*sin(.891*t+own*TAU)+.029*beat
	var crown:=heights[kind]+.51*(head.y-joints[bind+7].y)
	var high:=crown-scale*(.286+.217*settle-.214*lift*settle)
	var aim:=Vector3(s*(.313-.091*settle+.027*lift),.0,.327-.064*settle)
	aim*=stature
	aim.x+=head.x+.011*cos(1.47*t+own*TAU)
	aim.y=high+.009*beat+.005*sin(1.73*t)
	aim.z+=head.z
	var side:=s*(.097-(.223+.034*own)*settle+.113*lift*settle)
	var back:=.036-(.217+.043*own)*settle
	var axis:=Vector3(side+turn,1.,back+.016*sin(1.74*t)).normalized()
	var width:=1.
	var across:=.0
	if action.has("umbrella_target"):
		# A wider eight-panel canopy stays the same size even when the pair
		# switch to single file. Its rim, not the top of the tilted shaft,
		# determines which points on the ground will actually be sheltered.
		var k:=m.basis.y.length()
		scale=1.191/k
		width=1.332/1.191
		var share:=float(action.umbrella_share)
		var target:Vector3=action.umbrella_target-U*lift_y
		var reach:=share*smoothstep(.57,.98,open)
		var near:=1.-smoothstep(.883,1.08,Vector2(target.x,target.z).length()*2.*k)
		var opposite:=smoothstep(.0,.148,-s*target.x)
		across=opposite*reach
		var center:=Vector3(target.x+.007*beat,.0,target.z+.049*stature)
		var wider:=Vector3(center.x*(.852-.286*opposite),.0,.206+.083*opposite+.48*center.z)
		aim.x=lerpf(aim.x,wider.x,reach)
		aim.z=lerpf(aim.z,wider.z,reach)+.096*opposite*sin(PI*reach)
		var top:=maxf(crown,target.y)
		aim.y+=near*maxf(.0,top-high-scale*(.221+.124*settle-.044*lift))
		var tilt:=Vector3(center.x-wider.x,.598*scale,center.z-wider.z).normalized()
		axis=axis.lerp(tilt,reach).normalized()
	var rotate:=Basis(Quaternion(U,axis))
	var grasp:=rotate*Vector3(-s*(.356+.391*across),.024,.944-.232*across)
	var point:=hold(umbrella_hand,aim,grasp,axis,.916,smoothstep(.0,.211,open),Vector3(s*.611,-.781,-.616))
	var size:=scale*maxf(.012,smoothstep(.0,.186,open))
	var pole:=m*Transform3D(rotate.scaled_local(Vector3(width,1.,width)*size),point)
	if action.has("umbrella_target"):action.umbrella_pole=pole
	var pattern:=posmod(kind*131+dye*7+posmod(who,983)*1237,997)
	var colour:=Props.Rain.PALETTE[pattern%Props.Rain.PALETTE.size()] as Color
	colour=colour.srgb_to_linear()
	colour.a=float(floori(pattern/12.)%6)+.995*roof
	figures.add(props.canopy if nearby else props.canopy_low,pole,colour,who)

func foot_target(person:int,side:int,action:Dictionary)->Transform3D:
	var centre:Vector3=action.foot_l if side==0 else action.foot_r
	var pitch:=clampf(float(action.get("foot_l_pitch" if side==0 else "foot_r_pitch",.0)),-.72,.72)
	var sample:=clampf(12.+pitch/.06,.0,23.99999)
	var i:=floori(sample)+person*25
	var level:=lerpf(soles[i],soles[i+1],fposmod(sample,1.))
	return Transform3D(Basis(R,pitch),centre+U*level-B*ankles[person*9+8].y)

func leg_joint(start:Vector3,finish:Vector3,pole:Vector3)->Basis:
	var y:=start.normalized()
	var z:=B.slide(y).normalized()
	var rest:=Basis(y.cross(z),y,z)
	y=finish.normalized()
	z=pole.slide(y).normalized()
	return Basis(y.cross(z),y,z)*rest.transposed()

func pickup_offset(kind:int,action:Dictionary)->Vector3:
	# A deep squat brings the pelvis behind the ankles. Keep the rig origin
	# at the feet for the caller, including the ball's handoff transform.
	if ankles.is_empty():return O
	return -B*(.114*heights[kind]/1.748*clampf(float(action.get("down",.0)),.0,1.))

func board_steps(person:int,action:Dictionary,down:=.0,shift:=O)->void:
	var feet:Array[Transform3D]=[]
	var weight:=1.
	if down>.0:
		# Squat over planted feet. A pitched walking contact is preserved if
		# the dog reaches the owner during the very last step.
		for side in 2:
			var joint:=11+side*8
			var foot:=ankles[person*9+side*4+2]
			var at:=carried(joint,foot)
			var axes:=Basis(carried(joint,foot+R)-at,carried(joint,foot+U)-at,carried(joint,foot+B)-at)
			feet.append(Transform3D(axes.orthonormalized(),at-shift))
		lift_y=-.496*stature*down
	else:
		feet=[foot_target(person,LEFT,action),foot_target(person,RIGHT,action)]
		weight=smoothstep(.0,1.,float(action.stair))
	# Lower both hips together when the trailing leg is at full extension.
	for side in 2:
		var j:=person*9+side*4
		var reach:=(ankles[j].distance_to(ankles[j+1])+ankles[j+1].distance_to(ankles[j+2]))*.996
		var delta:Vector3=feet[side].origin-carried(0,ankles[j])
		lift_y=minf(lift_y,delta.y+sqrt(maxf(.001,reach*reach-delta.x*delta.x-delta.z*delta.z)))
	lift_y*=weight
	var flex:=Vector2.ZERO
	for side in 2:
		var j:=person*9+side*4
		var first:=9+side*8
		var start:=carried(0,ankles[j])
		var target:Transform3D=feet[side]
		var finish:=carried(first+2,ankles[j+2]).lerp(target.origin-U*lift_y,weight)
		var orientation:=target.basis
		if weight<.999:
			var q:=ankles[j+2]
			var offset:=carried(first+2,q)
			var old:=Basis(carried(first+2,q+R)-offset,carried(first+2,q+U)-offset,carried(first+2,q+B)-offset)
			orientation=old.orthonormalized().slerp(orientation,weight)
		var upper:=ankles[j+1]-ankles[j]
		var lower:=ankles[j+2]-ankles[j+1]
		var axis:=(finish-start).normalized()
		var d:=maxf(.01,start.distance_to(finish))
		var pole:=Vector3(.107 if side==LEFT else -.107,.0,1.)
		var reach:=(d*d+upper.length_squared()-lower.length_squared())/(2.*d)
		var knee:=start+axis*reach+pole.slide(axis).normalized()*sqrt(maxf(.0,upper.length_squared()-reach*reach))
		var slot:=6+side*4
		flex[side]=weight*smoothstep(.327,.861,(knee.z-start.z)/upper.length())
		write_joint(slot,start,ankles[j],leg_joint(upper,knee-start,pole))
		write_joint(slot+1,knee,ankles[j+1],leg_joint(lower,finish-knee,pole))
		write_joint(slot+2,finish,ankles[j+2],orientation)
		write_joint(slot+3,finish,ankles[j+2],orientation)
	states.set_pixel(46,row,Color(lift_y,flex.x,flex.y,ankles[person*9+1].y))
	# Free fingers swing around the fabric stretched over the raised knee.
	left_space=.136*flex.x
	clearance=maxf(clearance,.136*flex.y)

func grab_rail(action:Dictionary)->void:
	var reach:=clampf(float(action.get("hold",1.)),.0,1.)
	if reach<.001 or not action.has("rail"):return
	var s:=1. if float(action.get("side",-1.))>.0 else -1.
	var axis:Vector3=action.get("support",U)
	axis=axis.normalized() if axis.length_squared()>.01 else U
	if axis.dot(U-s*R)<.0:axis=-axis
	var target:Vector3=action.rail-U*lift_y
	var hand:=LEFT if s>.0 else RIGHT
	var shoulder:=carried(5+hand*8,joints[bind+hand*3])
	var direction:=(target-shoulder).slide(axis)
	if direction.length_squared()<.0025:direction=B.slide(axis)
	direction=(direction.normalized()+B.slide(axis)*.38).normalized()
	hold(hand,target,direction,axis,.968,smoothstep(.0,1.,reach),Vector3(s*.413,-.558,-.882),.026,true)

## Evaluate the hand targets in the pre-bend frame. Props consume contact_*
## in local person space after draw, including the fraction of a handover
## that the person can physically reach.
func working_hands(action:Dictionary,shift:=O)->Vector2:
	var lean:=clampf(float(action.get("lean",.0)),-.12,.36 if action.mode=="keeper" else .31)
	var turn:=clampf(float(action.get("twist",.0)),-.41,.41)
	var pivot:=U*(.958*stature)
	if action.mode=="fetch":
		var down:=clampf(float(action.get("down",.0)),.0,1.)
		lean=lerpf(lean,1.353,down)
		turn*=1.-.7*down
	elif action.mode=="chess":
		# The adjustable height comes from the seated pelvis, not from
		# the standing waist. The two feet stay on the pavilion floor.
		pivot=U*(.45+.043*stature)
		lean=clampf(float(action.get("lean",.0)),.0,1.09)
	var body:=Basis(U,turn)*Basis(R,lean)
	var undo:=body.transposed()
	states.set_pixel(21,row,Color(lean,turn,pivot.y,.0))
	if action.mode=="keeper":action.keeper_torso=Vector3(lean,turn,pivot.y)
	if action.mode not in ["painter","chess","guitar","applaud","grain"]:
		var chest:=carried(2,O)
		var orientation:=Basis(carried(2,R)-chest,carried(2,U)-chest,carried(2,B)-chest)
		action.chest=Transform3D(body*orientation,pivot+body*(chest-pivot)+shift)
	for hand in 2:
		var left:=hand==LEFT
		var field:="trade_l" if left else "trade_r"
		if not action.has(field):continue
		var target:Vector3=action[field]-shift
		var strength:=clampf(float(action.get("weight_l" if left else "weight_r",1.)),.0,1.)
		var close:=clampf(float(action.get("grip_l" if left else "grip_r",.81)),.0,1.)
		var radius:=clampf(float(action.get("radius_l" if left else "radius_r",.026)),.008,.049)
		var axis:Vector3=action.get("axis_l" if left else "axis_r",U)
		var fingers:Vector3=action.get("forward_l" if left else "forward_r",B)
		if axis.length_squared()<.001:axis=U
		if fingers.cross(axis).length_squared()<.001:fingers=R if absf(axis.normalized().x)<.8 else B
		var at:=pivot+undo*(target-pivot)
		var pinch:Vector3=action.get("brush_pinch",O) if not left and action.mode=="painter" else O
		var handle:=float(action.get("brush_length",.0)) if pinch!=O else .0
		# A long handle can cross the chest. Let a groundskeeper steer each
		# elbow independently in the unbent frame used by the arm solver.
		var hint:Vector3=action.get("elbow_l" if left else "elbow_r",O) if action.mode in ["keeper","chess","fetch","guitar","applaud","grain"] else O
		if action.mode=="fetch" and hint==O and lift_y<.0:
			var pole:=Vector3(.843,-.377,-1.1) if left else Vector3(-.847,.042,-.423)
			hint=Vector3(.42 if left else -.42,-.75,-.89).lerp(undo*pole,smoothstep(.0,.32,-lift_y))
		var offset:=Vector3.INF
		var strings:bool=action.mode=="guitar" and action.has("guitar_skin")
		if strings or action.mode=="grain":
			# Playing an instrument and cupping grains require the exact hand
			# plane plus contact points measured from the knuckles.
			offset=action.anchor_l if left else action.anchor_r
		elif action.mode=="fetch" and not left:
			# The held ball has a fixed world diameter. On the ground the
			# thumb reaches farther over it and the palm stays above it.
			var ground:=smoothstep(.193,.396,-lift_y)
			offset=Vector3(1.21-.21*ground,-.72*ground,.0)*(.043/m.basis.x.length())
		var contact:=hold(hand,at,undo*fingers,undo*axis,close,strength,hint,radius,false,pinch,handle,offset,strings or action.mode in ["applaud","grain"])
		if strings:
			curl[hand]+=6.
			if left:
				var controls:PackedColorArray=action.guitar_skin
				for point in controls.size():states.set_pixel(22+point,row,controls[point])
		elif action.mode=="fetch" and not left:curl[RIGHT]+=4.
		elif action.mode=="applaud":curl[hand]+=8.
		if pinch!=O and action.has("brush_pads"):
			# The artist stays on level ground. The four unused stair columns
			# in this person's row carry the grip offset and finger contacts.
			curl[RIGHT]+=2.
			states.set_pixel(22,row,Color(pinch.x,pinch.y,pinch.z,stature))
			for i in 3:
				var pad:Vector3=action.brush_pads[i]*.001
				states.set_pixel(23+i,row,Color(pad.x,pad.y,pad.z,.0))
		action["contact_l" if left else "contact_r"]=pivot+body*(contact-pivot)+shift
	return Vector2(-turn,lean)

func skateboard(figures,action:Dictionary,person:int)->void:
	var size:=sizes[person]
	var frame:=clampf(float(action.get("frame",.0)),.0,SKATE_FRAMES-1.0001)
	var i:=floori(frame)
	var key:=boards[i].lerp(boards[i+1],frame-i)
	var tilt:=clampf(float(action.get("bank",.0)),-.268,.268)
	var steer:=clampf(float(action.get("steer",.0)),-.141,.141)
	other=skate_rows[person]+frame
	seat=-5.-other
	pace=.0
	extra=1.
	curl=Vector2.ONE*.098
	var bend:=float(action.get("settled",.0))*(.012+.009*sin(clock*1.927))
	states.set_pixel(21,row,Color(bend,float(action.get("shoulders",.0)),.893*size,tilt))
	var deck:=Basis(R,key.z).scaled(Vector3.ONE*size)
	var point:=Vector3(.0,key.x,key.y)*size
	attach(figures,"deck",point,deck)
	var travel:=float(action.get("distance",.0))/(Props.Skate.RADIUS*size*m.basis.y.length())
	for sign_:int in [-1,1]:
		var axle:=point+deck*Vector3(.0,Props.Skate.RADIUS,Props.Skate.AXLE*sign_)
		var wheels:=deck*Basis(U,steer*sign_)*Basis(R,travel)
		attach(figures,"skate_wheels",axle,wheels,who if sign_==1 else who^0x10000000)

func device(figures,mode:String,head:Vector3,mid:Vector3,t:float,amount:float,gaze:float,tilt:float)->void:
	var pitch:=.023*sin(2.4*t)
	var orientation:=Basis(R,pitch)
	var target:=O
	var u:=smoothstep(.0,1.,amount)
	match mode:
		"call":
			var turn:=Basis(U,.836*gaze)*Basis(R,-.895*tilt)
			orientation=turn*Basis(R,-.226)*Basis(U,-PI*.5)
			# Children's heads are proportionally wider than an adult's.
			var ear:=turn*Vector3(-maxf(.106,.113*stature),-.012*stature,.045*stature)
			target=hold(RIGHT,head+ear,turn*Vector3(.19,.924,-.28),-turn.z,.19,u,Vector3(-.39,-1.,.56))+grip_change*turn*Vector3(.013,.014,.0)
			orientation=grip_change*orientation
		"photo":
			orientation*=Basis(B,-PI*.5)
			target=head+Vector3(.016*sin(t),.037+.008*cos(3.2*t),.352)*stature
			var edge:=Vector3(-.084,-.016,.0)
			target=hold(RIGHT,target+edge,Vector3(.51,.43,.75),U,.39,u)-grip_change*edge
			orientation=grip_change*orientation
			# Clear both camera lenses at the bottom of the landscape grip.
			hold(LEFT,target+Vector3(.087,.027,.0),Vector3(-.51,.38,.75),U,.44,smoothstep(.15,.83,amount))
		"selfie":
			target=head+Vector3(-.144+.088*sin(.82*t),.120+.017*cos(1.84*t),.491)*stature
			orientation=Basis(U,-.278)*Basis(R,-.19+pitch)
			var grip:=orientation*Vector3(-.034,-.042,.002)
			target=hold(RIGHT,target+grip,Vector3(.35,.22,.903),U,.52,u)-grip_change*grip
			orientation=grip_change*orientation
		_:
			orientation=Basis(B,.04*sin(.68*t))*Basis(R,.53+pitch)
			var focus:=mid+Vector3(-.020,.038+.009*cos(t*1.35),.274)*stature
			target=hold(RIGHT,focus-R*.044,Vector3(.51,.06,.86),U,.56,u)+grip_change*R*.044
			orientation=grip_change*orientation
			# The second thumb reaches across, pauses, and scrolls.
			if pace<.56:
				var touch:=Vector3(.056,.016*sin(t*3.1),-.005-.003*cos(t*7.2))
				hold(LEFT,target+orientation*touch,Vector3(-.43,.16,.89),U,.45,smoothstep(.16,.88,amount)*(1.-smoothstep(.15,.55,pace)))
	if amount>.015:
		orientation=orientation.scaled(Vector3.ONE*maxf(.015,smoothstep(.0,.234,amount)))
		attach(figures,"phone",target,orientation)

func reading(figures,mid:Vector3,t:float,amount:float)->float:
	var rock:=.018*sin(t*1.07)
	var book:=mid+Vector3(.021*sin(.81*t),.021+rock,.307)*stature
	var orientation:=Basis(B,.08*cos(.61*t))*Basis(R,.83+rock)
	var part:=fposmod(t,13.2+.63*posmod(who,9))
	var reach:=smoothstep(.0,.372,part)*(1.-smoothstep(1.34,2.098,part))
	var turn:=smoothstep(.365,1.354,part)
	var hinge:=Basis(U,lerpf(-.265,-PI+.265,turn))
	var spine:=-B*.0124
	var edge:=hinge*Props.paper_point(.894,.043)+spine
	var returning:=smoothstep(1.34,2.098,part)
	var right:=Vector3(-.125,-.03,-.018).lerp(edge,reach)-B*(.071*sin(PI*returning))
	var left:=Vector3(.125,-.032-.019*reach,-.018)
	var fingers:=Vector3(.36,.40,.85).lerp(Vector3(.747,.193,.622),reach)
	hold(LEFT,book+orientation*left,Vector3(-.36,.40,.85),U,.43,amount)
	hold(RIGHT,book+orientation*right,fingers,U,.43-.147*reach,amount)
	attach(figures,"book",book,orientation)
	if turn>.0 and turn<1.:attach(figures,"leaf",book+orientation*spine,orientation*hinge)
	return -.486+.069*reach

func object_pose(figures,mode:String,head:Vector3,mid:Vector3,t:float,phase:float,amount:float,worn:bool)->float:
	var adjustment:=.0
	match mode:
		"leash":
			var handle:=leash_grip()*stature-U*lift_y
			hold(RIGHT,handle,Vector3(.241,.053,.964),U,.875)
			attach(figures,"leash",handle)
		"cup":
			var sip:=smoothstep(.72,.963,cos(.68*t-2.85))
			var low:=mid+Vector3(-.183,-.007+.010*sin(t*2.7),.333)*stature
			var drink:=head+Vector3(-.002,-.049,.174)*stature
			drink.y+=.008*smoothstep(.94,1.02,stature)
			drink.z+=.019*(1.-smoothstep(.72,.91,stature))
			var angle:=Basis(R,-.76*sip*amount)
			# Match the paper sleeve to palm width. A child carries a small
			# serving and reaches the lip with the same forearm rotation.
			var serving:=clampf(.917*stature,.615,1.)
			var elbow:=Vector3(-.78,-.77,-.32).lerp(Vector3(-.443,-.822,-.567),sip)
			var center:=hold(RIGHT,low.lerp(drink,sip),angle*Vector3(.112,.04,.987),angle.y,.473,amount,elbow,.045,false,O,.0,Vector3.INF,true)
			attach(figures,"cup",center,angle.scaled(Vector3.ONE*serving))
			adjustment=.127*sip
		"bag":
			var step:=sin(TAU*phase-.42)*pace
			var hand:=LEFT if clearance>.0 else RIGHT
			var s:=1. if hand==LEFT else -1.
			var hanger:=Vector3(s*.347,.861+.017*step*step,.035+.079*step)
			var point:=hold(hand,hanger*stature,Vector3(-s*.141,-.963,.19),B,.95)
			attach(figures,"bag",point,Basis(R,-.10*step))
		"read":adjustment=reading(figures,mid,t,amount)
		"watch":
			var face:=mid+Vector3(.066,.051,.23)*stature
			hold(LEFT,face,Vector3(-.74,.043,.58),-B,.35,smoothstep(.0,1.,amount))
			var x:=forearm.cross(U).normalized()
			if not worn:attach(figures,"watch",wrist-forearm*.044,Basis(x,forearm,x.cross(forearm)))
			adjustment=-.441
	return adjustment*amount

func wait_pose(mode:String,mid:Vector3,t:float,own:float,amount:float)->void:
	# Leave long quiet periods between gestures. A neighbour waiting at a
	# stop may tug a cuff, fold their hands loosely or rest one near a pocket.
	if pace>.26 or seat>=.0 or umbrella:return
	var period:=9.6+own*5.2
	var part:=fposmod(t+period*own,period)
	var end:=2.17+.674*own if mode=="listen" else 3.73+.891*own
	var u:=smoothstep(.0,.733,part)*(1.-smoothstep(end-.763,end,part))
	u*=amount*(1.-smoothstep(.06,.26,pace))
	if u<.012:return
	var hand:=LEFT if own<.5 or clearance>.0 else RIGHT
	var s:=1. if hand==LEFT else -1.
	var phase:=part*4.68+own
	if own>.707 or own<.144:
		var side:=mid+Vector3(s*.177,-.15+.005*sin(phase),.086)*stature
		hold(hand,side,Vector3(-s*.144,-.941,.191),B,.123,u,Vector3(s*.751,-.154,-.747))
	else:
		var center:=mid+Vector3(-s*.023,-.144,.217)*stature
		var second:=smoothstep(.113,.933,u)
		hold(hand,center,Vector3(-s*.738,-.616,.159),U,.243,u)
		if second>.01:
			var clasp:=wrist-forearm*(.034*stature)
			clasp+=Vector3(-s*.028,.014,.042)*stature
			if mode=="wait":clasp-=forearm*(.019*sin(phase))
			hold(1-hand,clasp,Vector3(s*.866,.373,.226),U,.498,second)

# Both partners receive the same point expressed in their own bind space.
# Opposing palms meet at the creases. The shorter walker can reach sideways
# and up while an adult keeps a softly bent elbow just behind the wrist.
func link_hands(action:Dictionary)->void:
	var target:Vector3=action.joint_target-U*lift_y
	var s:=1. if paired_hand==LEFT else -1.
	var weight:=smoothstep(.0,1.,float(action.joint_hold))
	var raised:=smoothstep(.582,.758,target.y/(1.748*stature))
	var fingers:=Vector3(s*(.424+raised*.427),-.962+.913*raised,.121-s*.316*raised)
	var shoulder:=carried(5+paired_hand*8,joints[bind+paired_hand*3])
	var close:=smoothstep(.547,.636,target.distance_to(shoulder)/stature)
	fingers=fingers.normalized().lerp(shoulder.direction_to(target),close)
	# Use a common palm plane even when a small child's reach points up.
	var direction:Vector3=action.get("joint_forward",B)
	fingers=fingers.slide(direction)
	if fingers.length_squared()<.015:fingers=-U
	var thumb:=direction.cross(fingers)
	hold(paired_hand,target,fingers,thumb,.441-.121*raised,weight,Vector3(s*.197,-.831,-.27),CLASP_RADIUS)
	# Opposing fingertips meet along a shared plane, even through a turn.
	states.set_pixel(21,row,Color(direction.x,direction.z,-target.dot(direction),s*smoothstep(.71,.991,weight)))

func gesture(mode:String,action:Dictionary,head:Vector3,mid:Vector3,t:float,amount:float,own:float)->float:
	var nod:=.0
	var hand:=1-umbrella_hand if umbrella else (LEFT if own<.38 else RIGHT)
	if paired_hand>=0:hand=1-paired_hand
	var s:=1. if hand==LEFT else -1.
	var seed:=TAU*own
	match mode:
		"wave":
			var beat:=sin(t*12.2+seed)
			var high:=.018+.046*own-(.115 if umbrella else .0)
			var goal:=head+Vector3(s*(.354+.039*beat),high+.014*cos(t*4.8),.283)*stature
			hold(hand,goal,Vector3(s*(.434*beat+.093),1.,.04),-R*s,.0,amount,Vector3(s*.425,-.87,.184))
			curl[hand]=-1.-amount
			nod=-.069*sin(t*3.92)
		"point":
			var direction:=clampf(float(action.get("point_yaw",.0)),-1.34,1.34)
			# Keep the same hand while the torso turns towards a landmark.
			if not umbrella:
				if absf(direction)>.20:hand=LEFT if direction>0. else RIGHT
				if who!=-1:
					hand=last_points.get(who,hand)
					pointing[who]=hand
				s=1. if hand==LEFT else -1.
			var forward:=Vector3(sin(direction),.064+.026*sin(t*2.8),cos(direction))
			var here:=head+Vector3(s*.142,-.197,.0)*stature
			hold(hand,here+forward*.567*stature,forward,U,-.92,amount)
		"stretch":
			# One runner draws a shoulder across the chest while the other
			# hand supports the elbow, then relaxes before switching sides.
			var side:=sin(t*.849+seed)
			s=1. if side>.0 else -1.
			hand=LEFT if side>.0 else RIGHT
			var pull:=smoothstep(.03,.61,absf(side))*amount
			var shoulder:=head+Vector3(-s*.205,-.175,.171)*stature
			hold(hand,shoulder,Vector3(-s,.27,-.32),U,.19,pull,Vector3(s*.21,-.37,.93))
			var elbow:=arm_bend+Vector3(-s*.02,-.042,.044)*stature
			hold(1-hand,elbow,Vector3(.68*s,.72,-.36),B,.39,pull)
			nod=-.143*pull
		"talk":
			var rhythm:=t*(2.71+.97*own)+seed
			var stress:=.62*sin(rhythm)+.38*sin(1.69*rhythm+.38)
			var emphasis:=smoothstep(-.76,.81,stress)
			var open:=smoothstep(-.5,.5,sin(.724*rhythm+.32))
			var rest:=head+Vector3(s*.286,-.579,.168)*stature
			var target:=mid+Vector3(s*(.109+.159*open),.11*emphasis+.043*sin(rhythm),.327)*stature
			var palm:=Vector3(-s*.364,-.012+.448*emphasis,.842)
			hold(hand,rest.lerp(target,.42+.56*emphasis),palm,Vector3(s,.41,.13),.14,amount)
			if not umbrella and paired_hand<0 and own>.63 and pace<.52:
				var second:=mid+Vector3(-s*(.146+.091*open),-.053+.078*sin(rhythm+.73),.315)*stature
				hold(1-hand,second,Vector3(s*.47,.35,.867),Vector3(-s,.51,.22),.2,amount*(1.-smoothstep(.17,.52,pace)))
			nod=.049*stress
		"nod":
			nod=-.17*pow(sin(4.29*t),2.)+.022*sin(2.84*t)
		"listen":
			nod=-.106*smoothstep(.62,.974,cos(1.86*t+seed))+.017*sin(3.21*t)
		"wait":
			nod=-.037*smoothstep(.34,.80,cos(1.13*t+seed))
	return nod*amount

func draw(figures,data:Color,transform:Transform3D,kind:int,dye:int,layer:int,who_id:int,action:Dictionary,seated:bool,nearby:bool,cover:=.0)->Color:
	if not enabled or active>=ACTIVE or (action.is_empty() and cover<=.0):return data
	var mode:String=action.get("mode","walk")
	var run:=clampf(float(action.get("run",1. if mode=="run" else .0)),.0,1.)
	# A companion may stop immediately when their leader is addressed.
	# Never freeze the last running frame with both feet off the ground.
	run=minf(run,smoothstep(.014,.58,data.b))
	seat=clampf(float(action.get("sit",1. if seated else -1.)),-1.,1.)
	if seat<.0001 and mode!="sit" and not seated:seat=-1.
	elif seated and seat<.0001:seat=1.
	if seat>=.0:run=.0
	var time:=float(action.get("time",clock))
	var amount:=clampf(float(action.get("amount",1.)),.0,1.)
	var speaking:=clampf(float(action.get("speaking",.0)),.0,1.)
	var gaze:=clampf(float(action.get("gaze",.0)),-1.24,1.24)
	var pitch:=clampf(float(action.get("pitch",.0)),-.62,.49)
	var smile:=clampf(float(action.get("smile",.0)),.0,1.)
	var greet:=clampf(float(action.get("greet",.0)),.0,1.)
	var look_up:=maxf(greet,smoothstep(.137,.56,maxf(absf(gaze),pitch)))
	look_up=maxf(look_up,smoothstep(.032,.19,speaking))
	var own:=fposmod((kind*16+dye)*.618034+.17+(who_id%137)*.007,1.)
	var idle:=fposmod(clock*(.138+.042*own)+own,1.)
	active+=1
	row=active+poses.base
	arm_mask=0
	lift_y=.0
	var stairs:=mode=="on_bus" and not ankles.is_empty() and float(action.get("stair",.0))>.001 and action.has("foot_l") and action.has("foot_r")
	umbrella=cover>.0
	umbrella_hand=LEFT if float(action.get("umbrella_side",-1.))>.0 else RIGHT
	paired_hand=-1
	if float(action.get("joint_hold",.0))>.001 and not umbrella and seat<.0 and run<.27:
		if mode in ["walk","talk","listen","wait","idle","nod","wave"] and action.has("joint_target"):
			paired_hand=LEFT if action.joint_target.x>.0 else RIGHT
	curl=Vector2.ZERO
	m=transform
	who=who_id
	stature=heights[kind]/1.748
	var person:=kind+layer*variants
	bind=person*8
	var step_ik:=has_walk and seat<.0 and action.has("dt") and (nearby or action.has("ground"))
	if step_ik and mode in ["on_bus","ball","bike","skate","angler","painter","vendor","customer","keeper","fetch","chess","guitar","applaud","grain"]:
		step_ik=false
	if step_ik:
		var smooth:=feet.prepare(transform,person,who_id,action,nearby,data.b,run,data.a,data.r)
		data.b=smooth.moving
		data.r=smooth.phase
		run=smooth.run
	var idx:=person*(walk_samples+stand_samples+sit_samples+4)
	var phase:=fposmod(data.r,1.)
	walking=idx+phase*walk_samples
	resting=idx+walk_samples+1.+(stand_samples+1.+idle*sit_samples if seat>=.5 else idle*stand_samples)
	pace=data.b if seat<.0 else .0
	if mode not in ["bike","skate","on_bus"] and pace>.0:
		var flex:=lerpf(.221+.063*own,.676,run)
		var lead:=.029*sin(TAU*phase-.79)
		curl=Vector2(flex+lead,flex-lead)*pace
	clearance=.0
	left_space=.0
	if (not umbrella or umbrella_hand==LEFT) and seat<.49 and mode not in ["bike","ball","angler","skate"]:
		clearance=bag_space(kind,layer,pace)*(1.-smoothstep(.0,.49,seat))
	other=person*span
	if mode=="ball" and kick_samples>0:
		phase=clampf(float(action.get("strike",.0)),.0,.99998)
		other+=span-kick_samples-1.+phase*kick_samples
	elif mode=="bike":
		var path:=bike_distance(sizes[person]*transform.basis.y.length())
		phase=fposmod(float(action.get("distance",phase*path))/path,1.)
		other+=run_samples+lower_samples+2.+phase*bike_samples
	else:
		other+=phase*run_samples if seat<.0 else run_samples+1.+seat*lower_samples
	extra=run if seat<.0 else 1.-smoothstep(.78,1.,seat)
	if step_ik:
		stairs=feet.adjust(self,phase,action)
		# Held props use the same vertical correction as the hands. The
		# pram wheels, lead and a partner's hand keep their world contacts.
		m.origin+=m.basis.y*lift_y
	tint=COLOURS[(kind+dye)%COLOURS.size()].srgb_to_linear()
	# Item poses always occupy the appropriate hand. A greeting changes the
	# gaze and the expression instead of removing someone's book or lead.
	if mode=="ball" and kick_samples>0:
		seat=-4.
		extra=1.
		curl=Vector2.ONE*.232
		data.b=.0
	elif mode=="bike":
		var speed:=float(action.get("speed",3.9))
		seat=-2.-(1.-smoothstep(.082,.833,speed))
		extra=1.
		data.b=.172*smoothstep(.15,2.1,speed)
		bicycle(figures,action,phase,sizes[person])
	elif mode=="skate" and can_skate(kind):
		skateboard(figures,action,person)
		var signal_name:String=action.get("signal","")
		var at_rest:=float(action.get("settled",.0))
		if at_rest>.01 and signal_name!="":
			var focus:=carried(4,joints[bind+7])
			var strength:=at_rest*float(action.get("signal_weight",amount))
			pitch+=gesture(signal_name,action,focus,focus-U*(.412*stature),float(action.get("signal_time",time)),strength,own)
		data.b=.0
	elif mode in ["painter","vendor","customer","keeper","fetch","chess","guitar","applaud","grain"]:
		var shift:=O
		if mode=="fetch" and not ankles.is_empty() and float(action.get("down",.0))>.0001:
			shift=pickup_offset(kind,action)
			board_steps(person,action,clampf(float(action.down),.0,1.),shift)
			shift+=U*lift_y
			stairs=true
		var correction:=working_hands(action,shift)
		gaze+=correction.x
		pitch+=correction.y
	elif mode=="on_bus":
		if stairs:
			board_steps(person,action)
			# Values in [-1.25, -1] select the same gait in walker_figure
			# and fade the contact plane as the feet reach separate treads.
			seat=-1.-.25*clampf(float(action.stair),.0,1.)
		grab_rail(action)
	elif mode=="angler":
		var counter:=angling(kind,action)
		gaze+=counter.x
		pitch+=counter.y
	elif mode=="stroller":
		pram(figures,action,data.a,phase,kind)
	elif mode not in ["walk","run","sit"]:
		var head:=carried(4,joints[bind+7])
		var mid:=head-U*(.412*stature)
		if mode in ["phone","call","photo","selfie"]:
			device(figures,mode,head,mid,time,amount,gaze,pitch)
			if mode=="phone":pitch-=.429*amount*(1.-look_up)
			if mode=="selfie":
				pitch+=.161*amount
				gaze-=.252*amount
				smile=maxf(smile,amount*.91)
		elif mode in ["leash","read","watch","bag","cup"]:
			var wristband:=layer==0 and nearby and kind in [0,11,15,17,20]
			var adjust:=object_pose(figures,mode,head,mid,time,phase,amount,wristband)
			if mode in ["read","watch"]:adjust*=1.-look_up
			if mode=="read":gaze+=.046*sin(3.017*time)*(1.-look_up)
			pitch+=adjust
		else:
			if paired_hand<0 and mode in ["wait","listen","idle"]:wait_pose(mode,mid,time,own,amount)
			pitch+=gesture(mode,action,head,mid,time,amount,own)
			if mode=="wave" or mode=="nod":smile=maxf(smile,amount*.68)
	if paired_hand>=0:link_hands(action)
	if umbrella:rain_cover(figures,action,kind,dye,cover,phase,own,nearby)
	if clearance>.001 and (arm_mask&2)==0:free_sleeve()
	if left_space>.001 and (arm_mask&1)==0:free_sleeve(LEFT)
	pitch-=greet*.134*pow(sin(float(action.get("reply_time",time))*4.14),2.)
	smile=maxf(smile,greet*.83)
	states.set_pixel(0,row,Color(idle,run,seat,float(arm_mask)+(4. if mode in ["angler","painter","vendor","customer","keeper","fetch","chess","guitar","applaud","grain"] or seat<=-5. else .0)+(8. if stairs else .0)))
	var mouth:Vector2=action.get("mouth",Vector2(-1.,.0))
	# Keep the three existing RGBAF texels. A negative speech channel
	# carries the recorded jaw aperture plus a signed lip width byte.
	var speech:=speaking
	if mouth.x>=.0:speech=-(256.+roundf(mouth.y*127.)*2.+mouth.x)
	var target:=Vector2(clampf(gaze,-1.24,1.24),clampf(pitch,-.65,.50))
	var focus_at:=poses.focus(row,who_id,target,float(action.get("dt",.0)))
	states.set_pixel(1,row,Color(focus_at.x,focus_at.y,speech,smile))
	var focused:=1. if mode in ["talk","listen","photo","phone","read","selfie","watch","nod","wave","point","ball","angler","skate","painter","vendor","customer","keeper","fetch","chess","guitar","applaud","grain"] else .0
	states.set_pixel(2,row,Color(curl.x,curl.y,own,focused+(2. if paired_hand>=0 else .0)))
	data.r=minf(phase,.99998)+row
	return data

