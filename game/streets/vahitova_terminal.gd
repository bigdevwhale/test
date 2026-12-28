extends "res://game/streets/vahitova_market.gd"
## Vakhitova has two separate passenger buildings facing different ways.
## The employee concourse is below street level. No. 10 faces the shops.

# Two red outbuildings visible from the service lane to Vakhitova 6.
# Their doors face one another across the appliance turning apron.
func _v_garage(f: Transform3D,w: float,d: float) -> void:
	var red := Color("913b36")
	var edge := Color("69332d")
	var base := Color("534949")
	rect(f,w,d)
	part(f,Vector3(0,-1.34,0),w,1.661,d,base,"stone")
	part(f,Vector3(0,.27,0),w,3.126,d,red,"sov_folded")
	roof(f,w,d,3.382,.922,Color("82423e"),false,edge,.314)
	for j in 4:
		var a := frame_at(f,w,d,j)
		var span := w if j<2 else d
		part(a,Vector3(0,2.733,.054),span+.126,.613,.107,MILK,"sov_folded")
		part(a,Vector3(0,3.249,.121),span+.191,.116,.176,edge,"metal")
		if j==0:
			for i in 4:
				var u := span*((i+.5)*.25-.5)
				var door := pos(a,u,.032,.13)
				var width := span*.25-.337
				part(door,Vector3.ZERO,width,2.884,.147,edge,"enamel")
				part(door,Vector3(0,0,.081),width-.163,2.79,.084,red,"sov_folded")
				part(door,Vector3(0,.027,.161),.038,2.678,.052,SLATE,"steel")
				for k in [-1.,1.]:
					part(door,Vector3(k*.098,1.044,.194),.028,.24,.122,SLATE,"steel")
					part(door,Vector3(k*width*.254,2.148,.156),1.022,.412,.076,MILK,"metal")
					part(door,Vector3(k*width*.254,2.195,.214),.943,.326,.047,Color("464d4c"),"glazing")
		if j==2 or j==3:
			downpipe(a,span*.5-.135,3.372)

func _v_power(pos_: Transform3D) -> void:
	var plaster := Color("d6d3c7")
	rect(pos_,4.862,4.07)
	part(pos_,Vector3(0,-.927,0),4.862,7.714,4.07,plaster,"plaster")
	part(pos_,Vector3(0,-1.236,0),4.946,2.614,4.156,Color("718094"),"plaster")
	part(pos_,Vector3(0,6.661,0),5.176,.252,4.321,Color("777b78"),"metal")
	for j in 4:
		var side := frame_at(pos_,4.862,4.07,j)
		part(side,Vector3(0,5.732,.041),4.905 if j<2 else 4.131,.181,.144,MILK,"metal")
		for i in 5:
			part(side,Vector3(-.413,4.723+i*.092,.063),.836,.068,.107,SLATE,"steel")
		if j==0:
			part(side,Vector3(.326,.023,.084),1.741,2.228,.12,Color("74685b"),"sov_folded")
			part(side,Vector3(.326,.012,.137),.049,2.237,.072,SMOKE,"steel")
			part(side,Vector3(-.006,1.437,.151),.31,.221,.038,Color("eac95b"),"enamel")
			part(side,Vector3(.017,.918,.241),.051,.193,.085,SMOKE,"steel")

