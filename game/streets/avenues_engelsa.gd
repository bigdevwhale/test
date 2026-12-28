extends "res://game/streets/avenues_flats.gd"
## The short service loop on Engelsa. All horizontal dimensions are local
## metres. The deck, side ramp and forecourt share one entrance centre.

const CANVAS := Color("ded7c9")
const FASCIA := Color("a89a6a")
const TILES := Color("b18c7d")
const RED := Color("b6202d")
const PALE := Color("e2e0d9")
const PET := Color("623a44")
const NAVY := Color("313f83")
const LEMON := Color("efc457")
const LEAF_GREEN := Color("587040")
const PODIUM := 4.84
const DECK := 1.106


func design() -> void:
	finish="plaster"
	match site:
		"E3":
			base=.72
			storey=2.84
			wall_color=Color("beb1a0")
			plinth=Color("753d37")
			finish="brickw"
		"E5":
			base=.49
			storey=3.54
			wall_color=Color("e3e1da")
			plinth=Color("ac9f8c")
		"E5a":
			base=PODIUM-2.94
			storey=2.94
			wall_color=Color("dfd0bc")
			plinth=Color("87675a")


func elevation(f: Transform3D,w: float,side: int,stairs: Array,_primary: bool) -> void:
	if site=="E5a":
		podium_wall(f,w,side,stairs)
		return
	masonry(f,w)
	if site=="E5":
		hall(f,w,side)
	else:
		yard_block(f,w,side,stairs)


func cap() -> void:
	var r: Array=house.rect
	var f := Transform3D(Basis(U,-r[4]),Vector3(r[0],house.y,r[1]))
	if site=="E5a":
		apartment_tower(f)
	elif t.restoring:return
	elif site=="E3":
		# The low slate roof in the aerial view has four paired stacks
		# above the rear stair heads, and a single row facing the fence.
		var top := pos(f,0.,height,0.)
		preload("res://game/streets/belinskogo_base.gd").new(t,range_end).shed_roof(top,r[2]+.82,r[3]+.83,1.51,roof_color)
		for j in 4:
			var x := (j-1.5)*16.146
			for dx: float in [-.94,.94]:
				vent(pos(top,x+dx,.41,-3.91),.81,.69)
			vent(pos(top,x+3.72,.38,3.52),.93,.77)
	else:
		t.hip(r,f.origin.y+height,roof_color)


func podium_wall(f: Transform3D,w: float,side: int,stairs: Array) -> void:
	plane(pos(f,0.,-2.6,0.),w,3.41,plinth,"stone")
	plane(pos(f,0.,.81,0.),w,PODIUM-.81,CANVAS,"cassette")
	part(f,Vector3(0.,.78,.05),w+.18,.042,.149,DRAIN,"enamel")
	part(f,Vector3(0.,4.043,.114),w+.48,.735,.289,FASCIA,"enamel")
	part(f,Vector3(0.,4.782,.116),w+.54,.078,.33,Color("827b62"),"metal")
	for s: float in [-1.,1.]:
		var x := s*(.5*w-.254)
		rod(f*Vector3(x,.23,.093),f*Vector3(x,4.039,.093),.052,COCOA,"enamel",7)
	if side==0:
		clinic(f)
	elif side==2:
		var centre := float(stairs[0])
		stair(pos(f,centre,0.,.031))
		number(pos(f,centre,2.883,.073),true)
		for x: float in [-12.66,-9.41,-5.24,4.26,8.29,11.86]:
			window(pos(f,x,1.187,.067),2.16,1.76,3,1.37)
		ac(pos(f,6.41,3.22,.241))
	else:
		for x: float in [-7.17,-3.6,.0,3.6,7.17]:
			window(pos(f,x,1.347,.075),2.11,1.722,3,1.29)
		if side==1:ac(pos(f,-5.41,3.143,.223))


