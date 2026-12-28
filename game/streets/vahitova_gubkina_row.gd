extends "res://game/streets/vahitova_gubkina_flats.gd"
## Short blocks by the heating centre, the modern estate on Tolstogo and
## the projecting bays of the first five-storey buildings on Naberezhnaya.

func _gu_flat_plan(b: Dictionary,w: float,side: int) -> Array:
	var schedule := []
	var key: String = b.ks
	if side>=2:
		if key=="ag19" and side==3:
			# The back fourteen metres meet the adjoining wing of No. 17.
			return [[-2.37,14.754,"blank"]]
		if key=="ag15" and side==2:return [[.0,w,"blank"]]
		if key=="ag19" and side==2:
			return [[-5.7,7.99,"blank"],[-1.03,1.98,"room"],[4.84,9.52,"blank"]]
		if key=="ag15":return [[-4.1,5.63,"blank"],[.71,2.77,"slit"],[5.8,4.76,"blank"]]
		if key=="to12":
			return [[-5.66,4.4,"blank"],[-.52,5.16,"+OOOORRRRR"],[5.76,4.201,"blank"]]
		if key=="ag3" or key=="na10":
			return [[.0,w-.076,"blank"]]
		if key=="ag21":
			return [[-7.02,4.47,"blank"],[-3.4,2.36,"slit"],[.341,3.98,"blank"],[6.1,5.43,"+PPPPP"]]
		if key=="sh84":
			return [[-.61,4.93,"room"],[-5.47,5.53,"blank"],[5.72,5.31,"blank"]]
		if key in ["ag21a","sc4"]:
			return [[-.412,w*.56,"blank"]]
		return []
	var front := side==0
	var access := front if key in ["na10","ag21a","ag15"] else not front
	if access:
		for u: float in b.ks_doors:
			schedule.append([u if front else -u,2.971 if key!="na10" else 3.223,"door"])
	if key=="na10":
		# Each yellow stair tower is flanked by a broad gallery with a
		# repeated blue rhombus below the white sash frames.
		for u in [-37.557,-27.72,-15.253,-5.477,5.971,15.752,27.14,36.891] if front else [-30.3,-13.6,10.48,30.26]:
			schedule.append([u,6.442 if front else 5.769,"+MMMMM"])
	elif key=="ag3":
		for u in [-28.12,-12.51,3.51,20.06,29.3] if front else [-17.15,-3.04,13.69]:
			schedule.append([u,5.99,"+YYKYW" if u<6. else "+YYYYW"])
	elif key=="sc4":
		for u in [-18.61,-15.11,-7.42,.84,4.41,12.41,15.89] if front else [-16.73,-10.07,15.948]:
			schedule.append([u,3.371,["+LWLAK","+LLWLA","+WSLLL","~LLAA"][schedule.size()%4]])
	elif key=="ag21":
		for u in [-41.91,-32.41,-18.05,-6.76,6.48,20.73,34.91,42.01] if front else [-39.61,-24.86,-18.,-7.04,4.57,18.43,28.69,41.676]:
			schedule.append([u,6.26,"+PPPPP"])
	elif key=="ag21a":
		if front:
			for u in [-17.675,-4.214,8.243,18.17]:
				schedule.append([u,5.826 if u<17. else 4.93,"+WWAWS" if u<.0 else "+WAWWW"])
		else:
			schedule.append([1.764,2.87,"door"])
			for u in [-16.45,-8.7,10.32,16.78]:
				schedule.append([u,5.941,"+WAWSW"])
	elif key=="ag19":
		if front:schedule.append([15.317,2.78,"door"])
		for u in [-16.3,-8.23,9.36] if front else [-15.02,1.836,16.942]:
			schedule.append([u,5.418,"+AAAWA"])
	elif key=="sh84":
		for u: float in b.ks_doors:
			if front:schedule.append([u,3.64,"slit"])
		for u in [-51.112,-35.87,-30.37,-11.89,-6.39,9.534,15.025,29.16,34.66,50.681] if front else [-34.57,-11.67,9.12,32.66]:
			schedule.append([u,5.196,"+RRRRR"])
	elif key=="to12":
		for u in [-29.224,-7.946,15.677,30.51] if front else [-30.865,-14.05,10.954,30.74]:
			schedule.append([u,5.147,"+OOORRRRRR"])
		if front:
			for u in [-18.44,4.837,23.378]:
				schedule.append([u,2.798,"slit"])
	return schedule

func _gu_spots(f: Transform3D) -> void:
	# Two groups of satellite dishes on the western gable.
	for q: Vector3 in [Vector3(-6.34,4.22,.13),Vector3(-5.41,4.14,.21),
			Vector3(-4.44,4.29,.29),Vector3(4.24,4.837,-.31),
			Vector3(5.11,4.67,-.39),Vector3(5.,3.72,-.34),Vector3(6.14,4.235,-.28)]:
		var tripod := pos(f,q.x,q.y,.061)
		var dish := pos(tripod,.0,.061,.676,q.z)
		dish.basis=dish.basis.rotated(dish.basis.x,-.412)
		rod(tripod.origin-U*.246,dish.origin,.036,ZINC,"steel",7)
		rod(tripod.origin+U*.17,dish.origin,.029,ALU,"steel",7)
		ball(dish.origin,Vector3(.391,.391,.061),IVORY,"enamel",12,dish.basis)
		var horn := dish*Vector3(0,-.116,.351)
		rod(dish*Vector3(.0,-.339,.0),horn,.018,ALU,"steel",7)
		ball(horn,Vector3(.043,.061,.054),MILK,"enamel",7,dish.basis)

