extends "res://game/streets/avenues_base.gd"
## School, dormitory, health and administrative buildings.

const ORANGE := Color("bd5b41")
const APRICOT := Color("dda07a")
const MOSS := Color("4a7257")
const SERVICE := Color("466986")
const EARTH := Color("796357")
const PORTAL := Color("087869")


func design() -> void:
	storey = 3.346
	base = .61
	finish = "cassette"
	pitched = false
	match site:
		"L2a":
			base = .752
			storey = 3.067
			pitched = true
			wall_color = Color("e1cfb0")
			plinth = Color("7d7e7c")
			finish = "plaster"
		"L4":
			base = .68
			storey = 4.425
			wall_color = Color("d95f3c")
		"L10":
			base = .454
			storey = 3.44
			pitched = true
			wall_color = Color("d2a791")
			plinth = Color("904b3d")
		"V6":
			storey = 3.625
			base = .91
			wall_color = Color("c3b099")
			plinth = Color("846452")
		"V8":
			base = .77
			storey = 3.746
			finish = "brick"
			pitched = true
			wall_color = Color("bf694d")
			plinth = Color("ad6652")
		"V22":
			base = .531
			storey = 3.412
			finish = "av_skin"
			wall_color = Color("ded3bb")
			wall_color.a = .12
			plinth = Color("b5806a")
		"V22yard":
			base = .368
			storey = 5.232
			finish = "brick"
			wall_color = Color("b97753")


func elevation(f: Transform3D,w: float,side: int,_stairs: Array,primary: bool) -> void:
	masonry(f,w)
	if w<4.2:return
	match site:
		"L2a":dormitory(f,w,side)
		"L4":art(f,w,side)
		"L10":records(f,w,side,primary)
		"V6":medical(f,w,side)
		"V8":red_bank(f,w,side)
		"V22":offices(f,w,side)
		"V22yard":garage(f,w,side)


func simple(f: Transform3D,w: float,n: int,first := 0,wide := 1.751) -> void:
	for i in n:
		var x := (i+.5-.5*n)*(w-.81)/n
		for k in range(first,floors):
			t.blocks.room(pos(f,x,base+k*storey+.76,.074),wide,1.763,true)
		if i%6==1:
			t.blocks.add(4,pos(f,x+.53,base+storey+.019,.218))


