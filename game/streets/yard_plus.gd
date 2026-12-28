extends "res://game/commercial.gd"
## Yard equipment from the dimensions and reference plates in the «Наш двор»
## project sheets. +Z is the open side. Geometry only, instanced by the caller.
const IRON := Color("393f45")
const RUBBER := Color("282b30")
const GALV := Color("a6abac")
const BLUE := Color("40557c")
const ORANGE := Color("dc942f")
const OAK := Color("c98b40")
const SEA := Color("32877e")
const ICE := Color("77aab4")
const VERMILION := Color("bf4332")
const CORD := Color("d0cfc1")

func build(kind: String, f: Transform3D, w: float, d: float) -> void:
	if t.restoring:return
	match kind:
		"swing":swing(f,w,d)
		"workout":workout(f,w,d)
		"carousel":carousel(f,w,d)
		"table":chess_table(f,w,d)
		"playset":playset(f,w,d)
		"clothes":clothes(f,w,d)
		"carpet":carpet(f,w,d)
		"board":board(f,w)
		"goal":goal(f,w,d)
		"hoop":hoop(f,w,d)

func bar(f: Transform3D, a: Vector3, b: Vector3, r: float, c: Color, n := 7, ends := false) -> void:
	rod(f*a,f*b,r,c,"enamel",n,-1.,ends)

func beam(f: Transform3D, a: Vector3, b: Vector3, w: float, d: float, c: Color, mat := "enamel") -> void:
	var axis := a.direction_to(b)
	var x := R if absf(axis.x)<.001 else axis.cross(B).normalized()
	var y := Transform3D(f.basis*Basis(x,axis,x.cross(axis)),f*a)
	part(y,Vector3.ZERO,w,a.distance_to(b),d,c,mat)

func tube(f: Transform3D, pts: PackedVector3Array, radius: float, color: Color, sides := 7) -> void:
	pipe(f*pts,radius,color,"enamel",sides)

func seat(f: Transform3D, y: float, toddler: bool) -> void:
	var color := VERMILION if toddler else RUBBER
	part(f,Vector3(0,.393,0),.44,.062,.243,color,"enamel")
	if toddler:
		part(f,Vector3(0,.443,-.105),.438,.183,.034,BLUE,"enamel")
		part(f,Vector3(0,.443,.113),.041,.168,.034,color,"enamel")
		bar(f,Vector3(-.232,.592,.113),Vector3(.232,.592,.113),.024,BLUE)
	for s: float in [-1.,1.]:
		var a := Vector3(.224*s,.732,0)
		var b := Vector3(.328*s,y-.106,0)
		bar(f,a,b,.011,GALV,5)
		bar(f,a,a.lerp(b,.39),.015,RUBBER,6)
		tube(f,[Vector3(.2*s,.42,-.084),a,Vector3(.2*s,.42,.084)],.011,GALV,5)
		if toddler:
			tube(f,[Vector3(.205*s,.418,-.078),Vector3(.212*s,.592,-.093),
				Vector3(.212*s,.592,.113),Vector3(.205*s,.418,.078)],.02,color)
		bar(f,b,Vector3(.328*s,y,0),.029,IRON,7)
		bar(f,Vector3(.328*s-.047,y,0),Vector3(.328*s+.047,y,0),.058,BLUE,8,true)

func basket(f: Transform3D, y: float) -> void:
	var o := Vector3(0,.488,0)
	ring(f*o,U,.484,.038,RUBBER,"enamel",18,6)
	for s: float in [-1.,1.]:
		var top := Vector3(.683*s,y-.068,0)
		bar(f,top,top+U*.076,.037,BLUE,7,true)
		var fork := top.lerp(o+R*(.407*s),.62)
		bar(f,top,fork,.019,GALV,6)
		for j: float in [-1.,1.]:
			bar(f,fork,o+Vector3(s*.389,0,.286*j),.015,RUBBER,6)
	for i in range(-3,4):
		var x := i*.116
		var d := sqrt(.484*.484-x*x)
		for a in [0.,PI*.5]:
			var g := pos(f,0,.488,0,a)
			tube(g,[Vector3(x,0,-d),Vector3(x,-.25*d,0),Vector3(x,0,d)],.009,RUBBER,4)

