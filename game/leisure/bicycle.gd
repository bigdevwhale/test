extends Node3D
## A small touring bicycle. Local -Z is forward, X runs along the axles.
## Steerer, fork, bars and front wheel share a tilted steering axis.
const Parts=preload("res://game/leisure/cycle_parts.gd")
const Controls=preload("res://game/leisure/cycle_controls.gd")
const Hardware=preload("res://game/leisure/cycle_hardware.gd")
const R:=Vector3.RIGHT
const U:=Vector3.UP
const B:=Vector3.BACK
const O:=Vector3.ZERO
const FRAME:=Color("2e7772")
const LINING:=Color("e9b65c")
const SILVER:=Color("acb4b1")
const GRAPHITE:=Color("2a3134")
const CHROME:=Color("c8d1d1")
const MATTE:=Color("171b1c")
const JACKET:=Color("344555")
const DENIM:=Color("374856")
const TEAL:=Color("437972")
const RIM:=.335
const TYRE:=.024
const HUB_F:=Vector3(0,RIM+TYRE,-.592)
const HUB_R:=Vector3(0,RIM+TYRE,.593)
const BB:=Vector3(0,.294,.13)
const HEAD:=Vector3(0,.729,-.409)
const TOP:=Vector3(0,.946,-.332)
const POST:=Vector3(0,.796,.254)
const BAR:=Controls.BAR
const ANGLE:=Vector3(0,.942,.335)
const REAR:=Vector3(0,.928,.294)
const SQUARE:=Controls.GRIP
var stem:=Node3D.new()
var fork:MeshInstance3D
var front:MeshInstance3D
var rear:MeshInstance3D
var wheel_crank:MeshInstance3D
var shoes:=[]
var legs:=[]
var arms:=[]
var trousers:=[]
var k:=Parts.new()
var lamp:SpotLight3D
var rider:MeshInstance3D
var triangles:=0

var strike_time:=1.
var card_yaw:=.0
var compass_ready:=false
var pressure:=.0
var striker:=.0

func strike()->void:
	if visible:strike_time=.0

func feedback(dt:float,brake:float,push:float,distance:float)->void:
	# The compass needle settles independently of the direction of gaze.
	# Correct for the actual fork and frame in a bend. It is also live on
	# the rental rack, where no player movement script is running.
	var bar:=stem.global_basis.x
	var heading:=atan2(-bar.z,bar.x)
	if not compass_ready or dt<=.0:
		card_yaw=heading
		compass_ready=true
		strike_time=1.
	else:
		card_yaw=lerp_angle(card_yaw,heading,1.-exp(-dt*12.7))
	strike_time=minf(1.,strike_time+dt)
	striker=smoothstep(.0,.052,strike_time)*(1.-smoothstep(.089,.223,strike_time))
	var t:=maxf(.0,strike_time-.068)
	var vibration:=sin(157.*t)*exp(-t*24.)
	pressure=clampf(brake,.0,1.)
	var angle:=angle_difference(card_yaw,heading)
	k.mat.set_shader_parameter("controls",Vector4(pressure,striker,angle,1. if lamp and lamp.visible else .0))
	k.mat.set_shader_parameter("pedalling",Vector4(wheel_crank.rotation.x,push,vibration,distance))

func build(equipped:=true)->void:
	if is_instance_valid(fork):return
	stem.name="Steering"
	add_child(stem)
	frame()
	bars()
	transmission()
	wheels()
	if equipped:
		Controls.hands(k)
		k.node(stem,"Gloves")
		clothes()
	else:
		for s:int in [-1,1]:
			var pedal:=Vector3(.137*s,.17*s,.0)
			Hardware.pedal(k,pedal,s)
		k.node(wheel_crank,"Pedals")
	count(self)
	if not equipped:
		pose(0.,0.,-.804,false)
		return
	lamp=SpotLight3D.new()
	preload("res://game/nature/local_shadows.gd").beam(lamp)
	lamp.position=BAR+Vector3(0.,-.024,-.168)
	lamp.rotation.x=-.231
	lamp.spot_range=17.
	lamp.spot_angle=24.
	lamp.spot_angle_attenuation=2.6
	lamp.spot_attenuation=1.48
	lamp.light_color=Color("f6edde")
	lamp.light_energy=2.54
	lamp.light_specular=.13
	lamp.visible=false
	stem.add_child(lamp)
	pose(0.,0.,0.,false)

