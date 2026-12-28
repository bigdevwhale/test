extends "res://game/commercial.gd"
## The Lyzhnaya sports campus. Local Z is the outward normal of each facade.
const SITES := [88291366,88291392,89069071,303905747]
const PEACH := Color("dd906b")
const BLUE := Color("3066ae")
const ROOF := Color("4284cc")
const MINT := Color("5eaf89")
const CRIMSON := Color("9c2931")
const YELLOW := Color("f1c554")
const CEMENT := Color("9d9b91")
const WALL := Color("d5d3c9")
const FOG := Color("aea799")

func build() -> void:
	materials(475239)
	arena()
	offices()
	colonnade()
	preload("res://game/stadium.gd").new(t,337).build()

func poster(f: Transform3D,w: float,h: float) -> void:
	var a:=f.origin-f.basis.x*(w*.5)
	var b:=a+f.basis.x*w
	part(f,Vector3(0,-.071,-.059),w+.123,h+.14,.096,MARBLE)
	t.quad("sport_panel",a,b,b+U*h,a+U*h,CHALK,Rect2(.008,0,.984,1))

func gable(f: Transform3D,w: float,d: float,y: float,rise: float,wall: Color,roof: Color) -> void:
	# Two lapped metal planes, closed walled ends and a narrow ridge flashing.
	var angle := atan2(rise,w*.5)
	for side:int in [-1,1]:
		var m:=f.rotated_local(U,PI if side<0 else 0)
		var a:=m*Vector3(-w*.5,y,d*.5)
		var b:=m*Vector3(w*.5,y,d*.5)
		var top:=m*Vector3(0,y+rise,d*.5)
		t.quad("metal",a,b,top,top,wall,Rect2(0,0,w,rise))
		var e:=pos(m,w*.25,y+rise*.5,0).rotated_local(B,-angle)
		part(e,-U*.04,w*.5/cos(angle)+.71,.178,d+.794,roof,"metal")
		for end in [-1,1]:
			part(e,Vector3(0,-.176,end*(d*.5+.367)),w*.5/cos(angle)+.81,.357,.142,FRAME,"enamel")
		part(e,Vector3(w*.25/cos(angle)+.313,-.23,0),.148,.327,d+.864,ALU,"enamel")
	rod(f*Vector3(0,y+rise+.12,-d*.5-.43),f*Vector3(0,y+rise+.12,d*.5+.43),.168,roof)

