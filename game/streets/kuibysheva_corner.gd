extends "res://game/streets/kuibysheva_shops.gd"
## Corner of Kuybysheva and Shashina: the prosecutor's office with three glazed
## drums, the brick pavilion with arches and the carved post, and the low wall
## with a flight by Shashina 6. Proportions follow the panoramas of May 2025.

const OFFICE_RED := Color("85473b")
const STONE_TAN := Color("b3946c")

func surroundings(b: Dictionary) -> void:
	match b.ks:
		"s4":corner_pavilion()
		"s6":lawn_wall()
		"k14":fourteen_steps()
		"k28":verge_fence()

func _arc(half: float,rise: float,n: int) -> PackedVector2Array:
	# Segmental arch from left to right.
	var r := (half*half+rise*rise)/(2.*rise)
	var a := asin(minf(1.,half/r))
	var out := PackedVector2Array()
	for i in n+1:
		var k := lerpf(-a,a,float(i)/n)
		out.append(Vector2(r*sin(k),r*cos(k)-r+rise))
	return out

func three_bays(b: Dictionary) -> void:
	var f := block_frame(b)
	var poly := outline(b)
	t.block(poly)
	var h := 10.46
	for row: Array in elevations(poly,b.y):
		var g: Transform3D = row[0]
		var w: float = row[1]
		var angle := g.basis.z.dot(f.basis.z)
		var m := f.affine_inverse()*g.origin
		var corner: bool = w<4.4 and m.x<-2. and m.z>.2
		watertable(g,w,.62,Color("8d4a40") if corner else Color("ab958b"))
		plane(g,-w*.5,w*.5,.62,h,OFFICE_RED,"brickw")
		part(g,Vector3(0,h-.62,.05),w+.1,.14,.11,OFFICE_RED.darkened(.16),"brickw")
		part(g,Vector3(0,h-.2,.12),w+.3,.2,.32,IVORY)
		if w>8.3:downpipe(g,-w*.5+.242,h)
		if corner:
			# The entrance takes the middle facets, single windows flank it.
			if absf(m.x+8.934)<3.4:continue
			for j in 3:
				if j==0 and m.x>-4.:continue
				window(pos(g,0,1.12+j*3.28,.046),1.14,1.52,2,1.06)
			continue
		var side_bay := (angle>.9 and w>14.) or (w>5. and m.x<-12.5)
		if angle>.9 and w>14.:
			drum(pos(g,-w*.5+4.7,0,.02),4.9,.86,3.98,9.06)
			arched_gable(pos(g,-w*.5+4.7,h,0),7.6,1.36)
		elif m.x<-12.5 and m.z<-7.:
			drum(pos(g,w*.5-1.9,0,.02),4.5,.8,3.98,9.06)
			arched_gable(pos(g,w*.5-1.9,h,0),6.8,1.2)
		var n := maxi(1,roundi(w/3.113))
		for i in n:
			var u := w*((i+.5)/n-.5)
			var in_drum := false
			if angle>.9 and w>14.:in_drum=absf(u+w*.5-4.7)<3.2
			elif m.x<-12.5 and m.z<-7.:in_drum=absf(u-w*.5+1.9)<3.
			elif m.x<-12.5 and side_bay:in_drum=u<-w*.5+.9
			for j in 3:
				if in_drum and j>0:continue
				window(pos(g,u,1.12+j*3.28,.046),1.42,1.58,2,1.08)
	t.poly_hip(poly,b.y+h,Color("a53a34"),b.rect)
	var a := pos(f,-8.934,0,8.783,-.777)
	drum(pos(a,0,0,.12),6.1,1.32,3.98,9.42)
	arched_gable(pos(a,0,h,-.1),9.6,1.92)
	flight(a,9.179,1.966,3,.153,Color("a74d3e"),false)
	side_ramp(a,1,4.57,4.326,1.966,.459,Color("a15343"))
	doors(pos(a,0,.458,1.238),2.412,2.739,3,IVORY,.49)
	for s: float in [-1.,1.]:
		window(pos(a,s*2.013,.475,1.235),1.688,2.711,2,2.161)
		window(pos(a,s*2.812,.477,.123,s*PI*.5),2.313,2.701,2,2.151)
	rect(pos(a,0,0,.083),5.651,2.354)
	part(a,Vector3(0,3.3,.8),6.5,.62,1.32,Color("d8d5cb"),"enamel")
	letters("ПРОКУРАТУРА",pos(a,0,3.62,1.49),4.9,.42,Color("3d4045"),.03)
	entry_light(a,0,3.24,1.1)
	# Globes on black posts around the forecourt.
	for q: Vector2 in [Vector2(-15.9,14.4),Vector2(-9.2,17.6),Vector2(-17.6,6.6),Vector2(1.6,16.5)]:
		var p := ground_frame(f,q.x,q.y)
		lathe(p,[Vector2(.13,-.2),Vector2(.13,.34),Vector2(.07,.5),Vector2(.045,.62),Vector2(.045,2.62),Vector2(.09,2.7),Vector2(0,2.7)],SMOKE,"enamel",10)
		ball(p.origin+U*2.9,Vector3(.21,.21,.21),CHALK,"lamp",12)
		obstacle(p.origin,.11,6)
		t.small_lamp(p.origin+U*2.9,.4)

