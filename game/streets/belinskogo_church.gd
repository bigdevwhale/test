extends "res://game/streets/belinskogo_base.gd"
## Belinskogo 33, site state in the diocesan photographs of 9 August 2026.
## The steel cage belongs above the belfry. The bare crossing carries
## neither the projected onion dome nor a completed drum at this date.

const RED_CLAY := Color("ae573b")
const PALE_CLAY := Color("d9b786")
const CLAY_GLAZE := Color("5b4032")
const MORTAR := Color("b0a694")
const NAVE_SHEET := Color("695b55")


func church(b: Dictionary) -> void:
	var f:=site_frame(b)
	# West narthex and double-height nave.
	_church_body(f,-17.565,.49,9.87,16.62,11.36)
	_church_body(f,-7.36,.41,10.56,13.98,10.24)
	for s: float in [-1.,1.]:
		var turn:=PI if s<0. else .0
		var west:=pos(f,-17.565,.0,.49+s*8.31,turn)
		var hall:=pos(f,-7.36,.0,.41+s*6.99,turn)
		for x: float in [-2.59,.0,2.59]:
			_lancet(pos(west,x,3.04,.0),1.04,1.81)
			_lancet(pos(west,x,7.44,.0),1.04,1.81)
		for x: float in [-4.62,4.62]:
			part(west,Vector3(x,1.72,.035),.63,9.67,.128,PALE_CLAY,"brickw")
		part(west,Vector3(0,5.73,.063),9.98,.239,.167,PALE_CLAY,"brickw")
		part(west,Vector3(0,10.88,.059),9.98,.199,.168,PALE_CLAY,"brickw")
		for x: float in [-3.61,-1.2,1.2,3.61]:
			_lancet(pos(hall,x,3.08,.0),1.16,4.51)
		for x: float in [-3.41,3.41]:
			_crypt(pos(west,x,.41,.0))
			_crypt(pos(hall,x,.32,.0))
	_nave_roof(pos(f,-7.39,10.24,.41),11.53,14.64,2.88)
	# The photographed west gable wraps the two complete storeys.
	for s: float in [-1.,1.]:
		var face:=pos(f,-17.565+s*4.935,11.36,.49,s*PI*.5)
		_pediment(face,16.62,4.55,.59)
	var entry:=pos(f,-22.5,.0,.49,-PI*.5)
	for x: float in [-5.02,.0,5.02]:
		_lancet(pos(entry,x,7.44,.0),1.14,1.88)
	_lancet(pos(entry,0.,12.09,0.),.96,2.26,false)
	_lancet(pos(entry,0.,1.73,0.),2.64,3.34,false)
	for s: float in [-1.,1.]:
		part(entry,Vector3(s*7.99,1.72,.04),.62,9.68,.145,PALE_CLAY,"brickw")
		_crypt(pos(entry,s*4.93,.36,0.))
	for y: float in [5.73,10.88]:
		part(entry,Vector3(0,y,.07),16.7,.215,.142,PALE_CLAY,"brickw")
	_belfry(pos(f,-17.62,11.37,.49))
	_crossing(f)
	_apse(f)
	_church_site(f)


func _church_body(f: Transform3D,x: float,z: float,w: float,d: float,h: float) -> void:
	var q:=pos(f,x,0.,z)
	part(q,-U*.528,w+.035,2.31,d+.043,Color("968f83"),"stone")
	for j in 3:
		part(q,U*(j*.577),w+.095,.555,d+.095,MORTAR.darkened(.04*j),"stone")
	part(q,U*1.72,w,h-1.72,d,RED_CLAY,"brickw")
	part(q,U*1.69,w+.16,.095,d+.17,CLAY_GLAZE,"brick")
	part(q,U*(h-.143),w+.14,.175,d+.145,RED_CLAY.darkened(.091),"brickw")
	rect(q,w+.09,d+.09)


func _crypt(q: Transform3D) -> void:
	part(q,Vector3(0,0,.057),1.49,1.09,.083,JOINT,"stone")
	part(q,Vector3(0,.076,.109),1.23,.915,.067,RETURN,"enamel")
	for x: float in [-.677,.0,.677]:
		part(q,Vector3(x,.026,.148),.072,1.034,.058,MORTAR,"stone")
	part(q,Vector3(0,1.048,.11),1.77,.158,.17,Color("aa9c84"),"stone")
	sill(q,1.62,.24,MORTAR)


