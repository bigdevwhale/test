extends Node3D
## Leninogorsk: a walk from Lenin Avenue & Alleya Neftyanikov past the Oil Monument and Cascade of Ponds up to the White Rotunda.
var world := World.new()
var court_pages:=preload("res://game/nature/court_pages.gd").new()
var grounding:=preload("res://game/nature/site_shadow.gd").new()
var flora := Flora.new()
var town := Town.new()
var sky := Sky3D.new()
var mirrors:=preload("res://game/nature/city_reflection.gd").new()
var rainfall:=preload("res://game/nature/precipitation.gd").new()
var walker := Walker.new()
var outing:=preload("res://game/leisure/outing.gd").new()
var sound := Sound.new()
var life := Life.new()
var people:=preload("res://game/people.gd").new()
var staging:=false
var figures:=preload("res://game/citizens.gd").new()
var motorists:=preload("res://game/residents/motorists.gd").new()
var personal_shadow:=preload("res://game/residents/walker_shadow.gd").new()
var hud := Hud.new()
var cinema:=preload("res://game/stories/journey.gd").new()
var seen := {}
var neighbour_notes:Dictionary={}
var neighbour_target:=""
var map_goal:Dictionary={}
var sketches:Dictionary={}
var photo_notes:Dictionary={}
var recent_topics:Array=[]
const WalkSave=preload("res://game/leisure/walk_save.gd")
var save_warning:=false
var parent_screen:=""
signal picture_ready(image:Image)
var grabbing:=false
var capturing:=false
var opt := {"hour": 18.3, "music": 0.6, "world": 0.8, "mouse": 1.0, "fov": 68.0, "quality": 1, "flow": 1, "people": 2, "season": 1, "weather": 0}
var ready_ := false
var tick := 0.0
var near: Dictionary = {}
var wood := 0.0
var sit_t := 0.0
var shot_due := ""
var near_ride := false
var near_tower := false
var tour := PackedStringArray()
var focused:=true
var preview_log:=""
var preview_timestamp:=0
var preview_poll:=0.

func _release_preview(dt:float)->bool:
	if preview_log.is_empty():return false
	preview_poll+=dt
	if preview_poll<.73:return false
	preview_poll=0.
	if FileAccess.get_modified_time(preview_log)>preview_timestamp:
		print("Ending off-screen preview because a game has started")
		get_tree().quit(75)
		return true
	return false

# A close request may arrive between loading screens. SceneTree only
# owns the children already attached at that point. Remember the nodes
# this scene constructed, before assigning any external references.
var boot_nodes:=PackedInt64Array()

func remember_boot_nodes(component:Object,visited:Dictionary)->void:
	var id:=component.get_instance_id()
	if visited.has(id):return
	visited[id]=true
	if component is Node and component!=self:boot_nodes.append(id)
	for field:Dictionary in component.get_property_list():
		if not (field.usage & PROPERTY_USAGE_SCRIPT_VARIABLE):continue
		var member:Variant=component.get(field.name)
		if member is Node or (member is RefCounted and not member is Resource):
			remember_boot_nodes(member,visited)

static func load_elapsed(label:String,started:int)->void:
	print("%s %d ms"%[label,Time.get_ticks_msec()-started])