func swing(f: Transform3D, w: float, d: float) -> void:
	# Two bays on the 6327 frame, one common hanger at the centre.
	w=maxf(w,1.76)
	var hw := w*.5-.087
	var hz := maxf(.567,d*.5-.051)
	var y := 2.47 if w>=3.6 and w<4. else 2.03
	bar(f,Vector3(-hw-.073,y,0),Vector3(hw+.073,y,0),.049,GALV,9,true)
	var split := -.156 if w>=4.0 else hw
	for x: float in ([-hw,split,hw] if w>=4. else [-hw,hw]):
		for s: float in [-1.,1.]:
			var a := Vector3(x,-.175,s*(hz+.065))
			var b := Vector3(x,y+.027,0)
			beam(f,a,b,.097,.097,OAK,"post")
			beam(f,a,a.lerp(b,.163),.105,.105,ZINC)
			beam(f,b.lerp(a,.131),b+U*.013,.114,.116,BLUE)
		bar(f,Vector3(x-.075,y-.028,0),Vector3(x+.075,y-.028,0),.019,GALV,6,true)
		for j: float in [-1.,1.]:
			var p := Vector3(x,y-.182,j*.062)
			bar(f,p-R*.067,p+R*.067,.014,GALV,6,true)
	if w>=4.:
		basket(pos(f,(split-hw)*.5,0,0),y)
		seat(pos(f,(split+hw)*.5,0,0),y,true)
	elif w>=2.78:
		seat(pos(f,-w*.19,0,0),y,true)
		seat(pos(f,w*.19,0,0),y,false)
	else:
		seat(f,y,true)

func trainer(f: Transform3D, w: float, d: float) -> void:
	var z := maxf(.235,d*.32)
	var a := Vector3(0,.162,z*.33)
	var b := Vector3(0,1.08,-z*.62)
	part(f,Vector3(0,-.093,0),.185,.31,.16,IRON,"enamel")
	beam(f,a,b,.101,.099,IRON)
	var n := 2 if w>=1.38 else 1
	var hw := w*.5-.093
	for v: Vector3 in [a,b]:
		bar(f,v-R*hw,v+R*hw,.041,IRON,7,true)
	for j in n:
		var x := (j-(n-1)*.5)*w/n
		for s: float in [-1.,1.]:
			var dx := x+s*minf(.176,w/n*.296)
			var p := Vector3(dx,.26+s*.044,-z*.64+s*.117)
			var q := Vector3(dx,.26+s*.044,z+s*.117)
			var h := b+dx*R
			var u := h+Vector3(0,.201,-s*.075)
			tube(f,[p,h,u,u+U*.213],.024,ORANGE)
			bar(f,u,u+U*.221,.027,RUBBER,7,true)
			beam(f,p,q,.054,.051,ORANGE)
			beam(f,p.lerp(q,.342)+U*.038,p.lerp(q,.975)+U*.038,.133,.029,RUBBER)
			bar(f,q,a+R*dx,.026,IRON)

