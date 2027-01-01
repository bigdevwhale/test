extends SceneTree
## Original silent location shots for the in-game projector.
## --fixed-fps 24 --resolution 1920x1080 --script res://tests/novella_montage.gd -- --take
## ffmpeg -framerate 24 -i build/novellas/film/%04d.jpg -vf "scale=1600:900:force_original_aspect_ratio=increase:flags=lanczos,crop=1600:900,setsar=1" -c:v libtheora -q:v 7 -pix_fmt yuv420p -g 96 -an data/august.ogv
## Add --window to develop just the alternate lantern shot under film/window.
class Stage:
	extends "res://game/main.gd"
	signal assembled
	func run_tour()->void:assembled.emit()

const FPS:=24
const DIR:="res://build/novellas/film/"
const GLOW=preload("res://game/stories/beacon/signals.gd")
# [name, seconds, time, x, z, height, bearing, pitch, focal angle, travelling delta]
const CUTS:=[
	["start",5.5,19.41,491.,-102.,4.7,298.,-3.,49.,Vector3(-3.2,-.54,-2.31),6.,.4],
	["water",3.5,18.42,325.,-151.,4.7,54.,3.4,46.,Vector3(.62,-.13,-2.14),14.,-3.],
	["stairs",5.,19.25,398.32,-256.26,1.66,17.,18.5,30.,Vector3(.38,1.29,-3.32),-1.6,1.6],
	["spring",3.5,18.45,-614.,-238.,2.08,237.,-11.,47.,Vector3(-1.61,-.07,.88),-4.,-7.],
	["jump",4.5,19.42,-475.,-79.,1.75,47.,5.,39.,Vector3(1.23,.22,-.92),3.,1.],
	["station",4.5,19.32,82.,3879.,1.65,-143.,-1.,41.,Vector3(-1.92,.17,-1.49),8.,6.],
	["track",4.5,19.55,93.7,3947.2,1.72,-81.,-11.,48.,Vector3(-2.01,2.4,-1.76),4.,4.],
	["hill",3.5,20.36,1313.,-606.,4.,311.,10.,46.,Vector3(2.,2.,-3.),-5.,11.],
	["windows",6.5,20.66,.0,.0,.0,-146.,-12.,55.,Vector3(.0,.48,-.4),-4.,9.2],
	["pond",7.,19.93,765.,36.,8.,278.,-8.,47.,Vector3(-6.,2.,-2.8),6.,7.]]
var g:Stage
var n:=0
var single_window:=false
const WINDOW=preload("res://game/stories/beacon/instrument.gd").ROOF
var signals:GLOW
var lens:Camera3D
var props
var errors:=0

func _initialize()->void:run.call_deferred()

func floor_at(p:Vector2)->Vector3:
	return Vector3(p.x,g.world.ground(p.x,p.y)+g.town.lift(p.x,p.y),p.y)

func body(pos:Vector2,kind:int,dye:int,face:float,action:Dictionary,who:int)->void:
	g.figures.draw(floor_at(pos),deg_to_rad(face),.225,kind,dye,1.,.0,.0,0,false,who,action)