func dormitory(f: Transform3D,w: float,side: int) -> void:
	var lower := Color("929699")
	var belt := base+2*storey
	plane(pos(f,0.,base,.02),w,belt-base,lower,"cassette")
	part(f,Vector3(0.,belt-.132,.054),w+.18,.148,.157,Color("d9d4c8"))
	part(f,Vector3(0.,height-.368,.071),w+.186,.221,.162,wall_color,"plaster")
	if side in [1,3]:
		stair_end(f,side)
		return
	var main := side==0
	# On the sports side there are twenty bays. Two staircases have
	# half-level windows. On the street elevation both have wide glazing
	# with pale spandrels, bracketing the entrance below a small pediment.
	var n := 19 if main else 20
	var span := (w-1.11)/n
	var apricot := Color("d7a27e")
	for i in n:
		var x := (i-.5*(n-1))*span
		var hall := (i==4 or i==14) if main else (i==5 or i==14)
		var upper_width := span*(.856 if main and hall else .645)
		var paint := Color("e1e2db") if main and hall else apricot
		var offset := -1.38 if hall and not main else .0
		var top := height-.826+offset
		plane(pos(f,x,belt+.015,.006),upper_width,top-belt,paint,"plaster")
		# Shallow reveals flank each panel rather than protruding boxes.
		for s: float in [-1.,1.]:
			part(f,Vector3(x+s*(upper_width*.5+.027),belt,.064),
					.062,top-belt,.144,wall_color,"plaster")
		part(f,Vector3(x,top,.061),upper_width+.082,.097,.152,wall_color,"plaster")
		part(f,Vector3(x,height-.548,.054),.253,.164,.099,Color("534b46"))
		for k in floors:
			if main and i==9 and k==0:continue
			var y := base+k*storey+.792+offset
			if hall and not main and k==0:
				if not t.restoring:
					plane(pos(f,x,.076,.067),1.436,2.414,SLATE,"enamel")
					part(f,Vector3(x,.26,.075),1.251,2.09,.064,Color("686d70"),"enamel")
					part(f,Vector3(x,2.41,.314),1.916,.096,.717,COPING,"enamel")
				continue
			var wide := main and hall
			var clear := 2.933 if wide else (1.899 if main else 1.655)
			var high := 1.483 if wide else 1.616
			var lobby := k==0 and main and absf(x)<12.16 and not hall
			if lobby:
				clear=2.302
				high=2.13
			if t.restoring:continue
			var q := pos(f,x,y,.048)
			# One continuous piece of glass avoids seams in the sky reflections.
			pane(pos(q,.0,.033,.0),clear,high-.014)
			var bars := 5 if wide else 3
			for j in bars+1:
				part(q,Vector3(clear*(float(j)/bars-.5),0.,.04),.064,high+.033,.088,FRAME)
			for yy: float in [.0,high]:
				part(q,Vector3(0.,yy,.044),clear+.083,.059,.084,FRAME)
			if lobby:part(q,Vector3(0.,1.438,.04),clear,.086,.091,FRAME)
			part(q,Vector3(0.,-.078,.094),clear+.19,.088,.273,COPING,"stone")
			part(q,Vector3(0.,-.027,.127),clear+.232,.026,.267,DRAIN,"enamel")
			if wide:
				part(q,Vector3(0.,high+.07,.018),clear+.048,.931,.074,paint,"cassette")
	pipes(f,w,.278)
	if main:residence_entry(f,w)


func residence_entry(f: Transform3D,w: float) -> void:
	var a := pos(f,0.,0.,.103)
	var cream := Color("e3dbc6")
	part(a,Vector3(0.,.561,.067),3.619,2.996,.241,Color("827b6e"),"cassette")
	doors(pos(a,0.,.628,.218),2.857,2.802,3,cream,.712,2.186)
	flight(a,4.,1.312,4,.157,Color("89877e"))
	for s: float in [-1.,1.]:
		part(a,Vector3(s*1.773,.624,1.399),.152,2.921,.163,cream,"enamel")
		part(a,Vector3(s*1.773,.706,1.401),.271,.31,.272,COPING)
		part(a,Vector3(s*1.773,3.319,1.401),.251,.146,.263,cream)
	gable(pos(a,0.,3.573,.0),4.746,1.983,1.256,Color("496581"),WHITE)
	var sign := pos(a,0.,3.824,2.037)
	inscription(sign,"ОБЩЕЖИТИЕ",2.658,.206,Color("796356"))
	ball(a*Vector3(-.263,4.282,2.029),Vector3(.158,.157,.051),ORANGE,"enamel",10,a.basis)
	letters("ЛНТ",pos(a,.289,4.258,2.052),.578,.199,Color("777454"),.014)
	entry_light(a,0.,3.462,.815)
	number(pos(f,-w*.5+1.388,2.816,.135),true)


