extends "res://game/streets/lermontova_block.gd"
## Lermontova west of Shashina. Offsets are measured on the panoramas of
## May 2025, positive to the right for a person who looks at the wall.

const WEST := ["lm18","lm19","lm20","lm20b","lmshed_a","lmshed_b","lmshed_c"]


func finish() -> void:
	# Footpath north of the road between Krupskoy and Shashina, about one
	# metre wide on the panoramas. Course as in photo_lermontova.py.
	var line := []
	for i in 33:
		var x := -434.+8.*i
		line.append(Vector2(x,_axis(x)-6.7+.32*sin(x*.071)+.18*sin(x*.19+1.)))
	line.append_array([Vector2(-177.6,1385.2),Vector2(-172.8,1387.1)])
	trodden(line,1.15)
	# Undergrowth east of no. 17, one panorama of June 2025; places estimated.
	wear.seed = 28998599
	for q: Array in [[-771.,-762.6,1333.,1395.,13],[-750.,-734.,1369.,1395.,11]]:
		for i in int(q[4])*2:
			var x: float = lerpf(q[0],q[1],wear.randf())
			var z: float = lerpf(q[2],q[3],(i+wear.randf())/(q[4]*2.))
			if t.world.on(x,z).r<.4:_shrub(t.gy(x,z),wear.randf_range(.62,1.05))
	_corner_24()
	_lay_kerb()
	# Reddish slabs before the shop doors of no. 21.
	slabs(-723.2,-707.,1394.9,1398.6)
	# Sheet fences of the corner plots at Stepnaya. Colours and the short step
	# from the panoramas, the course from the aerial.
	_sheets([Vector2(-1121.,1410.2),Vector2(-1088.6,1409.4),Vector2(-1087.8,1390.)],1.9,Color("9b1f24"))
	_sheets([Vector2(-1105.2,1428.2),Vector2(-1088.,1427.6),Vector2(-1085.6,1466.)],1.8,Color("23409c"))
	_sheets([Vector2(-1118.6,1427.),Vector2(-1144.6,1427.8)],1.9,Color("4a2f2b"))
	super.finish()


func _sheets(line: Array,high: float,c: Color) -> void:
	for i in line.size()-1:
		var a: Vector2 = line[i]
		var b: Vector2 = line[i+1]
		var n := maxi(1,roundi(a.distance_to(b)/2.5))
		for j in n:
			var p := a.lerp(b,float(j)/n)
			var q := a.lerp(b,(j+1.)/n)
			var u := t.gy(p.x,p.y)
			var v := t.gy(q.x,q.y)
			var up := U*high
			var span := p.distance_to(q)
			t.quad("steel_wall",u-U*.1,v-U*.1,v+up,u+up,c,Rect2(j*span,0,span,high))
			t.quad("steel_wall",v-U*.1,u-U*.1,u+up,v+up,c.darkened(.2),Rect2(j*span,0,span,high))
			rod(u-U*.1,u+up+U*.04,.04,c.darkened(.35),"enamel",5)
			t.rail(p,q,minf(u.y,v.y)-.2,maxf(u.y,v.y)+high)


func _corner_24() -> void:
	# Pole with a strut in the grass strip and the tall bare trunk of a topped
	# lime with one tuft of leaves, panorama of May 2025.
	var p := t.gy(-687.1,1420.7)
	var q := t.gy(-684.9,1423.2)
	rod(p-U*.2,p+U*8.6,.11,Color("b9bbb8"),"stone",8)
	rod(q-U*.2,p+U*7.3,.085,Color("8f8a80"),"stone",7)
	var s := t.gy(-686.8,1423.)
	rod(s-U*.15,s+U*1.05,.19,Color("d8d5cc"),"plaster",10)
	rod(s+U*1.05,s+U*5.8+R*.06,.18,Color("5b4f43"),"ks_bark",10,.15)
	obstacle(s,.2,7)
	# Thin new shoots in all directions with a few leaves at the ends.
	for i in 11:
		var out := Basis(U,i*2.4+wear.randf()*.5).x
		var from := s+U*(5.72-(i%4)*.16)+R*.06+out*.12
		var tip := from+out*wear.randf_range(.3,.75)+U*wear.randf_range(.45,1.15)
		rod(from,tip,.017,Color("6b5d4a"),"ks_bark",4,.006)
		var size := wear.randf_range(.2,.34)
		shrubs[i%2].append(Transform3D(Basis(U,wear.randf()*TAU).scaled(Vector3(size,size*1.2,size)),tip-U*size*.7))


