extends "res://game/streets/chaikovskogo_services.gd"
## Stroitelnaya, the school on the bend into Chishma and the station
## neighbourhood. Local +Z points from the wall towards the street.

# Wall finish, plinth, surface material and height under the cornice.
const EAST := {
	"mira_tower":["a45c3d","7e4736","brickw",19.],
	"sc13":["d3a66d","825947","brickw",10.774],
	"dg13":["d3a66d","825947","brickw",10.774],
	"mfc":["e5e2d9","82776c","plaster",5.91],
	"post6":["ded4bf","88554a","metal",3.621],
	"m1p":["cec7ad","7c7261","brickw",3.887],
	"sr1":["c8ccc9","60595a","cassette",4.423],
	"sr2":["d5cabc","695e57","cassette",7.798],
	"sr4":["c5c6bf","696c73","metal",4.263],
	"sr10":["e1ddd2","983e34","brickw",3.827],
	"sr12":["e2dfcd","7f5348","brickw",3.651],
	"sr16":["a15c42","715544","brickw",5.181],
	"sr18":["b4866f","715f57","brickw",5.399],
	"sr20":["d7c6a9","988978","plaster",7.484],
	"sr24":["d7d0bc","875c4f","brickw",4.341],
	"sr26":["c49271","795957","brickw",3.417],
	"sr28":["dce0db","575457","cassette",4.294],
	"sr34":["276351","545447","metal",6.484],
	"sr36":["2b6252","55524c","metal",5.522],
	"sp4":["ceab7c","795749","brickw",5.812],
	"sp12":["d2aa70","89665a","brickw",3.892],
	"sp14":["d0a570","835346","brickw",3.851],
	"sp20":["deb782","855746","brickw",4.078],
}
const CAMPUS_RED := Color("a55239")
const CAMPUS_BUFF := Color("d7ac70")
const STONE_BAND := Color("f0dfc2")
const MOSS := Color("26594b")
const IRONWORK := Color("333438")
const DEPOT_BLUE := Color("305396")
const OXBLOOD := Color("78392e")

func _quad2(f: Transform3D,a: Vector2,b: Vector2,c: Vector2,z: float,tint: Color,mat := "paint") -> void:
	var p := f*Vector3(a.x,a.y,z)
	var q := f*Vector3(b.x,b.y,z)
	var r := f*Vector3(c.x,c.y,z)
	if (b-a).cross(c-a)<0.:
		t.quad(mat,p,r,q,q,tint,Rect2(0,0,a.distance_to(c),a.distance_to(b)))
	else:t.quad(mat,p,q,r,r,tint,Rect2(0,0,a.distance_to(b),a.distance_to(c)))

func _scroll(f: Transform3D,side: float,theta: float) -> void:
	var a := Vector3.ZERO
	for j in 17:
		var step_ := theta*(j*.0625)
		var r := .204-.0067*j
		var b := Vector3(side*(.21-r*cos(step_)),r*sin(step_),0.)
		if j>0:rod(f*a,f*b,.015,IRONWORK,"steel",5,-1,false)
		a = b

func _gate_panel(f: Transform3D,carved: bool) -> void:
	for s: float in [-1.,1.]:
		part(f,Vector3(1.472*s,-.199,0),.067,2.139,.067,IRONWORK,"enamel")
		part(f,Vector3(1.472*s,1.928,0),.088,.043,.088,GRAPHITE,"steel")
	for h: float in [.156,1.628]:
		part(f,Vector3(0,h,0),3.,.038,.052,IRONWORK,"enamel")
	for j in 17:
		var x := .1667*(j-8)
		var y := 1.657+.197*(1.-x*x/2.26)
		part(f,Vector3(x,.168,.0),.02,y-.168,.023,IRONWORK,"steel")
		var q := x+.1667
		if j<16:
			rod(Vector3(x,y,0),Vector3(q,1.657+.197*(1.-q*q/2.26),0),.016,IRONWORK,"steel",5,-1,false)
	if not carved:return
	for s: float in [-1.,1.]:
		_scroll(pos(f,0,1.397,.03),s,5.941)
		_scroll(pos(f,0,.395,.03),s,-5.941)

func _street_item(kind: String) -> void:
	var f := Transform3D.IDENTITY
	match kind:
		"campus_grille","campus_gate":_gate_panel(f,kind=="campus_gate")
		"campus_side":
			part(f,Vector3(-1.466,-.249,0.),.069,2.073,.065,IRONWORK,"steel")
			for y: float in [.19,1.688]:part(f,Vector3(0.,y,0.),3.,.043,.051,IRONWORK,"steel")
			for j in 11:part(f,Vector3((j-5)*.251,.204,0.),.024,1.499,.02,IRONWORK,"steel")
		"club_rail":
			part(f,Vector3(-1.455,-.19,0),.072,1.512,.067,IRONWORK,"steel")
			for h: float in [.171,1.196]:
				part(f,Vector3(0,h,0),3.,.048,.053,IRONWORK,"enamel")
			for j in 17:part(f,Vector3((j-8)*.161,.207,0),.021,1.001,.023,IRONWORK,"enamel")
		"yellow_fence":
			part(f,Vector3(0,-.441,0),3.03,2.341,.209,CAMPUS_BUFF,"brickw")
			part(f,Vector3(0,1.861,0),3.05,.14,.311,COFFEE,"metal")
			part(f,Vector3(-1.421,-.527,0),.333,2.61,.381,Color("96523b"),"brickw")
			roof(pos(f,-1.421,0,0),.41,.4,2.069,.183,COCOA,true,COCOA,.047)
		"panel_lace":
			part(f,Vector3(0,-.331,0),3.02,1.521,.086,Color("d3cbbb"),"stone")
			for y: float in [.006,.44,1.102,1.479]:
				part(f,Vector3(0,y,0),3.02,.101,.136,MILK,"stone")
			part(f,Vector3(-1.411,-.191,0),.164,1.82,.198,IVORY,"stone")
			for j in 7:
				var x := .397*(j-3)
				for s: float in [-1.,1.]:
					part(f,Vector3(x+s*.055,1.18,0),.055,.33,.083,MILK,"stone")
					rod(Vector3(x+s*.171,1.417,.013),Vector3(x,1.508,.013),.049,MILK,"stone",5,-1,false)
				_oblique(f,Vector2(x-.166,.56),Vector2(x+.166,1.1),.072,.061,MILK,"stone")
				_oblique(f,Vector2(x+.166,.56),Vector2(x-.166,1.1),.072,.061,MILK,"stone")
		"field_sheet","red_sheet":
			var c := COCOA if kind=="field_sheet" else Color("973a32")
			part(f,Vector3(0,-.26,0),3.02,2.012,.063,c,"metal")
			part(f,Vector3(.0,1.7,.0),3.04,.081,.087,c.darkened(.16),"steel")
			part(f,Vector3(-1.46,-.21,0),.096,2.033,.099,c.darkened(.18),"steel")
		"panel_lath":
			for j in 13:
				var x := .21*(j-6)
				part(f,Vector3(x,.034,0),.136,1.289,.067,Color("b1af9e"),"planks")
				part(f,Vector3(x,1.32,0),.07,.062,.07,PUTTY,"planks")
			for h: float in [.251,1.022]:
				part(f,Vector3(0,h,-.064),3.,.082,.071,PEWTER,"steel")
			part(f,Vector3(-1.43,-.341,0),.298,1.838,.324,Color("9d4b37"),"brickw")
			for y: float in [.462,1.191]:part(f,Vector3(-1.43,y,0),.306,.157,.333,MILK,"brickw")
			part(f,Vector3(-1.43,1.479,0),.388,.083,.395,CONCRETE,"stone")
		_:super._street_item(kind)

