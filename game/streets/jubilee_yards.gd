extends "res://game/streets/jubilee_facades.gd"
## Short blocks by the upper park gate. Doorways and paving share the
## same measured offsets in photo_jubilee.py.

func _hotel(f: Transform3D,w: float,d: float) -> void:
	var paint := Color("d4b8a4")
	var h := 7.086
	for side in 4:
		var e := frame_at(f,w,d,side)
		var width := w if side<2 else d
		var columns := 4 if side<2 else 2
		var pitch := width/columns
		_base(e,width,h,.758,Color("695545"))
		for j in 2:
			var y := .758+j*3.164
			for i in columns:
				var u := (i-(columns-1)*.5)*pitch
				var offset := 0.
				if not side and j==1:
					if i==0:offset=.835
					if i==1:offset=.387
					if i==2:offset=-.306
					if i==3:offset=-.688
				if not side and not j:
					if i==0:offset=-.646
					if i==1:offset=.752
				if side==2 and j==0:
					plane(e,u-.5*pitch,u+.5*pitch,y,y+3.164,paint,"plaster")
				else:
					opening(e,u-.5*pitch,u+.5*pitch,y,y+3.164,u+offset,y+.781,
							1.263 if not side and i==0 else 1.686,1.474,paint,"plaster",0)
			if not side:
				var points := [-7.964,-3.789,1.119,8.126] if j else [-3.278,-.216,3.951]
				for x: float in points:ac(pos(e,x,y+1.918,.264))
		for s: float in [-1.,1.]:downpipe(e,s*(width*.5-.146),h)
	roof(f,w,d,h,2.25,Color("42393a"),true,MILK,.525)
	var p := pos(f,0,0,d*.5)
	var door := pos(p,-5.,0,.062)
	gas_pipe(p,w,3.257,1)
	flight(door,2.632,1.461,5,.149,Color("726a62"))
	doors(pos(door,0,.745,.017),1.393,2.291,2,FRAME,1.394,2.04)
	# The dark entrance canopy is a steel arch with two curved edge tubes.
	var prev := Vector3.ZERO
	for i in 15:
		var alpha := (i-7)*.177
		var q := door*Vector3(1.196*sin(alpha),2.868+.871*cos(alpha),1.571)
		var span := door.basis.z*1.58
		if i:
			t.quad("metal",prev,q,q-span,prev-span,COCOA,Rect2(0,0,.267,1.826))
			t.quad("metal",q,prev,prev-span,q-span,SLATE,Rect2(0,0,.267,1.826))
			rod(prev,q,.043,SLATE,"steel",6)
			rod(prev-span,q-span,.036,SLATE,"steel",6)
		if i%7==0:rod(q,q-span,.045,SLATE,"steel")
		prev=q
	for s: int in [-1,1]:
		var a := door*Vector3(1.134*s,3.136,1.565)
		rod(a,a-door.basis.z*1.56-U*.627,.027,GRAPHITE,"steel")
	var board := pos(p,.454,3.829,.115)
	part(board,-U*.38,3.937,.643,.092,Color("c3b39f"),"enamel")
	inscription(pos(board,0,-.014,.054),"ГОСТИНИЦА",3.778,.471,INDIGO)
	inscription(pos(p,-7.135,3.718,.106),"Астория",1.922,.41,CRIMSON)
	porch_marker(p,"ДОБРОЛЮБОВА","29",7.44,2.91)
	entry_light(door,0,3.39,.754)
	add_part("ventilator",pos(f,-1.23,h+1.683,-.44))

