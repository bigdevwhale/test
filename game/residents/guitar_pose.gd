extends RefCounted
## Local X runs along the strings towards the peghead. The soundhole is
## centred at the origin of the spruce top. Dimensions are in metres for
## a 1.748 m tall performer. Audio and event scheduling live with the show.
const R:=Vector3.RIGHT
const U:=Vector3.UP
const B:=Vector3.BACK
const O:=Vector3.ZERO
const NUT:=.514
const SCALE:=.643
const BRIDGE:=NUT-SCALE
const STRING_Z:=.0087
const PICK:=Vector3(.059,-.023,.035)
const NECK_PIN:=Vector3(.177,-.017,-.053)
const TAIL_PIN:=Vector3(-.321,.0,-.045)
static var rest_shape:=PackedInt32Array([-1,0,2,2,1,0])
const SPREAD:=[.037,.005,-.022,-.043]

static func fret(n:int)->float:
	return BRIDGE+SCALE*pow(2.,-float(n)/12.)

static func string_y(string:int,x:float)->float:
	return (2.5-string)*lerpf(.0109,.00743,(x-BRIDGE)/SCALE)

static func string_z(x:float)->float:
	return lerpf(.0134,STRING_Z,(x-BRIDGE)/SCALE)

static func anchor(i:int,layer:int)->Transform3D:
	var centre:=Vector3(-.027,1.021,.265+.025*layer)
	if i in [3,8]:centre.y-=.016
	if i==17:centre+=Vector3(.0,.015,-.015)
	if i==8:centre+=Vector3(-.007,.031,-.009)
	return Transform3D(Basis(U,-.321+.062*layer)*Basis(B,.393)*Basis(R,-.041),centre)

# Which string each finger presses. String zero is the bass E. A staggered
# pair on one fret needs several millimetres of longitudinal clearance.
static func fingers(shape:PackedInt32Array)->Vector4i:
	if shape.size()!=6:return Vector4i(4,2,3,-1)
	if shape[5]==2 and shape[4]==3 and shape[3]==2:return Vector4i(3,5,4,-1)
	if shape[5]==1 and shape[4]==3 and shape[3]==2:return Vector4i(5,3,4,-1)
	if shape[0]==3 and shape[1]==2 and shape[5]==3:
		return Vector4i(1,0,4,5) if shape[4]==3 else Vector4i(1,0,-1,5)
	var notes:=Vector4i(-1,-1,-1,-1)
	var j:=0
	for n in range(1,13):
		for string in 6:
			if shape[string]==n:
				notes[j]=string
				j+=1
				if j==4:return notes
	return notes

static func layout(shape:PackedInt32Array)->PackedVector3Array:
	if shape.size()!=6:shape=rest_shape
	var strings:=fingers(shape)
	var points:=PackedVector3Array()
	points.resize(5)
	var rolling:=.0
	var weights:=.0
	for f in 4:
		var s:=strings[f]
		if s<0:continue
		var n:=shape[s]
		var inset:=.007
		for other in range(f+1,4):
			var t:=strings[other]
			if t>=0 and shape[t]==n and abs(t-s)<3:inset+=.0105
		var x:=fret(n)+inset
		points[f]=Vector3(x,string_y(s,x),string_z(x)+.0065)
		var importance:=1. if f<3 else .51
		rolling+=importance*(x-SPREAD[f])
		weights+=importance
	var at:=clampf(rolling/weights,.265,.464) if weights>.0 else .44
	for f in 4:
		if strings[f]<0:
			points[f]=Vector3(at+SPREAD[f],-.016-f*.002,.044-.002*f)
	points[4]=Vector3(at,-.059,.006)
	return points

static func hand_points(performance:Dictionary)->PackedVector3Array:
	var memory:PackedInt32Array=performance.get("grip",rest_shape)
	var old:=layout(memory)
	var change:=clampf(float(performance.get("change",.0)),.0,1.)
	if change<=.0:return old
	var to:=layout(performance.get("next_grip",memory))
	for j in 5:
		var arc:=sin(PI*change)*smoothstep(.0,.022,old[j].distance_to(to[j]))
		old[j]=old[j].lerp(to[j],change)
		old[j].z+=arc*(.012 if j<4 else .002)
	return old