func _gu_rooftop(f: Transform3D,w: float,d: float,h: float,key: String) -> void:
	var count := maxi(2,roundi(w/11.19))
	for i in count:
		var x := w*((i+.63)/count-.5)
		var z := d*.194 if i%2 else -d*.192
		var vent := pos(f,x,h+.031,z)
		add_part("flue" if key in ["ag19","ag21a"] else "ventilator",vent.scaled_local(Vector3(1.63,.65,1.401)))
	if key=="to12":
		for x in [-22.,1.16,25.61]:
			part(f,Vector3(x,h,.0),5.276,2.345,4.487,GU_LIGHT,"plaster")
			part(f,Vector3(x,h+2.297,.0),5.546,.141,4.82,PEWTER,"metal")
			for s: float in [-1.,1.]:
				var side := pos(f,x,.0,2.247*s,PI if s<0. else .0)
				for i in 3:grating(side,(i-1)*1.413,h+1.473,1.229,.446)
	if key=="ag17" or key=="ag19":
		rod(f*Vector3(-w*.26,h+.05,.0),f*Vector3(-w*.26,h+3.146,.0),.032,PEWTER,"metal",7)

func _gu_flat(b: Dictionary) -> void:
	var key: String=b.ks
	var f := block_frame(b)
	var w: float=b.ks_frame[2]
	var d: float=b.ks_frame[3]
	var desc: Array=GU_FLATS[key]
	var h := float(desc[3])+FLAT_H*int(b.lv)+.391
	rect(f,w,d)
	for j in 4:
		var g := frame_at(f,w,d,j)
		var width := w if j<2 else d
		var axes := _gu_flat_plan(b,width,j)
		var marker := INF
		if j==2:marker=width*.5-.951
		if j==0 and key in ["ag15","ag3","na10"]:marker=-width*.5+1.216
		if j==0 and key=="ag21a":marker=-12.81
		_gu_flat_face(b,g,width,axes,3.236 if key!="sc4" else 2.873,marker,key in ["sc4","ag21","sh84","to12"])
		if key=="ag19" and j==2:_gu_spots(g)
		if key=="ag15" and j==3:_gu_escape(g,2.871,h+.08)
		if key=="to12" and j==0:
			for x in [-18.44,4.837,23.378]:
				# Lilac returns on the stair towers turn into a shallow arch.
				var a := g*Vector3(x-2.61,h-2.44,.242)
				for i in 12:
					var v := PI-(i+1)*PI/12.
					var p := g*Vector3(x+2.61*cos(v),h-2.44+1.786*sin(v),.242)
					rod(a,p,.166,Color("beadba"),"plaster",7)
					a=p
	flat_cap(outline(b),b.y+h-.061,Color(b.roof))
	if key in ["ag21a","ag21","ag3","ag15","na10"]:
		var rise := 1.316 if key=="ag21a" else (.796 if key=="ag21" else .461)
		roof(f,w,d,h+.134,rise,Color(b.roof),true,Color(desc[0]),.276)
	_gu_rooftop(f,w,d,h,key)

func _gu_sc9(b: Dictionary) -> void:
	# The inside of the bend is the entrance side. The two slanted
	# segments have separate origins, directions and entrance piers.
	var f := block_frame(b)
	var poly := outline(b)
	t.block(poly)
	var h := .942+FLAT_H*5.+.388
	for e in elevations(poly,b.y):
		var g: Transform3D=e[0]
		var w: float=e[1]
		var p := f.affine_inverse()*g.origin
		var dir := f.basis.inverse()*g.basis.z
		var axes := []
		var marker := INF
		if dir.z>.73 and w>40.:
			var c := f.basis.inverse()*g.basis.x
			var us := [-45.19,-32.18,-16.36,-4.38] if p.x<.0 else [9.67,24.22,38.85]
			for u: float in us:axes.append([(u-p.x)/c.x,2.997,"door"])
			for i in range(1,us.size()):
				var x: float = ((us[i]+us[i-1])*.5-p.x)/c.x
				axes.append([x-1.719,3.337,"+LLKLA"])
				axes.append([x+1.719,3.337,"+LWLWA"])
			marker=4.034 if p.x<.0 else -w*.5+1.391
		elif dir.z<-.72 and w>40.:
			for i in 4:
				var x := w*((i+.5)*.25-.5)
				axes.append([x-1.678,3.293,"+LLLKA"])
				axes.append([x+1.679,3.294,"+WLALS"])
		elif dir.z>.82 and p.x>42.:
			axes.append([-.81,5.36,"+LLWLA"])
		elif w>11.:
			axes=[[-3.91,4.083,"blank"],[4.91,4.107,"blank"]]
			marker=-w*.5+1.26
		else:axes=[[.0,w-.023,"blank"]]
		_gu_flat_face(b,g,w,axes,3.061,marker,true)
		if w>28. and dir.z>.5:
			# The blue watertable is heavily patched next to the doors.
			for i in 32:
				var u := wear.randf_range(-w*.5+.384,w*.5-.384)
				var y := wear.randf_range(.067,.711)
				part(g,Vector3(u,y,.061),wear.randf_range(.031,.271),wear.randf_range(.077,.186),.019,
					PUTTY if i%4 else Color("506f9d"),"stone")
	flat_cap(poly,b.y+h,Color(b.roof))
	for q: Vector2 in [Vector2(-39.,7.),Vector2(-27.,-.41),Vector2(-14.,-10.14),
			Vector2(-.42,-14.61),Vector2(12.,-12.14),Vector2(25.,-9.),Vector2(38.,-6.21)]:
		add_part("ventilator",pos(f,q.x,h,q.y).scaled_local(Vector3(1.527,.743,1.292)))

