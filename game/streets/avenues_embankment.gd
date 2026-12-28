extends "res://game/streets/avenues_base.gd"
## Naberezhnaya 18, 20/20A and 22. The two sides of the eastern court,
## the metal roof and the small corner turret are separate structures.

const OCHRE := Color("ceac5a")
const SKY := Color("397ab2")
const COBALT := Color("254999")
const GREY := Color("8c939b")
const SNOW := Color("dedfda")
const TEAL := Color("29584e")
const LIMESTONE := Color("b18b67")
const STEM := Color("713c2c")
const SOFFIT := Color("d0cfc4")
const Hipped = preload("res://game/streets/belinskogo_base.gd")


func design() -> void:
	finish="plaster"
	match site:
		"N18":
			base=1.049
			storey=3.186
			wall_color=Color("dfded8")
			plinth=Color("737d88")
		"N20":
			base=.741
			storey=3.143
			wall_color=Color("d8d0b9")
			plinth=Color("968877")
		"N22":
			base=.697
			storey=2.977
			wall_color=Color("ebcc72")
			plinth=Color("a7a493")


func elevation(f: Transform3D,w: float,side: int,_stairs: Array,primary: bool) -> void:
	if site=="N20":
		if side==0 and primary:
			var r: Array=house.rect
			rental(Transform3D(Basis(U,-r[4]),Vector3(r[0],house.y,r[1])))
		return
	masonry(f,w)
	if site=="N18":gable_office(f,w,side)
	else:yellow_block(f,w,side,_stairs)


func cap() -> void:
	if site=="N20" or t.restoring:return
	var r: Array=house.rect
	var f := Transform3D(Basis(U,-r[4]),Vector3(r[0],house.y+height,r[1]))
	if site=="N22":
		Hipped.new(t,range_end).shed_roof(f,r[2]+1.184,r[3]+1.307,2.733,roof_color)
		for s: float in [-1.,1.]:vent(pos(f,s*7.52,.608,-4.43),.659,.727)
	else:
		Hipped.new(t,range_end).shed_roof(f,r[2]+.956,r[3]+1.217,3.575,roof_color)
		vent(pos(f,-3.93,.936,-5.671),.904,.859)


func gable_office(f: Transform3D,w: float,side: int) -> void:
	for s: float in [-1.,1.]:
		part(f,Vector3(s*(w*.5-.686),base,.012),1.473,height-base-.14,.063,GREY,"plaster")
	if side==0:
		# The central gable and both ramps face the service court.
		# Looking from Druzhby Narodov only the hip and grey corners show.
		for s: float in [-1.,1.]:
			var x := 7.081*s
			t.blocks.room(pos(f,x,2.186,.071),1.941,1.432)
			t.blocks.room(pos(f,x,5.271,.071),1.941,1.452)
			part(f,Vector3(s*5.161,base,.31),.572,height-base,.746,GREY,"plaster")
		part(f,Vector3(0.,-.35,.291),10.074,height+.37,.633,wall_color,"plaster")
		part(f,Vector3(0.,-.37,.341),10.18,1.411,.727,plinth,"stone")
		rect(pos(f,0.,0.,.26),10.14,.718)
		var focus := pos(f,.0,0.,.628)
		for x: float in [-3.187,.0,3.187]:t.blocks.room(pos(focus,x,5.21,.087),1.813,1.483)
		gable(pos(f,.0,height-.032,-6.037),11.354,7.267,3.139,roof_color,wall_color)
		for s: float in [-1.,1.]:
			var strip := pos(f,s*2.821,height+1.519,1.257)
			strip.basis=strip.basis*Basis(B,-s*.506)
			part(strip,Vector3(0.,-.134,.0),6.576,.174,.159,roof_color,"enamel")
		flight(focus,4.323,1.419,7,.149,Color("79858a"),false)
		doors(pos(focus,.0,1.044,.092),2.397,2.682,2,Color("7e8282"),.193,2.154)
		for s: float in [-1.,1.]:
			var x := s*1.951
			part(focus,Vector3(x,1.014,1.491),.092,2.913,.094,GREY,"steel")
			obstacle(focus*Vector3(x,.0,1.491),.069,7)
			ramp(pos(focus,s*2.162,.0,.942,s*PI*.5),1.465,5.836,1.044)
			# Blue side faces are visible from the roundabout and store.
			var a := focus*Vector3(x,-.3,1.686)
			var b := focus*Vector3(s*8.,-.3,1.686)
			var c := b+U*.316
			var d := a+U*1.327
			if s>0.:t.quad("stone",a,b,c,d,COBALT,Rect2(0.,0.,5.73,1.348))
			else:t.quad("stone",b,a,d,c,COBALT,Rect2(0.,0.,5.73,1.348))
			var p := focus*Vector3(s*1.974,1.037,1.595)
			var q := focus*Vector3(s*1.974,.111,3.611)
			t.rail(Town.v2(p),Town.v2(q))
			for y: float in [.187,.441,.712,.952]:rod(p+U*y,q+U*y,.026,COBALT,"enamel",7)
			for i in 4:
				var station := p.lerp(q,i/3.)
				rod(station,station+U*.962,.028,COBALT,"enamel",7)
		part(focus,Vector3(0.,3.829,.947),4.487,.162,2.016,GREY,"stone")
		part(focus,Vector3(0.,3.988,.919),4.652,.071,2.153,roof_color,"metal")
		entry_light(focus,.0,3.753,.712)
		number(pos(focus,2.547,2.914,.091))
		return
	for k in 2:
		var y := 2.118+k*3.093
		if side==3:
			for x: float in [-3.793,1.544]:
				t.blocks.room(pos(f,x,y,.054),1.791,1.384)
				if x<0.:ac(pos(f,x+1.536,y-.052,.248))
		else:
			var n := 4 if side==2 else 3
			for i in n:
				var x := (i-.5*(n-1))*(w-2.651)/n
				t.blocks.room(pos(f,x,y,.061),1.377,1.411)
	pipes(f,w,.287)