func drum(f: Transform3D,w: float,sag: float,low: float,high: float) -> void:
	# Bowed curtain wall over two storeys on a pale slab.
	var n := 6
	var half := w*.5
	var r := (half*half+sag*sag)/(2.*sag)
	var lim := asin(half/r)
	var pts := PackedVector2Array()
	for i in n+1:
		var k := lerpf(-lim,lim,float(i)/n)
		pts.append(Vector2(r*sin(k),r*cos(k)-r+sag+.16))
	var rows := 5
	for i in n:
		var p := pts[i]
		var q := pts[i+1]
		var d := p.direction_to(q)
		var mid := (p+q)*.5
		var g := pos(f,mid.x,0,mid.y,-d.angle())
		var span := p.distance_to(q)
		for j in rows:
			var y := lerpf(low,high,float(j)/rows)
			pane(pos(g,0,y,0),span,(high-low)/rows)
			part(g,Vector3(0,y-.03,.02),span+.03,.06,.07,IVORY,"enamel")
		part(g,Vector3(0,high-.03,.02),span+.03,.09,.09,IVORY,"enamel")
		part(g,Vector3(0,low-.5,.03),span+.1,.46,.16,IVORY)
		part(g,Vector3(0,high+.05,.04),span+.12,.5,.2,Color("a8443a"),"metal")
		part(g,Vector3(0,high+.55,.07),span+.14,.08,.27,IVORY,"enamel")
		# Soffit and lid, seen from the pavement and from upper windows.
		var a0 := f*Vector3(p.x,low-.5,p.y)
		var b0 := f*Vector3(q.x,low-.5,q.y)
		var c0 := f*Vector3(q.x,low-.5,0)
		var e0 := f*Vector3(p.x,low-.5,0)
		t.quad("paint",e0,c0,b0,a0,IVORY,Rect2(0,0,span,sag))
		var y1 := U*(high+.6-low+.5)
		t.quad("metal",a0+y1,b0+y1,c0+y1+U*.42,e0+y1+U*.42,Color("a8443a"),Rect2(0,0,span,sag))
	for p in pts:
		rod(f*Vector3(p.x,low,p.y+.03),f*Vector3(p.x,high,p.y+.03),.038,IVORY,"enamel",6,-1,false)

