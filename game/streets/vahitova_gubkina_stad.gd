extends "res://game/streets/vahitova_gubkina_row.gd"
## Both returns of the five- and six-storey blocks appear in project
## 5100008546. The five + three entrances follow the black plan arrows.
## The two-piece yellow canopy sits on the opposite side of No. 3.

func _gu_stad1(b: Dictionary) -> void:
	var f := block_frame(b)
	var poly := outline(b)
	t.block(poly)
	var h := .941+6.*FLAT_H+.361
	for e in elevations(poly,b.y):
		var g: Transform3D=e[0]
		var w: float=e[1]
		var p := f.affine_inverse()*g.origin
		var dir := f.basis.inverse()*g.basis.z
		var axes := []
		var marker := INF
		if dir.x>.92 or dir.z>.92:
			axes=[[-20.218,5.219,"~WASWW"],[-14.857,5.234,"+SWSWWA"],[-9.5,5.221,"+AWSAWW"],
				[-4.34,4.089,"red"],[-.007,4.424,"red"],[4.621,4.29,"red"],
				[10.33,5.215,"+WWAWSW"],[15.678,5.213,"+AWWSAA"],[20.971,5.148,"+WSSAWA"]]
			# The recess between the red window strips carries a rainwater
			# leader. The two sides of the elbow share the same cornice.
			downpipe(g,-6.715,h)
		elif dir.x<-.92 and w>24.:
			for z in [-15.88,2.76]:axes.append([z-p.z,2.931,"door"])
			axes.append([-6.08-p.z,5.418,"~SWWSW"])
			marker=-w*.5+1.53
		elif dir.z<-.92 and w>23.:
			for x in [-17.32,1.81,5.72]:axes.append([p.x-x,2.931,"door"])
			axes.append([p.x+8.1,5.312,"~WAWAA"])
			axes.append([p.x+21.025,4.136,"~WWWAW"])
			marker=w*.5-1.595
		else:
			axes=[[.0,w*.51,"blank"]]
			marker=-w*.5+1.241
		_gu_flat_face(b,g,w,axes,2.912,marker,w>27.)
	flat_cap(poly,b.y+h,Color(b.roof))
	_gu_rooftop(pos(f,.0,0.,17.65),47.81,11.21,h,"st1")
	_gu_rooftop(pos(f,17.588,.0,-5.627,-PI*.5),35.44,12.58,h,"st1")

func _gu_stad3(b: Dictionary) -> void:
	var f := block_frame(b)
	var poly := outline(b)
	t.block(poly)
	var h := .965+5.*FLAT_H+.451
	for e in elevations(poly,b.y):
		var g: Transform3D=e[0]
		var w: float=e[1]
		var p := f.affine_inverse()*g.origin
		var dir := f.basis.inverse()*g.basis.z
		var axes := []
		var marker := INF
		if dir.z<-.89:
			if p.z< -13.6:
				axes=[[-3.837,7.181,"+DADWB"],[3.623,7.11,"+WBAWB"]]
			elif p.x<.0:
				axes=[[-4.153,1.96,"slit"],[1.324,7.601,"blank"]]
			else:
				axes=[[-4.28,3.966,"blank"],[-1.24,1.96,"slit"],[2.792,5.94,"+KSASB"]]
				marker=-4.31
		elif dir.x>.87 and w>20.:
			axes=[[p.z-11.65,2.857,"door"],[-5.124,4.773,"~WAAW"],[2.874,5.121,"+SSWAA"],
				[6.639,1.92,"slit"],[10.464,5.231,"blank"]]
		elif dir.z>.87:
			if p.x< -6.:
				axes=[[.321,5.84,"+ASWAW"]]
				marker=-w*.5+1.158
			elif p.x>8.:
				axes=[[-2.639,4.515,"+KSAAA"],[2.551,4.682,"+LAWBA"]]
			else:
				axes=[[-.41-p.x,2.836,"door"],[4.21-p.x,2.837,"door"]]
		elif dir.x<-.85 and p.x>4.:
			axes=[[.0,4.819,"~WWAS"]]
		elif w>11.:
			axes=[[-4.662,4.36,"blank"],[.124,4.512,"room"],[4.582,4.31,"blank"]]
		else:
			axes=[[.0,w,"blank"]]
		_gu_flat_face(b,g,w,axes,3.016,marker,false)
	flat_cap(poly,b.y+h,Color(b.roof))
	_gu_stad_roof(pos(f,.0,h+.033,.0),Color(b.roof))
	for q: Vector2 in [Vector2(-12.4,-5.73),Vector2(-3.3,-4.76),Vector2(4.76,-4.3),
			Vector2(12.,-1.67),Vector2(12.74,5.38)]:
		add_part("ventilator",pos(f,q.x,h+1.234,q.y).scaled_local(Vector3(1.642,.91,1.212)))
	# stadionny.gd builds the lane shelter from the panorama. The earlier copy
	# from _gu_stad_shelter() stood on the carriageway beside it.

