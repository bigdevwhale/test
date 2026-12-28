extends "res://game/temples.gd"
## Fence, steps, hedges and the brick house with the turquoise dome beside the
## Ikhlas mosque. Panoramas of 25 May 2025, see tools/ikhlas_yard.py. The door
## and the far sides of the house are hidden on them and estimated.
const BRICK := Color("d7985c")
const BROWN := Color("5a4034")
const TURQ := Color("45bcab")
const FENCE_ := Color("3a3230")
const PINK := Color("d3a48f")
const HOUSE := Vector3(1063.4,-17.771,-155.4)
var yard: Dictionary

func build() -> void:
	yard=t.d.ikhlas
	enclosure()
	flight(yard.flights[0],PINK,false)
	flight(yard.flights[1],Color("c9c3b5"),true)
	hedges()
	white_kerb()
	side_gate()
	madrasa(Transform3D(Basis(U,-.5236),HOUSE))

func at_ground(p: Vector2) -> Vector3:
	return t.gy(p.x,p.y)

func panel() -> void:
	# One bay, 2.4 m long, posts are separate.
	for y: float in [.16,.82,1.34]:rod(Vector3(-1.2,y,0),Vector3(1.2,y,0),.016,FENCE_,"enamel",6)
	for i in 15:
		var x := -1.12+i*.16
		rod(Vector3(x,.1,0),Vector3(x,1.42,0),.0085,FENCE_,"enamel",5)

func post() -> void:
	rod(-U*.3,U*1.5,.032,FENCE_,"enamel",8)
	ball(U*1.52,Vector3(.045,.045,.045),FENCE_,"enamel",8)

func column() -> void:
	part(Transform3D.IDENTITY,-U*.2,.17,2.35,.17,FENCE_,"enamel")
	part(Transform3D.IDENTITY,U*2.15,.23,.05,.23,FENCE_,"enamel")

func enclosure() -> void:
	var bays := []
	var posts := []
	var gates := []
	var head := Vector2(yard.flights[0][3],yard.flights[0][4])
	var side := Vector2(yard.flights[1][3],yard.flights[1][4])
	for i in yard.fence.size()-1:
		var a := Vector2(yard.fence[i][0],yard.fence[i][1])
		var b := Vector2(yard.fence[i+1][0],yard.fence[i+1][1])
		var along := (b-a).normalized()
		# Openings where a flight comes up, measured along this run.
		var cuts := [[0.,0.]]
		for g: Array in [[head,2.35],[side,1.05]]:
			var s: float=(g[0]-a).dot(along)
			if s>0. and s<a.distance_to(b) and absf((g[0]-a).cross(along))<1.5:cuts.append([s-g[1],s+g[1]])
		cuts.append([a.distance_to(b),a.distance_to(b)])
		for k in cuts.size()-1:
			var from: float=cuts[k][1]
			var to: float=cuts[k+1][0]
			var n := maxi(1,roundi((to-from)/2.4))
			for j in n+1:
				posts.append(Transform3D(Basis.IDENTITY,at_ground(a+along*lerpf(from,to,float(j)/n))))
				if j==n:continue
				var p := at_ground(a+along*lerpf(from,to,float(j)/n))
				var q := at_ground(a+along*lerpf(from,to,float(j+1)/n))
				var x := (q-p)/2.4
				bays.append(Transform3D(Basis(x,U,Vector3(-along.y,0,along.x)),(p+q)*.5))
			t.rail(a+along*from,a+along*to)
		if cuts.size()>2 and i==1:
			for off: float in [-2.35,-1.2,1.2,2.35]:
				var p := at_ground(head+along*off)
				gates.append(Transform3D(Basis(U,-along.angle()),p))
				obstacle(p,.11,8)
			for s: float in [-1.,1.]:
				# Both leaves stand open towards the court.
				var h := at_ground(head+along*1.2*s)
				var f := Transform3D(Basis(U,-along.angle()+PI*.5),h+Vector3(along.y,0,-along.x)*.62)
				bays.append(f.scaled_local(Vector3(.5,1.1,1)))
				bays.append(Transform3D(Basis(U,-along.angle()),at_ground(head+along*1.78*s)).scaled_local(Vector3(.46,1.1,1)))
				t.rail(head+along*1.2*s,head+along*2.35*s)
	t.many(t.shape(panel),bays,[],210)
	t.many(t.shape(post),posts,[],260)
	t.many(t.shape(column),gates,[],320)