func arched_gable(f: Transform3D,w: float,rise: float) -> void:
	# Brick tympanum with a curved metal roof running back into the hip.
	var pts := _arc(w*.5,rise,14)
	var deep := 3.4
	for i in pts.size()-1:
		var p := pts[i]
		var q := pts[i+1]
		var a := f*Vector3(p.x,-.02,.02)
		var b := f*Vector3(q.x,-.02,.02)
		var c := f*Vector3(q.x,q.y,.02)
		var e := f*Vector3(p.x,p.y,.02)
		t.quad("brickw",a,b,c,e,OFFICE_RED,Rect2(p.x,-p.y,q.x-p.x,p.y+.02))
		var back := f.basis.z*deep
		var out := f.basis.z*.42
		var lift := U*.1
		t.quad("metal",e+out+lift,c+out+lift,c-back+lift,e-back+lift,Color("a53a34"),Rect2(0,0,p.distance_to(q),deep))
		t.quad("enamel",e+out-lift,c+out-lift,c+out+lift,e+out+lift,IVORY,Rect2(0,0,p.distance_to(q),.2))
		t.quad("paint",e-U*.1,c-U*.1,c+out-lift,e+out-lift,OFFICE_RED.darkened(.2),Rect2(0,0,p.distance_to(q),.42))

func _wave(u: float,w: float,peak: float,low: float,rise: float) -> float:
	# One soft crest, level towards both corners.
	var k := clampf(1.-absf(u-peak)/(w*.42),0.,1.)
	return low+rise*k*k*(3.-2.*k)

func arched_wall(f: Transform3D,w: float,bays: Array,peak: float,low: float,rise: float) -> void:
	# bays: centre, width, kind (0 blind brick, 1 window, 2 door).
	var spring := 1.72
	var brick := Color("8c4535")
	var edge := -w*.5
	var n := 0
	for bay: Array in bays+[[w*.5,0.,-1]]:
		var left: float = bay[0]-bay[1]*.5
		# Tan blocks up to the springing, brick above it.
		plane(f,edge,left,-.6,spring,STONE_TAN,"stone",.03)
		_brick_above(f,edge,left,spring,w,peak,low,rise,brick,Callable())
		if bay[2]<0:break
		var r: float = bay[1]*.5
		var cx: float = bay[0]
		var sill := .62
		if bay[2]!=2:plane(f,cx-r,cx+r,-.6,sill,STONE_TAN,"stone",.03)
		var arch := func(x: float) -> float: return spring+sqrt(maxf(0.,r*r-(x-cx)*(x-cx)))
		_brick_above(f,cx-r,cx+r,spring,w,peak,low,rise,brick,arch)
		var back := pos(f,cx,sill if bay[2]!=2 else .06,-.13)
		var y0: float = .06 if bay[2]==2 else sill
		if bay[2]==0:
			plane(f,cx-r,cx+r,y0,spring,brick.darkened(.05),"brickw",-.1)
			_fan(f,cx,spring,r,-.1,brick.darkened(.05),"brickw")
		elif bay[2]==1:
			pane(back,r*2.,spring-y0)
			_fan(f,cx,spring,r,-.12,Color(0.,dice.randf(),dice.randf()),"glazing")
			for x: float in [-r+.04,0.,r-.04]:
				part(f,Vector3(cx+x,y0,-.07),.075,spring-y0+(r*.96 if x==0. else 0.),.08,Color("4c2f2b"),"enamel")
			for y: float in [y0,spring-.03]:
				part(f,Vector3(cx,y,-.07),r*2.,.07,.09,Color("4c2f2b"),"enamel")
			part(f,Vector3(cx,sill-.09,.06),r*2.+.2,.09,.24,Color("5a3530"),"metal")
		else:
			doors(pos(f,cx,.06,-.08),r*2.-.1,2.02,2,IVORY,.7,1.66)
			_fan(f,cx,spring,r,-.12,Color(0.,dice.randf(),dice.randf()),"glazing")
		# Reveals close the niche from both sides and below.
		var deep := .27
		for s: float in [-1.,1.]:
			part(f,Vector3(cx+s*(r+.05),y0,-deep*.5-.004),.1,spring-y0+.02,deep-.02,STONE_TAN.darkened(.1),"stone")
		part(f,Vector3(cx,y0-.1,-deep*.5-.004),r*2.+.2,.1,deep-.02,STONE_TAN.darkened(.05),"stone")
		# Archivolt of tan stone, slightly proud of the wall.
		for i in 12:
			var a := PI*i/12.
			var e := PI*(i+1)/12.
			var p := Vector3(cos(a),sin(a),0)
			var q := Vector3(cos(e),sin(e),0)
			var o := Vector3(cx,spring,.05)
			t.quad("stone",f*(o+p*r),f*(o+p*(r+.2)),f*(o+q*(r+.2)),f*(o+q*r),STONE_TAN.lightened(.12),Rect2(0,0,.2,.25))
			t.quad("stone",f*(o+q*r),f*(o+q*r+Vector3(0,0,-.32)),f*(o+p*r+Vector3(0,0,-.32)),f*(o+p*r),STONE_TAN.darkened(.12),Rect2(0,0,.2,.25))
		edge = cx+r
		n += 1
	# Coping follows the crest.
	var last := Vector3.ZERO
	for i in 25:
		var u := w*(i/24.-.5)
		var p := f*Vector3(u,_wave(u,w,peak,low,rise),.03)
		if i>0:
			var out := f.basis.z*.1
			var into := f.basis.z*.34
			t.quad("stone",last+out,p+out,p+out+U*.13,last+out+U*.13,STONE_TAN.lightened(.1),Rect2(0,0,w/24.,.13))
			t.quad("stone",last+out+U*.13,p+out+U*.13,p-into+U*.13,last-into+U*.13,STONE_TAN.lightened(.1),Rect2(0,0,w/24.,.44))
			t.quad("stone",p-into,last-into,last-into+U*.13,p-into+U*.13,STONE_TAN,Rect2(0,0,w/24.,.13))
			t.quad("stone",last-f.basis.z*.03,p-f.basis.z*.03,p+out,last+out,STONE_TAN.darkened(.2),Rect2(0,0,w/24.,.13))
			# Back of the parapet above the roof.
			var y := U*(3.05+f.origin.y)
			var pb := Vector3(p.x,0,p.z)-f.basis.z*.3+y
			var lb := Vector3(last.x,0,last.z)-f.basis.z*.3+y
			t.quad("brickw",pb,lb,last-into,p-into,brick.darkened(.1),Rect2(0,0,w/24.,1.))
		last = p

