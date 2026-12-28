extends Node3D
## A small touring bicycle. Local -Z is forward, X runs along the axles.
## Steerer, fork, bars and front wheel share a tilted steering axis.
const Parts=preload("res://game/leisure/props.gd")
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
const SEAT:=Color("713f26")
const GLOVE:=Color("31383c")
const JACKET:=Color("455458")
const DENIM:=Color("374856")
const TEAL:=Color("437972")
const HUB_F:=Vector3(0,.359,-.592)
const HUB_R:=Vector3(0,.359,.593)
const BB:=Vector3(0,.294,.13)
const HEAD:=Vector3(0,.729,-.409)
const TOP:=Vector3(0,.946,-.332)
const POST:=Vector3(0,.796,.254)
const BAR:=Vector3(0,1.041,-.529)
const ANGLE:=Vector3(0,.942,.335)
const REAR:=Vector3(0,.928,.294)
const SQUARE:=Vector3(.326,1.091,-.474)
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

func build(equipped:=true)->void:
	if is_instance_valid(fork):return
	stem.name="Steering"
	add_child(stem)
	frame()
	bars()
	transmission()
	wheels()
	if equipped:
		hands()
		clothes()
	else:
		for s:int in [-1,1]:
			var pedal:=Vector3(.137*s,.17*s,.0)
			k.box(pedal,Vector3(.104,.025,.089),MATTE,.19,.56)
			for z in [-.042,.042]:k.box(pedal+B*z,Vector3(.068,.013,.003),LINING,.36,.4)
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
	k.tube(BB,HEAD,.034,FRAME,.29,.315,18,.028)
	k.tube(POST,TOP-U*.046,.021,FRAME,.22,.337,18,.027)
	k.tube(HEAD,TOP,.0287,FRAME,.27,.34,20)
	k.tube(BB,POST,.024,FRAME,.32,.32,16)
	var axis:=(POST-BB).normalized()
	k.band(POST,axis,.026,.025,GRAPHITE,.57,.45)
	k.tube(POST,REAR,.0162,GRAPHITE,.51,.388,14)
	for anchor:Vector3 in [BB,HEAD,TOP,POST]:
		k.ellipsoid(anchor,Vector3(.027,.027,.027),FRAME,.29,.33)
	for side:int in [-1,1]:
		var a:=R*side
		k.tube(POST-U*.064+a*.018,HUB_R+a*.077,.0127,FRAME,.25,.35,9,.0093)
		k.tube(HUB_R+a*.077,BB+a*.044,.013,FRAME,.24,.376)
		k.tube(HUB_R+a*.074,REAR+a*.069+U*.022+B*.102,.0046,GRAPHITE,.29,.52,6)
		k.tube(REAR+a*.015,REAR+B*.11+U*.046+a*.055,.006,SILVER,.81,.28,7)
		k.bolt(HUB_R+a*.092,a,.011)
	# Riveted saddle and seat clamp.
	k.ellipsoid(REAR+U*.05+B*.037,Vector3(.088,.032,.092),SEAT,.03,.689,Basis.IDENTITY,21,10)
	k.ellipsoid(REAR+U*.055-B*.069,Vector3(.032,.024,.113),SEAT,.03,.681)
	k.band(BB,R,.039,.096,GRAPHITE,.49,.42)
	var f:=(HEAD-BB).normalized()
	for i in 3:
		k.band(BB.lerp(HEAD,.65+i*.036),f,.0315,.010 if i!=1 else .004,LINING,.21,.4,18)
	# Brake line and shift housing clamped below the down tube.
	for s in [-.016,.016]:
		k.curve([TOP+R*s,HEAD-B*.02+R*s,BB-B*.04+R*s,BB-U*.029,HUB_R+R*(s*4.)],.00286,MATTE)
	# Rear mudguard and reflector.
	var mud:=[]
	for i in 31:mud.append(HUB_R+Vector3(0.,cos(-.85+i*.077)*.382,sin(-.85+i*.077)*.382))
	k.curve(mud,.0125,GRAPHITE,.28,.52)
	k.ellipsoid(HUB_R+B*.377+U*.085,Vector3(.029,.023,.014),Color("b93426"),.09,.29)
	k.node(self,"Frame")