func count(q:Node)->void:
	for child in q.get_children():
		if child is MeshInstance3D:triangles+=child.mesh.surface_get_array_index_len(0)/3
		count(child)

func frame()->void:
	k.kind=Parts.ENAMEL
	k.tube(BB,HEAD,.034,FRAME,.29,.315,18,.028)
	k.kind=Parts.POST
	k.tube(POST,TOP-U*.046,.021,FRAME,.22,.337,18,.027)
	k.kind=Parts.ENAMEL
	k.tube(HEAD,TOP,.0287,FRAME,.27,.34,20)
	k.tube(BB,POST,.024,FRAME,.32,.32,16)
	k.kind=Parts.PLAIN
	var axis:=(POST-BB).normalized()
	k.band(POST,axis,.026,.025,GRAPHITE,.57,.45)
	k.tube(POST,REAR,.0162,GRAPHITE,.51,.388,14)
	for anchor:Vector3 in [BB,HEAD,TOP,POST]:
		k.ellipsoid(anchor,Vector3(.027,.027,.027),FRAME,.29,.33)
	for side:int in [-1,1]:
		var a:=R*side
		k.tube(POST-U*.064+a*.018,HUB_R+a*.077,.0127,FRAME,.25,.35,9,.0093)
		k.tube(HUB_R+a*.077,BB+a*.044,.013,FRAME,.24,.376)
		k.band(HUB_R+a*.077,a,.017,.024,GRAPHITE,.5,.326)
		k.allen(HUB_R+a*.091,a,.011)
	Hardware.saddle(k,REAR)
	Hardware.fender(k,HUB_R,false)
	Hardware.rack(k,HUB_R,POST)
	Hardware.caliper(k,HUB_R,false)
	k.band(BB,R,.039,.096,GRAPHITE,.49,.42)
	var f:=(HEAD-BB).normalized()
	for i in 3:
		k.band(BB.lerp(HEAD,.65+i*.036),f,.0315,.010 if i!=1 else .004,LINING,.21,.4,18)
	# Brake line and shift housing clamped below the down tube.
	for s in [-.016,.016]:
		k.curve([TOP+R*s,HEAD-B*.02+R*s,BB-B*.04+R*s,BB-U*.029,HUB_R+R*(s*4.)],.00286,MATTE)
	k.node(self,"Frame")