func flight(row: Array,col: Color,rails: bool) -> void:
	var a := Vector3(row[0],row[2],row[1])
	var b := Vector3(row[3],row[5],row[4])
	var w: float=row[6]
	var flat := Vector3(b.x-a.x,0,b.z-a.z)
	var run := flat.length()
	var along := flat/run
	var across := U.cross(along)
	var n := maxi(3,roundi((b.y-a.y)/.158))
	var h := (b.y-a.y)/n
	# Groups of steps with level paving in between.
	var landing := 1.55 if rails else 1.1
	var groups := ceili(n/4.)
	landing=clampf((run-.29*n)/maxf(groups-1,1),0.,landing)
	var tread := (run-landing*(groups-1))/n
	var s := 0.
	var face := U.cross(across)
	for i in n:
		var deep := tread+(landing if i%4==3 and i<n-1 else 0.)
		var y := a.y+h*(i+1)
		var f := Transform3D(Basis(across,U,along),Vector3(a.x,y,a.z)+along*(s+deep*.5))
		part(f,-U*.5,w,.44,deep,col.darkened(.25),"stone")
		part(f,-U*.06,w,.06,deep-.012,col,"paver")
		part(f,-U*.115-B*(deep*.5-.03),w,.112,.075,Color("c2b3a3") if not rails else col,"stone")
		t.add_deck(f,w,deep+.004,y)
		s+=deep
	for side: float in [-1.,1.]:
		var p := a+across*side*(w*.5+.09)
		var q := b+across*side*(w*.5+.09)
		var mid := (p+q)*.5
		if rails:
			for j in 5:
				var v := p.lerp(q,j/4.)
				rod(v-U*.25,v+U*1.,.024,FENCE_,"enamel",7)
			for y: float in [.3,.62,.98]:rod(p+U*y,q+U*y,.022 if y>.9 else .013,FENCE_,"enamel",7)
			t.rail(Town.v2(p),Town.v2(q))
		else:
			var tr := Transform3D(Basis(across,(q-p).normalized().cross(across),(q-p).normalized()),mid)
			part(tr,-U*.32,.16,.36,p.distance_to(q),Color("b9b2a6"),"stone")

func white_kerb() -> void:
	# Stones in line with the edge of the asphalt, their lime half worn off.
	var gen := RandomNumberGenerator.new()
	gen.seed=1022
	for i in yard.kerb.size()-1:
		var a := at_ground(Vector2(yard.kerb[i][0],yard.kerb[i][1]))
		var b := at_ground(Vector2(yard.kerb[i+1][0],yard.kerb[i+1][1]))
		var x := a.direction_to(b)
		var z := x.cross(U).normalized()
		var tone := Color("f0eee6").lerp(Color("aba69a"),gen.randf()*.5)
		part(Transform3D(Basis(x,z.cross(x),z),a.lerp(b,.5)),-U*.2,a.distance_to(b)-.008,.32,.16,tone,"stone")

