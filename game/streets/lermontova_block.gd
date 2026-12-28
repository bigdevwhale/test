extends "res://game/streets/chaikovskogo_station.gd"
## Lermontova between Krupskoy and Shashina: five two-storey houses under
## blue roofs, no. 50, the shop at no. 52 and the kiosk no. 42A.
## Panoramas of May 2025 and June 2026. Walls away from the street and the
## entrances of nos. 37-45 are an estimate.

const ROOF_BLUE := Color("3557b8")
const FLUE_BLUE := Color("2c49ad")
const EAVE := 6.35
# Wall, accent, plinth, then windows of the street front [offset, width] and
# balconies [offset, width, sheet colour or "" for an open one].
const LOW := {
	"lm45": ["dfe3e2","bccdd6","a08f84",[[-12.4,1.4],[-8.7,1.3],[-5.2,1.35],[-1.7,1.5],[2.1,1.5],[5.8,1.2],[9.3,1.3],[12.8,1.7]],[]],
	"lm43": ["d8bd9b","c4815f","d9d5ca",[[-12.5,1.3],[-8.7,1.1],[-5.3,1.15],[-1.95,1.6],[1.95,1.6],[5.3,1.1],[8.6,1.1],[12.3,1.3]],[]],
	"lm41": ["d9c98a","bfcdd4","cfc4a4",[[-12.2,1.7],[-7.9,1.2],[-4.2,1.2],[-.9,1.15],[2.9,1.7],[6.2,1.2],[9.5,1.1],[12.9,1.05]],[]],
	"lm39": ["dccfc7","cbb0a4","a9836f",[[-10.7,1.2],[-7.7,1.1],[-1.4,1.1],[1.4,1.1],[7.9,1.1],[10.9,1.2]],
		[[-13.9,2.9,""],[-4.7,2.9,"3a62b8"],[4.8,2.9,""],[13.9,2.9,"2f55c0"]]],
	"lm37": ["dcd0c9","c9aca0","a77f6d",[[-10.4,1.1],[-7.4,1.05],[-1.5,1.2],[1.3,1.2],[7.4,1.05],[10.4,1.1]],
		[[-14.,2.9,"3a62b8"],[-4.6,2.9,""],[4.6,3.1,""],[14.,2.9,"3a62b8"]]],
}
# Yard entrances by the house cards of the map service, positive to the east.
const LOW_DOORS := {"lm45":[-4.9,10.2],"lm43":[-7.9,7.2],"lm41":[-6.9,8.8],"lm39":[-8.2,8.],"lm37":[-9.1,11.1]}
var shrubs := [[],[]]

func _shrub(p: Vector3,high: float) -> void:
	# Dense bush with leaves down to the grass, about 2.4 m per unit of size.
	for i in 9:
		var level := i/3
		var reach: float = [.55,.5,.2][level]*high
		var out := Basis(U,i*TAU/3.+level*.9).x*reach
		var place := Transform3D(Basis(U,wear.randf()*TAU),p+out+U*(level*.75*high-.12))
		var size: float = high*[1.,.95,.75][level]
		shrubs[i%2].append(place.scaled_local(Vector3(1.2,1.3,1.2)*size))
	obstacle(p,.4*high,6)

func bushes(crowns: Array,reach: float,tint := Color(1.12,1.12,.74)) -> void:
	# The shoots of the shared bush in the fresh green of the panoramas. From
	# 38 m on every second trio of shoots is enough.
	for k in 2:
		if crowns[k].is_empty():continue
		var full: ArrayMesh = t.hedge.sprays[k].duplicate()
		var paint: ShaderMaterial = full.surface_get_material(0).duplicate()
		paint.set_shader_parameter("tint",tint)
		full.surface_set_material(0,paint)
		var a := full.surface_get_arrays(0)
		var all: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var kept := PackedInt32Array()
		for i in range(0,all.size(),48):kept.append_array(all.slice(i,i+24))
		a[Mesh.ARRAY_INDEX] = kept
		var thin := ArrayMesh.new()
		thin.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		thin.surface_set_material(0,paint)
		for far in 2:
			var from := t.get_child_count()
			t.many(thin if far==1 else full,crowns[k],[],reach if far==1 else 38.)
			if far==0:continue
			for i in range(from,t.get_child_count()):(t.get_child(i) as GeometryInstance3D).visibility_range_begin = 38.

