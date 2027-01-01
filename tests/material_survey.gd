extends SceneTree
## Reproduce the close-range and street-level material survey.
## --script res://tests/material_survey.gd -- spring [city] [boat] [pool] [light] [benchmark] [flight_cost] [mist] [q2] [prefix=finish]
const DIR:="res://build/novellas/finish/"
const Atlas=preload("res://game/atlas.gd")
const VIEWS:=[
	["gate",Vector3(4.47,1.77,3.8),Vector3(-.2,.87,.54),56.],
	["iron",Vector3(.969,1.6,.862),Vector3(.0,1.16,.52),51.],
	["tap",Vector3(.125,1.79,2.351),Vector3(.0,.71,1.314),62.],
	["trim",Vector3(1.861,1.853,-1.815),Vector3(.0,.982,-.911),46.],
	["jet",Vector3(.417,.341,1.704),Vector3(.0,.075,1.507),52.],
	["foot",Vector3(-1.6,1.782,2.96),Vector3(.42,-.01,2.642),62.],
	["rim",Vector3(4.281,1.57,5.755),Vector3(2.42,.09,5.53),55.],
	["rail",Vector3(-.209,1.756,4.78),Vector3(1.1,.796,3.52),52.],
	["plaque",Vector3(1.985,1.62,-7.59),Vector3(1.4,.94,-5.85),48.],
	["wide",Vector3(5.43,2.8,8.05),Vector3(.0,.614,2.15),52.],
	["hand",Vector3(.176,1.329,1.847),Vector3(.0,1.104,1.162),57.],
	["basin",Vector3(3.9,.922,2.12),Vector3(-.18,.27,1.249),52.],
]
const CITY:={
	"alley":"Аллея Нефтяников", "spring":"Родник Прохладный", "park":"Родник в парке «Яшьлек»",
	"fountain":"Фонтан Балерины", "water":"Городской пляж","crossing":"Крытый переход",
	"village":"Улица Осипенко","downtown":"Площадь Ленина","evening":"Маяк",
	"jubilee":"Парк Юбилейный", "work":"Лениногорскнефть","river":"Мостик через Камышлу"
}
class Stage:
	extends "res://game/main.gd"
	signal assembled
	func run_tour()->void:assembled.emit()