func arena() -> void:
	var f:=Transform3D(Basis(U,.217),Vector3(-632.159,15.32,-66.416))
	rect(f,57.16,68.99)
	part(f,Vector3(0,-3.3,0),57.16,6.52,68.99,FOG,"stone")
	for y in [.352,1.224,2.139,3.126]:
		part(f,Vector3(0,y,0),57.256,.079,69.09,MARBLE,"stone")
	var hall:=pos(f,4.315,0,0)
	part(hall,Vector3(0,3.125,0),48.535,7.676,68.96,CRIMSON,"metal")
	gable(hall,48.535,68.96,10.786,5.576,CRIMSON,MINT)
	var wing:=pos(f,-24.235,0,0)
	part(wing,Vector3(0,3.119,0),8.64,4.16,68.97,Color("893530"),"metal")
	part(wing,U*7.189,9.25,.236,69.548,ZINC,"metal")
	for side:int in [-1,1]:
		var end:=pos(f.rotated_local(U,PI if side<0 else 0),0,0,34.493)
		for x in [-28.464,-19.931,28.514]:
			part(end,Vector3(x*side,3.127,0),.238,4.16 if x< -20 else 7.724,.134,ALU,"enamel")
		for j in 9:
			part(end,Vector3(-26.68+6.291*j,.42,.037),.049,2.684,.057,ZINC)
		if side<0:
			annex(end)
			for x in [12.45]:
				part(end,Vector3(x,0,.09),4.56,4.473,.16,SLATE)
				part(end,Vector3(x,.044,.21),4.33,4.221,.105,ZINC,"metal")
				part(end,Vector3(x,4.42,.817),5.176,.224,1.797,MINT,"metal")
		var m:=pos(f.rotated_local(U,side*PI*.5),0,0,28.589)
		var high:=10.682 if side>0 else 7.21
		for i in 12:
			var p:=pos(m,(i-5.5)*5.943,0,.053)
			if i%2==0 and side<0:
				rod(p*Vector3(0,.224,.244),p*Vector3(0,high,.244),.087,ALU,"steel",9)
				rod(p*Vector3(0,.326,.244),p*Vector3(0,.184,.396),.095,ZINC)
			if side>0:
				if i==5:portal(pos(p,3.,0,0))
			elif i==5 or i==10:
				doors(p,1.668,2.452,2,SLATE,.528)
				part(p,Vector3(0,2.677,.637),2.479,.145,1.481,ZINC,"metal")
			elif side<0:
				window(pos(p,0,4,.028),3.397,1.82,3,1.42,ALU)
	var front:=pos(f,0,0,34.487)
	poster(pos(front,-8.554,4.07,.136),20.793,5.814)
	poster(pos(front,-24.254,3.714,.146),6.875,3.13)
	doors(pos(front,-25.158,.085,.081),2.15,2.771,2,SLATE)
	part(front,Vector3(-25.17,2.969,.857),3.96,.204,2.073,ZINC,"metal")
	var dial:=pos(front,4.295,10.841,.134)
	part(dial,Vector3(0,-1.031,0),2.14,2.126,.165,FRAME)
	rod(dial.origin+dial.basis.z*.092,dial.origin+dial.basis.z*.126,.979,CREAM,"paint",44)
	for i in 12:
		var tick:=dial.rotated_local(B,TAU*i/12)
		part(tick,Vector3(0,.712,.154),.043,.193,.054,DARK)
	for hand:Vector2 in [Vector2(-1.04,.596),Vector2(1.195,.858)]:
		part(dial.rotated_local(B,hand.x),Vector3(0,-.108,.178),.057,hand.y,.057,DARK)
	inscription(pos(front,9.17,8.727,.152),"ЛЕДОВЫЙ",6.009,.862,CREAM)
	inscription(pos(front,10.756,7.546,.148),"ДВОРЕЦ",5.2,.881,CREAM)
	var lobby:=pos(front,18.212,0,2.173)
	rect(lobby,9.416,4.387)
	part(lobby,-U*.282,9.394,.521,4.395,ZINC,"stone")
	for j: int in [-1,0,1]:
		var m:=pos(lobby.rotated_local(U,j*PI*.5),0,0,2.172 if j==0 else 4.666)
		for i in (6 if j==0 else 3):
			var x:float=1.542*(i-2.5) if j==0 else 1.422*(i-1.)
			var frame:=pos(m,x,.206,0)
			if not j and i in [2,3]:
				doors(frame,1.484,2.827,2,YELLOW,.395)
			else:
				window(frame,1.477 if not j else 1.383,2.821,1,2.128,YELLOW)
				part(frame,Vector3(0,.021,.103),1.438 if not j else 1.369,.582,.066,YELLOW,"metal")
	part(lobby,Vector3(0,3.034,.34),10.272,.311,5.026,SLATE,"metal")
	part(lobby,Vector3(0,3.303,.288),10.467,.243,5.199,CRIMSON,"enamel")
	part(lobby,Vector3(0,3.536,2.503),8.939,.741,.175,CRIMSON,"enamel")
	inscription(pos(lobby,0,3.92,2.627),"ЛЕДОВЫЙ ДВОРЕЦ",8.056,.501,FRAME)
	entry_light(lobby,0,2.982,2.519)
	flight(pos(lobby,0,0,2.205),9.581,.777,2,.106,CEMENT,false)
	for s:int in [-1,1]:
		part(lobby,Vector3(s*4.876,-.628,2.72),.246,3.683,.209,YELLOW,"enamel")
		obstacle(lobby*Vector3(s*4.876,.0,2.72),.135)

# Brick service wing under the northern gable, panorama of August 2026.
func annex(end: Transform3D) -> void:
	var c:=pos(end,-10.6,0,3.4)
	var brick:=Color("8d4a37")
	rect(c,29.,6.8)
	part(c,Vector3(0,-1.4,0),29.1,1.7,6.9,FOG,"stone")
	part(c,Vector3(0,.3,0),29.,3.35,6.8,brick,"brickw")
	part(c,Vector3(0,3.65,0),29.4,.2,7.2,ZINC,"metal")
	var face:=pos(c,0,0,3.4)
	for x:float in [-10.2,-1.8,1.2,8.6,11.2]:
		part(face,Vector3(x,1.35,.02),1.15,1.3,.09,Color("dcd8cc"),"paint")
		window(pos(face,x,1.42,.05),.96,1.12,2,.8,Color("e6e4de"))
	doors(pos(face,-6.,.1,.05),1.25,2.2,1,Color("3d6f9f"))
	part(face,Vector3(-6.,2.55,.45),1.8,.09,1.,Color("8a7c4a"),"metal")
	part(face,Vector3(5.2,.1,.05),2.6,2.6,.1,Color("5b3a33"),"metal")
	var side:=pos(c,-14.5,0,0,-PI*.5)
	doors(pos(side,1.7,.1,.05),1.1,2.15,1,Color("4a78a8"))

