extends MultiMeshInstance3D
## Shadow of the first-person walker. This instance lives beside the crowd,
## so disabling pedestrians does not make the player's feet disappear.
const Motion=preload("res://game/residents/motion.gd")
const PoseAtlas=preload("res://game/residents/pose_atlas.gd")
const KIND:=0
const DYE:=4 # Motorists.player
# Measured eye height in the standing and walking clips is 1.71 and 1.67 m.
# Walker puts the camera at 1.66 m, with a small dip on each step.
const SCALE:=.977
const REST:=.219
const REST_OPPOSITE:=.773 # Same support-side choice as Figures.rest_phase.
const TURN_RATE:=7.2
const ONLY:=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
var preview:=false
var _cast
var _motion:=Motion.new()
var _wardrobe:Array[Mesh]=[]
var _book:MeshInstance3D
var _last:=Vector3.INF
var _heading:=.0
var _phase:=REST
var _pace:=.0
var _run:=.0
var _reverse:=false
var _seat:=-1.
var _rise_at:=Vector3.ZERO
var _layer:=-1
var _reading:=.0
var _field
var _floor_y:=.0

func build(parent,figures)->void:
	name="Тень пешехода"
	hide()
	cast_shadow=ONLY
	process_priority=parent.walker.process_priority+1
	_cast=figures
	var source=figures.motion
	if source.enabled:
		# The immutable bind data, sole profiles and image atlases are shared.
		# Only foot contacts and the two history rows belong to this walker.
		_motion.poses=PoseAtlas.new(Motion.WIDTH,1)
		_motion.states=_motion.poses.image
		_motion.texture=ImageTexture.create_from_image(_motion.states)
		for key in ["source","atlas","stride","joints","ankles","soles","heights","variants",
				"walk_samples","stand_samples","sit_samples","run_samples","lower_samples",
				"span","has_walk","enabled"]:
			_motion.set(key,source.get(key))
		_motion.feet.table=source.feet.table
		_motion.props=source.props
		if source.props.has("book"):
			_book=MeshInstance3D.new()
			_book.name="Книга"
			_book.cast_shadow=ONLY
			_book.mesh=figures.sets[source.props.book].mesh
			_book.hide()
			add_child(_book)
	var private_materials:={}
	for layer in figures.seasons:
		# Same middle-detail caster as a close pedestrian. No contact decal.
		var mesh:Mesh=figures.sets[(KIND+layer*figures.variants)*5+3].mesh
		if source.enabled:
			mesh=mesh.duplicate(false)
			for s in mesh.get_surface_count():
				var original:ShaderMaterial=mesh.surface_get_material(s)
				if not private_materials.has(original):
					var material:ShaderMaterial=original.duplicate(false)
					material.set_shader_parameter("resident_state",_motion.texture)
					private_materials[original]=material
				mesh.surface_set_material(s,private_materials[original])
		_wardrobe.append(mesh)
	multimesh=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data=true
	multimesh.instance_count=1
	multimesh.set_instance_transform(0,Transform3D.IDENTITY)
	multimesh.custom_aabb=AABB(Vector3(-.84,-.35,-.92),Vector3(1.68,2.52,1.96))
	parent.add_child(self)

# Motion.reading also calls add for a turning sheet. At shadow-map
# resolution its outline is already covered by the book.
func add(index:int,at:Transform3D,_tint:Color,_who:int)->void:
	if index==_motion.props.book and _reading>.04:
		_book.transform=transform.affine_inverse()*at.scaled_local(Vector3.ONE*_reading)
		_book.show()

func _can_cast(game,w)->bool:
	if game.staging or game.outing.mode!="" or w.town.wheel.embarked>=0:return false
	if game.hud.kind in ["map","notes","album"]:return false
	if not preview and (not game.tour.is_empty() or not w.is_processing()):return false
	return w.get_viewport().get_camera_3d()==w.cam

func _process(dt:float)->void:
	var game=get_parent()
	var w=game.walker
	if not game.ready_ or not _can_cast(game,w):
		if visible:hide()
		_last=Vector3.INF
		return
	var reader:bool=game.hud.kind=="reader"
	var layer:=clothing(_cast.cool,_cast.winter,_cast.seasons)
	# A menu pauses travel, but the book has its own page-turning pose.
	if visible and w.suspended and not reader and not preview and layer==_layer:return
	var field=game.people.snow_contact
	if game.people.level<=0:
		field.begin(w.cam.global_position,game.sky.climate.ground.y)
	update_pose(w,minf(dt,.05),layer,field,reader)

static func clothing(cool:float,winter:float,seasons:int)->int:
	var bias:=fposmod((KIND*16+DYE)*.8873+.157,1.)
	return mini(2 if winter>.16+bias*.65 else 1 if cool>.115+bias*.728 else 0,seasons-1)