func bars()->void:
	for side:int in [-1,1]:
		var a:=R*side
		var bottom:=HUB_F+a*.06
		var foot:=bottom+Vector3(0,.224,.087)
		k.kind=Parts.ENAMEL
		k.tube(bottom,foot,.0167,GRAPHITE,.49,.35,18,.0227)
		k.kind=Parts.PLAIN
		k.band(foot,ANGLE,.024,.021,MATTE,.19,.68,18)
		k.band(foot+ANGLE*.013,ANGLE,.023,.005,SILVER,.68,.283,18)
		k.tube(foot,HEAD+R*.056*side,.0161,CHROME,.87,.222,18)
		k.tube(HEAD+R*.056*side,HEAD,.021,GRAPHITE,.56,.37,16)
		k.ellipsoid(HEAD+R*.056*side,Vector3(.022,.023,.022),GRAPHITE,.54,.38)
		k.band(bottom+a*.005,a,.021,.022,GRAPHITE,.55,.37,14)
		k.allen(bottom+a*.017,a,.012)
		for j in [-1.,1.]:k.band(bottom.lerp(foot,.65+.056*j),ANGLE,.021,.005,LINING,.45,.315)
		k.band(bottom.lerp(foot,.65),ANGLE,.02091,.015,FRAME,.27,.325)
	Hardware.caliper(k,HUB_F,true)
	Hardware.fender(k,HUB_F,true)
	var axis:=ANGLE.normalized()
	k.tube(TOP-U*.014,TOP+axis*.075,.018,GRAPHITE,.54,.32,18)
	for i in 4:k.band(TOP+axis*(i*.009),axis,.022,.0057,MATTE,.35,.454,20)
	var pivot:=TOP+axis*.056
	k.band(pivot,axis,.025,.048,GRAPHITE,.61,.41,24)
	k.kind=Parts.STEM
	k.tube(pivot,BAR,.0189,GRAPHITE,.53,.359,24,.023)
	k.kind=Parts.PLAIN
	k.band(pivot+axis*.023,axis,.022,.0045,MATTE,.57,.316,22)
	k.loop(pivot+axis*.025,axis,.0191,.0013,LINING,.62,.284,24,7)
	k.allen(pivot+axis*.027,axis,.0104)
	k.band(BAR,R,.0238,.07,MATTE,.52,.322,24)
	for side:float in [-.024,.024]:
		k.band(BAR+R*side,R,.025,.012,GRAPHITE,.52,.37,22)
		for sign_y:int in [-1,1]:
			var bolt_axis:=Vector3(0,.775*sign_y,.632).normalized()
			k.allen(BAR+R*side+bolt_axis*.025,bolt_axis,.00578)
	Controls.cockpit(k)
	fork=k.node(stem,"Fork and swept bars")

func transmission()->void:
	Hardware.chainset(k)
	wheel_crank=k.node(self,"Cranks")
	wheel_crank.position=BB
	Hardware.drive(k,HUB_R,BB)
	k.node(self,"Drivetrain")

func wheels()->void:
	Hardware.rim(k,RIM,TYRE)
	front=k.node(stem,"Front wheel")
	rear=MeshInstance3D.new()
	rear.name="Rear wheel"
	rear.mesh=front.mesh
	rear.material_override=front.material_override
	add_child(rear)
	front.position=HUB_F
	rear.position=HUB_R

# Radii of a loose wind jacket. +Z is the hollow of the elbow. The fabric
# piles up there, stretches over the point and bags above the knit cuff.
static func jacket(x:float,z:float,s:float)->float:
	var r:=lerpf(.077,.0655,smoothstep(.0,.95,s))
	r=lerpf(r,.0505,smoothstep(1.02,1.82,s))
	var bend:=exp(-pow((s-1.)/.2,2.))
	r+=bend*(.0055*smoothstep(-.1,-1.,z)-.0035*smoothstep(.1,1.,z))
	var inner:=bend*smoothstep(-.55,.75,z)
	r+=inner*.0045*(sqrt(absf(sin((s-1.)*17.+.9*x))+.02)-.62)
	r+=Parts.crease(x,z,s*.345,.74+.5*bend+.45*smoothstep(1.55,1.8,s))
	r=lerpf(r+.0035*exp(-pow((s-1.8)/.06,2.)),.0415,smoothstep(1.835,1.893,s))
	return r*dome(s,.18)

static func knit(x:float,z:float,s:float)->float:
	var az:=atan2(z,x)
	return lerpf(.0425,.0375,smoothstep(1.87,2.08,s))+.0007*sin(az*24.)

# Close the hidden upper end with a round shoulder or hip.
static func dome(s:float,length:float)->float:
	return sqrt(maxf(.0004,1.-pow(minf(0.,s)/length,2.)))