# Brick portal with a pale frame and grey doors on the road side, May 2025.
func portal(m: Transform3D) -> void:
	part(m,Vector3(0,-.6,.2),9.2,4.5,.5,Color("e0e0da"),"paint")
	part(m,Vector3(0,-.6,.3),8.6,4.2,.5,Color("74443a"),"brickw")
	part(m,Vector3(.4,.05,.52),2.9,2.75,.12,Color("8f9a9c"),"metal")
	part(m,Vector3(.4,.05,.6),.05,2.75,.05,SLATE)

func offices() -> void:
	var f := Transform3D(Basis(U,1.377),Vector3(-658.8,14.79,61.97))
	var front := pos(f,0,0,8.094)
	var top := 11.517
	var wing:=Transform3D(Basis(U,.744),Vector3(-682.45,14.79,106.513))
	rect(wing,37.65,26.883)
	rect(f,79.18,16.186)
	part(wing,-U*3.721,37.65,14.234,26.883,WALL,"plaster")
	part(wing,-U*3.731,37.758,7.36,26.939,CEMENT,"stone")
	gable(wing.rotated_local(U,PI*.5),26.883,37.65,10.48,3.513,WALL,ROOF)
	for side:int in [-1,1]:
		var m:=pos(wing.rotated_local(U,PI if side<0 else 0),0,0,13.451)
		for j in (5 if side<0 else 6):
			var x:float=6.248*(j-2.5)
			window(pos(m,x,4.27,0),5.647,2.218,5,1.589,ALU)
			if side<0:
				window(pos(m,x,7.437,0),5.647,1.849,5,1.247,ALU)
			else:
				poster(pos(m,x,6.886,.086),5.762,3.174)
		for i in 7:
			var bar:=pos(m,(i-3)*6.242,0,.112)
			part(bar,Vector3.ZERO,.609,10.772,.881,PEACH,"cassette")
			part(bar,Vector3(0,10.764,0),.691,.153,.988,CRIMSON,"metal")
		if side<0:
			doors(pos(m,.0,.078,.147),3.131,2.678,4,SLATE)
			part(m,Vector3(0,3.073,1.449),5.597,.241,3.148,BLUE,"metal")
		else:
			part(m,Vector3(0,6.631,.044),36.855,.247,.626,WALL,"cassette")
	part(f,-U*3.422,79.18,top+3.422,16.186,WALL,"cassette")
	part(f,-U*3.437,79.267,3.774,16.274,FOG,"stone")
	part(f,U*top,79.444,.227,16.416,PEACH,"enamel")
	for i in range(-2,3):
		vent(pos(f,i*13.,top,1.003),1.517,.697)
	var rear:=pos(f,0,0,-8.107,PI)
	for j in 17:
		for k in 3:
			window(pos(rear,4.017*(j-8)+4,1.175+k*3.234,0),2.08,1.618,3,1.213)
	for j in 4:
		var end:=pos(f,39.594,0,(j-1.5)*3.856,PI*.5)
		for k in 3:window(pos(end,0,.957+k*3.268,0),2.193,1.726,3,1.247)
	# Grey gym and the peach returns on the two wings face the same forecourt.
	part(front,Vector3(-24.718,-.324,.034),29.199,11.353,.16,FOG,"cassette")
	inscription(pos(front,-24.94,10.127,.211),"СПОРТКОМПЛЕКС ЮНОСТЬ",26.283,1.025,Color("eed49a"))
	for j in 7:
		var x:float=-36.487+j*3.926
		for k in 3:
			if j==0 and k==1:doors(pos(front,x,3.381,.165),2.343,2.817,3)
			elif j>2 or k:
				window(pos(front,x,1.016+k*3.029,.167),2.158,1.783,3,1.276)
	var step:=pos(front,-35.658,0,.132)
	flight(step,6.362,2.14,20,.169,PEACH,false)
	for side:int in [-1,1]:
		var x:=side*3.221
		for j in 20:
			part(step,Vector3(x,-.962,2.306+j*.328),.213,4.538-j*.169,.328,PEACH,"cassette")
		part(step,Vector3(x,-.962,1.067),.213,4.537,2.144,PEACH,"cassette")
		var rail:=step*Vector3(x,3.483,2.124)
		var lower:=step*Vector3(x,.287,8.557)
		t.rail(Town.v2(lower),Town.v2(step*Vector3(x,0,0)))
		for i in 5:
			var p:=rail.lerp(lower,i*.25)
			rod(p,p+U*.946,.031,ALU,"steel")
		pipe([rail+U*.94,lower+U*.94],.043,ALU,"steel")
	# Low horizontal balcony with returned supports. No wall across the arcade.
	part(front,Vector3(4.076,3.069,1.417),25.796,.332,3.049,WALL,"cassette")
	part(front,Vector3(4.107,.046,.026),25.672,3.012,.202,SLATE,"cassette")
	inscription(pos(front,27.427,10.432,.141),"ШКОЛА ОЛИМПИЙСКОГО РЕЗЕРВА",22.01,.813,GOLD.lightened(.398))
	for i in 6:
		var x:=6.13*i-10.265
		if i<5:
			var rib:=pos(front,x,0,2.576)
			part(rib,-U*.512,.63,12.377,.997,PEACH,"cassette")
			rect(rib,.633,1.)
			part(rib,Vector3(0,11.839,0),.74,.095,1.115,CRIMSON,"metal")
		if i in [1,2,3,4]:
			var unit:=pos(front,x-3.065,0,.137)
			window(pos(unit,0,1.398,0),3.157,.985,4,.65,ALU)
			doors(pos(unit,0,3.417,0),4.817,2.6,6,SLATE,.322)
			for j in [-1,1]:window(pos(unit,1.522*j,7.742,0),2.032,1.746,2,1.201)
			poster(pos(unit,0,5.965,2.408),5.671,1.638)
			for y in [3.509,3.862,4.452]:
				rod(unit*Vector3(-3.091,y,2.718),unit*Vector3(3.091,y,2.718),.023,SLATE)
			for j in 22:
				var p:=unit*Vector3((j-10.5)*.274,3.398,2.718)
				rod(p,p+U*1.065,.017,ALU,"steel",6)
			if i==2 or i==4:entry_light(unit,0,3.,1.992)
	for j in 6:
		for level in 3:
			var x:=17.657+j*3.811
			if j==0 and level==0:
				doors(pos(front,x,.349,.048),2.114,2.635,2)
				flight(pos(front,x,0,.021),3.41,1.311,2,.172,MARBLE)
			else:window(pos(front,x,.957+level*3.325,.039),2.441,1.713,3,1.238)
	part(front,Vector3(27.497,6.762,.637),24.327,.228,1.451,CHALK,"cassette")
	# Free-standing glass lookout aligned with the two outdoor flights.
	var tower:=pos(front,-10.475,0,3.752)
	rect(tower,3.195,3.464)
	part(tower,-U*.901,3.195,10.467,3.464,PEACH,"cassette")
	part(tower,U*9.564,4.559,2.486,4.828,SLATE,"cassette")
	part(tower,U*9.368,4.878,.248,4.94,CHALK,"enamel")
	for j in 4:
		window(pos(tower.rotated_local(U,PI*.5*j),0,9.685,2.424 if j%2==0 else 2.295),4.353,2.11,4,1.441,ALU)
	part(tower,U*12.049,4.809,.527,4.958,PEACH,"cassette")
	part(tower,U*12.584,5.033,.143,5.134,CRIMSON,"metal")
	poster(pos(tower,0,2.763,1.814),2.563,4.454)
	flight(pos(front,-6.514,0,2.153),3.857,1.467,20,.17,PEACH)
	for j in 3:
		var end:=pos(f,41.28+j*4.49,0,.14)
		part(end,Vector3(.0,-1.47,.0),.578,8.815,1.011,PEACH,"cassette")
		rect(end,.621,1.017)
		part(end,Vector3(-2.256,5.432,0),4.574,1.199,.656,PEACH,"cassette")