func _v_fire(b: Dictionary) -> void:
	# By the panorama of May 2025: an office of four window axes with a
	# stepped maroon base, and a lower garage of four gates on its right.
	var f := block_frame(b)
	var maroon := Color("5f1f29")
	var plaster := Color("dcd8cd")
	var rose := Color("b98a8b")
	var office := 6.75
	var engine := 3.62
	# The contour on the map is longer at the left end than the wall itself.
	var raw := outline(b)
	var p := PackedVector2Array()
	var inv := f.affine_inverse()
	for q in raw:
		var c := inv*Vector3(q.x,b.y,q.y)
		c.x = maxf(c.x,-17.)
		p.append(Town.v2(f*Vector3(c.x,0,c.z)))
	t.block(p)
	for face: Array in elevations(p,b.y):
		var g: Transform3D = face[0]
		var w: float = face[1]
		var mid := inv*g.origin
		var normal := f.basis.inverse()*g.basis.z
		var front := normal.z>.97 and w>14.
		var garage := mid.x>-.79 and mid.z<10.36 or mid.z< -1.02
		var h := engine if garage else office
		watertable(g,w,.267,Color("3f2628") if not garage else Color("6a5b58"))
		if front and not garage:
			_v_fire_office(g,w,h,maroon,plaster,rose)
		elif front:
			_v_fire_gates(g,w,h,maroon,plaster)
		elif garage:
			plane(g,-w*.5,w*.5,.251,h,plaster,"sov_folded")
			if w>11.:
				for x: float in [-w*.31,.071,w*.31]:window(pos(g,x,2.078,.081),2.139,1.063,3,.761)
		else:
			var n := maxi(1,roundi(w/4.2))
			for j in 2:
				for i in n:
					var x := w*((i+.5)/n-.5)
					var y := .234+j*3.258
					var tint := plaster if j else maroon
					var mat := "sov_folded"
					if w/n>2.66:opening(g,x-w*.5/n,x+w*.5/n,y,y+3.258,x,y+.864,1.774,1.635,tint,mat)
					else:plane(g,x-w*.5/n,x+w*.5/n,y,y+3.258,tint,mat)
	# The upper storey rises above the garage roof on two sides.
	plane(pos(f,-.32,0,4.7,PI*.5),-5.2,5.2,3.3,office,plaster,"sov_folded")
	plane(pos(f,-1.65,0,-.45,PI),-1.35,1.35,3.3,office,plaster,"sov_folded")
	# A shallow sheet roof with a white edge over the office.
	var block := pos(f,-8.5,0,6.953)
	part(block,Vector3(0,office-.13,0),17.7,.2,15.1,plaster,"enamel")
	roof(block,17.,14.4,office+.07,1.05,rose,false,plaster,.35)
	var bay := pos(f,9.43,0,-2.16)
	roof(bay,24.921,24.11,engine,3.35,rose,false,plaster,.45)
	# Standing seams that show on the slope above the gates.
	for i in 13:
		var x := -12.+2.*i
		rod(bay*Vector3(x,engine+.03,12.4),bay*Vector3(x,engine+3.36,.05),.028,rose.lightened(.12),"metal",4,-1,false)
	# Hose tower behind the joint, with its mast.
	var tower := pos(f,.2,0,-1.2)
	part(tower,Vector3(0,3.9,0),3.3,8.2,3.3,plaster,"sov_folded")
	for sx: float in [-1.,1.]:
		for sz: float in [-1.,1.]:
			part(tower,Vector3(sx*1.62,3.9,sz*1.62),.16,8.2,.16,maroon,"metal")
	part(tower,Vector3(0,12.05,0),3.55,.2,3.55,maroon,"metal")
	rod(tower*Vector3(.2,12.2,0),tower*Vector3(.2,15.,0),.03,SMOKE,"steel",7)
	for y: float in [13.6,14.3]:rod(tower*Vector3(-.35,y,0),tower*Vector3(.75,y,0),.016,SMOKE,"steel",5)
	for x: float in [-13.2,-5.6]:
		rod(f*Vector3(x,office+.4,4.),f*Vector3(x,office+2.,4.),.02,SMOKE,"steel",6)
		rod(f*Vector3(x-.4,office+1.8,4.),f*Vector3(x+.4,office+1.8,4.),.012,SMOKE,"steel",5)
	# White cabin at the left gate.
	var cabin := ground_frame(f,-21.6,14.4)
	rect(cabin,4.339,3.51)
	part(cabin,Vector3(0,-.355,0),4.338,3.073,3.51,plaster,"sov_folded")
	part(cabin,Vector3(0,-.377,0),4.42,1.05,3.62,Color("35302f"),"stone")
	part(cabin,Vector3(0,2.7,0),4.6,.12,3.8,Color("b9b6ad"),"metal")
	for j in [0,3]:
		window(pos(frame_at(cabin,4.338,3.51,j),.5 if j==0 else 0.,1.159,.062),1.3,1.15,2,.763)
	# Gate leaves on both sides of the drive, standing open.
	for x: float in [-18.4,-26.6]:
		var leaf := ground_frame(f,x,11.6).rotated_local(U,PI*.5)
		part(leaf,Vector3(0,.08,0),3.2,1.95,.07,maroon,"sov_folded")
		rect(leaf,3.2,.1)
	_v_garage(pos(f,-24.63,0,-19.11),19.69,7.49)
	_v_garage(pos(f,-40.19,0,3.54,PI*.5),20.31,7.095)
	_v_power(ground_frame(f,-48.42,6.53))
	for s: int in [-1,1]:
		var edge := pos(f,0,0,0,PI*.5)
		var x := 36.36 if s<0 else 26.77
		var from := -16.3 if s<0 else -10.
		for i in 7:
			if s<0 and i<4:continue
			var centre := from+3.01+i*6.02
			var fixed := ground_frame(edge,centre,x*s)
			part(fixed,Vector3(0,-.341,0),6.031,2.505,.139,maroon,"sov_folded")
			part(fixed,Vector3(0,2.132,0),6.103,.063,.193,rose,"metal")
			rect(fixed,6.01,.152)
	# Dug bed with clipped round shrubs, held by a kerb.
	for q: Array in [[-15.2,16.9,1.9,.95],[-13.7,16.6,1.7,.9],[-10.9,17.4,.8,.8],[-8.1,17.2,1.5,1.],
			[-7.3,18.1,1.2,.8],[-5.9,18.2,1.,.75],[-4.7,16.9,1.5,1.05],[-4.,18.4,.8,.6]]:
		plant(f,q[0],q[1],q[2],q[3])
	var line := [Vector2(-1.5,14.9),Vector2(-1.5,21.3),Vector2(-9.,21.5),Vector2(-14.5,20.9),Vector2(-16.4,19.4)]
	for i in 4:
		var u: Vector2 = line[i]
		var v: Vector2 = line[i+1]
		var n := ceili(u.distance_to(v)/2.)
		for k in n:
			var a := u.lerp(v,float(k)/n)
			var c := u.lerp(v,float(k+1)/n)
			var pa := ground_frame(f,a.x,a.y).origin
			var pc := ground_frame(f,c.x,c.y).origin
			var x := (pc-pa).normalized()
			var z := x.cross(U).normalized()
			part(Transform3D(Basis(x,z.cross(x),z),(pa+pc)*.5),Vector3(0,-.12,0),pa.distance_to(pc)+.02,.25,.14,Color("8d8375"),"stone")
	for j in 3:
		var pole := ground_frame(f,-2.66+.77*j,15.028)
		rod(pole.origin,pole.origin+U*5.45,.039,MILK,"steel",8)
		for k in 3:
			var tint: Color = [[MILK,INDIGO,VERMILION],[LEAF,IVORY,TOMATO],[INDIGO,IVORY,Color("b85b29")]][j][k]
			# The cloth hangs down beside the pole in still air.
			var edge := pole*Vector3(-.05,5.35-.234*k,.03)
			var corner := edge+pole.basis*Vector3(-.36,-.32,.12)
			t.quad("paint",corner-U*.236,edge-U*.236,edge,corner,tint,Rect2(0,0,1,.23))
			t.quad("paint",edge-U*.236,corner-U*.236,corner,edge,tint,Rect2(0,0,1,.23))