func _guard(f: Transform3D,u0: float,u1: float,v: float,kind: String,high: float) -> void:
	var steps := maxi(1,roundi(absf(u1-u0)/3.))
	for j in steps:
		var p := ground_frame(f,lerpf(u0,u1,float(j)/steps),v).origin
		var q := ground_frame(f,lerpf(u0,u1,float(j+1)/steps),v).origin
		var x := p.direction_to(q)
		var z := x.cross(U).normalized()
		var frame := Transform3D(Basis(x,z.cross(x),z),(p+q)*.5)
		item_at(kind,frame.scaled_local(Vector3(p.distance_to(q)/3.,1.,1.)))
		t.rail(Town.v2(p),Town.v2(q),minf(p.y,q.y)-.19,maxf(p.y,q.y)+high)

func _short_wall(f: Transform3D,x: float,y: float,z: float,w: float,h: float,d: float,c: Color,
		mat := "plaster") -> void:
	part(f,Vector3(x,y,z),w,h,d,c,mat)
	var p := PackedVector2Array()
	for s: Vector2 in [Vector2(-1,1),Vector2(1,1),Vector2(1,-1),Vector2(-1,-1)]:
		p.append(Town.v2(f*Vector3(x+s.x*w*.5,y,z+s.y*d*.5)))
	t.block(p)

func _arch_roof(f: Transform3D,w: float,base: float,depth: float,rise: float,c: Color) -> void:
	var v := B*depth
	var p := Vector3.ZERO
	for j in 15:
		var a := -.5*PI+j*PI/14.
		var q := Vector3(w*.5*sin(a),base+rise*cos(a),0)
		if j>0:
			t.quad("metal",f*p,f*(p+v),f*(q+v),f*q,c,Rect2(0,0,p.distance_to(q),depth))
			t.quad("metal",f*q,f*(q+v),f*(p+v),f*p,c.darkened(.107),Rect2(0,0,p.distance_to(q),depth))
			for z: float in [0.,depth]:
				rod(f*(p+B*z),f*(q+B*z),.041,c.darkened(.27),"steel",6,-1,false)
		p = q
	for side: float in [-1.,1.]:
		var a := f*Vector3(side*w*.5,base,0.)
		rod(a,a+f.basis.z*depth,.057,c.darkened(.13),"steel",7,-1,false)

# Three red accents are visible above the entrance court. They continue
# into projecting attic windows, each with a small divided triangular pane.
func _attic(f: Transform3D,top: float,w: float,colour: Color) -> void:
	var a := pos(f,0,top,.482)
	roof(pos(f,0,0,-1.685).rotated_local(U,PI*.5),3.798,w,top-.12,2.411,colour,
			false,CAMPUS_RED,.31)
	var half := w*.5+.24
	_quad2(a,Vector2(-half,-.16),Vector2(half,-.16),Vector2(0,2.308),.036,CAMPUS_RED,"brickw")
	_quad2(a,Vector2(-1.497,.067),Vector2(1.497,.067),Vector2(0,1.287),.066,GRAPHITE,"enamel")
	for s: float in [-1.,1.]:
		_oblique(a,Vector2(s*half,-.113),Vector2(0,2.294),.277,.102,STONE_BAND,"stone")
		_oblique(a,Vector2(s*1.548,.054),Vector2(.0,1.341),.091,.098,PEWTER)
	for j in 3:
		part(a,Vector3((j-1)*.579,.051,.081),.049,1.226-absf(j-1)*.476,.057,PEWTER,"steel")
	part(a,Vector3(0,-.071,.058),3.18,.118,.123,STONE_BAND,"stone")

func _class_wall(e: Transform3D,w: float,top: float,edge: int,nursery: bool) -> void:
	if (not nursery and edge==9) or (nursery and edge==7):return
	var m := w*.5
	var blank := w<3.41 or (not nursery and edge==8)
	var accent := not nursery and edge in [5,7]
	var side := 0.
	if nursery and edge==1:side = m-1.159
	if nursery and edge==5:side = -m+1.293
	var pitch := 3.33 if not nursery else 3.14
	var bays := maxi(1,roundi(w/pitch))
	if accent:bays = 5 if edge==5 else 6
	if nursery and edge in [1,5]:bays = 3
	var module := w/bays
	watertable(e,w,.469,BASE)
	for floor_ in 3:
		var low := .469+floor_*3.435
		var high := low+3.435
		var colour := CAMPUS_RED if floor_==0 else CAMPUS_BUFF
		if blank:
			if nursery and edge in [2,3,4]:colour = CAMPUS_RED
			if nursery and edge==3 and floor_>0:
				opening(e,-m,m,low,high,0.,low+.696,1.855,1.836,colour,"brickw",2)
			else:plane(e,-m,m,low,high,colour,"brickw")
		else:
			for j in bays:
				var left := -m+j*module
				var x := left+module*.5
				var tone := colour
				var show := true
				if accent and edge==5:
					if absf(x)<2.:tone = CAMPUS_RED
					else:show = false
				elif accent and edge==7:
					if absf(x)<3.72:
						tone = CAMPUS_RED
						if floor_==0:show = false
				elif side!=0. and absf(x-side)<1.86:
					tone = CAMPUS_RED
					show = false
				elif not nursery and edge==4 and j%5==2:show = false
				if show:
					var light := minf(1.894,module-.758)
					opening(e,left,left+module,low,high,x,low+.696,light,1.836,tone,"brickw",2)
				else:plane(e,left,left+module,low,high,tone,"brickw")
		part(e,Vector3(0,high-.138,.038),w+.071,.138,.169,STONE_BAND,"stone")
		part(e,Vector3(0,high-.179,.027),w+.042,.039,.096,CAMPUS_RED,"brickw")
		if w>3.74 and floor_==0:
			part(e,Vector3(0,high-.512,.023),w+.072,.078,.073,STONE_BAND,"brickw")
	if w>4.7:downpipe(e,-m+.238,top-.066)
	if w>17.:
		downpipe(e,m-.238,top-.066)
		for j in 3:grating(e,lerpf(-m+.91,m-.91,float(j)*.5),.136,.632,.205)

func _pediment(f: Transform3D,w: float,d: float,h: float,rise: float,c: Color,trim: Color) -> void:
	roof(pos(f,0,0,d*.5).rotated_local(U,PI*.5),d,w,h,rise,c,false,trim,.149)
	part(f,Vector3(0,h-.232,d*.5),w,.23,d,trim,"stone")
	for s: float in [-1.,1.]:
		var x := s*(w*.5-.25)
		var a := f*Vector3(x,-.34,d-.278)
		var b := f*Vector3(x,h,d-.278)
		part(f,Vector3(x,-.491,d-.278),.143,h+.53,.154,trim,"enamel")
		part(f,Vector3(x,-.295,d-.278),.308,.819,.282,CONCRETE,"stone")
		t.rail(Town.v2(a-R*.056),Town.v2(b+R*.056))
		_oblique(f,Vector2(s*(w*.5+.186),h),Vector2(0,h+rise),.092,d+.184,trim)

func _school(b: Dictionary,f: Transform3D,top: float) -> void:
	var nursery: bool = b.cg=="dg13"
	var c := Color(b.roof)
	for i in b.cg_edges.size():
		var row: Array = b.cg_edges[i]
		var e := elevation(f,row)
		_class_wall(e,row[2],top,i,nursery)
		if (not nursery and i in [5,7]) or (nursery and i==3):
			_attic(e,top-.062,7.201 if i!=5 else 6.865,c)
		if nursery and i==3:
			_pediment(e,4.14,3.073,3.166,1.187,c,CAMPUS_BUFF)
			for s: float in [-1.,1.]:
				var u := s*1.53
				part(e,Vector3(u,.048,1.559),.111,2.516,2.904,Color("3a765b"),"enamel")
				t.rail(Town.v2(e*Vector3(u,.0,.221)),Town.v2(e*Vector3(u,0.,2.984)))
		if not nursery and i==7:
			_pediment(e,6.237,3.48,3.665,1.466,c,STONE_BAND)
			for s: float in [-1.,1.]:
				var side := pos(e,s*6.094,0,.052)
				_facia(side,6.41,2.984,.674,2.602,c)
				part(side,Vector3(s*2.88,-.492,2.318),.137,3.526,.141,CAMPUS_RED,"enamel")
				_nameboard(e,1.888*s,1.67,.132,.846,.599,"13",Color("3c628a"),IVORY)
			_nameboard(e,0,2.711,.151,2.374,.338,"ШКОЛА № 13",Color("335887"),IVORY)
	if nursery:
		# The eaves meet at the back wall. The long ridge continues over
		# the adjoining school wing and is emitted with the latter.
		return
	roof(pos(f,-22.003,0.,1.065).rotated_local(U,PI*.5),49.54,19.36,top,3.781,c)
	roof(pos(f,19.407,0.,-1.496).rotated_local(U,PI*.5),48.688,22.64,top,3.814,c)
	roof(pos(f,-1.677,0.,.947),22.073,22.699,top,3.26,c,false,CAMPUS_RED,.185)
	_campus(f)