func _ready() -> void:
	remember_boot_nodes(self,{})
	for a in OS.get_cmdline_user_args(): if a.begins_with("shots="): tour = a.trim_prefix("shots=").split(";")
	if not tour.is_empty() and OS.has_environment("LN_STUDIO_LOG"):
		preview_log=OS.get_environment("LN_STUDIO_LOG")
		preview_timestamp=int(OS.get_environment("LN_STUDIO_START"))
	hud.main=self
	add_child(hud)
	var screen:=preload("res://game/opening.gd").new()
	hud.black.add_child(screen)
	var display:=DisplayServer.get_name()!="headless"
	var report:Callable=screen.progress if display and (tour.is_empty() or tour[0]=="load") else Callable()
	await get_tree().process_frame
	await get_tree().process_frame
	load_save()
	town.streets=preload("res://game/leisure/traffic.gd").new()
	sky.climate.restore(opt)
	town.draft(tour)
	var bake:=not tour.is_empty() and tour[0]=="cache"
	# The dummy renderer does not reliably allocate mesh RIDs from two
	# threads at once. Keep the parallel preload for all graphical launches.
	if display:town.request_tiles(bake)
	var t0:=Time.get_ticks_msec()
	world.read()
	if display:
		grounding.setup(world.tex)
		court_pages.setup(world.tex)
	screen.progress(3.,"Рельеф и улицы")
	await get_tree().process_frame
	world.land()
	if display:world.snowpack.pages.setup(world,world.snowpack.registered)
	add_child(world)
	screen.progress(5.,"Озёра и берега")
	await get_tree().process_frame
	world.ponds()
	load_elapsed("land",t0)
	screen.progress(6.,"Деревья и травы")
	await get_tree().process_frame
	flora.world=world
	add_child(flora)
	quality(int(opt.quality))
	await flora.build(report)
	load_elapsed("flora",t0)
	await get_tree().process_frame
	town.world=world
	town.hedge=flora.hedge()
	add_child(town)
	if not display:town.request_tiles(bake)
	await town.build(report)
	town.festive=preload("res://game/nature/winter_city.gd").new(town)
	town.festive.build()
	mirrors.setup(town)
	load_elapsed("town",t0)
	screen.progress(94.,"Небо и тени")
	await get_tree().process_frame
	add_child(sky)
	sky.build(world.tex.noise_tex)
	if display:sky.ground_mist(world.tex)
	add_child(rainfall)
	rainfall.build(world)
	mirrors.surfaces.append(rainfall.film.material_override)
	quality(int(opt.quality))
	sky.mat.set_shader_parameter("samples",[14,26,38][int(opt.quality)])
	sky.set_hour(opt.hour,true)
	town.festive.update(sky.climate.months.w,sky.night)
	life.world=world
	add_child(life)
	life.build()
	figures.build(life)
	motorists.build(self,figures)
	add_child(sound)
	# Start on Alleya Neftyanikov / Prospekt Lenina looking straight NE across the red-and-white flowerbeds at the 33 m Oil Monument
	walker.world = world; walker.flora = flora; walker.town = town; add_child(walker); walker.put(291.96, 299.04, -0.761, 0.02)
	if display and RenderingServer.get_rendering_device()!=null:
		var lens:=Compositor.new()
		lens.compositor_effects=[preload("res://game/nature/highlight_rolloff.gd").new()]
		walker.cam.compositor=lens
	add_child(outing)
	outing.setup(self)
	people.build(walker,figures)
	add_child(cinema)
	cinema.setup(self)
	personal_shadow.build(self,figures)
	outing.fx.rang.connect(people.ring)
	walker.step.connect(world.snowpack.marks.walk.bind(walker))
	walker.step.connect(sound.step); walker.sat.connect(on_sit); walker.stood.connect(func() -> void: sound.play("stand"); hud.say(""))
	sound.spring.position = Vector3(-618.70, world.ground(-618.70, -234.49) + 0.8, -234.49); for k in opt: setting(k, opt[k], false)
	screen.progress(95.,"Вид с набережной")
	flora.follow(walker.position)
	await get_tree().process_frame
	if display:
		await RenderingServer.frame_post_draw
		screen.progress(96.,"Дальние холмы")
		await flora.far_trees(report)
	load_elapsed("far trees",t0)
	screen.progress(100.,"Выберите начало прогулки")
	for i in 4:await get_tree().process_frame
	create_tween().tween_property(screen,"modulate:a",0.,1.16).finished.connect(screen.queue_free)
	ready_ = true
	boot_nodes.clear()
	if town.capture_tiles:
		get_tree().quit(0 if town.bake_ok else 1)
	elif not tour.is_empty() and tour[0]=="load":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("res://build/loading.jpg",.94)
		get_tree().quit()
	elif tour.is_empty():
		hud.home(true)
		hud.reveal()
	elif tour[0] == "walk": test_walk()
	elif tour[0]=="dest":test_destinations()
	elif tour[0]=="birds":get_tree().quit(preload("res://tests/birds.gd").run(walker,life.waterbirds))
	elif tour[0]=="flow":get_tree().quit(preload("res://tests/footways.gd").simulate(walker,people))
	elif tour[0]=="people":get_tree().quit(preload("res://tests/footways.gd").verify(walker,people))
	elif tour[0]=="checks":
		# One launch for four checks. The crowd test moves the player, it goes last.
		var failed:=0
		for row:Array in [["people",func()->int:return preload("res://tests/footways.gd").verify(walker,people)],
				["birds",func()->int:return preload("res://tests/birds.gd").run(walker,life.waterbirds)],
				["traffic",func()->int:return preload("res://tests/traffic.gd").run(town)],
				["flow",func()->int:return preload("res://tests/footways.gd").simulate(walker,people)]]:
			var result:int=row[1].call()
			print("CHECK %s exit %d"%[row[0],result])
			if result!=0:failed+=1
		print("CHECKS DONE, failed %d"%failed)
		get_tree().quit(mini(failed,1))
	elif tour[0]=="snow_contact":get_tree().quit(await preload("res://tests/snow_contact_city.gd").new().run(self))
	elif tour[0]=="evening":get_tree().quit(preload("res://tests/street_evening.gd").new().run(self))
	elif tour[0]=="night_light":get_tree().quit(await preload("res://tests/street_night.gd").new().run(self))
	elif tour[0]=="rain_lake":get_tree().quit(await preload("res://tests/lake_rain.gd").new().run(self))
	elif tour[0] in ["obstacles","walkways"]:get_tree().quit(preload("res://tests/footways.gd").export_static(town,flora,tour[0]=="obstacles"))
	elif tour[0]=="audit":get_tree().quit(await preload("res://tests/render_audit.gd").new().run(self))
	elif tour[0]=="outings":get_tree().quit(await preload("res://tests/outings.gd").new().run(self))
	elif tour[0]=="attention":get_tree().quit(await preload("res://tests/street_attention.gd").new().run(self))
	elif tour[0]=="stories":get_tree().quit(await preload("res://tests/street_stories.gd").new().run(self))
	elif tour[0]=="encounters":get_tree().quit(await preload("res://tests/street_encounters.gd").new().run(self))
	elif tour[0]=="photo_journey":get_tree().quit(preload("res://tests/photo_journey.gd").new().run(self))
	elif tour[0]=="birds_city":get_tree().quit(await preload("res://tests/street_feeding.gd").new().run(self))
	elif tour[0]=="music_city":get_tree().quit(await preload("res://tests/street_performance.gd").new().run(self))
	elif tour[0]=="games":get_tree().quit(await preload("res://tests/street_games.gd").new().run(self))
	elif tour[0]=="crossings":get_tree().quit(await preload("res://tests/crosswalk_city.gd").new().run(self))
	elif tour[0]=="neighbours":
		var problems:int=await preload("res://tests/residents.gd").new().run(self)
		problems+=await preload("res://tests/street_album.gd").new().run(self)
		get_tree().quit(mini(problems,1))
	elif tour[0]=="album_city":get_tree().quit(await preload("res://tests/street_album.gd").new().run(self))
	elif tour[0]=="film_city":get_tree().quit(await preload("res://tests/street_film.gd").new().run(self))
	elif tour[0]=="routes":get_tree().quit(preload("res://tests/neighbour_routes.gd").new().run(self))
	elif tour[0]=="residents":get_tree().quit(await preload("res://tests/residents.gd").new().run(self))
	elif tour[0]=="cadence":get_tree().quit(await preload("res://tests/cadence.gd").new().run(self))
	elif tour[0]=="scaler":get_tree().quit(await preload("res://tests/scaler.gd").new().run(self))
	elif tour[0]=="lights":
		var probe:=load("res://tests/lighting.gd") as GDScript
		if not probe or not probe.can_instantiate():get_tree().quit(1)
		else:get_tree().quit(await probe.new().run(self))
	elif tour[0]=="highlights":get_tree().quit(await preload("res://tests/highlights.gd").new().run(self))
	elif tour[0]=="traffic":get_tree().quit(preload("res://tests/traffic.gd").run(town))
	else: hud.black.hide(); run_tour()

