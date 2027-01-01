extends RefCounted
## Matched lever housings, contact points and the small instruments mounted
## on the steering assembly. Local hand X goes towards the bar end on both
## grips, Y points up and Z returns to the wrist. The shader uses these axes
## to curl the two leading fingers onto each moving brake lever.
const MeshKit=preload("res://game/leisure/cycle_parts.gd")
const R:=Vector3.RIGHT
const U:=Vector3.UP
const B:=Vector3.BACK
const BRASS:=Color("d9a855")
const GOLD:=Color("f1c673")
const LEATHER:=Color("945132")
const STEEL:=Color("aebbbd")
const POLISH:=Color("d3dcdb")
const PAINT:=Color("214d4b")
const DARK:=Color("222b30")
const BLACK:=Color("171f22")
const RUBBER:=Color("262728")
const GLOVE:=Color("344448")
const BAR:=Vector3(0,1.041,-.529)
const GRIP:=Vector3(.326,1.091,-.474)
const PIVOT:=Vector3(-.081,-.005,-.043)
const BELL:=Vector3(-.175,1.122,-.501)
const DIAL:=Vector3(.0,1.098,-.487)
const FACE:=Vector3(.0,.795266,.606203)
const STRIKE:=Vector3(-.229,1.103,-.448)

static func hand_frame(side:int)->Transform3D:
	var grip:=GRIP
	grip.x*=side
	var basis:=Basis(U,-.222*side)
	basis.x*=side
	return Transform3D(basis,grip)

static func cockpit(k:MeshKit)->void:
	k.kind=MeshKit.STEM
	var steel:=Color("38484a")
	for side:int in [-1,1]:
		var f:=hand_frame(side)
		var bar:=MeshKit.through([BAR,BAR+R*.071*side,BAR+Vector3(.106*side,.005,.002),
			BAR+Vector3(.152*side,.035,.015),BAR+Vector3(.191*side,.047,.024),
			f*Vector3(-.104,0,0),f*Vector3(-.041,0,0),f*Vector3(.059,0,0)],3)
		k.curve(bar,.0134,steel,.68,.32,20)
		for ring in [.056,.063,.078]:
			k.band(BAR+R*side*ring,R,.0138,.002 if ring!=.063 else .006,GOLD,.47,.334,18)
		grips(k,f,side)
		brakes(k,f,side)
		k.kind=MeshKit.STEM
	k.kind=MeshKit.PLAIN
	ringer(k)
	compass(k)
	headlight(k)

static func grips(k:MeshKit,f:Transform3D,side:int)->void:
	var axis:=f.basis.x
	var at:=f.origin
	k.kind=MeshKit.GRIP
	k.band(at,axis,.018,.131,LEATHER,.013,.674,26)
	# Supple lock-on grips with a stitched underside and a rolled edge.
	for j in [-1.,1.]:
		k.loop(at+axis*j*.056,axis,.01785,.00124,Color("68371d"),.01,.611,22,6)
		k.loop(at+axis*j*.059,axis,.0179,.00131,BRASS,.32,.294,22,6)
	k.kind=MeshKit.PLAIN
	for j in [-1.,1.]:
		k.band(at+axis*j*.066,axis,.0199,.011,DARK,.62,.342,24)
		k.band(at+axis*j*.062,axis,.0201,.00183,GOLD,.65,.254,24)
	k.band(at+axis*.072,axis,.0179,.0038,RUBBER,.021,.64,24)
	k.allen(at+axis*.074,axis,.0081)
	k.band(at-axis*.085,axis,.0179,.023,BLACK,.55,.324,20)
	k.band(at-axis*.097,axis,.0182,.004,PAINT,.43,.33,18)
	if side<0:return
	# Two vertically offset thumb paddles below the bar.
	k.ellipsoid(f*Vector3(-.075,-.019,.008),Vector3(.025,.014,.025),DARK,.19,.52)
	for i in 2:
		var paddle:=f*Vector3(-.066+.026*i,-.028-.009*i,.031-.018*i)
		k.tube(at-axis*.079-U*.019,paddle,.00541,BLACK,.37,.467)
		k.ellipsoid(paddle,Vector3(.014,.004,.012),RUBBER,.04,.57)
		for j in [-.003,.002]:
			k.tube(paddle-R*.007+B*j+U*.0033,paddle+R*.007+B*j+U*.0033,.001,STEEL,.34,.52,6)