func _gu_stad_roof(f: Transform3D,c: Color) -> void:
	# Two main ridges join over the elbow, and a short hip covers
	# the two central banks of blue balconies at the road frontage.
	var a := Vector3(-12.68,1.293,-4.72)
	var b0 := Vector3(-1.22,1.552,-6.417)
	var b1 := Vector3(-1.19,1.32,-8.351)
	var d := Vector3(12.51,1.34,-5.314)
	var e := Vector3(12.51,1.34,8.231)
	var edges := [
		[Vector3(-19.42,.0,-12.16),a],
		[Vector3(-9.091,.0,-12.16),b0],
		[Vector3(-9.091,.0,-14.971),b1],
		[Vector3(6.853,.0,-14.971),b1],
		[Vector3(6.853,.0,-12.16),b0],
		[Vector3(19.421,.0,-12.16),d],
		[Vector3(19.421,.0,14.982),e],
		[Vector3(5.641,.0,14.982),e],
		[Vector3(5.641,.0,1.39),d],
		[Vector3(-4.812,.0,1.39),b0],
		[Vector3(-4.812,.0,2.956),b0],
		[Vector3(-19.42,.0,2.956),a]]
	for i in edges.size():
		var j := (i+1)%edges.size()
		var p: Vector3=f*edges[i][0]
		var q: Vector3=f*edges[j][0]
		var r: Vector3=f*edges[i][1]
		var s: Vector3=f*edges[j][1]
		t.quad("metal",q,p,r,s,c,Rect2(.0,.0,p.distance_to(q),p.distance_to(r)))
		rod(q,p,.073,MILK,"enamel",7,-1.,false)
		rod(p,r,.054,c.lightened(.112),"enamel",7,-1.,false)
	for end in [[a,b0],[b0,d],[d,e],[b0,b1]]:
		rod(f*end[0],f*end[1],.078,c.lightened(.138),"enamel",7,-1.,false)
	# Fascia extends to the outside of each corner.
	for i in edges.size():
		var j := (i+1)%edges.size()
		var p: Vector3=f*edges[i][0]
		var q: Vector3=f*edges[j][0]
		t.quad("stone",q-U*.137,p-U*.137,p,q,MILK,Rect2(.0,.0,q.distance_to(p),.137))

func _gu_stad_shelter(f: Transform3D) -> void:
	var steel := Color("587596")
	var honey := Color("bf8c39")
	var g := pos(f,.0,.061,.0)
	var open := g.basis.z
	part(g,Vector3(0,-.441,.0),4.744,.438,2.138,CEMENT,"stone")
	t.add_deck(g,4.744,2.137,g.origin.y)
	for x in [-2.167,-1.083,.0,1.083,2.167]:
		rod(g*Vector3(x,-.171,-.741),g*Vector3(x,2.411,-.741),.038,steel,"enamel",8)
	for s: float in [-1.,1.]:
		var x := 2.162*s
		rod(g*Vector3(x,-.121,.548),g*Vector3(x,2.446,.548),.042,steel,"enamel",8)
		for y in [.314,1.012,1.908,2.178]:
			rod(g*Vector3(x,y,-.749),g*Vector3(x,y,.548),.035,steel,"enamel",7)
		var side := pos(g,x,.254,-.1,s*PI*.5)
		screen_glass(side,1.243,1.859)
		rect(pos(g,x,.0,-.1),.093,1.32)
	for y in [.218,.887,1.913,2.19]:
		part(g,Vector3(.0,y,-.741),4.404,.061,.076,steel,"enamel")
	for i in 4:
		screen_glass(pos(g,(i-1.5)*1.083,.26,-.76,PI),1.02,1.929)
	rect(pos(g,.0,.0,-.743),4.313,.097)
	# A twin barrel vault, curved across the span.
	for s: float in [-1.,1.]:
		var center := s*1.094
		var last := Vector3(center-1.1,2.161,.0)
		for j in 10:
			var angle := PI*(j+1)/10.
			var p := Vector3(center-1.1*cos(angle),2.161+.917*sin(angle),.0)
			var m := (p+last)*.5
			var h := pos(g,m.x,m.y,.0)
			h.basis=h.basis.rotated(g.basis.z,atan2(p.y-last.y,p.x-last.x))
			part(h,Vector3(.0,-.019,-.034),p.distance_to(last)+.016,.031,2.049,honey,"metal")
			for v: float in [-1.052,.956]:
				rod(g*(last+B*v),g*(p+B*v),.036,steel,"enamel",7)
			last=p
		rod(g*Vector3(center-1.072,2.161,.956),g*Vector3(center+1.073,2.161,.956),.042,steel,"enamel",7)
	for i in 4:
		part(g,Vector3(.0,.416,-.466+i*.119),3.161,.043,.105,WOOD,"wood")
	for x in [-1.433,.0,1.433]:
		part(g,Vector3(x,.0,-.357),.065,.462,.069,steel,"enamel")
		part(g,Vector3(x,.362,-.294),.069,.048,.522,steel,"enamel")
	rect(pos(g,0,0,-.297),3.153,.44)
	var seat := g*Vector3(.0,.0,-.237)
	t.d.benches.append({"name":"","x":seat.x,"z":seat.z,"dx":open.x,"dz":open.z,"view":0,"custom":true})
