extends "res://game/commercial.gd"
## Pismyanka passenger building. Viewed from the town the larger gable
## is on the right, and from the platform it is on the left.
const MILK:=Color("ede6d9")
const TRIM:=Color("eae1ca")
const ASPEN:=Color("82aa3c")
const SEPIA:=Color("452b25")
const ROOF:=Color("6e514d")
const GREEN:=Color("43644a")
const IRON:=Color("313c39")
const BRASS_RAIL:=Color("a7a69d")
const TERRACE:=Color("bb8d71")
const WEST:= -5.15
const WIDTH:=19.7136
const DEPTH:=12.0814

func build() -> void:
	materials(231141024)
	var f:=Transform3D(Basis(U,-.2034),Vector3(70.5648,73.377,3904.01))
	part(f,Vector3(0,-1.691,0),WIDTH,6.787,DEPTH,MILK,"plaster")
	part(f,Vector3(0,-1.683,0),WIDTH+.187,2.127,DEPTH+.187,SEPIA,"stone")
	for side:int in [-1,1]:
		var m:=pos(f,0,0,side*(DEPTH*.5+.018),0. if side==1 else PI)
		var center:=pos(m,WEST*side,0,.686)
		part(center,Vector3(0,-.013,-.471),8.529,5.107,.931,MILK,"plaster")
		part(center,Vector3(0,-.497,-.422),8.646,.937,1.016,SEPIA,"stone")
		rect(pos(center,0,0,-.353),8.57,.731)
		feature(center,side<0)
		for j in 2:
			var pane_frame:=pos(m,(1.981+4.282*j)*side,.877,.02)
			window(pane_frame,1.538,2.58,2,1.723,COCOA,1.)
			part(pane_frame,Vector3(0,-.071,.053),1.847,.11,.345,TRIM,"stone")
			for s:int in [-1,1]:
				part(pane_frame,Vector3(s*.864,-.104,.068),.139,2.827,.136,CHALK,"plaster")
			part(pane_frame,Vector3(0,2.647,.071),1.887,.165,.161,CHALK,"plaster")
		part(m,Vector3(4.576*side,4.817,.085),10.818,.15,.251,SEPIA,"wood")
		part(m,Vector3(4.576*side,4.972,.122),10.863,.108,.332,TRIM,"plaster")
		# The lower cross-wing has its own gable facing the entrance gallery.
		var end:=pos(f,(WIDTH*.5+.014)*side,0,0,side*PI*.5)
		gable(end,DEPTH,5.095,3.388)
		if side<0:
			doors(pos(end,0,.086,.093),3.181,3.379,4,SLATE,.51,2.36)
			for s:int in [-1,1]:window(pos(end,s*3.661,.69,.072),1.395,2.674,2,1.85,COCOA)
			oculus(pos(end,0,6.197,.06))
		else:
			for u in [-3.697,.0,3.697]:window(pos(end,u,.896,.062),1.571,2.594,2,1.72,COCOA)
	roof(pos(f,0,0,0,PI*.5),DEPTH*.5+.414,WIDTH+.785,8.483,3.586)
	roof(pos(f,WEST,0,0),4.699,DEPTH+2.238,11.027,6.244)
	porch(pos(f,-WIDTH*.5,0,0,-.5*PI))
	forecourt(f)
	platform(f)
	footbridge(f)

func roof(f:Transform3D,half:float,depth:float,ridge:float,drop:float) -> void:
	var angle:=atan2(drop,half)
	var w:=Vector2(drop,half).length()
	for s:int in [-1,1]:
		var side:=f*Transform3D(Basis(B,-s*angle),Vector3(s*half*.5,ridge-drop*.5,0))
		part(side,Vector3(0,-.097,0),w+.066,.167,depth,ROOF,"metal")
		for end:int in [-1,1]:
			part(side,Vector3(0,-.16,end*depth*.5),w+.083,.27,.112,SEPIA,"wood")
			part(side,Vector3(0,-.133,end*(depth*.5+.065)),w+.088,.142,.037,TRIM,"wood")
		for j in int(depth/.47):
			part(side,Vector3(0,.067,-depth*.5+.27+j*.47),w,.023,.024,SEPIA,"steel")
		part(f,Vector3(s*half,ridge-drop-.124,0),.14,.161,depth+.13,SEPIA,"enamel")
	rod(f*Vector3(0,ridge,-depth*.5),f*Vector3(0,ridge,depth*.5),.117,SEPIA,"enamel",9)

func gable(f:Transform3D,w:float,y:float,h:float) -> void:
	var a:=f*Vector3(-w*.5,y,0)
	var b:=f*Vector3(w*.5,y,0)
	var top:=f*Vector3(0,y+h,0)
	t.quad("plaster",a,b,top,top,MILK,Rect2(0,0,w,h))

