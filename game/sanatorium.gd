extends "res://game/commercial.gd"
## Leninogorskiy spa at Zavarykina 6. The six-storey block shows its gabled
## bays to the street. The long low wing faces the promenade by the pond.
const RUST:=Color("914a46")
const ROSE:=Color("b35048")
const TERRA:=Color("b72e32")
const HAY:=Color("d4ae83")
const BONE:=Color("e1d3b9")
const CEMENT:=Color("a69782")
const BRICK:=Color("bc966b")
var roofs
var plantings:=[]

func build(b:Dictionary) -> void:
	materials(31132527)
	roofs=preload("res://game/yunost.gd").new(t,321)
	var poly:=PackedVector2Array()
	for q in b.poly:poly.append(Vector2(q[0],q[1]))
	t.block(poly)
	var edge:=Transform3D(Basis(U,2.37),Vector3(-710.,14.9,454.779))
	var f:=pos(edge,.928,0,-4.306)
	var front:=pos(f,0,0,8.666)
	part(f,-U*4.876,48.034,27.817,17.264,BONE,"cassette")
	part(f,-U*4.889,48.168,5.646,17.412,BRICK,"stone")
	roofs.gable(f.rotated_local(U,PI*.5),17.264,48.034,22.94,3.54,BONE,TERRA)
	for j in 4:
		vent(pos(f,(j-1.5)*12.739,25.408,-1.27),1.136,1.553)
	# Panoramas of May 2025 and the aerial view put the gabled bays on the side
	# of the street. The garden side has plain windows.
	var rear:=pos(f,0,0,-8.676,PI)
	street_side(rear)
	for level in 6:
		for j in 13:
			if level==0 and j in [9,10]:continue
			window(pos(front,3.519*(j-6),1.127+level*3.653,0),1.982,1.882,3,1.239)
	for x in [-22.675,-9.736,3.244,16.194]:
		part(front,Vector3(x,.449,.052),.573,22.531,.19,RUST,"cassette")
	for s:int in [-1,1]:
		var end:=pos(f,s*24.057,0,0,s*PI*.5)
		if s>0:
			# Striped blind end towards the pond with one column of small windows.
			# The roof is hipped at this end.
			var tip:=end*Vector3(0,26.55,-1.9)
			t.quad("metal",end*Vector3(-9.2,22.75,.55),end*Vector3(9.2,22.75,.55),tip,tip,TERRA,Rect2(0,0,18.4,4.4))
			for level in 6:
				part(end,Vector3(0,level*3.662+.5,.02),17.286,1.05,.1,HAY,"cassette")
				part(end,Vector3(0,level*3.662+2.2,.02),17.286,.62,.1,HAY,"cassette")
				window(pos(end,.4,1.35+level*3.657,.1),.95,1.2,1)
			continue
		for level in 6:
			part(end,Vector3(0,level*3.662+.681,.02),17.286,.234,.146,BRICK)
			for k in [-1,0,1]:window(pos(end,k*4.787,1.071+level*3.657,.043),1.822,1.876,3,1.339)
	porch(pos(front,12.328,0,.431))
	water_wing()
	annex(edge)
	var path:=pos(front,-6.331,.0,1.891)
	for j in 25:
		var hedge:=pos(path,(j-12)*.992,0,0)
		var p:=hedge.origin
		hedge.origin=t.gy(p.x,p.z)
		plantings.append(hedge.scaled_local(Vector3(.747,.561,.613)))
	t.many(t.hedge,plantings,[],219)

func street_side(g:Transform3D) -> void:
	# From the pond: one bay, the dark stair tower, five gabled bays and a
	# plain strip with vertical lettering, all between salmon pilasters.
	strip_bay(g,-21.35,4.5,false)
	for j in 5:strip_bay(g,-10.1+j*6.36,5.8,true)
	for x:float in [-23.8,-18.95,-13.45,-6.92,-.56,5.8,12.16,18.5,23.75]:
		var m:=pos(g,x,0,.2)
		part(m,Vector3(0,-.6,.05),.56,23.7,.6,RUST,"cassette")
	# Smoked violet glazing of the staircase under its own pediment.
	var tower:=pos(g,-16.2,0,.55)
	part(tower,Vector3(0,-.6,-.4),5.1,24.9,1.1,Color("3d3550"),"enamel")
	for level in 12:
		for k in 4:
			part(tower,Vector3((k-1.5)*1.22,.35+level*1.94,.12),1.18,1.88,.06,Color("4b3f66").lightened(.05*((level*5+k*3)%4)),"enamel")
	for k in 5:part(tower,Vector3((k-2)*1.22,.3,.18),.05,23.6,.05,Color("4a4260"),"steel")
	for level in 13:part(tower,Vector3(0,.3+level*1.94,.18),4.95,.05,.05,Color("4a4260"),"steel")
	var tip:=tower*Vector3(0,26.,.18)
	t.quad("plaster",tower*Vector3(-2.75,24.2,.18),tower*Vector3(2.75,24.2,.18),tip,tip,Color("3d3550"),Rect2(0,0,5.5,1.8))
	for s:int in [-1,1]:
		var slope:=pos(tower,1.45*s,25.15,-1.6).rotated_local(B,-s*.58)
		part(slope,Vector3.ZERO,3.7,.2,4.4,TERRA,"metal")
		part(slope,Vector3(0,-.05,2.2),3.75,.26,.14,PALE_ALU,"enamel")
	var strip:=pos(g,21.1,0,.05)
	for k in [-1,0,1]:part(strip,Vector3(k*1.55,-.4,0),1.42,23.2,.16,HAY if k else PALE_ALU,"cassette")
	# Thirteen glyphs count out to the name of the house. The preview is too
	# coarse to read every one.
	var label:="ЛЕНИНОГОРСКИЙ"
	for i in label.length():
		letters(label.substr(i,1),pos(strip,0,20.6-1.12*i,.12),.72,.8,Color("4d7f86"))