func clinic(f: Transform3D) -> void:
	for x: float in [-13.03,-6.84,-3.4,4.87,8.81,12.42]:
		window(pos(f,x,1.427,.059),2.39,1.906,3,1.463 if x<0. else .0)
	window(pos(f,-10.07,1.37,.057),1.964,1.97,2,1.47)
	part(f,Vector3(-10.07,1.388,.164),1.764,1.427,.036,PALE,"enamel")
	for x: float in [-11.57,3.77]:
		ac(pos(f,x,3.338,.257))
	for x: float in [-4.94,7.07]:
		rod(f*Vector3(x,.23,.143),f*Vector3(x,4.04,.143),.072,COCOA,"metal",9)
	part(f,Vector3(-3.59,3.991,.291),3.49,.927,.16,RED,"enamel")
	inscription(pos(f,-3.59,4.465,.412),"МЕБЕЛЬ",3.17,.515,WHITE)
	inscription(pos(f,8.64,4.426,.365),"СТОМАТОЛОГИЯ",6.86,.439,PALE)
	doors(pos(f,-1.729,DECK,.048),1.334,2.361,2,FRAME,.79,2.22)
	doors(pos(f,1.72,DECK,.048),1.35,2.358,2,SLATE,.196,2.23)
	for i in 2:
		part(f,Vector3(-.815,2.317+.337*i,.055),.39,.309,.077,RED if i==0 else COBALT,"enamel")
		for j in 3:part(f,Vector3(-.813,2.369+.337*i+j*.068,.104),.304,.014,.026,WHITE)
	part(f,Vector3(.677,2.33,.047),.367,.507,.064,BRASS,"enamel")
	part(f,Vector3(.007,1.11,.283),.335,.564,.298,PINE,"enamel")
	part(f,Vector3(.007,1.661,.283),.362,.045,.322,DARK,"metal")
	flight(f,5.824,1.846,7,.158,ASH,false)
	# A gap in the left handrail is the actual access onto the ramp.
	# Front rails stop at the two front posts of the bow truss.
	for s: float in [-1.,1.]:
		var x := s*2.774
		var b := f*Vector3(x,DECK,1.99)
		var c := f*Vector3(x,.159,3.957)
		t.rail(Town.v2(b),Town.v2(c))
		for p: Vector3 in [b,b.lerp(c,.5),c]:
			rod(p,p+U*.945,.03,ALU,"steel",7)
		for y: float in [.162,.424,.667,.94]:
			var h := U*y
			rod(b+h,c+h,.036 if y>.8 else .017,ALU,"steel",7)
			if s>0.:rod(f*Vector3(x,DECK+y,.214),b+h,.023,ALU,"steel",7)
		if s>0.:t.rail(Town.v2(f*Vector3(x,0.,.176)),Town.v2(b))
	var a := pos(f,-2.91,0.,1.112,-PI*.5)
	ramp(a,1.54,10.69,DECK)
	for s: float in [-1.,1.]:
		var wall := pos(a,s*.748,0.,5.345,s*PI*.5)
		var hi := wall*Vector3(s*5.345,DECK-.074,0.)
		var lo := wall*Vector3(-s*5.345,-.074,0.)
		var lip := wall*Vector3(-s*5.345,-.495,0.)
		var corner := wall*Vector3(s*5.345,-.495,0.)
		if s>0.:t.quad("stone",lip,corner,hi,lo,TILES,Rect2(0,0,10.69,1.196))
		else:t.quad("stone",corner,lip,lo,hi,TILES,Rect2(0,0,10.69,1.196))
	court_canopy(f)
	entry_light(f,.0,3.727,1.11)