func _lancet(f: Transform3D,w: float,h: float,glazed:=true) -> void:
	var r:=.5*w
	var crown:=h-r
	var thick:=.203 if w<2. else .253
	arched_recess(pos(f,0.,-.03,.017),w+.052,h+.053,RETURN)
	if glazed:
		arched_recess(pos(f,0.,.04,.032),w-.07,h-.104,Color("34434a"))
		arched_recess(pos(f,0.,.04,.037),w-.07,h-.104,Color(.0,.0,.0),"av_glass")
		var n:=4 if h>3.1 else 2
		for j in range(1,n):
			part(f,Vector3(0.,j*crown/n,.081),w,.049,.048,CLAY_GLAZE,"enamel")
		part(f,Vector3(0.,.0,.084),.051,h,.059,CLAY_GLAZE,"enamel")
		part(f,Vector3(0.,crown,.078),w,.061,.071,CLAY_GLAZE,"enamel")
	for s: float in [-1.,1.]:
		part(f,Vector3(s*(r-.024),.0,.092),.075,crown+.015,.142,CLAY_GLAZE,"brick")
		part(f,Vector3(s*(r+thick*.5),.0,.123),thick,crown+.005,.275,PALE_CLAY,"brickw")
		part(f,Vector3(s*(r+thick*.56),.0,.17),thick*.34,crown,.237,IVORY,"brickw")
	arch_stones(pos(f,0,crown,-.006),r,thick,.293,PALE_CLAY,13)
	arch_stones(pos(f,0,crown,.032),r-.048,.067,.123,CLAY_GLAZE,10,"brick")
	sill(f,w+.51,.264,Color("978a7f"))


func _pediment(f: Transform3D,w: float,rise: float,d: float) -> void:
	var a:=f*Vector3(-.5*w,0.,.0)
	var b:=f*Vector3(.5*w,0.,.0)
	var p:=f*Vector3(0.,rise,.0)
	var back:=f.basis.z*d
	t.quad("brickw",a,b,p,p,RED_CLAY,Rect2(0.,0.,w,rise))
	t.quad("brickw",b-back,a-back,p-back,p-back,RED_CLAY,Rect2(0.,0.,w,rise))
	t.quad("brickw",a-back,a,p,p-back,PALE_CLAY,Rect2(0.,0.,d,w*.5))
	t.quad("brickw",b,b-back,p-back,p,PALE_CLAY,Rect2(0.,0.,d,w*.5))
	for s: float in [-1.,1.]:
		lintel(pos(f,0,0,.052),s*w*.25,rise*.5-.101,w*.5,-s*rise,.217,.132,PALE_CLAY,"brickw")


func _nave_roof(f: Transform3D,w: float,d: float,rise: float) -> void:
	for s: float in [-1.,1.]:
		var q:=pos(f,0,.0,0,PI if s<0 else .0)
		var a:=q*Vector3(-w*.5,0,d*.5)
		var b:=q*Vector3(w*.5,0,d*.5)
		var c:=q*Vector3(w*.5,rise,0)
		var h:=Vector2(d*.5,rise).length()
		t.quad("av_skin",a,b,c,q*Vector3(-w*.5,rise,0),Color(NAVE_SHEET,.81),Rect2(0.,0.,w,h))
		for y: float in [-.21,-.087]:
			part(q,Vector3(0,y,d*.5-.19),w,.138,.395,NAVE_SHEET,"metal")
	rod(f*Vector3(-.5*w,rise,.0),f*Vector3(.5*w,rise,0.),.123,NAVE_SHEET,"metal")


