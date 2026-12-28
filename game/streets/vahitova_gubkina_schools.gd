extends "res://game/streets/vahitova_gubkina_bridge.gd"
## Front walls, gates and roof returns measured at the two schools and УКК.

const GU_IVY := Color("255c4b")
const GU_SPRUCE := Color("467962")
const GU_CREAM := Color("d8cfb0")
const GU_LIGHT := Color("e6e1d3")
const GU_BLUE := Color("257ba5")
const GU_TILE := Color("af5b3e")
const GU_STONE := Color("766456")
const GU_UKK := Color("c3baa5")

func _gu_wall(g: Transform3D,w: float,base: float,fh: float,floors: int,
		colour: Color,mat: String,layout: Array,spacing: float,win_w: float,win_h: float,
		kind := 3,style := "") -> void:
	var profile := _slot_plan(w,layout,spacing)
	for i in profile.size():
		var bay: Array = profile[i]
		var l: float = bay[0]
		var r: float = bay[1]
		var u: float = bay[2]
		var tag: String = bay[3]
		var width := minf(win_w,r-l-.468)
		for j in floors:
			var y := base+j*fh
			var h := minf(win_h,fh-.76)
			var sill := y+minf(.86,fh-h-.228)
			var tone := colour
			if style=="clinic" and i%4==2 and tag=="room" and width>.824:
				plane(g,l,r,y,y+.651,CLAY,"brickw")
				plane(g,l,r,y+fh-.549,y+fh,CLAY,"brickw")
				y+=.651
				opening(g,l,r,y,base+(j+1)*fh-.549,u,sill,width,h,tone,mat,0)
				continue
			if style=="school9" and absf(u-2.65)<5.35:
				tone=IVORY
			if tag=="blank" or (tag=="entry" and j==0) or width<.822:
				plane(g,l,r,y,y+fh,tone,mat)
				continue
			if style=="columns":
				plane(g,l,l+.275,y,y+fh,IVORY)
				opening(g,l+.275,r,y,y+fh,(l+r+.275)*.5,sill,
					minf(width,r-l-.514),h,tone,mat,kind)
			elif tag=="stair":
				opening(g,l,r,y,y+fh,u,y+.521,minf(1.34,width),fh-1.08,tone,mat,0)
			else:
				opening(g,l,r,y,y+fh,u,sill,width,h,tone,mat,kind)
			if style=="school9" or style=="nursery":
				part(g,Vector3(u,sill-.115,.03),width+.244,.121,.257,IVORY)
			if style=="nursery":
				part(g,Vector3(u,sill+h+.02,.02),width+.243,.139,.121,IVORY)

func _gu_wings(f: Transform3D,parts_: Array,h: float,c: Color) -> void:
	for a: Array in parts_:
		var frame := pos(f,a[0],0,a[1])
		if a[2]>a[3]:
			roof(frame,a[2],a[3],h,a[4],c)
		else:
			roof(pos(frame,0,0,0,PI*.5),a[3],a[2],h,a[4],c)

func _gu_fence_panel(key: String) -> void:
	var f := Transform3D.IDENTITY
	var school := key=="gu_green"
	var wire := key=="gu_wire"
	var low := key=="gu_lawn"
	var fill := IVORY if school else (PEWTER if wire else Color("423636"))
	var high := 1.438 if school else (1.55 if wire else (.782 if low else 1.623))
	var ground := .207
	var width := .082 if school else .063
	part(f,Vector3(-1.194,-.186,0),width,high+.236,width,fill,"enamel")
	if school:
		part(f,Vector3(0,ground,0),2.348,high-ground,.041,GU_IVY,"sov_folded")
	elif low:
		for x: float in [-1.17,1.17]:
			rod(Vector3(x,high-.018,0),Vector3(0,.28,0),.014,fill,"steel",6)
	else:
		var n := 17 if wire else 13
		for i in n:
			var x := lerpf(-1.188,1.188,(i+.5)/n)
			var h := high-ground if wire else high-ground+.103-.079*cos(x*3.1)
			var w := .012 if wire else .028
			part(f,Vector3(x,ground,0),w,h,w,fill,"enamel")
			if not wire and i%2==0:
				ball(Vector3(x,h+ground,.0),Vector3(.028,.062,.028),GU_TILE,"enamel",6)
	for y in [high-.033,ground]:
		var edge := .081 if school else .037
		part(f,Vector3(0,y,0),2.43,edge,edge,fill,"enamel")
	if wire:
		for j in 7:
			part(f,Vector3(0,ground+(j+1.)*.163,.012),2.352,.011,.014,fill,"steel")

