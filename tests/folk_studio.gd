extends SceneTree
## Lightweight close inspection without loading the city or user state.
## --script res://tests/folk_studio.gd -- label "0,face,15;2,body,40,1,1;5,hand,60"
## Columns: ID, shot, angle, season [0–2], palette [0–15], detail [0–2],
## phase (negative for rest), rain [0–1], optional activity such as selfie
## or point. Optional columns 10 to 12 control jaw opening, lip width and
## smile for close-ups, e.g. 25,face,-43,0,3,0,-1,0,talk,.9,-.08,.14
## The wardrobe shot shows four palettes of the same model.
## Use distance to compare LODs at 29.5 and 9.5 m. Winter shows pack straps from behind.
## Use 'stroll' or 'linger' for the free arms of residents close to the player.
## Append @sun, @shade, @snow or @dusk as the last comma-separated field
## for a street-lighting test with the in-game reconstruction scale.
## Use 'talking' and 'street' for a 68 degree lens at 1.15 and 2.85 metres.
## To inspect live expressions see tests/face_studio.gd and the perform option.
## Files go under build/folk/.

var figures:=preload("res://game/citizens.gd").new()
var lens:=Camera3D.new()
var stage:=Node3D.new()

func _initialize()->void:
	call_deferred("test")

func test()->void:
	root.add_child(stage)
	stage.add_child(lens)
	lens.near=.023
	lens.fov=27.
	root.msaa_3d=Viewport.MSAA_4X
	root.use_taa=false
	var we:=WorldEnvironment.new()
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("858e93")
	env.tonemap_mode=Environment.TONE_MAPPER_AGX
	env.tonemap_white=6.
	env.tonemap_exposure=1.021
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("dae7fb")
	env.ambient_light_energy=.71
	env.ssao_enabled=true
	env.ssao_radius=.47
	env.ssao_intensity=1.74
	env.ssao_light_affect=.26
	we.environment=env
	stage.add_child(we)
	var light:=DirectionalLight3D.new()
	stage.add_child(light)
	light.look_at_from_position(Vector3(.666,1.,1.),Vector3.ZERO)
	light.light_color=Color("fff0d9")
	light.light_energy=2.7
	light.light_angular_distance=2.
	light.shadow_enabled=true
	light.directional_shadow_max_distance=16.
	light.shadow_normal_bias=.886
	var rim:=DirectionalLight3D.new()
	stage.add_child(rim)
	rim.look_at_from_position(Vector3(-.25,.25,-.6),Vector3.ZERO)
	rim.light_color=Color("cbe4fa")
	rim.light_energy=1.8
	var floor_node:=MeshInstance3D.new()
	floor_node.mesh=PlaneMesh.new()
	floor_node.mesh.size=Vector2(38.,38.)
	floor_node.material_override=StandardMaterial3D.new()
	floor_node.material_override.albedo_color=Color("65615d")
	stage.add_child(floor_node)
	var args:=OS.get_cmdline_user_args()
	if args.size()!=2 or not args[0].is_valid_filename():
		push_error("Expected a label and list of shots")
		quit(1)
		return
	var dir:="res://build/folk/"
	DirAccess.make_dir_recursive_absolute(dir)
	for frame in 6:await process_frame
	var kinds:=[RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED,RenderingServer.RENDERING_INFO_BUFFER_MEM_USED]
	var before:=kinds.map(func(k):return RenderingServer.get_rendering_info(k))
	var start:=Time.get_ticks_msec()
	figures.build(stage)
	var spent:=Time.get_ticks_msec()-start
	for i in 6:await process_frame
	print("Models ",figures.variants,", ",spent," ms, textures %.1f MB, buffers %.1f MB"%range(2).map(func(i):return (RenderingServer.get_rendering_info(kinds[i])-before[i])/1048576.))
	if args[1].begins_with("perform,"):
		await preload("res://tests/face_studio.gd").new().take(self,dir,args[0],args[1])
		quit()
		return
	if args[1]=="distance":
		if not check_straps():
			quit(1)
			return
		await distance_test(dir,args[0])
		return
	var seq:=0
	var previous:="studio"
	for spec in args[1].split(";",false):
		var fields:=spec.split(",")
		var profile:="studio"
		if fields[-1].begins_with("@"):
			profile=fields[-1].substr(1)
			fields=fields.slice(0,fields.size()-1)
		if previous!=profile:
			exposure(profile,env,light,rim,floor_node)
			previous=profile
		var id:=int(fields[0])
		var shot:=fields[1]
		var angle:=deg_to_rad(float(fields[2])) if fields.size()>2 else .0
		var season:=int(fields[3]) if fields.size()>3 else 0
		var dye:=int(fields[4]) if fields.size()>4 else (id+1)%16
		var detail:=int(fields[5]) if fields.size()>5 else 0
		var phase:=float(fields[6]) if fields.size()>6 else -1.
		var action:={}
		if fields.size()>8 and not fields[8].is_empty():
			action={"mode":fields[8],"amount":1.,"time":1.04,"gaze":.0,"pitch":.0}
			if fields[8] in ["stroll","linger"]:
				# The free arms and weight shifts a resident has near the player.
				action.merge({"mode":"walk" if fields[8]=="stroll" else "idle","freedom":1.,"clock":2.3+phase,
					"speed":1.24 if fields[8]=="stroll" else .0,"dt":1./30.},true)
		if fields.size()>9:
			action.mouth=Vector2(float(fields[9]),float(fields[10]) if fields.size()>10 else .0)
			action.smile=float(fields[11]) if fields.size()>11 else .57
			action.speaking=1.
		figures.cool=1. if season>0 else .0
		figures.winter=1. if season>1 else .0
		figures.rain=float(fields[7]) if fields.size()>7 else .0
		assert(id>=0 and id<figures.variants and shot.is_valid_filename())
		var height:=figures.heights[id]
		lens.fov=27.
		var view:=height*.5
		var dist:=height*2.34
		var side:=.0
		var seat:=shot=="sit"
		var count:=1
		match shot:
			"face":view=height*.92;dist=.762
			"talking":lens.fov=68.;view=height*.84;dist=1.15
			"street":lens.fov=68.;view=height*.65;dist=2.85;count=4
			"group":lens.fov=68.;view=height*.62;dist=6.9;count=8
			"head":view=height*.84;dist=1.47
			"half":view=height*.72;dist=height*1.35
			"eyes":view=height*.928;dist=.483
			"hand":view=height*.456;dist=.755;side=height*(-.123*cos(angle)+.035*sin(angle))
			"chest":view=height*.679;dist=1.542
			"waist":view=height*.505;dist=1.478
			"boots":view=height*.174;dist=1.425
			"shoe":view=height*.096;dist=1.31
			"sit":view=.78;dist=3.45
			"row","wardrobe":view=.98;dist=5.1;count=4
		lens.position=Vector3(side,view,dist)
		figures.reset()
		for j in count:
			var kind:=id if shot=="wardrobe" else (id+j)%figures.variants
			var pos:=Vector3((j-.5*(count-1))*.69,.006,.0)
			figures.draw(pos,angle,fposmod(phase+j*.184,1.),kind,(dye+j*3)%16,1.,1. if phase>=0. else .0,.0,detail,seat,kind+j*figures.variants,action)
		figures.show()
		for frame in (4 if profile=="studio" else 12):await process_frame
		await RenderingServer.frame_post_draw
		var image:=root.get_texture().get_image()
		var result:=image.save_jpg(dir+"%s_%02d_%02d_%s.jpg"%[args[0],seq,id,shot],.978)
		assert(result==OK)
		seq+=1
	print("Studio shots ",seq)
	quit()