func quality(q: int) -> void:
	rainfall.detail(q)
	flora.ranges([23.,40.,50.][q],[75.,130.,137.][q])
	var view:=get_viewport()
	# FSR 2 replaces the temporal filter as well as the scaler. At about two
	# thirds of the resolution it still resolves finer leaves than native TAA did.
	var temporal:=not OS.has_environment("LN_SIMPLE_AA")
	view.use_taa=false
	view.scaling_3d_mode=Viewport.SCALING_3D_MODE_FSR2 if temporal else Viewport.SCALING_3D_MODE_BILINEAR
	view.fsr_sharpness=1.
	view.msaa_3d=Viewport.MSAA_DISABLED if temporal else [Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][q]
	view.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA if q==0 and not temporal else Viewport.SCREEN_SPACE_AA_DISABLED
	flora.density=[.5,1.,1.8][q]
	# Separate leaves on the nearest trees: none, four trees, six trees.
	flora.fine.active=q>0
	flora.fine.level=[0,4,6][q]
	view.scaling_3d_scale=[.55,.72,.9][q] if temporal else [.8,1.,1.][q]
	preload("res://game/nature/local_shadows.gd").atlas(view,q)
	if town.lamp_halos:town.lamp_halos.detail(q)
	RenderingServer.directional_shadow_atlas_set_size([2048,4096,4096][q],true)
	# The penumbra samples rotate every frame and settle in the temporal
	# filter, so a few of them give the same soft edge as many.
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW,RenderingServer.SHADOW_QUALITY_SOFT_LOW,RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][q] if temporal else RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
	RenderingServer.screen_space_roughness_limiter_set_active(true,.299,.212)
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_HIGH if q==2 else RenderingServer.ENV_SSAO_QUALITY_MEDIUM,true,.62,2,29.,73.)
	RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_HIGH if q==2 else RenderingServer.ENV_SSIL_QUALITY_MEDIUM,true,.59,2,24.,59.)
	sky.env.volumetric_fog_enabled=q>0
	# Glass, puddles and the lake compute their own view-dependent reflections.
	# Another screen-space pass over opaque surfaces also catches distant lamps.
	sky.env.ssr_enabled=false
	sky.env.ssao_enabled=q>0
	sky.env.ssao_radius=1.167
	sky.env.ssao_power=1.578
	sky.env.ssao_intensity=1.87
	sky.env.ssao_light_affect=.178
	sky.env.ssao_detail=.953
	sky.env.ssao_sharpness=.701
	sky.env.ssil_enabled=q>0
	sky.env.ssil_radius=3.17
	sky.env.ssil_intensity=1.29
	sky.env.ssil_sharpness=.763
	sky.env.ssil_normal_rejection=.773
	sky.moon_quality=q
	sky.moon.directional_shadow_max_distance=[36.,49.,72.][q]
	sky.sun.directional_shadow_max_distance=[112.,151.,184.][q]
	sky.sun.directional_shadow_split_1=.041
	sky.sun.directional_shadow_split_2=.121
	sky.sun.directional_shadow_split_3=.394
	sky.sun.shadow_normal_bias=.851
	sky.sun.shadow_bias=.022
	world.water_material.set_shader_parameter("reflections", q > 0)
	if town.mats.has("pw_pool"):town.mats.pw_pool.set_shader_parameter("reflections",q>0)
	if town.mats.has("autoglass"):town.mats.autoglass.set_shader_parameter("reflections",q>0)
	if ready_:
		sky.mat.set_shader_parameter("samples",[14,26,38][q])
		flora.meadow()

func setting(k: String, v: float, save := true) -> void:
	opt[k] = v
	if ready_ and k in ["hour","season","weather"]:people.preview_schedule=true
	match k:
		"hour": sky.set_hour(v, true)
		"season","weather":
			sky.climate.configure(int(opt.season),int(opt.weather))
		"music": AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(maxf(v, 0.0001)))
		"world": AudioServer.set_bus_volume_db(AudioServer.get_bus_index("World"), linear_to_db(maxf(v, 0.0001)))
		"mouse": walker.sens = 0.0021 * v
		"fov": walker.fov = v
		"people":
			people.level=int(v)
			people.reset()
		"quality": if save: quality(int(v))
	if save: store()

func store() -> void:
	if not tour.is_empty(): return
	sky.climate.store(opt)
	opt.hour=hud.front.base_hour if hud.kind=="title" else sky.hour
	cinema.saved_sky(opt)
	var data:={"opt":opt,"seen":seen,"notes":people.social.tips.saved,"goal":people.social.tips.active,
		"pin":people.social.tips.checkpoint(),"sketches":sketches,"photo_notes":people.social.moments.progress,
		"stories":people.social.secrets.progress,"novellas":cinema.journal.checkpoint(),"topics":people.social.tales.heard.keys()}
	var error:=WalkSave.write(data)
	if error!=OK and not save_warning:
		push_warning("Saving walk.json failed: "+error_string(error))
		if ready_:hud.say("Не удалось сохранить прогулку. Проверьте свободное место на диске.")
	save_warning=error!=OK

func load_save() -> void:
	if not tour.is_empty():
		opt.flow=0
		if OS.has_environment("LN_RENDER_QUALITY"):
			opt.quality=clampi(int(OS.get_environment("LN_RENDER_QUALITY")),0,2)
		return
	var j:=WalkSave.read()
	if j.get("opt") is Dictionary:WalkSave.apply(opt,j.opt)
	if j.get("seen") is Dictionary:
		for title in j.seen:
			if j.seen[title] is bool and j.seen[title]:seen[title]=true
	if j.get("notes") is Dictionary:neighbour_notes=j.notes
	if j.get("stories") is Dictionary:people.social.secrets.restore(j.stories)
	if j.get("novellas") is Dictionary:cinema.journal.restore(j.novellas)
	if j.get("topics") is Array:recent_topics=j.topics
	if j.get("goal") is String:neighbour_target=j.goal
	if j.get("pin") is Dictionary:map_goal=j.pin
	if j.get("photo_notes") is Dictionary:photo_notes=j.photo_notes
	if j.get("sketches") is Dictionary:
		for title in j.sketches:
			if j.sketches[title] is bool and j.sketches[title]:sketches[title]=true

func on_sit(b: Dictionary) -> void:
	if not tour.is_empty(): return
	sound.play("sit"); sit_t = 0.0; if b.name != "": hud.title(b.name)
	shot_due=b.name if b.name!="" and not seen.has(b.name) else ""

func frame_rate() -> void:
	if not tour.is_empty() or not ready_:return
	# Keep the OS event loop responsive while the window is in the background.
	Engine.max_fps=12 if not focused else (40 if walker.suspended else 0)

func pause(on: bool) -> void:
	people.buskers.music.pause(on)
	if on:
		people.feeding.cancel()
		people.social.hush()
		people.social.overlay.hide()
	walker.suspended = on
	frame_rate()
	walker.active = not on
	if tour.is_empty():Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED

func travel(place: Dictionary) -> void:
	var p: Vector2 = place.point
	if not p.is_finite():return
	var first_step:=parent_screen=="title"
	parent_screen=""
	hud.close()
	shot_due=""
	sit_t=0.
	near={}
	near_tower=false
	near_ride=false
	tick=-1.
	walker.put(p.x,p.y,place.yaw,place.pitch)
	people.reset()
	flora.follow(walker.position)
	town.lamp_halos.step(walker.cam.global_position,sky.night)
	hud.say("")
	pause(false)
	hud.title(place.title)
	outing.travel_hint()
	if first_step:cinema.post.intro()