func _v_fire_office(g: Transform3D,w: float,h: float,maroon: Color,plaster: Color,rose: Color) -> void:
	var axes := [-6.4,-2.6,1.4,5.7]
	var edges := [-w*.5,-4.5,-.6,3.55,w*.5]
	var low := 2.95
	for i in 4:
		var x: float = axes[i]
		var l: float = edges[i]
		var r: float = edges[i+1]
		opening(g,l,r,.24,low,x,.95,1.95,1.75,maroon,"sov_folded",3)
		opening(g,l,r,3.7,h,x,4.35,1.85,1.75,plaster,"sov_folded",3)
	plane(g,-w*.5,w*.5,low,3.7,plaster,"sov_folded")
	# The maroon base climbs in steps at both ends and below two windows.
	var steps := [[-w*.5,-6.6,3.7,.5],[4.2,w*.5,3.95,-.8]]
	for q: Array in steps:
		var l: float = q[0]
		var r: float = q[1]
		var y: float = q[2]
		var cut: float = q[3]
		var z := .022
		var a := g*Vector3(l,low-.02,z)
		var c := g*Vector3(r,low-.02,z)
		var e := g*Vector3(r+(0. if cut>0. else 0.),y,z)
		var o := g*Vector3(l+(0. if cut>0. else -cut),y,z)
		if cut>0.:e = g*Vector3(r-cut,y,z)
		t.quad("sov_folded",a,c,e,o,maroon,Rect2(l,-y,r-l,y-low))
	for x: float in [-2.6,1.4]:part(g,Vector3(x,3.72,.0),1.95,.6,.04,maroon,"sov_folded")
	inscription(pos(g,-5.75,3.36,.05),"01",1.15,.72,Color("9c2433"))
	inscription(pos(g,-4.15,3.26,.05),"11",.6,.34,Color("9c2433"))
	inscription(pos(g,.35,3.33,.05),"ПОЖАРНАЯ ЧАСТЬ",7.2,.46,Color("9c2433"))
	for x: float in [-4.45,3.55]:
		# Sheets with line drawings, too small to read.
		part(g,Vector3(x,4.05,.03),1.35,2.3,.05,Color("b4bbc0"),"enamel")
		part(g,Vector3(x,6.05,.06),1.1,.12,.012,Color("5d73a5"))
		for k in 3:part(g,Vector3(x+.2*(k-1),4.5+.42*k,.06),.55,.2,.012,Color("9aa3ab"))
	ac(pos(g,-.55,5.2,.137))
	part(g,Vector3(7.45,2.05,.04),.62,.85,.04,Color("34589c"),"enamel")
	letters("ВАХИТОВА",pos(g,7.45,2.68,.066),.5,.1,IVORY,.006)
	letters("4",pos(g,7.45,2.42,.066),.16,.24,IVORY,.006)
	for y: float in [.33,2.9]:part(g,Vector3(0,y,.02),w,.03,.05,maroon.darkened(.15),"metal")

