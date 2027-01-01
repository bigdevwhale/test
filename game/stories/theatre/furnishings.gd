extends "res://game/stories/theatre/craft.gd"
## 16 mm projector, folding chairs and pontoons assembled around an existing
## wooden landing. Nothing here registers as a permanent town structure.
const TARGET:=Vector3(0,2.1,-6.34)
const WIDTH:=6.08
const HEIGHT:=3.42
const PROJECTOR:=Vector3(0,1.42,1.91)
const GLASS:=Color("e08141")
var hubs:Array[Node3D]=[]
var bulbs:=PackedVector3Array()
var lamps:=PackedVector3Array()
var lens:=Vector3.ZERO
var deck:=.0
var port:=1.

func float_stage(freeboard:float)->void:
	deck=.287-freeboard
	var c:=Vector3(0,deck,TARGET.z)
	for i in 6:
		var under:=c+R*(i-2.5)*1.363
		rod(under-U*.29-B*.818,under-U*.29+B*.818,.241,FRAME,16)
		for j:float in [-1.,1.]:
			rod(under-U*.29-B*.576*j,under-U*.29-B*.619*j,.248,BLACK,16)
		box(under-U*.137,.176,.162,2.16,CEDAR)
	for i in 12:
		box(c+B*(i-5.5)*.177-U*.041,7.93,.082,.17,OAK if i%2 else PINE)
	for sign_:float in [-1.,1.]:
		box(c+B*sign_*1.1-U*.104,7.984,.251,.07,VARNISH)
		box(c+R*sign_*3.967-U*.091,.076,.24,2.18,OAK)
		for i in 8:
			var bolt:=c+Vector3((i-3.5)*1.067,-.104,1.134*sign_)
			rod(bolt,bolt+B*.016*sign_,.02,ZINC)
		var post:=Vector3(3.43*sign_,deck,TARGET.z)
		box(post+U*(4.42-deck)*.5,.134,4.42-deck,.134,PINE)
		for z:float in [-1.,1.]:
			var foot:=post+B*z*.904
			rod(foot,post+B*z*.068+U*1.391,.044,ZINC)
			box(foot+U*.058,.21,.115,.22,FRAME)
			rod(foot+U*.125-R*.131,foot+U*.125+R*.131,.037,TIN)
		for h:float in [.19,1.41,3.98,4.34]:
			box(post+U*(h-deck),.139,.072,.139,INK)
		# Mooring lines to the two outer bollards of the landing.
		rope(post+R*sign_*.312+B*.994+U*.063,Vector3(sign_*4.,.092,-2.16),.23,.019,ROPE)
		box(Vector3(0.,TARGET.y+1.972*sign_,TARGET.z),6.91,.096,.095,PINE)
	for i in 2:
		var side:=float(i*2-1)
		for j in 16:
			var x:=(j-7.5)*.396
			var p:=TARGET+Vector3(x,side*(HEIGHT*.5+.039),.012)
			circle(p,B,.022,.0057,ZINC)
			rod(p,p+U*.239*side+B*.037,.0095,ROPE,7)
		for j in 9:
			var y:=(j-4)*.425
			var p:=TARGET+Vector3(side*(WIDTH*.5+.039),y,.012)
			circle(p,B,.022,.0057,ZINC)
			rod(p,p+R*.357*side+B*.062,.0095,ROPE,7)

func reel(place:Vector3,parent:Node3D)->void:
	var hub:=Node3D.new()
	hub.position=place
	parent.add_child(hub)
	hubs.append(hub)
	frame=Transform3D.IDENTITY
	rod(-R*.036,R*.036,.045,BLACK,24)
	rod(-R*.032,R*.032,.112,COPPER,36)
	for side:float in [-1.,1.]:
		var scalp:=R*side*.035
		circle(scalp,R,.184,.011,TIN)
		circle(scalp,R,.173,.006,ZINC)
		for j in 6:
			var radial:=Vector3(0,sin(j*TAU/6.),cos(j*TAU/6.))
			box(scalp+radial*.112,.012,.034,.15,TIN,Basis(R,-j*TAU/6.))
			rod(scalp+radial*.067,scalp+radial*.067+R*.011*side,.006,BLACK,6)
		rod(scalp,scalp+R*.009*side,.057,ZINC,28)
		rod(scalp+R*.009*side,scalp+R*.019*side,.034,TIN,24)
		rod(scalp+R*.019*side,scalp+R*.032*side,.017,BLACK,9)
	finish(hub)