func command(c: String) -> void:
	if c=="back":
		if parent_screen in ["pause","title"]:
			var page:=parent_screen
			parent_screen=""
			hud.home(page=="title",hud.kind)
			return
		c="go"
	if hud.kind in ["pause","title"] and c in ["map","stories","menu","activities","album","notes","garage"]:
		parent_screen=hud.kind
		hud.close()
	if c in ["go","walk","bike","rest","fish","car","reader"]:parent_screen=""
	match c:
		"walk":
			hud.close()
			pause(false)
			hud.title("Аллея Нефтяников",2.4)
			outing.travel_hint()
			cinema.post.intro()
		"letter":
			parent_screen=""
			hud.close()
			pause(false)
			cinema.post.pad=cinema.pad
			cinema.post.intro(true)
		"pause":hud.home(false)
		"stories":cinema.book()
		"resume_story":cinema.follow(cinema.journal.active,true)
		"go": hud.close(); pause(false)
		"map":
			pause(true)
			if outing.mode=="car":outing.navigate(.0)
			hud.map(parent_screen=="title")
			if parent_screen!="title":
				var tips=people.social.tips
				if (cinema.journal.active!="" or cinema.journal.pier) and (tips.active=="" or tips.active.begins_with("Август · ")):
					cinema.show_goal(hud.picker)
				else:tips.mark(hud.picker,tips.active)
			hud.picker.current_route()
		"activities":hud.activities();pause(true)
		"garage":
			if outing.mode!="" or walker.on_tower or town.wheel.embarked>=0 or outing.drive.entry.active:
				hud.close()
				pause(false)
				outing.gauge.message("Откройте автопарк во время прогулки пешком.",2.75,"car")
				return
			pause(true)
			hud.garage()
		"notes":
			pause(true)
			hud.notes()
		"bike","rest","fish","car":
			hud.close()
			pause(false)
			outing.choose(c)
		"reader":
			if outing.mode=="bus":
				hud.close()
				pause(false)
				outing.gauge.message("Сначала выйдите из автобуса",2.5)
				return
			if outing.mode=="car" and not outing.leave_car():
				hud.close()
				pause(false)
				return
			if outing.mode=="bike":outing.reset()
			hud.read_book()
			pause(true)
		"album": hud.album(world.d.spots, seen); pause(true)
		"menu": opt.hour = sky.hour; hud.menu(opt); pause(true)
		"quit": store(); get_tree().quit()

func _unhandled_input(e:InputEvent)->void:
	if not ready_ or is_instance_valid(hud.reader) or not e is InputEventJoypadButton or not e.pressed:return
	if hud.kind!="":
		if e.button_index in [JOY_BUTTON_B,JOY_BUTTON_START]:
			command("back")
			get_viewport().set_input_as_handled()
		return
	# Evidence and the letter get first refusal in Journey. Keep Y with the
	# vehicle controls and share the real walking actions with the keyboard.
	if not walker.active or outing.mode!="" or outing.drive.entry.active or cinema.post.open:return
	var key:Key
	match e.button_index:
		JOY_BUTTON_A:key=KEY_E
		JOY_BUTTON_X:key=KEY_V
		JOY_BUTTON_LEFT_SHOULDER:key=KEY_X
		JOY_BUTTON_RIGHT_SHOULDER:key=KEY_Z
		_:return
	var shortcut:=InputEventKey.new()
	shortcut.physical_keycode=key
	shortcut.keycode=key
	shortcut.pressed=true
	_unhandled_key_input(shortcut)
	get_viewport().set_input_as_handled()

func _unhandled_key_input(e: InputEvent) -> void:
	if not ready_ or not e.pressed or e.echo:return
	# A map opened in the very same frame as F2 disables 3D. Handle
	# the input as soon as the clean image has been read from the viewport.
	if grabbing and e.physical_keycode!=KEY_F2:
		await picture_ready
		_unhandled_key_input.call_deferred(e)
		return
	if is_instance_valid(hud.reader) and e.physical_keycode!=KEY_F11:return
	if hud.kind=="map" and hud.picker:
		if hud.picker.search.has_focus():
			if e.physical_keycode==KEY_ESCAPE: hud.picker.search.release_focus()
			return
	if hud.kind=="" and e.physical_keycode==KEY_H and not hud.root.visible:
		hud.root.show()
		outing.hidden=false
		return
	if hud.kind=="" and cinema.post.key(e.physical_keycode):return
	if hud.kind=="" and e.physical_keycode==KEY_L and cinema.compass.pocket.toggle(cinema):return
	if hud.kind=="" and e.physical_keycode==KEY_E and cinema.interact():return
	if hud.kind=="" and outing.key(e.physical_keycode):return
	if hud.kind=="" and e.physical_keycode in [KEY_V,KEY_X,KEY_Z] and people.address(e.physical_keycode):return
	if hud.kind=="" and e.physical_keycode==KEY_H:
		hud.root.visible=not hud.root.visible
		return
	if hud.kind in ["","menu","activities"]:
		match e.physical_keycode:
			KEY_Q:command("back" if hud.kind=="activities" else "activities");return
			KEY_B:command("bike");return
			KEY_C:command("car");return
			KEY_K:command("garage");return
			KEY_G:command("rest");return
			KEY_F:command("fish");return
	match e.physical_keycode:
		KEY_ESCAPE: command("pause" if hud.kind == "" else "back")
		KEY_P: command("back" if hud.kind=="menu" else "menu")
		KEY_M: command("map" if hud.kind != "map" else "back")
		KEY_J:command("back" if hud.kind=="notes" else "notes")
		KEY_I:command("stories")
		KEY_R: if hud.kind in ["","menu","activities"]:command("reader")
		KEY_O: command("album" if hud.kind != "album" else "back")
		KEY_F2:
			if hud.kind=="activities":command("go")
			if hud.kind=="":photo()
		KEY_F11: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
		KEY_E, KEY_SPACE:
			if not walker.active: return
			if walker.on_tower or near_tower:
				walker.toggle_tower()
				hud.say("E – спуститься" if walker.on_tower else "E – подняться на Чёрную ротонду")
				return
			if town.wheel.embarked >= 0 or near_ride:
				town.wheel.toggle(walker)
				hud.say("E – выйти из кабинки" if town.wheel.embarked >= 0 else "E – прокатиться на колесе")
				return
			if not walker.seat.is_empty(): walker.stand()
			elif near.get("photo_only",false):
				if not grabbing and not seen.has(near.name):
					card(near.name)
					near={}
			elif not near.is_empty() and not people.chess.occupied(Vector2(near.x,near.z)):
				walker.sit(near)
				near={}

