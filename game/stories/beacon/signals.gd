extends Node3D
## A sightline shared by the first two stops. Roof points use the live city map.
const GLOW := preload("res://game/stories/beacon/glint.gdshader")
var quad:=QuadMesh.new()
var beacon:MeshInstance3D
var lights:Array[MeshInstance3D]=[]
var timing:=PackedFloat32Array()
var palette:=PackedColorArray()
var fireflies:Array[MeshInstance3D]=[]
var seeds:Array[Vector3]=[]
var origin:=Vector3.ZERO
var camera:Camera3D
var end_view:=false

func lamp(pos:Vector3,angle:float,spin:float,flare:float)->MeshInstance3D:
	var q:=MeshInstance3D.new()
	q.mesh=quad
	q.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(q)
	q.global_position=pos
	q.scale=Vector3.ONE*maxf(.001,angle*origin.distance_to(pos))
	q.set_instance_shader_parameter("spread",Vector2(spin,flare))
	return q

func fade(node:MeshInstance3D,c:Color,amount:float)->void:
	var lit:=amount>.001
	if node.visible!=lit:node.visible=lit
	if lit:node.set_instance_shader_parameter("lamp",Vector4(c.r,c.g,c.b,amount))

func setup(game,cam:Camera3D,point:Vector3,eye:Vector3,finale:bool)->void:
	camera=cam
	origin=eye
	end_view=finale
	var glass:=ShaderMaterial.new()
	glass.shader=GLOW
	quad.material=glass
	beacon=lamp(point,.147,.06,1.3)
	fade(beacon,Color.WHITE,.0)
	var rng:=RandomNumberGenerator.new()
	rng.seed=19960819
	# Close pollen, briefly caught in the side spill of the lamp.
	for k in 26:
		var s:=Vector3(rng.randf_range(-.84,.85),rng.randf_range(-.64,.15),rng.randf_range(.8,2.1))
		seeds.append(s)
		var q:=lamp(origin+Vector3.FORWARD*s.z,rng.randf_range(.009,.027),.0,.04)
		q.hide()
		fireflies.append(q)
	if not end_view:return
	# Spread out the lights so a group of flats doesn't read as one large flare.
	var used:Array[Vector2]=[]
	for house:Dictionary in game.world.d.houses:
		var b:Array=house.rect
		var point_:Vector3=Vector3(float(b[0]),float(house.y)+float(house.lv)*3.25+2.6,float(b[1]))
		var u:=point_-origin
		var d:=u.length()
		var yaw:=wrapf(atan2(-u.x,-u.z),.0,TAU)
		if d<246. or d>1440. or yaw<1.90 or yaw>3.32:continue
		var a:=Vector2(yaw,asin(u.y/d))
		var space:=true
		for other in used:
			if a.distance_squared_to(other)<.0026:
				space=false
				break
		if not space:continue
		used.append(a)
		var c:=Color(1.,.51,.19).lerp(Color(1.,.76,.39),rng.randf())
		if used.size()%5==0:c=Color(.44,.8,1.)
		var shape:=lamp(point_,rng.randf_range(.047,.100),rng.randf_range(-.4,.4),.84)
		shape.hide()
		lights.append(shape)
		palette.append(c)
		timing.append(.55+absf(yaw-2.744)*2.65+rng.randf_range(.0,.56))

	constellation(rng)

func show_signal(amount:float,spill:float,clock:float,after:float)->void:
	fade(beacon,Color(1.,.47,.125),amount)
	for i in fireflies.size():
		var lamp_:MeshInstance3D=fireflies[i]
		var s:=seeds[i]
		var p:=clock*(.165+.021*(i%7))+i*3.22
		var power:=.0
		if end_view and after>.0:power=smoothstep(.35,2.94,after)*.36
		power=(power+spill*.68)*pow(.5+.5*sin(p*2.7),2.)
		if power>.001:
			var local:=Vector3(s.x+.19*sin(p*1.41),s.y+.138*cos(p*.86),-s.z+.166*sin(p))
			lamp_.global_position=camera.global_transform*local
		fade(lamp_,Color(1.,.63,.24),power)
	if after<=.0:return
	for i in lights.size():
		var age:=after-timing[i]
		if age<.0:continue
		var first:=smoothstep(.0,.15,age)*(1.-smoothstep(.27,.62,age))
		var linger:=smoothstep(.65,1.04,age)*(.65+.2*sin(i*1.14+age*2.25))
		fade(lights[i],palette[i],1.45*first+linger*(1.-.55*smoothstep(3.,6.5,after)))
	rise(after)


