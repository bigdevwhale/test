extends "res://game/streets/shkolnaya.gd"
## Prospekt 50 let Pobedy, even side: the white villa with glazed gables
## between no. 8 and no. 10. Panorama of May, key pan:ln10в. The side and
## rear walls are not visible from the street and are an estimate.
const VILLA := 88734733
const SERVICE := 80719012
const STUCCO := Color("e9e5da")
const POPPY := Color("a8414a")
const RUBBLE := Color("cfc3b0")
const SCARLET := Color("a92338")

func replace_house(b: Dictionary) -> bool:
	if int(b.id)==SERVICE:
		service_house(b)
		return true
	if int(b.id)!=VILLA:return false
	dice.seed=5010
	villa(b)
	return true

func villa(b: Dictionary) -> void:
	var r: Array=b.sov_frame
	var f := Transform3D(Basis(U,-float(r[4])),Vector3(r[0],b.y,r[1]))
	var front := float(r[3])*.5
	var spec := {"wall":"e9e5da","fabric":"plaster","gable":"e9e5da","verge":"b8404a"}
	# Long part with the ridge along the avenue, glazed cross wing at the drive.
	var main := pos(f,-3.1,0,front-7.9)
	var wing := pos(f,4.72,0,front-7.45)
	var rear := pos(f,4.72,0,front-23.6)
	body(main,9.45,13.2,5.9,spec)
	pitched(main,9.45,13.2,5.9,[Vector2(1,0),Vector2(0,3.05)],spec,POPPY,.45)
	body(wing,6.25,14.9,5.3,spec)
	pitched(pos(wing,0,0,0,-PI*.5),14.9,6.25,5.3,[Vector2(1,0),Vector2(0,3.35)],spec,POPPY,.55,1)
	body(rear,6.25,17.2,3.1,spec)
	pitched(pos(rear,0,0,0,-PI*.5),17.2,6.25,3.1,[Vector2(1,0),Vector2(0,1.7)],spec,POPPY,.4)
	if not t.restoring:
		facade(pos(main,0,0,6.6),pos(wing,0,0,7.45))
	for i in 3:
		window_at(pos(main,-4.725,1.2,-4.2+i*4.2,-PI*.5),1.35,1.4)
		window_at(pos(main,-4.725,3.95,-4.2+i*4.2,-PI*.5),1.35,1.4)
		window_at(pos(wing,3.125,3.55,-4.4+i*4.4,PI*.5),1.35,1.35)
	for x: float in [-2.7,1.6]:
		window_at(pos(main,x,1.2,-6.6,PI),1.4,1.4)
		window_at(pos(main,x,3.95,-6.6,PI),1.4,1.4)
	boundary(pos(f,0,0,front+4.45))

func service_house(b: Dictionary) -> void:
	# One grey storey under a dark sheet roof beside no. 10. Only the corner
	# with the door is visible between the trunks, other sides are plain.
	var r: Array=b.sov_frame
	var f := Transform3D(Basis(U,-float(r[4])),Vector3(r[0],b.y,r[1]))
	body(f,r[2],r[3],3.3,{"wall":"96948e","fabric":"plaster"})
	if t.restoring:return
	hipped(f,r[2],r[3],3.3,1.15,Color("5a3b38"),Color("3b3736"),.42)
	var a := pos(f,-2.7,0,float(r[3])*.5)
	part(a,Vector3(0,.1,.02),1.15,2.25,.09,Color("2d2a29"),"steel_wall")
	part(a,Vector3(0,-.25,.5),1.7,.36,1.,PLINTH,"stone")
	part(a,Vector3(0,2.5,.4),1.7,.07,.85,Color("5a3b38"),"metal")
	part(a,Vector3(3.6,1.35,.02),1.1,.8,.08,FRAME)
	t.blocks.room(pos(a,3.6,1.4,.07),1.,.7)