# The two winter packs used to lose their lower attachments in the
# medium mesh. Compare the drawn triangles, excluding unused PED4 points.
func strap_positions(kind:int,level:int)->PackedVector3Array:
	var set_id:=(2*figures.variants+kind)*5+level
	var surface:=figures.sets[set_id].mesh.surface_get_arrays(0)
	var positions:PackedVector3Array=surface[Mesh.ARRAY_VERTEX]
	var materials:PackedVector2Array=surface[Mesh.ARRAY_TEX_UV2]
	var indices:PackedInt32Array=surface[Mesh.ARRAY_INDEX]
	var result:=PackedVector3Array()
	var h:float=figures.heights[kind]
	for i in indices:
		if materials[i]!=Vector2(-1.,8.):continue
		if positions[i].z<-.035*h and positions[i].y>.54*h:result.append(positions[i])
	return result

func check_straps()->bool:
	for kind:int in [24,26]:
		var points:=strap_positions(kind,0)
		if points.is_empty() or points!=strap_positions(kind,1):
			push_error("Missing winter backpack webbing on model %d"%kind)
			return false
		print("Backpack ",kind," matching strap corners ",points.size())
	return true


## Compare successive mesh levels at a fixed player distance and eye height,
## using default in-game antialiasing and the two on-foot fields of view.
func distance_test(folder:String,label:String) -> void:
	root.msaa_3d=Viewport.MSAA_DISABLED
	root.scaling_3d_mode=Viewport.SCALING_3D_MODE_FSR2
	root.scaling_3d_scale=.72
	root.fsr_sharpness=1.
	for node in stage.get_children():
		if node is DirectionalLight3D:node.directional_shadow_max_distance=54.
	lens.near=.06
	lens.far=14000.
	lens.position=Vector3(0.,1.66,0.)
	var people:=[22,3,11,17,7,0,24]
	var packs:=[24,26,23,25,27,6,18]
	var palettes:=[13,4,14,14,3,5,7]
	for distance in [29.5,9.5]:
		var high:=figures.level_at(distance*distance)
		for fov in [68.,30.]:
			lens.fov=fov
			var pitch:=.96 if distance>20. else .672
			var pairs:=4 if fov==30. and distance<20. else people.size()
			for season in 3:
				figures.cool=1. if season>0 else .0
				figures.winter=1. if season==2 else .0
				figures.reset()
				for j in pairs:
					for lod in 2:
						var kind:int=packs[j] if season==2 else people[j]
						var x:float=(float(2*j+lod)-float(pairs)+.5)*pitch
						var z:float=-sqrt(distance*distance-x*x)
						var pos:=Vector3(x,.006,z)
						var heading:=atan2(-x,-z)+(PI-.287 if season==2 else (0. if j<4 else .61))
						figures.draw(pos,heading,.12,kind,palettes[j],1.,.0,.0,high-1+lod,false,2*j+lod)
				figures.show()
				# Let temporal reconstruction settle after swapping the entire cast.
				for frame in 28:await process_frame
				await RenderingServer.frame_post_draw
				var image:=root.get_texture().get_image()
				var f:=.5*image.get_height()/tan(deg_to_rad(fov*.5))
				var w:=mini(image.get_width()/2,ceili(7.6*pitch*f/(distance-.08*distance)))
				var above:=ceili(.43*f/distance)+8
				var h:=above+ceili(2.07*f/distance)+8
				var start:=Vector2i(image.get_width()/2-w,image.get_height()/2-above)
				var crop:=image.get_region(Rect2i(start,Vector2i(w*2,h)))
				var path:=folder+"%s_%d_%d_%d.png"%[label,int(distance),int(fov),season]
				var result:=crop.save_png(path)
				assert(result==OK)
				print(path," ",crop.get_size())
	quit()