func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_CLOSE_REQUEST and ready_: store()
	if w==NOTIFICATION_APPLICATION_FOCUS_OUT or w==NOTIFICATION_APPLICATION_FOCUS_IN:
		focused=w==NOTIFICATION_APPLICATION_FOCUS_IN
		frame_rate()

func _exit_tree()->void:
	# A final move can queue contact shading immediately before closing.
	# Join the jobs while their source files and images are still alive.
	for field in [world.contacts,grounding]:
		if field.job>=0:
			WorkerThreadPool.wait_for_task_completion(field.job)
			field.job=-1
	people.release()
	# _exit_tree also runs for a normal shutdown when children have left
	# the tree but are still owned by their parent. Never free those here.
	if not ready_:
		for i in range(boot_nodes.size()-1,-1,-1):
			if not is_instance_id_valid(boot_nodes[i]):continue
			var pending:=instance_from_id(boot_nodes[i]) as Node
			if pending and not pending.get_parent():pending.free()
		boot_nodes.clear()

func grab() -> Image:
	# A postcard and a manual photo may be requested on the same frame.
	# Share the pixels and restore the HUD exactly once.
	if grabbing:
		var frame:Image=await picture_ready
		return frame
	grabbing=true
	var prior:=hud.root.visible
	hud.root.hide()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var i:=get_viewport().get_texture().get_image()
	hud.root.visible=prior
	grabbing=false
	picture_ready.emit(i)
	return i

func photo() -> void:
	if capturing:return
	capturing=true
	# The camera, traffic and people may move in the frame that hides
	# the HUD. Identify the scene at the instant those pixels are ready.
	var i:=await grab()
	var collection=people.social.moments
	var subject:Dictionary=collection.find(people,walker.cam)
	var point:=Town.v2(walker.position)
	var hour:=sky.hour
	var path:=""
	if tour.is_empty():
		var dir:=OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)+"/Leninogorsk"
		if DirAccess.make_dir_recursive_absolute(dir)==OK:
			var when:=Time.get_datetime_string_from_system().replace(":", "-")
			var name:=dir+"/"+when+".png"
			var serial:=1
			while FileAccess.file_exists(name):
				name=dir+"/"+when+"_"+str(serial)+".png"
				serial+=1
			if i.save_png(name)==OK:path=name
	var title:String=collection.save(subject,i,point,hour)
	capturing=false
	if not path.is_empty() or not title.is_empty():sound.play("shutter",-14)
	if not title.is_empty():
		people.social.overlay.say("Город в кадре    ·    J","Снимок в коллекции   ·   "+title,3.8)
		if path.is_empty() and tour.is_empty():hud.say("Оригинал сохранить не удалось. В заметках есть уменьшенный снимок.")
		else:return
	else:
		hud.say("Снимок сохранён в «Изображения/Leninogorsk»" if not path.is_empty() else "Не удалось записать снимок в «Изображения/Leninogorsk»")
	var message:=hud.hint.text
	await get_tree().create_timer(3.0).timeout
	if hud.hint.text==message:hud.say("")

func card(n: String) -> void:
	var source:=await grab()
	if not source or source.is_empty() or not tour.is_empty():return
	# The original may still be needed by a simultaneous F2 photograph.
	var image:Image=source.duplicate()
	image.resize(960,maxi(1,roundi(960.*image.get_height()/image.get_width())))
	var k:=-1
	for j in world.d.spots.size():
		if world.d.spots[j].name==n:
			k=j
			break
	if k<0:return
	var message:="Не удалось сохранить открытку"
	if DirAccess.make_dir_recursive_absolute("user://cards")==OK and image.save_jpg("user://cards/%d.jpg"%k,.9)==OK:
		seen[n]=true
		sound.play("shutter",-16)
		store()
		message="Новая открытка в альбоме"
	hud.say(message)
	await get_tree().create_timer(3.5).timeout
	if hud.hint.text==message:hud.say("")