static func jeans(x:float,z:float,s:float)->float:
	var r:=lerpf(.081,.066,smoothstep(.0,.95,s))
	r=lerpf(r,.0485,smoothstep(1.05,1.75,s))
	var bend:=exp(-pow((s-1.)/.17,2.))
	r+=bend*(.004*smoothstep(.0,-1.,z)-.003*smoothstep(.1,1.,z))
	r+=bend*smoothstep(-.5,.8,z)*.0042*(sqrt(absf(sin((s-1.)*19.+.8*x))+.02)-.6)
	return (r+Parts.crease(z,x,s*.43+2.7,.62+.5*bend+.3*smoothstep(1.6,1.9,s)))*dome(s,.16)

# Both sides wear the same mesh, the hinge frame mirrors the pose.
func bent(title:String,twin:MeshInstance3D=null)->MeshInstance3D:
	var cloth:=k.node(self,title)
	if twin:cloth.mesh=twin.mesh
	cloth.custom_aabb=AABB(-Vector3.ONE*.95,Vector3.ONE*1.9)
	return cloth

func clothes()->void:
	for s:int in [-1,1]:
		Hardware.pedal(k,Vector3(.0,-.068,-.032),s)
		k.ellipsoid(Vector3(0.,-.034,-.03),Vector3(.056,.026,.143),Color("aa9d80"),.0,.672)
		k.ellipsoid(Vector3(.002*s,.005,-.032),Vector3(.054,.045,.137),Color("463d34"),.01,.78)
		k.ellipsoid(Vector3(.0,.018,.019),Vector3(.051,.053,.079),Color("4e463d"),.01,.829)
		for i in 5:
			k.tube(Vector3(-.028,.051-i*.003,-.032-i*.012),Vector3(.028,.051-i*.003,-.024-i*.012),.0025,Color("af9e82"),.03,.718,6)
		var shoe:=k.node(self,"Sneaker")
		shoes.append(shoe)
		k.kind=Parts.TROUSER
		if s<0:k.limb(jeans,-.16,1.96,74,.433,DENIM,.852,28)
		trousers.append(bent("Trouser leg",trousers[0] if s>0 else null))
		# Joint frames of the leg, also used by the linkage checks.
		var pair:=[Node3D.new(),Node3D.new()]
		for bone:Node3D in pair:add_child(bone)
		legs.append(pair)
		if s<0:
			k.kind=Parts.JACKET
			k.limb(jacket,-.18,1.892,86,.345,JACKET,.838,32)
			k.kind=Parts.SLEEVE_EDGE
			k.limb(knit,1.875,1.93,3,.345,Color("293436"),.88,96)
			k.limb(knit,1.93,1.944,1,.345,TEAL.darkened(.12),.84,96)
			k.limb(knit,1.944,2.11,6,.345,Color("293436"),.88,96)
		k.kind=Parts.PLAIN
		arms.append(bent("Sleeve",arms[0] if s>0 else null))
	stitch()

func stitch()->void:
	# The body is only a shadow caster to keep first-person vision free.
	k.ellipsoid(Vector3(0.,1.211,.231),Vector3(.21,.32,.133),JACKET,0.,.81,Basis(R,-.26))
	k.ellipsoid(Vector3(0.,1.315,.17),Vector3(.231,.11,.103),JACKET)
	k.tube(Vector3(.0,1.359,.167),Vector3(.0,1.465,.139),.068,JACKET)
	k.ellipsoid(Vector3(0.,1.511,.133),Vector3(.092,.132,.111),JACKET)
	k.ellipsoid(Vector3(0.,1.584,.144),Vector3(.114,.077,.148),JACKET)
	k.ellipsoid(Vector3(.0,1.554,.027),Vector3(.106,.022,.061),JACKET)
	k.ellipsoid(Vector3(0.,.985,.274),Vector3(.154,.127,.148),DENIM)
	rider=k.node(self,"Rider")
	rider.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY

static func link(node:Node3D,a:Vector3,b:Vector3)->void:
	var frame:=Parts.axes(b-a)
	frame.y=b-a
	node.transform=Transform3D(frame,a)