func stair_end(f: Transform3D,side: int) -> void:
	# Two external glazed staircases have the same offset towards the
	# avenue. The wall axes at the two ends are opposite.
	var q := pos(f,-.847 if side==3 else .847,0.,.019)
	var sash := Color("ebebea")
	var panel := Color("dadce0")
	var reveal := Color("918e86")
	var depth := 1.796
	var width := 4.431
	var hood := height-1.742
	# A dark, open undercroft with load-bearing piers and a real recess.
	part(q,Vector3(0.,-.319,.033),width,2.634,.15,Color("696b6b"),"stone")
	for s: float in [-1.,1.]:
		var x := s*(.5*width-.19)
		part(q,Vector3(x,-.38,depth*.5),.379,2.665,depth,plinth,"stone")
		part(q,Vector3(x,.0,depth*.5),.398,.19,depth+.019,reveal,"stone")
		rect(pos(q,x,0.,depth*.5),.38,depth)
		# Returns on the deep reveal. Keep the two narrow panes visible
		# from the field between the wall and the six front lights.
		part(q,Vector3(s*(.5*width-.083),2.262,.5*depth),.166,hood-2.262,depth,panel,"cassette")
		var flank := pos(q,s*(.5*width+.011),0.,depth*.472,PI*s*.5)
		for y: float in [10.78,13.23]:
			pane(pos(flank,0.,y,.013),.518,1.012,.0,.08)
			for xx: float in [-.292,.292]:
				part(flank,Vector3(xx,y-.062,.031),.067,1.168,.064,sash)
			for yy: float in [-.061,1.016]:
				part(flank,Vector3(0.,y+yy,.043),.642,.07,.111,sash)
	part(q,Vector3(0.,2.142,depth*.5),width,.212,depth,Color("9da1a1"),"stone")
	part(q,Vector3(0.,2.286,.159),width-.097,hood-2.24,.232,Color("545a54"))
	var open_width := 3.588
	var spacing := (hood-2.35)/5.
	for k in 5:
		var y := 2.344+k*spacing
		var sill := y+.956
		# Separate return walls, half-landings and a handrail behind
		# the glazing catch parallax and shadows when walking past.
		part(q,Vector3(0.,y+.19,depth*.56),width-.25,.126,depth*.81,reveal,"stone")
		var sign_x := 1. if k%2==0 else -1.
		var a := q*Vector3(-1.78*sign_x,y+.597,.694)
		var b := q*Vector3(1.78*sign_x,y+2.688,.694)
		rod(a,b,.052,DRAIN,"enamel",6)
		for m in 7:
			var p := a.lerp(b,(m+.28)/7.)
			rod(p-U*.61,p,.021,DRAIN,"enamel",5)
		part(q,Vector3(0.,y+spacing-.247,.346),1.054,.064,.125,CHALK,"lamp")
		part(q,Vector3(0.,y-.08,depth-.086),width,1.104,.198,panel,"cassette")
		var front := pos(q,0.,sill,depth-.151)
		for s: float in [-1.,1.]:
			part(front,Vector3(s*(.5*open_width+.195),0.,.067),.402,spacing-.817,.181,panel)
		display_glass(pos(front,0.,.035,.037),open_width,spacing-.957)
		for i in 7:
			var x := open_width*(float(i)/6.-.5)
			part(front,Vector3(x,.0,.061),.068 if i%2 else .086,spacing-.92,.093,sash,"enamel")
			part(q,Vector3(x,y-.04,depth+.031),.021,1.036,.025,sash)
		for yy: float in [.012,spacing-1.00]:
			part(front,Vector3(0.,yy,.077),open_width+.137,.077,.124,sash)
		part(front,Vector3(0.,-.053,.138),open_width+.184,.048,.155,COPING,"enamel")
	# The lean-to stands below the hipped roof on both elevations.
	var top := q*Vector3(0.,height-.32,-.13)
	var end := q*Vector3(0.,hood+.012,depth+.148)
	var dir := q.basis.x*(.5*width+.179)
	var roof := roof_color.darkened(.13)
	var trim := roof
	roof.a=.804
	t.quad("av_skin",end-dir,end+dir,top+dir,top-dir,roof,Rect2(0.,0.,width+.358,end.distance_to(top)))
	part(q,Vector3(0.,hood-.124,depth*.5),width+.237,.131,depth+.206,trim,"enamel")
	part(q,Vector3(0.,hood-.078,depth+.171),width+.42,.098,.064,COPING,"enamel")
	for s: float in [-1.,1.]:
		var a := top+dir*s
		var b := end+dir*s
		var c := Vector3(a.x,b.y,a.z)
		if s>0.:t.quad("paint",c,a,b,b,wall_color,Rect2(0,0,1.5,2.))
		else:t.quad("paint",b,a,c,c,wall_color,Rect2(0,0,1.5,2.))
		rod(a,b,.057,trim,"enamel",6)