func oculus(f:Transform3D) -> void:
	rod(f.origin,f.origin+f.basis.z*.078,.546,SLATE,"enamel",30)
	ring(f.origin+f.basis.z*.094,f.basis.z,.548,.067,CHALK,"plaster",36)
	for r in [.0,.5*PI]:
		var bar:=f*Transform3D(Basis(B,r),Vector3.ZERO)
		part(bar,Vector3(0,-.497,.123),.039,.997,.052,IRON,"steel")

func feature(f:Transform3D,city:bool) -> void:
	part(f,Vector3(0,4.786,-.059),8.424,.313,.209,MILK,"plaster")
	gable(pos(f,0,0,.046),8.518,5.09,5.937)
	# Semi-circular fanlight and the dark decorative grille in front of it.
	var fan:=pos(f,0,2.721,.105)
	var n:=fan.basis.z
	rod(fan.origin,fan.origin+n*.061,1.303,IRON,"enamel",36)
	pane(pos(f,0,.568,.159),2.612,2.177,0.,1.)
	for s:int in [-1,1]:
		part(f,Vector3(s*1.396,.46,.164),.187,2.314,.182,TRIM,"plaster")
		part(f,Vector3(s*1.399,2.635,.171),.394,.196,.323,CHALK,"plaster")
	part(f,Vector3(0,.439,.217),3.123,.164,.384,SEPIA,"stone")
	for x in 9:
		var u:float=(x-4)*.293
		var h:=sqrt(maxf(.0,1.272*1.272-u*u))
		part(f,Vector3(u,.563,.222),.037,h+2.154,.044,DARK,"steel")
	for y in [.698,1.404,2.697]:
		part(f,Vector3(0,y,.229),2.569,.041,.046,IRON,"steel")
	for j in 7:
		var a:float=PI*j/6.
		rod(fan.origin+n*.147,fan*Vector3(cos(a)*1.287,sin(a)*1.287,.138),.019,SEPIA,"steel",7)
	for j in 12:
		var p:=fan*Vector3(cos((j+.5)*PI/12.)*1.11,sin((j+.5)*PI/12.)*1.11,.144)
		ring(p,n,.138,.016,GREEN,"enamel",9,5)
	for h in [1.01,1.711,2.243]:
		for i in 4:
			ring(f*Vector3((i-1.5)*.586,h,.245),n,.236,.026,GREEN,"enamel",14)
	for k in 3:
		var arc:=PackedVector3Array()
		for j in 37:
			var a:=PI*j/36.
			var r:=1.29+k*.153
			arc.append(fan*Vector3(r*cos(a),r*sin(a),.081))
		pipe(arc,.108 if k==1 else .071,TRIM if k==1 else CHALK,"plaster",8)
	if city:
		for side:int in [-1,1]:
			var flag:=pos(f,side*1.293,6.445,.171)
			var hues:=[Color("b4413c"),Color("3962a2"),CHALK] if side<0 else [Color("c44134"),CHALK,Color("247442")]
			for i in 3:
				var h:float=[.273,.071,.273][i] if side==1 else .205
				var y:float=[.0,.273,.344][i] if side==1 else i*.205
				part(flag,Vector3(0,y,.036),1.216,h,.051,hues[i],"enamel")
	else:oculus(pos(f,0,6.843,.131))
	var word:="ВОКЗАЛ" if city else "ПИСЬМЯНКА"
	for j in word.length():
		var a:float=(j-float(word.length()-1)*.5)*(.254 if city else .187)
		var label:=f*Transform3D(Basis(B,-a),Vector3(sin(a)*3.231,2.31+cos(a)*3.231,.191))
		letters(word[j],label,.631 if city else .474,.826 if city else .648,ASPEN,.112)
	entry_light(f,.0,4.646,.334)