func bars()->void:
	for side:int in [-1,1]:
		var a:=R*side
		var bottom:=HUB_F+a*.06
		var foot:=bottom+Vector3(0,.219,.087)
		k.tube(bottom,foot,.0167,GRAPHITE,.49,.35,12,.0227)
		k.band(foot,ANGLE,.024,.023,MATTE,.19,.68,14)
		k.tube(foot,HEAD+R*.056*side,.0161,CHROME,.87,.222)
		k.tube(HEAD+R*.056*side,HEAD,.021,GRAPHITE,.56,.37)
		k.bolt(bottom+a*.015,a,.012)
		k.band(bottom.lerp(foot,.65),ANGLE,.021,.023,LINING,.19,.41)
		# Double-bend swept bar with textured grips and ring clamps.
		var path:=[BAR,BAR+a*.084,BAR+Vector3(.118*side,.007,.003),
			BAR+Vector3(.153*side,.034,.014),BAR+Vector3(.19*side,.047,.024),
			BAR+Vector3(.231*side,.05,.033),BAR+Vector3(.385*side,.05,.069)]
		k.curve(path,.0134,GRAPHITE,.6,.364,14)
		var bar_axis:=Vector3(side,0,.234).normalized()
		var grip:=Vector3(SQUARE.x*side,SQUARE.y,SQUARE.z)
		k.band(grip,bar_axis,.0179,.131,SEAT,.01,.713,17)
		for j in 17:
			k.band(grip+bar_axis*(j-8)*.00742,bar_axis,.01824,.00168,Color("57331f"),.03,.633,15)
		for j in [-1.,1.]:
			k.band(grip+bar_axis*j*.066,bar_axis,.01975,.009,GRAPHITE,.69,.314,16)
			k.band(grip+bar_axis*j*.0598,bar_axis,.01845,.0023,LINING,.66,.29,16)
		k.bolt(grip+bar_axis*.071,bar_axis,.009)
		var clamp:=grip-bar_axis*.088
		k.band(clamp,bar_axis,.018,.024,MATTE,.48,.41,14)
		k.ellipsoid(clamp-B*.028,Vector3(.022,.016,.034),GRAPHITE,.5,.38)
		k.bolt(clamp+U*.015-B*.04,U,.006)
		k.curve([clamp-B*.044,clamp+a*.026-B*.060-U*.012,clamp+a*.055-B*.059-U*.021,clamp+a*.121-B*.042-U*.025],.0068,SILVER,.72,.28,9)
		k.ellipsoid(clamp+a*.121-B*.042-U*.025,Vector3.ONE*.0086,SILVER,.73,.291)
		k.tube(clamp-B*.026,clamp-a*.052-B*.068,.0055,GRAPHITE,.49,.526)
		k.tube(clamp-a*.015-B*.037,clamp-a*.041-B*.058,.00778,CHROME,.77,.24)
		# A housing curves forward, drops out of sight and returns to the fork.
		var hose:=[]
		for j in 21:
			var u:=float(j)/20.
			hose.append((clamp-a*.052-B*.068).bezier_interpolate(
				Vector3(side*.096,1.079,-.746),Vector3(-side*.087,.918,-.875),Vector3(-side*.021,.755,-.428),u))
		k.curve(hose,.0034,MATTE,.11,.52)
		for f in [.17,.84]:
			var j:=int(f*20.)
			k.band(hose[j],(hose[j+1]-hose[j-1]).normalized(),.00453,.011,GRAPHITE,.44,.319,8)
		if side>0:
			k.tube(HEAD+U*.119,HEAD-U*.105,.015,GRAPHITE,.65,.31)
			k.box(clamp+bar_axis*.019-U*.023+B*.012,Vector3(.028,.011,.036),MATTE,.12,.52)
			k.box(clamp+bar_axis*.015-U*.016+B*.02,Vector3(.017,.003,.021),SILVER,.52,.45)
	# Head tube spacers, the four recessed bolts and an old brass bell.
	var axis:=ANGLE.normalized()
	k.tube(TOP-U*.014,TOP+axis*.075,.018,GRAPHITE,.54,.32,18)
	for i in 4:k.band(TOP+axis*(i*.009),axis,.022,.0057,MATTE,.35,.454,20)
	var pivot:=TOP+axis*.056
	k.band(pivot,axis,.025,.048,GRAPHITE,.61,.41)
	k.tube(pivot,BAR,.0189,GRAPHITE,.53,.359,16,.023)
	k.bolt(pivot+axis*.024,axis,.0145)
	k.band(BAR,R,.0238,.07,MATTE,.52,.322,16)
	for side:float in [-.024,.024]:
		k.band(BAR+R*side,R,.025,.012,GRAPHITE,.52,.37,16)
		k.bolt(BAR+R*side+U*.018+B*.018,Vector3(0,.72,.694).normalized(),.0057)
	k.band(BAR+Vector3(-.171,.045,.022),R,.018,.023,MATTE,.41,.38)
	var bell:=BAR+Vector3(-.173,.079,.023)
	k.band(bell-U*.017,U,.017,.024,GRAPHITE,.48,.309)
	k.ellipsoid(bell,Vector3(.029,.018,.029),Color("cf9a57"),.76,.303,Basis.IDENTITY,24)
	k.loop(bell-U*.003,U,.029,.00146,Color("976739"),.82,.261,25,6)
	k.bolt(bell+U*.017,U,.0041)
	k.tube(bell-U*.009,bell+B*.048-U*.018,.0037,GRAPHITE,.56,.326)
	k.ellipsoid(bell+B*.05-U*.017,Vector3(.012,.006,.008),MATTE)
	var light:=BAR+Vector3(0.,-.024,-.102)
	k.tube(BAR,light,.012,GRAPHITE,.58,.41)
	k.band(light,B,.029,.108,GRAPHITE,.58,.354,17)
	for i in 4:k.band(light+B*(i*.008-.014),B,.031,.003,MATTE,.46,.452,18)
	k.band(light-B*.054,B,.024,.014,CHROME,.68,.216,18)
	k.ellipsoid(light-B*.061,Vector3(.022,.022,.006),Color("efeedb"),.31,.272)
	fork=k.node(stem,"Fork and swept bars")