func side_gate() -> void:
	# Green gate under a rounded green canopy at the head of the narrow flight
	# (1083,-137 in May 2025). The leaf stands open.
	const GREEN := Color("2f8f3c")
	var row: Array=yard.flights[1]
	var u := Vector3(row[3]-row[0],0,row[4]-row[1]).normalized()
	var f := Transform3D(Basis(U.cross(-u),U,-u),t.gy(row[3],row[4])+u*.5)
	for x: float in [-1.12,1.12]:
		for z: float in [-.8,.8]:rod(f*Vector3(x,-.2,z),f*Vector3(x,2.15,z),.035,GREEN.darkened(.2),"enamel",8)
		obstacle(f*Vector3(x,0,0),.09,8)
	var last := PackedVector3Array()
	for i in 13:
		var a := PI*i/12.
		var p := Vector3(-cos(a)*1.3,2.15+sin(a)*.72,0)
		var now := PackedVector3Array([f*(p+B*1.05),f*(p-B*1.05)])
		if i>0:
			var uv := Rect2(0,0,.4,2.1)
			t.quad("enamel",last[0],now[0],now[1],last[1],Color("55b84e"),uv)
			t.quad("enamel",now[0],last[0],last[1],now[1],Color("3f9a42"),uv)
		last=now
	for z: float in [-.95,.95]:
		var bow := PackedVector3Array()
		for i in 13:bow.append(f*Vector3(-cos(PI*i/12.)*1.28,2.14+sin(PI*i/12.)*.7,z))
		pipe(bow,.03,GREEN.darkened(.15),"enamel",6)
	var leaf := at(f,-1.08,0,-.8,PI*.5+.12)
	part(leaf,Vector3(.95,.08,0),1.85,1.95,.05,GREEN,"steel")

func hedges() -> void:
	# Loose flowering shrubs on both sides of the wide steps.
	var row: Array=yard.flights[0]
	var a := Vector2(row[0],row[1])
	var b := Vector2(row[3],row[4])
	var along := (b-a).normalized()
	var across := Vector2(-along.y,along.x)
	var out := []
	var gen := RandomNumberGenerator.new()
	gen.seed=26026
	for side: float in [-1.,1.]:
		for i in 11:
			for k in 2:
				var p := a+along*(.5+i*.95+gen.randf_range(-.2,.2))+across*side*(3.15+k*.95+gen.randf_range(-.15,.2))
				if along.dot(p-a)>a.distance_to(b)-.7:continue
				var size := gen.randf_range(.62,.98)
				out.append(Transform3D(Basis(U,gen.randf()*TAU).scaled_local(Vector3(size*gen.randf_range(.9,1.15),size*gen.randf_range(.75,1.1),size)),t.gy(p.x,p.y)))
	if t.hedge:t.hedge.call("plant",t,out,190.,true)

# ------------------------------------------------------------ brick house
func octagon(f: Transform3D,y: float,h: float,r0: float,r1: float,c: Color,mat: String) -> void:
	for i in 8:
		var s := f.rotated_local(U,i*PI/4.)
		var w0 := r0*.41421
		var w1 := r1*.41421
		t.quad(mat,s*Vector3(-w0,y,r0),s*Vector3(w0,y,r0),s*Vector3(w1,y+h,r1),s*Vector3(-w1,y+h,r1),c,Rect2(0,0,2.*w0,Vector2(h,r0-r1).length()))

func casement(f: Transform3D,w: float,h: float) -> void:
	# White frame flush in the brick, dark glass.
	t.quad("enamel",f*Vector3(-w*.5,0,.012),f*Vector3(w*.5,0,.012),f*Vector3(w*.5,h,.012),f*Vector3(-w*.5,h,.012),Color("27383d"),Rect2(0,0,w,h))
	for s: float in [-1.,1.]:part(f,Vector3(s*(w*.5-.03),0,.02),.06,h,.06,CHALK,"enamel")
	for y: float in [0.,h*.68,h-.06]:part(f,Vector3(0,y,.02),w,.06,.06,CHALK,"enamel")
	part(f,Vector3(0,-.07,.07),w+.16,.06,.2,CHALK,"enamel")
	part(f,Vector3(0,h,.02),w+.22,.2,.07,BRICK.darkened(.16),"brick")