func mural(f: Transform3D,w: float,h: float) -> void:
	# The panorama of May 2025 shows a grey-beige wing, a long dark stroke
	# from the upper right, a pale figure in the middle and orange below and
	# along the stair glazing. The drawing itself is only an impression.
	var d := f.scaled_local(Vector3(w/6.62,h/11.73,1.))
	plane(d,6.62,11.73,Color("a59d8d"),"av_skin")
	var patch := func(points: Array,color: Color,z: float) -> void:
		var tone := color
		tone.a=.12
		var a := Vector3(points[0][0],points[0][1],z)
		for i in range(1,points.size()-1,2):
			var c: Array=points[mini(i+2,points.size()-1)]
			t.quad("av_skin",d*a,d*Vector3(points[i][0],points[i][1],z),d*Vector3(points[i+1][0],points[i+1][1],z),d*Vector3(c[0],c[1],z),tone,Rect2(0,0,2.,2.))
	var rust := Color("bd4a30")
	var tan := Color("b98a5c")
	patch.call([[-3.31,.0],[3.31,.0],[3.31,2.35],[-3.31,2.95]],tan,.012)
	patch.call([[.72,.0],[3.31,.0],[3.31,11.73],[2.55,11.73]],rust,.016)
	patch.call([[-1.2,.0],[1.6,.0],[2.3,4.4],[.35,3.35]],Color("c4683a"),.02)
	patch.call([[-2.62,4.52],[1.18,4.05],[1.76,6.35],[-.74,6.9]],Color("d3cdc0"),.024)
	patch.call([[-2.62,4.52],[-.74,6.9],[-1.52,6.94],[-3.02,5.61]],Color("d9d5cb"),.025)
	patch.call([[1.02,4.7],[2.23,5.23],[2.08,7.12],[1.23,6.77]],Color("b9b4aa"),.027)
	patch.call([[-.28,6.62],[.67,6.75],[2.82,11.31],[2.31,11.44]],Color("38363c"),.03)
	patch.call([[-2.74,2.92],[-1.93,3.05],[-1.12,4.46],[-2.35,4.31]],Color("3f3d42"),.03)
	patch.call([[.52,5.32],[1.21,5.24],[1.27,5.94],[.6,6.0]],Color("34546e"),.034)
	patch.call([[-1.23,4.05],[.12,3.83],[.25,4.28],[-1.02,4.51]],Color("a63d2e"),.034)
	patch.call([[-2.0,.92],[-.62,.74],[-.33,1.97],[-1.73,2.16]],Color("8a6a4d"),.034)


func art(f: Transform3D,w: float,side: int) -> void:
	if side!=0:
		plane(pos(f,0.,base,.02),w,height-base,Color("d49f76"),"cassette")
		for i in 5:
			var x := (i-2)*(w-1.56)/5.
			for k in floors:
				window(pos(f,x,base+k*storey+1.021,.067),2.275,2.264,3,1.697)
		pipes(f,w,.451)
		return
	var left := -.5*w
	var orange := Color("bd4832")
	var glass := pos(f,.421,0.,.195)
	part(glass,Vector3(0.,base,.049),6.29,height-base-.486,.426,orange,"cassette")
	for k in 6:
		window(pos(glass,0.,3.382+k*1.652,.291),5.41,1.563,5)
	for k in range(1,4):
		var y := base+3.276*k
		window(pos(f,w*.303,y+.101,.045),.979,1.46,2)
	mural(pos(f,left+3.36,base,.11),6.72,height-base-.03)
	doors(pos(glass,0.,.616,.322),4.83,2.741,4)
	flight(glass,5.896,1.534,4,.155,Color("89837d"))
	part(glass,Vector3(0.,3.292,.918),5.986,.218,2.241,WHITE,"metal")
	part(glass,Vector3(0.,3.303,2.104),5.969,.328,.085,CREAM,"enamel")
	inscription(pos(glass,0.,3.471,2.17),"ХУДОЖЕСТВЕННАЯ ШКОЛА",4.549,.162,BASE)
	part(f,Vector3(4.276,1.744,.078),.762,.66,.097,Color("354c61"),"enamel")
	entry_light(glass,0.,3.196,1.371)
	number(pos(f,w*.5-1.32,2.621,.139),true)