func transmission()->void:
	k.loop(R*.055,R,.082,.006,GRAPHITE,.73,.291,52,7)
	k.loop(R*.058,R,.073,.0038,SILVER,.7,.359,52,7)
	for i in 5:
		var az:=TAU*i/5.
		var v:=Vector3(0,cos(az),sin(az))
		k.tube(R*.053,R*.056+v*.076,.011,GRAPHITE,.52,.45,8,.0068)
		k.bolt(R*.063+v*.068,R,.0048)
	for s:int in [-1,1]:
		var crank:=Vector3(s*.078,0,0)
		k.tube(O,crank,.019,MATTE,.51,.451)
		k.tube(crank,crank+U*.17*s,.017,GRAPHITE,.62,.34,9,.012)
		k.band(crank+U*.17*s+R*s*.025,R,.008,.057,CHROME,.74,.295)
	wheel_crank=k.node(self,"Cranks")
	wheel_crank.position=BB
	for i in 6:k.loop(HUB_R+R*(.042+i*.0048),R,.052-i*.005,.0033,GRAPHITE,.75,.32,30,6)
	k.curve([HUB_R+Vector3(.06,.029,0.),BB+Vector3(.06,.082,0)],.0046,GRAPHITE,.73,.411)
	k.curve([HUB_R+Vector3(.06,-.035,.001),HUB_R+Vector3(.06,-.117,.012),BB+Vector3(.06,-.082,.0)],.0047,GRAPHITE,.67,.417)
	k.tube(HUB_R+R*.065,HUB_R+Vector3(.064,-.117,.013),.016,GRAPHITE,.62,.52,8,.012)
	k.node(self,"Drivetrain")

func wheels()->void:
	k.loop(O,R,.335,.024,MATTE,.02,.846,68,12,1.05)
	for s:int in [-1,1]:
		k.loop(R*s*.021,R,.326,.0035,Color("897455"),.04,.623,61,6)
		k.loop(R*s*.013,R,.314,.0041,SILVER,.56,.416,55,6)
	k.loop(O,R,.309,.008,GRAPHITE,.51,.462,58,8,2.)
	k.loop(-R*.046,R,.084,.0056,SILVER,.78,.316,45,6,.47)
	k.band(O,R,.015,.118,GRAPHITE,.54,.394)
	for i in 32:
		var f:=Basis(R,TAU*i/32.)
		var sign_x:=1 if i%2==0 else -1
		var point:=f.y*.306
		k.tube(Vector3(.037*sign_x,0,0)+f.z*(.011 if i%4<2 else -.011),point,.0009,SILVER,.66,.37,4,-1.,false)
		if i%4==0:k.tube(R*-.044+f.y*.014,-R*.046+f.y*.084,.004,GRAPHITE,.54,.36,5)
		if i%16==3:
			k.box(f.y*.237,Vector3(.008,.028,.076),LINING,.18,.4,f)
	# Broken chevron tread around the tyre.
	for i in 68:
		var f:=Basis(R,TAU*i/68.)
		for s:int in [-1,1]:
			var q:=f*Vector3(.011*s,.356,0)
			k.tube(q-R*s*.010+f.y*.002-f.z*.004,q+R*s*.008-f.y*.004+f.z*.003,.003,Color("232728"),.01,.793,5,-1.,false)
	k.tube(U*.273,U*.309,.0029,MATTE,.43,.472,7)
	front=k.node(stem,"Front wheel")
	rear=MeshInstance3D.new()
	rear.name="Rear wheel"
	rear.mesh=front.mesh
	rear.material_override=front.material_override
	add_child(rear)
	front.position=HUB_F
	rear.position=HUB_R