func _belfry(f: Transform3D) -> void:
	# Leave both sets of arched openings clear all the way through.
	var half:=2.491
	var r:=.796
	var spring:=9.21
	part(f,-U*.15,2.*half,5.14,2.*half,RED_CLAY,"brickw")
	part(f,U*4.743,5.09,.232,5.09,PALE_CLAY,"brickw")
	for s: float in [-1.,1.]:
		for u: float in [-1.,1.]:
			var x:=(half+r)*.5
			part(f,Vector3(x*s,4.938,x*u),half-r,5.784,half-r,RED_CLAY,"brickw")
	for i in 4:
		var q:=pos(f,0.,.0,0.,PI*.5*i)
		q=pos(q,0.,0.,half)
		# Crown spandrels in short vertical courses leave a clean curved void.
		for j in 17:
			var u:=-r+2.*r*(j+.5)/17.
			var base:=spring+sqrt(maxf(.0,r*r-u*u))
			part(q,Vector3(u,base,-.386),2.*r/17.+.001,10.72-base,.77,RED_CLAY,"brickw")
		arch_stones(pos(q,0.,spring,.0),r,.204,.139,PALE_CLAY)
		for s: float in [-1.,1.]:
			part(q,Vector3((r+.102)*s,4.952,.064),.205,spring-4.95,.139,PALE_CLAY,"brickw")
			part(q,Vector3((half-.15)*s,4.968,.033),.31,5.76,.112,PALE_CLAY,"brickw")
			part(q,Vector3((r+.353)*s,6.48,.047),1.12,.174,.104,PALE_CLAY,"brickw")
		part(q,Vector3(0.,10.67,.0),5.03,.095,.264,MORTAR,"stone")
	var cage:=f.origin+U*10.78
	for j in 11:
		var p:=cage+Vector3(cos(j*TAU/11.),0.,sin(j*TAU/11.))*1.867
		rod(p,p+U*2.83,.038,SLATE,"steel",6)
	for y in [.08,1.14,2.82]:ring(cage+U*y,U,1.867,.049,SLATE,"steel",22,5)
	for s: float in [-1.,1.]:
		rod(cage-R*1.9+B*(s*.38)+U*1.12,cage+R*1.9+B*(s*.38)+U*1.12,.06,SLATE,"steel",5)



func _crossing(f: Transform3D) -> void:
	var q:=pos(f,5.485,0.,.07)
	var w:=15.13
	var d:=17.92
	var h:=15.48
	# In the oblique aerial images the cross vault is still open. Keep the
	# inside below the parapets in shade and leave the top open to the sky.
	part(q,-U*.38,w+.16,2.1,d+.18,MORTAR,"stone")
	part(q,U*1.72,w,1.05,d,Color("483a32"),"brick")
	rect(q,w+.12,d+.12)
	for s: float in [-1.,1.]:
		part(q,Vector3(0,2.73,(d*.5-.38)*s),w,h-2.73,.76,RED_CLAY,"brickw")
		part(q,Vector3((w*.5-.38)*s,2.73,.0),.76,h-2.73,d-1.52,RED_CLAY,"brickw")
		var face:=pos(q,0.,0.,d*.5*s,PI if s<0. else .0)
		part(face,Vector3(0.,15.42,-.38),w+.13,.103,.89,MORTAR,"stone")
		part(face,Vector3(0.,1.716,.0),w+.096,.093,.173,CLAY_GLAZE,"brick")
		for side: float in [-1.,1.]:
			_lancet(pos(face,side*5.26,3.06,0.),1.284,5.07)
			part(face,Vector3(side*(w*.5-.223),1.72,.032),.454,13.775,.125,PALE_CLAY,"brickw")
			_crypt(pos(face,side*5.22,.393,.0))
		var port:=pos(face,0,0,1.144)
		part(port,Vector3(0.,-.28,-.603),6.486,2.02,1.207,MORTAR,"stone")
		part(port,Vector3(0.,1.72,-.607),6.43,11.38,1.216,RED_CLAY,"brickw")
		rect(pos(port,0,0,-.55),6.45,1.16)
		_pediment(pos(port,0.,13.1,.0),6.43,2.05,1.17)
		_lancet(pos(port,0.,1.81,0.),1.994,3.98,false)
		_lancet(pos(port,0.,8.72,0.),1.081,2.12,false)
		for edge: float in [-3.033,3.033]:
			part(port,Vector3(edge,1.74,.061),.396,11.44,.115,PALE_CLAY,"brickw")
		part(port,Vector3(0.,12.94,.054),6.512,.166,.146,PALE_CLAY,"brickw")
		var end:=pos(q,s*w*.5,0.,0.,s*PI*.5)
		part(end,Vector3(0.,15.42,-.403),d-.741,.103,.955,MORTAR,"stone")
		if s>0.:
			for u: float in [-4.16,0.,4.16]:
				arch_stones(pos(end,u,11.49,.0),1.755,.296,.074,PALE_CLAY)
				for m: float in [-1.,1.]:
					part(end,Vector3(u+m*1.901,11.24,.037),.457,.256,.078,PALE_CLAY,"brickw")