func _apartments(f: Transform3D,w: float,d: float) -> void:
	var h := 15.09
	var brick := Color("bfb4a1")
	for side in 4:
		var m := frame_at(f,w,d,side)
		var wide := w if side<2 else d
		_base(m,wide,h,.69,Color("716659"))
		if side>1:
			plane(m,-wide*.5,wide*.5,.69,h,brick,"brickw")
			for y: float in [.791,14.58]:
				part(m,Vector3(0,y,.009),wide+.014,.163,.047,PUTTY,"brickw")
			if side==3:continue
			grating(m,-wide*.311,.227)
			for j in 4:
				add_part("cable",pos(m,-wide*.41,2.672+j*2.88,.159))
			continue
		var bays := [-13.71,-9.57,-5.734,-2.015,2.117,5.539,8.446,11.33,14.58]
		if side:bays=[-13.764,-10.475,-7.12,-4.047,-1.341,1.427,4.629,7.88,10.941,14.19]
		for j in 5:
			var y := .69+j*FLAT_H
			for i in bays.size():
				var x: float = bays[i]
				var edge0: float = -wide*.5 if not i else (bays[i-1]+x)*.5
				var edge1: float = wide*.5 if i==bays.size()-1 else (bays[i+1]+x)*.5
				var stair := side==0 and i in [1,7]
				var bay := side==1 and i in [0,3,6,9]
				if stair and j==0:
					plane(m,edge0,edge1,y,y+FLAT_H,brick,"brickw")
					entry(pos(m,x,0,.051),2.68,LAPIS,4,1.429,Color("505756"),false)
				elif stair:
					opening(m,edge0,edge1,y,y+FLAT_H,x,y+.18,1.13,1.68,brick,"brickw",0)
				else:
					var broad := i%3==0 or bay
					opening(m,edge0,edge1,y,y+FLAT_H,x,y+.744,
							1.981 if broad else 1.423,1.447,brick,"brickw",2 if broad else 0)
					if bay and j>0:
						var colour: Color = [MILK,Color("638574"),Color("7d858a"),PUTTY][(i+j)%4]
						balcony(pos(m,x,y,.007),2.86,colour,"vinyl" if (j+i)%3 else "aluminium",j==4)
		gas_pipe(m,w,3.344)
		for s: int in [-1,1]:downpipe(m,(w*.5-.442)*s,h)
		for i in 7:grating(m,(-.5+i/6.)*(w-2.),.259)
		part(m,Vector3(0,h-.245,.058),w+.18,.263,.151,TAUPE,"stone")
	roof(f,w,d,h,.557,Color("767471"),true,MILK,.31)
	for k in 6:add_part("ventilator",pos(f,-13.3+k*5.48,h+.152,.889 if k%2 else -1.26))
	porch_marker(f,"ДОБРОЛЮБОВА","27",13.11,2.627,d*.5+.112)

func _sheet(f: Transform3D,a: float,b: float,z: float,h: float,c: Color) -> void:
	var n := maxi(1,ceili(absf(b-a)/2.535))
	for i in n:
		var p := ground_frame(f,lerpf(a,b,float(i)/n),z).origin
		var q := ground_frame(f,lerpf(a,b,float(i+1)/n),z).origin
		var tilt := p.direction_to(q)
		var outward := tilt.cross(U).normalized()
		var e := Transform3D(Basis(tilt,outward.cross(tilt),outward),(p+q)*.5)
		var wide := p.distance_to(q)
		part(e,-U*.139,wide+.023,h+.141,.057,c,"metal")
		part(e,Vector3(0,h,.0),wide+.042,.064,.081,c.lightened(.064),"enamel")
		part(e,Vector3(-wide*.5,-.211,-.017),.076,h+.301,.109,APRON,"steel")
		t.rail(Town.v2(p),Town.v2(q),minf(q.y,p.y)-.281,maxf(q.y,p.y)+h)