func workout(f: Transform3D, w: float, d: float) -> void:
	if w<2.:
		trainer(f,w,d)
		return
	if w<3.3:
		for s: float in [-1.,1.]:
			var z := s*minf(.305,d*.4)
			var x := w*.45
			tube(f,[Vector3(-x,-.185,z),Vector3(-x,1.096,z),Vector3(.0-x+.09,1.171,z),
				Vector3(x-.09,1.171,z),Vector3(x,1.096,z),Vector3(x,-.185,z)],.043,IRON)
			bar(f,Vector3(-x+.11,1.171,z),Vector3(x-.11,1.171,z),.045,ORANGE)
		return
	var z := clampf(d*.36,.246,.86)
	var left := -.5*w+.059
	var right := .5*w-.059
	var x := left+minf(1.71,w*.29)
	var y := 2.337
	for a: float in [left,x,right]:
		for s: float in [-1.,1.]:
			var top := 2.476 if s<0 or a==x else 2.252
			var p := Vector3(a,top,s*z)
			bar(f,Vector3(a,-.187,s*z),p,.051,IRON,8)
			bar(f,p-U*.064,p,.058,ORANGE,8,true)
			bar(f,p-U*.213,p-U*.164,.058,GALV,8,true)
	# Ladder, overhead bars and two suspended grips.
	for i in 9:
		var h := .281+i*.257
		bar(f,Vector3(x,h,-z),Vector3(x,h,z),.017,ORANGE,6)
	bar(f,Vector3(left,y,-z),Vector3(x,y,-z),.023,GALV)
	bar(f,Vector3(left,2.067,z),Vector3(x,2.067,z),.023,ORANGE)
	for s: float in [-1.,1.]:
		var a := Vector3(x,2.15,s*z)
		var b := Vector3(right,2.15,s*z)
		bar(f,a,b,.031,GALV)
		var center := Vector3(left*.5+x*.5+.214*s,1.835,-z)
		bar(f,center+U*.087,Vector3(center.x,y,-z),.009,GALV,5)
		ring(f*center,f.basis.z,.087,.015,ORANGE,"enamel",10,5)
	var count := clampi(roundi((right-x)/.352),5,11)
	for i in count:
		var m := lerpf(x,right,(i+.5)/count)
		bar(f,Vector3(m,2.15,-z),Vector3(m,2.15,z),.018,ORANGE,6)
	if d>=2.1:
		var g := pos(f,right-(right-x)*.47,0,z*.8)
		var len_ := minf(1.67,(right-x)*.82)*.5
		for s: float in [-1.,1.]:
			var a := Vector3(-len_,.328,s*.087)
			var b := Vector3(len_,.69,s*.087)
			beam(g,a,b,.063,.161,HONEY,"wood")
		for p: Vector3 in [Vector3(-len_*.77,.331,0),Vector3(len_*.77,.603,0)]:
			bar(g,p,Vector3(p.x,-.14,p.z),.049,IRON)

func carousel(f: Transform3D, w: float, d: float) -> void:
	var r := clampf(minf(w,d)*.465,.634,1.25)
	bar(f,-U*.19,U*.845,.07,IRON,10,true)
	bar(f,U*.151,U*.211,r,BASE,20,true)
	ring(f*(U*.212),U,r-.014,.019,GALV,"enamel",20,5)
	bar(f,U*.225,U*.278,.109,GALV,10,true)
	bar(f,U*.625,U*.736,.093,ICE,10,true)
	for i in 3:
		var g := pos(f,0,0,0,i*TAU/3.)
		var hw := r*.472
		for s: float in [-1.,1.]:
			var x := s*hw
			part(g,Vector3(x*.5,.414,.704*r),hw-.011,.044,.248,ICE,"enamel")
			tube(g,[Vector3(x,.185,.506*r),Vector3(x,.713,.506*r),
				Vector3(x,.767,.576*r),Vector3(x,.767,.767*r),
				Vector3(x,.698,.837*r),Vector3(x,.185,.837*r)],.017,GALV)
		tube(g,[Vector3(0,.649,0),Vector3(0,.632,.362*r),Vector3(0,.548,.423*r),
			Vector3(0,.209,.423*r)],.018,GALV)
		for y: float in [.396,.608]:
			bar(g,Vector3(-hw,y,.803*r),Vector3(hw,y,.803*r),.018,GALV)
		part(g,Vector3(0,.508,.805*r),2*hw,.119,.034,ICE,"enamel")

func chess_table(f: Transform3D, w: float, d: float) -> void:
	# Two inlaid boards on the shared pine top (Татлизинг СТ 1.1.1).
	w=clampf(w,1.45,3.0)
	d=clampf(d,1.15,2.25)
	var z := .156*d
	for i in range(-2,3):
		part(f,Vector3(0,.711,i*z*.4),w,.04,z*.4-.006,OAK.lerp(HONEY,absf(i)*.27),"wood")
	for s: float in [-1.,1.]:
		var x := .422*w*s
		part(f,Vector3(x,-.089,0),.043,.116,d-.064,IRON,"enamel")
		part(f,Vector3(x,.661,0),.043,.05,z*2,IRON,"enamel")
		for sign_: float in [-1.,1.]:
			for pair: Vector2 in [Vector2(z-.036,.696),Vector2(.5*d-.052,.389)]:
				part(f,Vector3(x,-.09,sign_*pair.x),.044,pair.y+.09,.044,IRON,"enamel")
			part(f,Vector3(x,.363,sign_*d*.423),.044,.041,d*.15,IRON,"enamel")
		for j in 3:
			part(f,Vector3(0,.403,s*d*(.37+.0515*j)),w,.037,d*.05-.004,HONEY,"wood")
		var q := minf(.059,z*.217)
		var a := f*Vector3(s*w*.235-q*4.,.753,q*4)
		var e := f.basis.x*q
		var b := -f.basis.z*q
		for i in 8:
			for j in 8:
				var p := a+e*i+b*j
				t.quad("enamel",p,p+e,p+e+b,p+b,SLATE if (i+j)%2==0 else CREAM,Rect2(0,0,q,q))