func _white_curb(f: Transform3D,a: Vector2,b: Vector2) -> void:
	var n := maxi(1,ceili(a.distance_to(b)/1.92))
	var prev := ground_frame(f,a.x,a.y).origin
	for i in n:
		var p := a.lerp(b,float(i+1)/n)
		var q := ground_frame(f,p.x,p.y).origin
		var x := prev.direction_to(q)
		var z := x.cross(U).normalized()
		var m := Transform3D(Basis(x,z.cross(x),z),(prev+q)*.5)
		part(m,Vector3(0,-.116,0),prev.distance_to(q)-.007,.214,.159,MILK,"stone")
		prev = q

func _campus(f: Transform3D) -> void:
	# Leave the pedestrian pair open, with two recessed gate leaves and
	# a separate vehicle opening at the north end of the green strip.
	for span: Vector2 in [Vector2(-81.36,-4.731),Vector2(-.42,33.48),Vector2(39.62,46.94)]:
		_guard(f,span.x,span.y,53.79,"campus_grille",1.92)
	for s: float in [-1.,1.]:
		var post := ground_frame(f,-2.576+s*2.154,53.79)
		part(post,Vector3(0,-.34,0),.159,2.484,.167,IRONWORK,"steel")
		var top := post.origin+U*2.136
		rod(top,top+U*.049,.137,IRONWORK,"steel",7)
		var gate := pos(post,.37*s,0.,-.957).rotated_local(U,s*1.207)
		item_at("campus_gate",gate.scaled_local(Vector3(.689,1.12,1.)))
		var edge := gate*Vector3(s*1.028,.0,.0)
		t.rail(Town.v2(post.origin),Town.v2(edge))
		var a := Vector2(-1.852+s*2.301,35.142)
		var b := Vector2(-2.611+s*2.301,53.52)
		_white_curb(f,a,b)
		var x := -1.84+s*12.7
		for j in 12:
			var r := TAU*j/12.
			var q := TAU*(j+1)/12.
			var v := Vector2(x,45.21)
			var one := v+Vector2(2.81*cos(r),1.786*sin(r))
			var two := v+Vector2(2.81*cos(q),1.786*sin(q))
			_white_curb(f,one,two)
			if j%2==0:
				var centre := v.lerp(one,.666)
				plant(f,centre.x,centre.y,.416,.412)
	var cross := f.rotated_local(U,PI*.5)
	_guard(cross,-53.8,46.62,-81.36,"campus_side",1.92)
	_guard(cross,-53.8,46.62,46.94,"campus_side",1.92)
	_guard(f,-81.36,46.94,-46.62,"campus_side",1.92)

func _mosaic(f: Transform3D,x: float,y: float,scale_: float,turn: float) -> void:
	var a := pos(f,x,y,.026).scaled_local(Vector3(scale_*turn,scale_,1.))
	_quad2(a,Vector2(0,0),Vector2(.0,1.932),Vector2(1.678,.96),.0,Color("d68165"))
	_quad2(a,Vector2(0,1.932),Vector2(1.679,.96),Vector2(1.679,2.902),.0,Color("86a8b5"))
	_quad2(a,Vector2(0,1.932),Vector2(-1.679,2.89),Vector2(0,3.862),.0,Color("91a891"))
	_quad2(a,Vector2(-1.679,2.89),Vector2(0,3.862),Vector2(-1.679,4.83),.0,Color("d4b853"))
	_quad2(a,Vector2(0,3.862),Vector2(1.679,2.902),Vector2(0,1.932),.0,Color("d39670"))
	_quad2(a,Vector2(0,3.862),Vector2(1.679,2.902),Vector2(1.679,4.83),.0,Color("c4d2cb"))

# Cross block of the club on Volodarskogo: 24 m wide, gables to Mira and to the
# yard, two windows and the mosaic below them (atmos_pb4_m1, overhead picture).
func _club_front(f: Transform3D,c: Color) -> void:
	var wall := Color("e5e2d9")
	var deep := 7.37
	var at := pos(f,-13.385,0,0)
	for s: float in [-1.,1.]:
		var g := pos(at,0,0,12.1*s,0. if s>0. else PI)
		watertable(g,deep,.284,Color("88796c"))
		plane(g,-deep*.5,deep*.5,.284,4.237,wall)
		# Return beside the hall.
		var back := pos(f,-9.7,0,10.05*s,PI*.5)
		plane(back,-2.05,2.05,.0,4.237,wall)
		for x: float in [-1.75,1.55]:window(pos(g,x,1.12,.051),1.25,1.55,2,.94,FRAME,.114)
		if s>0.:
			_mosaic(g,.1,.36,.98,1.)
			_mosaic(g,2.2,.3,.62,1.)
			_mosaic(g,-3.6,.3,.62,1.)
		for u: float in [-1.,1.]:downpipe(g,u*(deep*.5-.12),4.13)
	roof(at.rotated_local(U,PI*.5),24.2,deep,4.238,2.5,c,false,MILK,.42)