func finish() -> void:
	super.finish()
	if not shrubs[0].is_empty():
		bushes(shrubs,170.)

func western(_b: Dictionary,_f: Transform3D) -> bool:
	return false

func trodden(_points: Array,_width: float) -> void:
	pass

func lermontova(b: Dictionary) -> bool:
	var key: String = b.cg
	if not key.begins_with("lm"):return false
	dice.seed = int(b.id)
	wear.seed = int(b.id)^2025
	var f := street_frame(b)
	if western(b,f):return true
	footprint(b,f)
	var w: float = b.cg_frame[2]
	var d: float = b.cg_frame[3]
	match key:
		"lm50":_slab_50(f,w,d)
		"lm52":_shop_52(f,w,d)
		"lm42a":_kiosk_42a(f,w,d)
		_:_two_storeys(f,w,d,key)
	return true

func _flue(f: Transform3D,x: float,z: float,w: float,d: float,top: float) -> void:
	# Vent shaft in blue sheet with a row of slots under the lid.
	part(f,Vector3(x,EAVE+.2,z),w,top-EAVE-.2,d,FLUE_BLUE,"metal")
	part(f,Vector3(x,top-.06,z),w+.1,.09,d+.1,ROOF_BLUE.lightened(.12),"enamel")
	for s: float in [-1.,1.]:
		for i in maxi(2,roundi(w/.24)):
			var n := maxi(2,roundi(w/.24))
			part(f,Vector3(x+((i+.5)/n-.5)*w*.86,top-.42,z+s*(d*.5+.004)),.1,.2,.02,SMOKE)
		for i in maxi(2,roundi(d/.24)):
			var n := maxi(2,roundi(d/.24))
			part(f,Vector3(x+s*(w*.5+.004),top-.42,z+((i+.5)/n-.5)*d*.86),.02,.2,.1,SMOKE)

func _low_wall(e: Transform3D,w: float,c: Color,plan: Array) -> void:
	# Both storeys, windows above each other. plan: [offset, width, kind],
	# kind 1 leaves the ground floor for a door.
	plan.sort_custom(func(a: Array,b: Array) -> bool:return a[0]<b[0])
	var x := -w*.5
	for i in plan.size():
		var u: float = plan[i][0]
		var end_: float = w*.5 if i==plan.size()-1 else (u+float(plan[i+1][0]))*.5
		var ww: float = plan[i][1]
		for j in 2:
			var low := j*3.15
			var top := 3.15 if j==0 else EAVE
			if plan[i][2]==1:
				if j==0:plane(e,x,end_,0,top,c,"plaster")
				else:opening(e,x,end_,low,top,u,2.75+.55,1.2,1.2,c,"plaster",0)
			else:opening(e,x,end_,low,top,u,low+.78,ww,1.5,c,"plaster",2 if ww>1.55 else 0)
		x = end_

func _gas_drops(e: Transform3D,w: float,y: float,c: Color,drops: Array) -> void:
	rod(e*Vector3(-w*.5,y,.15),e*Vector3(w*.5,y,.15),.034,c,"enamel",6,-1,false)
	for x: float in drops:
		var a := e*Vector3(x,1.35,.13)
		var b := e*Vector3(x,5.25,.13)
		rod(a,b,.02,GAS,"enamel",5)
		rod(b,b+e.basis.x*.22-e.basis.z*.1,.02,GAS,"enamel",5)
		rod(a,a-e.basis.x*.3-e.basis.z*.1,.02,GAS,"enamel",5)

func _dish(e: Transform3D,x: float,y: float) -> void:
	var p := e*Vector3(x,y,.42)
	rod(e*Vector3(x,y-.2,0),p,.02,PEWTER,"steel",5)
	var face := Transform3D(Basis(U,.5)*e.basis*Basis(R,-.45),p)
	lathe(Transform3D(face.basis*Basis(R,PI*.5),face.origin),[Vector2(.02,-.09),Vector2(.2,-.06),Vector2(.34,.02),Vector2(.35,.03),Vector2(.2,-.04),Vector2(.0,-.07)],Color("b9bbb8"),"enamel",12)

