extends "res://game/civic.gd"
## Woodland terraces, the writer's monument and the lodge above the promenade.
const BASALT := Color("393733")
const FRAME := Color("44312a")
const CEDAR := Color("845a3b")
const TRIM := Color("cda97a")
const LEAF := Color("6d823a")
const SLATE := Color("474444")

func build() -> void:
	var wall := ShaderMaterial.new()
	wall.shader = preload("res://game/sh/cutstone.gdshader")
	wall.set_shader_parameter("diffuse",preload("res://tex/concrete_wall_006_d.jpg"))
	wall.set_shader_parameter("bump",preload("res://tex/concrete_wall_006_n.jpg"))
	t.mats.cutstone = wall
	for painted in [false,true]:
		var stone:=ShaderMaterial.new()
		stone.shader=preload("res://game/sh/boulder_wall.gdshader")
		stone.set_shader_parameter("diffuse",preload("res://tex/concrete_wall_006_d.jpg"))
		stone.set_shader_parameter("bump",preload("res://tex/concrete_wall_006_n.jpg"))
		stone.set_shader_parameter("painted",painted)
		t.world.feed(stone)
		t.mats["dressed" if painted else "fieldstone"]=stone
	var course:=ShaderMaterial.new()
	course.shader=preload("res://game/sh/coursed_wall.gdshader")
	course.set_shader_parameter("diffuse",preload("res://tex/concrete_wall_006_d.jpg"))
	course.set_shader_parameter("bump",preload("res://tex/concrete_wall_006_n.jpg"))
	t.mats.coursed=course
	# Large split slabs set on edge, under a cast coping.
	var split:ShaderMaterial=t.mats.fieldstone.duplicate()
	split.set_shader_parameter("pieces",Vector2(3.37,1.93))
	split.set_shader_parameter("relief",.031)
	t.world.feed(split)
	t.mats.splitstone=split
	for run in t.d.park.walls: retaining(run)
	var pond: Dictionary=t.d.park.pond
	t.d.lamps.append_array(pond.lamps)
	for i in pond.walls.size():
		var color:=Color("abaabb") if i==2 else Color("c2ac98") if i==3 else Color("8b9089") if i in [7,8] else Color("d6d2c7")
		retaining(pond.walls[i],color,"dressed" if i==2 else "fieldstone" if i==3 else "splitstone" if i in [7,8] else "coursed")
	preload("res://game/forest_pond.gd").new(t,174).build(pond)
	var lamps := []
	var forked := []
	var bins := []
	var other := []
	for lamp in t.d.lamps:
		var x: float = lamp[0]
		var z: float = lamp[1]
		if not lamp[3] and x > -460 and x < 422 and z < -8 and z > -325:
			var tr := Transform3D(Basis(U,lamp[2]),t.gy(x,z))
			if x>44 and x<117 and z<-258:
				forked.append(tr)
				obstacle(tr.origin,.159,7)
				var light:=tr*Vector3(.317,3.443,.197)
				t.lamp_pos.append(light)
				t.lamp_tones[light]=Color("ffe5bf")
			else:
				lamps.append(tr)
				obstacle(tr.origin,.073,6)
				var light:=tr*Vector3(-.468,4.14,.0)
				var led:=x>198. and x<335. and z< -117. and z> -258.
				t.small_lamp(light,1.486 if led else .957)
				t.lamp_tones[light]=Color("e9f8ff") if led else Color("ffddb8")
		else:other.append(lamp)
	t.d.lamps=other
	t.many(t.shape(lantern),lamps,[],338)
	t.many(t.shape(divided_lantern),forked,[],201)
	for seat in t.d.benches:
		if seat.get("custom",false):continue
		if seat.x < -445 or seat.x > 371 or seat.z > -22 or seat.z < -310: continue
		var p := Vector2(seat.x,seat.z)+Vector2(seat.dz,-seat.dx)*1.581
		if t.world.on(p.x,p.y).g>.33 or t.push(p).distance_to(p)>.01:continue
		var f := Transform3D(Basis(U,atan2(seat.dx,seat.dz)),t.gy(p.x,p.y))
		bins.append(f)
		rect(f,.45,.45)
	t.many(t.shape(bin_mesh),bins,[],129)
	statue()

	trail_sign(261.44,-99.03,-.74,["ПАМЯТНИК ГОРЬКОМУ","ВЕРХНИЙ ПРУД"],[-1,1])
	trail_sign(234.38,-145.39,.015,["КОЛЕСО ОБОЗРЕНИЯ","БЕЛАЯ РОТОНДА","ПАМЯТНИК ГОРЬКОМУ"],[-1,1,1])
	trail_sign(286.83,-164.37,.23,["ХРАБРАЯ БЕЛКА","МОЗАИКА"],[-1,1])