func facade(a: Transform3D, w: Transform3D) -> void:
	for x: float in [-3.45,-1.5]:window_at(pos(a,x,1.15,0),1.15,1.35)
	window_at(pos(a,3.3,1.55,0),1.7,.62)
	part(a,Vector3(1.05,.2,.03),1.22,2.45,.1,COCOA,"wood")
	part(a,Vector3(1.05,2.72,.6),2.1,.12,1.25,POPPY,"metal")
	part(a,Vector3(1.05,-.2,.62),1.9,.4,1.25,PLINTH,"stone")
	for x: float in [-2.9,1.05,3.1]:window_at(pos(a,x,3.7,0),1.25 if x<3. else 1.45,1.45)
	part(a,Vector3(0,2.95,.03),9.45,.1,.1,STUCCO.darkened(.08),"plaster")
	# Pointed dormer above the wall, three narrow panes.
	peak(pos(a,.25,5.35,.38),3.2,2.95,1,Vector3(.95,.85,2.9))
	# The wing opens as a garage below and as one glazed triangle above.
	part(w,Vector3(-.25,0,.02),3.5,2.6,.08,Color("2b2927"),"enamel")
	for s: float in [-1.,1.]:part(w,Vector3(-.25+s*1.85,0,.05),.22,2.68,.16,STUCCO.darkened(.1),"plaster")
	part(w,Vector3(-.25,2.6,.05),3.92,.24,.16,STUCCO.darkened(.1),"plaster")
	peak(pos(w,0,5.05,.06),6.3,3.5,2,Vector3(.8,.7,.0))

# Triangular gable with a central tall window and lower panes at each side.
func peak(f: Transform3D, w: float, h: float, side_panes: int, box: Vector3) -> void:
	var tip := f*Vector3(0,h,0)
	var l := f*Vector3(-w*.5,0,0)
	var r := f*Vector3(w*.5,0,0)
	if box.z>0.:
		# A dormer has its own cheeks and two small slopes.
		var back := f.basis.z*-box.z
		for s: int in [-1,1]:
			var e := f*Vector3(s*(w*.5+.16),-.16,.24)
			var top := f*Vector3(0,h+.06,.24)
			if s>0:t.quad("steel_wall",e,e+back*.35,top+back*1.15,top,POPPY,Rect2(0,0,box.z,w*.7))
			else:t.quad("steel_wall",e+back*.35,e,top,top+back*1.15,POPPY,Rect2(0,0,box.z,w*.7))
	t.quad("plaster",l,r,tip,tip,STUCCO,Rect2(0,0,w,h))
	for s: int in [-1,1]:
		var foot := f*Vector3(s*(w*.5+.12),-.12,.2)
		rod(foot,f*Vector3(0,h+.07,.2),.11,SCARLET,"enamel",6)
	var pitch := h/(w*.5)
	var half := w*.5*.8/(side_panes+.5)
	for i in range(-side_panes,side_panes+1):
		var x0 := (i-.5)*half
		var x1 := (i+.5)*half
		var sill := .32
		var y0 := maxf(h-pitch*absf(x0)-.55,sill)
		var y1 := maxf(h-pitch*absf(x1)-.55,sill)
		if i==0:
			var m := f*Vector3(0,h-.55,.05)
			var a := f*Vector3(x0,sill,.05)
			var b := f*Vector3(x1,sill,.05)
			var c := f*Vector3(x1,y1,.05)
			var d := f*Vector3(x0,y0,.05)
			t.quad("av_glass",a,b,c,d,Color(1.,.3,.35),Rect2(0,0,1,.7))
			t.quad("av_glass",d,c,m,m,Color(1.,.3,.35),Rect2(0,.7,1,.3))
		else:
			t.quad("av_glass",f*Vector3(x0,sill,.05),f*Vector3(x1,sill,.05),f*Vector3(x1,y1,.05),f*Vector3(x0,y0,.05),Color(1.,.3,.35),Rect2(0,0,1,1))
		rod(f*Vector3(x0,sill,.08),f*Vector3(x0,y0,.08),.035,FRAME,"enamel",5)
		rod(f*Vector3(x1,sill,.08),f*Vector3(x1,y1,.08),.035,FRAME,"enamel",5)
	var reach := half*(side_panes+.5)
	for y: float in [.32,h*.4]:
		var x := minf(reach,(h-y-.5)/pitch)
		rod(f*Vector3(-x,y,.085),f*Vector3(x,y,.085),.035,FRAME,"enamel",5)