func _club(b: Dictionary,f: Transform3D,top: float) -> void:
	var c := Color(b.roof)
	var long_side := elevation(f,b.cg_edges[0])
	for i in 4:
		var row: Array = b.cg_edges[i]
		var e := elevation(f,row)
		var m: float = row[2]*.5
		if i==3:
			# The front block is wider than the hall and has gables of its own.
			e = pos(e,0,0,1.6)
			m = 12.1
		watertable(e,m*2.,.284,Color("88796c"))
		plane(e,-m,m,.284,4.237,Color("e5e2d9"))
		if i in [0,2]:
			var face := pos(e,.798 if i==0 else -.798,0.,.019)
			plane(face,-10.51,10.51,4.237,top,Color("e5e2d9"))
			part(face,Vector3(0,top-.097,.097),21.07,.124,.307,IVORY,"stone")
			for s: float in [-1.,1.]:downpipe(face,s*10.518,top-.098)
			if i==2:
				for x: float in [-7.87,-4.32,.68,5.02,8.35]:
					window(pos(e,x,1.484,.052),1.533,1.549,3,1.063,FRAME,.073)
		elif i==1:
			downpipe(e,-m+.188,4.13)
		else:
			for s: float in [-1.,1.]:
				var u := s*4.881
				window(pos(e,u,1.154,.071),1.8,1.932,3,1.246,FRAME,.161)
				downpipe(e,s*11.9,4.168)
				window(pos(e,s*9.2,1.154,.071),1.8,1.932,3,1.246,FRAME,.161)
			_mosaic(e,-2.998,.285,.797,1.)
			_mosaic(e,6.463,.388,.716,1.)
			for welcome: Array in [[-4.067,"ДОБРО ПОЖАЛОВАТЬ","РӘХИМ ИТЕГЕЗ"],[4.212,"МӘДӘНИЯТ ЙОРТЫ","ДОМ КУЛЬТУРЫ"]]:
				part(e,Vector3(welcome[0],3.44,.086),3.257,.517,.089,Color("3a6086"),"enamel")
				letters(welcome[1],pos(e,welcome[0],3.81,.138),2.921,.171,IVORY,.012)
				letters(welcome[2],pos(e,welcome[0],3.587,.138),2.612,.18,MILK,.012)
			_pediment(pos(e,.11,0.,.043),4.97,2.993,3.411,1.548,c,IVORY)
			part(e,Vector3(1.716,1.161,.043),.533,.611,.089,Color("385474"),"enamel")
			for j in 3:part(e,Vector3(1.716,1.238+j*.136,.104),.446,.028,.017,MILK)
	roof(pos(f,.798,0.,0.),21.02,16.,top,2.965,c,false,MILK,.351)
	_club_front(f,c)
	roof(pos(f,13.245,0.,0.),4.441,16.,4.238,2.738,c,false,MILK,.297)
	for s: float in [-1.,1.]:
		part(f,Vector3(.798+10.416*s,4.192,0.),.18,top-4.19,16.013,MILK,"plaster")
	var dormer := pos(long_side,.426,0.,-1.42)
	roof(dormer.rotated_local(U,PI*.5),2.72,2.719,top+.138,1.341,c,false,MILK,.141)
	_quad2(long_side,Vector2(-.471,top+.26),Vector2(1.338,top+.26),
			Vector2(.42,top+1.172),.151,GRAPHITE,"enamel")
	part(long_side,Vector3(.42,top+.233,.151),.067,.911,.073,MILK,"enamel")
	vent(pos(f,9.37,8.094,-.758),.723,1.055)
	window(pos(long_side,-4.9,1.021,.051),1.608,1.601,3,.94,FRAME,.114)
	window(pos(long_side,-1.5,1.021,.051),1.608,1.601,3,.94,FRAME,.11)
	_mosaic(long_side,8.774,.249,1.108,1.)
	_mosaic(long_side,-3.2,.321,.58,1.)
	for x: float in [-7.9,3.54]:
		var q := pos(long_side,x,0.,.079)
		_facia(q,3.333,2.936,.396,1.151,c)
		for s: float in [-1.,1.]:
			var p := q*Vector3(1.276*s,2.247,.071)
			rod(p,p+U*.647+q.basis.z*.846,.024,COFFEE,"steel",6)
	var cross := f.rotated_local(U,PI*.5)
	_guard(f,-21.38,-18.48,20.145,"club_rail",1.24)
	_guard(f,-15.92,23.911,20.145,"club_rail",1.24)
	_guard(cross,-20.145,-2.43,-21.38,"club_rail",1.24)
	_guard(cross,2.21,10.14,-21.38,"club_rail",1.24)
	_guard(cross,-20.145,11.02,23.911,"club_rail",1.24)
	# House-shaped frame above the open wicket on Volodarskogo.
	var gate := ground_frame(f,-21.38,.0).rotated_local(U,-PI*.5)
	for side: float in [-1.,1.]:
		var pier := Vector3(side*2.166,0.,0.)
		var p := gate*pier
		part(gate,pier-U*.56,.117,3.697,.147,IRONWORK,"enamel")
		var q := p+U*3.096
		rod(q,gate.origin+U*4.344,.067,IRONWORK,"steel",6)
		rod(p+U*2.977,gate.origin+U*2.167,.038,IRONWORK,"steel",6,-1,false)
		item_at("club_rail",pos(gate,side*1.659,.0,-.846).rotated_local(U,-side*1.032).scaled_local(Vector3(.704,1.33,1.)))
		var edge_ := gate*Vector3(1.151*side,.0,-1.691)
		t.rail(Town.v2(p),Town.v2(edge_))
	part(gate,Vector3(0,2.079,.0),4.34,.101,.153,IRONWORK,"steel")
	_white_curb(f,Vector2(-21.54,20.37),Vector2(24.11,20.37))
	_white_curb(f,Vector2(-21.55,-9.991),Vector2(-21.52,-2.52))

func _post(e: Transform3D,w: float,edge: int) -> void:
	var m := w*.5
	if edge in [0,3]:
		var reach := -.76 if edge==0 else m
		_ribbon(e,-m,reach,.0,.914,INDIGO,.115,"metal")
		_ribbon(e,-m,reach,2.647,1.049,INDIGO,.138,"metal")
		part(e,Vector3(-m+.153,.15,.113),.286,3.294,.099,INDIGO,"metal")
	if edge==0:
		_nameboard(e,-8.311,2.788,.183,4.426,.681,"ПОЧТА РОССИИ",INDIGO,MILK)
		window(pos(e,-9.122,1.076,.05),1.975,1.395,3,.949,PUTTY,.19)
		for j in 9:
			part(e,Vector3(-9.99+j*.221,1.055,.186),.018,1.481,.027,GRAPHITE,"steel")
		awning(pos(e,-6.027,0.,.063),3.911,2.177,2.598,BLUE,true,false,.127)
		_arch_roof(pos(e,7.92,0.,.07),2.843,2.766,1.296,.704,VERMILION)
		part(e,Vector3(9.831,1.423,.072),1.447,.722,.108,BURGUNDY,"enamel")
		part(e,Vector3(-7.474,1.301,.178),.539,.473,.284,INDIGO,"metal")
		part(e,Vector3(-7.474,1.617,.327),.355,.075,.039,SMOKE,"steel")
		var poster := pos(e,2.169,1.261,.083)
		part(poster,Vector3.ZERO,7.128,1.722,.135,Color("ddd7be"),"enamel")
		for i in 4:
			var p := poster*Vector3((i-1.5)*1.44,.818,.074)
			var c := [Color("82a04e"),Color("de9847"),Color("afbd57"),Color("81984c")][i] as Color
			rod(p,p+poster.basis.z*.024,.569,c,"paint",15)
			var leaf := poster*Vector3((i-1.5)*1.44+.241,1.382,.091)
			rod(leaf,leaf+poster.basis.z*.024,.173,MOSS,"paint",10)
		ac(pos(e,5.641,2.957,.079))
	elif edge==3:
		_ribbon(e,-m,m,1.626,.138,FRAME,.086,"enamel")
		for x: float in [-4.3,-1.37,1.664,4.523]:
			part(e,Vector3(x,.84,.105),.123,1.96,.104,BLUE,"metal")
	elif edge==2:
		_strip_lights(e,-7.315,7.526,1.191,1.336,6,MILK)

func _estate_edge(e: Transform3D,key: String,w: float,top: float,i: int) -> void:
	var spec: Array = EAST[key]
	var c := Color(spec[0])
	var m := w*.5
	var count := maxi(2,roundi(w/3.91))
	if i==0:count = int({"sp4":3,"sp12":3,"sp14":3,"sp20":4,"sr12":4,"sr10":3}.get(key,count))
	if key=="m1p":count = maxi(2,roundi(w/4.98))
	watertable(e,w,.447,Color(spec[1]))
	for j in count:
		var low := -m+w*j/count
		var hi := -m+w*(j+1)/count
		var u := (low+hi)*.5
		var h := 1.611 if key!="sp4" else 1.449
		var span := minf(1.364,hi-low-.672)
		if key=="m1p":span = 1.668
		if i==3 and j==0:
			plane(e,low,hi,.447,top,c,"brickw")
			doors(pos(e,u,.166,.079),1.021,2.127,1,COFFEE,.95,1.69)
			part(e,Vector3(u,-.363,.481),1.284,.532,.972,CONCRETE,"stone")
			continue
		if i==0 and key=="sr10" and j==2:
			plane(e,low,hi,.447,top,c,"brickw")
			continue
		var sill := 1.283
		opening(e,low,hi,.447,top,u,sill,span,h,c,"brickw")
		if i==0 and key in ["sp20","sr12","sr10"]:
			for s: float in [-1.,1.]:
				part(e,Vector3(u+s*(span*.5+.116),sill-.13,.026),.188,h+.382,.148,IVORY,"brickw")
			part(e,Vector3(u,sill+h+.051,.086),span+.542,.214,.137,IVORY,"stone")
	if key=="sr12" or key=="sp20":
		_ribbon(e,-m,m,1.012,.188,IVORY,.059,"brickw")
		_ribbon(e,-m,m,top-.291,.194,IVORY,.129,"brickw")
	if key=="sp4":
		if i==0:
			for u: float in [-1.214,1.214]:
				window(pos(e,u,4.174,.066),1.31,1.462,2,.0,IVORY)
			ac(pos(e,0.,4.364,.135))
		else:
			if i in [1,3]:_strip_lights(e,-m+.837,m-.837,4.138,1.375,3,FRAME,2)
		_ribbon(e,-m,m,3.396,.109,COCOA,.148,"brickw")
	if i in [0,2]:downpipe(e,-m+.171,top-.089)