func canopy(f: Transform3D, y: float, w: float, d: float, color: Color) -> void:
	var rise := minf(.617,.322*w)
	for s: float in [-1.,1.]:
		var a := Vector3(0,y+rise,0)
		var b := Vector3(s*.5*w,y,0)
		beam(f,a,b,.068,d,color,"enamel")
		for end: float in [-1.,1.]:
			var e := B*d*.5*end
			beam(f,a+e,b+e,.083,.045,color.lightened(.082))
	part(f,Vector3(0,y+rise-.013,0),.09,.055,d+.071,color.darkened(.21),"enamel")

func hut(f: Transform3D, w: float, d: float) -> void:
	# Open playhouse with a chalk panel and a counting rail.
	w=clampf(w,1.34,2.38)
	d=maxf(d,.887)
	var x := w*.229
	var u := minf(.531,w*.226)
	var v := minf(.58,d*.397)
	var h := 1.385
	for xx: float in [x-u,x+u]:
		for z: float in [-v,v]:
			part(f,Vector3(xx,-.196,z),.075,h+.225,.075,HONEY,"post")
			part(f,Vector3(xx,-.183,z),.093,.261,.093,IRON,"enamel")
	canopy(pos(f,x,0,0),h,u*2+.116,v*2+.105,SEA)
	for i in 6:
		var j := x+(i-2.5)*u*.302
		part(f,Vector3(j,.142,v),u*.28,.542,.032,HONEY.lerp(OAK,(i%3)*.286),"post")
	part(f,Vector3(x,.681,v),2*u+.065,.041,.134,SEA,"enamel")
	var sx := -.455*w
	part(f,Vector3(sx,-.153,-v),.079,1.508,.079,HONEY,"post")
	part(f,Vector3((x-u+sx)*.5,.367,-v),x-u-sx,.79,.071,IRON,"enamel")
	for y: float in [.316,1.142]:
		part(f,Vector3((x-u+sx)*.5,y,-v),x-u-sx,.052,.11,HONEY,"wood")
	for row in 2:
		var a := Vector3(x-u,.823+.192*row,-v)
		bar(f,a,a+R*(2*u),.012,IRON,5)
		for j in 6:
			var xx := .118+j*.083+(.26 if j>=3 else 0.)
			bar(f,a+R*xx,a+R*(xx+.068),.044,SEA if (row+j)%2==1 else ORANGE,7,true)

func tower(f: Transform3D, height: float, r: float, color: Color, outside: int) -> void:
	var top := height+1.689
	for s: float in [-1.,1.]:
		for j: float in [-1.,1.]:
			var a := Vector3(s*r,-.187,j*r)
			part(f,a,.093,top+.248,.093,OAK,"post")
			part(f,a,.109,.346,.109,IRON,"enamel")
			part(f,Vector3(s*r,top-.097,j*r),.112,.14,.112,BLUE,"enamel")
			part(f,Vector3(s*r,height-.142,j*r),.106,.151,.106,color.darkened(.17),"enamel")
			for y: float in [height-.061,height+.727]:
				var p := Vector3(s*r,y,j*r)
				bar(f,p,p+B*.065*j,.021,GALV,6,true)
	for j in 7:
		part(f,Vector3(0,height-.068,(j-3)*2*r/7),2*r,.068,2*r/7-.007,HONEY,"wood")
	for y: float in [.347,.714]:
		bar(f,Vector3(-r,height+y,-r),Vector3(r,height+y,-r),.022,GALV)
	for i in 4:
		part(f,Vector3(outside*r,height+.076,i*r*.487-r*.739),.033,.636,r*.454,color,"enamel")
	part(f,Vector3(outside*r,height+.707,0),.058,.061,r*2+.064,ALU,"enamel")
	bar(f,Vector3(-r,height+.934,r),Vector3(r,height+.934,r),.039,ALU)
	canopy(f,top,2*r+.194,2*r+.194,color)

