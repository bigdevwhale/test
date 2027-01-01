extends SceneTree
## Repeatable street portraits. Run with --single-threaded-scene and
## --windowed --position 9000,9000 --fixed-fps 30 --resolution 1920x991
## --script res://tests/portrait_city.gd -- label
## Uses the player's camera, real sky, renderer and unmodified pedestrian rigs.
const Person=preload("res://game/residents/person.gd")
const Speech=preload("res://game/residents/voice_motion.gd")
const DIR:="res://build/novellas/portraits/"
const DT:=1./30.
# Place, heading, hour, range, aim height. Residents use their usual
# variant, palette, lateral and depth offsets, yaw, and line or activity.
const SHOTS:=[
	[Vector2(301.11,-178.97),-17.,14.1,1.08,1.52,[[5,6,.0,.0,18.,"anna","ch_vase2"]]],
	[Vector2(301.12,-180.82),21.,11.2,1.29,1.51,[[2,7,-.02,.0,-43.,"timur","driver"]]],
	[Vector2(-535.33,-115.57),-23.,16.6,1.14,1.45,[[9,10,.04,.0,26.,"nina","ch_books2"]]],
	[Vector2(-535.33,-115.57),127.,18.7,1.28,1.51,[[6,4,.02,.0,-35.,"lena","wait"]]],
	[Vector2(75.4,3887.),-155.,19.46,.98,1.64,[[1,12,-.07,.0,22.,"listen"]]],
	[Vector2(75.4,3887.),-128.,13.04,1.97,1.31,[[13,1,-.38,.22,31.,"walk"],[18,12,.43,.0,-34.,"walk"]]],
	[Vector2(301.11,-178.97),-37.,17.26,1.25,1.34,[[26,6,-.33,.0,37.,"listen"],[7,14,.32,.28,-71.,"talk"]]],
	[Vector2(301.12,-180.82),21.,11.2,2.77,1.25,[[0,5,-1.23,.31,5.,"walk"],[4,4,-.37,.11,10.,"walk"],[16,6,.32,.0,22.,"walk"],[22,4,1.16,.52,-21.,"walk"]]],
	[Vector2(-535.33,-115.57),-23.,17.79,1.11,1.57,[[12,3,.0,.0,-28.,"timur","duet_boot2"]]]
]
class Stage:
	extends "res://game/main.gd"
	signal assembled
	func run_tour()->void:assembled.emit()

var g:Stage
var db:Dictionary

func _initialize()->void:
	if DisplayServer.get_name()=="headless":
		print("Street portraits require a GPU")
		quit()
		return
	run.call_deferred()

func actor(cast:Array,frame:Transform3D,eye:Vector3)->void:
	var a:=Person.new()
	a.kind=cast[0]
	a.dye=cast[1]
	var pos:=frame*Vector3(cast[2],.0,cast[3])
	pos.y=g.world.ground(pos.x,pos.z)+g.town.lift(pos.x,pos.z)
	a.xz=Vector2(pos.x,pos.z)
	a.y=pos.y
	a.look=frame.basis.get_euler().y+deg_to_rad(cast[4])
	var line:=cast.size()==7
	var walking:bool=cast[5]=="walk"
	a.identify(562+a.kind,"idle" if line else cast[5],g.figures,.759)
	a.pace=.92 if walking else .0
	a.distance=pos.distance_to(eye)
	var aim:=Vector2(eye.x,eye.z) if not walking else Vector2.INF
	var track:=Speech.new()
	if line:
		var words:Array=db[cast[5]][cast[6]]
		track.setup()
		track.start(cast[5],cast[6])
		a.say_for(float(words[1]),cast[6],words[0])
		a.react("talk",float(words[1])+.35,aim)
	var action:Dictionary
	for i in 22:
		if line:
			a.mouth=track.at(i*DT)
			a.inflections=track.inflection(i*DT)
		action=a.pose(DT,eye,aim,eye.y-a.y-a.eyes_high,true)
		action.dt=DT
		a.consider(DT)
	g.figures.draw(pos,a.look+a.body_yaw,fposmod(.18+.317*a.kind,1.),a.kind,a.dye,1.,a.pace,.0,0,false,a.uid,action)

func run()->void:
	var args:=OS.get_cmdline_user_args()
	var label:=args[0] if not args.is_empty() and args[0].is_valid_filename() else "current"
	DirAccess.make_dir_recursive_absolute(DIR)
	g=Stage.new()
	g.tour.append("test_portraits")
	root.add_child(g)
	await g.assembled
	g.hud.root.hide()
	g.hud.black.hide()
	g.staging=true
	g.pause(true)
	g.walker.set_process(false)
	g.people.reset()
	db=JSON.parse_string(FileAccess.get_file_as_string("res://data/street_voices.json"))
	g.sky.climate.configure(1,2,true)
	g.figures.weather(g.sky.climate)
	var cam:Camera3D=g.walker.cam
	for i in SHOTS.size():
		var s:Array=SHOTS[i]
		var at:Vector2=s[0]
		var h:float=g.world.ground(at.x,at.y)+g.town.lift(at.x,at.y)
		var heading:=deg_to_rad(s[1])
		var base:=Transform3D(Basis(Vector3.UP,heading),Vector3(at.x,h,at.y))
		var eye:=base*Vector3(.0,1.625,s[3])
		var tilt:=atan2(s[4]-1.625,s[3])
		g.walker.put(eye.x,eye.z,heading,tilt)
		cam.fov=71.
		cam.global_transform=Transform3D(Basis.from_euler(Vector3(tilt,heading,.0)),eye)
		g.sky.set_hour(s[2],true)
		g.town.festive.update(g.sky.climate.months.w,g.sky.night)
		g.flora.follow(eye)
		g.figures.reset()
		g.figures.motion.clock=12.416
		for cast in s[5]:actor(cast,base,eye)
		g.figures.show()
		for j in 14:await process_frame
		await RenderingServer.frame_post_draw
		var frame:=root.get_texture().get_image()
		if frame.save_jpg(DIR+"%s_%02d.jpg"%[label,i],.988)!=OK:
			quit(1)
			return
		print("Street portrait ",i," ",frame.get_size())
	quit()