func _brick_above(f: Transform3D,x0: float,x1: float,y0: float,w: float,peak: float,low: float,
		rise: float,c: Color,arch: Callable) -> void:
	if x1-x0<.001:return
	var n := maxi(1,ceili((x1-x0)/(.13 if arch.is_valid() else .3)))
	for i in n:
		var a := lerpf(x0,x1,float(i)/n)
		var b := lerpf(x0,x1,float(i+1)/n)
		var ya: float = arch.call(a) if arch.is_valid() else y0
		var yb: float = arch.call(b) if arch.is_valid() else y0
		var ta := _wave(a,w,peak,low,rise)
		var tb := _wave(b,w,peak,low,rise)
		# Level courses, so split each strip at the higher of the lower ends.
		var y := maxf(ya,yb)
		var top := minf(ta,tb)
		plane(f,a,b,y,top,c,"brickw",.0)
		if y-minf(ya,yb)>.002:
			var p := f*Vector3(a,ya,0)
			var q := f*Vector3(b,yb,0)
			if ya<yb:t.quad("brickw",p,q,f*Vector3(a,y,0),f*Vector3(a,y,0),c,Rect2(a,-y,b-a,y-ya))
			else:t.quad("brickw",p,q,f*Vector3(b,y,0),f*Vector3(b,y,0),c,Rect2(a,-y,b-a,y-yb))
		if maxf(ta,tb)-top>.002:
			var p := f*Vector3(a,top,0)
			var q := f*Vector3(b,top,0)
			var r := f*(Vector3(b,tb,0) if tb>ta else Vector3(a,ta,0))
			t.quad("brickw",p,q,r,r,c,Rect2(a,-maxf(ta,tb),b-a,maxf(ta,tb)-top))