func porch(f:Transform3D) -> void:
	# Two bays of dark glazing. The canopy covers both the entrance
	# to the hall and the through route to the platform.
	var room:=pos(f,0,0,1.774)
	part(room,Vector3(0,.036,0),5.998,3.555,3.284,SLATE,"enamel")
	rect(room,6.,3.318)
	for side:int in [-1,1]:
		var entry:=pos(room,side*3.018,0,0,side*PI*.5)
		doors(pos(entry,0,.137,.051),2.933,3.276,4,IRON,.129,2.533)
		for j in 3:
			var m:=pos(f,side*3.676,0,1.326+j*3.196)
			rod(m.origin-U*.264,m.origin+U*3.823,.087,IRON,"steel",10)
			rod(m.origin-U*.089,m.origin+U*.478,.161,SEPIA,"enamel",10,.108)
			rod(m.origin+U*3.087,m*Vector3(-side*.799,3.803,0),.043,BRASS_RAIL,"steel",8)
			obstacle(m.origin,.123,7)
		part(f,Vector3(side*3.678,3.709,4.479),.116,.153,9.186,IRON,"steel")
		var wing:=pos(f,side*1.989,4.556,4.427)*Transform3D(Basis(B,-side*.314),Vector3.ZERO)
		part(wing,Vector3(0,-.116,0),4.328,.115,9.377,Color("897769"),"metal")
		for end in [-.12,9.104]:
			var p:=f*Vector3(side*4.038,3.856,end)
			var q:=f*Vector3(0,5.17,end)
			rod(p,q,.065,TRIM,"enamel",10)
			rod(p,f*Vector3(0,3.81,end),.06,TRIM,"enamel",10)
			for i in 11:
				var a:Vector3=p.lerp(q,(i+.5)/11.)
				rod(a,Vector3(a.x,p.y-.047,a.z),.018,TRIM,"enamel",6)
				if i>1:
					ring(f*Vector3(side*(4.03-(i+.55)*.368),3.984,end),
						f.basis.z,.138,.018,TRIM,"enamel",12,5)
	window(pos(room,0,.275,1.689),5.77,3.113,6,2.174,IRON)
	part(f,Vector3(0,4.353,6.293),.277,.073,3.575,CHALK,"lamp")
	t.small_lamp(f*Vector3(0,3.216,6.158),.319)

func railing(a:Vector3,b:Vector3,h:float,span:=1.736,wire:=false,upper:=false) -> void:
	var v:=b-a
	var n:=ceili(v.length()/span)
	for j in n+1:
		var p:=a+v*float(j)/n
		rod(p-U*.217,p+U*h,.034,IRON,"steel",7)
	for z in [.196,.518,h]:rod(a+U*z,b+U*z,.028 if z<h else .041,BRASS_RAIL,"steel",7)
	if wire:
		var n2:=n*6
		for j in n2:
			var p:=a+v*((float(j)+.5)/n2)
			rod(p+U*.18,p+U*(h-.013),.015,IRON,"steel",5)
	if upper:
		for j in n:
			var start:=a.lerp(b,float(j)/n)
			var stop:=a.lerp(b,float(j+1)/n)
			t.rail(Town.v2(start),Town.v2(stop),minf(start.y,stop.y)-2.866)
	else:t.rail(Town.v2(a),Town.v2(b))

func platform(f:Transform3D) -> void:
	var fore:=pos(f,0,0,10.899)
	part(fore,Vector3(0,-1.074,0),25.18,1.073,10.934,TERRACE,"stone")
	t.add_deck(fore,25.17,10.93,f.origin.y)
	for j in 36:
		part(fore,Vector3((j-17.5)*.696,-.006,0),.284,.013,10.922,Color("d9b795"),"stone")
	for i in 8:
		var m:=pos(f,0,-.108*i,16.58+i*.44)
		part(m,Vector3(0,-1.048,0),6.718,1.048,.458,Color("98766a"),"stone")
		part(m,Vector3(0,-.073,.04),6.748,.074,.422,TRIM,"stone")
		t.add_deck(m,6.717,.47,m.origin.y)
	for s:int in [-1,1]:
		railing(f*Vector3(s*3.29,0,16.38),f*Vector3(s*3.29,-.833,20.348),1.028)
		railing(f*Vector3(s*3.71,0,16.21),f*Vector3(s*12.459,0,16.21),.961,1.37,true)
		var m:=pos(f,s*10.,0,13.486)
		rod(m.origin,m.origin+U*3.76,.079,IRON,"enamel",10,.055)
		rod(m.origin,m.origin+U*.584,.169,IRON,"enamel",11,.086)
		for x in [-.488,.0,.488]:
			var lamp:=pos(m,x,3.3 if x else 3.91,0)
			rod(m.origin+U*2.85,lamp.origin,.046,IRON,"steel",7)
			rod(lamp.origin,lamp.origin+U*.495,.185,CHALK,"lamp",6,.227)
			rod(lamp.origin+U*.495,lamp.origin+U*.712,.277,IRON,"enamel",6,.067)
		t.small_lamp(m.origin+U*3.63,.346)
		obstacle(m.origin,.159)
	# Raised low platform, tactile band and edge set back from the nearest rail.
	var platform:=pos(f,-3.1,-.731,26.675)
	part(platform,Vector3(0,-1.477,0),114.,1.476,5.327,Color("a99d8e"),"stone")
	part(platform,Vector3(0,-.017,2.231),114.,.032,.237,Color("efc960"),"paint")
	t.add_deck(platform,114.,5.327,platform.origin.y)
	for i in 8:
		var x:float=-54.+i*14.234
		if absf(x)<8. or absf(x-31.4)<7.:continue
		var m:=pos(platform,x,0,-1.53)
		t.d.benches.append({"name":"","x":m.origin.x,"z":m.origin.z,"dx":f.basis.z.x,"dz":f.basis.z.z,"view":0})
	for side:int in [-1,1]:
		var m:=pos(platform,side*46.,0,-1.775)
		for x in [-2.121,2.121]:
			rod(m*Vector3(x,-.1,0),m*Vector3(x,3.344,0),.054,IRON,"enamel")
			obstacle(m*Vector3(x,.0,0),.071)
		part(m,U*2.582,4.811,.737,.127,Color("304d74"),"enamel")
		for p in [0.,PI]:letters("ПИСЬМЯНКА",pos(m,0,2.941,0,p).translated_local(B*.088),4.16,.386,CHALK,.021)

