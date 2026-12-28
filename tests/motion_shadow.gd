extends SceneTree
## --headless --path . --script res://tests/motion_shadow.gd
const Figures=preload("res://game/citizens.gd")
var figures:=Figures.new()
var faults:=0
var count:=0
var below:=.0
var flight:=.0
var rest_clearance:=.0
var raised:=0

func _initialize()->void:
	call_deferred("test")

func check(ok:bool,message:String)->void:
	if ok:return
	if faults<5:push_error(message)
	faults+=1

func validate(person:int)->void:
	var m:=figures.motion
	var layer:=person/figures.variants
	figures.cool=1. if layer else .0
	figures.winter=1. if layer==2 else .0
	var kind:=person%figures.variants
	var mesh:=figures.sets[person*5].mesh
	var part:=mesh.get_surface_count()-1
	var arrays:=mesh.surface_get_arrays(part)
	var centres:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var dims:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
	check(centres.size()==8 and arrays[Mesh.ARRAY_INDEX].size()==12,"Expected two quads on one surface")
	var middle:=figures.sets[person*5+1].mesh
	check(middle.surface_get_material(middle.get_surface_count()-1)==mesh.surface_get_material(part),"Different contact shader in middle LOD")
	if faults>0:return
	var foot:=m.ankles[person*9+8]
	for leg in 2:
		var bind:=m.ankles[person*9+leg*4+2]+Vector3(.0,-foot.x,foot.y)
		check(bind.distance_to(centres[4*leg])<.0001,"Wrong sole centre")
		check(absf(dims[4*leg].x-foot.z)<.00015,"Wrong shoe length")
	for act in ["walk","run","sit","angler","idle"]:
		var moving:bool=act in ["walk","run"]
		var n:=48 if moving else 25 if act=="sit" else 1
		for i in n:
			var phase:=float(i)/(n-1 if act=="sit" else n)
			var style:={"mode":act}
			if act=="sit":style.sit=phase
			figures.reset()
			m.clock=phase
			figures.draw(Vector3.ZERO,.0,phase,kind,0,1.,1. if moving else .0,.0,0,act=="sit" and phase>=.5,73,style)
			var height:=99.
			for leg in 2:
				var base:=centres[leg*4]
				var offset:=Vector3.BACK*(.66*foot.z)
				var heel:=m.carried(11+leg*8,base-offset)
				var toe:=m.carried(12+leg*8,base+offset)
				height=minf(height,minf(heel.y,toe.y))
				below=minf(below,height)
				check(heel.is_finite() and toe.is_finite() and toe.distance_to(heel)<.262,"Foot outside patch")
				if minf(heel.y,toe.y)>.236:raised+=1
			if act=="run" and i in [21,45]:flight=maxf(flight,height)
			elif act in ["angler","idle"]:rest_clearance=maxf(rest_clearance,height)
			count+=1

func test()->void:
	var stage:=Node3D.new()
	root.add_child(stage)
	figures.build(stage)
	for person in figures.variants*figures.seasons:validate(person)
	check(flight>.037 and raised>200,"Airborne poses missing")
	check(rest_clearance<.031,"Standing shoe too high")
	print("Soles ",count," poses, flight ",snappedf(flight,.0001)," m standing clearance ",snappedf(rest_clearance,.0001)," m lowest proxy ",snappedf(below,.0001)," m, ",raised," high swing shoes, ",faults," failures")
	stage.free()
	quit(1 if faults else 0)