# Comparable morning, overcast, snow and dusk conditions. Use the same
# directional colour samples, ambient fill and exposure ranges as game/sky.gd.
func exposure(profile:String,env:Environment,key:DirectionalLight3D,rim:DirectionalLight3D,floor_node:MeshInstance3D)->void:
	var studio:=profile=="studio"
	var wintry:=profile=="snow"
	var sunset:=profile=="dusk"
	var shaded:=profile=="shade"
	var sky_color:="858e93" if studio else "c3d0de" if wintry else "53677b" if sunset else "a4c1db"
	var tone:="dae7fb" if studio else "d3deeb" if wintry else "8e9fbd" if sunset else "bac8d9"
	var source:=Vector3(.666,1.,1.) if studio else Vector3(.84,.245,-.65) if sunset else Vector3(.83,.82,-.38)
	if wintry:source=Vector3(-.84,.49,.53)
	env.background_color=Color(sky_color)
	env.ambient_light_color=Color(tone)
	env.ambient_light_energy=.71 if studio else .61 if wintry else .21 if sunset else .395
	env.tonemap_exposure=1.021 if studio else 1.26 if wintry else 1.15 if sunset else .98
	env.ssao_radius=.47 if studio else 1.23
	env.ssao_intensity=1.74 if studio else 1.85
	env.ssao_power=1.50 if studio else 1.57
	env.ssao_light_affect=.26 if studio else .185
	env.ssao_detail=.5 if studio else .78
	env.adjustment_enabled=not studio
	env.adjustment_saturation=.99 if wintry or sunset else 1.045
	key.look_at_from_position(source,Vector3.ZERO)
	key.light_color=Color("fff0d9" if studio else "f5f7ff" if wintry else "ffb87c" if sunset else "ffedd3")
	key.light_energy=2.7 if studio else 1.53 if wintry else 2.02 if sunset else .0 if shaded else 3.45
	key.light_angular_distance=2. if studio else 4.1 if wintry else .69
	key.shadow_normal_bias=.886 if studio else 1.4
	rim.visible=studio
	floor_node.material_override.albedo_color=Color("eceff5" if wintry else "65615d")
	root.msaa_3d=Viewport.MSAA_4X if studio else Viewport.MSAA_DISABLED
	root.scaling_3d_mode=Viewport.SCALING_3D_MODE_BILINEAR if studio else Viewport.SCALING_3D_MODE_FSR2
	root.scaling_3d_scale=1. if studio else .72
	root.fsr_sharpness=1.
	root.use_debanding=not studio
