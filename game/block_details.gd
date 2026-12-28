extends "res://game/commercial.gd"
## Repeated components for the original central blocks. Instance groups are
## split into local tiles so most frames, pipes and railings stay culled.
const DIST := [98.,111.,258.,261.,108.,177.,157.,186.,174.,213.,199.]
const WHITE := Color("dedbd1")
const IRON := Color("434343")
const LIGHT := Color("b9bdbb")
const PUTTY := Color("aaa292")
var at := {}
var district

func start() -> void:
	materials(1972)
	district=preload("res://game/districts.gd").new(t)

func display() -> void:
	for id in at:
		var mesh := t.shape(item.bind(id))
		t.many(mesh,at[id],[],DIST[id],id not in [0,1,4,5,8])

func add(id: int,f: Transform3D) -> void:
	at.get_or_add(id,[]).append(f)

func shop(b: Dictionary,p: Vector3,out: Vector3) -> bool:
	if b.id==28943873 and out.dot(Basis(U,2.3846).z)>.95:return true
	for store in b.get("stores",[]):
		var spot := Vector3(store[1],p.y,store[2])
		var norm := Basis(U,store[3]).z
		if norm.dot(out)>.95 and spot.distance_to(p)<store[4]*.5+.936:return true
	return false

func room(f: Transform3D,w: float,h: float,tall:=false) -> void:
	var a := f.origin-f.basis.x*(w*.5)
	var b := a+f.basis.x*w
	var kind := .65 if tall else .31
	# Alpha stores window type in the window atlas material.
	var c := Color((dice.randi_range(0,8)+.5)/9.,dice.randf(),dice.randf(),kind)
	t.quad("rooms",a,b,b+U*h,a+U*h,c,Rect2(0,0,1,1))
	add(1 if tall else 0,f.scaled_local(Vector3(w/1.72,h/1.52,1.)))

func terrace(f: Transform3D,classic: bool) -> void:
	if classic:
		add(2,f)
		room(pos(f,-.62,.091,0),.757,2.447)
		room(pos(f,.46,.74,0),1.277,1.786,true)
	else:
		var enclosed := dice.randf()<.536
		var steel_ := dice.randf()<.29
		add(3 if not enclosed else (10 if steel_ else 9),f)
		room(pos(f,-.686,.069,.021),.896,2.365)
		room(pos(f,.55,.749,.021),1.423,1.615)
		if enclosed:
			for i in [0,1]:
				var p := pos(f,(i-.5)*1.293,1.03,1.029)
				var a := p.origin-f.basis.x*.635
				var b := a+f.basis.x*1.27
				var c := Color((dice.randi_range(0,8)+.5)/9.,dice.randf(),dice.randf())
				t.quad("rooms",a,b,b+U*1.585,a+U*1.585,c,Rect2(0,0,1,1))

func plumbing(f: Transform3D,w: float,h: float,classic: bool) -> void:
	if w<7.:return
	for s: int in [-1,1]:
		var x := (.725 if classic else .513)
		if s==1:x=w-x
		add(5,pos(f,x,.322,.24).scaled_local(Vector3(1.,h-.442,1.)))
	if classic and w>22. and dice.randf()<.473:
		rod(f*Vector3(.26,3.8,.229),f*Vector3(w-.23,3.8,.229),.04,Color("c9994e"),"enamel",7)
	if w>11.:
		var spacing := w/maxi(2,roundi(w/11.9))
		for j in range(1,roundi(w/spacing)):
			if dice.randf()>.55:continue
			var y := 2.45+(3.45 if classic else 2.95)*dice.randi_range(0,maxi(0,int(h/3.5)-1))
			add(4,pos(f,j*spacing,y,.23))

func stairwell(f: Transform3D,classic: bool) -> void:
	add(6 if classic else 7,f)
	t.add_deck(pos(f,0,0,.68),2.475,1.409,f.origin.y+.143)
	if not classic:t.small_lamp(f*Vector3(0,2.214,.913),.146)