func _reset(view:float)->void:
	_motion.feet.previous.clear()
	_motion.feet.current.clear()
	_heading=view
	_phase=REST
	_pace=.0
	_run=.0
	_reverse=false
	_seat=-1.
	_reading=.0

func _turn(target:float,dt:float)->void:
	var turning:=angle_difference(_heading,target)
	var rate:=minf(TURN_RATE*dt,absf(turning)*(1.-exp(-dt*17.)))
	_heading=wrapf(_heading+signf(turning)*rate,-PI,PI)

func _walk(delta:Vector2,view:float,dt:float)->void:
	# Use displacement after collision resolution. Pressing W against a wall
	# should not make the person run on the spot.
	var metres:=delta.length()
	var speed:=metres/maxf(.0001,dt)
	var target:=view
	if speed>.068:
		var travel:=atan2(delta.x,delta.y)
		# Hysteresis keeps a sideways step from reversing on each yaw sample.
		var along:=cos(travel-view)
		if absf(along)>.177:_reverse=along<.0
		target=travel+(PI if _reverse else .0)
	_turn(target,dt)
	_pace=move_toward(_pace,smoothstep(.04,1.09,speed),5.74*dt)
	_run=move_toward(_run,smoothstep(2.64,4.16,speed),4.85*dt)
	if speed>.01:
		var stride:float=_cast.stride(KIND,_run)*SCALE
		var forward:=Vector2(sin(_heading),cos(_heading))
		_phase=fposmod(_phase+delta.dot(forward)/stride,1.)
	elif _pace<=.001:
		_phase=REST if _phase<.5 else REST_OPPOSITE
		_reverse=false

# Per-foot solver callback. The general pedestrian sampler chooses the
# lower walkway at a bridge. Retest a discontinuity with the player's
# floor, so we stay on either the crossing or the path underneath it.
func height(q:Vector2)->float:
	var support:float=_field.height(q)
	if absf(support-_floor_y)<.37:return support
	var dry:float=_field.world.ground(q.x,q.y)
	var floor_here:float=dry+_field.town.lift(q.x,q.y,_floor_y)
	return _field.height(q,floor_here)

func update_pose(w,dt:float,layer:int,field,reader:bool)->void:
	var view:float=wrapf(w.yaw+PI,-PI,PI)
	var at:Vector3=w.position
	var seated:bool=not w.seat.is_empty()
	var rising:bool=not seated and _seat>=.0 and w.blend>.0 and _rise_at.distance_to(at)<1.76
	var cut:bool=not _last.is_finite() or not rising and _last.distance_squared_to(at)>.81
	if cut:_reset(view)
	var delta:=Vector2(at.x-_last.x,at.z-_last.z) if not cut else Vector2.ZERO
	_last=at
	if layer!=_layer:
		_layer=layer
		multimesh.mesh=_wardrobe[layer]
	var action:={"mode":"walk","dt":dt}
	if seated:
		var b:Dictionary=w.seat
		var blend:=smoothstep(.0,1.,w.blend)
		if cut and blend>.95:_heading=atan2(b.dx,b.dz)
		else:_turn(atan2(b.dx,b.dz),dt)
		at=at.lerp(Vector3(b.x,b.y,b.z),blend)
		_rise_at=at
		_seat=smoothstep(.16,1.,w.blend)
		_run=.0
		_pace=.0
	elif rising:
		_seat=maxf(.0,_seat-dt*2.85)
		at=at.lerp(_rise_at,smoothstep(.0,1.,_seat))
		if _seat<=.0:_seat=-1.
	else:
		_seat=-1.
	if _seat>=.0:
		action.mode="sit"
		action.sit=_seat
	else:
		_walk(delta,view,dt)
		if field and not w.on_tower:
			_field=field
			_floor_y=at.y
			at.y=field.height(Vector2(at.x,at.z),at.y)
			action.ground=self
		at.y+=.006
		action.run=_run
	action.gaze=angle_difference(_heading,view)
	action.pitch=w.pitch
	_reading=move_toward(_reading,1. if reader else .0,dt*3.1)
	if _book:
		_book.hide()
		if _reading>.001:
			action.mode="read"
			action.amount=_reading
			action.gaze=.0
			action.pitch=.0
	transform=Transform3D(Basis(Vector3.UP,_heading).scaled(Vector3.ONE*SCALE),at)
	var dye:=KIND*16+DYE+512*layer+(4096 if _seat>=.5 else 0)
	var data:=Color(_phase,dye,_pace,.0)
	if _motion.enabled:
		_motion.begin()
		data=_motion.draw(self,data,transform,KIND,DYE,layer,1,action,_seat>=.5,true)
		_motion.finish()
	multimesh.set_instance_custom_data(0,data)
	show()