func _v_fire_gates(g: Transform3D,w: float,h: float,maroon: Color,plaster: Color) -> void:
	# Four white gates start right beside the office, a plain end follows.
	plane(g,-w*.5,w*.5,.24,h,plaster,"sov_folded")
	var span := 3.6
	for k in 4:
		var x := -w*.5+.8+span*(k+.5)
		part(g,Vector3(x+span*.5,.03,.05),.55,h-.15,.12,maroon,"sov_folded")
		var a := pos(g,x-.05,.031,.06)
		var width := span-.62
		part(a,Vector3.ZERO,width,2.82,.12,Color("d9d9d3"),"sov_folded")
		part(a,Vector3(0,.053,.1),.035,2.74,.046,Color("8f8d88"),"enamel")
		window(pos(a,0,1.42,.13),width*.62,1.05,4,.0,Color("d9d9d3"))
		for s: float in [-1.,1.]:
			part(a,Vector3(s*.138,1.012,.124),.038,.311,.09,SLATE,"steel")
	var left := -w*.5+.8+span*4.+.3
	if w*.5-left>2.6:
		plane(g,left,w*.5,.24,1.7,maroon,"sov_folded",.012)
		window(pos(g,(left+w*.5)*.5,1.9,.05),1.4,1.1,2)

func _v_glazed(f: Transform3D,w: float,h: float,pitch: float,colour: Color,row: float) -> void:
	var n := maxi(1,roundi(w/pitch))
	for i in n:
		var x := w*((i+.5)/n-.5)
		pane(pos(f,x,0,.022),w/n,h,.236)
		part(f,Vector3(x-w*.5/n,0,.063),.071,h,.091,colour,"enamel")
	part(f,Vector3(w*.5,0,.063),.071,h,.091,colour,"enamel")
	for y: float in [-.037,row,h-.041]:
		part(f,Vector3(0,y,.057),w+.062,.073,.118,colour,"enamel")

func _v_shield(face: Transform3D) -> void:
	var a := pos(face,0,5.615,.196)
	var green := Color("39704d")
	var black := Color("283039")
	var edge := Color("cdad5e")
	var red := Color("a43335")
	var sides := [Vector2(-.818,.623),Vector2(.818,.623),Vector2(.818,-.428),Vector2(.0,-.817),Vector2(-.818,-.428)]
	for i in sides.size():
		var from: Vector2 = sides[i]
		var to: Vector2 = sides[(i+1)%sides.size()]
		var p := a*Vector3(from.x,from.y,0)
		var q := a*Vector3(to.x,to.y,0)
		t.quad("enamel",q,p,a.origin,a.origin,black if i==0 else green,Rect2(0,0,1,1))
		rod(p,q,.029,edge,"steel",6)
	for s: float in [-1.,1.]:
		pipe([a*Vector3(0,-.613,.039),a*Vector3(s*.242,.087,.039),
			a*Vector3(s*.517,.413,.039),a*Vector3(s*.761,.529,.039)],.031,IVORY,"enamel",6)
		rod(a*Vector3(s*.041,-.532,.083),a*Vector3(s*.467,-.112,.083),.053,edge,"enamel",6)
		ball(a*Vector3(s*.517,-.146,.11),Vector3(.09,.091,.044),edge,"enamel",8)
		rod(a*Vector3(0,.162,.088),a*Vector3(s*.184,.457,.088),.071,red,"enamel",7)
	ball(a*Vector3(0,.314,.087),Vector3(.09,.213,.066),red,"enamel",8)

