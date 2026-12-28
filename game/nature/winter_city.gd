extends RefCounted
## Removable decorations. They never enter the city's mesh or navigation
## cache. The discs carry world (x, z, radius), without the walker's margin.
const Fir:=preload("res://game/nature/fiesta_tree.gd")
const Park:=preload("res://game/nature/fiesta_park.gd")
const SQUARE:=Vector2(118.33,840.86)
const JUBILEE:=Vector2(573.59,1112.44)
const PARK_ORIGIN:=Vector3(573.7,0,1114.6)
const PARK_ANGLE:=2.36
const U:=Vector3.UP
const R:=Vector3.RIGHT
const B:=Vector3.BACK
var t:Town
var scenery:Node3D
var materials:Dictionary
var discs:Array[Vector3]=[]
var _all:Array[Vector3]=[]
var _glow:Array[MeshInstance3D]=[]
var _contact:GradientTexture2D
var _lights:Array[OmniLight3D]=[]
var _power:=PackedFloat32Array()
var active:=false
var _lamps:=-1.

func _init(town:Town)->void:
	t=town

func _material(shader:Shader)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	return mat

func _point(x:float,z:float,yaw:=.0)->Transform3D:
	var root:=PARK_ORIGIN+Basis(U,PARK_ANGLE)*Vector3(x,0,z)
	return Transform3D(Basis(U,PARK_ANGLE+yaw),t.gy(root.x,root.z))

func _reserve(p:Vector3,r:float)->void:
	_all.append(Vector3(p.x,p.z,r))
	if not scenery:return
	if not _contact:
		_contact=GradientTexture2D.new()
		_contact.fill=GradientTexture2D.FILL_RADIAL
		_contact.fill_from=Vector2(.5,.5)
		_contact.fill_to=Vector2(1.,.5)
		_contact.gradient=Gradient.new()
		_contact.gradient.offsets=PackedFloat32Array([0.,.414,.624,.857,1.])
		_contact.gradient.colors=PackedColorArray([Color(.075,.067,.095,.747),Color(.107,.098,.138,.62),
			Color(.153,.113,.171,.312),Color(.169,.173,.198,.067),Color(.191,.166,.227,.0)])
	var stamp:=Decal.new()
	var diameter:=r*2.+minf(r*1.058,1.648)
	stamp.texture_albedo=_contact
	stamp.size=Vector3(diameter,.472,diameter)
	stamp.position=t.gy(p.x,p.z)
	stamp.normal_fade=.386
	stamp.distance_fade_enabled=true
	stamp.distance_fade_begin=28.
	stamp.distance_fade_length=11.
	scenery.add_child(stamp)

func _light(p:Vector3,c:Color,r:float,energy:float)->void:
	if not scenery:return
	var light:=OmniLight3D.new()
	light.light_color=c
	light.light_energy=0.
	light.omni_range=r
	light.omni_attenuation=1.38
	light.shadow_enabled=false
	light.distance_fade_enabled=true
	light.distance_fade_begin=42.
	light.distance_fade_length=16.
	light.position=p
	_lights.append(light)
	_power.append(energy)
	scenery.add_child(light)

func _tree(site:Vector2,r:float,tall:bool)->void:
	var pose:=Transform3D(Basis.IDENTITY,t.gy(site.x,site.y))
	_reserve(pose.origin,r)
	if scenery:Fir.new().build(scenery,pose,tall,materials)
	if tall:_light(pose.origin+U*4.76,Color("c69cff"),11.25,3.54)
	else:_light(pose.origin+U*2.7,Color("ffc773"),6.14,1.47)

func _arch(x:float,z:float,theta:float)->void:
	var f:=_point(x,z,theta)
	var h:=PackedFloat32Array()
	for s:int in [-1,1]:
		var p:=f*Vector3(2.162*s,0,0)
		_reserve(p,.686)
		h.append(t.world.ground(p.x,p.z)-f.origin.y)
	if scenery:Park.new().arch(scenery,f,materials,h)
	_light(f.origin+U*3.262,Color("ffca6c"),5.976,1.698)

func _flower(x:float,z:float,yaw:float)->void:
	var f:=_point(x,z,yaw)
	_reserve(f.origin,1.073)
	if scenery:Park.new().flower(scenery,f,materials)

func _reindeer()->void:
	var f:=_point(13.517,-36.79,-.205)
	for i in 3:_reserve(f.origin+f.basis.x*((i-1)*.52),.452)
	if scenery:Park.new().reindeer(scenery,f,materials)

func _curtain()->void:
	var f:=_point(-16.42,-26.074,PI+.158)
	for side:int in [-1,1]:
		for i in 5:_reserve(f.origin+f.basis.x*(side*(1.664+i*.842)),.556)
	if scenery:Park.new().curtain(scenery,f,materials)
	_light(f.origin+U*2.162+f.basis.z*.751,Color("ff962b"),6.117,2.341)

func build()->void:
	if not _all.is_empty():return
	if DisplayServer.get_name()!="headless":
		scenery=Node3D.new()
		scenery.name="Winter decorations"
		scenery.visible=false
		t.add_child(scenery)
		materials={
			solid=_material(preload("res://game/sh/fiesta_surface.gdshader")),
			fir=_material(preload("res://game/sh/fiesta_fir.gdshader")),
			bulbs=_material(preload("res://game/sh/fiesta_bulbs.gdshader"))
		}
		materials.fir.set_shader_parameter("needles",preload("res://tex/leaf_spruce.png"))
	_tree(SQUARE,2.56,false)
	_tree(JUBILEE,5.79,true)
	# Tangents of the curved path between the stage and the play area.
	_arch(23.,-30.455,atan2(22.,5.))
	_arch(-18.6,-30.367,atan2(-18.,19.))
	_flower(4.99,-39.02,.443)
	_flower(-9.44,-37.855,.734)
	_reindeer()
	_curtain()
	if scenery:
		Park.new().stage(scenery,_point(1.66,-22.47),materials)
		for child in scenery.get_children():
			if child is MeshInstance3D and child.mesh.surface_get_material(0)==materials.bulbs:
				_glow.append(child)

func update(season:float,night:float)->void:
	var winter:=season>.5
	if winter!=active:
		active=winter
		if active:discs.assign(_all)
		else:discs.clear()
		if scenery:scenery.visible=active
	if not active or not scenery:return
	var lamps:=smoothstep(.055,.784,night)
	if is_equal_approx(lamps,_lamps):return
	_lamps=lamps
	for mat:ShaderMaterial in materials.values():mat.set_shader_parameter("lamps",lamps)
	for halo in _glow:halo.visible=lamps>.002
	for i in _lights.size():
		_lights[i].visible=lamps>.002
		_lights[i].light_energy=_power[i]*lamps

func push(p:Vector2)->Vector2:
	if not active:return p
	for k in 2:
		var changed:=false
		for d in discs:
			var r:=d.z+.36
			var delta:=p-Vector2(d.x,d.y)
			var m:=delta.length_squared()
			if m>=r*r:continue
			p=Vector2(d.x,d.y)+(delta/sqrt(m) if m>.000001 else Vector2.RIGHT)*(r+.001)
			changed=true
		if not changed:break
	return p