func _process(dt: float) -> void:
	if _release_preview(dt):return
	if not ready_:return
	outing.update(dt)
	if hud.kind in ["map","album","notes","garage"]:
		sound.engines.hush()
		return
	var reading:=hud.kind=="reader"
	var live:=hud.kind=="" or reading or cinema.reading_outside()
	var p := walker.cam.global_position; var fast := walker.active and Input.is_physical_key_pressed(KEY_T); var base: float = [0.0, 1.0 / 240.0, 1.0 / 90.0][int(opt.flow)]
	var subframe:=float(Engine.get_frames_drawn()%13)*5./13.
	RenderingServer.global_shader_parameter_set("foliage_phase",fposmod(subframe,1.) if get_viewport().scaling_3d_mode==Viewport.SCALING_3D_MODE_FSR2 else .0)
	sky.follow(p)
	mirrors.update(p,int(opt.quality))
	flora.conifers.snow=sky.climate.ground.y>.062
	flora.winter_cover=sky.climate.ground.y>.772
	flora.fine.winter=maxf(sky.climate.months.w,sky.climate.months.x)
	world.snowpack.around(Vector2(p.x,p.z),sky.climate.ground.y,int(opt.quality))
	world.contacts.around(Vector2(p.x,p.z),flora.trunks)
	grounding.around(Vector2(p.x,p.z))
	court_pages.around(Vector2(p.x,p.z))
	sky.flow(dt,0.0 if not live else 0.42 if fast else base,live and tour.is_empty())
	town.lamp_halos.step(p,sky.night,dt)
	var was_winter:bool=town.festive.active
	town.festive.update(sky.climate.months.w,sky.night)
	if was_winter!=town.festive.active:people.social.tips.seasonal_entrance(walker)
	if town.festive.active and not was_winter and walker.seat.is_empty():
		var here:=Town.v2(walker.position)
		if town.festive.push(here).distance_squared_to(here)>.0001:
			var out:=preload("res://game/destination.gd").resolve(walker,here)
			if out.is_finite():walker.put(out.x,out.y,walker.yaw,walker.pitch)
	rainfall.follow(p,sky.climate,sky,dt,town)
	if hud.kind=="menu":hud.menu_time(sky.hour,sky.climate.description())
	hud.hour(sky.hour, fast); flora.follow(p); flora.walker(walker.position if walker.seat.is_empty() else Vector3(0, -99, 0)); life.follow(p,sky.night,wood,sky.climate); tick -= dt
	var changed_outfits:=figures.weather(sky.climate)
	if not staging and (live or people.cell.x==-200 or changed_outfits or people.preview_schedule):
		if not live and changed_outfits and sky.climate.manual>.0:people.preview_schedule=true
		people.tick(minf(dt,.1) if live else .0,p,sky.night)
	world.snowpack.marks.flush()
	if live:
		town.streets.after_dark=sky.night
		var driver:=outing.mode=="car"
		var passenger:=outing.mode=="bus"
		var eye:=Town.v2(walker.position if driver or passenger else p)
		# Do not resynchronise the timetable underneath a seated player.
		if not passenger:town.streets.service(sky.hour,eye)
		else:town.streets.last_service_hour=sky.hour
		if driver or outing.drive.parked:outing.drive.guard_traffic(walker,minf(dt,.1))
		if not motorists.departures.is_empty():outing.drive.road.protect_drivers(town.streets)
		people.crosswalks.guard(people,minf(dt,.1))
		town.streets.move(minf(dt,.1),eye,passenger or (not driver and p.y-world.ground(p.x,p.z)>5.27))
		if passenger:outing.bus.follow(walker,.0)
		town.lamp_halos.shadows.traffic(town.streets.beams,p)
		people.transit.follow(people)
		if tour.is_empty():
			town.wheel.update(minf(dt, 0.1))
			if Vector2(p.x-43,p.z+248).length_squared()<87500.:
				var available:=sky.hour>8. and sky.hour<22. and sky.climate.air.y<.51 and sky.climate.ground.y<.12
				town.fair.advance(minf(dt,.1),available)
	if live or changed_outfits:
		motorists.tick(minf(dt,.1) if live else .0,walker.cam,town.streets,outing.drive)
	if not walker.seat.is_empty() and hud.kind == "" and outing.mode=="":
		sit_t += dt; if shot_due != "" and sit_t > 6.5: card(shot_due); shot_due = ""
	if tick < 0:
		tick = 0.35; var a := 0.0; for o in [Vector2(0, 0), Vector2(18, 0), Vector2(-18, 0), Vector2(0, 18), Vector2(0, -18)]: a += world.on(p.x + o.x, p.z + o.y).a / 5
		wood = lerpf(wood, a, 0.4)
		if walker.seat.is_empty() and walker.active and outing.mode=="" and not outing.rental and town.wheel.embarked < 0:
			var best := 2.1; var was := near; near = {}
			for b in world.d.spots + world.d.benches:
				if b.get("photo_only",false) and seen.has(b.name):continue
				var at:=Vector2(b.x,b.z)
				var e:=at.distance_to(Town.v2(p))
				if e<best and not people.chess.occupied(at):
					best=e
					near=b
			var last_ride := near_ride or near_tower
			near_tower = Vector2(p.x,p.z).distance_to(Town.v2(town.lookout)) < 5.18
			near_ride = Vector2(p.x,p.z).distance_to(town.wheel.queue) < 3.65
			if walker.on_tower: hud.say("E – спуститься")
			elif near_tower: hud.say("E – подняться на Чёрную ротонду")
			elif near_ride: hud.say("E – прокатиться на колесе")
			elif not near.is_empty() and (was.is_empty() or last_ride or was.get("photo_only",false)!=near.get("photo_only",false)):
				hud.say("E – снять открытку" if near.get("photo_only",false) else "E – сесть")
			elif near.is_empty() and (not was.is_empty() or last_ride): hud.say("")
	var pond := 0.0; for w in town.pools: var q := Vector2(p.x, p.z).clamp(w[0].position, w[0].end); pond = maxf(pond, 1.0 - smoothstep(10.0, 70.0, q.distance_to(Vector2(p.x, p.z))))
	var protected:=1. if town.wheel.embarked>=0 or (outing.mode=="car" and outing.drive.body.inside) or (outing.mode=="bus" and outing.bus.view!=1) else world.roof_cover(p)
	sound.foreground(dt,outing.mode=="car",outing.mode=="car" and outing.drive.body.inside,people.social.speaking_now>.0,people.social.pet_sound.playing)
	sound.mix(dt,wood,world.ground(p.x,p.z),pond,sky.night,not walker.seat.is_empty() or outing.mode in ["rest","fish"],sky.climate,protected)
	if live and (tour.is_empty() or tour[0]=="film_city"):
		sound.engines.update(dt,p,town.streets,sound.moisture,sound.snow,sound.shelter)
	else:sound.engines.hush()

func run_tour() -> void:
	## shots=name,hour,x,z,yaw degrees,pitch;name,hour,spot index ... Pictures go to build/.
	DirAccess.make_dir_recursive_absolute("res://build")
	hud.root.hide()
	var preview:=OS.has_environment("LN_CONTACT")
	var sequence:=clampi(int(OS.get_environment("LN_FRAMES")),0,1800)
	var warmup:=4 if preview else 16
	var capture:=3 if preview else 8
	for s in tour:
		var a:=s.split(",")
		var hour_data:=a[1].split("~")
		if hour_data.size()>2:
			opt.season=int(hour_data[1])
			opt.weather=int(hour_data[2])
			sky.climate.configure(int(opt.season),int(opt.weather),true)
			figures.weather(sky.climate)
		sky.set_hour(float(hour_data[0]),true)
		town.festive.update(sky.climate.months.w,sky.night)
		walker.seat = {}
		hud.close()
		walker.set_process(true)
		staging=a[2]=="figure"
		people.reset()
		if staging:
			preload("res://tests/model_stage.gd").arrange(walker,figures,a)
		elif a[2]=="survey":
			# Match the direction, camera height and angle of a street photograph for review.
			walker.set_process(false)
			walker.put(float(a[3]),float(a[4]),-deg_to_rad(float(a[5])),deg_to_rad(float(a[6])))
			walker.cam.fov=float(a[7])
			walker.cam.position.y=float(a[8])
		elif a[2]=="fowl":
			preload("res://tests/birds.gd").view(walker,life.waterbirds,a)
		elif a[2]=="menu":
			command("menu")
			if a.size()>3 and a[3]=="settings":hud.panel.set_choice("tab",1)
			hud.sheet.modulate.a=1.
		elif a[2]=="map":
			hud.map(a.size()<4 or a[3]!="walk")
			if a.size()>=4 and a[3]=="search":
				hud.picker.search.text=a[4]
				hud.picker.search.grab_focus()
				hud.picker.find_places(a[4])
			elif a.size()>=4 and a[3]=="select":
				hud.picker.search.text=a[4]
				hud.picker.find_places(a[4])
				hud.picker.highlight(0)
			elif a.size()>=4 and a[3]=="full":
				hud.picker.map.set_view(hud.picker.map.extent.get_center(),.01)
			hud.sheet.modulate.a=1.
		elif a[2]=="start":
			if not hud.atlas:hud.atlas=preload("res://game/atlas.gd").new(world.d.spots)
			var spot:Dictionary=preload("res://game/destination.gd").seasonal(town,hud.atlas.places[int(a[3])])
			var point:=preload("res://game/destination.gd").resolve(walker,spot.point)
			if not point.is_finite():
				push_error("No clear place at "+spot.title)
				get_tree().quit(1)
				return
			print("entry ",a[3]," ",spot.title," shift ",snappedf(point.distance_to(spot.point),.01))
			walker.put(point.x,point.y,spot.yaw,spot.pitch)
		elif a[2] == "tower":
			walker.put(1291,-631.5,0)
			walker.toggle_tower()
		elif a[2] == "ride":
			walker.put(town.wheel.queue.x,town.wheel.queue.y,0)
			town.wheel.angle = 0.0
			town.wheel.update(0)
			town.wheel.toggle(walker)
			town.wheel.update(float(a[3]))
		elif a.size() == 3:
			var b: Dictionary = world.d.spots[int(a[2])]
			if b.get("photo_only",false):
				walker.put(b.x,b.z,atan2(-b.dx,-b.dz),Walker.view_pitch(b))
			else:
				walker.sit(b)
				walker.blend = 0.999
		else:
			var sx := float(a[2]); var sz := float(a[3])
			walker.put(sx, sz, deg_to_rad(float(a[4])), deg_to_rad(float(a[5])))
			walker.position.y = world.ground(sx, sz) + town.lift(sx, sz); walker.eye = walker.position.y
		flora.follow(walker.cam.global_position)
		town.lamp_halos.step(walker.cam.global_position,sky.night)
		for i in warmup:await get_tree().process_frame
		var t0:=Time.get_ticks_usec()
		for i in capture:await get_tree().process_frame
		var ms := (Time.get_ticks_usec() - t0) / (1000. * capture); await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("res://build/%s.jpg" % a[0], 0.92)
		if sequence>0:
			var frames:=clampi(int(a[6]),1,1800) if a.size()>6 and a[2].is_valid_float() else sequence
			await preload("res://tests/sequence.gd").record(walker,a,frames)
		print("shot %s %.1f ms, %d draws, %.1fM tris" % [a[0], ms, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6])
	get_tree().quit()

