extends Node3D
## Temporary cinema on the first timber landing of the Upper Pond.
## The whole assembly, lamps and billboards disappear with this node.
const Props=preload("res://game/stories/theatre/furnishings.gd")
const Cloth=preload("res://game/stories/theatre/cloth.gdshader")
const Beam=preload("res://game/stories/theatre/beam.gdshader")
const Water=preload("res://game/stories/theatre/reflection.gdshader")
const Halo=preload("res://game/stories/theatre/aura.gdshader")
const LANDING:=Vector2(389.21,-151.65)
const ANGLE:=PI-.564
const DECK:=.774
const SUMMER_FOV:=42.
const TARGET:=Props.TARGET
const WIDTH:=Props.WIDTH
const HEIGHT:=Props.HEIGHT
var craft:=Props.new()
var clock:=.0
var frame_material:=ShaderMaterial.new()
var ray:=ShaderMaterial.new()
var reflected:=ShaderMaterial.new()
var motes:=ShaderMaterial.new()
var glow:=ShaderMaterial.new()
var bulb:StandardMaterial3D
var lens:StandardMaterial3D
var spill:OmniLight3D
var fill:OmniLight3D
var practical:Array[OmniLight3D]=[]
var projection:Texture2D
var shaft:=MeshInstance3D.new()

func setup(g)->void:
	var water:float=g.town.d.water[1].y
	transform=Transform3D(Basis(Vector3.UP,ANGLE),Vector3(LANDING.x,water+DECK,LANDING.y))
	craft.machine(self,1.)
	craft.float_stage(DECK)
	craft.seating()
	craft.garlands()
	craft.finish(self)
	canvas()
	lighting()
	waterline()
	dust()
	tick(.0,.0)

## Seven neighbours and one empty chair in the front row. That one is No. 43.
## [column, row, kind, dye, scale]
const GUESTS:=[[-1,0,4,5],[-2,0,21,3],[-3,0,9,8],[2,0,7,2],[3,0,2,11],[-1,1,20,6],[2,1,13,4]]

var seats_taken:=true

func crowd(p)->void:
	if not seats_taken or p.models.rain>.35 or p.hour<8. or p.hour>=23.6 and p.hour<24.:return
	var eye:Vector3=get_viewport().get_camera_3d().global_position
	for i in GUESTS.size():
		var g:Array=GUESTS[i]
		var side:=signf(g[0])
		var j:int=absi(g[0])-1
		var at:=Vector3(side*(.85+j*.863),.03,.19+.113*absf(j-1)) if g[1]==0 else Vector3(side*(1.576+j*.916),.03,1.713+.117*side)
		var yaw:=ANGLE+PI+side*((.064+j*.09) if g[1]==0 else (.224+.119*j))
		var t:=clock+i*7.31
		# A glance along the row now and then. Nobody talks over the film.
		var aside:=.62*sin(t*.23+i)*smoothstep(.72,.97,absf(sin(t*.071+i*1.9)))
		# Full portrait meshes only right beside the player. From behind, at
		# night, the middle ones look the same and cost far less.
		var seat:Vector3=global_transform*at
		var d:float=seat.distance_to(eye)
		var level:int=0 if d<2.3 else maxi(1,p.Figures.level_at(d*d*p.distance_scale))
		p.models.draw(seat,yaw,.0,g[2],g[3],1.,.0,.0,level,true,930000+i,
			{"mode":"sit","sit":1.,"time":t,"clock":t,"amount":1.,"gaze":aside,"pitch":.09,"smile":.25})

func canvas()->void:
	var sail:=QuadMesh.new()
	sail.size=Vector2(WIDTH+.16,HEIGHT+.16)
	sail.subdivide_width=71
	sail.subdivide_depth=29
	frame_material.shader=Cloth
	var cloth:=MeshInstance3D.new()
	cloth.mesh=sail
	cloth.position=TARGET
	cloth.material_override=frame_material
	add_child(cloth)
	var pyramid:=SurfaceTool.new()
	pyramid.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var a:=Vector3(1 if i in [1,2] else -1,1 if i in [2,3] else -1,0)
		var b:=Vector3(1 if i in [0,1] else -1,1 if i in [1,2] else -1,0)
		var near_a:=craft.lens+a*.024
		var near_b:=craft.lens+b*.024
		var far_a:=TARGET+a*Vector3(.5*WIDTH,.5*HEIGHT,1.)+Vector3.BACK*.06
		var far_b:=TARGET+b*Vector3(.5*WIDTH,.5*HEIGHT,1.)+Vector3.BACK*.06
		for point:Vector3 in [near_a,near_b,far_b,far_b,far_a,near_a]:
			pyramid.add_vertex(point)
	ray.shader=Beam
	ray.set_shader_parameter("lens",craft.lens)
	ray.set_shader_parameter("target",TARGET)
	shaft.mesh=pyramid.commit()
	shaft.material_override=ray
	shaft.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shaft)