func scene(i:int,t:float)->void:
	var r:Array=CUTS[i]
	var start:Vector3=floor_at(Vector2(r[3],r[4]))+Vector3.UP*r[5]
	if i==8:start=g.town.lookout+Vector3(-2.4,1.66,1.56)
	var yaw:=deg_to_rad(-float(r[6])-r[10]*t)
	var tilt:=deg_to_rad(float(r[7])+r[11]*t)
	var eye:Vector3=start+r[9]*t
	lens.fov=r[8]
	if single_window:
		var ray:=WINDOW-eye
		var ease:=smoothstep(-.19,1.08,t)
		yaw=atan2(-ray.x,-ray.z)-lerpf(.18,-.012,ease)
		tilt=asin(ray.y/ray.length())+lerpf(.096,-.038,ease)
		lens.fov=lerpf(46.,23.,ease)
	lens.global_transform=Transform3D(Basis.from_euler(Vector3(tilt,yaw,.0)),eye)
	g.figures.reset()
	if i==2:
		var step:=Vector2(3.51,-20.66).normalized()
		var p:=Vector2(398.32,-256.26)+step*12.84+step.orthogonal()*.53
		body(p,1,12,26.,{"mode":"wave","time":t*3.1,"amount":.975*smoothstep(.04,.25,t)*(1.-smoothstep(.76,.97,t)),"gaze":-.48,"pitch":-.257,"smile":.66},96)
	if i==4:
		var down:=Vector2(-52.86,31.49).normalized()
		var lip:=Vector2(-420.76,-118.64)+Vector2(down.y,-down.x)*6.986
		body(lip+down*57.9,2,7,-42.,{"mode":"talk","amount":.86*sin(t*PI),"gaze":-.22,"pitch":-.32,"time":t*4.},95)
		body(lip+down*59.4,25,6,104.,{"gaze":.13,"pitch":.35+.115*sin(t*9.),"time":t*4.},102)
	if i==5:
		var q:=Vector2(75.43,3886.72)
		body(q,6,7,-98.,{"mode":"watch","amount":.97*smoothstep(.07,.31,t)*(1.-smoothstep(.59,.83,t)),"gaze":-.21+.69*smoothstep(.66,.91,t),"pitch":-.096,"time":t*4.},97)
	if props:props.objects.ticket.visible=i==5
	if i==8:
		if not signals:
			signals=GLOW.new()
			g.add_child(signals)
			signals.setup(g,lens,WINDOW,eye,not single_window)
		if single_window:
			var light:=.0
			for pulse in [Vector2(.137,.224),Vector2(.346,.587),Vector2(.722,1.15)]:
				light+=smoothstep(pulse.x-.036,pulse.x,t)*(1.-smoothstep(pulse.y,pulse.y+.041,t))
			signals.show_signal(lerpf(.021,.76,light),.0,t*6.5,.0)
		else:signals.show_signal(.81,.0,5.+t*6.5,.04+t*8.)
	elif signals:
		signals.free()
		signals=null
	g.figures.show()

func run()->void:
	single_window=OS.get_cmdline_user_args().has("--window")
	var folder:=DIR+"window/" if single_window else DIR
	DirAccess.make_dir_recursive_absolute(folder)
	g=Stage.new()
	g.tour.append("test_montage")
	root.add_child(g)
	await g.assembled
	g.hud.root.hide()
	g.hud.black.hide()
	g.staging=true
	g.pause(true)
	g.walker.set_process(false)
	lens=g.walker.cam
	if g.get("cinema"):props=g.cinema.finds
	else:
		props=preload("res://game/stories/artifacts/finds.gd").new()
		g.add_child(props)
		props.setup(g)
	for id:String in props.objects:props.taken(id,true)
	g.people.reset()
	g.sky.climate.configure(1,2,true)
	g.figures.weather(g.sky.climate)
	var full:=OS.get_cmdline_user_args().has("--take")
	for i in CUTS.size():
		if single_window and i!=8:continue
		var cut:Array=CUTS[i]
		var count:=roundi(cut[1]*FPS) if full else 3
		g.sky.set_hour(cut[2],true)
		g.town.festive.update(g.sky.climate.months.w,g.sky.night)
		scene(i,.0)
		for warm in 14:await process_frame
		for j in count:
			scene(i,float(j)/float(count-1))
			await process_frame
			await RenderingServer.frame_post_draw
			var img:=root.get_texture().get_image()
			var name:=("%04d"%n) if full else ("%s_%d"%[cut[0],j])
			if img.save_jpg(folder+name+".jpg",.96)!=OK:errors+=1
			n+=1
		print("Film ",cut[0]," end frame ",n," failed ",errors)
	quit(0 if errors==0 else 1)
