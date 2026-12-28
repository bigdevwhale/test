extends RefCounted
## Small, original hand props. One shared mesh per type, instanced together with
## the people. Local origin is the grip, except the pram which is on the ground.
const Skate=preload("res://game/residents/props_skate.gd")
const Rain=preload("res://game/residents/props_rain.gd")
const Parts=preload("res://game/leisure/props.gd")
const R:=Vector3.RIGHT
const U:=Vector3.UP
const B:=Vector3.BACK
const O:=Vector3.ZERO
const RUBBER:=Color("232527")
const DARK:=Color("393f42")
const STEEL:=Color("b1b8b8")
const INK:=Color("24383e")
const PAPER:=Color("eadbc0")
const TAN:=Color("a96f43")
const FABRIC:=Color(.90,.90,.90,.5)
const PIPING:=Color(.55,.55,.55,.5)
const LIGHT:=Color("eae8d8")
const WHEEL_R:=.128
const HUB_REAR:=Vector3(0.,WHEEL_R,.644)
const HUB_FRONT:=Vector3(0.,WHEEL_R,1.135)
const BAR:=Vector3(.158,1.002,.418)
const LEAD:=Vector3(-.003,-.032,.083)
# In a bicycle's local space the origin is below the wheelbase midpoint.
const TYRE:=.339
const REAR:=Vector3(.0,TYRE,-.532)
const FRONT:=Vector3(.0,TYRE,.532)
const CRANK:=Vector3(.0,.276,-.078)
const GRIP:=Vector3(.241,1.036,.375)
const PEDAL:=Vector3(.137,.169,.0)
const POST:=Vector3(.0,.862,-.234)
const HEAD:=Vector3(.0,.897,.363)
const FORK:=Vector3(.0,.738,.412)
const BRASS:=Color("c3934a")
const REFLECT:=Color("d77b32")
var builder:=Parts.new()

func build()->Dictionary:
	var material:=ShaderMaterial.new()
	material.shader=preload("res://game/sh/resident_props.gdshader")
	var all:={}
	for part in ["phone","cup","leash","book","leaf","bag","watch","stroller","wheels","cycle","fork","rim","crank","pedal","football","marker","chalk","deck","skate_wheels"]:
		call(part)
		var a:=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=builder.p
		a[Mesh.ARRAY_NORMAL]=builder.n
		a[Mesh.ARRAY_COLOR]=builder.c
		a[Mesh.ARRAY_TEX_UV]=builder.tex
		a[Mesh.ARRAY_INDEX]=builder.ix
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		mesh.surface_set_material(0,material)
		all[part]=mesh
		builder.p.clear()
		builder.n.clear()
		builder.c.clear()
		builder.tex.clear()
		builder.ix.clear()
	Rain.new().build(all)
	return all

func deck()->void:
	Skate.new(builder).deck()

func skate_wheels()->void:
	Skate.new(builder).wheels()

func phone()->void:
	# Two metal rails, tinted glass, lenses and an abstract map on the screen.
	var p:=builder
	p.box(O,Vector3(.069,.145,.009),DARK,.52,.33)
	for s:int in [-1,1]:
		p.tube(Vector3(.034*s,-.067,0.),Vector3(.034*s,.067,0.),.0045,STEEL,.81,.29,7)
		p.band(Vector3(0.,s*.072,0.),R,.0041,.061,DARK,.46,.39,7)
		p.ellipsoid(Vector3(.031*s,.069,0.),Vector3(.007,.007,.0043),DARK,.45,.4,Basis.IDENTITY,7,5)
		p.ellipsoid(Vector3(.031*s,-.069,0.),Vector3(.007,.007,.0043),DARK,.45,.4,Basis.IDENTITY,7,5)
	p.box(Vector3(.021,.052,.005),Vector3(.022,.035,.004),RUBBER,.23,.36)
	for dy:float in [.045,.06]:
		var here:=Vector3(.021,dy,.0071)
		p.band(here,B,.0066,.003,STEEL,.72,.28,10)
		p.band(here+B*.0015,B,.0056,.0016,Color("1f3441"),.61,.14,10)
	p.box(Vector3(.0,.0,-.0046),Vector3(.065,.136,.0012),RUBBER,.32,.16)
	p.box(Vector3(.0,.0,-.00535),Vector3(.059,.121,.0005),Color("828f96"),-.31,.24)
	p.box(Vector3(.0,.050,-.0059),Vector3(.054,.012,.0005),Color("d4d7d4"),-.65,.27)
	p.box(Vector3(-.014,-.023,-.0059),Vector3(.021,.048,.0005),Color("638b79"),-.24,.34,Basis(B,.217))
	for k in 5:
		p.box(Vector3(.0,.030-.017*k,-.0062),Vector3(.052,.002,.0005),LIGHT,-.26,.4,Basis(B,.284))
	p.box(Vector3(.003,-.008,-.0067),Vector3(.004,.092,.0005),Color("437cad"),-.65,.23,Basis(B,-.311))
	p.band(Vector3(-.005,.014,-.007),B,.0055,.001,Color("dd7149"),-.84,.23,8)

