extends "res://tests/street_evening.gd"
## Render the same crowd and static street, alternating legacy and new lighting.
var rid:RID
var tag:=""
var lamps
var previous_image:Image
var benches:={}
var measure_count:=22
var samples:=0
var moon_cast:=false
var night_key:=""
const Sites=preload("res://tests/car_impact_sites.gd")

func toggle(mode:String)->void:
	if mode=="old":moon_cast=g.sky.moon.shadow_enabled
	if night_key!="beam":g.sky.moon.shadow_enabled=moon_cast if mode!="old" else false
	lamps.shadows.clear(g.town)
	lamps.step(w.cam.global_position,g.sky.night)
	lamps.shadows.traffic(g.town.streets.beams,w.cam.global_position)
	if mode=="old" and night_key!="beam":
		for beam in g.town.streets.beams+g.town.floodlights:beam.shadow_enabled=false
	var count:=0
	for lamp in g.town.lights:
		if mode=="old" and night_key!="beam":lamp.shadow_enabled=false
		if lamp.shadow_enabled:
			count+=1
			test(lamp.visible and lamp.shadow_opacity>.0,"lit shadow emitter")
	if mode!="old":
		test(count<=lamps.shadows.BUDGET[lamps.shadows.quality],"street shadow budget")
		print("Street shadows ",count," fixtures ",lamps.shadows.fixtures," moon ",moon_cast," traffic ",g.town.streets.beams.filter(func(l):return l.shadow_enabled and l.visible).size())
	if g.outing.drive.active:
		for light in g.outing.drive.body.headlights:
			if mode=="old":test(light.shadow_enabled and light.visible,"both headlights cast shadows")
			light.shadow_enabled=mode!="old"

func change(pic:Image)->float:
	var amount:=0
	var total:=0
	for j in range(9,99):
		for i in range(1,99):
			var x:=int(i*pic.get_width()*.01)
			var y:=int(j*pic.get_height()*.01)
			if previous_image.get_pixel(x,y).get_luminance()-pic.get_pixel(x,y).get_luminance()>.062:amount+=1
			total+=1
	return float(amount)/total