func yellow_block(f: Transform3D,w: float,side: int,stairs: Array) -> void:
	if side in [1,3]:
		for x: float in [-2.734,1.756]:
			for k in 2:t.blocks.room(pos(f,x,1.534+k*storey,.064),1.276,1.438)
		return
	if side==2:
		# Two northern entrances are separated by the gap between the
		# access paths in the Sportivnaya 2 survey.
		for x: float in [-11.87,-9.87,-5.19,-2.62,2.61,5.08,10.03,12.13]:
			for k in 2:t.blocks.room(pos(f,x,1.547+k*storey,.061),1.397,1.476)
		for x: float in (stairs if stairs.size()==2 else [-7.51,7.71]):
			var q := pos(f,x,.0,.032)
			flight(q,2.183,.873,4,.167,ASH,false)
			doors(pos(q,.0,.668,.089),1.374,2.319,2,Color("486680"),.543,2.077)
			var hood := pos(q,.0,3.251,.786)
			hood.basis=hood.basis*Basis(R,.113)
			part(hood,Vector3.ZERO,2.491,.122,1.691,COBALT,"metal")
			for s: float in [-1.,1.]:
				var br := pos(q,s*1.026,.0,.052)
				rod(br*Vector3(.0,2.658,.016),br*Vector3(.0,3.103,1.262),.03,TEAL,"steel",7)
			t.blocks.room(pos(q,.0,4.23,.063),1.533,1.613)
			part(q,Vector3(.0,3.087,.644),.387,.063,.151,SNOW,"lamp")
			t.small_lamp(q*Vector3(.0,3.007,.686),.133)
		number(pos(f,9.041,2.864,.116))
		return
	for x: float in [-12.22,-9.41,-6.535,-3.662,-.788,2.086,4.96,7.83,10.706]:
		t.blocks.room(pos(f,x,1.531,.067),1.312,1.451)
		if x==-3.662:continue
		t.blocks.room(pos(f,x,4.513,.071),1.364,1.482)
	for x: float in [-7.621,-3.178,.886,9.548]:
		var full := x==-3.178
		var b := pos(f,x,base+storey,.0)
		var span := 3.566 if full else 2.127
		var paint := Color(COBALT if full else SKY,.53)
		part(b,Vector3(.0,-.139,.601),span+.153,.157,1.297,ASH,"stone")
		part(b,Vector3(.0,.0,1.194),span,1.113,.092,paint,"av_skin")
		part(b,Vector3(.0,1.116,1.234),span+.068,.051,.116,SNOW,"enamel")
		for s: float in [-1.,1.]:
			part(b,Vector3(.5*s*(span-.057),.0,.584),.063,1.086,1.211,paint,"av_skin")
			if full:
				window(pos(b,.5*s*span,1.157,.596,s*PI*.5),1.111,1.694,1)
			else:
				part(b,Vector3(.5*s*span,1.084,.59),.095,.073,1.22,SKY,"enamel")
		if full:
			window(pos(b,.0,1.16,1.187),span,1.693,4,.0,SNOW,.227)
			part(b,Vector3(.0,2.912,.667),span+.223,.102,1.473,roof_color,"metal")
		else:
			doors(pos(b,-.381,.015,.075),.823,2.367,1,WHITE,.653,2.246)
	pipes(f,w,.332)
	verge_fence(f,w)