func retaining(row:Array,col:=MARBLE,stone:="cutstone") -> void:
	var u := .0
	var last := []
	var last_p := Vector2.ZERO
	var lid:=[]
	for i in row.size():
		var v: Array = row[i]
		var a: Array = row[maxi(i-1,0)]
		var b: Array = row[mini(row.size()-1,i+1)]
		var p := Vector2(v[0],v[1])
		var across := Vector3(a[1]-b[1],0,b[0]-a[0]).normalized()
		var end := mini(i,row.size()-1-i)
		var center := t.gy(p.x,p.y)
		if not stone in ["cutstone","coursed"]:
			var offset:float=1.19 if stone=="fieldstone" else 1.07
			center.y=minf(center.y,t.world.ground(center.x+across.x*offset,center.z+across.z*offset)+.084)
		var top := center+U*(float(v[2])*(.66 if end==0 else .87 if end==1 else 1.))
		var low := center-U*(maxf(.634,1.526-float(v[2])) if not stone in ["cutstone","coursed"] else 1.052)
		var q: Array[Vector3]=[low-across*.165,low+across*.165,top+across*.165,top-across*.165]
		if i==0:
			t.quad(stone,q[0],q[1],q[2],q[3],col,Rect2(0,0,.33,1.526))
		else:
			var h := last_p.distance_to(p)
			t.quad(stone,q[0],last[0],last[3],q[3],col,Rect2(-u-h,0,h,1.526))
			t.quad(stone,last[1],q[1],q[2],last[2],col,Rect2(u,0,h,1.526))
			t.quad(stone,last[2],q[2],q[3],last[3],CHALK,Rect2(u,0,h,.33))
			t.rail(last_p,p)
			u+=h
		if i==row.size()-1:
			t.quad(stone,q[1],q[0],q[3],q[2],col,Rect2(0,0,.33,1.526))
		if stone=="splitstone":
			# Cast coping with a small overhang and a ragged lower edge.
			var e:=[top-across*.211-U*.031,top+across*.217-U*.036,top+across*.209+U*.051,top-across*.206+U*.047]
			var cement:=Color("8f8d86")
			if i==0:t.quad("stone",e[0],e[1],e[2],e[3],cement,Rect2(0,0,.42,.08))
			else:
				var d:float=lid[0].distance_to(e[0])
				t.quad("stone",e[0],lid[0],lid[3],e[3],cement,Rect2(u,0,d,.08))
				t.quad("stone",lid[1],e[1],e[2],lid[2],cement,Rect2(u,0,d,.08))
				t.quad("stone",lid[2],e[2],e[3],lid[3],cement,Rect2(u,0,d,.42))
				t.quad("stone",e[1],lid[1],lid[0],e[0],cement.darkened(.3),Rect2(u,0,d,.42))
			if i==row.size()-1:t.quad("stone",e[1],e[0],e[3],e[2],cement,Rect2(0,0,.42,.08))
			lid=e
		last=q
		last_p=p

func divided_lantern() -> void:
	var tr:=Transform3D.IDENTITY
	part(tr,Vector3(0,-.116,0),.442,.151,.277,DARK,"steel")
	for s:int in [-1,1]:
		var stem:=PackedVector3Array()
		for j in 17:
			var u:=j*.0625
			stem.append(Vector3(s*(.087+.475*pow(u,3.8)),3.926*u,.0))
		pipe(stem,.046,DARK,"enamel",9)
		rod(stem[0],stem[0]+U*.219,.089,DARK,"steel",10,.06)
		rod(stem[16],stem[16]+U*.024,.049,DARK,"steel",9)
		for j in (2 if s>0 else 1):
			var p:=stem[14-2*j]
			var dir:=Vector3(.687*s,-.464,.311*(-1 if j else 1)).normalized()
			rod(p,p+dir*.127,.033,DARK,"steel")
			rod(p+dir*.113,p+dir*.274,.081,DARK,"steel",11,.133)
			rod(p+dir*.26,p+dir*.31,.134,ALUMINIUM,"enamel",11)
			rod(p+dir*.311,p+dir*.323,.116,CHALK,"led",11)
const ALUMINIUM:=Color("d4d7cf")

func lantern() -> void:
	var tr := Transform3D.IDENTITY
	part(tr,-U*.169,.155,.454,.17,DARK,"enamel")
	part(tr,U*.219,.084,3.758,.095,METAL,"enamel")
	var arm := tr.translated_local(U*3.974).rotated_local(B,-.56)
	part(arm,Vector3(-.38,-.045,0),.88,.085,.109,METAL,"enamel")
	part(arm,Vector3(-.524,-.067,0),.442,.035,.092,Color("eff6ff"),"led")
	for e in 3:
		part(arm,Vector3(-.367-.129*e,-.071,.0),.112,.022,.097,Color("d4dfe3"),"led")
	part(arm,Vector3(-.718,-.088,0),.114,.061,.14,METAL,"enamel")

func bin_mesh() -> void:
	var f := Transform3D.IDENTITY
	part(f,-U*.114,.38,.28,.38,DARK,"enamel")
	part(f,U*.17,.376,.43,.376,DARK,"paint")
	for i in 4:
		var q := f.rotated_local(U,i*PI*.5)
		part(q,Vector3(0,.728,.211),.447,.05,.058,DARK,"enamel")
		part(q,Vector3(0,.102,.211),.447,.053,.058,DARK,"enamel")
		for j in 6:
			part(q,Vector3((j-2.5)*.074,.133,.207),.045,.621,.041,METAL,"enamel")

func trail_sign(x:float,z:float,dir:float,names:Array,sides:Array) -> void:
	var f := Transform3D(Basis(U,dir),t.gy(x,z))
	part(f,-U*.26,.094,3.457,.114,DARK,"enamel")
	for i in names.size():
		var s: int=sides[i]
		var p := f.translated_local(Vector3(.284*s,2.896-i*.379,.081))
		part(p,-U*.166,2.005,.331,.065,Color("3b543b"),"enamel")
		part(p.translated_local(R*s*1.002).rotated_local(B,PI*.25),-U*.116,.232,.232,.062,Color("3b543b"),"enamel")
		letters(names[i],p.translated_local(B*.046),1.793,.141,CHALK,.012)
	obstacle(f.origin,.088)

func statue() -> void:
	var mark: Array=t.d.park.pond.statue
	var frame := Transform3D(Basis(U,.786),t.gy(mark[0],mark[1]))
	preload("res://game/streets/park_writer.gd").new(t,236).build(frame)
