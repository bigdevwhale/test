extends "res://game/streets/dostoevskogo_corner.gd"
## Koshevogo: terrace, block wall and earth path before no. 10
## (atmos_s1154_b3), fence and garage at the belt of the school (b9).

const KO_DARK := Color("3d4148")


func finish() -> void:
	for h: Dictionary in t.world.city.houses:
		if int(h.id)==28998704 and h.has("cg_frame"):
			var q: Array = h.cg_frame
			_ko_terrace(Transform3D(Basis(U,-float(q[4])),Vector3(q[0],h.y,q[1])),q[2],q[3])
	# Worn path between the spruces and the plinth of nos. 6 and 6A.
	var line := []
	for i in 29:line.append(Vector2(-932.6+.3*sin(i*.55)+.12*sin(i*1.4),1297.+i*1.95))
	trodden(line,1.05)
	_ko_fence([Vector2(-1056.3,1802.),Vector2(-1056.5,1837.)])
	_ko_garage(Transform3D(Basis(U,-.12),t.gy(-1046.5,1845.)))
	# Bare forecourt of the shop at no. 25B, open to the carriageway.
	gravel([Vector2(-890.6,1891.6),Vector2(-885.,1899.6),Vector2(-878.6,1908.4),Vector2(-872.2,1917.2),Vector2(-865.6,1926.4)],6.6,0.,.5)
	_ko_shop(Transform3D(Basis(U,-.943193),Vector3(-871.7392,t.gy(-874.3,1905.).y,1903.0824)))
	super.finish()


## Strip of road metal on the ground: ruts 1 for a lane with two tracks and 0
## for a yard, stone is the share of pale stone against bare earth.
func gravel(points: Array,width: float,ruts := 1.,stone := 1.) -> void:
	if not t.mats.has("roadmetal"):
		var m := ShaderMaterial.new()
		m.shader = load("res://game/sh/roadmetal.gdshader")
		m.set_shader_parameter("mineral",load("res://tex/gravel_floor_02_d.jpg"))
		m.set_shader_parameter("relief",load("res://tex/gravel_floor_02_n.jpg"))
		m.set_shader_parameter("chips",load("res://tex/asphalt_02_h.jpg"))
		m.set_shader_parameter("snow",load("res://tex/snow_02_d.jpg"))
		t.mats.roadmetal = m
	var line: Array[Vector2] = []
	for i in points.size()-1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i+1]
		var n := maxi(1,ceili(a.distance_to(b)/1.6))
		for j in n:line.append(a.lerp(b,float(j)/n))
	line.append(points[-1])
	var across := [-1.,-.72,-.4,0.,.4,.72,1.]
	var rows := []
	var run := 0.
	for i in line.size():
		if i:run += line[i].distance_to(line[i-1])
		var way := (line[mini(i+1,line.size()-1)]-line[maxi(i-1,0)]).normalized()
		var side := way.orthogonal()
		# The rim goes a little past the lane, the shader wears it away.
		var half := width*.62*(1.+.05*sin(i*.7)+.04*sin(i*1.9))
		var close := mini(3,mini(i,line.size()-1-i))
		half *= float([.3,.7,.92,1.][close])
		var row := []
		for k: float in across:
			var p: Vector2 = line[i]+side*k*half
			var inner := clampf((1.-absf(k))*1.7,0.,1.)*float([0.,.4,.8,1.][close])
			row.append([t.gy(p.x,p.y)+U*(.045 if absf(k)<.99 else .02),Color(inner,ruts,stone),Vector2(k*half,run)])
		rows.append(row)
	for i in rows.size()-1:
		for k in 6:
			var a: Array = rows[i][k]
			var b: Array = rows[i+1][k]
			var c: Array = rows[i+1][k+1]
			var e: Array = rows[i][k+1]
			var m: Vector3 = (a[0]+c[0])*.5
			if t.world.on(m.x,m.z).r>.6:continue
			if (b[0]-a[0]).cross(e[0]-a[0]).y>0.:_metal(a,b,c,e)
			else:_metal(e,c,b,a)


# Its own batch: past 420 m the ground map shows the lane, the horizon of the
# city does without these faces.
func _metal(a: Array,b: Array,c: Array,e: Array) -> void:
	if t.restoring:return
	var key := "roadmetal|%d|%d|420"%[floori(a[0].x/Town.TILE),floori(a[0].z/Town.TILE)]
	var q: Town.Batch = t.parts.get(key)
	if q==null:
		q = Town.Batch.new()
		t.parts[key] = q
	var way: Vector3 = b[0]-a[0]
	var n := way.cross(e[0]-a[0])
	if n.length_squared()<1e-9:n = way.cross(c[0]-a[0])
	n = n.normalized()
	way = way.normalized()
	var o := q.v.size()
	for v: Array in [a,b,c,e]:
		q.v.append(v[0])
		q.n.append(n)
		q.c.append(v[1])
		q.u.append(v[2])
		q.t.append_array([way.x,way.y,way.z,1.])
	q.i.append_array([o,o+2,o+1,o,o+3,o+2])