func cup()->void:
	var p:=builder
	p.tube(-U*.058,U*.068,.0275,LIGHT,.0,.78,16,.0415)
	p.tube(-U*.028,U*.022,.0314,TAN,.0,.85,16,.0377)
	p.band(U*.069,U,.043,.009,RUBBER,.01,.46,18)
	p.tube(U*.073,U*.077,.04,RUBBER,.02,.44,18,.035)
	p.band(-U*.057,U,.0283,.006,LIGHT,.0,.81,16)
	p.band(U*.078-B*.031,U,.005,.004,Color("1e1914"),.0,.62,8)
	p.band(Vector3(0.,-.001,.0355),Vector3(0.,-.10,1.).normalized(),.013,.003,Color("31574a"),.0,.89,12)
	p.ellipsoid(Vector3(0.,-.002,.038),Vector3(.004,.009,.001),PAPER,.0,.89,Basis(B,.615),8,4)

func leash()->void:
	var p:=builder
	p.band(O,U,.014,.091,RUBBER,.0,.63,10)
	p.curve([-U*.043,Vector3(0.,-.057,.025),Vector3(0.,-.038,.051),Vector3(0.,.026,.061),Vector3(0.,.045,.022),U*.043],.009,DARK)
	p.ellipsoid(Vector3(0.,-.018,.050),Vector3(.020,.032,.030),FABRIC,.03,.55,Basis.IDENTITY,12,7)
	p.band(Vector3(0.,-.014,.055),R,.019,.042,DARK,.13,.48,10)
	p.loop(LEAD,R,.008,.0029,STEEL,.65,.3,10,5)

func book()->void:
	var p:=builder
	p.band(O,U,.010,.205,Color("7d392b"),.05,.72,8)
	for s:int in [-1,1]:
		var r:=Basis(U,s*.265)
		var center:=r.x*(.067*s)
		p.box(center+B*.006,Vector3(.133,.201,.004),Color("994e35"),.01,.70,r)
		p.box(center-B*.002,Vector3(.127,.195,.013),PAPER,.0,.91,r)
		p.box(center-B*.009,Vector3(.125,.194,.0012),LIGHT,.0,.89,r)
		if s==1:
			p.box(center+r.z*.009,Vector3(.098,.003,.001),PAPER,.18,.51,r)
			p.box(center+r.z*.009+U*.021,Vector3(.061,.007,.001),PAPER,.18,.51,r)
		for j in 17:
			var width:=.103 if j%5!=4 else .073
			p.box(center+U*(.073-.009*j)-r.z*.0101,Vector3(width,.001,.00075),Color("82786a"),.0,.87,r)
		p.box(center+U*.086-r.z*.0101,Vector3(.053,.0025,.00075),INK,.0,.84,r)

static func paper_point(t:float,y:float)->Vector3:
	return Vector3(-.124*t,y,-.0079*sin(t*PI))