static func brakes(k:MeshKit,f:Transform3D,side:int)->void:
	var at:=f.origin
	var mount:=f*PIVOT
	k.ellipsoid(f*Vector3(-.082,.0,-.022),Vector3(.022,.016,.034),DARK,.53,.32)
	k.band(mount,U,.013,.029,BLACK,.62,.32,16)
	k.band(mount+U*.0145,U,.0115,.0029,STEEL,.68,.292,18)
	k.allen(mount+U*.0165,U,.0064)
	var pipe:=f*Vector3(-.127,.0,-.051)
	var outlet:=f*Vector3(-.091,.001,-.031)
	var d:=outlet.direction_to(pipe)
	k.tube(outlet,pipe,.0075,BLACK,.38,.38,16,.0054)
	k.band(outlet.lerp(pipe,.59),d,.0084,.018,STEEL,.78,.26,16)
	k.band(outlet.lerp(pipe,.76),d,.0088,.0048,DARK,.51,.31,12)
	k.band(pipe,d,.0059,.011,BRASS,.54,.36,10)
	# Silver blade, each grip a matching pair of fingers resting on it.
	k.kind=MeshKit.LEVER
	var blade:=MeshKit.through([mount,f*Vector3(-.065,-.010,-.057),
		f*Vector3(-.041,-.016,-.065),f*Vector3(-.013,-.018,-.066),
		f*Vector3(.002,-.018,-.065),f*Vector3(.015,-.017,-.060)],4)
	k.curve(blade,.0058,POLISH,.72,.248,12)
	k.ellipsoid(blade[-1],Vector3(.0072,.0072,.0068),STEEL,.65,.26)
	k.kind=MeshKit.CABLE
	# Rear brake housing crosses in front of the head tube before the
	# guide on the frame. The fork line stays on the left stanchion.
	var hose:=[]
	for j in 28:
		var u:=float(j)/27.
		var end:=Vector3(-.053,.754,-.412) if side>0 else Vector3(-.058,.751,-.422)
		hose.append(pipe.bezier_interpolate(pipe+d*.164,
			Vector3(.084*side,1.024-.086*side,-.853-.031*side),end,u))
	k.curve(hose,.00371,Color("323738"),.12,.469,9)
	k.kind=MeshKit.PLAIN
	for j in [3,20,24]:
		k.band(hose[j],(hose[j+1]-hose[j-1]).normalized(),.00449,.01,STEEL if j==3 else DARK,.44,.319,9)

static func ringer(k:MeshKit)->void:
	k.band(BAR+Vector3(-.176,.043,.021),R,.018,.022,BLACK,.43,.389)
	k.band(BELL-U*.023,U,.017,.024,DARK,.48,.309)
	k.kind=MeshKit.BELL
	k.ellipsoid(BELL,Vector3(.032,.024,.032),BRASS,.76,.262,Basis.IDENTITY,34,14)
	k.loop(BELL-U*.004,U,.0317,.00154,Color("89532c"),.75,.243,32,8)
	k.loop(BELL+U*.004,U,.0317,.00081,Color("ffe09c"),.78,.261,34,5)
	k.kind=MeshKit.PLAIN
	k.band(BELL+U*.023,U,.0073,.005,Color("925b32"),.56,.337)
	k.allen(BELL+U*.0255,U,.0046,true)
	k.kind=MeshKit.STRIKER
	k.curve([BELL-U*.022,BELL-U*.017+B*.042,STRIKE],.0035,DARK,.43,.392,10)
	k.ellipsoid(STRIKE,Vector3(.015,.0068,.012),RUBBER,.045,.58,Basis.IDENTITY,18)
	for j in [-.005,.0,.005]:
		k.tube(STRIKE-R*.008+U*.005+B*j,STRIKE+R*.008+U*.005+B*j,.0014,GOLD,.53,.42,6)
	k.kind=MeshKit.PLAIN

