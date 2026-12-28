extends "res://game/streets/west_lanes.gd"
## Private side of Stepnaya and Stepnoy lane from tools/stepnaya_yards.py.
## Own shapes: the shelter with the bins, the brick arch of no. 36 and the bent
## teal sheets of Stepnoy 13.

func far(set_: Dictionary) -> void:
	dirt_mats()
	tar_mat()
	if not t.restoring:
		for q: Array in set_.roads:roadway(q[0],q[1],q[2])
		street(set_.tar)
	dice.seed=1093
	for item: Dictionary in set_.extra:
		var r: Array=item.rect
		home(frame_of(r,t.world.ground(r[0],r[1])+.12),r[2],r[3],item.kam)
	for g: Dictionary in set_.garages:lockup(g)
	for f: Dictionary in set_.fences:fence(f)
	for g: Dictionary in set_.gates:gate(g)
	for p: Array in set_.poles:line_post(p)
	for line: Array in set_.wires:overhead(line)
	shelter(set_.bins)
	archway(set_.arch)
	for h: Array in set_.hoods:hood(h)
	for q: Array in set_.piers:
		var f := frame_of([q[0],q[1],1.,1.,set_.arch[2]],0.)
		f.origin.y=ground(f.origin)
		if t.restoring:break
		part(f,Vector3(0,-.4,0),.36,3.,.36,Color("9c4a35"),"brickw")
		for k in 6:part(f,Vector3(0,.2+k*.42,0),.375,.2,.375,Color("c9a267"),"brickw")
	Grass.plant(self,set_.tufts,1093)
	Grass.plant(self,set_.rough,1095)
	thujas(set_.thujas)

# Also needed when the finished town is read from the cache.
func tar_mat() -> void:
	if not t.mats.has("fresh_tar"):
		var m := ShaderMaterial.new()
		m.shader=preload("res://game/sh/fresh_tar.gdshader")
		m.set_shader_parameter("mineral",preload("res://tex/gravel_floor_02_d.jpg"))
		m.set_shader_parameter("relief",preload("res://tex/gravel_floor_02_n.jpg"))
		m.set_shader_parameter("tar",preload("res://tex/asphalt_02_d.jpg"))
		m.set_shader_parameter("chips",preload("res://tex/asphalt_02_h.jpg"))
		t.mats.fresh_tar=m

# Carriageway of the street, see tar() in tools/stepnaya_yards.py. A row holds
# x, z, unit normal to the right, half width, age, end fade and for the left and
# the right side the presence of the shoulder and the height of the earth.
func street(rows: Array) -> void:
	var before := []
	var tone := []
	var run := 0.
	for i in rows.size():
		var q: Array=rows[i]
		var row := []
		var now := []
		if i:run+=Vector2(q[0],q[1]).distance_to(Vector2(rows[i-1][0],rows[i-1][1]))
		for k: Array in [[-1.,1.6,-.05],[-1.,1.05,1.],[-1.,.6,0.],[-1.,0.,0.],[0.,0.,0.],[1.,0.,0.],[1.,.6,0.],[1.,1.05,1.],[1.,1.6,-.05]]:
			var side := 8 if k[0]>0. else 6
			var w: float=k[0]*(float(q[4])+k[1])
			var earth: float=q[side+1]
			var lift: float=.055-.02*minf(1.,k[1])+(k[2] if k[2]<0. else k[2]*earth*.2)  # torn strip, no bank under the gaps
			row.append(t.gy(q[0]+q[2]*w,q[1]+q[3]*w)+U*lift)
			now.append([Color(q[5],q[side],clampf(earth*14.,0.,1.),q[10]),Vector2(k[1] if k[0]!=0. else -float(q[4]),run)])
		if before.size():
			for k in 8:
				if k in [0,1,2] and q[6]<.02 and rows[i-1][6]<.02:continue
				if k in [5,6,7] and q[8]<.02 and rows[i-1][8]<.02:continue
				laid(before[k],before[k+1],row[k+1],row[k],[tone[k],tone[k+1],now[k+1],now[k]],"fresh_tar")
		before=row
		tone=now