func court_canopy(f: Transform3D) -> void:
	# Bent zinc above the three metal trusses. The opal sheet and its
	# soffit have separate faces so the stairs are shaded from below.
	for s: float in [-1.,1.]:
		var x := s*2.85
		var q := f*Vector3(x,DECK,2.132)
		part(f,Vector3(x,DECK,2.132),.083,2.792,.091,ALU,"steel")
		obstacle(q,.072,7)
		rod(q+U*2.32,q+U*2.777-f.basis.z*.617,.038,ZINC,"steel")
	for z: float in [.206,1.276,2.31]:
		var rail := PackedVector3Array()
		part(f,Vector3(0.,3.841,z),6.163,.066,.072,ALU,"steel")
		for i in 17:
			var p := (i-8.)/8.
			var x := p*3.06
			var y := 3.968+.607*(1.-p*p)
			var q := f*Vector3(x,y,z)
			rail.append(q)
			if i>0 and z>2.:
				var prior := rail[i-1]
				var back := f.basis.z*2.31
				t.quad("metal",prior,q,q-back,prior-back,Color("c4c6bf"),Rect2(0.,0.,.4,2.31))
				t.quad("paint",q-U*.034,prior-U*.034,prior-back-U*.034,q-back-U*.034,ALU,Rect2(0.,0.,.4,2.31))
				if i%2==0:rod(q-U*.063,q-back-U*.063,.031,ZINC,"steel",6)
			if i%2==0:
				rod(f*Vector3(x,3.864,z),q-U*.068,.026,ALU,"steel",6)
			else:
				for s: float in [-1.,1.]:
					rod(f*Vector3(x+s*.382,3.874,z),q-U*.066,.017,ZINC,"steel",5)
		pipe(rail,.043,ALU,"steel",7)
	part(f,Vector3(0.,3.925,2.338),3.66,.443,.062,Color("c5c6c2"),"enamel")
	inscription(pos(f,-.946,4.153,2.411),"SMILE",1.17,.312,PALE)
	inscription(pos(f,.881,4.153,2.411),"DENT",1.06,.312,PALE)
	var centre := f*Vector3(0.,4.169,2.438)
	rod(centre-f.basis.z*.046,centre+f.basis.z*.033,.268,COCOA,"enamel",21)
	ring(centre+f.basis.z*.04,f.basis.z,.242,.009,ALU,"steel",21,5)
	var outline_ := PackedVector3Array()
	for v: Vector2 in [Vector2(-.106,-.113),Vector2(-.143,.082),Vector2(-.091,.143),
			Vector2(.0,.113),Vector2(.106,.154),Vector2(.159,.066),Vector2(.084,-.139),Vector2(.011,-.038)]:
		outline_.append(centre+f.basis.z*.052+f.basis.x*v.x+U*v.y)
	pipe(outline_,.012,PALE,"enamel",6)


func apartment_tower(f: Transform3D) -> void:
	var m := pos(f,.34,0.,-.56)
	var width := 26.82
	var depth := 16.97
	part(f,Vector3(0.,PODIUM-.081,.0),29.94,.101,19.36,DRAIN,"metal")
	part(m,U*PODIUM,width,height-PODIUM,depth,wall_color,"plaster")
	for side in 4:
		var frame := pos(m,0.,0.,0.,-side*PI*.5)
		var w := width if side%2==0 else depth
		frame=pos(frame,0.,0.,.5*(depth if side%2==0 else width))
		part(frame,Vector3(.0,height-.197,.039),w+.164,.168,.126,COPING)
		part(frame,Vector3(.0,height-.076,.127),w+.377,.067,.244,roof_color,"enamel")
		if side in [0,2]:
			var bays := [-4.25,9.49] if side==0 else [-8.96,8.96]
			var xs := [-11.96,-9.41,.016,2.51,4.98] if side==0 else [-12.334,-4.413,-2.019,2.063,4.401,12.41]
			for i in xs.size():
				var x := float(xs[i])
				var sw := 1.276 if i in [0,3] else 1.962
				for k in range(1,9):
					room(frame,x,k,sw)
					if k<8:part(frame,Vector3(x-.19,base+(k+1)*storey-.12,.039),.151,.119,.078,Color("947e6c"),"stone")
				if i in [0,4]:ac(pos(frame,x-.11,base+storey*(2.18 if i==4 else 5.18),.283))
			if side==2:
				for k in range(1,9):room(frame,-.06,k,1.321,-.265)
			else:
				part(frame,Vector3(3.716,PODIUM,.023),.135,height-PODIUM,.142,COCOA,"enamel")
			for x: float in bays:
				var broad := side==0 and x<0.
				var span := 6.052 if broad else 5.371
				for k in range(1,9):
					var bay := pos(frame,x,base+k*storey,0.)
					var d := 1.133 if broad else 1.029
					var coat := Color("dedfda").darkened(.047 if (k+side)%5==0 else .0)
					loggia(bay,span,coat,d,0)
					part(bay,Vector3(0.,2.283,d+.047),span+.046,.046,.078,PALE,"enamel")
					for j in 5:part(bay,Vector3(span*(j*.166667-.333333),.018,d+.043),.038,.947,.044,PALE,"enamel")
					if k==8:part(bay,Vector3(0.,storey-.075,d*.5),span+.33,.081,d+.41,roof_color,"metal")
		else:
			for j in 5:
				var x := (j-2.)*3.294
				for k in range(1,9):room(frame,x,k,1.944 if j%2==1 else 1.284)
				if j==1:ac(pos(frame,x,base+2.18*storey,.223))
		if side%2==0:
			for s: float in [-1.,1.]:
				var p := frame*Vector3(s*(.5*w-.297),PODIUM,.144)
				var q := p+U*(height-PODIUM-.071)
				rod(p,q,.064,COCOA,"enamel",8)
				for k in 8:ring(p+U*(k*storey+.472),U,.067,.014,ZINC,"steel",7,4)
	if not t.restoring:t.hip([m.origin.x,m.origin.z,width,depth,house.rect[4]],m.origin.y+height,roof_color)

