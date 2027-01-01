extends RefCounted
## Components common to the bicycle at the kiosk and the one in motion.
## Wheels turn around +X and use one shared mesh. Brake calipers, rack
## and mudguard stays remain on the stationary side of each bearing.
const Kit=preload("res://game/leisure/cycle_parts.gd")
const R:=Vector3.RIGHT
const U:=Vector3.UP
const B:=Vector3.BACK
const O:=Vector3.ZERO
const ALLOY:=Color("9faeb0")
const STEEL:=Color("c0cccd")
const GRAPHITE:=Color("333f43")
const IRON:=Color("1b2528")
const LEATHER:=Color("844528")
const BRASS:=Color("daa049")
const PAINT:=Color("185256")
const DEEP:=Color("19383b")

static func saddle(k:Kit,centre:Vector3)->void:
	# A single leather shell with a raised tail, a shallow centre channel
	# and a narrow nose. A turned welt follows both side edges.
	var section:=Kit.through([
		Vector3(.002,.059,-.176),Vector3(.026,.059,-.153),
		Vector3(.031,.053,-.073),Vector3(.069,.051,.003),
		Vector3(.086,.054,.062),Vector3(.076,.060,.102),
		Vector3(.034,.063,.129),Vector3(.002,.063,.132)],4)
	var patch:=PackedVector3Array()
	var edges:=[[],[]]
	for j in section.size():
		var q:=section[j]
		var depth:=clampf(.012+q.x*.159,.013,.028)*smoothstep(.0,.026,q.x)
		for i in 24:
			var a:=TAU*i/24.
			var x:=cos(a)
			var channel:=maxf(.0,-sin(a))*.007*exp(-23.*x*x)
			patch.append(centre+Vector3(x*q.x,q.y-sin(a)*depth-channel,q.z))
		edges[0].append(centre+Vector3(-q.x,q.y,q.z))
		edges[1].append(centre+q)
	k.kind=Kit.SADDLE
	k.grid(patch,24,LEATHER,.014,.647,true)
	for edge:Array in edges:k.curve(edge,.0021,Color("542c1d"),.014,.612,6)
	k.kind=Kit.PLAIN
	for side:int in [-1,1]:
		var a:=R*side
		k.curve([centre-B*.124+U*.049+a*.013,centre-B*.058+a*.021,
			centre+B*.032+a*.023,centre+B*.081+U*.039+a*.059],.0053,STEEL,.84,.254,9)
		for j in [13,17,21]:
			var q:Vector3=edges[(side+1)>>1][j]
			k.band(q+a*.001,a,.0047,.002,BRASS,.71,.297,10)
	k.band(centre,R,.013,.056,GRAPHITE,.57,.342,14)
	k.allen(centre-R*.029,-R,.0084)

static func fender(k:Kit,hub:Vector3,front:bool)->void:
	# Curved sheet, rolled edges and wire stays. Its inside radius exceeds
	# the tyre radius by at least 11 mm, including the shoulders.
	var patch:=PackedVector3Array()
	var edge:=[[],[]]
	var rows:=14 if front else 34
	var a0:=.18 if front else -.858
	var a1:=1.219 if front else 1.468
	for j in rows+1:
		var az:=lerpf(a0,a1,float(j)/rows)
		var d:=Vector3(.0,cos(az),sin(az))
		for i in 16:
			var el:=TAU*i/16.
			var x:=sin(el)
			patch.append(hub+d*(.382+.0019*cos(el)-.009*x*x)+R*.034*x)
		for s:int in [0,1]:edge[s].append(hub+d*.373+R*.034*(2.*s-1.))
	k.kind=Kit.ENAMEL
	k.grid(patch,16,PAINT,.32,.334,true)
	k.kind=Kit.PLAIN
	for i in 2:
		var a:=R*(2.*i-1.)
		k.curve(edge[i],.00189,ALLOY,.61,.296,6)
		var pin:Vector3=edge[i][rows-2]
		k.tube(hub+a*.069,pin,.00256,ALLOY,.71,.317,7)
		k.band(pin,a,.0057,.005,IRON,.36,.511,8)
		if front:continue
		pin=edge[i][19]
		k.tube(hub+a*.068,pin,.0026,ALLOY,.71,.317,6)