func _fan(f: Transform3D,cx: float,y: float,r: float,z: float,c: Color,mat: String) -> void:
	var o := f*Vector3(cx,y,z)
	for i in 10:
		var a := PI*i/10.
		var e := PI*(i+1)/10.
		var p := f.basis.x*cos(a)+U*sin(a)
		var q := f.basis.x*cos(e)+U*sin(e)
		t.quad(mat,o,o+p*r,o+q*r,o,c,Rect2(0,0,1,1) if mat=="glazing" else Rect2(0,0,r,.3))

func corner_pavilion() -> void:
	# Same numbers as PAVILION in tools/kuibysheva_street.py.
	var w := 14.6
	var d := 5.6
	var f := Transform3D(Basis(U,.8156),Vector3.ZERO)
	f.origin = Vector3(24.9,0,148.75)
	var y := -INF
	for q: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1),Vector2.ZERO]:
		var p := f*Vector3(q.x*w*.5,0,q.y*d*.5)
		y = maxf(y,t.gy(p.x,p.z).y)
	f.origin.y = y+.04
	dice.seed = 41956
	rect(f,w,d)
	# The street wall runs north-east. Two of its arches are windows.
	var street := frame_at(f,w,d,0)
	arched_wall(street,w,[[-5.95,1.62,0],[-3.55,1.7,0],[-1.05,1.8,1],[1.55,1.8,1],[4.0,1.7,0],[6.2,1.1,0]],-3.1,3.12,1.02)
	t.blocks.add(4,pos(street,-3.55,1.42,.03))
	porch_marker(street,"ШАШИНА","4А",6.15,1.78,.06)
	# Short end with the door, facing the crossing.
	var end := frame_at(f,w,d,2)
	arched_wall(end,d,[[-1.86,1.2,1],[-.2,1.2,1],[1.6,1.42,2]],1.1,3.12,1.02)
	var badge := pos(end,1.35,3.02,.06)
	part(badge,Vector3.ZERO,1.3,.22,.12,IVORY)
	ball(badge*Vector3(0,.52,.02),Vector3(.44,.44,.07),IVORY,"enamel",16)
	ball(badge*Vector3(0,.52,.07),Vector3(.33,.33,.05),Color("b08a4a"),"enamel",16)
	arched_wall(frame_at(f,w,d,1),w,[[-4.6,1.7,0],[-1.5,1.7,0],[1.6,1.7,0],[4.7,1.7,0]],0.,3.12,.0)
	arched_wall(frame_at(f,w,d,3),d,[[-1.3,1.5,0],[1.3,1.5,0]],0.,3.12,.0)
	part(f,Vector3(0,3.0,0),w-.5,.1,d-.5,Color("6d6a66"),"metal")
	# Low piers and a doorstep on the paved corner.
	var step := pos(end,1.6,-.02,.6)
	part(step,Vector3(0,-.4,0),2.2,.46,1.2,Color("a59b8d"),"stone")
	t.add_deck(step,2.2,1.2,step.origin.y+.06)
	for u: float in [-2.5,-.7]:
		var p := ground_frame(end,u,2.6)
		part(p,Vector3(0,-.3,0),.42,.98,.42,STONE_TAN.darkened(.1),"stone")
		part(p,Vector3(0,.68,0),.52,.09,.52,STONE_TAN,"stone")
		obstacle(p.origin,.24,4)
	carved_post(t.gy(16.7,157.1))