func colonnade() -> void:
	var f:=Transform3D(Basis(U,-.109),Vector3(-754.98,19.37,-56.356))
	var block:=pos(f,0,0,-6.14)
	rect(block,22.72,15.979)
	part(block,-U*1.781,22.72,7.141,15.979,Color("d9b670"),"plaster")
	part(block,-U*1.817,22.906,2.733,16.023,CEMENT,"stone")
	gable(block,22.72,15.979,5.318,4.617,CREAM,BLUE)
	for side:int in [-1,1]:
		var end:=pos(f.rotated_local(U,PI if side<0 else 0),0,0,1.871 if side>0 else 14.15)
		for j in 7:
			var x:float=(j-3)*3.154
			if j==3:
				doors(pos(end,x,.315,.054),2.484,3.151,2,FRAME,.565)
				flight(end,5.126,1.594,2,.157,MARBLE)
			else:window(pos(end,x,1.083,.019),1.83,2.607,2,1.813)
		var bar:=pos(f,side*18.209,0,-.303)
		rect(bar,15.11,4.092)
		part(bar,-U*1.611,15.11,6.038,4.092,CREAM,"plaster")
		part(bar,U*4.399,15.87,.311,4.776,ROOF,"metal")
		for i in 4:
			var x:float=(i-1.5)*3.413
			window(pos(bar,x,1.056,2.053),1.777,2.285,2,1.59)
			window(pos(bar.rotated_local(U,PI),x,1.056,2.053),1.777,2.285,2,1.59)
		var wing:=pos(f,23.8*side,0,5.544)
		rect(wing,4.2,12.7)
		part(wing,-U*2.081,4.2,6.221,12.7,WALL,"plaster")
		part(wing,U*4.117,4.785,.416,12.79,ROOF,"metal")
		for j in [-1,1]:
			var m:=wing.rotated_local(U,j*PI*.5)
			window(pos(m,-3.184,.91,2.134),1.931,2.397,2,1.818)
			window(pos(m,.873,.91,2.134),1.931,2.397,2,1.818)
		var cabin:=pos(wing,.084*side,0,5.818)
		part(cabin,-U*2.341,8.084,7.054,5.741,CHALK,"plaster")
		rect(cabin,8.084,5.741)
		part(cabin,-U*2.367,8.175,3.069,5.853,FOG,"stone")
		part(cabin,Vector3(0,4.723,0),8.733,.352,6.379,BLUE,"metal")
		window(pos(cabin,0,1.127,2.895),5.622,2.541,4,1.981)
		doors(pos(cabin.rotated_local(U,-side*PI*.5),0,.017,4.044),2.131,2.618,2)
	var front:=pos(f,0,0,4.162)
	for j:int in [-3,-2,-1,1,2,3]:
		var p:=front.origin+front.basis.x*(j*3.188)
		rod(p,p+U*.796,.577,MARBLE,"stone",12)
		rod(p+U*.772,p+U*4.84,.444,CHALK,"plaster",16,.391)
		rod(p+U*4.771,p+U*5.063,.388,CHALK,"plaster",16,.678)
		obstacle(p,.566,12)
	part(front,Vector3(0,5.023,-.876),23.514,.476,4.32,CHALK)
	part(front,Vector3(0,5.486,-.742),23.953,.242,4.387,BLUE,"metal")
	var a:=front*Vector3(-11.86,5.665,1.392)
	var b:=front*Vector3(11.86,5.665,1.392)
	var top:=front*Vector3(0,10.461,1.392)
	t.quad("paint",a,b,top,top,FRAME,Rect2(0,0,23.72,4.796))
	for s:int in [-1,1]:
		var ridge:=pos(front,s*5.899,8.091,-.778).rotated_local(B,-s*.386)
		part(ridge,Vector3(0,-.041,.033),13.282,.257,4.611,BLUE,"metal")
		part(ridge,Vector3(0,-.134,2.244),13.295,.113,.191,FRAME)
	inscription(pos(front,0,6.618,1.496),"ЮНОСТЬ",6.738,.952,BLUE)
	for j in 5:
		var mid:=front*Vector3(.636*(j-2),8.467-.325*(j%2),1.521)
		ring(mid,front.basis.z,.422,.054,[BLUE,YELLOW,SLATE,Color("2d905e"),CRIMSON][j])
	entry_light(front,0,4.934,-.218)