static func rack(k:Kit,hub:Vector3,seat:Vector3)->void:
	var top:=hub+U*.425
	var tail:=top+B*.213
	for side:int in [-1,1]:
		var a:=R*side
		var mount:=top+a*.066
		k.tube(mount-B*.181,mount+B*.208,.00674,GRAPHITE,.48,.351,9)
		k.tube(mount-B*.174,seat-U*.044+a*.018,.0043,GRAPHITE,.57,.341,7)
		k.tube(hub+a*.075,mount-B*.102,.00536,GRAPHITE,.48,.321,9)
		k.tube(hub+a*.075,mount+B*.174,.00514,GRAPHITE,.48,.321,9)
		k.tube(top+a*.036-B*.147,top+a*.036+B*.144,.004,ALLOY,.71,.318,7)
		k.ellipsoid(tail+a*.056,Vector3(.014,.007,.01),GRAPHITE,.48,.351)
	for z in [-.177,-.117,.012,.136,.207]:
		k.tube(top+R*.066+B*z,top-R*.066+B*z,.0059,GRAPHITE,.51,.354,8)
	var clamp:=[top-R*.044+B*.131,top-R*.045+U*.014-B*.079,top-R*.039+U*.032-B*.117,
		top+R*.039+U*.032-B*.117,top+R*.045+U*.014-B*.079,top+R*.044+B*.131]
	k.curve(clamp,.0037,ALLOY,.69,.316,8)
	k.box(tail-U*.022,Vector3(.09,.041,.018),IRON,.36,.486)
	k.kind=Kit.REFLECTOR
	k.ellipsoid(tail-U*.022+B*.009,Vector3(.038,.015,.006),Color("cd321d"),.125,.324)
	k.kind=Kit.PLAIN

static func caliper(k:Kit,hub:Vector3,front:bool)->void:
	var f:=Basis(R,.612 if front else -.81)
	var centre:=hub-R*.054+f.y*.079
	k.box(centre,Vector3(.029,.032,.061),GRAPHITE,.58,.356,f)
	k.ellipsoid(centre-R*.011,Vector3(.0119,.016,.028),IRON,.53,.399,f)
	for d in [-.018,.018]:
		k.band(centre-R*.019+f.z*d,R,.0052,.0061,ALLOY,.67,.308,10)
		k.tube(centre+f.z*d,hub-R*.062+f.y*.048,.0068,IRON,.58,.412,7)
	if front:
		k.kind=Kit.CABLE
		k.curve([centre+f.y*.014,hub-R*.079+Vector3(.0,.206,.091),
			hub-R*.079+Vector3(.0,.287,.144),hub+Vector3(-.058,.392,.17)],.00324,IRON,.169,.534,7)
		k.kind=Kit.PLAIN

static func rotor(k:Kit)->void:
	# A perforated two-ring rotor and six swept arms on the left flange.
	k.kind=Kit.ROTOR
	var c:=-R*.046
	k.loop(c,R,.084,.0043,STEEL,.78,.316,48,6,.391)
	k.loop(c,R,.071,.0036,STEEL,.78,.352,48,6,.418)
	k.band(c,R,.022,.0042,GRAPHITE,.67,.319,20)
	for i in 24:
		var d:=Basis(R,TAU*i/24.)
		var arc:=d*Basis(R,-.49)
		k.box(c+d.y*.077,Vector3(.0025,.0133,.0065),ALLOY,.73,.318,arc)
		if i%4!=0:continue
		k.tube(c+arc.y*.017,c+d.y*.071,.0054,ALLOY,.68,.365,7,.0039)
		k.band(c+arc.y*.016-R*.003,R,.0036,.0039,IRON,.54,.343,7)
	k.kind=Kit.PLAIN

static func rim(k:Kit,radius:float,rubber:float)->void:
	k.kind=Kit.RUBBER
	k.loop(O,R,radius,rubber,Color("202629"),.025,.824,80,16,1.05)
	for side:int in [-1,1]:
		# A tan gum sidewall seated between the rim and the tyre shoulder.
		k.kind=Kit.SIDEWALL
		var edge:=PackedVector3Array()
		for j in 81:
			var d:=Basis(R,TAU*j/80.).y
			for i in 6:
				var r:=radius-.006+(.5-i*.2)*.021*side
				var x:=sqrt(rubber*rubber-pow(r-radius,2.))*1.049+.00056
				edge.append(R*side*x+d*r)
		k.grid(edge,6,Color("ae8b63"),.012,.639)
		k.kind=Kit.RIM
		k.loop(R*side*.013,R,.314,.0035,STEEL,.54,.392,64,6)
		k.loop(R*side*.015,R,.302,.0018,ALLOY,.63,.374,60,5)
		k.band(R*.033*side,R,.024,.0043,GRAPHITE,.55,.336,20)
		k.band(R*.054*side,R,.013,.012,ALLOY,.72,.28,14)
	k.loop(O,R,.308,.009,GRAPHITE,.51,.444,66,8,2.)
	k.band(O,R,.014,.118,GRAPHITE,.54,.394)
	k.kind=Kit.PLAIN
	for i in 32:
		var d:=Basis(R,TAU*i/32.)
		var sign_x:=1 if i%2==0 else -1
		var point:=d.y*.306
		# Alternate the tangent direction on each side so adjacent spokes
		# lace over each other before entering their own brass nipples.
		var tangent:=d*Basis(R,1.17 if i%4<2 else -1.17)
		var flank:=R*.034*sign_x+tangent.y*.021
		k.tube(flank,point,.00097,STEEL,.66,.37,4,-1.,false)
		k.tube(point,point.lerp(flank,.052),.00211,BRASS,.54,.347,5,-1.,false)
		if i%16==3:
			k.box(d.y*.243,Vector3(.009,.028,.074),GRAPHITE,.3,.472,d)
			k.kind=Kit.REFLECTOR
			k.box(d.y*.243,Vector3(.011,.021,.069),Color("ee9f2d"),.084,.396,d)
			k.kind=Kit.PLAIN
	rotor(k)
	k.kind=Kit.RUBBER
	# Staggered chevrons. The raised blocks are tangent to the envelope
	# used for ground contact even when leaned over in a turn.
	for i in 80:
		var f:=Basis(R,TAU*i/80.)
		for s:int in [-1,1]:
			var q:=f*Vector3(.011*s,.3556,0)
			k.tube(q-R*s*.01+f.y*.0011-f.z*.005,q+R*s*.007-f.y*.0047+f.z*.0037,.0023,Color("303639"),.014,.777,5,-1.,false)
	k.kind=Kit.PLAIN
	k.tube(U*.273,U*.309,.0029,ALLOY,.59,.382,7)
	k.band(U*.274,U,.00391,.009,IRON,.014,.571,8)

