extends "res://tests/residents.gd"
## --fixed-fps 30 -- shots=rain_lake
## LN_RAIN_FILM=1 adds the live cuts for --write-movie. No replacement water,
## extra particles or lighting. The lens, the normal weather presets and the
## time of day are the only controls used to photograph the three ponds.
# Name, deck centre, direction offshore, standing offset, range, lens, hour,
# season and weather. The ABUTMENTS are the actual decks in banks and western.
const ABUTMENTS:=[
	["upper",Vector2(389.21,-151.65),-.564,2.24,2.24,18.3,14.9,1,4],
	["lower",Vector2(666.65,93.65),2.489,2.59,4.27,22.2,15.7,1,5],
	["stadium",Vector2(-746.,244.29),.017,4.04,3.54,16.3,14.1,2,4]]
const SHORES:=[Vector2(543.,-43.),Vector2(386.,-158.),Vector2(650.,-59.),
	Vector2(789.,-51.),Vector2(399.,-53.),Vector2(-693.,342.),
	Vector2(-794.,204.),Vector2(-841.,362.),Vector2(886.,-5.)]
var film:=false

func advance_scene(n:int)->void:
	for i in n:await g.get_tree().process_frame

func photograph(tag:String)->Image:
	if not visible:return null
	await RenderingServer.frame_post_draw
	var pic:=w.get_viewport().get_texture().get_image()
	var result:=pic.save_png(screen_prefix+tag+".png")
	test(result==OK,"save "+tag)
	print("Shot ",tag," ",pic.get_size()," ",result)
	pictures+=1
	return pic

# Two frames from the same stationary lens. This checks live motion, not
# a specific noise phase, which depends on frame count and GPU precision.
func changes(a:Image,b:Image)->float:
	var amount:=0
	var samples:=0
	for j in range(18,83):
		for i in range(18,83):
			var x:=int(i*a.get_width()*.01)
			var y:=int(j*a.get_height()*.01)
			if absf(a.get_pixel(x,y).get_luminance()-b.get_pixel(x,y).get_luminance())>.012:amount+=1
			samples+=1
	return float(amount)/samples

func wet(q:Vector2,level:float)->bool:
	return absf(g.town.water_at(q.x,q.y)-level)<.025 and p.height(q)<level-.103

# Count samples that strike open water within the dense part of rain_impacts.
# Reject painted surfaces, decks covering the water and distant slivers of sky.
func water_in_frame(level:float)->int:
	var size:=w.get_viewport().get_visible_rect().size
	var eye:=w.cam.global_position
	var count:=0
	for y:float in [.54,.68,.82,.94]:
		for x:float in [.10,.26,.42,.58,.74,.90]:
			var ray:=w.cam.project_ray_normal(size*Vector2(x,y))
			if ray.y>-.025:continue
			var reach:float=(level-eye.y)/ray.y
			if reach>.0 and reach<11. and wet(Town.v2(eye+ray*reach),level):count+=1
	return count

func over_water(deck:Array)->void:
	var tag:String=deck[0]
	var forward:=Vector2(sin(deck[2]),cos(deck[2]))
	var point:Vector2=deck[1]+forward*deck[3]
	var center:Vector2=point+forward*deck[4]
	var y:float=g.town.water_at(center.x,center.y)
	sky(deck[6],deck[7],deck[8])
	snap(point)
	var target:=Vector3(center.x,y,center.y)
	stand(point,target)
	w.cam.fov=deck[5]
	hud.root.hide()
	var climate=g.sky.climate
	test(y> -100. and wet(center,y),tag+" open water at focus")
	test(g.world.roof_cover(target+Vector3.UP*.1)<.1,tag+" exposed to rain")
	test(p.passable(point,p.height(point)),tag+" real standing place at rail")
	test(climate.air.y>.65 and climate.ground.z<.01,tag+" rain on liquid water")
	test(w.cam.global_position.distance_to(target)<8.,tag+" both rain layers in range")
	await advance_scene(14)
	var area:=water_in_frame(y)
	print("Lake ",tag," ",climate.description()," lens ",w.cam.global_position," to ",target," water ",area,"/24")
	test(g.rainfall.visible and area>=18,tag+" unobstructed view of water")
	var a:=await photograph(tag)
	await advance_scene(7)
	if a:
		await RenderingServer.frame_post_draw
		var b:=w.get_viewport().get_texture().get_image()
		var changed:=changes(a,b)
		print("Lake ",tag," changing pixels %.2f%% over 7 frames"%(changed*100.))
		test(changed>.005,tag+" animated water")
		if tag=="upper":
			test(b.save_png(screen_prefix+"upper_later.png")==OK,tag+" second exposure")
			pictures+=1
	if film:
		var first:=Engine.get_process_frames()
		for i in 69:
			# Retain a steady macro view before looking across the opposite bank.
			var u:=smoothstep(8.,67.,float(i)) if tag=="lower" else .0
			w.cam.fov=lerpf(deck[5],38.,u)
			look(target+Vector3.UP*2.39*u)
			await advance_scene(1)
		print("CUT rain_",tag," ",first," ",Engine.get_process_frames())
	if tag=="lower":
		w.cam.fov=38.
		look(target+Vector3.UP*2.39)
		await advance_scene(7)
		await photograph("pier")