func _maintenance(f: Transform3D) -> void:
	# Two distinctly different pitched roofs are visible beyond the
	# blue gates. They sit below the large college workshop across the
	# seam between the two terrain grids.
	var hall := ground_frame(f,40.86,-2.974)
	var wide := 29.63
	var depth := 12.06
	rect(hall,wide,depth)
	part(hall,-U*2.871,wide,7.44,depth,Color("946146"),"brick")
	roof(hall,wide,depth,4.569,2.073,Color("87979d"),true,MILK,.387)
	var m := pos(hall,0,0,depth*.5)
	part(m,Vector3(0,4.066,.048),wide+.06,.547,.158,Color("73513e"),"metal")
	for i in 4:
		var x := (i-1.49)*6.607
		if i<3:_gate(m,x,4.167,3.8,i)
		else:window(pos(m,x,2.356,.096),3.051,1.203,2,.847)
		downpipe(m,x-2.667,4.616)
	var annexe := ground_frame(f,53.242,-31.534)
	rect(annexe,16.854,17.33)
	part(annexe,-U*2.37,16.854,6.061,17.33,Color("8d8377"),"footing")
	roof(annexe.rotated_local(U,PI*.5),17.33,16.854,3.691,1.851,Color("6d7f87"),false,PUTTY,.31)
	for u: float in [-5.77,.0,5.77]:_gate(pos(annexe,0,0,8.666),u,3.619,3.114,1)
	var kiosk := ground_frame(f,38.921,7.591)
	rect(kiosk,10.664,5.091)
	part(kiosk,-U*1.117,10.664,4.143,5.091,Color("8b8b84"),"metal")
	part(kiosk,U*3.026,10.987,.186,5.533,Color("666560"),"metal")
	var door := pos(kiosk,1.821,0,2.548)
	_gate(door,0,3.212,2.824,2)
	var breaker := pos(door,-3.04,2.396,.167)
	part(breaker,Vector3.ZERO,.419,.501,.284,PEWTER,"steel")
	part(breaker,Vector3(0,.141,.174),.216,.165,.058,CREAM,"paint")
	for i in 3:
		var a := breaker*Vector3((i-1)*.142,.347,.091)
		rod(a,a+U*(.703+i*.13),.011,GRAPHITE,"steel",5)
	for i in 5:plant(f,29.609+wear.randf_range(-.7,.7),5.449+1.393*i,2.98,2.811)

func _flowers(f: Transform3D) -> void:
	# The tall gold cluster is seasonal like the beds on the boulevard.
	var shoots: Array = []
	var colours: Array = []
	for x: float in [-5.421,-3.33,-2.14,-1.03,1.671,6.077]:
		for i in 11:
			var q := ground_frame(f,x+wear.randf_range(-.59,.671),15.39+wear.randf_range(-.228,.293))
			var h := wear.randf_range(.882,1.434) if x<0. else wear.randf_range(.456,.865)
			shoots.append(q.rotated_local(U,wear.randf_range(-PI,PI)).scaled_local(Vector3(.667,h,.693)))
			colours.append(Color(.238,wear.randf(),wear.randf()))
	t.many(preload("res://game/boulevard.gd").blossoms(),shoots,colours,94.,false)