func leaf()->void:
	# A curved sheet rotates at the spine. The two sides share a few short
	# lines of print, attached to its curved surface rather than a flat decal.
	var p:=builder
	var n:=12
	for i in n+1:
		var t:=float(i)/n
		var normal:=Vector3(-.2*cos(t*PI),.0,1.).normalized()
		var base:=p.p.size()
		for h:float in [-.095,.095]:
			p.append(paper_point(t,h),normal,LIGHT,Vector2(.936,.0))
		if i>0:p.face(base-2,base-1,base+1,base)
	for i in 17:
		var stroke:=[]
		for j in 8:
			var u:=.072+(.869 if i%5!=4 else .613)*j/7.
			stroke.append(paper_point(u,.073-.009*i))
		p.curve(stroke,.000706,Color("82786a"),.0,.91,4)

func bag()->void:
	var p:=builder
	# A folded canvas tote. Its seams follow the same edge as the handles
	# and the normals follow the creases in the cloth.
	var base:=p.p.size()
	var n:=32
	var rows:=12
	for j in rows:
		var t:=float(j)/(rows-1)
		var fullness:=.86+.158*sin(PI*t)+.079*t
		for i in n:
			var a:=TAU*i/n
			var x:=cos(a)
			var z:=sin(a)
			var fold:=.008*sin(6.*a+t*2.)+.007*cos(5.*a-.8*t)
			fold*=.64+.356*cos(5.1*t+a)
			var size:=(.051+.047*t)*fullness
			var y:=-.129-.314*t+.025*z*z*(t-1.)+.007*sin(4.*a)*(1.-t)
			var normal:=Vector3(x,.08,z*.52).normalized()
			var point:=Vector3(x*size,y,z*fullness*.17)+normal*fold
			point.y+=.014*smoothstep(.887,1.,t)*absf(z)
			var paint:=FABRIC if j<rows-2 and j>0 else PIPING
			p.append(point,normal,paint,Vector2(.89,.01))
			if j>0:
				var k:=base+j*n+i
				var l:=base+j*n+(i+1)%n
				p.face(k-n,l-n,l,k)
	for j in rows:
		for i in n:
			var k:=base+j*n+i
			var along:=p.p[base+mini(rows-1,j+1)*n+i]-p.p[base+maxi(0,j-1)*n+i]
			var across:=p.p[base+j*n+(i+1)%n]-p.p[base+j*n+(i+n-1)%n]
			p.n[k]=across.cross(along).normalized()
	var trim:=[]
	for i in n+1:trim.append(p.p[base+i%n])
	p.curve(trim,.0039,PIPING,.0,.82,5)
	p.ellipsoid(-U*.438,Vector3(.089,.011,.158),PIPING,.0,.81,Basis.IDENTITY,16,4)
	for s:int in [-1,1]:
		var start:=0 if s==1 else 16
		var anchors:=[]
		for edge:int in [-1,1]:
			var line:=[]
			var i:=(start+s*edge*3+n)%n
			for j in rows:
				var k:=base+j*n+i
				line.append(p.p[k]+p.n[k]*.002)
			anchors.append(line[0])
			p.curve(line,.0034,PIPING,.0,.83,5)
			p.band(line[1],R,.0053,.007,BRASS,.59,.39,8)
		var x:=s*.037
		p.curve([anchors[0],Vector3(x,-.097,-.077),Vector3(x*.25,-.019,-.045),Vector3(0.,0.,-.02),
			Vector3(0.,0.,.026),Vector3(x*.25,-.018,.048),Vector3(x,-.103,.074),anchors[1]],.0066,TAN)
		var heart:=base+6*n+start
		var sign_pos:=p.p[heart]+p.n[heart]*.003
		p.band(sign_pos,p.n[heart],.021,.0018,PAPER,.0,.92,14)
		p.ellipsoid(sign_pos+R*(.002*s),Vector3(.002,.013,.006),Color("487469"),.0,.84,Basis(R,.58),9,5)
	for i in 2:
		var pos:=Vector3(.009-.019*i,-.133-.01*i,-.084+.071*i)
		p.ellipsoid(pos,Vector3(.03,.036,.034),Color("9fa248") if i==0 else Color("ad4e34"),.0,.61,Basis.IDENTITY,10,7)
		p.tube(pos+U*.028,pos+U*.043+R*.004,.0023,Color("76562f"),.0,.84,5)
	var loaf:=Vector3(.0,-.139,.066)
	p.ellipsoid(loaf,Vector3(.024,.094,.035),Color("bf8744"),.01,.84,Basis(R,.154),11,9)
	for i in 3:
		var crust:=loaf+U*(.035+.019*i)+B*(.035-.002*i)
		p.ellipsoid(crust,Vector3(.017,.004,.005),Color("e1b273"),.0,.83,Basis(B,.291),8,4)