func grab_shot(key_:String,mode:String)->void:
	if key_.begins_with("own"):g.personal_shadow.preview=mode!="old"
	toggle(mode)
	var gpu:=PackedFloat32Array()
	var cpu:=PackedFloat32Array()
	var tris:=PackedFloat32Array()
	var calls:=PackedFloat32Array()
	var frames:=measure_count
	for j in frames:
		await RenderingServer.frame_post_draw
		if j<frames-9:continue
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(rid))
		tris.append(float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))*1.e-6)
		calls.append(float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
	gpu.sort()
	cpu.sort()
	tris.sort()
	calls.sort()
	var f:="res://build/verification/"+tag+"_"+key_+"_"+mode+".png"
	var im:=w.get_viewport().get_texture().get_image()
	test(im.save_png(f)==OK,"Save "+f)
	if mode=="old":previous_image=im
	else:
		var delta:=change(im)
		if key_.begins_with("own"):
			test(g.personal_shadow.visible and delta>.014,"foot traveller silhouette "+key_)
		if delta>.001:samples+=1
		print("Shadow area ",key_," ",snappedf(100.*delta,.01),"%")
	benches[key_+"_"+mode]=[gpu[4],cpu[4],tris[4],calls[4]]
	print("%s %s GPU %.2f ms  CPU %.2f ms %.3fM tris %d draws"%[key_,mode,gpu[4],cpu[4],tris[4],calls[4]])

func scene(name_:String)->void:
	night_key=name_
	hud.root.hide()
	var eye:=w.cam.global_position
	g.flora.follow(eye)
	g.world.snowpack.around(Vector2(eye.x,eye.z),g.sky.climate.ground.y,int(g.opt.quality))
	g.grounding.around(Town.v2(eye))
	g.world.contacts.around(Town.v2(eye),g.flora.trunks)
	g.court_pages.around(Town.v2(eye))
	g.sky.follow(eye)
	g.motorists.tick(.04,w.cam,g.town.streets,g.outing.drive)
	print("Lens ",name_," ",eye," night ",g.sky.night)
	for it in 8:await RenderingServer.frame_post_draw
	for m in ["old","shadow"]:await grab_shot(name_,m)

func foot(name_:String,where:Vector2,short:bool)->void:
	snap(where)
	step(6)
	lamps.step(w.cam.global_position,g.sky.night)
	var score:=-1.
	var pos:=where
	var source:=where
	for pair:Vector2 in lamps._rank:
		var j:=int(pair.y)
		if pair.x>31. or (lamps._height[j]<5.)!=short or lamps._power[j]<.46 or lamps._height[j]<2.45:continue
		var light:=Town.v2(lamps._source[j])
		for a in p.visible_people:
			if a.off:continue
			var distance:=light.distance_to(a.xz)
			if distance<1.6 or distance>(6.95 if short else 10.):continue
			var direction:=light.direction_to(a.xz)
			for side in [1.,-1.]:
				var loc:Vector2=a.xz+direction*.75+direction.orthogonal()*side*4.45
				if not p.passable(loc,p.height(a.xz)):continue
				var weight:float=lamps._power[j]*(1.-.052*distance)*(.86 if a.young else 1.)*(1.34 if a.moving and a.mate else 1.)
				if weight>score:
					score=weight
					pos=loc
					source=a.xz+direction*.76
	if score<.0:
		pos=where
		source=Town.v2(lamps._source[int(lamps._rank[0].y)])
	print("Probe ",name_," score ",score," count ",p.visible_people.size())
	stand(pos,Vector3(source.x,p.height(source)+.62,source.y))
	step(1,.0)
	await scene(name_)

func traffic()->void:
	var network=g.town.streets
	var at:=Vector2(300.,302.)
	var score:=INF
	var focus:=Vector2.ZERO
	var view:=at
	for a in network.fleet:
		if not a.online or a.group==2:continue
		var distance:=at.distance_to(a.position)
		if distance>=score:continue
		var point:Vector2=a.position+a.ahead*10.555+a.ahead.orthogonal()*3.97
		if not p.passable(point,p.height(point)):continue
		focus=a.position+a.ahead*4.68
		score=distance
		view=point
	snap(view)
	stand(view,Vector3(focus.x,p.height(focus)+.46,focus.y))
	network.after_dark=g.sky.night
	network.move(.01,view)
	step(5)
	await scene("traffic")
	var active:=0
	for spot in network.beams:
		if spot.shadow_enabled and spot.visible:active+=1
	test(active==(2 if int(g.opt.quality)>0 else 0),"closest active pair of traffic lights")

func run(context)->int:
	g=context
	w=g.walker
	p=g.people
	hud=g.hud
	hud.black.hide()
	w.set_process(false)
	g.pause(false)
	g.staging=true
	g.set_process(false)
	p.level=2
	tag=OS.get_environment("LN_NIGHT_TAG")
	if tag.is_empty():tag="lamp"
	DirAccess.make_dir_recursive_absolute("res://build/verification")
	lamps=g.town.lamp_halos
	var view:=w.get_viewport()
	rid=view.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	sky(20.96,2,1)
	await foot("avenue",Vector2(291.96,299.04),true)
	await foot("park",Vector2(38.,-235.),true)
	await foot("tree",Vector2(75.,-304.),true)
	await foot("shore",Vector2(389.,-160.),true)
	await foot("stroll",Vector2(367.,241.),true)
	await foot("centre",Vector2(4.,40.),true)
	await foot("road",Vector2(297.,707.),false)
	sky(19.2,3,1)
	await foot("snow",Vector2(369.,241.),true)
	# Face away from the lamps on the park side of the main avenue.
	g.staging=false
	for season:int in [3,1]:
		sky(22.46,season)
		var eye:=Vector2(291.96,299.04)
		snap(eye)
		step(4)
		lamps.step(w.cam.global_position,g.sky.night)
		var light:=Town.v2(lamps._source[int(lamps._rank[0].y)])
		var away:=light.direction_to(eye)
		var q:=light+away*3.48
		var point:=q+away*2.52
		stand(q,Vector3(point.x,p.height(point)+.098,point.y))
		step(1)
		await scene("own%d"%season)
		var album=p.social.moments
		test(album.find(p,w.cam).get("id","")=="shadow","actual night view is framed as a silhouette")
		if season==3:
			key(KEY_F2)
			for tick in 9:await g.get_tree().process_frame
			test(album.progress.has("shadow") and album.latest!=null,"F2 saves the night silhouette in the test album")
	# Compare exposed paving on the avenue and in a courtyard. Mid-afternoon
	# tree and building shade at other times legitimately hides the walker.
	for at:Array in [[14.5,Vector2(291.96,299.04),2],[16.5,Vector2(4.,40.),6]]:
		sky(at[0],1,1)
		var body:Vector2=at[1]
		snap(body)
		step(5)
		var direction:Vector2=-Town.v2(g.sky.sun.global_basis.z).normalized()
		var tip:=body+direction*2.7
		stand(body,Vector3(tip.x,p.height(tip)+.1,tip.y))
		print("Day sun ",g.sky.elevation," caster ",g.sky.sun.shadow_enabled," visibility ",g.sky.sun.light_energy," direction ",direction)
		await scene("own_day%d"%at[2])
		test(p.social.moments.find(p,w.cam).get("id","")!="shadow","sunlight is a different subject")
	g.personal_shadow.preview=false
	g.staging=true
	sky(22.8)
	snap(Vector2(-766.6,50.4),-1.752)
	step(3)
	await scene("stadium")
	await traffic()
	for spot:Vector2 in [Vector2(292.,301.),Vector2(273.,752.),Vector2(311.,290.)]:
		snap(spot,-.74)
		step(4)
		key(KEY_C)
		if not g.outing.drive.active:continue
		step(3)
		g.outing.drive.update_pose(w,.03,g.sky.night)
		g._process(.03)
		await scene("car")
		key(KEY_TAB)
		g._process(.03)
		await scene("driver")
		g.outing.reset()
		break
	# Actual tree-lined road. Compare only the two headlight shadow maps,
	# leaving moon, street and traffic lights alone.
	var car=g.outing.drive
	var shot:=Sites.find(w,"tree",1)
	if Sites.place(g,shot,car.DRIVER):
		w.active=true
		for i in 12:
			w.auto=Vector2.ZERO
			g.outing.movement(.025)
		car.update_pose(w,.03,g.sky.night)
		g._process(.03)
		await scene("beam")
		g.outing.reset()
	else:test(false,"load headlight scene")
	photographers()
	test(samples>=5,"night shadows visibly darken the actual city")
	var f:=FileAccess.open("res://build/verification/"+tag+"_night.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(benches))
	f.close()
	print("NIGHT LIGHTING ",checks," checks, ",problems," problems")
	return mini(1,problems)