# Targets and the two cubic control points are expressed before skinning.
# The knuckle is the common origin of both the IK and the vertex deformation.
static func pads(kind:int,board:Basis,points:PackedVector3Array,unit:float)->PackedColorArray:
	var width:=.014
	var shift:=.0
	var reach:=1.
	if kind==17:
		width=.021
		shift=.009
		reach=.90
	elif kind==8:
		width=.017
		shift=.005
		reach=.948
	elif kind==3:reach=.978
	var skin:=PackedColorArray([Color(unit,width,shift,reach)])
	var lengths:=[.065,.077,.071,.046]
	var inward:=[.019,.022,.027,.027]
	for f in 4:
		var tip:=board.transposed()*(points[f]-points[4])
		var control:=tip+board.transposed()*Vector3(.0,-.005,.028 if f<3 else .016)
		skin.append(Color(-inward[f]-shift,lengths[f]*reach,SPREAD[f]*lerpf(.97,1.,reach),.0))
		skin.append(Color(tip.x,tip.y,tip.z,.0))
		skin.append(Color(control.x,control.y,control.z,.0))
	var thumb:=board.transposed()*(Vector3(points[4].x+.022,.002,-.029)-points[4])
	skin.append(Color(thumb.x+.012+shift,thumb.y+.022,thumb.z-.029,.0))
	return skin

static func arrange(style:Dictionary,performance:Dictionary,kind:int,unit:float,layer:int)->void:
	var t:=float(performance.get("time",.0))
	var play:=clampf(float(performance.get("play",1.)),.0,1.)
	var attack:=clampf(float(performance.get("attack",.0)),-1.,1.)
	var direction:=1. if float(performance.get("direction",1.))>=.0 else -1.
	var force:=clampf(float(performance.get("force",.74)),.0,1.)
	var lift:=clampf(float(performance.get("lift",.0)),.0,1.)
	var attention:=clampf(float(performance.get("attention",.0)),.0,1.)
	var greet:=clampf(float(performance.get("greet",.0)),.0,1.)
	var stroke:=sin(.5*PI*attack)
	var release:=absf(stroke)
	# A return above the strings has no second attack.
	var pulse:=play*(1.-release)*force*(1.-smoothstep(.0,.13,lift))
	var rhythm:=float(performance.get("beat",t*1.686))*TAU
	var balance:=sin(t*1.251+.16*kind)
	var accent:=sin(rhythm-.65)
	var neutral:=anchor(kind,layer)
	var body:=Transform3D(Basis(B,.012*balance+.009*play*accent)*neutral.basis,
		neutral.origin+Vector3(.0051*balance,.0031*sin(t*1.88)+.0036*play*accent,.0032*sin(t*2.065)))
	var notes:=hand_points(performance)
	var fret_hand:=Basis(-U*.992+B*.123,-U*.123-B*.992,R).orthonormalized()
	var hand_l:=body.basis*fret_hand
	var home_l:=notes[4]
	var pick_y:=-direction*stroke*lerpf(.038,.056,force)
	var pick_at:=Vector3(-.026-.045*stroke*direction,pick_y,
		string_z(.0)+.017*release*release+.035*lift-.001*pulse)
	var rest:=Vector3(-.017,.055,.036)+greet*Vector3(.031,.017,.032)
	pick_at=rest.lerp(pick_at,play)
	var turn:=-1.245-.281*stroke*direction*play+.046*(1.-play)
	var sweep:=Vector3(cos(turn),sin(turn),-.058+.16*lift)
	var across:=Vector3(-sin(turn),cos(turn),.117-.077*stroke*direction*play)
	var hand_r:=body.basis*Basis((-sweep).cross(across).normalized(),-sweep.normalized(),across.normalized()).orthonormalized()
	style.mode="guitar"
	style.time=t
	style.umbrella=.0
	style.lean=.012+.021*play*(.5+.5*accent)+.034*greet
	style.twist=.115+.101*layer+.021*balance
	style.sway=balance
	style.trade_l=(body*home_l)*unit
	style.trade_r=(body*pick_at)*unit
	style.axis_l=hand_l.z
	style.axis_r=hand_r.z
	style.forward_l=-hand_l.y
	style.forward_r=-hand_r.y
	style.elbow_l=Vector3(.56,-.92,-.71)
	style.elbow_r=body.basis*(Vector3(-.831,-.287,1.) if kind in [8,17] else Vector3(-1.342 if kind==1 else -1.032,-.418,1.))
	style.grip_l=.82
	style.grip_r=.757
	style.anchor_l=O
	style.anchor_r=PICK*unit
	style.guitar_skin=pads(kind,fret_hand,notes,unit)
	style.instrument=body
	style.tail_shift=body*TAIL_PIN-neutral*TAIL_PIN
	style.neck_shift=body*NECK_PIN-neutral*NECK_PIN
	style.pick_at=pick_at
	style.plectrum=Transform3D(body.basis.transposed()*hand_r,pick_at)
	style.fingers=notes
	style.stress=pulse
	style.instrument_layer=layer
	var thought:=.57+.43*sin(t*.762-.68)
	var look:=float(style.get("gaze",.0))
	var pitch:=float(style.get("pitch",.0))
	style.gaze=lerpf(-.126+.492*thought,look,attention)
	style.pitch=lerpf(-.22-.249*thought+.038*accent*play,pitch,attention)-.129*greet
	style.greet=.0
	style.smile=maxf(float(style.get("smile",.0)),.14+.26*attention+.22*greet)