func _two_storeys(f: Transform3D,w: float,d: float,key: String) -> void:
	var spec: Array = LOW[key]
	var c := Color(spec[0])
	var accent := Color(spec[1])
	for i in 4:
		var e := frame_at(f,w,d,i)
		var span := w if i<2 else d
		var plan := []
		if i==0:
			for q: Array in spec[3]:plan.append([q[0],q[1],0])
			for q: Array in spec[4]:plan.append([q[0],2.05,0])
		elif i==1:
			# Stairs are known, the windows between them are an estimate.
			for x: float in LOW_DOORS[key]:plan.append([-x,1.2,1])
			for k in 9:
				var x := (k-4)*w/9.6
				var free := true
				for u: float in LOW_DOORS[key]:free = free and absf(x+u)>2.2
				if free:plan.append([x,1.35,0])
		else:
			for x: float in [-3.,3.]:plan.append([x,1.35,0])
		_low_wall(e,span,c,plan)
		watertable(e,span,.42,Color(spec[2]),"plaster" if key!="lm43" else "stone")
		if i==1:
			for x: float in LOW_DOORS[key]:
				var q := ground_frame(e,-x,0.)
				entry(q,1.75,INDIGO,2,1.15,Color("5a4a40"),false,0.,false,1.25)
		if i==0 or i>1:
			match key:
				"lm43":
					for y: float in [3.42,5.62]:
						if y<5.:part(e,Vector3(0,y,.012),span+.05,.13,.03,accent,"plaster")
					for q: Array in plan:
						var ww: float = q[1]+.24
						var u: float = q[0]
						for y: Array in [[5.43,EAVE],[2.28,2.62],[.42,.78]]:plane(e,u-ww*.5,u+ww*.5,y[0],y[1],accent,"plaster",.011)
						for s: float in [-1.,1.]:
							var m := u+s*(ww*.5-.06)
							plane(e,m-.06,m+.06,.78,2.28,accent,"plaster",.011)
							plane(e,m-.06,m+.06,3.93,5.43,accent,"plaster",.011)
				"lm41":
					part(e,Vector3(0,3.42,.012),span+.05,.16,.03,Color("cf9f88"),"plaster")
					for q: Array in plan:
						for s: float in [-1.,1.]:
							var m: float = q[0]+s*(q[1]*.5+.17)
							plane(e,m-.16,m+.16,3.85,5.5,accent,"plaster",.011)
				"lm45":
					for q: Array in plan:
						for y: Array in [[5.43,EAVE],[2.28,3.93]]:plane(e,q[0]-q[1]*.5,q[0]+q[1]*.5,y[0],y[1],accent,"plaster",.011)
		if i==0:
			match key:
				"lm43":
					_gas_drops(e,span,2.88,Color("a9593a"),[-9.9,-3.7,3.7,7.1,10.6])
					for q: Array in [[-10.4,4.1],[3.1,4.15],[7.2,3.6]]:_dish(e,q[0],q[1])
				"lm41":_gas_drops(e,span,2.85,Color("8a4c3c"),[-9.8,-2.6,4.6,11.2])
				"lm39","lm37":_gas_drops(e,span,2.95,Color("b28f82"),[-9.1,.1,9.1])
			for q: Array in spec[4]:_low_balcony(e,q)
			var plate := -w*.5+1.35 if key!="lm45" else w*.5-1.
			porch_marker(e,"ЛЕРМОНТОВА",key.substr(2),plate,3.05 if key!="lm45" else 2.5)
			if key=="lm37":
				# Round red sign on the wall beside the open balcony.
				var p := e*Vector3(-2.75,3.45,.12)
				rod(p,p+e.basis.z*.05,.36,Color("c9372f"),"enamel",20)
				part(e,Vector3(-2.75,3.4,.175),.46,.1,.01,IVORY)
		downpipe(e,-span*.5+.25,EAVE)
	roof(f,w,d,EAVE,2.1,ROOF_BLUE,true,Color("c9ccd0"),.5)
	for s: float in [-1.,1.]:
		_flue(f,s*w*.33,1.75,.95,1.9,10.1)
		_flue(f,s*w*.235,-1.5,.72,.72,9.35)
	_low_garden(f,w,d,key)