func _estate(f: Transform3D,key: String,w: float,d: float,top: float,c: Color) -> void:
	var front := pos(f,0.,0.,d*.5)
	var tint := Color(EAST[key][0])
	if key in ["sr12","m1p"]:
		roof(f,w,d,top,2.251 if key=="sr12" else 1.983,c,key=="m1p",tint)
	else:
		var rise := 2.745 if key!="sp4" else 2.439
		var gable := DEPOT_BLUE if key=="sr10" else tint
		roof(f.rotated_local(U,PI*.5),d,w,top,rise,c,false,gable,.364)
		if key not in ["sp4","sr10"]:
			window(pos(front,0,top+.386,.432),1.056,1.297,2,.0,MILK)
		elif key=="sr10":
			_quad2(front,Vector2(-3.79,top+.291),Vector2(3.79,top+.291),Vector2(0,top+2.271),
					.443,Color("3c5066"),"enamel")
			for s: float in [-1.,1.]:
				_oblique(front,Vector2(s*3.79,top+.291),Vector2(0,top+2.28),.093,.501,PEWTER)
	match key:
		"m1p":
			_guard(f,-6.22,8.448,14.61,"club_rail",1.17)
			_guard(f,11.704,26.173,14.61,"club_rail",1.17)
			_guard(f.rotated_local(U,PI*.5),-14.61,-6.27,-6.22,"club_rail",1.17)
			plant(f,-4.711,10.994,2.717,1.482)
			plant(f,.066,11.947,2.12,1.631)
		"sp4":
			vent(pos(f,1.649,top+1.714,-.631),.456,1.342)
			vent(pos(f,2.694,top+1.262,-1.647),.408,1.487)
			_guard(f,-10.61,6.65,10.687,"yellow_fence",2.01)
			_guard(f,6.65,11.43,10.687,"field_sheet",1.757)
			_guard(f,11.48,14.14,10.687,"yellow_fence",2.01)
			_facia(pos(front,0.,0.,.144),w+.177,3.202,.668,1.42,COFFEE)
		"sp12","sp14":
			_guard(f,-8.178,7.88,8.828,"field_sheet",1.798)
			gas_pipe(pos(f,0,0,8.891),16.33,2.512,-1 if key=="sp14" else 1)
			vent(pos(f,1.628,top+1.852,-2.324),.404,1.128)
		"sp20":
			_guard(f,-10.911,5.37,11.126,"panel_lace",1.61)
			_guard(f,5.37,14.56,11.148,"field_sheet",1.764)
			var bay := pos(f,10.213,.0,-3.068)
			_arch_roof(bay,5.69,3.034,12.407,1.009,Color("b6812c"))
			for j in 4:
				var z := .02+j*4.109
				for s: float in [-1.,1.]:
					var p := bay*Vector3(s*2.841,3.04,z)
					var q := t.gy(p.x,p.z)
					rod(q-U*.242,p,.068,COCOA,"steel",7)
					t.rail(Town.v2(p-R*.049),Town.v2(p+R*.049))
			_ribbon(front,-w*.5,w*.5,3.443,.291,COCOA,.27,"metal")
			porch_marker(front,"СТЕПАНА РАЗИНА","20",-6.611,3.031,.122)
		"sr12":
			_guard(f,-8.68,9.45,8.879,"panel_lath",1.426)
			vent(pos(f,-1.803,top+1.551,-.934),.51,.997)
			gas_pipe(front,w,3.167,-1)
		"sr10":
			_guard(f,-9.484,1.191,11.871,"red_sheet",1.762)
			_short_wall(f,4.016,-.391,10.34,5.508,4.274,3.88,IVORY,"brickw")
			var garage := pos(f,4.016,0.,12.281)
			_rollup(garage,3.563,2.862,DEPOT_BLUE)
			part(garage,Vector3(0,3.114,.044),5.583,3.164,.137,DEPOT_BLUE,"metal")
			_quad2(garage,Vector2(-2.797,6.273),Vector2(2.789,6.273),Vector2(-2.797,7.319),
					.106,DEPOT_BLUE,"metal")
			part(pos(garage,0,6.766,-1.941).rotated_local(B,-.185),Vector3.ZERO,6.139,.148,4.241,DEPOT_BLUE,"metal")
			porch_marker(garage,"СТРОИТЕЛЬНАЯ","10",-1.594,3.163,.226)

func _grocery(e: Transform3D,w: float,edge: int) -> void:
	var m := w*.5
	var red := Color("bd3424")
	var green := Color("559344")
	_ribbon(e,-m-.136,m+.115,3.396,1.08,red,.367,"metal")
	part(e,Vector3(0,3.343,.152),w+.273,.075,.537,COCOA,"steel")
	if edge!=0:return
	for j in 2:
		var x := -6.74+j*4.29
		part(e,Vector3(x,.506,.063),2.654,2.788,.079,CEMENT,"enamel")
		part(e,Vector3(x,.559,.109),2.539,2.655,.083,MILK)
		for a in 3:
			for z in 3:
				var p := e*Vector3(x+(a-1)*.84,1.913+(z-1)*.832,.159)
				var tint := [green,Color("d4d7cc"),red,Color("acbf87")][(j+z+3*a)%4] as Color
				rod(p,p+e.basis.z*.017,.329,tint,"paint",12)
	var hall := pos(e,5.48,0,.029)
	_shop_wall(pos(hall,0.,0.,.062),-2.85,-1.08,.295,2.998,SMOKE,LEAF,.858,1.96)
	_shop_wall(pos(hall,0.,0.,.062),1.08,2.78,.295,2.998,SMOKE,LEAF,.852,1.96)
	part(hall,Vector3(0,3.366,1.197),6.461,1.026,2.711,red,"metal")
	part(hall,Vector3(0,3.261,1.226),6.286,.154,2.645,LEAF,"enamel")
	for s: float in [-1.,1.]:
		var u := s*2.792
		_short_wall(hall,u,-.485,2.157,.525,3.821,.486,green,"cassette")
		part(hall,Vector3(u,1.441,2.429),.427,.817,.08,IVORY)
		part(hall,Vector3(u,.0,2.171),.619,.24,.566,COPING,"stone")
		part(hall,Vector3(u,2.544,1.071),.285,.749,1.991,green,"cassette")
	var logo := e*Vector3(-1.171,4.679,.424)
	rod(logo,logo+e.basis.z*.07,.833,IVORY,"enamel",32)
	rod(logo+e.basis.z*.05,logo+e.basis.z*.102,.768,red,"enamel",32)
	letters("5",pos(e,-1.171,4.609,.543),.896,1.139,IVORY,.041)
	_quad2(e,Vector2(-1.016,5.337),Vector2(-.52,5.689),Vector2(-.558,5.401),.592,LEAF,"enamel")
	inscription(pos(e,2.297,4.813,.474),"ПЯТЁРОЧКА",4.92,.516,red)