func strip_bay(g:Transform3D,x:float,w:float,peak:bool) -> void:
	var m:=pos(g,x,0,.1)
	for level in 6:
		var y:=1.02+level*3.64
		window(pos(m,0,y,.05),w-.2,1.95,6 if w>5. else 5,1.4,PALE_ALU)
		part(m,Vector3(0,y+2.03,.03),w,1.0,.12,CHALK,"cassette")
		part(m,Vector3(0,y+3.05,.02),w,.46,.1,HAY,"cassette")
	if not peak:return
	var cap:=m*Vector3(0,24.6,.3)
	t.quad("plaster",m*Vector3(-3.2,22.6,.3),m*Vector3(3.2,22.6,.3),cap,cap,CHALK,Rect2(0,0,6.4,2.))
	for s:int in [-1,1]:
		var slope:=pos(m,1.6*s,23.62,-1.4).rotated_local(B,-s*.56)
		part(slope,Vector3.ZERO,3.85,.16,3.5,TERRA,"metal")
		part(slope,Vector3(0,-.05,1.75),3.9,.22,.14,PALE_ALU,"enamel")

func annex(edge:Transform3D) -> void:
	# Single-storey front along the fence, dark red lean-to roof.
	var c:=Vector3(-743.7,0,446.6)
	var f:=Transform3D(Basis(U,2.37+PI),Vector3(c.x,13.3,c.z))
	var w:=32.2
	var d:=10.4
	part(f,-U*3.6,w,7.5,d,BONE,"cassette")
	part(f,-U*3.62,w+.1,3.9,d+.1,CEMENT,"stone")
	var face:=pos(f,0,0,d*.5)
	for i in 9:
		var x:=(i-4)*3.45
		window(pos(face,x,.85,.03),1.65,1.95,3,1.4)
		if i in [1,4,6,8]:ac(pos(face,x+1.35,2.15,.05))
	part(face,Vector3(0,3.1,.35),w+.9,.75,.9,CHALK,"enamel")
	for s:int in [-1,1]:part(face,Vector3(s*(w*.5-.3),-.6,.1),.6,3.9,.35,RUST,"cassette")
	var wine:=Color("7c2a31")
	var a:=f*Vector3(-w*.5-.5,3.9,d*.5+.85)
	var b:=f*Vector3(w*.5+.5,3.9,d*.5+.85)
	var e:=f*Vector3(w*.5+.5,6.1,-d*.5-.3)
	var h:=f*Vector3(-w*.5-.5,6.1,-d*.5-.3)
	t.quad("metal",a,b,e,h,wine,Rect2(0,0,w+1.,d+1.4))
	for s:int in [-1,1]:
		var g:=pos(f,s*w*.5,0,0,s*PI*.5)
		var hi:=g*Vector3(d*.5*s,6.05,0)
		t.quad("plaster",g*Vector3(-d*.5,3.8,.01),g*Vector3(d*.5,3.8,.01),hi,hi,BONE,Rect2(0,0,d,2.2))
	# Side entrance next to the glass stair under a small red roof.
	var door:=pos(f,w*.5,0,1.2,PI*.5)
	doors(pos(door,0,.1,.05),1.5,2.2,2)
	for s:int in [-1,1]:
		var slope:=pos(door,s*.85,2.95,.9).rotated_local(B,-s*.45)
		part(slope,Vector3.ZERO,1.95,.09,1.9,TERRA,"metal")
		rod(door*Vector3(s*1.5,-.5,1.7),door*Vector3(s*1.5,2.6,1.7),.05,CHALK)

const PALE_ALU:=Color("f7f4e4")