static func drape(cloth:MeshInstance3D,a:Vector3,b:Vector3,c:Vector3)->void:
	cloth.position=a
	cloth.set_instance_shader_parameter("joint",b-a)
	cloth.set_instance_shader_parameter("tip",c-a)

static func bend(a:Vector3,b:Vector3,hint:Vector3,h:float,l:float)->Vector3:
	var d:=maxf(.001,b.distance_to(a))
	var u:=(b-a)/d
	var m:=clampf((d*d+h*h-l*l)/(2.*d),0.,h)
	return a+u*m+(hint-u*hint.dot(u)).normalized()*sqrt(maxf(.00012,h*h-m*m))

# The fork turns on a raked axis. Resolve the desired wheel heading
# in the road plane even when the frame is leaning into the corner.
static func bar_angle(steering:float,lean:float)->float:
	var axis:=ANGLE.normalized()
	return atan2(cos(lean)*sin(steering),axis.y*cos(steering)+axis.z*sin(lean)*sin(steering))

func contact_pose(floor_frame:Transform3D,lean:float)->Transform3D:
	# A tilted wheel's rubber projects past its rim. Compensate for
	# steering trail so that both tyres touch the same road plane.
	var roll:=Basis(B,lean)
	var axle:=roll*stem.transform.basis.x
	var rear_y:=TYRE*(roll.y.y-1.)
	var front_y:=(roll*(stem.transform*HUB_F)).y-RIM*sqrt(maxf(.0,1.-axle.y*axle.y))-TYRE
	var pitch:=atan2(rear_y-front_y,HUB_R.z-HUB_F.z)
	return floor_frame*Transform3D(Basis(R,pitch)*roll,-U*(rear_y+front_y)*.5)

func pose(steering:float,spin:float,cycle:float,dark:bool,front_spin:=INF,
		brace:=Vector3.ZERO,counter_lean:=.0)->void:
	var f:=Basis(ANGLE.normalized(),steering)
	stem.transform=Transform3D(f,HEAD-f*HEAD)
	front.rotation.x=spin if not is_finite(front_spin) else front_spin
	rear.rotation.x=spin
	wheel_crank.rotation.x=cycle
	if lamp:lamp.visible=dark
	if legs.is_empty():return
	# The shoulders stay closer to upright than the fork. Otherwise a
	# downward glance in a fast turn puts the eye inside a sleeve.
	var upper:=Basis(B,counter_lean)*Basis(U,.36*steering)
	rider.transform=Transform3D(upper,brace*.6+REAR-upper*REAR)
	for i in 2:
		var side:=i*2.-1.
		# Rotate the ankle about the spindle, keeping the platform centred
		# even when the toe comes down during the pushing part of the stroke.
		var tilt:=-.005+.067*side*sin(cycle+.52)
		var spindle:=BB+R*(side*.137)+wheel_crank.transform.basis.y*.17*side
		var ankle:=spindle+Basis(R,tilt)*(U*.068+B*.032)
		var hip:=REAR+R*(side*.086)+U*.084
		var knee:=bend(hip,ankle,-B+R*side*.2,.427,.439)
		link(legs[i][0],hip,knee)
		link(legs[i][1],knee,ankle)
		drape(trousers[i],hip,knee,ankle)
		shoes[i].position=ankle
		shoes[i].rotation.x=tilt
		var glove_frame:=Controls.hand_frame(int(side))
		var hand:=stem.transform*(glove_frame*Vector3(.0,.001,.071))
		# Reach forward with the outside shoulder in tight turns.
		var shoulder:=Basis(B,counter_lean)*Vector3(side*.214,1.306,.137-.09*side*steering)+brace
		shoulder=hand+(shoulder-hand).limit_length(.674)
		var elbow:=bend(shoulder,hand,R*side*.47-U,.347,.344)
		drape(arms[i],shoulder,elbow,hand)