func _low_balcony(e: Transform3D,q: Array) -> void:
	var u: float = q[0]
	var ww: float = q[1]
	var g := pos(e,u,3.15,.01)
	if q[2]!="":
		balcony(g,ww,Color(q[2]),"vinyl",true,.94,2.95)
		return
	# Open balcony with a sagging sheet of grey iron on the rails.
	balcony(g,ww,PEWTER,"open",true,.94,2.95)
	var sheet := Color("a5a9a6")
	plane(g,-ww*.49,ww*.49,.12,.98,sheet,"metal",1.06)
	for s: float in [-1.,1.]:
		plane(pos(g,s*ww*.485,0,.54,s*PI*.5),-.5,.5,.12,.98,sheet.darkened(.05),"metal")
	part(g,Vector3(0,-.02,1.03),ww+.06,.13,.07,Color("6d4d43"),"enamel")

func _low_garden(f: Transform3D,w: float,d: float,key: String) -> void:
	# Overgrown front gardens between the wall and the dirt path. Tall grass
	# everywhere, bushes where the panoramas show them.
	turf(f,-w*.5-9.,w*.5+9.,d*.5+.4,d*.5+3.7,.4)
	turf(f,-w*.5-9.,w*.5+9.,d*.5+5.4,d*.5+7.2,.45)
	var plan := {
		"lm45":[[-13.,.8],[4.6,1.35],[7.,1.],[9.6,1.5],[12.4,1.15],[-15.8,1.3],[2.4,.6]],
		"lm43":[[-15.4,1.2],[-4.4,.7],[-2.6,.62],[-14.,.9],[9.8,.55],[14.6,1.]],
		"lm41":[[-15.6,1.2],[-13.,1.],[-10.6,1.15],[-8.2,.95],[-5.8,1.2],[-3.6,1.3],[-1.,1.25],[1.6,1.],[4.2,1.2],[6.8,1.3],[9.4,1.05],[12.,1.25],[14.6,1.3]],
		"lm39":[[-16.,1.1],[-11.6,.8],[-9.,.9],[-6.6,1.],[-2.2,.5],[1.,.55],[5.8,.5],[12.4,.95],[16.2,1.2]],
		"lm37":[[-16.,1.2],[-12.4,1.],[-9.6,.95],[-7.,.75],[-3.4,.8],[-.6,.6],[3.4,.7],[9.,.9],[12.,1.],[15.4,1.1]],
	}
	for q: Array in plan[key]:
		var p := f*Vector3(q[0],0,d*.5+(1.7 if q[1]>.9 else 1.35)+wear.randf_range(-.25,.35))
		_shrub(t.gy(p.x,p.z),q[1])