func _gu_ag17(b: Dictionary) -> void:
	var f := block_frame(b)
	var poly := outline(b)
	t.block(poly)
	var h := .747+FLAT_H*5.+.37
	for e in elevations(poly,b.y):
		var g: Transform3D=e[0]
		var w: float=e[1]
		var p := f.affine_inverse()*g.origin
		var dir := f.basis.inverse()*g.basis.z
		var axes := []
		var marker := INF
		if dir.z>.75 and w>40.:
			for x: float in b.ks_doors:axes.append([x-p.x,2.913,"door"])
			for x: float in [-30.09,-14.63,1.217,15.512]:
				axes.append([x-p.x,5.828,"+WAWWA"])
			marker=-w*.5+1.442
		elif dir.z<-.77:
			for x: float in [-24.31,-12.961,5.776,23.543]:
				axes.append([p.x-x,6.212,"+WSDWA"])
			part(g,Vector3(.0,h-.108,.061),w,.167,.196,MILK,"brickw")
		elif p.x>18. and dir.z>.66:
			axes=[[.0,w,"blank"]]
		elif p.x>19. and w<5.:
			axes=[[0.,w,"blank"]]
		_gu_flat_face(b,g,w,axes,3.208,marker,false)
	flat_cap(poly,b.y+h,Color(b.roof))
	_gu_rooftop(pos(f,-2.671,.0,-1.471),62.28,13.664,h,"ag17")

func _gu_service15(b: Dictionary) -> void:
	# Low horizontal sandwich panels and exposed upper ribbon glazing.
	var f := block_frame(b)
	var w: float=b.ks_frame[2]
	var d: float=b.ks_frame[3]
	const GREY := Color("605e5a")
	const TAN := Color("c2a780")
	const H := 7.182
	rect(f,w,d)
	for j in 4:
		var g := frame_at(f,w,d,j)
		var width := w if j<2 else d
		watertable(g,width,.488,PEWTER)
		var doors_ := []
		if j==3:doors_=[[4.73,2.691,"door"],[-5.94,3.816,"bay"]]
		elif j==0:doors_=[[-2.1,4.219,"bay"]]
		for a in _slot_plan(width,doors_,4.71):
			var x: float=a[2]
			var low: float=a[0]
			var high: float=a[1]
			var upper := (j in [0,3] and x> -5.8) or j==1
			var win := minf(2.932,high-low-.436)
			plane(g,low,high,.488,1.742,GREY,"cassette")
			plane(g,low,high,1.742,3.271,TAN,"cassette")
			plane(g,low,high,3.271,3.764,GREY,"cassette")
			if upper and win>.903:
				opening(g,low,high,3.764,5.25,x,3.829,win,.976,GREY,"cassette",2)
			else:plane(g,low,high,3.764,5.25,GREY,"cassette")
			plane(g,low,high,5.25,5.834,TAN,"cassette")
			plane(g,low,high,5.834,6.432,GREY,"cassette")
			plane(g,low,high,6.432,H,TAN,"cassette")
			if a[3]=="door":
				_sh_low_door(g,x,GREY)
			if a[3]=="bay":
				part(g,Vector3(x,.0,.048),high-low-.119,3.314,.173,SMOKE,"enamel")
				part(g,Vector3(x,.0,.109),high-low-.268,3.172,.152,Color("665749"),"sov_folded")
				for k in 6:part(g,Vector3(x,.334+k*.451,.194),high-low-.278,.035,.038,GREY,"steel")
		part(g,Vector3(0,H-.049,.039),width+.291,.111,.267,GREY,"metal")
		if j==3:
			porch_marker(g,"АГАДУЛЛИНА","15с1",2.323,2.841)
			_gu_escape(g,8.633,H)
			gas_pipe(g,width,5.061,-1)
	roof(f,w,d,H+.073,.467,Color(b.roof),false,TAN,.298)