func carved_post(p: Vector3) -> void:
	# Slim weathered log, about five metres. Stacked heads with beaks, brows and
	# half-open wings break the outline. Their order is invented: the carving is
	# not legible in the photographs, only the ragged silhouette is.
	var c := Color("67645f")
	var n := 30
	var rows := 96
	var tall := 5.05
	var last: Array[Vector3] = []
	for i in rows+1:
		var y := tall*i/rows
		var unit := y/.86
		var k := unit-floorf(unit)
		var turn := floorf(unit)*.62-.5
		var ring_: Array[Vector3] = []
		for j in n:
			var a := TAU*j/n
			var r := .2-.012*y
			# Neck between two figures.
			r *= .74+.34*sin(PI*clampf(k*1.08,0.,1.))
			var front := wrapf(a-turn,-PI,PI)
			r += .2*exp(-pow(front/.26,2.))*clampf(1.-absf(k-.56)/.13,0.,1.)
			for s: float in [-1.,1.]:
				var brow := wrapf(a-turn-s*.62,-PI,PI)
				r += .075*exp(-pow(brow/.3,2.))*clampf(1.-absf(k-.76)/.09,0.,1.)
				var wing := wrapf(a-turn-s*1.72,-PI,PI)
				r += (.2 if int(unit)%2==0 else .12)*exp(-pow(wing/.24,2.))*smoothstep(.04,.16,k)*(1.-smoothstep(.34,.52,k))
				var eye := wrapf(a-turn-s*.36,-PI,PI)
				r -= .025*exp(-pow(eye/.16,2.))*clampf(1.-absf(k-.67)/.05,0.,1.)
			# Splits and tool marks.
			r += .014*sin(a*3.+y*2.1)+.006*sin(a*5.-y*4.3)
			if i==rows:r *= .35
			ring_.append(p+Vector3(cos(a)*r+.05*sin(y*.7),y-.25,sin(a)*r+.04*sin(y*1.1)))
		if i>0:
			for j in n:
				var m := (j+1)%n
				# Broad weathered streaks along the grain.
				var tone := c.darkened(.12+.05*sin(TAU*j/n*4.+sin(i*.11)*1.2))
				t.quad("stone",last[m],last[j],ring_[j],ring_[m],tone,Rect2(j*.05,y,.05,tall/rows))
		last = ring_
	obstacle(p,.27,8)

# Must agree with STAIRS in tools/kuibysheva_street.py: head, direction down,
# width, treads, tread depth, foot and head levels.
const STAIRS := {
	"s6":[Vector2(-18.4,155.4),Vector2(.686,-.728),4.,9,.45,.47,1.65],
	"k14":[Vector2(22.95,192.5),Vector2(.69,-.724),5.2,5,.45,-.47,.16],
	"s6b":[Vector2(1.25,179.45),Vector2(.98,-.199),3.,4,.45,-.22,.3],
}

func bank_steps(key: String,c: Color) -> Transform3D:
	# Solid treads sunk into the bank. Each block reaches back under the next,
	# so there is neither a gap nor a shared face.
	var spec: Array = STAIRS[key]
	var head: Vector2 = spec[0]
	var dir: Vector2 = spec[1]
	var w: float = spec[2]
	var n: int = spec[3]
	var tread: float = spec[4]
	var low: float = spec[5]
	var rise := (float(spec[6])-low)/n
	var f := Transform3D(Basis(U,atan2(dir.x,dir.y)),Vector3(head.x,low,head.y))
	for i in n:
		var run := (n-i)*tread
		var tone := c.darkened(.05*((i*5)%3))
		var y0 := -1. if i==0 else i*rise
		var h := rise*(i+1)-y0
		part(f,Vector3(0,y0,run*.5-.45),w,h,run+.9,tone,"stone")
		# Damp joint at the foot of the riser.
		if i>0:part(f,Vector3(0,y0,run+.006),w,.022,.014,tone.darkened(.5),"stone")
		t.add_deck(pos(f,0,0,run*.5-.45),w,run+.9,low+rise*(i+1))
	return f