static func palm(q:Vector3)->float:
	# Back of the hand, knuckle row, heel and wrist as a single padded skin.
	var d:=Parts.egg(q,Vector3(0.,.021,.026),Vector3(.044,.024,.042))
	d=Parts.melt(d,Parts.egg(q,Vector3(.002,.008,.056),Vector3(.035,.028,.034)),.024)
	for j in 4:
		d=Parts.melt(d,Parts.egg(q,Vector3((j-1.6)*.021,.029-absf(j-1.2)*.0021,-.005+.003*j),Vector3(.0122,.0125,.018)),.011)
	d=Parts.melt(d,Parts.egg(q,Vector3(-.031,.008,.038),Vector3(.019,.019,.027)),.017)
	var ripple:=sin(q.z*310.+3.*sin(q.x*71.))*smoothstep(.031,.052,q.z)
	return d+.00042*ripple

func hands()->void:
	for s:int in [-1,1]:
		glove(k,Vector3(SQUARE.x*s,SQUARE.y,SQUARE.z),Basis(U,-.222*s),s)
	k.node(stem,"Gloves")

# X follows the grip towards the little finger, Y leaves the back of the hand,
# Z leads to the wrist. On a rod the wrist trails along the grip by `rake`.
static func glove(k:Parts,grip:Vector3,f:Basis,s:int,rake:=0.)->void:
	# Two gloves fitted around the grips. The thumb curls towards the brake
	# while the index lies farther forward than the other three fingers.
	k.blob(grip+f*Vector3(0.,.016,.026),f,func(q:Vector3)->float:
		return palm(Vector3(q.x*s-rake*maxf(0.,q.z+.026),q.y+.016,q.z+.026)),.05,GLOVE,.86,34,22)
	for j in 4:
		var u:=(j-1.6)*.021*s
		var shift:=.006 if j==3 else .0
		var r:=.0107 if j!=3 else .0097
		var bends:=[Vector3(u,.0315,.006),Vector3(u,.0285,-.014),
			Vector3(u+.001*s,.017,-.0255+shift),Vector3(u+.002*s,.001,-.0295+shift),
			Vector3(u,-.016,-.023+shift),Vector3(u,-.021,-.011+shift)]
		var path:=[]
		for i in 16:
			var v:=i/3.
			var i0:=mini(floori(v),4)
			path.append(grip+f*(bends[i0] as Vector3).cubic_interpolate(bends[i0+1],
				bends[maxi(0,i0-1)],bends[mini(5,i0+2)],v-i0))
		k.curve(path,r,GLOVE.darkened(.21),.0,.87,16)
		k.ellipsoid(path[-1],Vector3(r*.96,r,r),GLOVE.darkened(.21),.0,.87,Basis.IDENTITY,16,8)
		# Seam welts at the two visible joints.
		for i in [5,9]:
			k.loop(path[i],(path[i+1]-path[i-1]).normalized(),r*.985,.0009,GLOVE.lightened(.05),.0,.8,18,5)
	var thumb:=[Vector3(-.021*s,.012,.05),Vector3(-.034*s,.0105,.041),Vector3(-.0435*s,.004,.029),
		Vector3(-.0475*s,-.009,.0155),Vector3(-.0475*s,-.019,.003),Vector3(-.0455*s,-.024,-.007)]
	for i in 6:thumb[i]=grip+f*(thumb[i]+R*(rake*s*.62*maxf(0.,thumb[i].z-.004)))
	if rake!=0.:k.ellipsoid(thumb[0],Vector3.ONE*.0132,GLOVE.darkened(.12),.0,.87,f,16,9)
	k.curve(thumb,.0128,GLOVE.darkened(.12),.0,.87,18)
	k.ellipsoid(thumb[5],Vector3(.0124,.0122,.0142),GLOVE.darkened(.12),.0,.87,f,16,9)
	# Stitched wrist cinch and reflective piping.
	var j:=grip+f*Vector3(rake*s*.059,.01,.059)
	var axis:=(f.z+f.x*(rake*s)-.31*(U if rake==0. else f.y)).normalized()
	k.tube(j-axis*.0225,j+axis*.0225,.0352,GLOVE,.0,.85,32,.0372)
	k.loop(j+axis*.0225,axis,.0362,.0018,GLOVE.darkened(.3),.0,.85,34,7)
	k.loop(j-axis*.009,axis,.0357,.0031,Color("545b58"),.0,.79,34,7,1.9)
	var across:=f.y.cross(axis).normalized()
	var cinch:=Basis(across,axis.cross(across),axis)
	k.box(j+cinch.y*.0375+axis*.004,Vector3(.031,.0036,.021),GRAPHITE,.0,.77,cinch)
	k.box(j+cinch.y*.0397+axis*.004+across*s*.0085,Vector3(.009,.0012,.0165),LINING.darkened(.12),.0,.66,cinch)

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
		k.box( Vector3(0.,-.068,-.034),Vector3(.108,.025,.089),MATTE,.19,.56)
		for z in [-.076,.007]:k.box(Vector3(.002*s,-.068,z),Vector3(.067,.013,.003),LINING,.36,.4)
		k.ellipsoid(Vector3(0.,-.034,-.03),Vector3(.056,.026,.143),Color("aa9d80"),.0,.672)
		k.ellipsoid(Vector3(.002*s,.005,-.032),Vector3(.054,.045,.137),Color("463d34"),.01,.78)
		k.ellipsoid(Vector3(.0,.018,.019),Vector3(.051,.053,.079),Color("4e463d"),.01,.829)
		for i in 5:
			k.tube(Vector3(-.028,.051-i*.003,-.032-i*.012),Vector3(.028,.051-i*.003,-.024-i*.012),.0025,Color("af9e82"),.03,.718,6)
		var shoe:=k.node(self,"Sneaker")
		shoes.append(shoe)
		if s<0:k.limb(jeans,-.16,1.96,74,.433,DENIM,.852,28)
		trousers.append(bent("Trouser leg",trousers[0] if s>0 else null))
		# Joint frames of the leg, also used by the linkage checks.
		var pair:=[Node3D.new(),Node3D.new()]
		for bone:Node3D in pair:add_child(bone)
		legs.append(pair)
		if s<0:
			k.limb(jacket,-.18,1.892,86,.345,JACKET,.838,32)
			k.limb(knit,1.875,1.93,3,.345,Color("293436"),.88,96)
			k.limb(knit,1.93,1.944,1,.345,TEAL.darkened(.12),.84,96)
			k.limb(knit,1.944,2.11,6,.345,Color("293436"),.88,96)
		arms.append(bent("Sleeve",arms[0] if s>0 else null))
	stitch()