static func compass(k:MeshKit)->void:
	# A glass-covered compass is clamped to the stem. The magnetic card
	# rotates independently of the fork, including on an unmounted bicycle.
	k.tube(BAR+U*.005,DIAL-FACE*.023,.016,DARK,.49,.38,20)
	k.band(DIAL-FACE*.02,FACE,.038,.023,BLACK,.41,.38,40)
	k.band(DIAL-FACE*.009,FACE,.043,.021,DARK,.53,.315,48)
	k.loop(DIAL-FACE*.012,FACE,.0428,.00153,BRASS,.73,.265,48,6)
	k.loop(DIAL+FACE*.001,FACE,.0398,.0032,GOLD,.75,.259,52,10)
	k.loop(DIAL+FACE*.001,FACE,.0365,.00134,BLACK,.16,.51,48,6)
	k.kind=MeshKit.COMPASS
	k.ellipsoid(DIAL,Vector3(.0375,.0039,.0375),Color("193332"),.011,.287,
		Basis(R,FACE,R.cross(FACE)),48,9)
	k.kind=MeshKit.PLAIN
	k.allen(DIAL+FACE*.004,FACE,.00243,true)
	for j:int in [-1,1]:
		var side:=R*j*.032
		k.tube(BAR+side,DIAL+side-FACE*.024,.0043,DARK,.53,.379,8)

static func headlight(k:MeshKit)->void:
	var lamp:=BAR+Vector3(0.,-.024,-.102)
	k.tube(BAR,lamp,.013,DARK,.56,.342,16)
	k.band(lamp,B,.030,.111,BLACK,.56,.343,24)
	k.ellipsoid(lamp+B*.049,Vector3(.0295,.0295,.012),PAINT,.46,.352)
	for i in 6:k.loop(lamp+B*(i*.008-.016),B,.0305,.0021,DARK,.55,.391,24,7)
	k.band(lamp-B*.046,B,.032,.018,PAINT,.54,.325,24)
	k.loop(lamp-B*.055,B,.0295,.0026,STEEL,.74,.216,24,7)
	k.ellipsoid(lamp+U*.03-B*.031,Vector3(.008,.0029,.008),RUBBER,.013,.66)
	k.kind=MeshKit.LENS
	k.ellipsoid(lamp-B*.056,Vector3(.028,.028,.007),Color("dddcc2"),.34,.238,Basis.IDENTITY,24)
	k.ellipsoid(lamp+U*.0328-B*.031,Vector3(.003,.0015,.003),GOLD,.14,.27)
	k.kind=MeshKit.PLAIN

static func palm(q:Vector3)->float:
	# Back of the hand, knuckle row, heel and wrist as a single padded skin.
	var d:=MeshKit.egg(q,Vector3(0.,.021,.026),Vector3(.044,.024,.042))
	d=MeshKit.melt(d,MeshKit.egg(q,Vector3(.002,.008,.056),Vector3(.035,.028,.034)),.024)
	for j in 4:
		d=MeshKit.melt(d,MeshKit.egg(q,Vector3((j-1.6)*.021,.029-absf(j-1.2)*.0021,-.005+.003*j),Vector3(.0122,.0125,.018)),.011)
	d=MeshKit.melt(d,MeshKit.egg(q,Vector3(-.031,.008,.038),Vector3(.019,.019,.027)),.017)
	var ripple:=sin(q.z*310.+3.*sin(q.x*71.))*smoothstep(.031,.052,q.z)
	return d+.00042*ripple

static func hands(k:MeshKit)->void:
	for side:int in [-1,1]:
		var f:=hand_frame(side)
		var orientation:=Basis(U,-.222*side)
		k.kind=MeshKit.PALM
		k.blob(f*Vector3(0.,.016,.026),orientation,func(q:Vector3)->float:
			return palm(Vector3(q.x*side,q.y+.016,q.z+.026)),.05,GLOVE,.823,42,26)
		for j in 4:finger(k,f,orientation,j)
		thumb(k,f,orientation,side)
		cuff(k,f,side)
	k.kind=MeshKit.PLAIN