func _slab_50(f: Transform3D,w: float,d: float) -> void:
	# Local z looks to the entrances in the south-west, local x along the
	# house away from the street.
	old_brick()
	var stone := Color("a39d95")
	var base := 1.15
	var h := 2.9
	var top := base+h*5.
	var attic := top+2.1
	var plans := {
		0:[[-14.2,3.9,"bay"],[-10.6,2.7,"win"],[-7.9,2.7,"stair"],[-4.6,2.7,"win"],[-1.6,3.1,"rail"],
			[1.6,3.1,"rail"],[4.6,2.7,"win"],[7.6,2.7,"stair"],[10.6,2.7,"win"],[14.2,3.9,"bay"]],
		1:[[-14.,4.3,"loggia"],[-10.4,2.4,"win"],[-7.3,3.5,"rail"],[-4.1,2.4,"slot"],[-1.4,2.6,"win"],
			[1.4,2.6,"win"],[4.1,2.4,"slot"],[7.3,3.5,"rail"],[10.4,2.4,"win"],[14.,4.3,"loggia"]],
	}
	for i in 4:
		var e := frame_at(f,w,d,i)
		var span := w if i<2 else d
		watertable(e,span,base,Color("8f8c86"))
		if i>1:
			plane(e,-span*.5,span*.5,base,attic,stone,"ch_silicate")
			if i==2:
				# The blank end faces the street with red vertical strips.
				for q: Array in [[-4.7,-2.6],[-.35,1.75]]:plane(e,q[0],q[1],base,attic-.3,Color("7f493c"),"ch_silicate",.012)
				part(e,Vector3(-4.05,2.2,.03),.62,.62,.04,IVORY,"enamel")
				part(e,Vector3(-4.05,2.25,.045),.52,.52,.04,Color("2d5190"),"enamel")
				letters("50",pos(e,-4.05,2.51,.07),.36,.28,IVORY,.008)
			part(e,Vector3(0,attic-.1,.03),span+.12,.16,.16,COPING,"enamel")
			continue
		var x := -span*.5
		var plan: Array = plans[i]
		for k in plan.size():
			var q: Array = plan[k]
			var u: float = q[0]
			var end_: float = span*.5 if k==plan.size()-1 else (u+q[1]*.5+float(plan[k+1][0])-float(plan[k+1][1])*.5)*.5
			for j in 5:
				var low := base+j*h
				match q[2]:
					"win":opening(e,x,end_,low,low+h,u,low+.8,1.5,1.45,stone,"ch_silicate",0)
					"slot":opening(e,x,end_,low,low+h,u,low+.8,.75,1.45,stone,"ch_silicate",0)
					"stair":
						if j==0:plane(e,x,end_,low,low+h,stone,"ch_silicate")
						else:opening(e,x,end_,low,low+h,u,low-.35,1.3,1.1,stone,"ch_silicate",0)
					_:
						if j==0 and q[2]!="loggia":
							opening(e,x,end_,low,low+h,u,low+.8,1.9,1.45,stone,"ch_silicate",2)
							continue
						plane(e,x,end_,low,low+h,stone,"ch_silicate")
						var tint: Color = [Color("8f8d87"),Color("b9bab4"),Color("77625a"),Color("d9d9d2"),Color("8b98a0")][(k*2+j*3)%5]
						if q[2]=="loggia":tint = Color("9c958c")
						balcony(pos(e,u,low+.01,.01),q[1]*.95,tint,"closed" if q[2]=="loggia" else "aluminium" if (j+k)%2==0 else "vinyl",j==4,.72 if q[2]=="loggia" else .95,h)
			plane(e,x,end_,top,attic,stone,"ch_silicate")
			if q[2]=="stair":
				var door := ground_frame(e,u,.05)
				entry(door,2.1,Color("6f4a3f"),3,1.5,Color("4c4f52"),false,0.,true,1.35)
				t.small_lamp(door*Vector3(0,2.7,.7),.15)
			if q[2]=="loggia":
				# Side wall of the stack runs up past the roof, between them
				# a white sheet with a slanting edge.
				var s := signf(u)
				part(e,Vector3(s*(span*.5-.13),base,.42),.26,attic-base+.12,.9,Color("c9c8c2"),"plaster")
				part(e,Vector3(s*(span*.5-4.35),base,.4),.2,attic-base,.8,stone,"ch_silicate")
				var a := e*Vector3(s*(span*.5-4.25),top+.15,.84)
				var b := e*Vector3(s*(span*.5-1.6),top+.15,.84)
				var c := e*Vector3(s*(span*.5-.26),attic,.84)
				var g := e*Vector3(s*(span*.5-4.25),attic,.84)
				if s>0.:t.quad("plaster",a,b,c,g,Color("d6d2c4"),Rect2(0,0,4.,2.))
				else:t.quad("plaster",b,a,g,c,Color("d6d2c4"),Rect2(0,0,4.,2.))
			x = end_
		part(e,Vector3(0,attic-.1,.03),span+.12,.16,.16,COPING,"enamel")
		downpipe(e,-5.95,attic)
		downpipe(e,5.95,attic)
		for s: float in [-1.,1.]:_roof_ear(pos(e,s*2.8,attic,-.35))
	var ring_ := PackedVector2Array()
	for c: Vector2 in [Vector2(-1,1),Vector2(1,1),Vector2(1,-1),Vector2(-1,-1)]:ring_.append(Town.v2(f*Vector3(c.x*w*.5,0,c.y*d*.5)))
	flat_cap(ring_,f.origin.y+attic-.2,Color("5b5a59"))
	for x: float in [-10.5,-3.,3.,10.5]:add_part("flue",pos(f,x,attic-.25,0))