func watch()->void:
	var p:=builder
	p.loop(O,U,.035,.0042,RUBBER,.1,.51,16,6,2.1)
	p.band(B*.036,B,.019,.007,STEEL,.75,.3,16)
	p.band(B*.04,B,.0165,.002,INK,.10,.18,16)
	p.box(B*.0415+U*.005,Vector3(.002,.013,.001),PAPER,.05,.6,Basis(B,.35))
	p.box(B*.0415-R*.004,Vector3(.011,.002,.001),PAPER,.05,.6,Basis(B,-.11))


func basket()->void:
	var p:=builder
	var n:=22
	var start:=p.p.size()
	var rim:=[]
	# Low cloth storage hammock, bowed under its own weight. The four short
	# webbing loops meet the frame above the axle, leaving daylight beneath.
	for j in 4:
		var t:=j/3.
		for i in n:
			var a:=TAU*i/n
			var x:=cos(a)
			var z:=sin(a)
			var edge:=.79+.25*t
			var y:=.179+.123*t-.026*x*x+.014*cos(4.*a)+.004*sin(11.*a+2.*t)
			var pos:=Vector3(.167*signf(x)*pow(absf(x),.65)*edge,y,.883+.184*z*edge)
			var normal:=Vector3(x,-.34,z).normalized()
			p.append(pos,normal,Color("3b4141") if j>0 else DARK,Vector2(.94,.0))
			if j==3:rim.append(pos)
			if j>0:
				var k:=start+j*n+i
				var l:=start+j*n+(i+1)%n
				p.face(k-n,k,l,l-n)
	p.ellipsoid(Vector3(.0,.181,.883),Vector3(.138,.036,.154),DARK,.0,.93,Basis.IDENTITY,14,4)
	rim.append(rim[0])
	p.curve(rim,.0074,RUBBER,.0,.79,5)
	for side:int in [-1,1]:
		for end:int in [-1,1]:
			var anchor:=Vector3(.208*side,.353,.893+.064*end)
			var loop_end:=Vector3(.148*side,.282,.882+.118*end)
			p.curve([loop_end,anchor+U*.008,anchor+R*(side*.021)+U*.009,anchor+R*(side*.02)-U*.009,loop_end+R*(side*.012)],.0066,RUBBER,.0,.87,5)
			p.curve([anchor+U*.009-B*.006,anchor+U*.009+B*.006,anchor-U*.008+B*.006],.0032,TAN,.06,.71,5)