func _wheel_store(e: Transform3D,w: float,edge: int) -> void:
	var m := w*.5
	if edge!=0:
		_ribbon(e,-m,m,3.477,.462,COPING,.141)
		if edge==1:
			_strip_lights(e,-m+.671,m-.644,4.346,2.198,8,IVORY)
		return
	for j in 6:
		var x := (j-2.5)*2.918
		_shop_wall(pos(e,0.,0.,.028),x-1.159,x+1.159,4.439,6.795,PEWTER,FRAME,.79,1.887)
		if j>2:_shop_wall(pos(e,0.,0.,.028),x-1.145,x+1.145,.74,3.067,PEWTER,FRAME,.79,1.754)
	_ribbon(e,-m-.085,m+.085,3.154,1.081,Color("c4bcb2"),.249)
	_ribbon(e,-m-.099,m+.099,6.997,.841,Color("cabfb3"),.211)
	for entry_: Array in [[-6.57,"ШИНЫ"],[-2.831,"ДИСКИ"],[5.46,"СЕРВИС"]]:
		inscription(pos(e,entry_[0],3.733,.298),entry_[1],2.373,.519,Color("9e453b"))
	_insignia(e)
	_ribbon(e,-8.713,-4.764,.607,2.384,Color("c9865a"),.103)
	for j in 3:part(e,Vector3(-6.51,.94+j*.459,.14),2.484,.149,.061,MILK)
	for k in 2:
		var q := pos(e,.24-1.128*k,.684,.036)
		window(q,.946,2.347,1,1.737,IVORY)
	_nameboard(e,-3.11,2.912,.148,2.89,.415,"ВХОД",LEAF,IVORY)
	var mast := ground_frame(e,11.346,9.133)
	part(mast,Vector3(0,-.284,0),.543,4.041,.513,GRAPHITE,"steel")
	for i in 6:
		part(mast,Vector3(0,.468+i*.441,0),.998,.41,.602,IVORY,"enamel")
		part(mast,Vector3(0,.56+i*.441,.329),.708,.095,.051,OXBLOOD)
	var v := mast.origin+U*4.039
	rod(v-mast.basis.z*.413,v+mast.basis.z*.423,1.038,SMOKE,"enamel",20)
	rod(v+mast.basis.z*.411,v+mast.basis.z*.478,.561,VERMILION,"enamel",20)
	t.rail(Town.v2(mast.origin-mast.basis.x*.291),Town.v2(mast.origin+mast.basis.x*.291))

func _insignia(f: Transform3D) -> void:
	# A tyre and wheel provide the dark return behind the raised letters.
	var p := f*Vector3(-3.037,7.284,.387)
	rod(p,p+f.basis.z*.091,.423,GRAPHITE,"enamel",16)
	rod(p+f.basis.z*.083,p+f.basis.z*.112,.283,ALU,"steel",16)
	inscription(pos(f,.693,7.367,.277),"IVANOR",5.2,.629,Color("a03b2a"))

func _service_shop(e: Transform3D,i: int,w: float) -> void:
	if i==2:
		_rollup(pos(e,1.867,.0,.013),3.872,3.522,SMOKE)
		for x: float in [6.037,9.443]:
			part(e,Vector3(x,-.139,.093),2.891,3.561,.143,Color("b8b8b0"),"metal")
			part(e,Vector3(x,.0,.182),.062,3.489,.05,GRAPHITE,"steel")
			var p := e*Vector3(x-.681,1.63,.18)
			rod(p,p+e.basis.z*.044,.292,VERMILION,"enamel",16)
			part(e,Vector3(x-.681,1.572,.242),.476,.112,.033,MILK,"enamel")
		_ribbon(e,-9.558,-1.437,.389,2.833,Color("c2c2b9"),.083)
		inscription(pos(e,-5.641,3.279,.127),"АВТОСЕРВИС",6.637,.457,GRAPHITE)
		for j in 6:
			for a in 2:part(e,Vector3(-7.594+3.89*a,.961+.314*j,.132),2.942-.38*(j%3),.084,.044,PUTTY)
	elif i==0:
		_ribbon(e,-w*.5,w*.5,.151,8.517,Color("c9cbc5"),.083)
		_ribbon(e,-w*.5+.861,.77,.434,7.133,INDIGO,.146,"metal")
		_oblique(e,Vector2(-1.757,.419),Vector2(1.303,8.075),1.883,.222,INDIGO,"metal")
	elif i==3:
		_rollup(pos(e,10.17,.0,.0),3.97,3.379,Color("9c9b95"))
		_strip_lights(e,-10.65,5.662,1.619,1.368,5,IVORY,2)
	elif i==4:
		_rollup(pos(e,2.61,.0,.033),3.964,3.37,CEMENT)

func _brick_depot(e: Transform3D,w: float,i: int) -> void:
	var m := w*.5
	if i==2 or i==0:
		var bays := 10 if i==2 else 4
		for j in bays:
			var x := (float(j)+.5)*w/bays-m
			var door := 1.47 if i==2 else 2.38
			if absf(x-door)>3.926:
				_shop_wall(pos(e,0.,0.,.041),x-2.017,x+2.017,2.061,3.621,SMOKE,PEWTER,1.,.839)
				for k in 12:
					part(e,Vector3(x-1.886+.342*k,2.04,.271),.022,1.621,.027,GRAPHITE,"steel")
			var post := x-w/bays*.5
			if absf(post-door)>1.791:part(e,Vector3(post,.086,.061),.372,4.677,.231,Color("8f533c"),"brickw")
		_ribbon(e,-m-.079,m+.079,4.616,.548,Color("89413b"),.296,"metal")
		if i==2:
			inscription(pos(e,8.183,4.149,.172),"БАЗА ОПТОВЫХ ЦЕН",6.71,.395,IVORY)
			inscription(pos(e,15.417,4.149,.172),"КҮПЛӘП САТУ БӘЯЛӘРЕ",7.192,.386,MILK)
			var q := pos(e,1.47,.0,.029)
			_nameboard(q,0,2.716,.653,4.28,.972,"НАХОДКА",Color("598642"),CHALK)
			awning(q,4.573,1.397,2.632,Color("508046"),false,true,.086)
			for s: float in [-1.,1.]:
				var p := q*Vector3(2.057*s,-.471,1.194)
				rod(p,p+U*3.196,.047,GRAPHITE,"steel")
				t.rail(Town.v2(p-R*.049),Town.v2(p+R*.049))
		else:_facia(pos(e,2.38,0.,0),3.571,2.764,.362,1.321,MULBERRY)
	elif i in [3,4,9]:
		_rollup(e,4.08,3.814,Color("929993"))
		for s: float in [-1.,1.]:
			if m>10.:_strip_lights(e,3.153*s if s>0 else -m+.415,m-.415 if s>0 else -3.153,2.424,1.242,3,PEWTER)

# The entrance on the warehouse side of the road has a deep arch. The
# dark soffit, front ring and radial joints are different surfaces.
func _arched_portico(f: Transform3D) -> void:
	var a := pos(f,-.17,0.,0.)
	var stone := Color("cfbba1")
	var shade := Color("c9b391")
	for s: float in [-1.,1.]:
		var x := 3.481*s
		_short_wall(a,x,-.621,.812,1.161,7.344,1.584,stone)
		part(a,Vector3(x,.0,1.184),1.324,.597,1.043,PUTTY,"stone")
		part(a,Vector3(x,6.293,.961),1.43,.321,1.828,STONE_BAND,"stone")
		part(a,Vector3(x,6.128,1.351),1.366,.169,.813,CEMENT,"stone")
		part(a,Vector3(x,.667,1.634),.371,5.291,.241,Color("d8c6a9"),"stone")
		part(a,Vector3(x,6.581,.861),1.188,3.319,1.604,stone)
		part(a,Vector3(s*8.367,-.3,.154),.573,7.671,.312,stone,"stone")
		part(a,Vector3(s*8.367,6.647,.231),.813,.244,.458,STONE_BAND,"stone")
	_roof_arch(a,2.911,6.559,3.288,1.699,shade)
	roof(pos(a,0.,0.,-.487).rotated_local(U,PI*.5),4.268,8.198,9.899,1.131,
			Color("55525c"),false,stone,.179)
	part(a,Vector3(0,6.35,.314),6.31,.242,.687,STONE_BAND,"stone")
	for j in 8:
		var u := -2.812+j*.701
		_oblique(a,Vector2(u,3.68 if j%2==0 else 6.235),
				Vector2(u+.701,6.235 if j%2==0 else 3.68),.054,.253,PUTTY,"steel")
	_ribbon(a,-2.62,2.62,2.689,.823,DEPOT_BLUE,.857,"metal")
	for s: float in [-1.,1.]:
		var x := 2.101*s
		_shop_wall(pos(a,0.,0.,.07),x-.525,x+.525,.356,2.681,GRAPHITE,INDIGO,.511,1.913)
		part(a,Vector3(2.694*s,.0,.38),.187,2.846,.88,INDIGO,"metal")
	_nameboard(a,-6.469,4.608,.175,3.821,1.396,"АВТО",Color("39547c"),MILK)
	window(pos(a,6.732,4.19,.114),1.741,1.886,2,1.313,FRAME,.192)