func _roof_ear(e: Transform3D) -> void:
	# Half-round vent housing on the parapet.
	var r := 1.35
	var brown := Color("5e4238")
	plane(e,-r,r,0,.25,Color("c9c5ba"),"plaster",.0)
	for i in 10:
		var a := PI*i/10.
		var b := PI*(i+1)/10.
		var p := e*Vector3(cos(a)*r,.2+sin(a)*r*.85,.16)
		var q := e*Vector3(cos(b)*r,.2+sin(b)*r*.85,.16)
		var back := -e.basis.z*1.9
		t.quad("metal",p,p+back,q+back,q,brown,Rect2(0,0,1.9,.45))
		var c := e*Vector3(0,.2,.0)
		t.quad("plaster",c,p-e.basis.z*.16,q-e.basis.z*.16,q-e.basis.z*.16,Color("c9c5ba"),Rect2(0,0,1,1))
		rod(p,q,.08,brown,"enamel",5)

func _shop_52(f: Transform3D,w: float,d: float) -> void:
	var red := Color("a24a30")
	var green := Color("2f5a45")
	var y := 3.35
	for i in 4:
		var e := frame_at(f,w,d,i)
		var span := w if i<2 else d
		plane(e,-span*.5,span*.5,0,y,red,"brickw")
		watertable(e,span,.42,Color("8c8379"))
		match i:
			0:
				window(pos(e,-2.4,1.15,.03),2.7,1.65,4,.0,MILK)
				window(pos(e,.95,1.15,.03),2.2,1.65,3,.0,MILK)
				t.blocks.add(4,pos(e,-5.7,2.45,.2))
			3:
				# Advertising boards and the red sign over the second door.
				part(e,Vector3(-4.3,.75,.03),2.4,2.3,.05,Color("d9ddd6"),"enamel")
				part(e,Vector3(-4.3,1.15,.05),1.6,1.35,.05,Color("7f9d86"),"enamel")
				part(e,Vector3(-.2,2.55,.06),4.1,.62,.09,Color("b8302c"),"enamel")
				# Two pale lines, the words are not legible on the panorama.
				for q: Array in [[2.88,2.3],[2.68,3.2]]:part(e,Vector3(-.2,q[0],.11),q[1],.07,.01,IVORY)
				var q := ground_frame(e,-.35,.02)
				part(q,Vector3(0,.0,.02),1.25,2.35,.09,Color("55352b"),"enamel")
				part(q,Vector3(0,-.4,.6),1.7,.5,1.2,CONCRETE,"stone")
				window(pos(e,3.9,1.05,.03),1.,1.4,1,.0,Color("6b4a3c"))
			_:
				for x: float in [-3.4,0.,3.4]:window(pos(e,x,1.15,.03),1.4,1.4,2,.0,MILK)
	_green_mansard(f,w,d,y,green)
	# Glazed porch at the corner, white frame under a small gable.
	var g := ground_frame(f,4.6,d*.5)
	var white := Color("e2e4e0")
	for s: float in [-1.,1.]:
		part(g,Vector3(s*1.45,-.3,.85),.12,3.,1.7,white,"enamel")
		pane(pos(g,s*.98,.9,1.73),.7,1.7)
	part(g,Vector3(0,2.55,.9),3.1,.2,1.95,white,"enamel")
	part(g,Vector3(0,.45,1.66),1.05,2.1,.08,white,"enamel")
	pane(pos(g,0,1.,1.72),.75,1.35)
	for s: float in [-1.,1.]:part(g,Vector3(s*.98,.42,1.66),.8,.5,.09,white,"enamel")
	flight(g.translated_local(Vector3(0,0,1.7)),2.9,1.,3,.15,CEMENT,false)
	for s: float in [-1.,1.]:
		var a := g*Vector3(s*1.75,2.72,2.05)
		var tip := g*Vector3(0,3.75,2.05)
		var back := -g.basis.z*2.4
		if s>0.:t.quad("metal",a,a+back,tip+back,tip,green,Rect2(0,0,2.4,2.))
		else:t.quad("metal",a+back,a,tip,tip+back,green,Rect2(0,0,2.4,2.))
	t.quad("enamel",g*Vector3(-1.6,2.72,1.96),g*Vector3(1.6,2.72,1.96),g*Vector3(0,3.68,1.96),g*Vector3(0,3.68,1.96),Color("b9bdb4"),Rect2(0,0,3,1))
	rect(pos(g,0,0,.85),3.,1.7)
	# Lime board on the ridge towards the road.
	part(f,Vector3(w*.5-3.2,y+3.15,-1.1),.14,1.15,4.4,Color("8fb23c"),"enamel")
	sow(f,-13.,3.,d*.5+4.8,d*.5+12.5,.8)
	t.small_lamp(g*Vector3(0,2.45,1.2),.16)