func _v_station(b: Dictionary) -> void:
	# By the panorama of May 2025: olive cladding over dark brown glazing,
	# a tall portal with the coat of arms, a red canopy at the right end.
	var f := block_frame(b)
	var w: float = b.ks_frame[2]
	var d: float = b.ks_frame[3]
	var a := frame_at(f,w,d,0)
	var olive := Color("9a8b5f")
	var brown := Color("33241f")
	var letters_ := Color("9c2630")
	var red := Color("cf3a26")
	var high := 5.217
	rect(f,w,d)
	for j in 4:
		var e := frame_at(f,w,d,j)
		var span := w if j<2 else d
		watertable(e,span,.931,brown)
		plane(e,-span*.5,span*.5,.88,high,olive,"cassette")
		if j==0:
			for row: Array in [[-12.876,11.917],[4.4,12.8]]:
				var x: float = row[0]
				_v_glazed(pos(e,x,1.053,.066),row[1],2.469,1.498,brown,1.865)
				part(e,Vector3(x,.912,.085),row[1]+.186,.129,.277,brown,"stone")
		elif j==1:
			for row: Array in [[12.876,11.917],[-8.193,20.251]]:
				_v_glazed(pos(e,row[0],1.053,.066),row[1],2.469,1.498,brown,1.865)
			var entry_ := pos(e,4.58,0,.11)
			flight(entry_,4.74,1.412,4,.159,CONCRETE)
			doors(pos(entry_,0,.638,.147),3.821,2.896,4,SLATE,.227,2.211)
			awning(entry_,5.31,1.472,3.556,olive)
		else:
			_v_glazed(pos(e,0,1.18,.065),span-1.42,2.348,1.453,brown,1.708)
		part(e,Vector3(0,high-.1,.03),span+.16,.12,.16,olive.darkened(.25),"metal")
	part(f,Vector3(0,high-.23,0),w,.115,d,Color("7e8181"),"metal")
	var gate := pos(a,-4.486,0,1.602)
	for k: float in [-1.,1.]:
		var pier := pos(gate,2.079*k,0,-.72)
		part(pier,Vector3(0,-.771,0),.469,7.567,1.932,olive,"cassette")
		rect(pier,.473,1.934)
	part(gate,Vector3(0,3.417,-.731),4.381,3.398,1.957,olive,"cassette")
	part(gate,Vector3(0,6.731,-.731),4.733,.1,2.05,olive.darkened(.3),"metal")
	flight(pos(gate,0,0,-1.346),6.418,1.761,5,.159,Color("4a352f"),false)
	doors(pos(gate,0,.795,-1.166),3.511,2.613,4,brown,.177,2.163)
	entry_light(gate,0,3.307,-.639)
	# The lettering on this board cannot be read in the photograph.
	var display := pos(gate,0,3.456,.298)
	part(display,Vector3.ZERO,3.9,1.041,.2,Color("bf3a34"),"enamel")
	part(display,Vector3(0,.43,.11),2.9,.2,.02,Color("3a2524"),"enamel")
	_v_shield(pos(gate,0,0,.094))
	# Aerial frame of the mobile operator on the roof behind the portal.
	var mast := pos(gate,.1,6.83,-1.1)
	rod(mast.origin,mast.origin+U*2.6,.05,PEWTER,"steel",8)
	for k in 3:
		var arm := mast.rotated_local(U,k*TAU/3.)
		rod(arm*Vector3(0,1.5,0),arm*Vector3(.45,1.5,0),.025,PEWTER,"steel",5)
		rod(arm*Vector3(0,2.2,0),arm*Vector3(.45,2.2,0),.025,PEWTER,"steel",5)
		part(arm,Vector3(.5,1.25,0),.12,1.25,.2,Color("cfcfca"),"enamel")
	inscription(pos(a,-12.7,4.33,.16),"АВТОСТАНЦИЯ",9.2,.62,letters_)
	inscription(pos(a,4.,4.3,.16),"ЛЕНИНОГОРСК",11.4,.74,letters_)
	var notice := pos(a,6.6,1.32,.16)
	part(notice,Vector3.ZERO,4.3,2.1,.08,Color("cf8f2c"),"enamel")
	letters("СДАЕТСЯ",pos(notice,0,1.72,.1),3.1,.42,MILK,.03)
	# Two smaller lines below are not legible.
	part(notice,Vector3(0,.95,.05),1.9,.16,.012,Color("e9d9b4"))
	part(notice,Vector3(0,.5,.05),2.9,.13,.012,Color("e9d9b4"))
	# Right end: a deep red box over a beige panel and a dark glazed corner.
	part(a,Vector3(14.6,3.55,.9),8.5,1.12,1.9,red,"cassette")
	part(a,Vector3(14.6,3.5,.9),8.4,.06,1.85,Color("5c3a33"),"metal")
	part(a,Vector3(11.9,.93,.06),2.1,2.6,.08,Color("c9b27c"),"cassette")
	var side := pos(a,15.913,0,.119)
	_v_glazed(pos(a,15.95,.95,.066),5.9,2.57,1.47,brown,1.95)
	flight(side,4.217,1.386,4,.158,Color("6a564c"),false)
	doors(pos(side,0,.631,.121),2.32,2.589,2,brown,.523,2.221)
	entry_light(side,0,3.42,.7)
	for u: float in [-18.81,-15.12,-11.03,-6.84,1.09,5.31,9.52,13.61,18.16]:
		var rail := ground_frame(a,u,8.52)
		for s: float in [-1.,1.]:
			var foot := rail*Vector3(s*1.072,.053,0)
			rod(foot-rail.basis.z*.469,foot+rail.basis.z*.469,.038,SLATE,"steel",7)
			rod(foot,foot+U*.873,.032,MILK,"enamel",6)
		for y: float in [.211,.919]:
			for i in 7:
				var x := -1.067+i*.305
				rod(rail*Vector3(x,y,0),rail*Vector3(x+.306,y,0),.038,
					VERMILION if i%2 else IVORY,"enamel",7)
		t.rail(Town.v2(rail*Vector3(-1.077,0,0)),Town.v2(rail*Vector3(1.077,0,0)))

