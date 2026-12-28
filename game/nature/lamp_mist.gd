extends MultiMeshInstance3D
## Draw small, depth-tested light scattering around the luminous part of
## a lantern. A shared mesh covers the nearby park lights in a single draw.
const NEAR:=42
var strong:=[]
var colours:=PackedColorArray()
var lamps:=PackedVector3Array()
var old:=Vector3.INF

func install(sources:Dictionary)->void:
	multimesh=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.use_colors=true
	var quad:=QuadMesh.new()
	var material:=ShaderMaterial.new()
	material.shader=preload("res://game/sh/park_light.gdshader")
	quad.material=material
	quad.size=Vector2(2.,2.)
	multimesh.mesh=quad
	multimesh.instance_count=NEAR
	multimesh.visible_instance_count=0
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for p:Vector3 in sources:
		lamps.append(p)
		colours.append(sources[p])
	ignore_occlusion_culling=true
	extra_cull_margin=2.
	visible=false

func update(eye:Vector3,night:float)->void:
	if night<.016:
		visible=false
		old=Vector3.INF
		return
	visible=true
	if eye.distance_squared_to(old)<25.:return
	old=eye
	strong.clear()
	for i in lamps.size():
		var d:=eye.distance_squared_to(lamps[i])
		if d<11664.:strong.append(Vector2(d,i))
	strong.sort()
	var count:=mini(strong.size(),NEAR)
	for i in count:
		var j:=int(strong[i].y)
		multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,lamps[j]))
		multimesh.set_instance_color(i,colours[j])
	multimesh.visible_instance_count=count