# Find a real passer-by carrying an open umbrella. Looking along the quay
# keeps the subject on one third of the frame with water alongside them.
# An open stretch of water gives a second angle if the quay is too narrow.
func composition(where:Vector2)->Dictionary:
	snap(where)
	step(6)
	var best:={}
	var highest:=.0
	for a in p.locals:
		if a.off or a.umbrella<.96 or where.distance_squared_to(a.xz)>67.*67.:continue
		var forward:Vector2=a.facing
		for side:Vector2 in [forward.orthogonal(),-forward.orthogonal()]:
			var level:=-999.
			for span:float in [2.4,4.2,6.1]:
				var at:Vector2=a.xz+side*span
				level=g.town.water_at(at.x,at.y)
				if absf(level-a.y)<2.7 and wet(at,level):break
				level=-999.
			if level< -100.:continue
			for from_water:bool in [false,true]:
				var at:Vector2=a.xz+forward*5.87-side*.76
				var offset:=side*1.98
				var eye_y:float=p.height(at)+1.66
				if from_water:
					at=a.xz+forward*2.7+side*5.26
					if not wet(at,level):continue
					eye_y=a.y+2.21
					offset=-forward*1.4+side*.59
				elif not p.passable(at,eye_y-1.66) or absf(eye_y-a.y-1.66)>.63:continue
				var eye:=Vector3(at.x,eye_y,at.y)
				if not p.social.clear_path(eye,p.social.head(a)):continue
				var focus:=Vector3(offset.x,.76 if from_water else .93,offset.y)
				w.cam.global_position=eye
				w.cam.fov=43.
				look(Vector3(a.xz.x,a.y,a.xz.y)+focus)
				var water:=water_in_frame(level)
				if water<2:continue
				var score:float=water+3.*a.pace+(.0 if from_water else 6.)
				if score>highest:
					best={"actor":a,"focus":focus,"eye":eye,"level":level,"water":water,"land":not from_water}
					highest=score
	return best

func promenade()->void:
	sky(15.27,2,4)
	g.staging=true
	var shot:={}
	for point:Vector2 in SHORES:
		shot=composition(point)
		if not shot.is_empty():break
	test(not shot.is_empty(),"umbrella along an open bank")
	if shot.is_empty():return
	var a=shot.actor
	var eye:Vector3=shot.eye
	var start:Vector2=a.xz
	var center:=Vector3(start.x,a.y,start.y)
	if shot.land:stand(Town.v2(eye),center+shot.focus)
	else:
		# The walker remains ashore when the lens looks back across the pond.
		w.cam.global_position=eye
		look(center+shot.focus)
	w.cam.fov=43.
	hud.root.hide()
	step(1,.0)
	await advance_scene(12)
	test(a.umbrella>.96 and not a.off and a in p.visible_people,"umbrella in the live population")
	test(w.cam.is_position_in_frustum(p.social.head(a)),"person in shot")
	print("Lakeside walk ",a.uid," ",start," lens ",eye," on shore ",shot.land," water ",shot.water,"/24")
	await photograph("umbrella")
	g.staging=false
	if film:
		var first:=Engine.get_process_frames()
		for i in 83:
			var drift:Vector2=a.xz-start
			var amount:=smoothstep(.0,3.8,drift.length())
			var offset:Vector3=shot.focus
			var target:=Vector3(a.xz.x,a.y,a.xz.y)+offset*(1.-.55*amount)
			w.cam.fov=43.+15.*amount
			look(target)
			await advance_scene(1)
		print("CUT rain_umbrella ",first," ",Engine.get_process_frames())
		test(a.umbrella>.94 and not a.off,"keeps shelter throughout shot")

func run(context)->int:
	g=context
	w=g.walker
	p=g.people
	hud=g.hud
	hud.black.hide()
	g.pause(false)
	w.set_process(false)
	visible=DisplayServer.get_name()!="headless"
	g.staging=false
	p.level=2
	film=OS.get_environment("LN_RAIN_FILM")=="1"
	if film:
		g.sound.wait=1.e6
		g.sound.music.stop()
		AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"),true)
	screen_prefix="res://build/rain_lake_"
	test(g.world.water_material.shader.resource_path=="res://game/sh/water.gdshader","ordinary water material")
	for deck:Array in ABUTMENTS:await over_water(deck)
	await promenade()
	g.pause(true)
	g.sound.engines.hush()
	print("RAIN LAKE ",checks," checks, ",problems," problems, ",pictures," frames")
	return int(problems>0)