static func finger(k:MeshKit,f:Transform3D,orientation:Basis,j:int)->void:
	var u:=(j-1.6)*.021
	var shift:=.005 if j==3 else .0
	var r:=.0106 if j!=3 else .00962
	var controls:Array
	if j<2:
		# The pads wrap the forward edge of the lever. Both indices and
		# middle fingers keep that contact right through the pull.
		controls=[Vector3(u,.0315,.006),Vector3(u-.001,.029,-.014),
			Vector3(u-.002,.025,-.035),Vector3(u-.003,.016,-.059),
			Vector3(u-.002,.002,-.076),Vector3(u,-.016-j*.002,-.0815)]
		k.kind=MeshKit.INDEX
	else:
		controls=[Vector3(u,.0315,.006),Vector3(u,.0285,-.014),
			Vector3(u+.001,.017,-.0255+shift),Vector3(u+.002,.001,-.0295+shift),
			Vector3(u,-.016,-.023+shift),Vector3(u,-.021,-.011+shift)]
		k.kind=MeshKit.PALM
	var path:=MeshKit.through(controls,3)
	for i in path.size():path[i]=f*path[i]
	k.curve(path,r,Color("263034"),.014,.802,14)
	k.ellipsoid(path[-1],Vector3(r*.96,r,r),Color("292e30"),.0,.81,orientation,14,7)
	# Knuckle protectors are short boxes of moulded rubber stitched into
	# the glove. They move with the fingers, clear of the seam welts.
	k.ellipsoid(f*Vector3(u,.037-.001*absf(j-1.2),.001),Vector3(.009,.0058,.014),Color("223032"),.04,.541,orientation,16,7)
	for i in [5,9]:
		var d:=(path[i+1]-path[i-1]).normalized()
		k.loop(path[i],d,r*.975,.00093,Color("506160"),.012,.714,16,6)

static func thumb(k:MeshKit,f:Transform3D,orientation:Basis,side:int)->void:
	var points:Array
	if side<0:
		# Reach just around the upper edge of the leather grip. At rest
		# the side of the thumb is already touching the striker.
		points=[Vector3(-.021,.013,.049),Vector3(-.034,.012,.043),
			Vector3(-.048,.013,.039),Vector3(-.058,.014,.038),Vector3(-.067,.014,.039)]
		k.kind=MeshKit.THUMB
	else:
		points=[Vector3(-.021,.012,.05),Vector3(-.034,.01,.041),Vector3(-.044,.004,.029),
			Vector3(-.0475,-.009,.0155),Vector3(-.0475,-.019,.003),Vector3(-.0455,-.024,-.007)]
		k.kind=MeshKit.PALM
	var path:=MeshKit.through(points,3)
	for i in path.size():path[i]=f*path[i]
	k.curve(path,.0127,GLOVE.darkened(.16),.0,.816,16)
	k.ellipsoid(path[-1],Vector3(.0132,.0123,.0134),GLOVE.darkened(.16),.0,.814,orientation,14,8)
	k.loop(path[7],(path[8]-path[6]).normalized(),.01252,.00103,Color("27282a"),.0,.826,14,5)

static func cuff(k:MeshKit,f:Transform3D,side:int)->void:
	var base:=f*Vector3(.0,.01,.059)
	var axis:=(f.basis.z-.31*U).normalized()
	k.kind=MeshKit.CUFF
	k.tube(base-axis*.0225,base+axis*.0225,.0355,Color("263439"),.0,.872,36,.0374)
	k.loop(base+axis*.0225,axis,.0369,.00184,BLACK,.012,.851,32,7)
	k.loop(base-axis*.009,axis,.03584,.00221,Color("8b9b8a"),.014,.695,32,7,1.53)
	var across:=U.cross(axis).normalized()
	var cinch:=Basis(across,axis.cross(across),axis)
	k.kind=MeshKit.GUARD
	k.box(base+cinch.y*.0374+axis*.004,Vector3(.038,.0044,.022),DARK,.012,.764,cinch)
	for j in [0,1]:
		k.box(base+cinch.y*.0401+axis*.004+across*side*(.011-.006*j),
			Vector3(.003,.0014,.015),GOLD if j==0 else Color("ad6635"),.02,.593,cinch)