func stroller()->void:
	var p:=builder
	# A folded aluminium X-frame, under-basket and an upholstered carrycot.
	p.band(HUB_REAR,R,.012,.501,DARK,.42,.46,10)
	p.band(HUB_FRONT,R,.012,.501,DARK,.42,.46,10)
	p.band(Vector3(0.,BAR.y,BAR.z),R,.019,.459,RUBBER,.03,.64,10)
	basket()
	p.ellipsoid(Vector3(0.,.543,.902),Vector3(.170,.086,.293),PIPING,.0,.91,Basis.IDENTITY,20,7)
	p.ellipsoid(Vector3(0.,.562,.899),Vector3(.171,.076,.305),FABRIC,.0,.91,Basis.IDENTITY,18,6)
	p.ellipsoid(Vector3(0.,.663,.815),Vector3(.19,.084,.238),PAPER,.0,.91,Basis.IDENTITY,16,7)
	for s:int in [-1,1]:
		var x:=R*(s*.208)
		var upper:=Vector3(0.,BAR.y,BAR.z)+x
		var meeting:=x+Vector3(0.,.452,.878)
		p.curve([upper-R*(s*.045),upper,upper+Vector3(0.,-.017,.018),meeting,HUB_FRONT+x],.0128,DARK,.32,.54)
		p.tube(meeting+Vector3(0.,.084,-.074),meeting+Vector3(0.,.372,-.317),.01345,STEEL,.83,.31,8)
		p.tube(HUB_REAR+x,Vector3(0.,.589,1.023)+x,.0122,STEEL,.74,.34,9)
		p.band(meeting,R,.046,.048,DARK,.05,.68,12)
		p.band(meeting+R*s*.025,R,.026,.008,STEEL,.52,.34,12)
		p.curve([meeting,Vector3(0.,.48,.681)+x*.783,Vector3(0.,.562,.652)+x*.57],.009,INK)
		p.band(Vector3(0.,.579,1.016)+x,R,.025,.025,DARK,.08,.62,9)
		p.band(Vector3(0.,.579,1.016)+x*1.07,R,.012,.008,STEEL,.48,.41,8)
	var n:=28
	var start:=p.p.size()
	var welt:=[]
	for layer in 5:
		var t:=layer*.25
		for i in n:
			var a:=TAU*i/n
			var x:=cos(a)
			var z:=sin(a)
			var w:=Vector3(signf(x)*pow(absf(x),.61)*.207,.0,signf(z)*pow(absf(z),.56)*.351)
			var pos:=Vector3(.0,.498+.216*t,.899)+w*(.87+.137*t+.016*sin(PI*3.*t))
			pos.y+=.023*z-.007*sin(a*7.+t*.4)
			var normal:=Vector3(x,-.168,z*.579).normalized()
			p.append(pos,normal,FABRIC if layer>0 else PIPING,Vector2(.867,.0))
			if layer==4:welt.append(pos)
			if layer>0:
				var k:=start+layer*n+i
				var l:=start+layer*n+(i+1)%n
				p.face(k-n,k,l,l-n)
	welt.append(welt[0])
	p.curve(welt,.0065,TAN,.0,.69)
	# Ribbed hood with sewn bindings. The sides meet at the two hinge pins.
	start=p.p.size()
	n=13
	for i in 16:
		var t:=i/15.
		var a:=t*1.89+.026
		var rib:=.007*cos(6.*PI*t)
		var trim:=[]
		for j in n:
			var q:=(j/12.-.5)*PI
			var arch:=pow(maxf(.0,cos(q)),.61)
			var z:=.941+(.302+rib)*cos(a)*arch
			var y:=.715+(.286+rib)*sin(a)*arch
			var x:=.206*signf(sin(q))*pow(absf(sin(q)),.57)
			var pos:=Vector3(x,y,z)
			var norm:=Vector3(sin(q),sin(a)*arch,cos(a)*arch).normalized()
			p.append(pos,norm,FABRIC if i%5!=0 else PIPING,Vector2(.884,.0))
			trim.append(pos)
			if i>0 and j>0:
				var u:=start+i*n+j
				p.face(u-n-1,u-n,u,u-1)
		if i==15:p.curve(trim,.006,TAN,.0,.78,6)

func wheels()->void:
	# Two hubs share one axle instance. The two axles are drawn separately.
	var p:=builder
	for s:int in [-1,1]:
		var at:=R*(s*.249)
		p.loop(at,R,.103,.025,RUBBER,.0,.78,20,7,.80)
		p.loop(at,R,.082,.009,STEEL,.46,.39,18,5,1.61)
		p.band(at,R,.027,.049,DARK,.1,.54,10)
		p.band(at+R*(s*.025),R,.014,.006,STEEL,.75,.32,9)
		for j in 6:
			var a:=j*TAU/6.
			var direction:=Vector3(0.,cos(a),sin(a))
			p.tube(at+direction*.019,at+direction*.083,.006,DARK,.17,.48,5,.004,false)