func _green_mansard(f: Transform3D,w: float,d: float,y: float,c: Color) -> void:
	var out := .5
	var rise := 3.
	var lean := 1.75
	var low := [Vector3(-w*.5-out,y,d*.5+out),Vector3(w*.5+out,y,d*.5+out),
		Vector3(w*.5+out,y,-d*.5-out),Vector3(-w*.5-out,y,-d*.5-out)]
	for i in 4:
		var a: Vector3 = low[i]
		var b: Vector3 = low[(i+1)%4]
		var p := a+Vector3(-signf(a.x)*lean,rise,-signf(a.z)*lean)
		var q := b+Vector3(-signf(b.x)*lean,rise,-signf(b.z)*lean)
		t.quad("metal",f*a,f*b,f*q,f*p,c,Rect2(0,0,a.distance_to(b),3.45))
		for e: Array in [[a,b],[p,q],[a,p]]:rod(f*e[0],f*e[1],.055,c.lightened(.08),"enamel",6,-1,false)
	for x: float in [-3.,1.1]:
		# Dormers stand upright on the slope towards the porch.
		var e := pos(f,x,y+.95,d*.5+out-1.05)
		part(e,Vector3(0,0,-.35),1.75,1.75,1.35,c.darkened(.1),"metal")
		part(e,Vector3(0,1.75,-.25),2.,.1,1.7,c,"metal")
		for s: float in [-1.,1.]:pane(pos(e,s*.42,.25,.34),.72,1.25)
		for u: float in [-.83,0.,.83]:part(e,Vector3(u,.2,.35),.07,1.35,.06,IVORY,"enamel")
		for v: float in [.2,1.5]:part(e,Vector3(0,v,.35),1.72,.07,.06,IVORY,"enamel")
	part(f,Vector3(0,y-.05,0),w+out*2.,.08,d+out*2.,Color("b9b4a6"),"plaster")
	roof(f,w+2.*(out-lean),d+2.*(out-lean),y+rise,1.25,c,true,MILK,.1)

func _kiosk_42a(f: Transform3D,w: float,d: float) -> void:
	var white := Color("d3d8da")
	for i in 4:
		var e := frame_at(f,w,d,i)
		plane(e,-w*.5,w*.5,-.4,2.95,white,"plaster")
		for k in 5:part(e,Vector3((k-2)*w/5.,.12,.006),.03,2.75,.016,Color("a9aeb0"),"enamel")
		part(e,Vector3(0,-.6,.03),w+.06,.72,.06,INDIGO,"enamel")
		part(e,Vector3(0,2.85,.12),w+.4,.26,.26,white.darkened(.12),"enamel")
		if i==0:
			# Shop window and door to the street, an estimate.
			window(pos(e,-1.3,.95,.03),2.3,1.35,2,.0,MILK)
			var q := ground_frame(e,1.75,.02)
			entry(q,1.5,INDIGO,2,.9,MILK,false,0.,false,1.05)
		elif i==2:
			part(e,Vector3(-1.9,2.2,.02),.36,.5,.04,Color("8f989c"),"enamel")
	roof(f,w,d,3.1,1.95,Color("2f62c4"),true,white,.32)
	rod(f*Vector3(1.6,3.5,-1.),f*Vector3(1.6,5.4,-1.),.05,SMOKE,"steel",6)