func hall(f: Transform3D,w: float,side: int) -> void:
	var capstone := Color("d3cfc6")
	var white := Color("e6e3dc")
	for row: Array in [[.86,.074,.137],[.733,.05,.101],[.571,.135,.186],[.337,.221,.289],[.194,.118,.374]]:
		var depth := float(row[2])
		part(f,Vector3(.0,height-row[0],.5*depth),w+depth*1.94,row[1],depth,capstone if depth<.16 else white,"plaster")
	for s: float in [-1.,1.]:
		var x := s*(.5*w-.537)
		part(f,Vector3(x,base,.047),1.013,height-base-.85,.111,white,"plaster")
		part(f,Vector3(x,base,.105),1.072,.174,.159,capstone,"stone")
		part(f,Vector3(x,height-1.016,.134),1.16,.145,.218,white,"plaster")
		if side==0:corbel(pos(f,x,height-1.085,.146))
	if side==0:
		for x: float in [-11.59,-8.51,-5.482,5.47,8.58,11.702]:
			for k in 2:
				var p := pos(f,x,1.169+k*3.116,.073)
				if k==0 and absf(absf(x)-8.55)<.07:
					sealed_door(pos(f,x,0.,0.))
					continue
				t.blocks.room(p,1.057,1.495,true)
				part(p,Vector3(0.,-.096,.057),1.189,.081,.271,capstone,"stone")
		portico(f)
		number(pos(f,13.305,3.862,.171))
	elif side==3:
		# The small covered side door is the mapped active entrance.
		# A solid return backs it, separate from the central portico.
		var annex := pos(f,-1.78,0.,1.378)
		part(annex,-U*.95,4.207,4.416,2.763,white,"plaster")
		rect(annex,4.207,2.763)
		part(annex,U*3.462,4.456,.117,3.064,capstone,"stone")
		part(annex,U*3.567,4.628,.112,3.163,roof_color,"metal")
		var entry := pos(f,-1.78,.0,2.765)
		flight(entry,2.493,.921,3,.157,ASH,false)
		doors(pos(entry,.0,.472,.062),1.635,2.374,2,COFFEE,.643,2.149)
		part(entry,Vector3(0.,2.943,.681),2.544,.105,1.534,roof_color,"metal")
		for s: float in [-1.,1.]:
			var x := s*1.09
			part(entry,Vector3(x,.478,1.248),.073,2.531,.079,COCOA,"steel")
			obstacle(entry*Vector3(x,0.,1.248),.056,6)
		for x: float in [-4.361,-1.726,1.096,3.864]:
			t.blocks.room(pos(f,x,4.281,.073),1.184,1.469,true)
		t.blocks.room(pos(f,2.694,1.179,.073),1.284,1.476,true)
		entry_light(entry,0.,2.867,.436)
	else:
		var n := 8 if side==2 else 4
		for i in n:
			var x := (i-.5*(n-1))*(w-1.28)/n
			for k in 2:t.blocks.room(pos(f,x,1.163+k*3.11,.073),1.061,1.476,true)
		pipes(f,w,.77)