func _service_yard(f: Transform3D) -> void:
	# Return wall seen from the north-east entrance. The blue fence
	# terminates at the garage door, clear of the pavement along it.
	var blue := Color("2c4d93")
	var brown := Color("4a312c")
	_sheet(f,-14.5,3.417,14.683,2.11,brown)
	_sheet(f,5.174,14.39,14.683,2.11,brown)
	var gate := ground_frame(f,4.297,14.683)
	part(gate,-U*.101,1.778,1.993,.089,WINE,"metal")
	t.rail(Town.v2(gate*Vector3(-.879,0,0)),Town.v2(gate*Vector3(.879,0,0)))
	var prev := Vector3.ZERO
	for k in 17:
		var theta := (k-8)*.127
		var p := gate*Vector3(sin(theta)*1.046,1.491+.734*cos(theta),.064)
		if k:rod(prev,p,.042,GRAPHITE,"steel")
		if k%2==0:ring(p-U*.08,gate.basis.z,.071,.011,SILVER,"steel",9,4)
		prev=p
	for side: int in [-1,1]:
		part(gate,Vector3(side*.831,-.097,.063),.062,1.896,.071,GRAPHITE,"steel")
		for i in 4:
			var p := gate*Vector3(side*(.091+i*.132),.762+i*.093,.087)
			rod(gate*Vector3(0,.381,.086),p,.015,SLATE,"steel",5)
			ring(p,gate.basis.z,.085,.012,SLATE,"steel",10,4)
	part(gate,Vector3(1.089,1.329,.079),.456,.214,.052,CREAM,"enamel")
	for i in 18:
		if i in [11,12,13]:continue
		plant(f,-13.11+1.439*i,15.224,1.19,wear.randf_range(.588,.911))
	_flowers(f)
	var wall := ground_frame(f,21.891,14.564)
	part(wall,-U*1.192,15.02,4.037,.432,Color("9f9081"),"footing")
	part(wall,U*2.831,15.087,.164,.591,TAUPE,"stone")
	rect(wall,15.03,.453)
	_sheet(f,29.434,46.048,14.557,2.094,blue)
	for u: float in [32.971,36.73,40.172,43.829]:
		var p := ground_frame(f,u,14.619)
		part(p,-U*.113,.078,2.287,.073,SLATE,"steel")
		var q := p*Vector3(.171,.873,.098)
		rod(q,q+U*.328,.016,SLATE,"steel",7)
	_maintenance(f)
	# The transformer enclosure and the brick outbuilding stand behind
	# the high gas line, several metres off the pedestrian axis.
	var shed := ground_frame(f,52.931,11.021)
	rect(shed,13.84,7.114)
	part(shed,-U*1.364,13.84,4.604,7.114,Color("a96d4e"),"brick")
	roof(shed,13.84,7.114,3.24,.45,Color("375751"),false,Color("87644c"),.255)
	part(shed,Vector3(0,2.968,3.598),14.277,.336,.167,Color("26554e"),"metal")
	var door := pos(shed,-6.938,0,0,-PI*.5)
	_gate(door,0,2.734,2.73,2)
	part(door,Vector3(2.099,1.709,.065),.313,.262,.074,GOLD,"enamel")
	var post_a := ground_frame(f,20.44,14.941).origin
	var post_b := ground_frame(f,35.88,14.967).origin
	for p in [post_a,post_b]:
		rod(p,p+U*4.429,.064,SEAM,"steel")
		obstacle(p,.099,7)
	rod(post_a+U*4.233,post_b+U*4.233,.061,SEAM,"steel")
	for k in 19:
		var p := (post_a+U*4.261).lerp(post_b+U*4.261,k/18.)
		rod(p,p+U*.164+f.basis.z*.173,.017,SEAM,"steel",6)

func _argo(f: Transform3D,w: float,d: float) -> void:
	var c := Color("cfbfa5")
	for side in 4:
		var m := frame_at(f,w,d,side)
		var width := w if side<2 else d
		_base(m,width,6.562,.74,TAUPE)
		plane(m,-width*.5,width*.5,.74,6.562,c,"brickw")
		if not side:
			var u := w*.5-4.137
			window(pos(m,u,3.84,.046),1.386,1.624,1,1.391,GRAPHITE)
			var sign_ := pos(m,1.253,5.196,.095)
			part(sign_,-U*.463,3.32,1.179,.092,Color("e5c4c0"),"enamel")
			inscription(pos(sign_,0,.113,.067),"«АРГО»",2.817,.458,Color("7c425e"))
			for i in 29:
				part(m,Vector3((i-14)*.721,6.089,.052),.069,.332,.078,Color("c4b498"),"brickw")
			var p := pos(m,5.201,0,.056)
			doors(p,1.334,2.542,1,COCOA,1.244)
		part(m,Vector3(0,2.921,.015),width+.158,.219,.149,WINE if side in [2,3] else BUFF,"enamel")
		part(m,Vector3(0,6.417,.035),width+.169,.178,.174,MILK,"stone")
	roof(f,w,d,6.571,.713,Color("747875"),false,c)
	_service_yard(f)
