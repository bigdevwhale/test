extends "res://game/civic.gd"
## Храбрая белка. The three routes share trees with the forest renderer.
const RUSSET := Color("bd6733")
const BLUE := Color("225891")
const GREEN := Color("688338")
const CREAM := Color("e6c594")
const YELLOW := Color("efbb35")
const RED := Color("ad3d2c")
const ORANGE := Color("d6692d")
const ROPE := Color("cda170")
const CABLE := Color("34332d")
const BOARD := Color("ac6e43")

func build() -> void:
	var landings := []
	for level in 3:
		var course: Array = t.d.park.courses[level]
		var prev := Vector3.ZERO
		for i in course.size():
			var p := t.gy(course[i][0],course[i][1])
			var h: float = [1.32,3.35,5.08][level]+sin(i*1.71)*.135
			var tr := Transform3D(Basis(U,i*.7736),p+U*h)
			landings.append(tr)
			if not level: rect(tr,1.66,1.66)
			if i:
				span(prev,tr.origin,(i+2*level)%7,level)
			if i==0 or i==course.size()-1:
				var aim := Vector3(295,0,-218)-p
				ladder(Transform3D(Basis(U,atan2(aim.x,aim.z)),p),h,level)
			prev = tr.origin
	t.many(t.shape(platform),landings,[],156.)
	entrance()
	preload("res://game/streets/rope_rental.gd").new(t,131).build()
	# The through path passes west of the main ticket gate.
	fence(Vector2(293.24,-203),Vector2(289.61,-203))
	fence(Vector2(286.89,-203),Vector2(274.7,-203))
	fence(Vector2(296.76,-203),Vector2(326,-203))
	# Orange pennant ropes mark the children's course.
	for pair in [[Vector2(274.7,-203),Vector2(269,-212)],[Vector2(269,-212),Vector2(268,-248)],[Vector2(326,-203),Vector2(326,-249)]]:
		var a: Vector2 = pair[0]
		var b: Vector2 = pair[1]
		var last := t.gy(a.x,a.y)+U*.84
		var intervals := maxi(2,roundi(a.distance_to(b)/3.96))
		for i in intervals+1:
			var p := a.lerp(b,i/float(intervals))
			var w := t.gy(p.x,p.y)
			rod(w-U*.19,w+U*.89,.052,WOOD,"post")
			if i:
				rod(last,w+U*.84,.014,ORANGE,"paint",5)
				for k in 6:
					var v := last.lerp(w+U*.84,(k+.5)/6.)
					var axis := last.direction_to(w+U*.84)*.277
					var c := ORANGE if k%2 else RUSSET
					var uv := Rect2(0,0,.554,.286)
					t.quad("paint",v-axis*.03-U*.286,v+axis*.03-U*.286,v+axis,v-axis,c,uv)
					t.quad("paint",v+axis*.03-U*.286,v-axis*.03-U*.286,v-axis,v+axis,c,uv)
			last = w+U*.84
		t.rail(a,b)

func platform() -> void:
	var f := Transform3D.IDENTITY
	for s: int in [-1,1]:
		for i in 4:
			part(f,Vector3(0,-.077,s*(.291+i*.163)),1.722,.067,.157,BOARD if i%2 else RUSSET,"wood")
		for i in 3:
			part(f,Vector3(s*.53,-.077,(i-1)*.142),.666,.067,.137,HONEY,"wood")
		part(f,Vector3(s*.311,-.235,0),.142,.158,1.878,WOOD,"post")
		for side: int in [-1,1]:
			rod(Vector3(s*.31,-.517,side*.138),Vector3(s*.31,-.172,side*.781),.054,WOOD,"post",7)
		# Adjustable cable collar with timber pads to protect the trunk.
		for i in 6:
			var tr := f.rotated_local(U,(i*2+s*.5)*PI/6.)
			part(tr,Vector3(0,1.31,.182),.081,.661,.075,WOOD,"post")
	for y in [1.46,1.78]:ring(U*y,U,.212,.025,CABLE,"enamel",12,5)

