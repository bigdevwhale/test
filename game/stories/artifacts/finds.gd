extends Node3D
## Objects live only for the current city. Hidden as a unit when the item is picked up.
const Props=preload("res://game/stories/artifacts/objects.gd")
const FINISH=preload("res://game/stories/artifacts/surfaces.gdshader")
const CONTACT=preload("res://game/stories/artifacts/contact.gdshader")
const PHOTOS=preload("res://game/stories/plate/optics.gd")
const FEET:={"plate":Vector2(.414,.246),"ticket":Vector2(.67,.245),"beacon":Vector2(.469,.335)}
const VIEW:={
	"plate":Vector2(305.2,-121.37),
	"echo":Vector2(-616.593,-237.8381),
	"beacon":Vector2(1173.51,-524.84),
	"ticket":Vector2(76.65,3885.67)
}
const ITEMS:={
	"plate":Vector3(305.92,-122.34,-.468),
	"echo":Vector3(-617.34295,-236.79014,1.908796327),
	"beacon":Vector3(1172.21,-525.73,.784),
	"ticket":Vector3(76.20,3886.97,2.966)
}
const CENTRE:={
	"plate":Vector3(0.,.291,.026),"echo":Vector3(0.,.164,.051),
	"beacon":Vector3(0.,.361,.027),"ticket":Vector3(0.,.294,.129)
}
var objects:Dictionary={}
var views:Dictionary={}

func _ground(g,p:Vector2)->float:
	return g.world.ground(p.x,p.y)+g.town.lift(p.x,p.y)

func _rest(g,id:String)->Transform3D:
	var row:Vector3=ITEMS[id]
	var at:=Vector2(row.x,row.y)
	# The recorder hangs from the outer handrail of the little bridge.
	# Its two loops follow the slope of the arch in pushka.gd.
	if id=="echo":
		return Transform3D(Basis(Vector3.UP,row.z),Vector3(at.x,17.274,at.y))
	var dx:=Vector2(.21,0.)
	var dz:=Vector2(0.,.21)
	var n:=Vector3(_ground(g,at-dx)-_ground(g,at+dx),.42,_ground(g,at-dz)-_ground(g,at+dz)).normalized()
	var right:=n.cross(Vector3(sin(row.z),.0,cos(row.z))).normalized()
	return Transform3D(Basis(right,n,right.cross(n)),Vector3(at.x,_ground(g,at)+.001,at.y))

func setup(g)->void:
	var surface:=ShaderMaterial.new()
	surface.shader=FINISH
	surface.set_shader_parameter("portrait",PHOTOS.plate(0,true))
	for id:String in ITEMS:
		var obj:=MeshInstance3D.new()
		obj.name=id
		var piece:=Props.new()
		piece.build(id)
		obj.mesh=piece.surface()
		obj.material_override=surface
		obj.visibility_range_end=66.
		obj.visibility_range_end_margin=3.
		obj.transform=_rest(g,id)
		add_child(obj)
		if id in FEET:_contact(obj,FEET[id])
		objects[id]=obj
		var p:Vector2=VIEW[id]
		var eye:=Vector3(p.x,_ground(g,p)+1.66,p.y)
		var d:=eye.direction_to(focus(id))
		views[id]={"at":p,"yaw":atan2(-d.x,-d.z),"pitch":asin(d.y)}

func _contact(obj:MeshInstance3D,foot:Vector2)->void:
	var surface:=ShaderMaterial.new()
	surface.shader=CONTACT
	surface.set_shader_parameter("size",foot)
	var shadow:=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=foot+Vector2(.353,.353)
	shadow.mesh=plane
	shadow.position.y=.019
	shadow.material_override=surface
	shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.visibility_range_end=19.
	shadow.visibility_range_end_margin=2.
	obj.add_child(shadow)

func focus(id:String)->Vector3:
	if not objects.has(id):return Vector3.INF
	return objects[id].global_transform*CENTRE[id]

func arrival(id:String)->Dictionary:
	return views.get(id,{}).duplicate()

func taken(id:String,yes:bool)->void:
	if objects.has(id):objects[id].visible=not yes