func verge_fence(f: Transform3D,w: float) -> void:
	var paint := Color("647583")
	var last := Vector3.ZERO
	for i in 13:
		var q := pos(f,(i-6.)*(w+.7)/12.,0.,3.096)
		q.origin.y=t.world.ground(q.origin.x,q.origin.z)
		var p := q.origin
		part(q,-U*.284,.227,1.869,.246,Color("96a1a5"),"stone")
		part(q,U*1.572,.286,.088,.317,SOFFIT,"stone")
		if i>0:
			t.rail(Town.v2(last),Town.v2(p))
			for y: float in [.086,1.346,1.481]:rod(last+U*y,p+U*y,.033,paint,"enamel",6)
			for j in range(1,11):
				var mid := last.lerp(p,j/11.)
				part(Transform3D(q.basis,mid),U*.077,.026,1.441,.034,paint,"enamel")
		last=p


func rental(f: Transform3D) -> void:
	# Two roof ridges inside one L-shaped polygon. The eastern warehouse
	# steps back six metres behind the shopfront. The return remains open.
	var rear := pos(f,4.294,0.,-3.103)
	var kiosk := pos(f,-12.742,0.,5.437)
	part(rear,-U*1.217,25.486,2.025,14.492,plinth,"stone")
	part(rear,U*.796,25.473,3.376,14.478,wall_color,"brickw")
	part(f,Vector3(-5.078,-.65,7.199),6.296,1.173,6.237,plinth,"stone")
	part(f,Vector3(-5.078,.499,7.199),6.317,3.513,6.251,wall_color,"plaster")
	part(kiosk,-U*1.011,8.634,1.58,9.79,SNOW,"stone")
	part(kiosk,U*.54,8.633,3.618,9.79,LIMESTONE,"brickw")
	var builder := Hipped.new(t,range_end)
	builder.shed_roof(pos(rear,0.,4.217,0.),26.591,16.042,2.817,roof_color)
	builder.shed_roof(pos(f,-5.073,4.045,6.881),7.461,8.942,1.825,TEAL)
	builder.shed_roof(pos(kiosk,0.,4.18,-.147),9.62,10.278,1.042,TEAL)
	var frontage := pos(f,.0,.0,10.345)
	var back := pos(f,.0,.0,4.154)
	for x: float in [1.052,4.14,7.236,10.32,13.4,15.954]:
		window(pos(back,x,1.763,.082),1.661,1.534,2,1.181)
	for y in [1.28,1.405]:part(back,Vector3(7.561,y,.067),18.964,.066,.213,LIMESTONE,"stone")
	var right := pos(f,17.056,.0,-3.072,PI*.5)
	for x: float in [-5.064,-2.496,.047,2.672,5.344]:
		window(pos(right,x,1.737,.046),1.492,1.58,2,1.16)
	var outer := pos(f,4.291,.0,-10.354,PI)
	for x: float in [-10.437,-7.015,-3.53,3.53,7.015,10.437]:
		window(pos(outer,x,1.438,.067),1.942,1.714,3,1.228)
	doors(pos(outer,.0,.089,.056),2.466,2.743,2,TEAL,1.128,2.213)
	part(back,Vector3(7.643,4.071,.388),19.818,.153,.954,TEAL,"metal")
	part(frontage,Vector3(-8.955,3.723,.551),16.757,.175,1.57,TEAL,"metal")
	part(frontage,Vector3(-9.037,3.647,.617),16.708,.074,1.652,SNOW,"enamel")
	for x: float in [-7.624,-2.06]:
		var p := frontage*Vector3(x,-.256,1.192)
		rod(p,p+U*3.939,.091,COCOA,"enamel",8)
		obstacle(p,.119,7)
	var entry := pos(frontage,-3.783,.0,.032)
	flight(entry,2.179,.796,5,.157,Color("947564"))
	doors(pos(entry,.0,.786,.054),1.657,2.348,2,TEAL,.546,2.114)
	entry_light(entry,.0,3.518,.493)
	number(pos(entry,-1.691,2.727,.063))
	var face := pos(frontage,-12.569,.0,.005)
	for x: float in [-2.014,.0,2.014]:
		window(pos(face,x,.796,.068),1.675,2.485,2,1.907,COCOA,.0)
		part(face,Vector3(x,.646,.247),1.801,.163,.464,LIMESTONE,"stone")
		part(face,Vector3(x,.831,.219),1.631,.667,.027,Color("9c8d55"),"enamel")
		for i in 4:
			part(face,Vector3(x,.953+i*.113,.242),1.297-.174*(i%2),.034,.052,Color("c7b785"))
	for x: float in [-3.033,-1.011,1.011,3.033]:
		part(face,Vector3(x,.477,.161),.249,3.216,.384,Color("78533d"),"brickw")
		part(face,Vector3(x,3.459,.188),.368,.193,.417,COCOA,"stone")
	# Glazed transom under the shallow arch, between unequal metal caps.
	plane(pos(face,0.,3.903,.031),6.683,1.131,COCOA,"brickw")
	window(pos(face,.0,4.672,.063),3.37,.924,3,.0,TEAL,.0)
	var centre := pos(face,.0,5.023,.031)
	for i in 12:
		var a := PI*i/12.
		var b := PI*(i+1)/12.
		var p := centre*Vector3(2.053*cos(a),1.034*sin(a),.0)
		var q := centre*Vector3(2.053*cos(b),1.034*sin(b),.0)
		var rearward := f.basis.z*4.039
		t.quad("brickw",centre.origin,p,q,q,LIMESTONE,Rect2(0.,0.,1.02,.52))
		t.quad("metal",q,p,p-rearward,q-rearward,TEAL,Rect2(0.,0.,p.distance_to(q),4.039))
	arch(pos(face,.0,5.023,.117),2.053,1.034,.116,TEAL,"metal")
	part(face,Vector3(.0,3.887,.363),7.676,.891,.484,Color("353030"),"enamel")
	inscription(pos(face,-2.049,4.319,.663),"ARENDA",2.176,.434,Color("e9be49"))
	inscription(pos(face,2.276,4.319,.663),"STROYKA",2.655,.421,Color("e9be49"))
	grinder_mark(pos(face,-.092,4.316,.663))
	turret(pos(frontage,-16.251,.0,-.724),1.344,5.182,2.715)
	turret(pos(frontage,-8.739,.0,-.596),.762,4.858,1.137)
	var wall := pos(f,-17.07,.0,5.35,-PI*.5)
	part(wall,Vector3(.0,.672,.049),8.093,.101,.167,COCOA,"stone")
	site="N20a"
	number(pos(wall,-.712,2.768,.072),true)
	site="N20"