func _roof_arch(f: Transform3D,r: float,y: float,outer: float,z: float,c: Color) -> void:
	for i in 24:
		var a := PI*i/24.
		var b := PI*(i+1)/24.
		var p := Vector3(r*cos(a),y+r*sin(a),z)
		var q := Vector3(r*cos(b),y+r*sin(b),z)
		var high := 9.89
		var deep := -B*z
		var tint := c.lightened(.04*(i%2))
		var v := Vector3(p.x,high,z)
		var w := Vector3(q.x,high,z)
		t.quad("stone",f*q,f*p,f*v,f*w,c,Rect2(0,0,p.distance_to(q),v.distance_to(p)))
		t.quad("plaster",f*q,f*(q+deep),f*(p+deep),f*p,c.darkened(.034),Rect2(0,0,z,p.distance_to(q)))
		var q1 := Vector3(outer*cos(b),y+outer*sin(b),z+.098)
		var p1 := Vector3(outer*cos(a),y+outer*sin(a),z+.098)
		t.quad("stone",f*q,f*p,f*p1,f*q1,tint,Rect2(0,0,p.distance_to(q),outer-r))
		rod(f*p,f*q,.054,STONE_BAND,"stone",7,-1,false)
		rod(f*p,f*p1,.013,TAUPE,"stone",6,-1,false)
		rod(f*q1,f*p1,.032,STONE_BAND,"stone",7,-1,false)

func _market_row(e: Transform3D,w: float,edge: int) -> void:
	if edge==0:
		_ribbon(e,-w*.5,1.173,.481,3.926,Color("72695c"),.079,"metal")
		for x: float in [-38.243,-30.268,-17.593,-7.872]:
			_shop_wall(pos(e,0.,0.,.137),x-1.621,x+1.621,.718,2.983,SMOKE,PEWTER,1.096,1.927)
		for x: float in [-26.136,-24.282,-22.428]:
			window(pos(e,x,.991,.161),1.359,1.543,2,.926,FRAME,.042)
		_facia(pos(e,-12.16,0.,.114),3.238,2.815,.326,1.914,CONCRETE)
		_facia(pos(e,5.84,0.,.179),2.797,2.792,.681,1.479,Color("b1ada9"))
		_pediment(pos(e,20.36,0.,.069),5.547,2.747,4.213,3.031,DEPOT_BLUE,ECRU)
		part(e,Vector3(20.36,4.67,2.934),5.103,.574,.184,LEAF,"enamel")
		for x: float in [18.497,22.214]:
			window(pos(e,x,.611,.054),1.019,2.238,2,1.64,FRAME,.098)
		for x: float in [25.57,28.719,31.87,34.941,38.347]:
			window(pos(e,x,.936,.067),1.743,1.564,3,1.034,FRAME,.184)
			part(e,Vector3(x,.954,.193),1.791,1.531,.052,Color("b5b39f"),"metal")
		for x: float in [11.791,26.864]:
			var tone := Color("c8ac56") if x<12. else Color("4d7549")
			part(e,Vector3(x,1.229,.234),7.293,2.173,.131,tone,"enamel")
			for j in 4:
				part(e,Vector3(x-1.043,1.547+.433*j,.307),3.46-.473*(j%3),.084,.038,IVORY)
		for x: float in [8.013,11.322,30.531,37.31]:
			plant(e,x,1.14,.704,.67)
	elif edge==2:
		for u: float in [-27.413,1.692,25.309]:_rollup(pos(e,u,0.,0.),3.173,3.352,CEMENT)

func _market_kiosk(f: Transform3D) -> void:
	var q := pos(f,46.624,0,3.846)
	var tint := Color("32707a")
	_short_wall(q,.0,-.741,.0,7.348,4.721,8.112,tint,"metal")
	roof(q.rotated_local(U,PI*.5),8.112,7.348,3.98,.945,Color("355d67"),false,tint,.273)
	var e := pos(q,0.,0.,4.061)
	_shop_wall(pos(e,0.,0.,.09),-2.332,1.329,.913,2.857,GRAPHITE,COCOA,1.221,1.413)
	doors(pos(e,2.138,.156,.141),1.377,2.47,1,COCOA,.228,2.035)
	_ribbon(e,-2.476,2.766,2.996,.678,Color("9e364a"),.389,"metal")
	_arch_roof(pos(e,.0,0.,.055),4.971,2.945,.941,.373,MULBERRY)
	part(e,Vector3(2.117,-.497,.609),2.193,.656,1.211,CEMENT,"stone")
	for s: float in [-1.,1.]:
		part(e,Vector3(s*3.47,.038,.071),.092,3.829,.127,Color("457565"),"steel")

func _brick_pavilion(f: Transform3D) -> void:
	var c := Color("833f34")
	var arch := pos(f,-10.711,.0,1.068).rotated_local(U,PI*.5)
	_arch_roof(arch,7.24,3.316,11.141,1.97,c)
	_arch_roof(pos(f,.37,.0,-.695).rotated_local(U,PI*.5),7.838,3.328,7.929,1.663,c)
	# The rounded overhang turns down into the eave on the street.
	for a: Array in [[-5.181,4.643,11.141],[4.327,3.177,7.878]]:
		part(f,Vector3(a[0],3.213,a[1]),a[2],.281,.118,OXBLOOD,"metal")
	for x: float in [-5.673,-3.897,2.134,6.139]:
		var z := 4.477 if x<0. else 3.072
		window(pos(f,x,.958,z),1.273,1.864,1,.0,Color("c4bcb2"),.184)
	for s: float in [-1.,1.]:
		var p := f*Vector3(-10.584,-.277,1.093+s*3.189)
		rod(p,p+U*3.947,.066,Color("a0644c"),"enamel",7)
		t.rail(Town.v2(p-R*.049),Town.v2(p+R*.049))
	_facia(pos(f,-1.757,0.,4.498),2.442,2.684,.336,.984,TAUPE)

func _kama(e: Transform3D,w: float,top: float) -> void:
	var c := Color("3c578a")
	_ribbon(e,-w*.5,w*.5,top-.351,.25,c,.109,"metal")
	for x: float in [-11.61,13.63]:
		for s: float in [-1.,1.]:
			part(e,Vector3(x+s*1.168,.086,.117),.275,3.927,.198,c,"cassette")
		_ribbon(e,x-1.283,x+1.283,3.458,.536,c,.214)
		_pediment(pos(e,x,0.,.041),2.442,1.12,2.962,.361,c,Color("525b6c"))
	_shop_wall(pos(e,0.,0.,.102),4.283,11.49,1.043,3.707,PEWTER,IVORY,1.24,1.281)
	_strip_lights(e,-19.343,-13.549,1.487,1.685,4,IVORY,1)
	_rollup(pos(e,17.177,0.,.109),3.764,3.348,Color("b6b5ad"))
	for x: float in [16.199,18.127]:
		for h: float in [1.617,2.064,2.446]:
			part(e,Vector3(x,h,.334),.733,.196,.079,GRAPHITE,"enamel")
	var bay := pos(e,-3.029,0.,-2.706)
	part(bay,Vector3(0,3.788,.0),10.132,2.849,6.281,Color("dcdcd5"),"cassette")
	part(bay,Vector3(0,6.389,.0),10.363,.247,6.613,c,"enamel")
	roof(bay,10.384,6.619,6.637,1.411,Color("556da4"))
	inscription(pos(bay,.0,5.395,3.292),"КАМА",7.74,.911,c)

func _mill(e: Transform3D,w: float,edge: int,office: bool) -> void:
	if office:
		var n := maxi(2,floori(w/4.176))
		for j in n:
			var u := w*((j+.5)/n-.5)
			for k in 2:
				if k==0 and edge==0 and absf(u+15.58)<2.241:continue
				window(pos(e,u,1.189+3.038*k,.047),1.768,1.543,3,.985,IVORY,.058)
		if edge==0:
			ac(pos(e,-16.553,4.403,.132))
			porch_marker(e,"ПРОМЫШЛЕННАЯ","1с1",-18.479,2.971)
	else:
		var n := maxi(1,floori(w/7.421))
		for j in n:
			var x := w*((j+.5)/n-.5)
			if edge==0 and absf(x-.046)<3.642:continue
			window(pos(e,x,1.977,.041),1.873,1.481,3,.946,IVORY,.05)
		if edge==0:_rollup(e,3.538,3.481,Color("bdc1b9"))