func corbel(f: Transform3D) -> void:
	for j in 5:
		part(f,Vector3(.0,-.116*j,.024),.675-.106*j,.101,.26-.037*j,PALE,"plaster")
	part(f,Vector3(.0,-.696,.012),.127,.238,.084,PALE,"plaster")


func sealed_door(f: Transform3D) -> void:
	flight(f,2.12,.813,2,.146,GRIT,false)
	part(f,Vector3(0.,.29,.032),1.46,2.343,.101,Color("bbb7ac"),"paint")
	for s: float in [-1.,1.]:
		part(f,Vector3(s*.325,.33,.083),.621,2.277,.044,Color("dcd9cf"))
		part(f,Vector3(s*.08,1.183,.131),.027,.192,.058,IRON,"steel")
		corbel(pos(f,s*.94,2.86,.112))
	part(f,Vector3(0.,2.782,.316),2.463,.12,.713,Color("ccc8bd"),"stone")
	arch(pos(f,.0,2.921,.112),1.158,.715,.055,PALE)


func portico(f: Transform3D) -> void:
	var w := 8.846
	var pale := Color("dfdcd3")
	flight(f,7.045,2.358,3,.161,Color("a99f91"),false)
	# A deep niche flanked by smooth round columns and two shallow
	# pilasters. Preserve a clear route between their bases.
	part(f,Vector3(0.,.481,.028),3.49,4.071,.074,Color("b3ad9f"),"plaster")
	var centre := pos(f,0.,4.551,.072)
	var middle := centre.origin
	for i in 20:
		var a := PI*i/20.
		var b := PI*(i+1)/20.
		var p := centre*Vector3(1.742*cos(a),1.696*sin(a),.0)
		var q := centre*Vector3(1.742*cos(b),1.696*sin(b),.0)
		t.quad("plaster",middle,p,q,q,Color("bab4a9"),Rect2(0.,0.,1.21,.37))
	arch(pos(f,0.,4.551,.113),1.764,1.726,.118,pale,"plaster")
	for s: float in [-1.,1.]:
		part(f,Vector3(s*1.768,.48,.116),.223,4.094,.157,pale,"plaster")
		var x := s*3.945
		part(f,Vector3(x,.48,.193),.835,6.23,.531,PALE,"plaster")
		part(f,Vector3(x,.396,.32),1.001,.417,.668,pale,"stone")
		part(f,Vector3(x,6.476,.311),1.079,.268,.702,pale,"plaster")
		corbel(pos(f,x,6.31,.513))
		var shaft := pos(f,s*2.11,.473,1.826)
		part(shaft,Vector3.ZERO,1.057,.195,1.058,pale,"stone")
		lathe(shaft,[Vector2(.482,.18),Vector2(.489,.255),Vector2(.444,.322),
			Vector2(.398,.377),Vector2(.404,.458),Vector2(.384,.499),
			Vector2(.329,5.657),Vector2(.386,5.708),Vector2(.387,5.793),
			Vector2(.318,5.862),Vector2(.466,5.985),Vector2(.484,6.031)],PALE,"plaster",16)
		part(shaft,U*6.026,1.096,.168,1.011,pale,"plaster")
		obstacle(shaft.origin,.476,12)
	part(f,Vector3(0.,.493,.101),2.806,3.327,.09,Color("dcd8ce"),"plaster")
	for y in [3.847,3.971,4.045]:
		part(f,Vector3(0.,y,.117),3.423,.074,.209,pale,"plaster")
	part(f,Vector3(0.,6.663,1.21),w,.287,2.55,pale,"plaster")
	part(f,Vector3(0.,6.916,1.27),w+.235,.133,2.66,PALE,"plaster")
	part(f,Vector3(0.,7.033,1.193),w,.596,2.568,pale,"plaster")
	part(f,Vector3(0.,7.577,1.361),w+.441,.131,2.741,PALE,"plaster")
	part(f,Vector3(0.,7.692,1.392),w+.557,.204,2.834,pale,"plaster")
	gable(pos(f,0.,7.927,-3.441),w+.718,6.307,1.976,roof_color,pale)
	for s: float in [-1.,1.]:
		var ledge := pos(f,s*1.986,8.923,2.907)
		ledge.basis=ledge.basis*Basis(B,-s*.392)
		part(ledge,Vector3.ZERO,4.498,.159,.219,PALE,"plaster")


