extends "res://game/commercial.gd"
## The pool at Gorkogo 5. The entrance faces the street on the north-west.
const BLUE:=Color("183970")
const SEA:=Color("466d8d")
const FASCIA:=Color("c9ccce")
const PORTAL:=Color("494c50")
const SILL:=Color("8f8a81")
const PEARL:=Color("f1eee8")
const WAVE:=Color("dbedf5")
const WIDTH:=32.969
const LENGTH:=27.765

func build(b:Dictionary)->void:
	materials(28965753)
	if not t.mats.has("av_skin"):
		var sheet:=ShaderMaterial.new()
		sheet.shader=preload("res://game/sh/avenues_skin.gdshader")
		t.mats.av_skin=sheet
	var f:=Transform3D(Basis(U,PI-b.rect[4]),Vector3(b.rect[0],b.y,b.rect[1]))
	rect(f,WIDTH,LENGTH)
	part(f,-U*1.912,WIDTH+.075,3.669,LENGTH+.05,SILL,"stone")
	# White lap siding in broad fields, a pale ribbed fascia and a blue edge.
	part(f,U*1.728,WIDTH,9.066,LENGTH,PEARL,"av_skin")
	part(f,U*10.771,WIDTH+.32,1.076,LENGTH+.276,FASCIA,"metal")
	part(f,U*11.844,WIDTH+.369,.142,LENGTH+.34,SEA,"steel")
	part(f,U*12.029,WIDTH,.054,LENGTH,Color("98a0a9"),"metal")
	for j in 17:
		var x:float=(j-8.)*1.844
		var m:=pos(f,x,12.063,0)
		part(m,Vector3.ZERO,.063,.149,LENGTH-.053,ZINC,"steel")
		if j in [3,8,13]:
			part(m,U*.081,1.198,.491,1.164,ALU,"metal")
			for k in 4:part(m,U*(.287+k*.118),1.284,.044,1.307,SILL,"steel")
	var front:=pos(f,.0,.0,LENGTH*.5)
	var back:=pos(f,.0,.0,-LENGTH*.5,PI)
	for s:int in [-1,1]:
		var side:=pos(f,s*WIDTH*.5,0,0,s*PI*.5)
		for j in 6:
			var q:=pos(side,(j-2.5)*4.41,6.037,.018)
			window(q,3.838,3.772,4,2.095,ALU)
		doors(pos(side,7.99*s,.14,.026),1.815,2.292,2,FRAME,1.85)
		for j in [-1,0,1]:
			var p:=side*Vector3(13.137*j,.172,.143)
			pipe([p+side.basis.z*.247,p+U*.242,p+U*10.532,p+U*10.81+side.basis.z*.071],.073,ALU,"steel")
			for i in 4:ring(p+U*(.968+i*2.813),U,.085,.014,SLATE)
		var a:=pos(front,s*6.068,.0,-.074)
		part(a,Vector3(.0,-1.233,.688),4.734,1.392,1.319,BASE,"stone")
		part(a,Vector3(.0,.138,.656),4.816,.078,1.448,SLATE,"stone")
		t.add_deck(pos(a,0,0,.678),4.793,1.464,a.origin.y+.216)
		var seat:=pos(front,s*10.892,0,1.482)
		t.d.benches.append({name="",x=seat.origin.x,z=seat.origin.z,dx=seat.basis.z.x,dz=seat.basis.z.z,view=0})
	for s:int in [-1,1]:
		for x:float in [9.62,13.05,16.42]:part(front,Vector3(s*x,1.75,.02),.07,9.,.07,FASCIA,"enamel")
		for z:float in [-9.6,-3.4]:
			# Red awnings over the basement doors along the lanes.
			var hood:=pos(f,s*WIDTH*.5,2.5,-z,s*PI*.5).rotated_local(R,.72)
			part(hood,Vector3(0,0,.5),1.9,.05,1.3,Color("9c2a26"),"metal")
	for j in [-1,0,1]:
		glass(pos(front,j*6.521,1.731,.068))
		window(pos(back,j*7.177,4.729,.017),5.233,4.994,5,2.47,FRAME)
	doors(back,2.064,2.743,2,SLATE,.25)
	part(back,Vector3(0,2.934,.721),3.737,.17,1.969,SEA,"metal")
	entrance(front)

func glass(f:Transform3D)->void:
	# Two courses of cobalt spandrel panels with a continuous white wave.
	const W:=5.721
	part(f,Vector3.ZERO,W+.033,8.52,.118,SLATE)
	for j in 5:
		var x:float=(j-2.)*(W/5.)
		var p:=pos(f,x,.0,.082)
		pane(p,1.138,1.729)
		pane(pos(p,0,3.028,0),1.138,5.451,.164)
		part(p,Vector3(.0,1.718,.0),1.138,1.326,.054,BLUE,"enamel")
	for j in 4:
		part(f,Vector3(.0,4.552+j*1.323,.107),W,.052,.079,FRAME,"enamel")
	for h in [.024,1.684,3.072,8.474]:
		part(f,Vector3(.0,h,.124),W,.071,.116,FRAME,"enamel")
	for j in 6:
		part(f,Vector3((j-2.5)*W/5.,0,.124),.047,8.477,.116,FRAME,"enamel")
	for j in 48:
		var a:=f*Vector3((j/48.-.5)*W,2.158+.074*sin(TAU*j/12.),.131)
		var b:=f*Vector3(((j+1)/48.-.5)*W,2.158+.074*sin(TAU*(j+1)/12.),.131)
		t.quad("enamel",a,b,b+U*.148,a+U*.148,WAVE,Rect2(.0,.0,.117,.148))

func entrance(f:Transform3D)->void:
	var q:=pos(f,.0,.727,1.646)
	part(q,Vector3(.0,-1.142,-.762),6.193,1.174,1.654,SILL,"stone")
	part(q,Vector3(.0,.027,-.802),6.124,3.381,1.617,SLATE)
	doors(pos(q,.0,.031,.011),1.938,2.86,2,PORTAL,.357,2.264)
	for s:int in [-1,1]:
		var p:=pos(q,s*2.024,.0,.0)
		window(pos(p,.0,.493,.033),1.947,2.35,3,1.689,PORTAL)
		part(p,Vector3(0,.026,.002),2.064,.412,.153,PORTAL,"enamel")
		window(pos(q,3.077*s,.445,-.768,PI*.5*s),1.469,2.512,2,1.747)
		entry_light(f,s*1.421,3.534,1.941)
	# Dark flat portal of the recent refit, wider than the glazing.
	part(f,Vector3(0,3.62,1.35),7.7,1.62,2.9,PORTAL,"cassette")
	part(f,Vector3(0,5.24,1.35),7.76,.06,2.96,PORTAL.darkened(.3),"metal")
	for s:int in [-1,1]:
		part(f,Vector3(s*3.72,.0,2.62),.16,3.64,.16,PORTAL,"steel")
		part(q,Vector3(s*2.02,1.3,.12),.62,.82,.03,Color("c4442f"),"enamel")
	flight(pos(f,.0,.0,1.679),5.632,1.227,5,.149,Color("625c5b"),false)
	rect(pos(f,0,0,.839),6.212,1.688)
	var address:=pos(f,14.666,4.379,.197)
	part(address,Vector3.ZERO,1.449,.514,.054,BLUE,"enamel")
	letters("ГОРЬКОГО 5",pos(address,0,.274,.064),1.281,.218,FRAME,.012)