func ladder(f: Transform3D,h: float,level: int) -> void:
	var depth := h*.44+.66
	var a := f*Vector3(0,h,.778)
	var end := f*Vector3(0,0,depth)
	var b := t.gy(end.x,end.z)-U*.107
	var step_count := ceili((a.y-b.y)/.314)
	var v := f.basis.x
	for side: int in [-1,1]:
		var d := v*.385*side
		rod(a+d,b+d,.053,WOOD,"post",7)
		rod(a+d+U*1.683,b+d+U*.922,.013,[GREEN,BLUE,RED][level],"paint",6)
		rod(b+d,b+d+U*.922,.034,WOOD,"post",6)
	for i in step_count:
		var p := a.lerp(b,(i+.33)/step_count)
		rod(p-v*.422,p+v*.422,.037,BOARD,"wood",8)
	rect(f.translated_local(B*(.68+depth)*.5),.78,depth-.68)

func strand(a: Vector3,b: Vector3,col: Color,sag := .114,r := .013) -> void:
	var p := PackedVector3Array()
	for i in 9:p.append(a.lerp(b,i/8.)-U*sag*(sin(PI*i/8.)))
	pipe(p,r,col,"paint",5)

func span(start: Vector3,end: Vector3,kind: int,level: int) -> void:
	var along := start.direction_to(end)
	var v := U.cross(along).normalized()
	var a := start+along*.761
	var b := end-along*.761
	var dist := a.distance_to(b)
	var safe: Color = [GREEN,BLUE,RED][level]
	strand(start+U*1.79,end+U*1.79,CABLE,.043,.014)
	for side: int in [-1,1]:
		var dx := v*.368*side
		strand(a+dx,b+dx,CABLE,.159)
		strand(start+U*1.48+dx*.38,end+U*1.48+dx*.38,safe,.066)
		if kind==0 or kind==5:
			for i in 4:
				var off := dx+U*(.226+i*.281)
				strand(a+off,b+off,[YELLOW,RED,BLUE,ROPE][i],.11)
	if not level:t.rail(Town.v2(a),Town.v2(b))
	if kind==6:
		# Concentric strands and radial ropes form the spider web.
		var hub := (a+b)*.5+U*.682
		for i in 12:
			var angle := TAU*i/12
			var tip := hub+along*dist*.5*cos(angle)+U*.724*sin(angle)
			rod(hub,tip,.017,BLUE,"paint",5,-1,false)
		for j in 3:
			var web := PackedVector3Array()
			for i in 13:
				var angle := TAU*i/12
				web.append(hub+(along*dist*.5*cos(angle)+U*.724*sin(angle))*(j+1)/3.)
			pipe(web,.017,YELLOW,"paint",5)
		return
	var count := maxi(5,roundi(dist/[.294,.529,.737,.454,.724,.253][kind]))
	for i in count:
		var f := (i+.5)/count
		var point := a.lerp(b,f)-U*.163*sin(f*PI)
		var bar := Transform3D(Basis(v,along.cross(v),along),point)
		var col: Color = [YELLOW,ORANGE,RED,BLUE][i%4]
		var side := 1 if i%2 else -1
		match kind:
			2:
				ring(point+U*.317,v,.309,.072,CABLE,"paint",12,6)
				rod(point+U*.623,point+U*1.594,.016,ROPE,"paint",6)
			3:
				rod(point-v*.401,point+v*.401,.075,HONEY,"wood",7)
			4:
				var o := point+v*side*.229
				rod(o-U*.111,o+U*.052,.176,BOARD,"wood",9)
				rod(o,o+U*1.594,.019,ROPE,"paint",6)
			_:
				part(bar,Vector3(0,-.055,0),.878,.063,.193,BOARD if i%2 else RUSSET,"wood")
		if kind in [0,1,3,5]:
			for s: int in [-1,1]:
				var base := point+v*.368*s
				var high := start.lerp(end,f)+v*.14*s+U*(1.46-.06*sin(f*PI))
				rod(base,high,.015,col if kind!=5 else YELLOW,"paint",5,-1,false)
				if kind==0 and i%2==0:
					rod(base,high+along*.292,.011,ROPE,"paint",5,-1,false)
				if kind==5 and i%5==1:
					ring(point+U*.58,along,.584,.038,GREEN,"enamel",14,5)