func _lay_kerb() -> void:
	# Dark low kerb between the car park and the lawn of no. 20B, both ends
	# turn back in a short arc.
	var line: Array[Vector2] = [Vector2(-779.,1419.7),Vector2(-752.,1419.5),Vector2(-732.4,1418.7),Vector2(-729.6,1417.7),Vector2(-727.9,1415.4),Vector2(-727.6,1412.6)]
	for i in line.size()-1:
		var n := maxi(1,ceili(line[i].distance_to(line[i+1])/2.))
		for j in n:
			var a := line[i].lerp(line[i+1],float(j)/n)
			var b := line[i].lerp(line[i+1],(j+1.)/n)
			var u := t.gy(a.x,a.y)
			var v := t.gy(b.x,b.y)
			var x := u.direction_to(v)
			var z := x.cross(U).normalized()
			part(Transform3D(Basis(x,z.cross(x),z),(u+v)*.5),Vector3(0,-.12,0),u.distance_to(v)+.02,.25,.15,Color("77756f"),"stone")


func slabs(x0: float,x1: float,z0: float,z1: float) -> void:
	# Laid just over the asphalt of the ground map.
	var nx := ceili((x1-x0)/1.2)
	var nz := ceili((z1-z0)/1.2)
	for i in nx:
		for j in nz:
			var a := Vector2(lerpf(x0,x1,float(i)/nx),lerpf(z0,z1,float(j)/nz))
			var b := Vector2(lerpf(x0,x1,(i+1.)/nx),lerpf(z0,z1,(j+1.)/nz))
			t.quad("ch_tile",t.gy(a.x,b.y)+U*.045,t.gy(b.x,b.y)+U*.045,t.gy(b.x,a.y)+U*.045,t.gy(a.x,a.y)+U*.045,Color("a98f80"),Rect2((a.x-x0)*2.4,(a.y-z0)*2.4,(b.x-a.x)*2.4,(b.y-a.y)*2.4))


func _shed(f: Transform3D,key: String,w: float,d: float) -> void:
	# Only the roofs are known from the aerials. Walls and doors are estimated,
	# the block wall and the lean of the third roof are on a panorama.
	var garage := key=="lmshed_c"
	var low := 2.1 if garage else 2.5
	var high := 4.3 if garage else 3.2
	var tone := Color("8f8b82") if garage else Color("a39c8d")
	var roof := Color("4d4145") if garage else Color("2f4d92") if key=="lmshed_b" else Color("a4abab")
	for i in 4:
		var e := frame_at(f,w,d,i)
		var span := w if i<2 else d
		plane(e,-span*.5,span*.5,-1.,low,tone,"brick" if not garage else "ch_silicate")
	var c: Array[Vector3] = [f*Vector3(-w*.5-.35,low,d*.5+.4),f*Vector3(w*.5+.35,low,d*.5+.4),f*Vector3(w*.5+.35,high,-d*.5-.4),f*Vector3(-w*.5-.35,high,-d*.5-.4)]
	t.quad("metal",c[0],c[1],c[2],c[3],roof,Rect2(0,0,w,d))
	t.quad("metal",c[3]-U*.06,c[2]-U*.06,c[1]-U*.06,c[0]-U*.06,roof.darkened(.35),Rect2(0,0,w,d))
	var top := low+(high-low)*(d+.4)/(d+.8)
	var back := f*Vector3(0,0,-d*.5)
	var x := f.basis.x*w*.5
	t.quad("steel_wall",back+x+U*low,back-x+U*low,back-x+U*top,back+x+U*top,tone.darkened(.2),Rect2(0,0,w,top-low))
	for s: float in [-1.,1.]:
		var a := f*Vector3(s*w*.5,low,d*.5)
		var b := f*Vector3(s*w*.5,low,-d*.5)
		if s>0.:t.quad("steel_wall",a,b,b+U*(top-low),b+U*(top-low),roof.darkened(.1),Rect2(0,0,d,1.4))
		else:t.quad("steel_wall",b,a,b+U*(top-low),b+U*(top-low),roof.darkened(.1),Rect2(0,0,d,1.4))
	if garage:
		var e := frame_at(f,w,d,2)
		part(e,Vector3(1.6,-.1,.03),2.6,2.15,.07,Color("5a4038"),"steel_wall")
		return
	var n := 1 if w<8. else 3
	for i in n:
		var g := frame_at(f,w,d,0)
		part(g,Vector3(((i+.5)/n-.5)*w,-.1,.03),2.5 if w>8. else 1.1,2.15,.07,Color("6d7674"),"steel_wall")