func chute(f: Transform3D, height: float, length_: float, color: Color) -> void:
	var h := height
	var path := PackedVector2Array([Vector2(0,h),Vector2(.123,h-.017),
		Vector2(length_*.158,h*.936),Vector2(length_*.717,.421),Vector2(length_*.834,.307),
		Vector2(length_*.94,.272),Vector2(length_,.246)])
	for j in path.size()-1:
		var a := Vector3(0,path[j].y-.019,path[j].x)
		var b := Vector3(0,path[j+1].y-.019,path[j+1].x)
		beam(f,a,b,.535,.037,ALU,"enamel")
		for s: float in [-1.,1.]:
			var edge := R*.273*s+U*.053
			var axis := a.direction_to(b)
			beam(f,a+edge-axis*.023,b+edge+axis*.023,.035,.178,color,"enamel")
	for s: float in [-1.,1.]:
		var z := length_*.867
		bar(f,Vector3(s*.179,-.196,z),Vector3(s*.179,.283,z),.029,IRON)
		tube(f,[Vector3(s*.283,h,-.086),Vector3(s*.283,h+.326,-.086),
			Vector3(s*.283,h+.361,.077),Vector3(s*.283,h+.314,.19),
			Vector3(s*.283,h+.011,length_*.187)],.022,GALV)

func ladder(f: Transform3D, height: float, length_: float, color: Color) -> void:
	var a := Vector3(0,-.061,0)
	var b := Vector3(0,height-.059,length_)
	var count := clampi(roundi(height/.18),4,8)
	for s: float in [-1.,1.]:
		var side := R*(s*.351)
		beam(f,a+side,b+side,.048,.161,color,"enamel")
		for q: float in [.054,.954]:
			var p := a.lerp(b,q)+side
			bar(f,p,p+U*.716,.022,ALU)
		bar(f,a+side+U*.71,b+side+U*.71,.024,ALU,7,true)
	for j in count:
		var p := a.lerp(b,(j+1.)/(count+1))
		part(f,p,.691,.055,.174,HONEY,"wood")

func attached_swing(f: Transform3D, x: float, z: float, hanger: float) -> void:
	var y := 2.173
	bar(f,Vector3(x,y,z),Vector3(hanger+.078,y,z),.047,GALV,8,true)
	for s: float in [-1.,1.]:
		var a := Vector3(hanger,-.16,z+.573*s)
		var b := Vector3(hanger,y,z)
		beam(f,a,b,.095,.095,HONEY,"post")
		beam(f,a,a.lerp(b,.131),.107,.107,ZINC)
		beam(f,b.lerp(a,.09),b+U*.046,.115,.115,BLUE)
	seat(pos(f,(x+hanger)*.5,0,z),y,false)
	part(f,Vector3(x,y-.049,z),.089,.096,1.036,BLUE,"enamel")

func playset(f: Transform3D, w: float, d: float) -> void:
	if w<2.6:
		hut(f,w,d)
		return
	w=maxf(w,2.85)
	d=maxf(d,1.11)
	var r := .513 if w>=4. else .437
	var h := 1.324 if d>=3.37 else .967
	var x := -.5*w+r+.203
	var z := -.5*d+r+.159 if d>=2.64 else 0.
	var color := SEA if w<5. else BLUE
	var g := pos(f,x,0,z)
	tower(g,h,r,color,-1)
	if d>=2.64:
		chute(pos(g,0,0,r),h,d-2*r-.276,color)
	else:
		# Narrow edge-on installation, slide along the long dimension.
		chute(pos(g,r,0,0,PI*.5),h,w-2*r-.364,color)
		for j in 4:bar(g,Vector3(-r,j*.217+.189,r),Vector3(r,j*.217+.189,r),.016,GALV)
		return
	var end_x := .5*w-r-.199
	var large := w>=6.56
	if large:end_x-=minf(3.21,.38*w)
	var single := w<3.86
	var hanging := w>=6.15 and w<6.56
	if single or hanging:
		for j in 5:bar(g,Vector3(r,j*h/5.+.14,-r),Vector3(r,j*h/5.+.14,r),.02,ALU)
		if hanging:
			attached_swing(f,x+r,z,w*.5-.093)
		return
	var g2 := pos(f,end_x,0,z)
	tower(g2,h,r,color,1)
	if large:attached_swing(f,end_x+r,z,w*.5-.093)
	var gap := end_x-x-2*r
	var mid := (end_x+x)*.5
	var steps := clampi(ceili(gap/.198),5,19)
	for j in steps:
		var xx := x+r+gap*(j+.5)/steps
		part(f,Vector3(xx,h-.071,z),gap/steps-.009,.061,r*1.66,HONEY,"wood")
	for s: float in [-1.,1.]:
		var u := z+r*.82*s
		for t1: float in [h-.083,h+.781]:
			part(f,Vector3(mid,t1,u),gap+.045,.071,.061,color,"enamel")
		for j in steps:
			var xx := x+r+gap*(j+.5)/steps
			bar(f,Vector3(xx,h-.014,u),Vector3(xx,h+.823,u),.016,GALV,6)
	# Open the front of the second tower for the staircase.
	ladder(pos(g2,0,0,r+minf(d-2*r-.354,1.421),PI),h,minf(d-2*r-.354,1.421),color)