func yard_block(f: Transform3D,w: float,side: int,stairs: Array) -> void:
	if side==2:
		stair_bays(f,w,stairs)
		gas(f,w,3.257,Color("be9e5e"))
		return
	if side==3:
		ends(f,w,2)
		number(pos(f,-3.324,3.586,.095),true)
		return
	if side==1:
		vet(f)
		return
	# Two pairs of blue stacks, with brown, zinc and newer white frames
	# retained in their original positions in the two opposing street views.
	var colours := [
		[0,2,1,1], [1,0,0,0], [0,1,2,0], [0,0,0,1]
	]
	var panels := [
		[NAVY,COFFEE,IRON,ASH], [MORTAR,NAVY,NAVY,PALE],
		[PALE,NAVY,Color("8d8066"),WHITE], [MORTAR,NAVY,NAVY,IRON]
	]
	for i in 23:
		var x := (i-11)*2.831
		var stack := [5,8,14,17].find(i)
		for k in 5:
			if stack<0 or k==0:
				room(f,x,k,1.854 if i in [3,9,10,12,19] else 1.347)
				continue
			var sill := pos(f,x,base+k*storey,0.)
			loggia(sill,2.573,panels[stack][k-1],1.082,colours[stack][k-1])
		if i in [3,10,18]:ac(pos(f,x+.778,base+storey*(2.15 if i==3 else 3.14),.226))
		if i%2==1:part(f,Vector3(x,.119,.019),.581,.242,.062,Color("5e3d32"),"enamel")
	var side_door := pos(f,-30.197,0.,0.)
	part(side_door,Vector3(0.,-.435,.05),5.145,3.788,.132,Color("c2b9a3"),"av_skin")
	for x: float in [-1.57,.0,1.517]:
		window(pos(side_door,x,1.359,.167),.917,1.491,2,1.153,ZINC)
	part(side_door,Vector3(0.,3.287,.477),5.593,.102,1.11,COCOA,"metal")
	green_rail(f,w)


func green_rail(f: Transform3D,w: float) -> void:
	# Follow the grade beside the strip of grass. Open returns at both
	# ends leave the veterinary entrance and the road end accessible.
	var last := Vector3.ZERO
	var paint := Color("53463e")
	for i in 23:
		var x := (i-11.)*(w-1.11)/22.
		var q := pos(f,x,0.,3.308)
		q.origin.y=t.world.ground(q.origin.x,q.origin.z)
		var p := q.origin
		part(q,-U*.203,.082,1.798,.076,paint,"enamel")
		part(q,U*1.578,.099,.063,.107,ASH,"metal")
		if i>0:
			t.rail(Town.v2(last),Town.v2(p))
			for y: float in [.164,1.182,1.386]:rod(last+U*y,p+U*y,.019,paint,"enamel",5)
			for j in range(1,13):
				var m := last.lerp(p,j/13.)
				part(Transform3D(q.basis,m),U*.153,.023,1.258,.024,paint,"enamel")
		last=p