func boundary(f: Transform3D) -> void:
	# Pale rubble wall and posts with crimson sheets, an open gate at the drive.
	wall_run(f,-13.6,.0,5)
	wall_run(f,5.2,7.1,1)
	for i in 3:
		var a := f*Vector3(7.1+i*2.1,0,0)
		var b := f*Vector3(9.2+i*2.1,0,0)
		t.rail(Town.v2(a),Town.v2(b))
		var q := pos(f,8.15+i*2.1,0,0)
		q.origin.y=ground(q.origin)
		part(q,Vector3(0,.05,0),2.1,1.6,.05,Color("a8714b"),"steel_wall")
	if t.restoring:return
	# Leaves folded back into the yard: crimson on the left, white on the right.
	for s: int in [0,1]:
		var q := pos(f,.35 if s==0 else 4.85,0,-1.15,PI*.5)
		q.origin.y=ground(q.origin)
		part(q,Vector3(0,.12,0),2.1,1.95,.06,SCARLET if s==0 else Color("d8d8d3"),"steel_wall")
	var y := ground(f*Vector3(2.6,0,0))
	var prev := Vector3.ZERO
	for i in 9:
		var u := i/8.
		var p := f*Vector3(.1+5.*u,0,0)
		p.y=y+2.3+.75*sin(u*PI)
		if i:rod(prev,p,.035,IRON_POST,"enamel",6)
		prev=p
	# Knee-high rail around the lawn beside the drive.
	for s: int in [0,1]:
		var x0 := -.1 if s==0 else 5.3
		var n := 4
		for i in n:
			var a := f*Vector3(x0,0,.5+i*1.05)
			var b := f*Vector3(x0,0,.5+(i+1)*1.05)
			a.y=ground(a)
			b.y=ground(b)
			rod(a+U*.5,b+U*.5,.022,IRON_POST,"enamel",5)
			rod(a+U*.16,b+U*.16,.016,IRON_POST,"enamel",5)
			rod(a-U*.1,a+U*.52,.022,IRON_POST,"enamel",5)
			for j in 4:
				var c := a.lerp(b,(j+.5)/4.)
				rod(c+U*.16,c+U*.5,.01,IRON_POST,"enamel",4)

func wall_run(f: Transform3D, x0: float, x1: float, n: int) -> void:
	var w := (x1-x0)/n
	for i in n+1:
		var p := f*Vector3(x0+i*w,0,0)
		p.y=ground(p)
		if not t.restoring:
			part(Transform3D(f.basis,p),Vector3(0,-.6,0),.46,2.68,.46,RUBBLE,"brickw")
			part(Transform3D(f.basis,p),Vector3(0,2.08,0),.56,.08,.56,Color("aca395"),"stone")
		if i==n:break
		var q := f*Vector3(x0+(i+1)*w,0,0)
		q.y=ground(q)
		t.rail(Town.v2(p),Town.v2(q))
		if t.restoring:continue
		var axis := p.direction_to(q)
		var m := Transform3D(Basis(axis,U,axis.cross(U).normalized()),(p+q)*.5)
		part(m,Vector3(0,-.6,0),w-.4,1.52,.3,RUBBLE,"brickw")
		part(m,Vector3(0,.96,0),w-.42,.9,.05,SCARLET,"steel_wall")

# --- Second half: the end of the memorial square and the yard of no. 22.

func along(d: float,k: float) -> Transform3D:
	var b := Basis(U,.80698)
	var p := b*Vector3(k,0,d)+Vector3(394.1,0,198.1)
	return Transform3D(b,Vector3(p.x,ground(p),p.z))