func lawn_wall() -> void:
	# Low concrete wall along the kerb, falling away towards Shashina.
	var c := Color("aba08e")
	var a := Vector2(-14.0,153.95)
	var b := Vector2(-2.7,164.05)
	var n := 8
	var ha := 1.26
	var hb := t.gy(-2.0,163.2).y+.3
	for i in n:
		var p := a.lerp(b,float(i)/n)
		var q := a.lerp(b,float(i+1)/n)
		_wall_piece(p,q,lerpf(ha,hb,(i+.5)/n),c.darkened(.04*(i%3)))
	t.rail(a,b,ha-1.6,maxf(ha,hb)+.1)
	# The return climbs beside the flight in three steps.
	for i in 3:
		var p := a+Vector2(-.686,.728)*(i*1.5)
		var q := a+Vector2(-.686,.728)*((i+1)*1.5)
		_wall_piece(p,q,ha+.3*i+.04,c.darkened(.03*i))
	t.rail(a,a+Vector2(-.686,.728)*4.5,ha-1.6,ha+.8)
	var f := bank_steps("s6",Color("938b7e"))
	# Grass has taken the joints.
	for q: Array in [[-1.6,3,.2],[-.7,1,.16],[1.2,4,.2],[1.7,2,.18],[.4,6,.17],[-1.4,7,.2],[1.5,7,.16]]:
		var i: int = q[1]
		var at := pos(f,q[0],1.18/9.*i,(9-i)*.45-.03)
		foliage.append(at.scaled_local(Vector3(q[2]*1.7,q[2],q[2])))
	# Tall rail on the open side, running on beside the yard walk.
	var rust := Color("8a7a6c")
	var line := PackedVector3Array()
	for z: float in [4.0,0.,-2.4,-4.8,-7.2]:
		var p := f*Vector3(2.12,0,z)
		p.y = maxf(t.gy(p.x,p.z).y,.47+1.18*clampf(1.-z/4.05,0.,1.)) if z>-.1 else t.gy(p.x,p.z).y
		rod(p-U*.3,p+U*.98,.036,rust,"enamel",7)
		line.append(p)
	for y: float in [.5,.95]:
		var run := PackedVector3Array()
		for p in line:run.append(p+U*y)
		pipe(run,.027,rust,"enamel",7)
	for i in line.size()-1:t.rail(Town.v2(line[i]),Town.v2(line[i+1]))
	# Planter and reddish steps at the Shashina corner of the same lawn.
	bank_steps("s6b",Color("a0705c"))
	var stone := Color("b9a184")
	var p0 := Vector2(4.95,177.3)
	var p1 := Vector2(5.7,171.4)
	var back := Vector2(-2.7,-.35)
	for e: Array in [[p0,p1],[p1,p1+back],[p1+back,p0+back],[p0+back,p0]]:
		_wall_piece(e[0],e[1],.36,stone)
		t.rail(e[0],e[1],-1.,.5)
	var mid := (p0+p1+back)*.5
	var soil := Transform3D(Basis(U,-(p1-p0).angle()),Vector3(mid.x,-.6,mid.y))
	part(soil,Vector3.ZERO,5.7,.85,2.5,Color("4d5a33"),"stone")
	for i in 16:
		var at := pos(soil,-2.6+(i%8)*.74,.85,-.7+(i/8)*1.35)
		foliage.append(at.scaled_local(Vector3(.85,.42,.8)))

func fourteen_steps() -> void:
	bank_steps("k14",Color("b0a08f"))

func verge_fence() -> void:
	# Galvanised crosses between the limes and the walk, No 30 to the junction.
	# 484 m from Shashina, 6.6 m from the axis.
	var f := Transform3D(Basis(U,-atan2(.69,.7237)),t.gy(362.2,511.7))
	barrier(f,0.,44.,0.,"xbar_zinc")

func _wall_piece(p: Vector2,q: Vector2,y: float,c: Color) -> void:
	var d := p.direction_to(q)
	var mid := (p+q)*.5
	var low := minf(t.gy(p.x,p.y).y,t.gy(q.x,q.y).y)-.5
	var g := Transform3D(Basis(U,-d.angle()),Vector3(mid.x,low,mid.y))
	var w := p.distance_to(q)
	part(g,Vector3.ZERO,w+.01,y-low,.36,c,"stone")
	part(g,Vector3(0,y-low,0),w+.04,.09,.46,c.lightened(.12),"stone")