func clothes(f: Transform3D, w: float, d: float) -> void:
	var u := minf(w,d)*.465
	var v := maxf(w,d)*.481
	var g := pos(f,0,0,0,PI*.5 if w>d else 0.)
	var h := 1.932
	for s: float in [-1.,1.]:
		var z := s*v
		tube(g,[Vector3(-u,-.157,z),Vector3(-u,h-.105,z),Vector3(.1-u,h,z),
			Vector3(u-.1,h,z),Vector3(u,h-.105,z),Vector3(u,-.157,z)],.027,IRON)
		for y: float in [.472,.551]:
			bar(g,Vector3(-u,y,z),Vector3(u,y,z),.019,IRON)
		for j in 8:
			var x := u*(j/4.-.876)
			bar(g,Vector3(x,.472,z),Vector3(x,.551,z),.012,IRON,5)
	for j in range(-2,3):
		var x := j*.413*u
		tube(g,[Vector3(x,h,-v),Vector3(x,h-(.042+.013*(j%3)),0),Vector3(x,h,v)],.0045,GALV,4)

func carpet(f: Transform3D, w: float, d: float) -> void:
	var u := maxf(w,d)*.48
	var v := minf(w,d)*.456
	var g := pos(f,0,0,0,PI*.5 if w<d else 0.)
	for s: float in [-1.,1.]:
		var x := u*s
		tube(g,[Vector3(x,-.193,-v),Vector3(x,.643,-v),Vector3(x,1.951,-v*.245),
			Vector3(x,2.038,0),Vector3(x,1.951,v*.245),Vector3(x,.643,v),
			Vector3(x,-.193,v)],.028,IRON)
		bar(g,Vector3(x,.671,-v),Vector3(x,.671,v),.022,IRON)
		bar(g,Vector3(-u,.68,s*v),Vector3(u,.68,s*v),.022,IRON)
	for j in range(-3,4):
		var x := j*.25*u
		bar(g,Vector3(x,.68,-v),Vector3(x,.68,v),.017,IRON,6)
	for p: Vector2 in [Vector2(2.011,0.),Vector2(1.452,-v*.54),Vector2(.992,-v*.784)]:
		bar(g,Vector3(-u,p.x,p.y),Vector3(u,p.x,p.y),.023,IRON,7,true)

func board(f: Transform3D, w: float) -> void:
	w=clampf(w,.666,1.61)
	var x := w*.5-.036
	var h := 1.766
	tube(f,[Vector3(-x,-.185,0),Vector3(-x,h-.058,0),Vector3(-x+.053,h,0),
		Vector3(x-.053,h,0),Vector3(x,h-.058,0),Vector3(x,-.185,0)],.027,IRON)
	part(f,Vector3(0,.728,0),w-.119,.977,.054,SLATE,"enamel")
	for s: float in [-1.,1.]:
		bar(f,Vector3(x*s,-.141,0),Vector3(x*s,.032,0),.075,IRON,8,true)
		for y: float in [.778,1.656]:
			bar(f,Vector3(x*s,y,0),Vector3(x*s*.786,y,0),.012,GALV,5)
	# Notices have no invented names, addresses or contact information.
	for j in 3:
		var g := pos(f,(.21 if j==0 else -.183)*w,1.284 if j==0 else 1.352-.337*(j-1),.029)
		var pw := minf(.219,w*.257)
		part(g,Vector3.ZERO,pw,.296,.003,CREAM if j==2 else CHALK,"paint")
		part(g,Vector3(0,.239,.002),pw*.894,.03,.002,BLUE,"paint")
		for i in 5:
			part(g,Vector3(-pw*.035,.068+i*.031,.002),pw*(.749 if i%2==1 else .798),.008,.002,ALU,"paint")