func records(f: Transform3D,w: float,side: int,primary: bool) -> void:
	# One elevation is tiled pink and terracotta, the older yard wing
	# retains the muted render and regular paired window surrounds.
	if side==0 and primary:
		var count := 9
		for i in count:
			var x := (i-4.)*(w-.717)/count
			var color := Color("b76c5f") if i%2 else Color("ddb7a5")
			plane(pos(f,x,base,.027),(w-.717)/count,height-base-.297,color,"cassette")
			for k in floors:
				if k==0 and i==4:continue
				window(pos(f,x,base+storey*k+.72,.067),1.837,1.849,2,1.316,Color("d1cec6"))
		var a := pos(f,.071,.0,.175)
		doors(pos(a,0.,.354,.277),1.752,2.538,2,COCOA)
		flight(a,2.636,.958,2,.177,Color("97796c"))
		gable(pos(a,0.,2.984,.061),3.059,1.465,.629,ALU,WHITE)
		entry_light(a,0.,2.886,.686)
		pipes(f,w)
	elif side==3 and primary:
		plane(pos(f,0.,base,.027),w,height-base-.198,Color("c3b696"))
		simple(f,w,maxi(2,roundi(w/3.38)),1)
		for j in 10:
			var x := (j-4.5)*(w-.76)/10.
			if absf(x)>2.47:window(pos(f,x,base+.618,.061),1.846,1.941,2)
		var a := pos(f,0.,0.,.151)
		doors(pos(a,0.,.738,.029),1.759,2.411,2,BASE)
		flight(a,3.83,1.3,5,.148,Color("998e84"))
		part(a,Vector3(0.,3.181,.857),4.416,.447,1.916,COCOA,"metal")
		for s: float in [-1.,1.]:
			part(a,Vector3(s*1.716,.739,1.429),.358,2.54,.376,MORTAR,"stone")
			part(a,Vector3(s*1.336,1.934,.113),.444,.301,.064,SERVICE,"enamel")
	else:
		simple(f,w,maxi(1,roundi(w/3.755)))