func test_walk() -> void:
	if not town.wheel or not town.streets or world.d.spots.is_empty():
		push_error("Missing city objects. Cannot start walking test.")
		get_tree().quit(1)
		return
	var failures:=0
	var ways:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/walks.json"))
	for stairs in world.d.steps:
		if not stairs.white:continue
		var climb: Array=[]
		var count:=0
		var max_error:=.0
		var missed:=0
		for k in stairs.n.size():
			var a: Array=stairs.pts[k]
			var b: Array=stairs.pts[k+1]
			var p:=Vector2(a[0],a[1])
			var q:=Vector2(b[0],b[1])
			climb.append([p.x,p.y])
			var risers:=int(stairs.n[k])
			var normal: Vector2=p.direction_to(q).rotated(-PI*.5)
			if stairs.bay[k]:
				var side:=p.lerp(q,.5)+normal*float(stairs.bay[k])*2.46
				climb.append([side.x,side.y])
				climb.append([(p.x+q.x)*.5,(p.y+q.y)*.5])
			for j in risers:
				count+=1
				for dx in [-1.17,.0,1.17]:
					var point:Vector2=p.lerp(q,(j+.5)/risers)+normal*dx
					var level:=world.ground(point.x,point.y)+town.lift(point.x,point.y)
					var target:=lerpf(a[2],b[2],float(j+1)/risers)
					var err:=absf(level-target)
					max_error=maxf(max_error,err)
					if err>.008:
						missed+=1
						if missed<=4:print("Step ",count," point ",point," height error ",err)
		climb.append(stairs.pts[-1])
		print("Ascent ",count," stairs, ",missed," misplaced tread samples. Max error ",max_error)
		failures+=missed
		ways["White Rotunda ascent"]=climb
		var down:=climb.duplicate()
		down.reverse()
		ways["White Rotunda descent"]=down
	var beacon:=Vector2(593.,66.)
	var outward:=Vector2(sin(-.221),cos(-.221))
	var threshold:=float(world.d.water[0].y)+.92
	var missed_stone:=0
	var max_shift:=.0
	for k in 8:
		for dx:float in [-.229,.0,.229]:
			var p:=beacon+outward*(3.54-.337*k)+outward.orthogonal()*dx
			var h:=world.ground(p.x,p.y)+town.lift(p.x,p.y)
			max_shift=maxf(max_shift,town.push(p).distance_to(p))
			if absf(h-(threshold+.168*(k+1)))>.008:missed_stone+=1
	print("Beacon staircase ",missed_stone," wrong heights, max centre shift ",max_shift)
	if max_shift>.095 or missed_stone>0:failures+=1
	var lamp_route:=[]
	for d:float in [8.,.95,6.]:
		var p:=beacon+outward*d
		lamp_route.append([p.x,p.y])
	ways["Lighthouse"]=lamp_route
	walker.set_process(false)
	for n in ways:
		var elevation:float=-INF
		var arrive:=.393 if n.begins_with("Yashlek ") or n in ["Lighthouse","blue bridge","below bridge","dry bank","sapphire entry","youth centre","pool steps","gymnasium","administration","jubilee stairs","jubilee stage","lake amphitheatre","quay and dock","skate plaza","White Rotunda ascent","White Rotunda descent","spring descent","spring from street","spring east wing","White to Black Rotunda","Shkolnaya gate to tower","Tulpar west","spring","ski jumping runouts","Chkalova to wheel","lodge","forest coffee","gorky statue","gorky truss to monument","park ramp","first fishing deck","second fishing deck","southern fishing deck","fair glade","glade to fork","stage terrace","stage stairs","carved bench","park swing"] else 1.8
		var w: Array = ways[n]; walker.put(w[0][0], w[0][1], 0); var bad := 0; var low := 1e9; var steps := 0
		for k in range(1, w.size()):
			var to := Vector2(w[k][0], w[k][1]); var i := 0; var side := 0.0
			if n=="castle passage":arrive=.222
			if n=="center to ponds to rotunda" and is_equal_approx(to.x,355.05): arrive=.56
			while Vector2(walker.position.x, walker.position.z).distance_to(to) > arrive and i < 2400:
				var p := Vector2(walker.position.x, walker.position.z); var t := (to - p).normalized(); walker.auto = t.rotated(side).rotated(walker.yaw); walker._process(0.05); i += 1; low = minf(low, walker.cam.global_position.y - (world.ground(walker.position.x, walker.position.z) + town.lift(walker.position.x, walker.position.z, walker.position.y)))
				elevation=maxf(elevation,walker.position.y)
				if i % 20 == 0: side = [0.0, 0.7, -0.7, 1.4, -1.4][(i / 20) % 5] if Vector2(walker.position.x, walker.position.z).distance_to(p) < 0.03 else 0.0
			steps += i
			if i >= 2400: bad += 1; print("STUCK %s before %s at %s" % [n, to, walker.position]); walker.put(to.x, to.y, 0)
		if n=="Lighthouse" and elevation<threshold+1.33:bad+=1
		if n in ["blue bridge","below bridge"]:
			print(n," highest level ",elevation)
			if (n=="blue bridge" and elevation<29.4) or (n=="below bridge" and elevation>24.4):bad+=1
		failures+=bad
		print("walk %s: %d points, stuck %d, %.0f s, eye at least %.2f m above ground" % [n, w.size(), bad, steps * 0.05, low])
	walker.auto = Vector2.ZERO; var wrong := 0
	var seats:Array=world.d.spots.filter(func(s:Dictionary)->bool:return not s.get("photo_only",false))+world.d.benches
	for seat_id in seats.size():
		var b:Dictionary=seats[seat_id]
		for j in seat_id:
			var a:Dictionary=seats[j]
			if absf(b.y-a.y)>.71:continue
			var distance:=Vector2(b.x-a.x,b.z-a.z).length()
			# Closely spaced seats in the stepped stands and on the
			# sun deck form purpose-built sets with a shared frame.
			var limit:=1.284 if a.get("custom",false) and b.get("custom",false) else 1.481
			if distance<limit:
				print("Seats too close ",Vector2(b.x,b.z)," and ",Vector2(a.x,a.z))
				wrong+=1
		# Yards, bus bays and playgrounds are paved with the same surface, so a
		# seat counts only inside the width of a named street.
		if world.on(b.x,b.z).r>.6 and on_carriageway(Vector2(b.x,b.z)):wrong+=1;print("BENCH ON THE ROAD ",b.name," ",Vector2(b.x,b.z))
		walker.put(b.x + b.dx, b.z + b.dz, 0); walker.sit(b); for i in 40: walker._process(0.05)
		var e := walker.cam.global_position; var base_y := world.ground(e.x, e.z) + town.lift(e.x, e.z)
		var look := -walker.cam.global_transform.basis.z
		if e.y - base_y < 0.75 or e.y - base_y > 1.85 or look.dot(Vector3(b.dx, 0, b.dz)) < 0.94: wrong += 1; print("BENCH %s %s base=%.2f" % [b.name, e, base_y])
		walker.stand(); walker._process(0.05)
	print("benches %d, wrong %d" % [seats.size(), wrong]); hud.map(); hud.album(world.d.spots, {"Белая ротонда": true}); hud.menu(opt); hud.close(); print("screens open and close"); get_tree().quit(1 if wrong+failures else 0)

