extends "res://game/streets/avenues_base.gd"
## Paving in front of the alley gate on Kuybysheva, from the kerb inwards:
## pale cobbles with grass in the joints, two metres and a half of square
## slabs, then rose tiles with grey bands. Panoramas q18, May 2025.

const KERB_V := -8.05
var place: Callable


func lay(place_: Callable) -> void:
	prepare(place_)
	# Ends of the square are left to the ground map, which rounds them off.
	field(275.2,306.8,KERB_V,-13.7,Color.WHITE,291.)
	field(281.4,300.6,-13.7,-16.2,Color.WHITE,291.)


func prepare(place_: Callable) -> void:
	place = place_
	if not t.mats.has("gate_paving"):
		var surface := ShaderMaterial.new()
		surface.shader = preload("res://game/sh/gate_paving.gdshader")
		surface.set_shader_parameter("stone",preload("res://tex/concrete_wall_006_d.jpg"))
		surface.set_shader_parameter("relief",preload("res://tex/concrete_wall_006_n.jpg"))
		surface.set_shader_parameter("chips",preload("res://tex/asphalt_02_h.jpg"))
		surface.set_shader_parameter("snow",preload("res://tex/snow_02_d.jpg"))
		surface.set_shader_parameter("flake",preload("res://tex/snow_02_n.jpg"))
		t.mats.gate_paving = surface


func field(s0: float,s1: float,v0: float,v1: float,kind: Color,middle: float) -> void:
	# Red in the colour is 1 for the gate and 0 for plain reddish bricks.
	if t.restoring:return
	var nx := ceili((s1-s0)/1.3)
	var nz := ceili(absf(v0-v1)/1.2)
	var b := batch("gate_paving",place.call((s0+s1)*.5,v0).origin)
	var x: Vector3 = place.call(s0,v0).basis.x
	var o: int = b.v.size()
	for j in nz+1:
		for i in nx+1:
			var s := lerpf(s0,s1,float(i)/nx)
			var v := lerpf(v0,v1,float(j)/nz)
			var p: Vector3 = place.call(s,v).origin
			b.v.append(p+U*.052)
			b.n.append(U)
			b.t.append_array([x.x,x.y,x.z,-1.])
			b.u.append(Vector2(s-middle,KERB_V-v))
			b.c.append(kind)
	for j in nz:
		for i in nx:
			var a := o+j*(nx+1)+i
			var c := a+nx+1
			for k: int in ([a,a+1,c,a+1,c+1,c] if v1>v0 else [a,c,a+1,a+1,c,c+1]):b.i.append(k)