func _v_worker_steps(level: float) -> void:
	# A long shallow flight square to the street, stepped parapets with
	# tube railings on both sides. The street lies above the concourse.
	var f := street_frame(1278.,302.)
	f.origin.y = level-1.42
	var width := 3.5
	var metal := Color("a7adab")
	var run := 1.44
	for i in 9:
		var y := .158*(i+1)
		var deck := pos(f,0,y,run*(i+.5))
		part(deck,-U*.759,width,.721,run+.041,Color("857767"),"stone")
		part(deck,-U*.048,width+.063,.048,run+.062,Color("948674"),"stone")
		# Dark risers and worn light edges, so that the flight does not read
		# as a ramp from the road.
		for side: float in [-1.,1.]:
			part(deck,Vector3(0,-.15,side*(run*.5+.024)),width-.02,.1,.012,Color("3f3830"),"enamel")
			part(deck,Vector3(0,-.046,side*(run*.5-.03)),width+.04,.05,.13,Color("d3cbb9"),"plaster")
		t.add_deck(deck,width+.07,run+.068,deck.origin.y)
	for sign_: float in [-1.,1.]:
		var x := sign_*(width*.5+.19)
		var previous := Vector3.ZERO
		for i in 7:
			var z := run*9.*i/6.
			var post := f*Vector3(x,.158+1.27*i/6.+.42,z)
			rod(post-U*.2,post+U*.93,.024,metal,"steel",6)
			if i>0:
				for h: float in [.14,.9]:rod(previous+U*h,post+U*h,.026,metal,"steel",7)
				for k in 11:
					var bar := previous.lerp(post,(k+1)/12.)
					rod(bar+U*.14,bar+U*.9,.01,metal,"steel",5)
				var block_ := pos(f,x,.158+1.27*i/6.-.04,z-run*.75)
				part(block_,-U*1.5,.34,1.93,run*1.5,Color("a89a89"),"stone")
				part(block_,U*.41,.42,.06,run*1.5+.05,PUTTY,"stone")
			previous=post
		t.rail(Town.v2(f*Vector3(x,0,-.1)),Town.v2(f*Vector3(x,0,run*9.)))