func machine(parent:Node3D,side:float)->void:
	port=side
	var pf:=Transform3D(Basis(R,.077),PROJECTOR)
	for side_:float in [-1.,1.]:
		reel(pf*Vector3(.059*side,.407,side_*.245),parent)
	frame=pf
	box(Vector3.ZERO,.285,.327,.614,FRAME)
	box(U*.169,.274,.021,.582,INK)
	box(-U*.186,.314,.048,.654,BLACK)
	box(B*.311,.265,.298,.021,INK)
	for j in 9:
		box(B*.323+U*(j-4)*.027,.179,.014,.012,ZINC)
	# Die-cast side panels, slotted cooling vents and a brass pilot switch.
	for sign_:float in [-1.,1.]:
		var face:=R*.147*sign_
		box(face,.013,.277,.552,INK)
		box(face*1.05,.011,.259,.53,FRAME)
		for j in 11:box(face*1.1+B*.118+U*(j-5)*.018,.006,.008,.227,BLACK)
		for j in 3:
			var stem:=face*1.09-B*.142+U*(j-1)*.075
			rod(stem,stem+R*.021*sign_,.032,BLACK,16)
			rod(stem+R*.021*sign_,stem+R*.034*sign_,.025,BRASS,16)
	for sign_:float in [-1.,1.]:
		var p:=Vector3(-.017*side,.407,sign_*.245)
		rod(Vector3(-.017*side,.112,sign_*.106),p,.031,FRAME)
		rod(p-R*.034*side,p+R*.052*side,.039,BRASS)
		var roller:=Vector3(.059*side,.193,sign_*.237)
		rod(roller-R*.038,roller+R*.038,.026,ZINC)
		rod(roller,roller+B*sign_*.106+U*.206,.009,COPPER,7)
	# The optical axis rises to the middle of the canvas.
	for part:Array in [[.30,.351,.103,BLACK],[.351,.415,.088,ZINC],[.407,.489,.079,BLACK],
			[.428,.445,.083,BRASS],[.486,.502,.087,INK],[.5,.504,.073,LENS]]:
		rod(-B*part[0],-B*part[1],part[2],part[3],32)
	lens=pf*Vector3(0,0,-.505)
	frame=Transform3D(Basis.IDENTITY,PROJECTOR-U*.24)
	box(Vector3.ZERO,1.21,.084,.832,OAK)
	box(-U*.069,1.164,.071,.765,VARNISH)
	for i:float in [-1.,1.]:
		for j:float in [-1.,1.]:
			var p:=Vector3(.493*i,-.063,.284*j)
			rod(p,Vector3(.549*i,-1.167,-.313*j),.025,FRAME)
			rod(Vector3(.549*i,-1.167,-.313*j),Vector3(.549*i,-1.179,-.313*j),.039,BLACK)
		rod(Vector3(-.525,-.795,i*.105),Vector3(.525,-.795,i*.105),.013,ZINC)
	# Stacked film cans, a coil of power cord and the empty transport case.
	for j in 2:
		var p:=Vector3(.397*side,.043+.065*j,-.036)
		rod(p,p+U*.058,.172,ZINC,32)
		rod(p+U*.047,p+U*.061,.175,TIN,32)
		box(p+U*.062,.19,.002,.075,ROPE,Basis(U,.48*j))
	var contact:=Vector3(-.381*side,-1.154,.18)
	rope(Vector3(-.12*side,.195,.298),contact,.39,.009,BLACK)
	for j in 6:circle(contact+U*(j*.013)+R*.021*j,U,.138-.006*j,.0072,BLACK)
	frame=Transform3D(Basis(U,-.2*side),PROJECTOR+Vector3(-side*.818,-1.42,.156))
	box(U*.246,.43,.472,.664,COPPER)
	for z:float in [-1.,1.]:
		box(U*.246+B*.181*z,.445,.487,.043,BLACK)
		box(U*.346+R*.223*side+B*.181*z,.021,.081,.047,BRASS)
	box(U*.505,.05,.035,.16,LEATHER_COLOUR)
	frame=Transform3D.IDENTITY