func grinder_mark(f: Transform3D) -> void:
	# A compact silhouette of the rental tool on the dark fascia.
	var tool := pos(f,-.09,.042,.0)
	tool.basis=tool.basis*Basis(B,-.146)
	part(tool,Vector3(.127,-.101,.0),1.477,.237,.073,GREY,"enamel")
	part(tool,Vector3(.451,-.081,.039),.633,.203,.066,SOFFIT,"enamel")
	part(tool,Vector3(-.278,-.287,.014),.113,.284,.063,ZINC,"steel")
	var mid := tool*Vector3(-.497,-.019,.091)
	rod(mid,mid+tool.basis.z*.038,.279,ALU,"steel",15)
	ring(mid+tool.basis.z*.051,tool.basis.z,.252,.024,COCOA,"enamel",16,5)
	rod(mid+tool.basis.z*.041,mid+tool.basis.z*.083,.078,IRON,"steel",9)


func turret(f: Transform3D,r: float,h: float,rise: float) -> void:
	obstacle(f.origin,r,10)
	rod(f.origin-U*.653,f.origin+U*.563,r+.038,SNOW,"stone",12)
	rod(f.origin+U*.56,f.origin+U*h,r,LIMESTONE,"brickw",12)
	for y: float in [.606,h-.314,h-.162]:
		ring(f.origin+U*y,U,r,.066,Color("886048"),"stone",12,5)
	var top := f.origin+U*h
	rod(top-U*.108,top+U*.108,r+.206,Color("30504e"),"metal",12)
	rod(top+U*.108,top+U*rise,r+.131,TEAL,"metal",10,.072)
	for j in 10:
		var angle := j*PI*.2
		var axis := f.basis.x*cos(angle)+f.basis.z*sin(angle)
		rod(top+axis*(r+.108)+U*.111,top+U*rise,.019,Color("47665d"),"enamel",5)
	rod(top+U*rise,top+U*(rise+.736),.035,ZINC,"steel",7)
	ball(top+U*(rise+.066),Vector3.ONE*.083,BRASS,"steel",8)