func on_carriageway(p:Vector2) -> bool:
	for street:Dictionary in world.city.streets:
		for i in range(1,street.p.size()):
			var a:=Vector2(street.p[i-1][0],street.p[i-1][1])
			var b:=Vector2(street.p[i][0],street.p[i][1])
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))<street.w*.5:return true
	return false

func test_destinations() -> void:
	const Safe=preload("res://game/destination.gd")
	hud.map(true)
	var pick= hud.picker
	var total := 0
	var bad:=0
	var biggest:=0.
	var dice:=RandomNumberGenerator.new()
	dice.seed=342
	var examples:={
		"ул. Осипенко, 5":"Осипенко, 5","Колесо":"Колесо обозрения",
		"озеро":"Нижнее озеро","верхнее озеро":"Верхний пруд","пруды":"Верхний пруд",
		"ЧЕРНАЯ РОТОНДА":"Чёрная ротонда","фонтан балерины":"Фонтан Балерины",
		"Лебединое Озеро":"Фонтан Балерины","парк горького":"Вход в парк Горького",
		"лениногорский нефтяной техникум":"Нефтяной техникум","Музей нефти":"Музей нефти",
		"мечеть ихлас":"Мечеть Ихлас","Парк Любви":"Парк Мэхэббэт",
		"Чайковского, 19/5":"Чайковского, 19/5","Юбилейный":"Парк Юбилейный",
		"В. Д. Шашину":"Памятник Шашину","Бассейн Юбилейный":"Бассейн «Юбилейный»",
		"Троицкая церковь":"Свято-Троицкий храм","54.60660, 52.44590":"По координатам"}
	for s: String in examples:
		pick.find_places(s)
		if pick.results.is_empty():
			bad+=1
			print("Not found: ",s)
		else:
			pick.highlight(0)
			if not pick.data.title.contains(examples[s]):bad+=1
			print("Found ",s," => ",pick.data.title," at ",pick.data.point)
	# Every vehicle is an obstacle, including those outside visible tiles.
	for car in town.streets.fleet:
		if Safe.clear_point(walker,car.position).is_finite():
			print("Car obstructs destination ",car.position)
			bad+=1
	var points: Array=pick.atlas.places+pick.atlas.more+pick.atlas.index
	for v in [Vector2(617,65),Vector2(686,32),Vector2(420,-78),Vector2(96.2,820.5),Vector2(-59.1,680.5),
				Vector2(41,768),Vector2(593,66),Safe.MIN_POINT,Safe.MAX_POINT]:
		points.append({title="test point",point=v})
	for i in 250:
		points.append({title="random",point=Vector2(dice.randf_range(Safe.MIN_POINT.x,Safe.MAX_POINT.x),dice.randf_range(Safe.MIN_POINT.y,Safe.MAX_POINT.y))})
	for row in points:
		var p:Vector2=row.point
		var reached:=Safe.resolve(walker,p)
		if p==Vector2(617,65):print("Water test ",p," -> ",reached," freeboard ",world.ground(reached.x,reached.y)+town.lift(reached.x,reached.y)-town.water_at(p.x,p.y))
		total+=1
		var fail:=not reached.is_finite() or reached.distance_to(p)>140. or not Safe.dry(town,reached) or Safe.clear_point(walker,reached).distance_to(reached)>.02
		if fail:
			if bad<10: print("UNREACHABLE ",row.title," ",p," -> ",reached)
			bad+=1
		else:
			biggest=maxf(biggest,reached.distance_to(p))
	pick.find_places("Осипенко 7")
	if not pick.results.is_empty():
		pick.highlight(0)
		var pin: Vector2=pick.data.point
		pick.submit()
		if Town.v2(walker.position).distance_to(pin)>.01 or hud.kind!="" or not walker.active: bad+=1
	else:bad+=1
	print("%d map targets, %d invalid, largest shift %.1f m, %d addresses"%[total,bad,biggest,hud.atlas.index.size()])
	get_tree().quit(1 if bad>0 else 0)