func medical(f: Transform3D,w: float,side: int) -> void:
	var red := Color("99514a")
	var ivory := Color("d3c8b0")
	var blue := Color("476f86")
	plane(pos(f,0.,base+storey,.016),w,height-storey-base,red,"cassette")
	part(f,Vector3(0.,base+storey-.093,.063),w+.095,.117,.211,CREAM)
	if side!=0:
		simple(f,w,maxi(2,roundi(w/3.5)))
		pipes(f,w)
		return

	var a := pos(f,0.,0.,.078)
	for s: float in [-1.,1.]:
		for i in 2:
			var x := s*(4.092+i*2.761)
			for k in 2:window(pos(a,x,base+.623+k*storey,.021),1.671,1.967,2)
		part(a,Vector3(s*2.992,base,.233),.526,height-base+.227,.668,red,"cassette")
	# Upper storey is a curved central parapet with a porthole.
	var r := 2.71
	part(a,Vector3(0.,base+storey,.198),2.*r,storey+.514,.872,ivory,"cassette")
	for j in 17:
		var x := (j-8)*.319
		part(a,Vector3(x,height+.142,.174),.325,.211+.473*(1.-x*x/(r*r)),.967,red,"cassette")
	part(a,Vector3(0.,height+.021,.686),1.25,.592,.092,CREAM,"enamel")
	var mid := a*Vector3(0.,height-2.117,.701)
	rod(mid,mid+a.basis.z*.078,1.085,Color("3c5664"),"steel",26)
	ring(mid+a.basis.z*.081,a.basis.z,1.169,.126,red,"cassette",28,7)
	ring(mid+a.basis.z*.098,a.basis.z,1.027,.049,WHITE,"enamel",28,6)
	part(a,Vector3(0.,height-3.171,.811),.068,2.082,.071,WHITE,"enamel")
	part(a,Vector3(0.,height-2.101,.822),2.074,.071,.071,WHITE,"enamel")

	var step := pos(a,.264,0.,.163)
	doors(pos(step,0.,.856,.021),2.274,2.607,2,CREAM,.45)
	flight(step,3.588,1.303,6,.143,Color("968f86"),false)
	ramp(pos(step,-2.496,0.,1.118),1.358,5.127,.858)
	for s: float in [-1.,1.]:
		part(a,Vector3(s*3.165,.028,1.638),.404,3.657,.462,ivory,"cassette")
		part(a,Vector3(s*3.165,.0,1.627),.523,.76,.542,MORTAR,"stone")
		part(a,Vector3(s*3.165,.762,1.627),.58,.116,.579,WHITE)
	part(a,Vector3(0.,3.532,1.124),6.945,.212,2.485,Color("376079"),"metal")
	part(a,Vector3(0.,3.541,2.318),7.163,.742,.163,blue,"enamel")
	inscription(pos(a,.31,3.984,2.427),"профмед и ко",4.528,.329,WHITE)
	letters("ЦЕНТР СОВРЕМЕННОЙ МЕДИЦИНЫ",pos(a,.317,3.704,2.444),4.409,.119,CREAM,.016)
	var logo := a*Vector3(-2.828,3.904,2.451)
	ring(logo,a.basis.z,.262,.03,WHITE,"enamel",17,5)
	part(a,Vector3(-2.828,3.716,2.466),.089,.358,.064,WHITE,"enamel")
	part(a,Vector3(-2.828,3.845,2.468),.334,.083,.061,WHITE,"enamel")
	entry_light(a,0.,3.487,1.52)


func red_bank(f: Transform3D,w: float,side: int) -> void:
	var red := Color("ac5b43")
	for s: float in [-1.,1.]:
		var x := s*(w*.5-.211)
		part(f,Vector3(x,base,.048),.398,height-base-.294,.171,red,"brick")
		for i in 3:
			part(f,Vector3(x,height-2.58+i*.224,.086),.483,.117,.247,red.darkened(.085),"brick")
	part(f,Vector3(0.,height-.559,.068),w+.107,.255,.168,red,"brick")
	if side!=0:
		simple(f,w,maxi(2,roundi(w/3.519)))
		return
	var center := 1.98
	for j: float in [-10.411,-6.978,-3.597,6.411,9.734]:
		for k in floors:
			var y := base+k*storey+.631
			part(f,Vector3(j,y-.069,.012),2.021,2.317,.173,Color("984a38"),"brick")
			window(pos(f,j,y,.092),1.866,2.142,3,1.52)
		for i in 3:
			part(f,Vector3(j,base+storey-.211+i*.186,.051),2.582,.096,.167,red,"brick")
	var a := pos(f,center,0.,.076)
	part(a,Vector3(0.,.447,.146),5.699,height-.368,.363,red,"brick")
	window(pos(a,0.,base+storey+.051,.367),4.847,3.147,5,2.25)
	gable(pos(a,0.,height-.132,-2.914),6.641,3.68,1.217,roof_color,Color("b8baa9"))
	doors(pos(a,0.,.702,.375),3.49,2.971,4,WHITE,.429)
	flight(pos(a,-.52,0.,.423),5.825,1.356,5,.141,ASH,false)
	# Ramp runs laterally, leaving a continuous walk on the outside.
	ramp(pos(a,2.295,0.,1.215,PI*.5),1.47,6.842,.705)
	part(a,Vector3(.013,3.662,.969),5.04,.829,1.742,ALU,"enamel")
	part(a,Vector3(0.,3.686,1.846),5.063,.771,.133,WHITE,"enamel")
	inscription(pos(a,0.,4.072,1.951),"АК БАРС БАНК",4.218,.362,Color("0f6840"))
	part(a,Vector3(2.03,.692,.624),.893,2.949,.316,WHITE,"enamel")
	part(a,Vector3(2.03,1.647,.796),.622,.752,.102,Color("294144"),"enamel")
	letters("БАНКОМАТ",pos(a,2.03,2.993,.794),.791,.137,PORTAL,.024)
	for s: float in [-1.,1.]:
		part(a,Vector3(s*2.69,1.41,.349),.408,1.341,.069,METAL,"enamel")
		part(a,Vector3(s*2.69,1.731,.393),.287,.127,.024,PORTAL,"enamel")
	entry_light(a,0.,3.468,1.331)
	number(pos(f,w*.5-.89,2.934,.186))