const LEATHER_COLOUR:=Color("422e23")

func chair(at:Vector3,yaw:float,fabric:Color)->void:
	frame=Transform3D(Basis(U,yaw),at)
	for s:float in [-1.,1.]:
		var x:=R*.274*s
		rod(x-B*.286+U*.014,x+B*.246+U*.501,.018,FRAME)
		rod(x+B*.267+U*.014,x-B*.239+U*.477,.019,FRAME)
		rod(x+U*.39+B*.149,x+U*1.048+B*.341,.021,FRAME)
		rod(x+U*.256,x+U*.256+R*.031*s,.024,BRASS)
		rod(x+B*.291+U*.655,x-B*.209+U*.655,.021,BRASS)
		box(x+B*.026+U*.667,.062,.025,.564,OAK)
		rod(x-B*.177+U*.414,x-B*.177+U*.656,.015,FRAME)
		for z:float in [-1.,1.]:
			var base:=x+B*.274*z
			rod(base,base+U*.026,.025,BLACK)
		rod(Vector3(-.27,.082,.206*s),Vector3(.27,.082,.206*s),.012,ZINC)
	for j in 5:box(U*.461+B*.099*(j-2),.59,.033,.091,OAK if j%2 else CEDAR)
	# Woven canvas back and two pale selvages.
	var back:=U*.873+B*.286
	box(back,.579,.29,.021,fabric,Basis(R,.274))
	for side:float in [-1.,1.]:
		var trim:=back+Vector3(.23*side,-.004,.013)
		box(trim,.012,.29,.006,ROPE,Basis(R,.274))
		box(trim-R*.021*side,.005,.29,.006,ROPE,Basis(R,.274))
	frame=Transform3D.IDENTITY

func seating()->void:
	for side:float in [-1.,1.]:
		for j in 3:
			chair(Vector3(side*(.85+j*.863),0,.19+.113*absf(j-1)),side*(.064+j*.09),[Color("80533c"),FRAME,Color("3c5664")][j])
		for j in 2:
			chair(Vector3(side*(1.576+j*.916),0,1.713+.117*side),side*(.224+.119*j),[Color("926137"),Color("7c4030")][j])

func thread(p:Vector3,q:Vector3,sag:float,n:int)->void:
	rope(p,q,sag,.012,BLACK,36)
	for i in n:
		var u:=(i+.5)/n
		var point:=p.lerp(q,u)-U*sag*4.*u*(1.-u)
		var base:=point-U*(.08+.042*sin(27.*u))
		rod(point+U*.012,base,.009,BLACK,6)
		rod(base,base-U*.061,.027,ZINC)
		rod(base-U*.036,base-U*.062,.028,BRASS)
		var bulb:=base-U*.099
		bulbs.append(bulb)
		ball(bulb,.094,.116,.094,LIGHT)

func garlands()->void:
	for s:float in [-1.,1.]:
		var top:=TARGET+Vector3(3.43*s,2.278,.0)
		var pole:=Vector3(3.91*s,3.23,1.92)
		rod(Vector3(pole.x,0,pole.z),pole,.052,FRAME,12)
		rod(pole-U*.118,pole+U*.084,.063,BRASS,12)
		thread(top,pole,.684,12)
		for z:float in [-1.62,1.32]:
			var p:=Vector3(3.21*s,.0,z)
			lamps.append(p+U*.246)
			rod(p,p+U*.065,.141,BLACK,16)
			rod(p+U*.054,p+U*.084,.123,BRASS,16)
			rod(p+U*.093,p+U*.357,.087,LIGHT,16)
			rod(p+U*.345,p+U*.412,.132,COPPER,16)
			rod(p+U*.409,p+U*.461,.079,BLACK,16)
			circle(p+U*.463,B,.086,.009,BRASS)
			for j in 5:
				var q:=p+Vector3(sin(TAU*j/5.),0,cos(TAU*j/5.))*.107
				rod(q+U*.071,q+U*.368,.008,BRASS)
		var hook:=TARGET+Vector3(s*3.43,2.254,.0)
		rod(hook,hook+B*.146,.018,ZINC)
	thread(TARGET+Vector3(-3.43,2.254,.143),TARGET+Vector3(3.43,2.254,.143),.082,12)