var g:Stage
var label:="sample"
var fr:=Transform3D(Basis(Vector3.UP,1.908796327),Vector3(-618.70,16.60,-234.49))
var snapshots:=0
var args:PackedStringArray
func _initialize()->void:call_deferred("run")
func shot(item:String,frames:=14)->void:
	for i in frames:await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	var result:=img.save_jpg(DIR+label+"_"+item+".jpg",.977)
	if result==OK:snapshots+=1
	print(item," ",g.sky.hour,"  calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"  prim ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
func aim(v:Array)->void:
	var lens:=g.walker.cam
	var from:Vector3=fr*v[1]
	g.walker.put(from.x,from.z,.0,.0)
	lens.fov=v[3]
	lens.global_transform=Transform3D(Basis.IDENTITY,from).looking_at(fr*v[2])
func performance_trial(title:String)->void:
	# Count completed frames using wall time. The fixed simulation step
	# keeps the pedestrians, cars and weather comparable across runs.
	Engine.max_fps=0
	var lens:=g.walker.cam
	var base:=lens.global_transform
	for i in 64:await process_frame
	var times:=PackedInt64Array()
	var samples:=PackedFloat32Array()
	var last:=Time.get_ticks_usec()
	for i in 151:
		lens.global_transform=base.rotated_local(Vector3.UP,.219*sin(i*TAU/150.))
		await RenderingServer.frame_post_draw
		var now:=Time.get_ticks_usec()
		if i>0:
			times.append(now-last)
			samples.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		last=now
	times.sort()
	samples.sort()
	print("Survey ",title," / 150 samples, median %.2f ms, p95 %.2f ms, %d draw calls"%
		[times[75]*.001,times[142]*.001,int(samples[75])])
	lens.global_transform=base

func boat()->void:
	g.sky.climate.configure(1,2,true)
	g.sky.set_hour(15.74,true)
	fr=Transform3D(Basis(Vector3.UP,-.687),Vector3(704.1,g.town.d.water[0].y+.062,113.1))
	for view:Array in [
		["boat",Vector3(3.43,1.67,-2.61),Vector3(0.,.26,.0),51.],
		["seats",Vector3(-1.14,1.41,.7),Vector3(-.2,.11,.08),64.],
		["bow",Vector3(1.,1.16,-2.75),Vector3(0.,.29,-1.34),53.],
		["motor",Vector3(-2.51,.79,3.8),Vector3(0.,.17,.54),51.],
		["boatPM",Vector3(-3.1,.71,-3.46),Vector3(0.,.21,.0),51.],
		["boatICE",Vector3(3.1,1.68,2.77),Vector3(0.,.29,.0),56.]]:
		if view[0]=="boatPM":g.sky.set_hour(19.51,true)
		if view[0]=="boatICE":
			g.sky.climate.configure(3,2,true)
			g.sky.set_hour(11.5,true)
		aim(view)
		await shot(view[0],26)
	g.sky.climate.configure(1,2,true)

func pool()->void:
	fr=Transform3D(Basis(Vector3.UP,.81),Vector3(-565.,3.54,81.)).translated_local(Vector3(-12.986,-1.46,20.781))
	g.sky.climate.configure(1,2,true)
	g.sky.set_hour(14.55,true)
	for view:Array in [
		["pool",Vector3(1.36,1.22,1.47),Vector3(0.,.29,-.21),54.],
		["pipe",Vector3(1.64,.81,-.87),Vector3(0.,.411,-.62),48.],
		["joint",Vector3(-.72,.97,-1.46),Vector3(0.,.509,-1.58),51.],
		["foam",Vector3(.51,.68,.39),Vector3(.0,.244,.0),42.],
		["poolPM",Vector3(1.61,.71,2.1),Vector3(0.,.34,-1.2),56.],
		["poolRain",Vector3(-1.38,1.32,1.27),Vector3(0.,.29,-.13),57.],
		["poolICE",Vector3(1.36,1.22,1.47),Vector3(0.,.29,-.21),54.]]:
		if view[0]=="poolPM":g.sky.set_hour(19.21,true)
		if view[0]=="poolRain":
			g.sky.climate.configure(1,4,true)
			g.sky.set_hour(10.49,true)
		if view[0]=="poolICE":
			g.sky.climate.configure(3,2,true)
			g.sky.set_hour(11.5,true)
		aim(view)
		await shot(view[0],26)
	g.sky.climate.configure(1,2,true)

func extra_views(id:String)->void:
	if args.has("mist") and id in ["village","water","spring","alley","river"]:
		var bank:=g.sky.mist
		for h:float in [4.42,5.21,18.9]:
			g.sky.set_hour(h,true)
			var name_:=id+"_"+str(roundi(h*100.))
			print("Low mist ",id," ",g.sky.elevation," ",bank.visible)
			await shot(name_,21)
			if not bank.visible:continue
			bank.visible=false
			g.sky.mist=null
			await shot(name_+"_clear",15)
			g.sky.mist=bank
		g.sky.set_hour(15.8,true)
	if args.has("light") and id in ["alley","water","spring","village","downtown","fountain"]:
		for pair:Array in [["dawn",5.21],["noon",11.87],["gold",18.46],["night",22.01]]:
			g.sky.set_hour(pair[1],true)
			await shot(id+"_"+pair[0],20)
		g.sky.set_hour(15.8,true)
	if args.has("benchmark") and id in ["alley","water","downtown"]:
		await performance_trial(id)
	if args.has("flight_cost") and id in ["alley","water"]:
		# Compare the same camera sweep and restore the caller's setting.
		var old:=g.life.garden.suppressed
		var clock:int=g.opt.flow
		g.opt.flow=0
		for off in [false,true,true,false]:
			g.life.garden.suppressed=off
			await performance_trial(id+("_off" if off else "_on"))
		g.life.garden.suppressed=old
		g.opt.flow=clock

func run()->void:
	args=OS.get_cmdline_user_args()
	var quality:=1
	var title:=false
	for a in args:
		if a.begins_with("prefix="):label=a.trim_prefix("prefix=").validate_filename()
		elif a in ["q0","q1","q2"]:quality=int(a.right(1))
		elif a in ["city","light","benchmark","flight_cost","mist"] or CITY.has(a):title=true
	DirAccess.make_dir_recursive_absolute(DIR)
	g=Stage.new()
	g.tour.append("test_survey,12,survey,-618.7,-234.49")
	root.add_child(g)
	await g.assembled
	g.life.garden.suppressed=args.has("no_flight")
	g.hud.root.hide()
	g.hud.black.hide()
	g.pause(true)
	g.opt.quality=quality
	g.quality(quality)
	g.sky.climate.configure(1,2,true)
	g.sky.set_hour(14.55,true)
	g.walker.suspended=true
	await process_frame
	for v:Array in VIEWS:
		if not args.has("spring") and not args.has(v[0]):continue
		aim(v)
		await shot(v[0],26 if not snapshots else 13)
	if args.has("spring") or args.has("dusk"):
		g.sky.set_hour(19.2,true)
		aim(VIEWS[0])
		await shot("late",24)
		g.sky.climate.configure(1,4,true)
		g.sky.set_hour(13.45,true)
		aim(VIEWS[2])
		await shot("damp",27)
	if args.has("boat"):await boat()
	if args.has("pool"):await pool()
	if title:
		g.sky.climate.configure(1,2,true)
		g.sky.set_hour(15.8,true)
		var landmarks:=Atlas.landmarks(g.town.d.spots)
		for id:String in CITY:
			if not args.has("city") and not args.has(id):
				if args.has("light") and id in ["alley","water","spring","village","downtown","fountain"]:pass
				elif args.has("mist") and id in ["village","water","spring","alley","river"]:pass
				elif args.has("flight_cost") and id in ["alley","water"]:pass
				elif not args.has("benchmark") or id not in ["alley","water","downtown"]:continue
			for m in landmarks:
				if m.title!=CITY[id]:continue
				g.walker.put(m.point.x,m.point.y,m.yaw,m.pitch)
				var eye:Vector3=g.walker.position+Vector3.UP*1.644
				g.walker.cam.global_transform=Transform3D(Basis.from_euler(Vector3(m.pitch,m.yaw,.0)),eye)
				g.walker.cam.fov=65.
				await shot(id)
				await extra_views(id)
				if id in ["alley","water","downtown","jubilee","work","evening"]:
					g.sky.set_hour(19.71,true)
					await shot(id+"PM")
					g.sky.set_hour(15.8,true)
				break
	g.queue_free()
	for k in 6:await process_frame
	await create_timer(.48).timeout
	print("Material survey ",snapshots," shots")
	quit(0 if snapshots else 1)