func fence(a: Vector2,b: Vector2) -> void:
	var count := ceili(a.distance_to(b)/.208)
	var last := t.gy(a.x,a.y)
	for i in count+1:
		var p := a.lerp(b,i/float(count))
		var f := Transform3D(Basis.IDENTITY,t.gy(p.x,p.y))
		var h := 1.65+.058*cos(i*1.63)
		part(f,-U*.167,.135,h,.088,BOARD if i%3 else WOOD,"post")
		if i%10==0 or i==count:
			for y in [.321,1.213]:
				if i:rod(last+U*y-B*.056,f.origin+U*y-B*.056,.054,WOOD,"post",5)
			last=f.origin
			part(f,-U*.197,.149,1.813,.154,RUSSET,"post")
	t.rail(a,b)

func entrance() -> void:
	var f := Transform3D(Basis.IDENTITY,t.gy(295,-203))
	# Approach parapets stop short of the secondary opening and the path.
	for s: int in [-1,1]:
		var edge := PackedVector2Array([Vector2(295.+s*1.865,-202.96),
			Vector2(295.+s*2.087,-201.996),Vector2(295.+s*2.459,-201.329),
			Vector2(295.+s*2.876,-200.974),Vector2(295.+s*3.641,-200.782)])
		for i in edge.size()-1:
			var a := t.gy(edge[i].x,edge[i].y)
			var b := t.gy(edge[i+1].x,edge[i+1].y)
			var axis := b-a
			var curb := Transform3D(Basis(U,atan2(-axis.z,axis.x)),a.lerp(b,.5))
			curb=curb.rotated_local(B,asin(axis.normalized().y))
			part(curb,-U*.376,axis.length()+.123,.976,.312,Color("858989"),"stone")
			part(curb,U*.599,axis.length()+.117,.067,.346,Color("9b9e99"),"stone")
			t.rail(edge[i],edge[i+1])
	for s: int in [-1,1]:
		var x := 1.76*s
		rod(f*Vector3(x,-.3,0),f*Vector3(x,2.973,0),.103,BOARD,"post",10)
		var leaf := f.translated_local(R*x).rotated_local(U,s*1.811)
		for k in 8:
			part(leaf,Vector3(-(k+.5)*.212*s,.036,0),.136,1.691,.081,RUSSET,"post")
		for y in [.227,1.31]:
			part(leaf,Vector3(-.84*s,y,.077),1.71,.118,.074,WOOD,"wood")
		for z in [-.166,1.14]:
			rod(leaf*Vector3(0,1.395-z,.075),leaf*Vector3(-1.65*s,.368+z,.075),.051,WOOD,"post",5)
		t.rail(Town.v2(leaf.origin),Town.v2(leaf*Vector3(-1.67*s,0,0)))
	for j in 3:
		part(f,Vector3(0,2.547+j*.172,.093),4.724,.164,.186,Color("614232"),"wood")
	# The high board beside the gate rises above the plank fence.
	var screen:=f.translated_local(Vector3(2.238,0.,-.581))
	for i in 12:
		part(screen,Vector3((i-5.5)*.136,.0,.0),.132,4.407,.059,
			Color("674833").darkened((i%3)*.035),"post")
	for y in [.503,2.441,4.253]:
		part(screen,Vector3(.0,y,-.079),1.622,.117,.119,WOOD,"wood")
	t.rail(Town.v2(screen*Vector3(-.793,.0,.0)),Town.v2(screen*Vector3(.793,.0,.0)))
	letters("ХРАБРАЯ   БЕЛКА",f.translated_local(Vector3(0,2.796,.259)),3.428,.317,Color("ffb473"),.09)
	var info := f.translated_local(R*-3.89+B*.229)
	for i in 12:part(info,Vector3(0,.27+i*.155,0),2.21,.137,.071,BOARD,"wood")
	part(info,Vector3(0,.55,.06),1.72,1.245,.04,CREAM)
	letters("ТРАССЫ",info.translated_local(Vector3(0,1.636,.1)),1.24,.16,DARK,.01)
	for i in 3:
		var tr := info.translated_local(Vector3(-.71,1.365-i*.319,.103))
		rod(tr.origin,tr.origin+B*.01,.092,[GREEN,BLUE,RED][i],"paint",14)
		letters(["ДЕТСКАЯ","СРЕДНЯЯ","СЛОЖНАЯ"][i],tr.translated_local(R*.85),1.075,.114,DARK,.009)
	t.lamp_pos.append(f.origin+U*2.7+B*1.76)