func _prototype(key: String) -> void:
	if key in ["gu_green","gu_wire","gu_lawn","gu_iron"]:_gu_fence_panel(key)
	else:super._prototype(key)

func _gu_fence(f: Transform3D,a: Vector2,b: Vector2,style: String,piers := 0) -> void:
	var n := maxi(1,roundi(a.distance_to(b)/2.412))
	var last := ground_frame(f,a.x,a.y).origin
	for i in n+1:
		var p := a.lerp(b,float(i)/n)
		var point := ground_frame(f,p.x,p.y).origin
		if i:
			var x := last.direction_to(point)
			var z := x.cross(U).normalized()
			var tr := Transform3D(Basis(x,z.cross(x),z),(point+last)*.5)
			add_part(style,tr.scaled_local(Vector3(last.distance_to(point)/2.4,1.,1.)))
			t.rail(Town.v2(last),Town.v2(point),minf(last.y,point.y)-.45,
				maxf(last.y,point.y)+(.802 if style=="gu_lawn" else 1.79))
		if piers and (i%piers==0 or i==n):
			var q := Transform3D(f.basis,point)
			var c := Color("a96855") if style=="gu_green" else Color("9c6048")
			part(q,-U*.41,.438,2.218,.44,c,"brickw")
			part(q,U*1.791,.523,.104,.53,Color("d8ba97"),"stone")
			part(q,U*1.887,.392,.075,.392,Color("d5bd98"),"stone")
			obstacle(point,.267,6)
		last=point

func _gu_gate(f: Transform3D,centre: Vector2,w: float,c: Color) -> void:
	# Leave the opening clear. The paired leaves sit beside the path.
	for s: float in [-1.,1.]:
		var p := ground_frame(f,centre.x+s*w*.5,centre.y)
		part(p,-U*.19,.135,2.321,.152,c,"enamel")
		part(p,U*2.114,.176,.065,.201,c,"enamel")
		var leaf := pos(p,0,0,0,s*.457)
		var length_ := w*.46
		for y: float in [.21,1.84]:
			part(leaf,Vector3(s*length_*.5,y,0),length_,.086,.072,c,"enamel")
		for i in 12:
			part(leaf,Vector3(s*length_*i/11.,.23,0),.029,1.64,.027,c,"enamel")
		rod(leaf.origin+U*.222,leaf*Vector3(s*length_,1.89,0),.029,c,"steel",7)
		t.rail(Town.v2(p.origin),Town.v2(leaf*Vector3(s*length_,0,0)))

func _gu_walk_edge(f: Transform3D,a: Vector2,b: Vector2,c: Color) -> void:
	var count := maxi(1,ceili(a.distance_to(b)/1.15))
	var p := ground_frame(f,a.x,a.y).origin
	for i in count:
		var q := a.lerp(b,float(i+1)/count)
		var r := ground_frame(f,q.x,q.y).origin
		var axis := p.direction_to(r)
		var norm := axis.cross(U).normalized()
		var tr := Transform3D(Basis(axis,norm.cross(axis),norm),(p+r)*.5)
		part(tr,-U*.123,p.distance_to(r)-.009,.231,.137,c,"stone")
		p=r