func _apse(f: Transform3D) -> void:
	# Three scalloped apses. The centre projects beyond both smaller
	# volumes. Build real window facets around the curve.
	for k in 3:
		var middle:=k==1
		var r:=3.458 if middle else 2.343
		var x:=17.888 if middle else 14.457
		var z:=(k-1)*5.128
		var q:=pos(f,x,0.,z,PI*.5)
		var rear:=x-12.997
		part(q,Vector3(0.,-.28,-rear*.5),2.*r,2.,rear,MORTAR,"stone")
		part(q,Vector3(0.,1.72,-rear*.5),2.*r,7.36,rear,RED_CLAY,"brickw")
		rect(pos(q,0,0,-rear*.5),2.*r,rear)
		obstacle(q.origin,r,16)
		var n:=9 if middle else 7
		for j in n:
			var a:=PI*((j+.5)/n-.5)
			var face:=pos(q,0.,0.,0.,a)
			var edge:=r*cos(.5*PI/n)
			var w:=2.*r*sin(.5*PI/n)
			face=pos(face,0.,0.,edge)
			part(face,Vector3(0.,-.31,-.259),w+.029,2.052,.519,MORTAR,"stone")
			part(face,Vector3(0.,1.72,-.31),w+.051,7.34,.62,RED_CLAY,"brickw")
			part(face,Vector3(0.,1.68,.012),w+.08,.087,.134,CLAY_GLAZE,"brick")
			part(face,Vector3(0.,8.92,.012),w+.076,.158,.185,CLAY_GLAZE,"brickw")
			var u:=face*Vector3(-w*.5,9.078,0.)
			var v:=face*Vector3(w*.5,9.078,0.)
			t.quad("brickw",u,v,q.origin+U*9.078,q.origin+U*9.078,RED_CLAY.darkened(.2),Rect2(0,0,w,r))
			if (middle and j in [1,4,7]) or (not middle and j==3):
				_lancet(pos(face,0.,3.12,.0),w-.22,4.732)
				_crypt(pos(face,0.,.341,.0))


func _brick_pallet(q: Transform3D,n: int) -> void:
	part(q,-U*.16,1.21,.31,1.001,WOOD,"wood")
	for row in n:
		var shift:=.087 if row%2==1 else -.087
		for j in 3:
			part(q,Vector3(shift+(j-1)*.357,.15+.174*row,.0),.348,.163,.965,RED_CLAY.lightened(dice.randf_range(.0,.124)),"brickw")
	var h:=.15+.174*n
	for s: float in [-1.,1.]:
		part(q,Vector3(s*.326,.121,.0),.026,h-.114,.991,JOINT,"steel")
	rect(q,1.255,1.03)


func _church_site(f: Transform3D) -> void:
	var grey:=Color("858f92")
	for pair: Array in [
		[Vector2(-91.7,26.8),Vector2(-62.5,33.8)],
		[Vector2(-57.4,35.04),Vector2(52.5,61.55)],
		[Vector2(52.5,61.55),Vector2(64.13,-17.32)],
		[Vector2(65.48,-26.31),Vector2(69.61,-47.27)],
		[Vector2(-91.7,26.8),Vector2(-72.46,-18.34)],
		[Vector2(-69.55,-25.15),Vector2(-61.48,-43.27)],
	]:
		sheet_run(f,pair[0],pair[1],1.66,grey)
	# Temporary brown-roofed cabin, seen to the left of the narthex.
	var cabin:=on_ground(f,-44.18,26.32,-.047)
	part(cabin,-U*.571,9.78,.806,4.19,CAST,"stone")
	part(cabin,U*.221,9.71,2.51,4.14,Color("b19c77"),"plaster")
	shed_roof(pos(cabin,0.,2.74,.0),10.232,4.64,1.4,Color("74564c"))
	rect(cabin,9.81,4.29)
	for x: float in [-3.3,-1.2,3.36]:
		window(pos(cabin,x,.958,2.081),1.24,1.31,2,.794)
	doors(pos(cabin,1.2,.29,2.074),1.18,2.186,1,COCOA,1.076,1.85)
	flight(pos(cabin,1.194,0.,2.091),1.82,.586,2,.145,CAST,false)
	for p: Vector2 in [Vector2(-27.,7.1),Vector2(-28.,8.55),Vector2(-29.5,8.52),
			Vector2(-39.6,-4.32),Vector2(-41.12,-4.17),Vector2(-42.48,-4.02),
			Vector2(31.,-7.5),Vector2(31.3,-6.27),Vector2(31.47,-5.1)]:
		_brick_pallet(on_ground(f,p.x,p.y,dice.randf_range(-.23,.26)),dice.randi_range(3,6))
	# Short stacks of formwork on the yard side of the west door.
	for j in 5:
		var stack:=on_ground(f,-32.+.02*j,6.14,.36)
		part(stack,U*(.081*j),1.417,.072,3.47,WOOD.darkened(.04*j),"planks")
		if j==0:rect(stack,1.42,3.48)