func footbridge(f:Transform3D) -> void:
	var base:=pos(f,31.43,0,0)
	const TOP:=79.477
	const START:=18.81
	const END:=83.722
	var deck:=pos(base,0,TOP-f.origin.y,(START+END)*.5)
	part(deck,Vector3(0,-.346,0),3.023,.346,END-START,Color("967264"),"stone")
	t.add_deck(deck,3.024,END-START+.03,TOP,true)
	for side:int in [-1,1]:
		var near:=base*Vector3(side*1.446,TOP-f.origin.y,START)
		var far:=base*Vector3(side*1.446,TOP-f.origin.y,END)
		railing(near,far,1.298,2.162,true,true)
		part(deck,Vector3(side*1.393,-.962,0),.239,.932,END-START,COCOA,"metal")
		for end in [0,1]:
			var origin:=far if end else near
			var step_vector:=base.basis.z*(1. if end else -1.)*.352
			var count:=48 if end else 43
			var q:=origin+step_vector*count
			var dy:=(TOP-t.world.ground(q.x,q.z))/count
			railing(origin,q-U*(count*dy),1.199,1.765,true,true)
			if side==1:continue
			for i in count:
				var m:=Transform3D(base.basis,origin+base.basis.x*1.446+step_vector*(i+.5)-U*dy*i)
				part(m,Vector3(0,-.234,0),3.021,.239,.361,Color("b1a99e"),"stone")
				part(m,Vector3(0,-.476,0),3.035,.242,.368,COCOA,"metal")
				t.add_deck(m,3.021,.366,m.origin.y+.005,true)
	for z in [10.,19.32,26.21,56.48,69.21,82.64,91.527]:
		var p:=pos(base,0,0,z)
		var bottom:=t.world.ground(p.origin.x,p.origin.z)
		var rise:float=TOP-bottom-1.-maxf(maxf(START-z,z-END),0.)*.426
		p.origin.y=bottom
		part(p,Vector3(0,-.51,0),1.729,rise+.512,1.039,GRANITE,"stone")
		part(p,Vector3(0,rise-.141,0),3.033,.773,1.315,Color("9b9288"),"stone")

func forecourt(f:Transform3D) -> void:
	var shrubs:=[]
	var roses:=[]
	# The small bed and paired globe lights keep the turn-around clear.
	for x in [-5.236,-.09,4.637,8.361]:
		var m:=pos(f,x,0,-8.015)
		m.origin.y=t.world.ground(m.origin.x,m.origin.z)
		var count:=6 if x<5 else 3
		var width:=count*.625
		part(m,Vector3(0,-.311,0),width,.547,1.283,Color("968077"),"stone")
		part(m,Vector3(0,.229,0),width-.173,.022,1.064,SEPIA,"plaster")
		rect(m,width,1.256)
		for j in count:
			var u:float=(float(j)+.5-.5*count)*.625
			shrubs.append(pos(m,u,.211,.157).scaled_local(Vector3(.707,.453,.699)))
			for k in 4:
				roses.append(pos(m,u+dice.randf_range(-.21,.21),dice.randf_range(.436,.617),
					dice.randf_range(-.444,.0)).scaled_local(Vector3.ONE*dice.randf_range(.697,1.172)))
	t.many(t.hedge,shrubs,[],186.)
	t.many(t.shape(bloom),roses,[],70.)
	for x in [-17.2,12.971]:
		var pos1:=pos(f,x,0,-7.41)
		for j in 3:
			var m:=pos(pos1,(j-1)*1.57,0,0)
			rod(m.origin-U*.294,m.origin+U*.786,.061,IRON,"steel")
			rod(m.origin+U*.568,m.origin+U*.711,.071,BRASS,"steel")
			ball(m.origin+U*.783,Vector3.ONE*.083,IRON,"enamel",9)
			obstacle(m.origin,.093,7)

func bloom() -> void:
	for i in 5:
		var a:=i*TAU/5.
		var p:=Vector3(.048*cos(a),0,.048*sin(a))
		ball(p,Vector3(.043,.029,.041),Color("bf4d41"),"enamel",6)
	ball(U*.015,Vector3.ONE*.031,HONEY,"enamel",6)