func stitch()->void:
	# The body is only a shadow caster to keep first-person vision free.
	k.ellipsoid(Vector3(0.,1.211,.231),Vector3(.21,.32,.133),JACKET,0.,.81,Basis(R,-.26))
	k.ellipsoid(Vector3(0.,1.522,.133),Vector3(.105,.142,.118),JACKET)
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

func pose(steering:float,spin:float,cycle:float,dark:bool)->void:
	var f:=Basis(ANGLE.normalized(),steering)
	stem.transform=Transform3D(f,HEAD-f*HEAD)
	front.rotation.x=spin
	rear.rotation.x=spin
	wheel_crank.rotation.x=cycle
	if lamp:lamp.visible=dark
	if legs.is_empty():return
	for i in 2:
		var side:=i*2.-1.
		var ankle:=BB+R*(side*.137)+U*.069+wheel_crank.transform.basis.y*.17*side+B*.032
		var hip:=REAR+R*(side*.086)+U*.084
		var knee:=bend(hip,ankle,-B+R*side*.2,.427,.439)
		link(legs[i][0],hip,knee)
		link(legs[i][1],knee,ankle)
		drape(trousers[i],hip,knee,ankle)
		shoes[i].position=ankle
		shoes[i].rotation.x=-.028+.122*side*sin(cycle+.52)
		var hand:=stem.transform*(Vector3(SQUARE.x*side,SQUARE.y,SQUARE.z)+Vector3(-.013*side,.0,.072))
		var shoulder:=Vector3(side*.214,1.306,.137)
		var elbow:=bend(shoulder,hand,R*side*.47-U,.347,.344)
		drape(arms[i],shoulder,elbow,hand)