func _gu_wall_plate(f: Transform3D,x: float,y: float,colour: Color) -> void:
	var g := pos(f,x,y,.098)
	part(g,Vector3.ZERO,.611,.396,.061,colour,"enamel")
	for j in 5:
		part(g,Vector3(0,.061+j*.055,.037),.394 if j!=2 else .261,.012,.014,GU_LIGHT,"enamel")

func _gu_school3(b: Dictionary) -> void:
	var f := block_frame(b)
	var p := outline(b)
	t.block(p)
	const BASE := .689
	const FH := 3.369
	const H := BASE+FH*3.
	var brick := Color("cfb58b")
	var cap := Color("4a7b67")
	for face: Array in elevations(p,b.y):
		var g: Transform3D = face[0]
		var w: float = face[1]
		var m := f.affine_inverse()*g.origin
		var side := _sh_side(f.basis.inverse()*g.basis.z)
		var layout := []
		var short := side>1
		var end_ := side==3 and m.x>35.
		var entrance := side==2 and m.x > -23.
		if end_:
			layout=[[-5.48,6.65,"blank"],[-.103,4.271,"entry"],[5.343,6.64,"blank"]]
		elif entrance:layout=[[-10.63-m.z,6.04,"entry"]]
		elif short and w<14.:layout=[[0.,w,"blank"]]
		watertable(g,w,BASE,GU_LIGHT)
		_gu_wall(g,w,BASE,FH,3,brick,"brickw",layout,3.257,1.534 if end_ else 2.236,1.91,0 if end_ else 3)
		part(g,Vector3(0,H-.224,.052),w+.094,.251,.161,GU_STONE,"brickw")
		part(g,Vector3(0,H-.047,.127),w+.163,.122,.267,GU_LIGHT,"stone")
		if end_:
			_gu_escape(g,-4.29,H)
			entry(pos(g,-.103,0,.051),3.12,GU_IVY,3,1.635,GRAPHITE,false,0.,false,1.314)
		if entrance:
			var x := -10.63-m.z
			entry(pos(g,x,.0,.117),5.41,cap,4,2.569,IVORY,true,.0,true,2.844)
			_gu_wall_plate(g,x+2.18,1.72,INDIGO)
			porch_marker(g,"ГУБКИНА","59",x-3.68,3.51)
		if w>16.:
			for s: float in [-1.,1.]:downpipe(g,s*(w*.5-.27),H)
	_gu_wings(f,[[-5.17,15.07,63.4,11.44,1.534],[-15.225,2.887,11.55,16.01,1.376],
		[7.93,-11.86,57.85,17.55,1.882]],H+.096,cap)
	for u: float in [-26.,-8.,16.]:
		part(f,Vector3(u,H,15.),1.082,2.23,.618,brick,"brickw")
		part(f,Vector3(u,H+2.216,15.),1.39,.103,.921,GU_STONE,"metal")
	_gu_bridge()

func _gu_escape(f: Transform3D,x: float,h: float) -> void:
	for s: float in [-1.,1.]:
		var u := x+s*.388
		part(f,Vector3(u,2.124,.398),.063,h-1.2,.056,GU_STONE,"steel")
		for j in 5:part(f,Vector3(u,2.298+j*1.911,.202),.054,.058,.441,GU_STONE,"steel")
	for j in floori((h-1.26)/.298):
		part(f,Vector3(x,2.159+j*.298,.398),.774,.028,.046,GU_STONE,"steel")
	for j in 5:
		var y := 4.12+j*1.497
		var line := []
		for i in 9:
			var a := PI*i/8.
			var p := f*Vector3(x+.44*cos(a),y,.367+.651*sin(a))
			line.append(p)
			if i in [2,4,6] and j<4:rod(p,p+U*1.5,.018,GU_STONE,"steel",5)
		pipe(line,.019,GU_STONE,"steel",5)