# Dark columnar thujas behind the fence of no. 48, panorama r50.
func thujas(rows: Array) -> void:
	if not t.hedge:return
	var sprays := []
	for q: Array in rows:
		var p := t.gy(q[0],q[1])
		var h: float=q[2]
		obstacle(p,.3,8)
		for i in 6:
			var size := lerpf(1.25,.5,i/5.)*h/3.4
			sprays.append(Transform3D(Basis(U,i*2.1+h),p+U*h*(.02+.145*i)).scaled_local(Vector3(size*.8,size*1.35,size*.8)))
	t.many(t.hedge,sprays,[],150.)

# Long open shed of ochre sheets for five bins, its last bays are closed with a
# blue and an orange leaf. Their small print is not reproduced.
func shelter(r: Array) -> void:
	var f := frame_of(r,0.)
	f.origin.y=ground(f.origin)+.04
	var w: float=r[2]
	var d: float=r[3]
	var steel := Color("4a4038")
	var ochre := Color("b5832c")
	t.rail(Town.v2(f*Vector3(-w*.5,0,-d*.5)),Town.v2(f*Vector3(w*.5,0,-d*.5)))
	rect(pos(f,w*.5-1.9,0,0),3.8,d)
	for i in 5:rect(pos(f,-w*.5+1.+1.75*i,0,-.1),1.15,1.05)
	if t.restoring:return
	part(f,Vector3(0,-.6,0),w+.4,.62,d+.5,AGED,"stone")
	part(f,Vector3(0,.1,-d*.5),w,1.75,.05,ochre,"steel_wall")
	for s: int in [-1,1]:part(f,Vector3(s*w*.5,.1,0),.05,1.75,d,ochre,"steel_wall")
	part(pos(f,0,1.98,0).rotated_local(R,.09),Vector3.ZERO,w+.2,.05,d+.35,ochre.darkened(.12),"steel_wall")
	for i in 8:
		var x := w*(i/7.-.5)
		rod(f*Vector3(x,-.1,d*.5),f*Vector3(x,2.05,d*.5),.035,steel,"enamel",6)
		rod(f*Vector3(x,2.05,d*.5),f*Vector3(x,1.88,-d*.5),.028,steel,"enamel",5)
	rod(f*Vector3(-w*.5,2.05,d*.5),f*Vector3(w*.5,2.05,d*.5),.035,steel,"enamel",6)
	var dark := Color("3c4240")
	for i in 5:
		var b := pos(f,-w*.5+1.+1.75*i,.1,-.1,dice.randf_range(-.06,.06))
		for s: int in [-1,1]:
			for z: int in [-1,1]:part(b,Vector3(s*.42,0,z*.36),.09,.14,.09,Color("202224"),"enamel")
		part(b,Vector3(0,.14,0),1.02,.5,.86,dark,"paint")
		part(b,Vector3(0,.6,0),1.14,.52,.98,dark.lightened(.04),"paint")
		part(b,Vector3(0,1.12,0),1.24,.06,1.06,dark.darkened(.25),"enamel")
		part(b,Vector3(0,1.1,0),1.,.085,.84,Color("171817"),"paint")
	# Closed bays with windows for bottles and paper.
	for q: Array in [[w*.5-2.85,1.86,Color("2648a0")],[w*.5-.95,1.86,Color("c67a22")]]:
		var g := pos(f,q[0],0,d*.5+.03)
		part(g,Vector3(0,.12,0),q[1],1.95,.05,q[2],"paint")
		part(g,Vector3(0,1.62,.03),float(q[1])*.62,.1,.012,Color("dfe3e6"),"enamel")
		part(g,Vector3(0,1.4,.03),float(q[1])*.4,.07,.012,Color("dfe3e6"),"enamel")
		for s: int in [-1,1]:
			part(g,Vector3(s*.42,.82,.03),.52,.36,.02,Color("e3b13a"),"enamel")
			part(g,Vector3(s*.42,.88,.045),.4,.24,.02,Color("15171a"),"paint")