func madrasa(f: Transform3D) -> void:
	const A := 6.
	octagon(f,-.75,1.15,A+.09,A+.09,Color("7d5a49"),"stone")
	octagon(f,.4,3.25,A,A,BRICK,"brick")
	octagon(f,.4,.0301,A+.09,A,Color("8d6a57"),"stone")
	# Cornice and the gutter.
	octagon(f,3.45,.2,A+.02,A+.3,BROWN,"enamel")
	octagon(f,3.65,.16,A+.52,A+.55,BROWN.darkened(.1),"enamel")
	octagon(f,3.65,.001,A+.52,A,CHALK,"enamel")
	var dome := [[A+.62,3.8],[5.55,4.05],[4.95,4.5],[4.72,5.05],[4.42,5.75],[3.95,6.5],[3.3,7.25],[2.45,7.9],[1.45,8.38],[.7,8.57],[.1,8.64]]
	for i in dome.size()-1:octagon(f,dome[i][1],dome[i+1][1]-dome[i][1],dome[i][0],dome[i+1][0],TURQ,"enamel")
	for i in 8:
		var s := f.rotated_local(U,i*PI/4.+PI/8.)
		var seam := PackedVector3Array()
		for q: Array in dome:seam.append(s*Vector3(0,q[1]+.01,q[0]*1.0824))
		pipe(seam,.028,TURQ.darkened(.08),"enamel",5)
	crescent(at(f,0,8.58,0),.86)
	var plan := PackedVector2Array()
	for i in 8:
		var q := f.rotated_local(U,i*PI/4.+PI/8.)*Vector3(0,0,A*1.0824)
		plan.append(Town.v2(q))
	t.block(plan)
	for i in 4:
		var s := f.rotated_local(U,i*PI*.5)
		pillar(at(s,0,0,A))
		for x: float in [-1.55,1.55]:casement(at(s,x,1.12,A),.62,1.68)
		dormer(f.rotated_local(U,(i+.5)*PI*.5),i==0)
	# Air conditioner by the corner that faces the gate.
	var unit := at(f.rotated_local(U,-PI/4.),1.6,2.25,A+.17)
	part(unit,Vector3.ZERO,.82,.56,.3,CHALK,"enamel")
	rod(unit*Vector3(-.12,.28,.151),unit*Vector3(-.12,.28,.156),.2,Color("6f7678"),"enamel",18)
	t.small_lamp(f*Vector3(2.2,2.8,7.1),1.0)

func pillar(f: Transform3D) -> void:
	part(f,Vector3(0,-.6,.16),1.2,1.,.98,Color("7d5a49"),"stone")
	part(f,Vector3(0,.4,.14),1.05,5.4,.86,BRICK,"brick")
	part(f,Vector3(0,5.8,.14),1.3,.13,1.1,BROWN,"enamel")
	part(f,Vector3(0,5.93,.14),1.05,.1,.86,BROWN,"enamel")
	rect(at(f,0,0,.16),1.2,.98)
	# Turquoise board. Four small signs stand on it, not legible on the picture.
	part(f,Vector3(0,2.1,.6),.76,2.1,.06,TURQ,"enamel")
	for i in 4:
		var p := f*Vector3(0,2.42+i*.48,.64)
		ring(p,f.basis.z,.1,.014,Color("d9e8dc"),"enamel",14,5)
		rod(p-U*.05,p+U*.05,.012,Color("d9e8dc"),"enamel",5)