func vet(f: Transform3D) -> void:
	var deck := Color("d7c6a9")
	var shelter := Color("5b5352")
	part(f,Vector3(0.,-.425,.051),13.463,3.68,.131,deck,"av_skin")
	for k in range(1,5):
		loggia(pos(f,-2.165,base+k*storey,.0),3.161,COBALT if k==1 else PALE,1.083,0)
		room(f,1.234,k,1.327)
		room(f,4.55,k,1.417)
	var sign := pos(f,-4.953,3.933,.097)
	part(sign,-U*.418,3.287,.847,.094,PET,"enamel")
	letters("ВЕТ",pos(sign,-.414,.18,.09),.892,.271,WHITE,.027)
	letters("СЕМЬЯ",pos(sign,-.412,-.142,.092),1.389,.257,LEMON,.027)
	for s: float in [-1.,1.]:
		var paw := pos(sign,s*1.291,.0,.074)
		rod(paw.origin,paw.origin+paw.basis.z*.021,.111,LEMON,"paint",11)
		for j in 3:
			var p := paw*Vector3(.104*(j-1),.177-absf(j-1)*.056,.0)
			rod(p,p+paw.basis.z*.023,.048,WHITE,"paint",9)
	# The two tile thresholds are separate. A planter group occupies only
	# the short wall between the doors, off both walking lines.
	for x: float in [-3.84,-.424]:
		var ent := pos(f,x,0.,.122)
		flight(ent,1.661,.765,2,.157,Color("ada69b"),false)
		part(ent,Vector3(.0,.317,.046),1.008,2.269,.093,Color("8a9090"),"enamel")
		part(ent,Vector3(.0,.361,.094),.916,2.142,.037,Color("bdc3c4"),"enamel")
		part(ent,Vector3(.318,1.287,.136),.036,.227,.072,IRON,"steel")
		var hood := pos(ent,.173,2.673,.873)
		for s: float in [-1.,1.]:
			var slope := pos(hood,s*.537,.157,.0)
			slope.basis=slope.basis*Basis(B,-s*.304)
			part(slope,Vector3.ZERO,1.137,.085,1.864,Color(shelter,.81),"av_skin")
			var post := ent*Vector3(.173+s*.957,-.135,1.56)
			rod(post,post+U*2.83,.043,WHITE,"enamel",6)
			obstacle(post,.051,6)
		part(ent,Vector3(.16,2.636,1.752),2.152,.08,.105,WHITE,"enamel")
		gable(pos(ent,.16,2.686,1.726),2.191,.046,.322,shelter,PALE)
	part(f,Vector3(-2.866,1.755,.146),.811,.563,.065,PET)
	letters("ВЕТ",pos(f,-2.876,2.118,.2),.385,.141,WHITE,.012)
	letters("СЕМЬЯ",pos(f,-2.823,1.935,.202),.572,.127,LEMON,.012)
	for i in 5:
		var pot := pos(f,-2.811+.381*i,.0,1.198+.174*sin(i*1.683))
		var h := .218 if i%2==1 else .342
		lathe(pot,[Vector2(.119,.0),Vector2(.123,.045),Vector2(.091,.081),
			Vector2(.167,h-.054),Vector2(.176,h),Vector2(.139,h)],Color("a46247"),"stone",9)
		rod(pot.origin+U*(h-.019),pot.origin+U*h,.143,Color("463632"),"stone",9)
		for j in 4:
			var p := pot*Vector3(.102*cos(j*1.581),h+.083+.04*cos(i+j),.107*sin(j*1.581))
			rod(pot.origin+U*h,p,.012,LEAF_GREEN,"paint",5)
			ball(p-U*.042,Vector3(.065,.068,.071),LEAF_GREEN,"paint",6)
			ball(p,Vector3(.038,.041,.039),[LEMON,Color("ae4464"),WHITE,Color("c25993")][(i+j)%4],"paint",6)