func offices(f: Transform3D,w: float,side: int) -> void:
	part(f,Vector3(0.,height-.283,.253),w+.907,.249,.731,Color("d4cbb7"))
	part(f,Vector3(0.,height-.07,.35),w+1.183,.074,.755,ZINC,"metal")
	var n := 9 if side in [0,2] else 4
	for j in n:
		var x := ((j+.5)/n-.5)*(w-1.947)
		for k in range(1,floors):
			var y := base+k*storey+.682
			var tone := ORANGE
			tone.a=.13
			plane(pos(f,x,y-1.333,.027),1.991,1.249,tone,"av_skin")
			part(f,Vector3(x,y-.728,.054),2.106,.094,.133,WHITE,"paint")
			window(pos(f,x,y,.086),1.947,1.893,2,1.436)
		if side==0 and (absf(x+5.28)<2.53 or absf(x-6.6)<1.717):continue
		window(pos(f,x,.893,.054),1.932,1.958,2,1.618)
	pipes(f,w,.47)
	if side!=0:return
	for x: float in [.653,6.211,10.478]:
		t.blocks.add(4,pos(f,x,4.573,.234))
	var a := pos(f,-5.28,0.,.139)
	part(a,Vector3(0.,-.331,.736),3.93,3.544,1.668,WHITE,"av_skin")
	rect(pos(a,0.,0.,.741),3.959,1.677)
	doors(pos(a,0.,.367,1.601),2.466,2.514,2,WHITE,.866)
	flight(pos(a,0.,0.,1.653),3.245,.677,3,.127,GRIT,false)
	gable(pos(a,0.,3.231,.0),4.821,2.216,.898,Color("a84d41"),WHITE)
	entry_light(a,0.,3.084,1.746)
	# Plain brown door between piers of red brick (pan:av_lab).
	part(f,Vector3(6.6,-.2,.09),3.06,3.32,.16,ORANGE,"brickw")
	part(f,Vector3(6.6,.05,.13),1.9,2.45,.14,Color("5f3a30"),"steel_wall")
	part(f,Vector3(6.6,3.12,.4),3.3,.1,.86,Color("7b5a4c"),"metal")
	for i in 2:
		part(f,Vector3(10.211,3.069+i*.127,.239),1.675,.127,.145,Color("3474a5"),"enamel")
	number(pos(f,w*.5-1.21,2.9,.125),true)


func garage(f: Transform3D,w: float,side: int) -> void:
	if side in [1,3]:
		pipes(f,w)
		return
	for x: float in [-18.,-7.,6.,17.]:
		if side==0:
			var g := pos(f,x,.0,.046)
			part(g,Vector3.ZERO,4.678,4.36,.16,SLATE,"metal")
			part(g,Vector3(0.,.139,.123),4.361,4.105,.195,Color("86837e"),"av_skin")
			for s: float in [-1.,1.]:
				part(g,Vector3(s*2.164,.0,.193),.133,4.352,.098,ALU,"steel")
			part(g,Vector3(0.,4.303,.196),4.761,.246,.619,COCOA,"metal")
		else:
			window(pos(f,x,2.179,.053),3.455,1.614,4,1.116,ALU)