func square() -> void:
	# Three bare concrete stelae seen from the crossing (pan:av_mgl_alk). Their
	# places follow the bearings of that single view, heights are about 5.6 m.
	for k: float in [-5.8,2.4,9.4]:
		var f := along(782.5,k)
		part(f,Vector3(0,-.4,0),2.3,6.,.5,Color("a9a69d"),"stone")
		rect(f,2.3,.5)
	# The low fence closes the rounded lawn towards the crossing.
	var line := [[790.,-11.917],[792.6,-10.6],[794.1,-8.2],[794.5,-4.1],[794.5,0.],
		[794.5,4.1],[794.1,8.2],[792.6,10.6],[790.,11.917]]
	for i in range(1,line.size()):
		rail_piece(along(line[i-1][0],line[i-1][1]).origin,along(line[i][0],line[i][1]).origin)
	offices_front()

func rail_piece(p: Vector3,q: Vector3) -> void:
	var iron := Color("26282a")
	for y: float in [.18,.841]:rod(p+U*y,q+U*y,.022,iron,"enamel",6)
	rod(p-U*.219,p+U*.91,.038,iron)
	var n := ceili(p.distance_to(q)/.27)
	for i in n:
		var v := p.lerp(q,(i+.5)/n)
		rod(v+U*.185,v+U*.836,.011,iron,"enamel",5,-1,false)
	t.rail(Town.v2(p),Town.v2(q))

const OFFICE := [1103.002,865.953,32.182,14.907,.748]

func office_point(x: float,z: float) -> Vector3:
	var b := Basis(U,-float(OFFICE[4]))
	var p := b*Vector3(x,0,z+OFFICE[3]*.5)+Vector3(OFFICE[0],0,OFFICE[1])
	return Vector3(p.x,ground(p),p.z)

func offices_front() -> void:
	# Whitewashed kerbs around both lawns and along the tiled walk.
	var white := Color("dfddd4")
	for line: Array in [[[-6.6,10.6],[-1.3,10.6],[-7.5,1.9]],
			[[-3.3,1.9],[2.1,10.6],[4.9,10.6],[4.9,1.3]],[[8.3,1.3],[8.3,10.6]]]:
		for i in range(1,line.size()):
			var a := office_point(line[i-1][0],line[i-1][1])
			var b := office_point(line[i][0],line[i][1])
			var n := ceili(a.distance_to(b)/2.)
			for j in n:
				var p := office_point(lerpf(line[i-1][0],line[i][0],float(j)/n),lerpf(line[i-1][1],line[i][1],float(j)/n))
				var q := office_point(lerpf(line[i-1][0],line[i][0],(j+1.)/n),lerpf(line[i-1][1],line[i][1],(j+1.)/n))
				var f := Transform3D(Basis.looking_at(q-p),(p+q)*.5)
				part(f,Vector3(0,-.12,0),.16,.27,p.distance_to(q)+.06,white,"stone")
	# Precast fence with raised lozenges on from the corner, gas pipe behind it.
	var turn := Basis(U,-float(OFFICE[4]))
	for i in 5:
		var c := office_point(17.6+i*2.75,-1.3)
		var f := Transform3D(turn,c)
		part(f,Vector3(0,-.4,0),2.62,2.5,.13,white,"stone")
		part(f,Vector3(1.375,-.4,0),.16,2.62,.22,white.darkened(.08),"stone")
		for x in 4:
			for y in 3:
				part(f,Vector3((x-1.5)*.6,.28+y*.58,.075),.44,.42,.05,white.lightened(.12),"stone")
	t.rail(Town.v2(office_point(16.2,-1.3)),Town.v2(office_point(30.,-1.3)))
	var yellow := Color("d3a72c")
	var last := office_point(16.3,-2.1)+U*2.95
	for i in 4:
		var foot_ := office_point(17.4+i*4.1,-2.1)
		rod(foot_-U*.3,foot_+U*2.95,.045,yellow,"enamel",7)
		var top := foot_+U*2.95
		rod(last,top,.05,yellow,"enamel",7)
		last=top