func _axis(x: float) -> float:
	var xs := [-471.5,-347.7,-236.2,-168.9]
	var zs := [1399.04,1395.3,1391.93,1389.9]
	for i in 3:
		if x<=xs[i+1] or i==2:return lerpf(zs[i],zs[i+1],clampf((x-xs[i])/(xs[i+1]-xs[i]),0.,1.))
	return zs[3]


func western(b: Dictionary,f: Transform3D) -> bool:
	var key: String = b.cg
	if not key in WEST:return false
	var w: float = b.cg_frame[2]
	var d: float = b.cg_frame[3]
	if key.begins_with("lmshed"):
		_shed(f,key,w,d)
		return true
	if key=="lm20b":
		_parts_shop(f,w,d)
		return true
	home(b,f,footprint(b,f))
	var e := ground_frame(f,0.,d*.5)
	e.origin.y = f.origin.y
	if key=="lm20":
		_april(e)
		_shops_20(e)
	elif key=="lm18":
		# Tall concrete plinth under the galleries and the grass bank.
		plane(e,-w*.5,w*.5,-1.6,2.38,Color("77756f"),"stone",.03)
		sow(f,-w*.5+2.,w*.5-2.,d*.5+1.,d*.5+8.,.95)
	elif key=="lm19":
		var g := frame_at(f,w,d,2)
		porch_marker(g,"ЛЕРМОНТОВА","19",-d*.5+1.45,2.1)
	return true


func _april(e: Transform3D) -> void:
	# The street falls to the east, one more storey opens there.
	var yellow := Color("cdb465")
	var x0 := -66.05
	var x1 := -48.6
	plane(e,x0,x1,-2.6,-.75,Color("51545c"),"plaster",.07)
	plane(e,x0,x1,-.75,1.86,yellow,"plaster",.06)
	part(e,Vector3((x0+x1)*.5,1.86,.05),x1-x0,.36,.14,Color("1d3f93"),"enamel")
	for q: Array in [[-62.9,.62],[-59.65,2.05],[-57.05,1.1],[-54.5,1.05]]:
		window(pos(e,q[0],-.38,.07),q[1],1.5,3 if q[1]>2. else 1,.0,MILK)
	letters("ДАРУХАНӘ АПТЕКА",pos(e,-61.,1.36,.09),4.1,.36,Color("f0ede2"),.03)
	var heart := e*Vector3(-58.45,1.36,.09)
	rod(heart,heart+e.basis.z*.05,.3,Color("a83a4a"),"enamel",16)
	letters("АПРЕЛЬ",pos(e,-56.75,1.36,.09),2.7,.46,Color("f4f1ea"),.03)