func porch(f:Transform3D) -> void:
	var porch_body:=pos(f,0,0,2.394)
	part(porch_body,-U*1.131,6.011,4.976,4.935,BONE,"cassette")
	rect(porch_body,6.026,4.933)
	roofs.gable(porch_body,6.015,4.957,3.842,1.147,BONE,TERRA)
	for s:int in [-1,1]:
		var m:=pos(porch_body,3.031*s,0,0,s*PI*.5)
		window(pos(m,0,.851,0),4.448,2.585,5,1.786)
	var end:=pos(porch_body,0,0,2.479)
	doors(pos(end,0,.508,.054),2.719,2.866,3)
	flight(end,5.711,1.956,3,.169,CEMENT)
	for s:int in [-1,1]:
		window(pos(end,s*2.151,1.279,.049),1.113,2.121,1,1.36)
		var foot:=end*Vector3(s*2.443,.508,1.681)
		rod(foot,foot+U*2.781,.073,CHALK)
		obstacle(foot,.088)
	entry_light(end,0,3.274,.827)
	for s:int in [-1,1]:
		var canopy:=pos(end,1.478*s,3.861,.947).rotated_local(B,-.393*s)
		part(canopy,-U*.042,3.273,.163,2.861,TERRA,"metal")
	var pylon:=pos(end,3.641,0,1.454)
	part(pylon,-U*.736,.924,10.876,.614,SLATE,"enamel")
	part(pylon,Vector3(0,1.223,.324),.783,8.718,.083,PALE_ALU)
	var label:="ЛЕНИНОГОРСКИЙ"
	for i in label.length():
		letters(label.substr(i,1),pos(pylon,0,9.44-.643*i,.397),.603,.547,SLATE)
	rect(pylon,.934,.636)
	var wall:=pos(end,8.171,0,1.241)
	part(wall,-U*2.5,8.472,4.712,.448,BONE,"brickw")
	part(wall,U*2.189,8.634,.156,.594,ROSE,"metal")
	rect(wall,8.474,.461)

func water_wing() -> void:
	# A tall hall with a hipped roof stands behind the annex, the long low
	# wing with pilasters continues along the promenade.
	var f:=Transform3D(Basis(U,.799),Vector3(-722.,10.122,410.))
	var line:=pos(f,0,0,.556)
	var low:=pos(line,23.4,0,0)
	part(low,-U*4.656,46.81,12.024,12.475,CREAM,"cassette")
	part(low,-U*4.697,46.9,5.268,12.64,CEMENT,"stone")
	roofs.gable(low.rotated_local(U,PI*.5),12.492,46.83,7.357,2.81,CREAM,TERRA)
	# The eaves of the hall stand well above the annex in av_gg36.
	var hall:=pos(line,-18.2,3.4,0)
	part(hall,-U*4.656,36.4,14.35,12.9,CREAM,"cassette")
	part(hall,-U*4.697,36.5,5.268,13.05,CEMENT,"stone")
	for s:int in [-1,1]:
		var face:=pos(line.rotated_local(U,PI if s<0 else 0),0,0,6.285)
		for i in 14:
			var at:=(i-6.5)*6.499
			if at*s<0.:continue
			var unit:=pos(face,at,0,0)
			part(unit,Vector3(3.167,.333,.077),.509,7.095,.19,HAY,"cassette")
			window(pos(unit,0,3.422,.062),5.548,1.751,5,1.214)
		part(face,Vector3(s*23.4,5.697,0),46.8,.374,.219,HAY,"cassette")
		part(face,Vector3(s*23.4,6.73,.014),46.83,.281,.226,ROSE)
		if s<0:
			inscription(pos(face,-23.4,2.341,.158),"САНАТОРИЙ «ЛЕНИНОГОРСКИЙ»",22.51,1.015,RUST)
		var big:=pos(hall.rotated_local(U,PI if s<0 else 0),0,0,6.46)
		for i in 8:window(pos(big,(i-3.5)*4.35,1.25,.03),4.1,2.35,5,1.7)
		part(big,Vector3(0,4.5,.02),35.4,3.4,.1,HAY,"cassette")
		part(big,Vector3(0,5.7,.05),33.,.95,.1,PALE_ALU,"cassette")
		part(big,Vector3(0,8.45,.05),36.6,1.2,.2,CHALK,"enamel")
		for k:int in [-1,1]:part(big,Vector3(k*17.9,-.4,.04),.62,9.,.2,PALE_ALU,"cassette")
		var end:=pos(hall,s*18.21,0,0,s*PI*.5)
		part(end,Vector3(0,5.1,.02),12.5,3.2,.1,HAY,"cassette")
		part(end,Vector3(0,6.2,.05),11.,.8,.1,PALE_ALU,"cassette")
		part(end,Vector3(0,8.45,.05),13.1,1.2,.2,CHALK,"enamel")
	var top:=hall.origin
	t.hip([top.x,top.z,36.4,12.9,-.799],top.y+9.7,TERRA)
	var tail:=pos(line,46.821,0,0,PI*.5)
	window(pos(tail,0,3.432,.027),10.893,1.711,9,1.043)
	doors(pos(tail,0,.298,.013),2.032,2.531,2,FRAME)
	# Red and white flue of the boiler room by the promenade.
	var foot:=t.gy(-732.,398.)
	obstacle(foot,.5,8)
	for i in 7:rod(foot+U*(i*2.1-.3 if i==0 else i*2.1),foot+U*(i+1)*2.1,.3,CHALK if i%2==0 else TERRA,"enamel",12)