# Red brick gate with ochre courses and an iron wicket under a round head.
func archway(r: Array) -> void:
	var f := frame_of([r[0],r[1],1.,1.,r[2]],0.)
	f.origin.y=ground(f*Vector3(0,0,.6))+.03
	rect(pos(f,-1.02,0,0),.95,.6)
	rect(pos(f,1.02,0,0),.95,.6)
	rect(f,1.2,.2)
	if t.restoring:return
	var brick := Color("9c4a35")
	var pale := Color("b48a4c")
	for s: int in [-1,1]:
		part(f,Vector3(s*1.02,-.8,0),.92,3.1,.58,brick,"brickw")
		for k in 5:part(f,Vector3(s*1.3,.25+k*.42,.02),.4,.06,.61,pale,"brickw")
		part(f,Vector3(s*1.24,.1,.27),.34,2.1,.14,brick.darkened(.1),"brickw")
	for i in 12:
		var x := (i-5.5)*.1
		var y := 1.72+sqrt(maxf(0.,.34-x*x))
		part(f,Vector3(x,y,0),.104,2.75-y,.56,brick,"brickw")
	for i in 11:
		var a := PI*(i+.5)/11.
		var q := pos(f,cos(a)*.66,1.72+sin(a)*.66,.28)
		q.basis=q.basis*Basis(B,a-PI*.5)
		part(q,Vector3(0,-.09,0),.17,.18,.06,pale if i%2 else brick.lightened(.08),"brickw")
	for i in 13:part(f,Vector3((i-6)*.235,2.36,.06),.12,.16,.62,pale,"brickw")
	part(f,Vector3(0,2.75,0),3.05,.12,.74,brick.darkened(.12),"brickw")
	part(f,Vector3(0,2.87,0),2.9,.1,.8,pale,"stone")
	var iron := Color("26282c")
	for i in 9:
		var x := (i-4)*.13
		part(f,Vector3(x,.05,.0),.022,1.66+sqrt(maxf(0.,.31-x*x)),.022,iron,"enamel")
	for y: float in [.1,.85,1.72]:part(f,Vector3(0,y,0),1.14,.04,.03,iron,"enamel")
	for y: float in [.46,1.28]:
		for s: int in [-1,1]:ring(f*Vector3(s*.27,y,.02),f.basis.z,.2,.015,iron.lightened(.12),"enamel",14,5)
	ring(f*Vector3(0,1.98,.02),f.basis.z,.17,.015,iron.lightened(.12),"enamel",14,5)

# Bent polycarbonate over a yard: x, z, width, depth, angle, height, rise. The
# vault runs across the gate and shows its thin ribs to the lane.
func hood(r: Array) -> void:
	var f := frame_of(r,0.)
	f.origin.y=ground(f.origin)
	var w: float=r[2]
	var d: float=r[3]
	var h: float=r[5]
	var rise: float=r[6]
	var teal := Color("1f8f86")
	for x: int in [-1,1]:
		for z: int in [-1,1]:
			var p := f*Vector3(x*(w*.5-.1),0,z*(d*.5-.1))
			p.y=ground(p)
			obstacle(p,.07,6)
			if not t.restoring:rod(p-U*.3,f*Vector3(x*(w*.5-.1),h,z*(d*.5-.1)),.05,IRON_POST,"enamel",7)
	if t.restoring:return
	const N := 12
	for i in N:
		var u0 := float(i)/N
		var u1 := float(i+1)/N
		var p := Vector2((u0-.5)*(w+.3),h+sin(u0*PI)*rise)
		var q := Vector2((u1-.5)*(w+.3),h+sin(u1*PI)*rise)
		t.quad("enamel",f*Vector3(p.x,p.y,d*.5),f*Vector3(q.x,q.y,d*.5),f*Vector3(q.x,q.y,-d*.5),f*Vector3(p.x,p.y,-d*.5),teal,Rect2(0,0,.8,d))
		t.quad("enamel",f*Vector3(q.x,q.y-.02,d*.5),f*Vector3(p.x,p.y-.02,d*.5),f*Vector3(p.x,p.y-.02,-d*.5),f*Vector3(q.x,q.y-.02,-d*.5),teal.lightened(.12),Rect2(0,0,.8,d))
		for k in 4:
			var z := d*(k/3.-.5)
			rod(f*Vector3(p.x,p.y-.05,z),f*Vector3(q.x,q.y-.05,z),.022,IRON_POST,"enamel",5)
	rod(f*Vector3(-w*.5,h,d*.5),f*Vector3(w*.5,h,d*.5),.035,IRON_POST,"enamel",6)