static func chainset(k:Kit)->void:
	k.loop(R*.055,R,.079,.0052,GRAPHITE,.73,.291,48,7)
	k.loop(R*.058,R,.073,.0038,ALLOY,.7,.359,48,6)
	for i in 40:
		var frame:=Basis(R,TAU*i/40.)
		k.box(R*.055+frame.y*.0822,Vector3(.0038,.007,.0059),STEEL,.73,.317,frame)
		if i%8!=0:continue
		k.tube(R*.053,R*.056+frame.y*.076,.011,GRAPHITE,.52,.45,8,.0068)
		k.bolt(R*.063+frame.y*.068,R,.0048)
	for s:int in [-1,1]:
		var crank:=Vector3(s*.078,0,0)
		k.tube(O,crank,.019,IRON,.51,.451)
		k.tube(crank,crank+U*.17*s,.017,GRAPHITE,.62,.34,11,.012)
		k.tube(crank+R*.014*s,crank+U*.14*s+R*.011*s,.0026,ALLOY,.66,.28,6)
		k.band(crank+U*.17*s+R*s*.025,R,.008,.057,STEEL,.74,.295)
		k.allen(crank+R*.018*s,R*s,.0083)

static func drive(k:Kit,hub:Vector3,bracket:Vector3)->void:
	# Common tangent to the front and rear rings. The return passes two
	# jockey pulleys, whose cage is mounted outboard of the sprockets.
	for i in 6:k.loop(hub+R*(.042+i*.0048),R,.052-i*.005,.0033,GRAPHITE,.75,.32,30,6)
	var front:=bracket+R*.055
	var rear:=hub+R*.052
	var first:=rear-U*.064+B*.02
	var second:=rear-U*.126-B*.047
	k.kind=Kit.CHAIN
	k.tube(front+U*.084,rear+U*.042,.00451,ALLOY,.63,.417,7)
	k.tube(second-U*.019,front-U*.084,.00449,ALLOY,.61,.431,7)
	k.kind=Kit.PLAIN
	k.curve([rear+U*.042,rear+U*.032+B*.029,rear+B*.042,rear-U*.029+B*.03,
		first-B*.016,first-U*.016,second+B*.018,second-U*.019],.0044,GRAPHITE,.67,.412)
	k.tube(rear+R*.024,first+R*.024,.0121,IRON,.52,.399,9,.008)
	for a:Vector3 in [first,second]:
		k.loop(a,R,.0174,.0036,IRON,.31,.521,16,6)
		k.band(a,R,.01,.024,GRAPHITE,.58,.358,10)
		k.band(a+R*.014,R,.0053,.005,ALLOY,.66,.372,8)
	k.tube(first+R*.012,second+R*.012,.0079,ALLOY,.73,.329,8,.0056)
	k.tube(first+R*.012,first+R*.024,.008,IRON,.48,.41,8)

static func pedal(k:Kit,at:Vector3,side:int)->void:
	k.kind=Kit.PEDAL
	k.tube(at-R*.051,at+R*.051,.0108,GRAPHITE,.47,.473)
	for s:int in [-1,1]:
		k.box(at+R*.047*s,Vector3(.009,.021,.09),IRON,.24,.538)
		k.box(at+R*.018*s,Vector3(.006,.015,.082),GRAPHITE,.32,.49)
		k.box(at+B*.041*s,Vector3(.103,.017,.0078),IRON,.19,.569)
		for j in 4:
			k.box(at+B*.038*s+R*(j-1.5)*.026,Vector3(.009,.021,.0052),GRAPHITE,.21,.576)
		k.kind=Kit.REFLECTOR
		k.box(at+B*.045*s,Vector3(.067,.011,.0027),BRASS,.166,.394)
		k.kind=Kit.PEDAL
	k.kind=Kit.PLAIN
	k.bolt(at+R*.051*side,R*side,.00667)
