extends "res://tests/car_hands_studio.gd"
## --headless --script res://tests/impact_glass.gd
## Compare the actual closed, hinged and first-person meshes without building
## the city. Both shaders read the same physical point on a pane.

const FACE:=Vector3(-1.,1.,-1.)
const HIT:=Vector4(.19,.42,.76,.98)
const PLACE:=Vector4(.57,-.68,.74,-.39)

func read_panes(mesh:ArrayMesh,surface:int,inside:bool,points:Dictionary) -> int:
	var arrays:=mesh.surface_get_arrays(surface)
	var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
	var colours:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
	var mask:=0
	for i in vertices.size():
		if colours[i].a>.77:
			mask|=16
			continue
		var p:=vertices[i]*FACE if inside else vertices[i]
		var side:=absf(normals[i].x)>.55
		var pane:=(0 if p.x>.0 else 1) if side else (2 if p.z>.0 else 3)
		mask|=1<<pane
		var where:=Vector3i((p*10000.).round())
		points[where]=Vector3(uv[i].x,uv[i].y,pane)
	return mask

func glazing(group:int) -> void:
	var car=drive.body
	car.select_model(group,Color(.093,.173,.264,12.+float(group)))
	var label:="Model %d "%group
	var glass:ShaderMaterial=car.cabin.glass
	verify(car.panel.ready_to_open,label+"door")
	verify(glass.get_shader_parameter("fracture_load")==Vector4.ZERO,label+"stale cracks")
	var outside:Dictionary={}
	var inside:Dictionary={}
	var door:Dictionary={}
	verify(read_panes(town.streets.models[group],2,false,outside)==31,label+"screens or lamp covers")
	verify((read_panes(car.panel.fixed[2].mesh,0,true,inside)&14)==14,label+"fixed glass")
	verify(read_panes(car.panel.swinging[2].mesh,0,true,inside)==1,label+"wrong moving pane")
	verify(read_panes(car.panel.outside,2,false,door)==1,label+"door glass")
	verify(outside==inside,label+"inconsistent local axes or UV")
	for key in door:
		if inside.get(key)!=door[key]:
			verify(false,label+"misaligned door")
			break
	for piece in [car.panel.fixed[2],car.panel.swinging[2]]:
		verify(piece.mesh.surface_get_material(0)==glass,label+"separate cabin material")
	var state:={"group":group,"marks":{},"lamps":Vector4.ZERO,"glass":HIT,"focus":PLACE}
	var table=town.streets.damage_table
	table.upload(town.streets.models,state,false)
	car.set_damage(state)
	car.door(.8,.71)
	verify(is_equal_approx(glass.get_shader_parameter("half_length"),Vehicles.measure(group).x),label+"profile")
	verify(glass.get_shader_parameter("serial")==float(car.plate),label+"different crack patterns")
	verify(glass.get_shader_parameter("fracture_load")==HIT,label+"lost strength")
	verify(glass.get_shader_parameter("fracture_at")==PLACE,label+"wrong hit side")
	verify(table.buffer.get_pixel(0,state.row)==Color(HIT.x,HIT.y,HIT.z,HIT.w),label+"wrong exterior row")
	verify(table.buffer.get_pixel(1,state.row)==Color(PLACE.x,PLACE.y,PLACE.z,PLACE.w),label+"exterior impact")
	verify(car.panel.outside.surface_get_material(2).get_shader_parameter("damage_table")==table.texture,label+"hinge table")
	car.door(.0)

func run() -> void:
	studio()
	reset()
	enter()
	for group in Vehicles.BODY:glazing(group)
	stage.free()
	print("Glazing ",checks," checks, ",failures," failures")
	quit(1 if failures>0 else 0)