func goal(f: Transform3D, w: float, d: float) -> void:
	var u := maxf(1.022,w*.5-.045)
	var z := maxf(.217,d*.5-.057)
	var h := clampf(2.*u*.667,1.476,2.144)
	for s: float in [-1.,1.]:
		var a := Vector3(s*u,0,z)
		var b := Vector3(s*u,h,z)
		var c := Vector3(s*u,.047,-z)
		var v := Vector3(s*u,h,-z*.278)
		tube(f,[a,c,v,b],.025,IRON)
		for i in 7:
			bar(f,a.lerp(b,i/7.),a.lerp(b,(i+1.)/7.),.041,VERMILION if i%2==0 else CHALK,8)
		for j in range(1,5):
			var t1 := j*.2
			bar(f,a.lerp(c,t1),b.lerp(v,t1),.006,CORD,4)
	for i in 11:
		var x := u*(2.*i/11.-1.)
		bar(f,Vector3(x,h,z),Vector3(x+2.*u/11.,h,z),.041,CHALK if i%2==0 else VERMILION,8)
	for j in 11:
		var y := .047+(h-.047)*j/10.
		var v := lerpf(-z,-z*.278,j*.1)
		tube(f,[Vector3(-u,y,z),Vector3(-u,y,v),Vector3(u,y,v),Vector3(u,y,z)],.024 if j==0 or j==10 else .006,IRON if j==0 or j==10 else CORD,4)
	for j in range(1,16):
		var x := u*(j*.125-1.)
		tube(f,[Vector3(x,.047,-z),Vector3(x,h,-z*.278),Vector3(x,h,z)],.006,CORD,4)

func hoop(f: Transform3D, w: float, d: float) -> void:
	# Galvanized 6500 post. Board height measured from the equipment sheet.
	var z := maxf(.257,maxf(w,d)*.5-.099)
	var width := clampf(minf(w,d),.938,1.745)
	var g := pos(f,0,0,0,PI*.5 if w>d else 0.)
	var y := 2.657
	var face := z-.571
	tube(g,[Vector3(0,-.224,-z),Vector3(0,2.278,-z),Vector3(0,2.451,-z+.113),
		Vector3(0,2.811,face-.071)],.077,ZINC,9)
	for s: float in [-1.,1.]:
		bar(g,Vector3(0,2.403,-z+.078),Vector3(.267*s,2.694,face-.051),.028,GALV)
		part(g,Vector3(.267*s,2.636,face-.047),.041,.507,.064,IRON,"enamel")
	part(g,Vector3(0,2.469,face),width,.767,.045,CHALK,"paint")
	for q: Vector2 in [Vector2(width-.067,.703),Vector2(.504,.343)]:
		for s: float in [-1.,1.]:
			part(g,Vector3(q.x*.5*s,2.85-q.y*.5,face+.024),.028,q.y,.007,VERMILION,"enamel")
			part(g,Vector3(0,2.836+s*q.y*.5,face+.024),q.x+.027,.028,.007,VERMILION,"enamel")
	part(g,Vector3(0,y-.089,face+.095),.142,.092,.127,VERMILION,"enamel")
	var center := Vector3(0,y,face+.347)
	ring(g*center,U,.226,.014,VERMILION,"enamel",16,6)
	for s: float in [-1.,1.]:
		for i in 9:
			var net := PackedVector3Array()
			for j in 4:
				var a := (i+s*.5*j)*TAU/9
				var r := .225-.029*j
				net.append(center+Vector3(r*cos(a),-.111*j,r*sin(a)))
			tube(g,net,.004,CORD,4)