func cycle()->void:
	var p:=builder
	var collar:=POST.lerp(CRANK,.214)
	var down:=FORK.lerp(CRANK,.39)
	# Commuter frame. Narrowing chain stays clear the freewheel and moving crank.
	p.tube(CRANK,collar,.018,FABRIC,.45,.36,9,.016)
	p.tube(CRANK,FORK,.024,FABRIC,.46,.32,10,.017)
	p.tube(FORK,HEAD,.026,FABRIC,.46,.32,11,.021)
	p.tube(collar,HEAD.lerp(FORK,.196),.017,FABRIC,.46,.32,9,.021)
	p.tube(collar,POST,.013,STEEL,.84,.27,8)
	p.band(collar,(POST-CRANK).normalized(),.021,.021,DARK,.62,.34,9)
	p.band(FORK,(HEAD-FORK).normalized(),.0275,.023,DARK,.42,.31,9)
	p.band(HEAD,(HEAD-FORK).normalized(),.023,.019,DARK,.42,.33,9)
	p.band(CRANK,R,.031,.087,FABRIC,.54,.32,10)
	for s:int in [-1,1]:
		var axle:=REAR+R*(s*.064)
		var rear:=collar+R*(s*.014)
		p.curve([rear,rear.lerp(axle,.473)+R*(s*.018),axle],.010,FABRIC,.45,.34,7)
		p.curve([CRANK+R*(s*.029),CRANK.lerp(REAR,.32)+R*(s*.052),axle],.0107,FABRIC,.45,.34,7)
		p.band(axle,R,.018,.012,DARK,.51,.51,7)
		p.bolt(axle+R*(s*.009),R*s,.009)
		var rail:=R*(s*.027)
		p.curve([POST+rail-B*.054,POST+rail*.43-U*.014,POST+rail*.85+B*.076],.0042,STEEL,.61,.41,6)
	# Shaped saddle, rear safety light, a two-tone frame stripe and drink bottle.
	p.ellipsoid(POST+U*.013-B*.028,Vector3(.079,.029,.092),RUBBER,.0,.76,Basis(R,.09),14,6)
	p.ellipsoid(POST+U*.014+B*.063,Vector3(.043,.023,.09),RUBBER,.0,.76,Basis(R,.01),10,5)
	p.tube(POST-U*.062,POST-U*.062-B*.038,.014,DARK,.0,.67,7)
	p.box(POST-U*.062-B*.041,Vector3(.047,.031,.02),RUBBER,.03,.54)
	p.box(POST-U*.062-B*.052,Vector3(.041,.023,.007),Color("bf3932"),-.393,.229)
	var along:=(FORK-CRANK).normalized()
	p.band(down+along*.094,along,.0204,.114,LIGHT,.27,.39,10)
	p.band(down+along*.019,along,.0213,.008,BRASS,.31,.36,10)
	p.band(down-along*.146,along,.0228,.014,INK,.29,.39,10)
	var support:=Vector3(.0,-along.z,along.y)
	var flask:=down-support*.061-along*.037
	p.band(flask,along,.034,.127,Color("d6d4bf"),.09,.51,11)
	p.tube(flask+along*.062,flask+along*.081,.034,LIGHT,.09,.51,11,.023)
	p.band(flask+along*.086,along,.024,.016,INK,.0,.6,9)
	p.band(flask+along*.099,along,.009,.012,DARK,.0,.65,9)
	p.band(flask-along*.041,along,.037,.021,DARK,.41,.42,10)
	p.tube(flask-along*.041,flask-along*.041+support*.061,.01,DARK,.43,.48,6)
	# Visible chain and idler cage on the rider's right.
	var x:=-R*.051
	p.band(REAR+x,R,.048,.009,DARK,.49,.43,16)
	p.band(REAR+x*.88,R,.038,.009,STEEL,.57,.45,14)
	p.tube(REAR+x+U*.047,CRANK+x+U*.092,.0053,DARK,.49,.49,5)
	p.tube(REAR+x-U*.093,CRANK+x-U*.092,.0053,DARK,.49,.49,5)
	p.curve([REAR+x+U*.047,REAR+x-B*.049,REAR+x-U*.095,REAR+x-U*.093+B*.019],.005,DARK,.42,.36,6)
	p.tube(REAR+x,REAR+x-U*.082,.011,DARK,.31,.43,6)
	p.band(REAR+x-U*.08,R,.02,.018,DARK,.39,.45,10)
	p.bolt(REAR+x-U*.08-R*.009,-R,.008)