func _shops_20(e: Transform3D) -> void:
	# Pink ground floor with dark shop windows up to the ochre porch.
	var pink := Color("b98f83")
	plane(e,-48.6,-13.2,-2.2,-.5,Color("5b5653"),"plaster",.135)
	plane(e,-48.6,-13.2,-.5,1.86,pink,"plaster",.13)
	part(e,Vector3(-30.9,1.86,.1),35.4,.16,.2,Color("8a6a62"),"enamel")
	for x: float in [-41.2,-36.6,-32.,-24.4,-20.6]:
		window(pos(e,x,-.42,.145),1.9,1.65,2,.0,Color("5b4640"))
	for x: float in [-38.9,-28.2]:
		var q := ground_frame(e,x,.135)
		entry(q,1.7,Color("31529c"),2,1.1,Color("31529c"),false,0.,false,1.1)
	# Round red awning over the next shop, its sign is not legible.
	var g := ground_frame(e,-16.7,.135)
	entry(g,2.,Color("7c3029"),2,1.2,Color("6a5a50"),false,0.,false,1.2)
	_half_awning(pos(e,-16.7,1.45,.14),2.9,1.15,1.05,Color("b3392c"))
	# Brown sheet over the plinth, farther west.
	plane(e,-2.2,66.,-2.,1.86,Color("4c3732"),"steel_wall",.135)
	for x: float in [6.,17.,29.,41.,52.]:part(e,Vector3(x,.55,.14),.55,.3,.05,SMOKE,"metal")
	# Raised shop with an ochre front, side stair down to the west.
	var ochre := Color("c79a45")
	var low := 1.9
	plane(e,-11.8,-7.95,-1.6,low+2.9,ochre,"plaster",.14)
	plane(e,-7.95,-6.45,low+2.25,low+2.9,ochre,"plaster",.14)
	plane(e,-6.45,-2.2,-1.6,low+2.9,ochre,"plaster",.14)
	window(pos(e,-4.05,low+.78,.15),1.9,1.5,3,.0,MILK)
	window(pos(e,-10.2,low+.78,.15),1.3,1.5,2,.0,MILK)
	part(e,Vector3(-7.2,low,.11),1.4,2.25,.09,Color("4b4c50"),"enamel")
	pane(pos(e,-7.2,low+.9,.165),.8,1.15)
	part(e,Vector3(-8.1,low-.18,.85),4.,.18,1.7,CONCRETE,"stone")
	plane(e,-10.1,-6.1,-1.8,low-.18,Color("40302d"),"steel_wall",1.68)
	plane(pos(e,-10.1,0,.85,-PI*.5),-.85,.85,-1.8,low-.18,Color("40302d"),"steel_wall")
	t.add_deck(pos(e,-8.1,0,.85),4.,1.7,e.origin.y+low)
	var foot := t.gy((e*Vector3(-1.9,0,.85)).x,(e*Vector3(-1.9,0,.85)).z)
	var fall := e.origin.y+low-foot.y
	var n := maxi(4,roundi(fall/.165))
	var run := .31
	for j in n:
		var y := low-fall*(j+1)/n
		part(e,Vector3(-6.1+run*(j+.5),y-.32,.85),run+.02,.32,1.5,CONCRETE.darkened(.05),"stone")
		t.add_deck(pos(e,-6.1+run*(j+.5),0,.85),run+.02,1.5,e.origin.y+y)
	for z: float in [.14,1.6]:
		var a := e*Vector3(-6.1,low,z)
		var c := e*Vector3(-6.1+run*n,low-fall,z)
		for y: float in [.5,.95]:rod(a+U*y,c+U*y,.024,SILVER,"steel",6)
		for j in 6:
			var p := a.lerp(c,j/5.)
			rod(p,p+U*.95,.02,SILVER,"steel",6)
		t.rail(Town.v2(a),Town.v2(c))
	var l := e*Vector3(-10.05,low,1.62)
	var r := e*Vector3(-6.1,low,1.62)
	for y: float in [.5,.95]:rod(l+U*y,r+U*y,.024,SILVER,"steel",6)
	for j in 5:
		var p := l.lerp(r,j/4.)
		rod(p,p+U*.95,.02,SILVER,"steel",6)
	t.rail(Town.v2(l),Town.v2(r))
	t.rail(Town.v2(l),Town.v2(e*Vector3(-10.05,low,.1)))
	_half_awning(pos(e,-7.6,low+2.45,.05),3.3,.55,1.5,Color("b9bcbc"))
	t.small_lamp(e*Vector3(-7.2,low+2.35,.5),.15)


func _half_awning(f: Transform3D,w: float,rise: float,depth: float,c: Color) -> void:
	# Barrel awning, flat bottom, closed front.
	var n := 12
	var front := f.basis.z*depth
	for i in n:
		var a := PI*i/n
		var b := PI*(i+1)/n
		var p := f*Vector3(-cos(a)*w*.5,sin(a)*rise,0)
		var q := f*Vector3(-cos(b)*w*.5,sin(b)*rise,0)
		t.quad("metal",p+front,q+front,q,p,c,Rect2(0,0,.3,depth))
		t.quad("enamel",f*Vector3(-cos(a)*w*.5,0,depth),f*Vector3(-cos(b)*w*.5,0,depth),q+front,p+front,c.darkened(.08),Rect2(0,0,.3,rise))
		rod(p+front,q+front,.028,c.lightened(.2),"enamel",5,-1,false)
	part(f,Vector3(0,-.05,depth*.5),w,.05,depth,c.darkened(.25),"enamel")


