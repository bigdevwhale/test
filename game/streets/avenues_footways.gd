extends "res://game/streets/avenues_base.gd"
## Tiled footways between the fronts and the roadside lawns of Lenina, from
## Kuibysheva to the far end past the square. Widths follow the panoramas of
## May 2025: tiles run from the plinth to the grass without a kerb.

var street


func lay(owner_) -> void:
	street = owner_
	var surface := ShaderMaterial.new()
	surface.shader = preload("res://game/sh/avenues_footway.gdshader")
	surface.set_shader_parameter("stone",preload("res://tex/concrete_wall_006_d.jpg"))
	surface.set_shader_parameter("relief",preload("res://tex/concrete_wall_006_n.jpg"))
	surface.set_shader_parameter("chips",preload("res://tex/asphalt_02_h.jpg"))
	surface.set_shader_parameter("snow",preload("res://tex/snow_02_d.jpg"))
	surface.set_shader_parameter("flake",preload("res://tex/snow_02_n.jpg"))
	t.mats.av_footway = surface
	if t.restoring:return
	for side: int in [-1,1]:
		for i in range(-138,251):
			strip(side,i*1.5,(i+1)*1.5)


func limits(side: int,u: float) -> Vector2:
	# Distance from the axis of the alley: lawn edge, then building line.
	if side>0:
		if u>284. and u<320.:return Vector2(49.1,53.95)
		if u>340.:return Vector2(49.1,53.05)
		return Vector2(49.1,52.35)
	if u>334.:return Vector2(49.1,52.35)
	if u>281. and u<322.:return Vector2(49.1,54.3)
	return Vector2(47.7 if u<70. else 48.6,51.55)


func strip(side: int,u0: float,u1: float) -> void:
	var um := (u0+u1)*.5
	var wide := limits(side,um)
	# Crossing streets and drives keep their asphalt.
	for v: float in [wide.x+.6,wide.y-.8]:
		for u: float in [u0,um,u1]:
			var c: Vector3=street.at(u,v*side).origin
			if t.world.on(c.x,c.z).r>.42:return
	var origin: Vector3=street.at(um,wide.x*side).origin
	var axis: Vector3=street.at(um,0.).basis.x
	var b := batch("av_footway",origin)
	var o: int=b.v.size()
	const N := 5
	for u: float in [u0,u1]:
		for j in N+1:
			var v := lerpf(wide.x,wide.y,float(j)/N)
			var p: Vector3=street.at(u,v*side).origin
			p.y = t.world.ground(p.x,p.z)+(.048 if j>0 else -.03)
			b.v.append(p)
			b.n.append(U)
			b.t.append_array([axis.x,.0,axis.z,-1.])
			b.u.append(Vector2(u,v*side))
			b.c.append(Color(1. if j==0 or j==N else 0.,0.,0.,1.))
	for j in N:
		var a := o+j
		var c := a+N+1
		var tris := [a,c,a+1,a+1,c,c+1] if side>0 else [a,a+1,c,a+1,c+1,c]
		for k: int in tris:b.i.append(k)