## Heap of rubble or crushed stone, r metres wide at the foot.
func heap(x: float,z: float,r: float,high: float,stone: float) -> void:
	var top := t.gy(x,z)+U*high
	var rim := []
	var mid := []
	for i in 13:
		var a := TAU*(i%12)/12.
		var l := r*(1.+.16*sin(a*3.+x)+.1*sin(a*5.+z))
		var p := t.gy(x+cos(a)*l,z+sin(a)*l)-U*.04
		rim.append([p,Color(1,0,stone),Vector2(p.x,p.z)])
		var q := t.gy(x+cos(a+.2)*l*.5,z+sin(a+.2)*l*.5)
		q.y = lerpf(p.y,top.y,.62+.08*sin(a*4.+z))
		mid.append([q,Color(1,0,stone),Vector2(q.x,q.z)])
	var peak := [top,Color(1,0,stone),Vector2(x,z)]
	for i in 12:
		_metal(rim[i+1],rim[i],mid[i],mid[i+1])
		_metal(mid[i+1],mid[i],peak,peak)


# No. 25B, atmos_s1154_3: shuttered door on three steps at the left end, two
# beds beside the landing and dark tubs at its steps.
func _ko_shop(f: Transform3D) -> void:
	var face := 2.944
	part(f,Vector3(-5.62,.0,face+.05),2.111,.8,.1,Color("eee8dd"),"enamel")
	for i in 3:part(f,Vector3(-5.62,-.3,face+.75-.3*i),2.7,.42+.15*i,.6,Color("a39c90").darkened(.04*i),"stone")
	for q: Array in [[-2.4,2.3],[3.3,1.7]]:
		part(f,Vector3(q[0],-.2,face+.62),q[1],.3,.95,Color("4a3d30"),"stone")
		for i in 4*int(q[1]+.7):
			var u: float = q[0]+q[1]*(fposmod(i*.377,1.)-.5)*.9
			var z := face+.3+.62*fposmod(i*.61,1.)
			var tall := .28+.24*fposmod(i*.43,1.)
			for s: float in [-.09,0.,.09]:rod(f*Vector3(u,.08,z),f*Vector3(u+s,.1+tall,z+s*.6),.022,Color("5d7a38").darkened(.12*(i%3)),"enamel",4)
	for u: float in [-.75,1.85]:part(f,Vector3(u,-.1,face+2.75),.5,.5,.5,Color("33302f"),"stone")


func _ko_terrace(f: Transform3D,w: float,d: float) -> void:
	var a := d*.5
	var b := d*.5+3.05
	var line := []
	var n := ceili(w/2.4)
	for i in n:
		var x := -w*.5+w*(i+.5)/n
		var foot := ground_frame(f,x,b+.25)
		var top := f.origin.y-.06
		var rise := top-foot.origin.y
		# Further south the street is as high as the house.
		if rise<.08:continue
		var l := w/n
		var p := f*Vector3(x,-.05,b)
		var g := Transform3D(f.basis,p)
		t.quad("stone",f*Vector3(x-l*.5,-.04,b),f*Vector3(x+l*.5,-.04,b),f*Vector3(x+l*.5,-.02,a),f*Vector3(x-l*.5,-.02,a),Color("8d877f"),Rect2(x,0,l,3.))
		var lower := minf(.58,rise)
		part(g,Vector3(0,-rise-.35,0),l-.02,lower+.35,.36,Color("9a8672").darkened(.05*(i%3)),"stone")
		if rise>lower+.05:
			part(g,Vector3(0,-rise+lower,-.04),l-(.03 if i%4 else .09),rise-lower,.3,Color("a8967f").darkened(.06*((i+1)%3)),"stone")
	for i in 40:
		var q := f*Vector3(lerpf(-w*.5,w*.5,i/39.),0,b+1.15+.16*sin(i*.7))
		line.append(Vector2(q.x,q.z))
	trodden(line,1.25)


func _ko_fence(line: Array) -> void:
	var dark := Color("2b2d2e")
	var a: Vector2 = line[0]
	var b: Vector2 = line[1]
	var n := ceili(a.distance_to(b)/2.5)
	for i in n:
		var p := a.lerp(b,float(i)/n)
		var q := a.lerp(b,(i+1.)/n)
		var g := t.gy(p.x,p.y)
		var h := t.gy(q.x,q.y)
		rod(g-U*.2,g+U*1.35,.035,dark,"enamel",6)
		for y: float in [.22,1.15]:rod(g+U*y,h+U*y,.018,dark,"enamel",4)
		for k in 14:
			var s := g.lerp(h,(k+.5)/14.)
			rod(s+U*.12,s+U*1.28,.009,dark,"enamel",4)
	t.rail(a,b,minf(t.gy(a.x,a.y).y,t.gy(b.x,b.y).y)-.2,maxf(t.gy(a.x,a.y).y,t.gy(b.x,b.y).y)+1.4)


func _ko_garage(f: Transform3D) -> void:
	var w := 12.6
	var d := 8.2
	for side in 4:
		var g := frame_at(f,w,d,side)
		var l := w if side<2 else d
		plane(g,-l*.5,l*.5,-.6,2.6,Color("8f8d86"),"plaster")
		if side==0:
			for u: float in [-3.1,3.1]:part(g,Vector3(u,0,.03),2.9,2.25,.06,Color("5d6266"),"metal")
	roof(f,w,d,2.6,1.5,Color("6e2a32"),true,Color("a6a49e"),.35)
	rect(f,w,d)