func _gu_school9(b: Dictionary) -> void:
	var f := block_frame(b)
	var p := outline(b)
	t.block(p)
	const BASE := .596
	const FH := 3.568
	const H := BASE+2*FH
	for face: Array in elevations(p,b.y):
		var g: Transform3D = face[0]
		var w: float = face[1]
		var m := f.affine_inverse()*g.origin
		var side := _sh_side(f.basis.inverse()*g.basis.z)
		var entrance := side==0 and w>31.
		var layout := []
		if entrance:layout=[[2.66-m.x,3.681,"entry"]]
		elif side==3 and m.z>=0.:layout=[[0.,w,"blank"]]
		watertable(g,w,BASE,GU_IVY)
		_gu_wall(g,w,BASE,FH,2,GU_LIGHT,"plaster",layout,3.209,1.795,2.044,3,"school9" if entrance else "")
		cornice(g,w,H,IVORY,false)
		if entrance:
			var door := pos(g,2.66-m.x,0,.067)
			pediment(pos(door,0,H,.311),9.74,2.261,5.948,IVORY,GU_SPRUCE)
			flight(door,6.41,2.169,4,.151,CONCRETE,false)
			doors(pos(door,0,.604,.097),3.56,2.541,4,IVORY,.589,2.081)
			for s: float in [-1.,1.]:
				var column := pos(door,s*2.439,.601,2.023)
				part(column,Vector3.ZERO,.171,2.619,.174,IVORY,"enamel")
				part(column,Vector3(0,.0,0),.294,.126,.31,CONCRETE,"stone")
				obstacle(column.origin,.117,6)
			pediment(pos(door,0,3.212,2.71),6.16,1.055,2.92,IVORY,GU_IVY)
			_gu_wall_plate(door,-3.36,1.98,BLUE)
			porch_marker(g,"ШКОЛЬНАЯ","8",-13.01,2.983)
			entry_light(door,0,3.091,.81)
		if w>9.:
			for s: float in [-1.,1.]:downpipe(g,s*(w*.5-.238),H)
	_gu_wings(f,[[.0,5.65,34.14,13.07,2.188],[-11.55,-4.51,11.02,15.39,1.453],
		[11.57,-3.74,10.96,14.,1.353]],H+.076,GU_SPRUCE)
	var gym := pos(f,32.586,0,6.89)
	rect(gym,31.12,13.72)
	var peach := Color("cd9d85")
	for side in [0,1,3]:
		var g := frame_at(gym,31.12,13.72,side)
		var w := 31.12 if side<2 else 13.72
		watertable(g,w,.655,GU_IVY)
		var layout := [[-11.83,7.23,"blank"]] if side==0 else []
		_gu_wall(g,w,.655,3.145,2,peach,"plaster",layout,3.021,1.61,1.736,3)
		cornice(g,w,6.95,IVORY,false)
		if side==0:
			var rise := pos(g,-5.7,.0,.592)
			part(rise,Vector3(.0,0,-.372),5.593,8.231,.773,GU_LIGHT)
			for j in 3:window(pos(rise,(j-1.)*1.291,6.145,.052),1.201,1.453,2,1.158,IVORY)
			window(pos(rise,0,1.14,.051),2.77,1.873,3,1.366,IVORY)
			roof(pos(rise,0,0,-1.89),5.78,4.14,8.309,.664,GU_IVY)
			rect(pos(rise,0,0,-.278),5.6,.62)
	roof(gym,31.226,13.7,7.02,1.751,GU_IVY)
	_gu_fence(f,Vector2(-30.8,27.283),Vector2(.336,27.31),"gu_green",6)
	_gu_fence(f,Vector2(5.064,27.31),Vector2(53.3,27.46),"gu_green",6)
	_gu_gate(f,Vector2(2.7,27.323),4.521,IVORY)
	_gu_fence(f,Vector2(53.3,27.46),Vector2(54.12,-4.3),"gu_wire")
	_gu_walk_edge(f,Vector2(-5.79,16.),Vector2(-5.79,25.44),GU_LIGHT)
	_gu_walk_edge(f,Vector2(10.73,16.),Vector2(10.73,25.44),GU_LIGHT)
	for u: float in [-18.2,-14.5,15.,18.1,28.]:
		plant(f,u,23.71,1.67,.66)