func item(kind: int) -> void:
	var f := Transform3D.IDENTITY
	match kind:
		0,1:
			# Window trim stays 3D within walking distance. The material
			# carries a more distant version of the same mullions.
			for x in [-.842,.842,-.061]:
				part(f,Vector3(x,0,.032),.063,1.535,.086,WHITE,"enamel")
			part(f,Vector3(0,1.456,.029),1.745,.081,.099,WHITE,"enamel")
			if kind:part(f,Vector3(0,1.069,.026),1.708,.057,.091,WHITE,"enamel")
			part(f,Vector3(0,-.045,.077),1.815,.077,.29,WHITE,"enamel")
			part(f,Vector3(0,-.082,.222),1.812,.061,.031,LIGHT,"enamel")
		2:
			part(f,Vector3(0,-.103,.516),2.675,.168,1.289,WHITE,"stone")
			part(f,Vector3(0,-.151,.568),2.707,.064,1.316,PUTTY,"stone")
			for s: int in [-1,1]:
				var anchor:=pos(f,s*1.197,0,.543)
				for i in 5:part(anchor,Vector3(0,0,-.455+.246*i),.027,1.026,.028,IRON,"enamel")
				part(anchor,Vector3(0,1.011,.011),.095,.072,1.178,IRON,"enamel")
				part(anchor,Vector3(0,.202,0),.054,.043,1.134,IRON,"enamel")
				var brace:=anchor.translated_local(Vector3(-s*.237,-.892,-.495)).rotated_local(R,-.726)
				part(brace,Vector3.ZERO,.235,.172,1.026,WHITE,"stone")
			for j in 17:
				var x := (j-8)*.149
				part(f,Vector3(x,0,1.088),.027,1.,.026,IRON,"enamel")
				if j%2==1:part(f,Vector3(x,.411,1.071),.072,.176,.072,WHITE,"enamel")
			for y: float in [.175,.789,.996]:part(f,Vector3(0,y,1.086),2.477,.059,.068,IRON,"enamel")
		3:district.component(0)
		4:district.component(5)
		5:
			rod(Vector3.ZERO,U,.061,Color("848780"),"enamel",8,-1,false)
			for y in [.023,.34,.68,.973]:
				rod(U*y,U*(y+.0074),.072,Color("595f5f"),"enamel",7)
			rod(U*.017,U*.004+B*.138,.061,ZINC,"enamel",8)
		6:
			part(f,Vector3(0,.111,0),1.832,2.773,.164,SLATE,"wood")
			for s: int in [-1,1]:
				var leaf := pos(f,s*.416,.149,.124)
				part(leaf,Vector3.ZERO,.801,2.621,.072,COCOA,"wood")
				part(leaf,Vector3(0,.148,.061),.611,.741,.045,Color("865441"),"wood")
				part(leaf,Vector3(0,1.209,.038),.604,.876,.057,Color("3a4242"),"enamel")
				part(leaf,Vector3(0,1.213,.074),.036,.881,.057,COCOA,"wood")
				part(leaf,Vector3(-s*.296,.842,.113),.041,.371,.086,GOLD,"enamel")
			part(f,Vector3(-1.165,1.45,.49),.128,.261,.081,IRON,"enamel")
			part(f,Vector3(0,2.326,.165),1.658,.341,.035,Color("4c5556"),"enamel")
			for j in 4:part(f,Vector3((j-1.5)*.371,2.263,.188),.043,.522,.052,WOOD,"wood")
		7:
			district.component(2)
			part(f,Vector3(-.568,.47,.252),.166,.216,.038,IRON,"enamel")
			part(f,Vector3(-.446,1.761,.257),.254,.117,.037,WHITE,"enamel")
			part(f,Vector3(-1.041,.585,.081),.276,.516,.17,Color("5e665a"),"enamel")
			part(f,Vector3(-1.041,.838,.178),.212,.072,.054,SLATE,"enamel")
		9,10:
			var c := WHITE if kind==9 else Color("865b49")
			var panel := Color("c2bfb5") if kind==9 else Color("7c7163")
			part(f,Vector3(0,-.088,.538),2.762,.141,1.167,PUTTY,"stone")
			part(f,Vector3(0,.043,1.029),2.689,.949,.102,panel,"metal")
			for s: int in [-1,1]:
				part(f,Vector3(1.278*s,.033,.547),.084,.942,1.048,panel,"metal")
				part(f,Vector3(1.291*s,.999,.542),.055,1.638,1.033,Color("658091"),"steel")
				part(f,Vector3(1.318*s,.932,.521),.041,1.783,.071,c,"enamel")
				part(f,Vector3(1.321*s,2.164,.513),.052,.057,1.091,c,"enamel")
			for i in 5:part(f,Vector3((i-2)*.647,.96,1.071),.057,1.682,.076,c,"enamel")
			for y in [.965,2.164,2.536]:part(f,Vector3(0,y,1.077),2.689,.074,.074,c,"enamel")
			part(f,Vector3(0,2.623,.552),2.749,.072,1.241,Color("8f9692"),"metal")