# At first every new light sits on a real roof. A second, much fainter
# image rises above the trees. The seven strongest ones resolve into the
# familiar outline of the Dipper. Loose flecks drift on past it.
const DIPPER:=[
	Vector2(-.478,.206),Vector2(-.35,.312),Vector2(-.203,.304),
	Vector2(-.058,.253),Vector2(.016,.131),Vector2(.252,.172),
	Vector2(.307,.342)
]
var echoes:Array[MeshInstance3D]=[]
var births:=PackedFloat32Array()
var start_points:=PackedVector3Array()
var destinations:=PackedVector3Array()
var strength:=PackedFloat32Array()

func constellation(rng:RandomNumberGenerator)->void:
	var sight:=Basis.from_euler(Vector3(-.053,2.60,.0))
	for i in 121:
		var main:=i<7
		var point:Vector2=DIPPER[i%7]
		var power:=rng.randf_range(.13,.41)
		if main:
			power=rng.randf_range(.97,1.36)
		elif i<35:
			var a:Vector2=DIPPER[(i-7)%7]
			var b:Vector2=DIPPER[i%7+1] if i%7<6 else DIPPER[3]
			point=a.lerp(b,(1.+floor((i-7.)/7.))*.20+rng.randf_range(-.047,.047))
			point+=Vector2(rng.randf_range(-.007,.007),rng.randf_range(-.007,.007))
			power*=.78
		else:
			point.x=rng.randf_range(-.98,.96)
			point.y=rng.randf_range(.10,.62)*rng.randf_range(.68,1.)
		var dest:=Vector3(point.x,point.y,-1.)
		var birth:=1.52+absf(point.x+.1)*2.12+rng.randf_range(.0,1.24)
		var home:=Vector3(point.x*.83-.047,-rng.randf_range(.004,.19),-1.)
		var gap:=2.
		for light in lights:
			var h:=sight.inverse()*(light.global_position-origin)
			if h.z>-.01:continue
			h/=-h.z
			var distance:=absf(h.x-home.x)
			if distance<gap:
				gap=distance
				home.y=h.y
		var depth:=rng.randf_range(175.,285.)
		var size_:=rng.randf_range(.076,.10) if main else rng.randf_range(.010,.036)
		var lamp_:=lamp(origin+sight*home*depth,size_,rng.randf_range(-.35,.35),1.06 if main else .45)
		lamp_.hide()
		echoes.append(lamp_)
		births.append(birth)
		strength.append(power)
		start_points.append(origin+sight*home*depth)
		destinations.append(origin+sight*dest*depth)

func rise(t:float)->void:
	for i in echoes.size():
		var age:=t-births[i]
		if age<.0:continue
		var at:=smoothstep(.0,2.42+.385*sin(i*.91),age)
		var glow:=strength[i]*smoothstep(.0,.77,age)
		var wind:=Vector3(.28,.11,.41)*(sin(age*1.25+i*.283)*8.6)
		var c:=Color(1.,.65,.24)
		if i<35:
			# The stars settle into place and shed their warm glow.
			wind*=1.-at
			c=c.lerp(Color(.67,.84,1.) if i%3==2 else Color(.99,.88,.57),at)
			if i<7:glow*=1.+.42*exp(-pow((age-2.6)*3.,2.))
		else:
			wind+=Vector3(.78,1.94,.39)*age
			glow*=.72+.28*sin(age*1.1+i*.84)
		var lamp_:=echoes[i]
		lamp_.global_position=start_points[i].lerp(destinations[i],at)+wind
		fade(lamp_,c,glow*(.86+.14*sin(age*2.35+i)))