func _water_tower(f: Transform3D) -> void:
	var p := f.origin
	var tint := Color("a45c3d")
	var upper := Color("ae6243")
	rod(p-U*1.894,p+U*10.854,2.817,tint,"brickw",32,2.648)
	rod(p+U*10.844,p+U*11.454,2.653,BASE,"brickw",32,3.588)
	rod(p+U*11.432,p+U*18.964,3.608,upper,"brickw",36)
	rod(p+U*18.947,p+U*19.873,3.799,SLATE,"metal",36,.586)
	rod(p+U*19.69,p+U*20.423,.411,COCOA,"metal",14)
	for info: Array in [[.0,2.895,.452],[10.23,2.785,.416],[11.447,3.716,.335],[15.572,3.658,.102],[18.345,3.719,.428]]:
		var y: float = info[0]
		var r: float = info[1]
		var h: float = info[2]
		rod(p+U*y,p+U*(y+h),r,Color("71392f"),"brickw",36)
		rod(p+U*(y+h),p+U*(y+h+.043),r+.049,OXBLOOD,"metal",36)
	for j in 8:
		var facet := f.rotated_local(U,PI*j*.25)
		var a := pos(facet,0.,.0,2.778)
		window(pos(a,0.,7.792,.013),.529,1.779,1,1.203,COCOA,.183)
		if j==2:
			part(a,Vector3(0.,-.207,.018),1.532,2.973,.145,SLATE,"stone")
			part(a,Vector3(0.,.0,.102),1.26,2.478,.073,COCOA,"metal")
			part(a,Vector3(.532,.97,.15),.138,.061,.099,GRAPHITE,"steel")
		var x := Vector3(0.,18.732,3.599)
		part(facet,x,.394,.794,.599,METAL,"metal")
		rod(facet*x,facet*(x+U*1.244),.029,GRAPHITE,"steel",6)
	for i in 32:
		var angle := TAU*i/32.
		var a := Vector3(3.564*cos(angle),19.784,3.564*sin(angle))
		angle += TAU/32.
		var b := Vector3(3.564*cos(angle),19.784,3.564*sin(angle))
		rod(p+a,p+b,.032,GRAPHITE,"steel",6,-1,false)

func _east_cap(key: String,f: Transform3D,w: float,d: float,top: float,
		c: Color,poly: PackedVector2Array) -> void:
	match key:
		"sr1":
			roof(f.rotated_local(U,PI*.5),d,w,top,2.446,c,false,Color("ac4434"),.041)
		"sr2":
			flat_cap(poly,f.origin.y+top-.016,c)
			for i in 4:add_part("ventilator",pos(f,-3.848,top-.197,i*5.31-10.194))
		"sr4":
			flat_cap(poly,f.origin.y+top-.031,c)
			roof(pos(f,5.49,.0,8.316),22.322,16.458,top,1.783,c,true,IVORY,.118)
			var bay := pos(f,-.039,.0,-4.113)
			part(bay,Vector3(.0,4.104,.0),33.265,4.397,24.806,INDIGO,"metal")
			roof(bay,33.265,24.819,8.481,.868,INDIGO,true,IVORY,.156)
		"sr16":
			flat_cap(poly,f.origin.y+top-.028,c)
			roof(pos(f,13.631,0,6.897),62.195,33.494,top,1.963,c,false,CLAY,.164)
			roof(pos(f,-31.008,0.,16.12),27.329,13.329,top,1.27,c,true,CLAY,.091)
			roof(pos(f,-40.588,0.,-7.095).rotated_local(U,PI*.5),32.997,8.235,top,.983,c)
		"sr18":
			flat_cap(poly,f.origin.y+top-.024,c)
		"sr20":
			roof(f.rotated_local(U,PI*.5),d,w,top,2.482,c,false,Color("d9c9ad"))
		"sr24":
			roof(pos(f,21.529,0.,0.),41.752,d,top,3.037,c,false,Color("d3c8ac"),.264)
			roof(pos(f,-20.785,.0,.0),43.129,d,top,.514,Color("a7a69d"))
			_market_kiosk(f)
		"sr26":
			flat_cap(poly,f.origin.y+top-.014,c)
			_brick_pavilion(f)
		"sr28":
			roof(pos(f,8.295,0,.0),26.476,d,top,1.704,c)
			roof(pos(f,-13.251,0.,2.755),16.541,9.183,top,1.113,c)
		_:roof(f,w,d,top,1.026 if key=="sr36" else 1.491,c,key!="post6",ECRU)

func _east_side(e: Transform3D,key: String,i: int,w: float,top: float) -> void:
	var spec: Array = EAST[key]
	watertable(e,w,.447,Color(spec[1]))
	plane(e,-w*.5,w*.5,.447,top,Color(spec[0]),spec[2])
	part(e,Vector3(0,top-.175,.021),w+.066,.173,.183,PUTTY,"steel")
	match key:
		"post6":_post(e,w,i)
		"sr1":_grocery(e,w,i)
		"sr2":_wheel_store(e,w,i)
		"sr4":_service_shop(e,i,w)
		"sr16":_brick_depot(e,w,i)
		"sr18":
			if i==0:
				for x: float in [-3.046,3.046]:
					part(e,Vector3(x,1.496,.061),4.261,2.12,.126,Color("595859"),"metal")
					for j in 13:part(e,Vector3(x+(j-6)*.314,1.526,.134),.018,2.051,.025,GRAPHITE,"steel")
				_ribbon(e,-2.841,2.841,top-.19,.767,Color("ab7660"),.137,"brickw")
			if i in [1,3]:_ribbon(e,-w*.5,w*.5,3.62,1.783,CAMPUS_RED,.082,"brickw")
		"sr20":
			if i==0:_arched_portico(e)
			elif i==2:_rollup(e,4.39,3.511,INDIGO)
			else:_strip_lights(e,-w*.5+.71,w*.5-.71,4.075,1.869,9,FRAME,2)
		"sr24":_market_row(e,w,i)
		"sr28":
			if i==5:_kama(e,w,top)
			elif i==1:_rollup(e,4.317,3.343,PEWTER)
		"sr34","sr36":_mill(e,w,i,key=="sr34")
	if w>11.081 and key!="sr1":downpipe(e,-w*.5+.277,top-.115)

func east(b: Dictionary,f: Transform3D,polygon: PackedVector2Array) -> void:
	var key: String = b.cg
	var spec: Array = EAST[key]
	var top: float = spec[3]
	var w: float = b.cg_frame[2]
	var d: float = b.cg_frame[3]
	if key=="mira_tower":_water_tower(f)
	elif key in ["sc13","dg13"]:_school(b,f,top)
	elif key=="mfc":_club(b,f,top)
	else:
		var estate := key in ["sp4","sp12","sp14","sp20","sr10","sr12","m1p"]
		for i in b.cg_edges.size():
			var row: Array = b.cg_edges[i]
			var e := elevation(f,row)
			if estate:_estate_edge(e,key,row[2],top,i)
			else:_east_side(e,key,i,row[2],top)
		if estate:_estate(f,key,w,d,top,Color(b.roof))
		else:_east_cap(key,f,w,d,top,Color(b.roof),polygon)
	for gate: Array in b.get("cg_shops",[]):
		var face := elevation(f,b.cg_edges[gate[0]])
		var q := pos(face,gate[1],0.,1.774 if key=="mfc" and int(gate[0])==3 else .174)
		var steel := GRAPHITE if key in ["mfc","sr24","sr28","sc13","dg13"] else FRAME
		if key=="sr1":steel = LEAF
		if key=="sr20":steel = INDIGO
		var span := minf(1.957,gate[2]-.691)
		_commercial_entry(q,gate[2],gate[3],int(gate[4]),int(gate[5]),span,steel,2.335)