func fork()->void:
	# Rotation is around the inclined steering axis through the front hub.
	var p:=builder
	var axis:=(HEAD-FRONT).normalized()
	var crown:=FORK-axis*.038
	var stem:=HEAD+axis*.104
	var middle:=Vector3(.0,GRIP.y-.026,GRIP.z+.037)
	p.tube(crown,FORK,.019,STEEL,.62,.29,9)
	p.tube(HEAD,stem,.0145,DARK,.57,.34,9)
	p.tube(stem,middle,.017,DARK,.49,.33,9)
	p.band(middle,R,.018,.061,DARK,.43,.35,9)
	p.band(middle-U*.007+B*.017,B,.027,.049,RUBBER,.03,.45,12)
	p.band(middle-U*.007+B*.043,B,.023,.004,Color("ffefcc"),-.783,.22,12)
	for s:int in [-1,1]:
		var outer:=R*(s*.057)
		var axle:=FRONT+outer
		var knee:=crown+outer
		var grip:=GRIP*Vector3(s,1.,1.)
		var b:=grip-R*(s*.064)
		p.tube(crown,knee,.016,FABRIC,.42,.33,8)
		p.tube(knee,knee.lerp(axle,.53),.0118,STEEL,.71,.29,8)
		p.tube(knee.lerp(axle,.41),axle,.0184,FABRIC,.44,.32,9,.0126)
		p.band(knee.lerp(axle,.42),axis,.0196,.022,DARK,.22,.53,8)
		p.band(axle,R,.016,.02,DARK,.42,.43,9)
		p.bolt(axle+R*s*.011,R*s,.008)
		p.curve([middle,middle+R*(s*.097),b,grip],.0115,STEEL,.67,.34,8)
		p.band(grip,R,.017,.127,RUBBER,.03,.67,10)
		p.band(grip+R*(s*.061),R,.018,.005,DARK,.23,.54,9)
		p.band(b,R,.021,.023,DARK,.34,.54,10)
		p.curve([b,b+B*.031,b+B*.039+R*(s*.025),grip+B*.048+R*(s*.029)],.0054,DARK,.41,.37,6)
		p.curve([b,b+B*.062-R*(s*.026),middle+B*.12+R*(s*.048)-U*.107,
			HEAD+R*(s*.034)+B*.054-U*.075,crown+R*(s*.029)],.0029,RUBBER,.04,.62,5)
	p.band(crown+U*.018,B,.013,.047,STEEL,.72,.28,9)
	p.loop(FRONT+R*.041,R,.066,.0073,STEEL,.68,.34,20,5,.24)
	p.tube(crown+R*.051-U*.225,FRONT+R*.051+U*.067,.014,DARK,.34,.51,7)

func rim()->void:
	var p:=builder
	p.loop(O,R,TYRE-.021,.021,RUBBER,.0,.79,48,8,1.069)
	p.loop(O,R,.306,.0115,DARK,.46,.39,44,6,1.381)
	for s:int in [-1,1]:
		p.loop(R*(s*.017),R,.304,.0024,STEEL,.57,.39,40,4)
		p.band(R*(s*.033),R,.023,.009,DARK,.56,.47,10)
	p.band(O,R,.013,.125,STEEL,.65,.36,9)
	for i in 24:
		var s:=1. if i%2==0 else -1.
		var a:=i*TAU/24
		var end:=Vector3(.0,cos(a),sin(a))
		var axle:=Vector3(.0,cos(a-.41*s),sin(a-.41*s))
		p.tube(axle*.018+R*(s*.033),end*.301,.00136,STEEL,.57,.4,4,-1.,false)
		if i==5 or i==17:
			p.box(end*.246,Vector3(.012,.017,.056),REFLECT,-.186,.386,Basis(R,a))
	p.tube(U*.284,U*.303,.003,DARK,.11,.62,6)