func dormer(f: Transform3D,door: bool) -> void:
	const A := 6.
	const W := 2.7
	var front := at(f,0,3.82,A-.02)
	var line := PackedVector2Array([Vector2(-W*.5,0)])
	# Pointed arch: each side is an arc about a centre beyond the axis.
	for j in 17:
		var k := j/16.*2.-1.
		var c := .75
		var r := W*.5+c
		var y := sqrt(maxf(0.,r*r-pow(absf(k)*W*.5+c,2.)))
		line.append(Vector2(k*W*.5,.55+y))
	line.append(Vector2(W*.5,0))
	for i in line.size()-1:
		var p := line[i]
		var q := line[i+1]
		var n := Vector2(p.y-q.y,q.x-p.x).normalized()*.09
		var a := front*Vector3(p.x+n.x,p.y+n.y,.3)
		var b := front*Vector3(q.x+n.x,q.y+n.y,.3)
		var back := -f.basis.z*3.6
		t.quad("enamel",a,b,b+back,a+back,TURQ,Rect2(0,0,a.distance_to(b),3.6))
		t.quad("enamel",b-Vector3.ZERO,a,a+back*.12,b+back*.12,BROWN,Rect2(0,0,.4,.4))
	# Glass from the sill up to the arch, in strips.
	for i in range(1,line.size()/2):
		var p := line[i]
		var q := line[i+1]
		if i==1:t.quad("enamel",front*Vector3(p.x,0,0),front*Vector3(-p.x,0,0),front*Vector3(-p.x,p.y,0),front*Vector3(p.x,p.y,0),Color("31474c"),Rect2(0,0,W,p.y))
		t.quad("enamel",front*Vector3(p.x,p.y,0),front*Vector3(-p.x,p.y,0),front*Vector3(-q.x,q.y,0),front*Vector3(q.x,q.y,0),Color("31474c"),Rect2(0,0,W,q.y-p.y))
	var rim := PackedVector3Array()
	for p in line:rim.append(front*Vector3(p.x*.95,p.y*.96,.2))
	pipe(rim,.1,BROWN,"enamel",7)
	for x: float in [-.45,.45]:part(front,Vector3(x,.05,.03),.07,1.55,.06,CHALK,"enamel")
	for y: float in [.06,.62,1.2]:part(front,Vector3(0,y,.03),W*.86 if y<1. else W*.6,.07,.06,CHALK,"enamel")
	if door:
		var s := at(f,0,0,A)
		part(s,Vector3(0,.12,.02),1.5,2.45,.12,Color("6b4a38"),"wood")
		part(s,Vector3(0,.12,.06),.03,2.35,.1,BROWN,"enamel")
		part(s,Vector3(0,2.6,.45),2.2,.09,1.05,TURQ,"enamel")
		part(s,Vector3(0,-.4,.75),2.4,.5,1.5,Color("a79c8e"),"stone")
		t.add_deck(at(s,0,.1,.75),2.4,1.5,s.origin.y+.1)
	else:
		for x: float in [-.42,.42]:casement(at(f,x,1.12,A),.74,1.68)

# ------------------------------------------------------------ long workshop
static func workshop(town: Town,b: Dictionary) -> void:
	# Beige brick, low gable of grey metal sheet, red gate towards the court.
	# Seen from the street in May 2025; the far end is an estimate.
	var y: RefCounted=load("res://game/ikhlas_yard.gd").new(town,520)
	y.shed(Transform3D(Basis(U,-1.102),Vector3(1047.72,b.y,-193.42)))

func shed(f: Transform3D) -> void:
	const L := 21.7
	const D := 13.6
	const E := 3.9
	const H_ := 2.6
	var wall := Color("cfae88")
	rect(f,L,D)
	part(f,-U*.6,L+.12,1.,D+.12,Color("8d8377"),"stone")
	part(f,U*.4,L,E-.4,D,wall,"brick")
	for s: float in [-1.,1.]:
		var x := s*L*.5
		t.quad("brick",f*Vector3(x,E,s*D*.5),f*Vector3(x,E,-s*D*.5),f*Vector3(x,E+H_,0),f*Vector3(x,E+H_,0),wall,Rect2(0,0,D,H_))
		var a := f*Vector3(-s*(L*.5+.4),E-.13,s*(D*.5+.35))
		var c := f*Vector3(s*(L*.5+.4),E-.13,s*(D*.5+.35))
		var top := f*Vector3(s*(L*.5+.4),E+H_+.03,0)
		var top2 := f*Vector3(-s*(L*.5+.4),E+H_+.03,0)
		t.quad("slate",a,c,top,top2,Color("96a3a6"),Rect2(0,0,L+.8,7.6))
		t.quad("enamel",c,a,top2,top,Color("7d8587"),Rect2(0,0,L+.8,7.6))
		for i in 5:casement(f.rotated_local(U,0. if s>0 else PI)*Transform3D(Basis.IDENTITY,Vector3(-8.+i*4.,1.5,D*.5)),1.1,1.2)
	rod(f*Vector3(-L*.5-.4,E+H_+.05,0),f*Vector3(L*.5+.4,E+H_+.05,0),.07,Color("7d8587"),"enamel",7)
	var gate := f*Transform3D(Basis(U,PI*.5),Vector3(L*.5,0,0))
	part(gate,Vector3(1.6,.1,.03),3.2,3.1,.1,Color("9c2f2c"),"metal")
	part(gate,Vector3(1.6,3.2,.03),3.5,.16,.14,Color("6f2a27"),"enamel")