func _parts_shop(f: Transform3D,w: float,d: float) -> void:
	# Prestizh-Avto: white box, name in red across the top, two boards.
	var white := Color("d5d9da")
	var teal := Color("2b7d80")
	var high := 4.55
	for i in 4:
		var e := frame_at(f,w,d,i)
		var span := w if i<2 else d
		plane(e,-span*.5,span*.5,-1.2,high,white if i!=1 else Color("b9bfbf"),"siding_wall")
		part(e,Vector3(0,-1.,.02),span+.04,1.45,.06,teal,"enamel")
		part(e,Vector3(0,high,.02),span+.14,.14,.2,teal.darkened(.15),"enamel")
		if i==0:
			letters("ПРЕСТИЖ-АВТО",pos(e,-.45,3.95,.05),9.1,.72,Color("9f2530"),.05)
			# Pictures of the boards are not copied, only their fields.
			part(e,Vector3(-2.55,.6,.03),4.6,2.75,.06,Color("cfd5d3"),"enamel")
			part(e,Vector3(-3.3,2.95,.07),2.7,.26,.03,Color("b0766d"),"enamel")
			part(e,Vector3(2.35,.6,.03),5.1,2.85,.06,Color("3f4d63"),"enamel")
			part(e,Vector3(1.45,3.08,.07),2.2,.2,.03,Color("8f6a68"),"enamel")
			for j in 7:part(e,Vector3(1.05,2.7-j*.21,.07),1.4+.3*((j*5)%3),.05,.02,Color("a9b4c4"),"enamel")
			for j in 9:part(e,Vector3(-4.3+(j%5)*.85,2.2-.75*(j/5),.07),.45,.26,.02,Color("6f7f80"),"enamel")
			part(e,Vector3(5.75,.6,.03),1.4,2.6,.07,white,"enamel")
			var q := ground_frame(e,-5.75,.05)
			entry(q,1.3,teal,2,1.,Color("dfe3e2"),false,0.,false,1.)
		elif i>1:
			window(pos(e,1.4,1.1,.03),1.6,1.2,2,.0,MILK)
	flat_cap(footprint_box(f,w,d),f.origin.y+high+.05,Color("3f79a6"))
	# Flower bed before the boards.
	sow(f,-5.,6.,d*.5+1.,d*.5+2.6,.3)
	for i in 15:
		var q := f*Vector3(-5.+i*.78,0,d*.5+1.5+.7*wear.randf())
		_shrub(t.gy(q.x,q.z),wear.randf_range(.42,.68))


func footprint_box(f: Transform3D,w: float,d: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q: Array in [[-1,1],[1,1],[1,-1],[-1,-1]]:out.append(Town.v2(f*Vector3(q[0]*w*.5,0,q[1]*d*.5)))
	return out


func trodden(points: Array,width: float) -> void:
	# Strip of pale earth laid a few centimetres over the lawn.
	if not t.mats.has("lm_trodden"):
		var m := ShaderMaterial.new()
		m.shader = load("res://game/sh/trodden.gdshader")
		m.set_shader_parameter("mineral",load("res://tex/gravel_floor_02_d.jpg"))
		m.set_shader_parameter("relief",load("res://tex/gravel_floor_02_n.jpg"))
		m.set_shader_parameter("chips",load("res://tex/asphalt_02_h.jpg"))
		m.set_shader_parameter("snow",load("res://tex/snow_02_d.jpg"))
		t.mats.lm_trodden = m
	var line: Array[Vector2] = []
	for i in points.size()-1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i+1]
		var n := maxi(1,ceili(a.distance_to(b)))
		for j in n:line.append(a.lerp(b,float(j)/n))
	line.append(points[-1])
	var rows := []
	for i in line.size():
		var way := (line[mini(i+1,line.size()-1)]-line[maxi(i-1,0)]).normalized()
		var side := way.orthogonal()
		var half := width*.5*(1.+.07*sin(i*.9)+.05*sin(i*2.3))
		var row: Array[Vector3] = []
		for k: Array in [[-1.,-.02],[-.72,.035],[.72,.035],[1.,-.02]]:
			var p: Vector2 = line[i]+side*k[0]*half
			row.append(t.gy(p.x,p.y)+U*k[1])
		rows.append(row)
	for i in rows.size()-1:
		if t.world.on(line[i].x,line[i].y).r>.55:continue
		for k in 3:
			var a: Vector3 = rows[i][k]
			var b: Vector3 = rows[i+1][k]
			var c: Vector3 = rows[i+1][k+1]
			var e: Vector3 = rows[i][k+1]
			var u := Color(1,1,1) if k==1 else Color(.35,1,1)
			if (b-a).cross(e-a).y>0.:t.quad("lm_trodden",a,b,c,e,u,Rect2(0,0,1,1))
			else:t.quad("lm_trodden",e,c,b,a,u,Rect2(0,0,1,1))