func warm(p:Vector3,r:float,c:Color)->OmniLight3D:
	var lamp:=OmniLight3D.new()
	lamp.light_color=c
	lamp.position=p
	lamp.omni_range=r
	lamp.omni_attenuation=1.5
	lamp.light_specular=.48
	add_child(lamp)
	return lamp

func lighting()->void:
	glow.shader=Halo
	bulb=craft.coat(Props.LIGHT)
	lens=craft.coat(Props.LENS)
	for p in craft.lamps:practical.append(warm(p+Vector3.UP*.129,3.54,Color("ffb563")))
	for side:float in [-1.,1.]:
		var pole:=Vector3(side*3.13,.77,TARGET.z+.47)
		practical.append(warm(pole,4.1,Color("ffb364")))
		var seats:=Vector3(side*2.35,2.73,-1.34)
		practical.append(warm(seats,4.8,Color("ffca80")))
	fill=warm(Props.PROJECTOR+Vector3(.39,.66,.29),2.65,Color("ffbc76"))
	spill=warm(craft.lens+Vector3(0,.15,-.17),3.7,Color("d4e4ff"))
	spill.light_specular=.064
	fill.light_specular=.25
	for points:PackedVector3Array in [craft.bulbs,craft.lamps]:
		var mesh:=QuadMesh.new()
		mesh.size=Vector2.ONE*(.64 if points.size()>6 else 1.36)
		mesh.material=glow
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=mesh
		mm.instance_count=points.size()
		for i in points.size():
			mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,points[i]))
		var batch:=MultiMeshInstance3D.new()
		batch.multimesh=mm
		batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(batch)

func waterline()->void:
	# Dynamic projections aren't part of the town's static reflection atlas.
	# Mirror the actual frame on a narrow strip between pontoon and landing.
	var mesh:=PlaneMesh.new()
	mesh.size=Vector2(9.4,2.52)
	var patch:=MeshInstance3D.new()
	patch.mesh=mesh
	patch.position=Vector3(0,-DECK+.007,-4.12)
	reflected.shader=Water
	reflected.render_priority=3
	var base:=TARGET-patch.position
	reflected.set_shader_parameter("mirror_centre",Vector3(base.x,-base.y,base.z))
	patch.material_override=reflected
	patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(patch)

func dust()->void:
	motes.shader=Halo
	motes.set_shader_parameter("dust",true)
	var mesh:=QuadMesh.new()
	mesh.size=Vector2.ONE*.009
	mesh.material=motes
	var stream:=MultiMesh.new()
	stream.transform_format=MultiMesh.TRANSFORM_3D
	stream.mesh=mesh
	stream.instance_count=124
	var random:=RandomNumberGenerator.new()
	random.seed=63984
	for i in stream.instance_count:
		var t:=random.randf_range(.078,.877)
		var p:=craft.lens.lerp(TARGET,t)+Vector3(random.randf_range(-2.87,2.87),random.randf_range(-1.54,1.54),0)*t
		stream.set_instance_transform(i,Transform3D(Basis.IDENTITY,p))
	var batch:=MultiMeshInstance3D.new()
	batch.multimesh=stream
	batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)

func project(frame:Texture2D)->void:
	if frame==projection:return
	projection=frame
	frame_material.set_shader_parameter("frame_tex",frame)
	ray.set_shader_parameter("frame_tex",frame)
	reflected.set_shader_parameter("frame_tex",frame)

func tick(dt:float,lights:float)->void:
	clock+=dt
	var power:=clampf(lights,.0,1.) if projection else .0
	for m:ShaderMaterial in [frame_material,ray,reflected]:
		m.set_shader_parameter("running",power)
		m.set_shader_parameter("clock",clock)
	shaft.visible=power>.001
	motes.set_shader_parameter("gain",power)
	motes.set_shader_parameter("clock",clock)
	var warmth:=1.-.53*power
	for source in practical:source.light_energy=.68*warmth
	glow.set_shader_parameter("gain",warmth)
	bulb.emission_energy_multiplier=3.12*warmth
	lens.emission_energy_multiplier=3.86*power
	spill.light_energy=.41*power
	fill.light_energy=.36-.09*power
	for i in craft.hubs.size():
		craft.hubs[i].rotation.x+=dt*power*(1.79 if i==0 else 1.53)

func seat(weight:float)->Transform3D:
	# A shallow track around the projector, stopping exactly on the axis
	# of the film. At 42 degrees the image occupies 80% of the frame.
	var t:=clampf(weight,.0,1.)
	var distance:=HEIGHT/(1.6*tan(deg_to_rad(SUMMER_FOV*.5)))
	var eye:=Vector3(2.4*(1.-t)+.64*sin(t*PI),2.44-.34*t,lerpf(4.83,TARGET.z+distance,t))
	var focus:=TARGET+Vector3(-.69,-.61,1.48)*(1.-t)*(1.-t)
	return global_transform*Transform3D(Basis.looking_at(focus-eye),eye)