func _v_worker_roof(level: float,tint: Color) -> void:
	# One hipped roof covers all offsets of the walls. Its ridge follows
	# the bus yard and the front eave stays parallel to the skewed facade.
	var at := func(s: float,n: float,y: float) -> Vector3:
		var q := street_frame(s,n).origin
		return Vector3(q.x,level+y,q.z)
	var eave := []
	for q: Vector2 in [Vector2(1255.7,311.3),Vector2(1249.,301.),Vector2(1248.4,253.6),
			Vector2(1266.,245.4),Vector2(1271.,255.2),Vector2(1272.7,302.9)]:
		eave.append(at.call(q.x,q.y,6.86))
	var near: Vector3 = at.call(1260.3,302.4,10.35)
	var far: Vector3 = at.call(1260.3,259.,10.35)
	var pitch := func(a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
		var uv := Rect2(0,0,a.distance_to(b),a.distance_to(d))
		if (b-a).cross(c-a).y>0.:t.quad("metal",a,b,c,d,tint,uv)
		else:t.quad("metal",b,a,d,c,tint,uv)
	pitch.call(eave[5],eave[0],near,near)
	pitch.call(eave[0],eave[1],near,near)
	pitch.call(eave[1],eave[2],far,near)
	pitch.call(eave[2],eave[3],far,far)
	pitch.call(eave[3],eave[4],far,far)
	pitch.call(eave[4],eave[5],near,far)
	var ring := PackedVector2Array()
	for i in 6:
		var a: Vector3 = eave[i]
		var b: Vector3 = eave[(i+1)%6]
		ring.append(Town.v2(a))
		var x := (b-a).normalized()
		var side := Transform3D(Basis(x,U,x.cross(U)),(a+b)*.5)
		part(side,Vector3(0,-.92,0),a.distance_to(b)+.06,.94,.09,tint.darkened(.24),"sov_folded")
		rod(a,near if i in [0,1,5] else far,.06,tint.lightened(.08),"enamel",6,-1,false)
	rod(near,far,.08,tint.lightened(.08),"enamel",7)
	# The boarded underside of the eaves is seen from the street.
	var ix := Geometry2D.triangulate_polygon(ring)
	for i in range(0,ix.size(),3):
		var a := Vector3(ring[ix[i]].x,level+5.99,ring[ix[i]].y)
		var b := Vector3(ring[ix[i+1]].x,level+5.99,ring[ix[i+1]].y)
		var c := Vector3(ring[ix[i+2]].x,level+5.99,ring[ix[i+2]].y)
		var uv := Rect2(0,0,a.distance_to(b),a.distance_to(c))
		if (b-a).cross(c-a).y>0.:t.quad("sov_folded",a,c,b,b,Color("d9d3c6"),uv)
		else:t.quad("sov_folded",a,b,c,c,Color("d9d3c6"),uv)
	for s: float in [1255.2,1265.6]:
		for n: float in [268.,293.]:
			var q := street_frame(s,n,-PI*.5 if s<1260. else PI*.5)
			q.origin.y = level+8.3
			roof(q,1.7,1.9,.55,.6,tint,false,tint.darkened(.2),.1)
			part(q,Vector3(0,-.4,-.1),1.5,.95,1.6,tint.darkened(.2),"metal")

func _v_worker(b: Dictionary) -> void:
	# Panoramas of May 2025: the letters are gone from the street wall, only
	# their fixings remain. Walls without a photograph keep their old bays.
	var p := outline(b)
	var f := block_frame(b)
	var main := Color("e9e4d8")
	var pale := Color("dcd9c4")
	var h := 6.12
	# The outer corner is open: the walls stop 2.8 m short of the outline and
	# only the posts stand on it.
	var gap := 2.8
	var plan := PackedVector2Array()
	for face: Array in elevations(p,b.y):
		var e: Transform3D = face[0]
		var half: float = face[1]*.5
		var facing := f.basis.inverse()*e.basis.z
		var place := f.affine_inverse()*e.origin
		if facing.z>.97 and place.z>24.:
			plan.append(Town.v2(e*Vector3(-half,0,0)))
			plan.append(Town.v2(e*Vector3(half-gap,0,0)))
		elif facing.x>.96 and place.z>15.:
			plan.append(Town.v2(e*Vector3(half,0,-gap)))
		else:
			plan.append(Town.v2(e*Vector3(-half,0,0)))
	t.block(plan)
	for segment: Array in elevations(p,b.y):
		var face: Transform3D = segment[0]
		var w: float = segment[1]
		var normal := f.basis.inverse()*face.basis.z
		var point := f.affine_inverse()*face.origin
		var street := normal.z>.97 and point.z>24.
		var screen := normal.x>.96 and point.z>15.
		var floor_ := -1.413 if street or screen else .0
		if street:
			watertable(pos(face,-gap*.5,0,0),w-gap,floor_+.21,Color("8a4a3c"))
			var edges := [-w*.5,-7.2,-4.9,-4.05,-1.75,.75,3.3,w*.5-gap]
			for i in 7:
				var l: float = edges[i]
				var r: float = edges[i+1]
				if i<3:
					plane(face,l,r,floor_+.16,h,main,"plaster")
					continue
				var x: float = [-3.,-.55,2.,4.6][i-3]
				opening(face,l,r,1.5,h,x,2.22,.95 if i==3 else 1.28,1.16,main,"plaster",2)
				if i<6:opening(face,l,r,floor_+.16,1.5,x,.22,1.12,.78,main,"plaster",2)
				else:
					plane(face,l,r,floor_+.16,1.5,main,"plaster")
					part(face,Vector3(x+.35,-.5,.04),1.05,1.3,.08,COCOA,"enamel")
			doors(pos(face,-6.35,.05,.1),1.05,2.05,1,COCOA,1.8,2.)
			part(face,Vector3(-5.3,-1.4,.28),.62,h+1.4,.56,IVORY,"plaster")
			part(face,Vector3(-5.3,-1.4,.6),.62,2.3,.5,IVORY,"plaster")
			for i in 9:
				part(face,Vector3(-3.6+i*1.28,4.25+.55*(i%2),.01),.07,.07,.03,SMOKE,"enamel")
		elif screen:
			face = pos(face,0,0,-gap)
			watertable(face,w,floor_+.21,Color("8a4a3c"))
			plane(face,-w*.5,w*.5,floor_+.167,h,Color("5b5350"),"plaster")
			_v_glazed(pos(face,0,-1.164,.052),w-.161,5.569,1.616,PEWTER,2.632)
		elif normal.x< -.96 and point.z>15.:
			watertable(face,w,floor_+.21,Color("8a4a3c"))
			plane(face,-w*.5,w*.5,.194,h,pale,"plaster")
		elif w>7.:
			watertable(face,w,floor_+.21,Color("8a4a3c"))
			var n := maxi(2,roundi(w/3.378))
			for i in n:
				var x := w*((i+.5)/n-.5)
				opening(face,x-.5*w/n,x+.5*w/n,.197,h,x,1.43,1.693,1.686,pale,"plaster")
		else:
			watertable(face,w,floor_+.21,Color("8a4a3c"))
			plane(face,-w*.5,w*.5,.194,h,pale,"plaster")
	_v_worker_corner(b.y)
	_v_worker_roof(b.y,Color(b.roof))
	# White posts carry the eave above the concourse.
	for n: float in [301.7,297.6,293.,287.,279.,271.,263.]:
		var post := street_frame(1272.1,n)
		part(post,Vector3(0,-.4,0),.42,b.y+6.-post.origin.y+.4,.42,IVORY,"plaster")
		rect(post,.44,.44)
	_v_worker_steps(b.y)
	# The raised bed in front, held by a stone wall beside the pavement.
	for i in 4:
		var wall := street_frame(1268.4,308.6+1.75*i)
		wall.origin.y = b.y
		part(wall,Vector3(0,-1.6,0),.38,1.6+.62-.13*i,1.79,Color("9f9b90"),"stone")
		part(wall,Vector3(0,.62-.13*i,0),.46,.07,1.82,PUTTY,"stone")
	t.rail(Town.v2(street_frame(1268.4,307.8).origin),Town.v2(street_frame(1268.4,314.7).origin))
	var bed := street_frame(1264.6,311.4)
	for i in 4:plant(bed,-2.6+i*1.5,-.4+.5*(i%2),1.1,.8)
	plant(street_frame(1241.6,309.5),0,0,2.6,2.7)
	plant(street_frame(1242.8,311.),0,0,2.,1.9)
	_v_concrete_fence()
	# Whitewash at the turn into the yard of the office and along the road.
	_v_white_kerb([Vector2(1239.4,304.8),Vector2(1240.4,308.6),Vector2(1241.4,310.9),Vector2(1242.8,312.4),
			Vector2(1244.6,313.),Vector2(1248.1,313.),Vector2(1252.,312.9),Vector2(1257.2,312.4)])
	var edge := []
	for i in 12:
		var s := 1241.2+i*1.9
		edge.append(Vector2(s,321.7-(s-1221.9)*.02044-4.2))
	_v_white_kerb(edge,-.1,.172,.186)

func _v_worker_corner(level: float) -> void:
	# Lattice panels between the corner and the stairs. A strip of teal
	# boards on the far side of the passage shows through them.
	var pale := Color("9fb0a8")
	for i in 2:
		var g := street_frame(1273.2+1.75*i,303.2)
		var foot := g.origin
		var x := g.basis.x*.84
		for s: float in [-1.,1.]:rod(foot+x*s-U*.2,foot+x*s+U*1.5,.028,pale,"steel",6)
		for y: float in [.18,1.46]:rod(foot-x+U*y,foot+x+U*y,.02,pale,"steel",5)
		for k in 10:
			var p := foot-x+x*2.*(k+.5)/10.
			rod(p+U*.18,p+U*1.46,.008,pale,"enamel",4,-1,false)
		for k in 6:
			var y := .36+.18*k
			rod(foot-x+U*y,foot+x+U*y,.007,pale,"enamel",4,-1,false)
		t.rail(Town.v2(foot-x),Town.v2(foot+x))
	for i in 3:
		var g := street_frame(1270.4+1.7*i,295.6)
		g.origin.y = minf(g.origin.y,level-.9)
		part(g,Vector3(0,.1,0),1.66,.95,.05,Color("277e84"),"sov_folded")

func _v_concrete_fence() -> void:
	# White concrete panels and a pale green gate close the gap between
	# the terminal and the three-storey office.
	var row := [1240.9,1243.7,1246.5,1249.2]
	for i in 3:
		var g := street_frame((row[i]+row[i+1])*.5,304.5)
		var w: float = row[i+1]-row[i]
		part(g,Vector3(0,-.5,0),w-.05,2.45,.13,Color("d5d6d0"),"stone")
		for x: float in [-.68,.68]:
			for y: float in [.35,1.12]:
				part(g,Vector3(x,y,.07),1.08,.62,.07,Color("e2e2db"),"stone")
		part(pos(g,-w*.5,0,0),Vector3(0,-.5,0),.2,2.6,.24,Color("c5c6bf"),"stone")
	var gate := street_frame(1238.4,304.5)
	for s: float in [-1.,1.]:
		part(gate,Vector3(s*1.18,.12,0),2.28,1.75,.05,Color("bccdb4"),"sov_folded")
		rod(gate*Vector3(s*2.4,-.4,0),gate*Vector3(s*2.4,2.05,0),.06,Color("9fb09a"),"steel",7)
	t.rail(Town.v2(street_frame(1236.,304.5).origin),Town.v2(street_frame(1249.4,304.5).origin))