func crank()->void:
	var p:=builder
	var anchor:=-R*.051
	p.band(O,R,.0165,.144,STEEL,.74,.34,10)
	p.loop(anchor,R,.084,.009,DARK,.42,.39,24,5,.71)
	p.loop(anchor,R,.091,.004,STEEL,.57,.39,24,5,.81)
	for i in 5:
		var a:=i*TAU/5
		p.tube(anchor,anchor+Vector3(.0,cos(a),sin(a))*.084,.0103,DARK,.57,.39,5,-1.,false)
	for s:int in [-1,1]:
		var root:=R*(s*.073)
		var tip:=Vector3(.081*s,PEDAL.y*s,.0)
		p.tube(root,tip,.0154,DARK,.49,.38,8,.0119)
		p.bolt(root+R*(s*.013),R*s,.011)
		p.tube(tip,tip+R*(s*.057),.0084,STEEL,.61,.38,7)

func pedal()->void:
	var p:=builder
	p.box(O,Vector3(.091,.023,.075),DARK,.16,.53)
	for s:int in [-1,1]:
		p.box(B*(s*.038),Vector3(.068,.011,.003),REFLECT,-.172,.38)
		p.band(R*(s*.044),R,.0095,.008,STEEL,.52,.33,8)


func panel(corners:Array,paint:Color)->void:
	var p:=builder
	var center:=O
	for v:Vector3 in corners:center+=v
	center=center.normalized()
	var u:=Parts.axes(center).x
	var v:=center.cross(u)
	corners.sort_custom(func(a:Vector3,b:Vector3):return atan2(a.dot(v),a.dot(u))<atan2(b.dot(v),b.dot(u)))
	var ring:=[]
	for i in corners.size():
		var a:Vector3=corners[i].normalized()
		var b:Vector3=corners[(i+1)%corners.size()].normalized()
		ring.append(a)
		ring.append((a+b).normalized())
	var anchor:=p.p.size()
	var count:=ring.size()
	p.append(center*.107,center,paint,Vector2(.54,.0))
	for level in 3:
		var radius:float=[.107,.1069,.1058][level]
		var edge:float=[.54,.966,1.][level]
		var colour:Color=paint if level<2 else DARK
		for i in count:
			var n:=center.lerp(ring[i],edge).normalized()
			p.append(n*radius,n,colour,Vector2(.584,.0))
			var a:=anchor+1+i+count*level
			var b:=anchor+1+(i+1)%count+count*level
			if level>0:p.face(a-count,a,b,b-count)
			else:p.ix.append_array(PackedInt32Array([anchor,b,a]))

func football()->void:
	# A truncated icosahedron with twelve pentagons and twenty hexagons.
	# Each panel has a gently rounded face and recessed stitched edges.
	var phi:=(1.+sqrt(5.))*.5
	var points:=PackedVector3Array()
	for s:int in [-1,1]:
		for t:int in [-1,1]:
			points.append(Vector3(.0,s,t*phi))
			points.append(Vector3(s,t*phi,.0))
			points.append(Vector3(s*phi,.0,t))
	for i in points.size():
		var a:=points[i]
		var pentagon:=[]
		for j in points.size():
			var b:=points[j]
			if i==j or a.distance_squared_to(b)>4.01:continue
			pentagon.append(a*2.+b)
			if i>j:continue
			for k in range(j+1,points.size()):
				var c:=points[k]
				if c.distance_squared_to(a)>4.01 or c.distance_squared_to(b)>4.01:continue
				panel([a*2.+b,a+b*2.,b*2.+c,b+c*2.,c*2.+a,c+a*2.],Color("eaece2"))
		panel(pentagon,FABRIC if i%4==0 else Color("273444"))

func marker()->void:
	var p:=builder
	p.loop(U*.006,U,.086,.009,Color("d97139"),.0,.62,14,6,.72)
	p.tube(U*.006,U*.037,.084,Color("d97139"),.0,.64,14,.034,false)
	p.loop(U*.036,U,.034,.004,Color("f7c272"),.0,.59,12,5)

func chalk()->void:
	var p:=builder
	for i in 9:
		var u:=i/8.
		var a:=Vector3(.0,.0,-.116+.027*i)
		a.x=.006*sin(PI*u)
		p.box(a,Vector3(.021+.005*sin(1.38*i),.003,.024),PAPER,.0,.98,Basis(U,.068*sin(3.41*i)))
	p.box(Vector3(.043,.0,.0),Vector3(.086,.004,.014),PAPER,.0,.98)

