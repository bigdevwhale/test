extends Control
## Semaphore from the Black Rotunda. All timing lives in tick(), including
## the time spent pressing the shutter. A long exposure can never time out.
signal answer_accepted
signal solved

const LAMP:=preload("res://game/stories/beacon/lamp.gd")
const LIGHTS:=preload("res://game/stories/beacon/signals.gd")
const SHADE:=preload("res://game/stories/beacon/shade.gdshader")
const READOUT:=preload("res://game/stories/beacon/readout.gd")
const WATCH:=Vector2(1131.39,-529.)
const ROOF:=Vector3(949.164,12.7,174.137)
const CODE:=[[0,1,0],[1,0,1,0],[0,0,1,1,0]]
const LONG:=.38
const SENSITIVITY:=.00164

enum Phase { ASCEND, FIND, CALL, LISTEN, SEND, REPLY, GATHER, DONE }

static func sites()->Array:
	return [
		{"at":Vector2(1174.06,-524.17),"yaw":1.20,"pitch":.08,"name":"Поворот под ротондой","hint":"Встаньте у нижнего поворота тропы"},
		{"at":Vector2(1246.05,-581.86),"yaw":2.19,"pitch":-.14,"name":"Просвет между соснами","hint":"Поднимитесь к просвету между соснами"},
		{"at":Vector2(1299.58,-624.91),"yaw":.50,"pitch":.45,"name":"Чёрная ротонда","hint":"Встаньте у парапета Чёрной ротонды"}
	]

var station:=0
var cam:Camera3D
var saved:Transform3D
var old_fov:float
var eye:Vector3
var look:Vector2
var goal:Vector2
var phase:=Phase.FIND
var elapsed:=.0
var clock:=.0
var caught:=.0
var hint_time:=.0
var errors:=0
var missed:=-1
var miss_time:=.0
var accepted:=0
var received:=0
var receive_mark:=-1
var desired:Array=[]
var button:=0
var press_time:=.0
var stroke:=.0
var glint:=.0
var arrows:=Vector2.ZERO
var keys:Dictionary={}
var first_call:=true
var ended:=false
var feedback:=.0
var out:=.0
var shade:=ShaderMaterial.new()
var readout:=READOUT.new()
var lamp:=LAMP.new()
var lights:=LIGHTS.new()
var click:=AudioStreamPlayer.new()

func setup(game,index:int)->void:
	station=index
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cam=game.walker.cam
	saved=cam.global_transform
	old_fov=cam.fov
	eye=saved.origin
	var target:Vector3=game.town.gy(WATCH.x,WATCH.y)+Vector3.UP*2.1
	var site:Dictionary=sites()[station]
	look=Vector2(site.yaw,site.pitch)
	desired=CODE[station].duplicate()
	if station==1:desired.reverse()
	if station==2:
		phase=Phase.ASCEND
		for i in desired.size():desired[i]=1-desired[i]
		# The walker stays on the public landing. Only the camera climbs
		# the tower, under cover of a brief blink.
		eye=game.town.lookout+Vector3(-2.4,1.66,1.56)
		look=Vector2(2.43,-.105)
		target=ROOF
	var ray:=target-eye
	goal=Vector2(atan2(-ray.x,-ray.z),atan2(ray.y,Vector2(ray.x,ray.z).length()))
	var vignette:=ColorRect.new()
	add_child(vignette)
	vignette.mouse_filter=Control.MOUSE_FILTER_IGNORE
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.shader=SHADE
	vignette.material=shade
	add_child(readout)
	readout.mouse_filter=Control.MOUSE_FILTER_IGNORE
	readout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	readout.unit=self
	add_child(lamp)
	game.add_child(lights)
	lights.setup(game,cam,target,eye,station==2)
	add_child(click)
	click.stream=ratchet()
	click.bus=&"World"
	click.volume_db=-16.
	click.max_polyphony=3
	tick(.0)

# A sprung shutter and its soft second impact. No music or sampled recording.
static func ratchet()->AudioStreamWAV:
	var rng:=RandomNumberGenerator.new()
	rng.seed=97113
	var data:=PackedByteArray()
	data.resize(4200)
	var last:=.0
	for k in 2100:
		var t:=float(k)/32000.
		var noise:=rng.randf_range(-1.,1.)
		var strike:=noise-last*.74
		last=noise
		var b:=maxf(.0,t-.021)
		var clip:=strike*(exp(-t*241.)+(.32*exp(-b*178.) if b>.0 else .0))
		clip+=sin(13972.*t)*exp(-t*179.)*.43+sin(4288.*b)*exp(-b*123.)*.27
		data.encode_s16(k*2,clampi(int(clip*16000.),-32767,32767))
	var wav:=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=32000
	wav.data=data
	return wav

func sound(pitch:float)->void:
	if DisplayServer.get_name()=="headless":return
	click.pitch_scale=pitch
	click.play()

func enter(next:Phase)->void:
	phase=next
	elapsed=.0
	keys.clear()
	arrows=Vector2.ZERO
	button=0
	press_time=.0

func move_sight(change:Vector2)->void:
	look=goal+(look+change-goal).clamp(Vector2(-.66,-.37),Vector2(.66,.37))

func handle(event:InputEvent)->void:
	if ended or phase==Phase.DONE or phase==Phase.ASCEND:return
	var pressed:=false
	var id:=0
	if event is InputEventMouseMotion:
		if phase==Phase.FIND:move_sight(-event.relative*SENSITIVITY)
		return
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_RIGHT:
			if event.pressed and phase==Phase.SEND and not button:
				first_call=false
				miss_time=.0
				received=0
				enter(Phase.LISTEN)
			return
		if event.button_index!=MOUSE_BUTTON_LEFT:return
		pressed=event.pressed
		id=-1
	elif event is InputEventKey:
		if event.echo:return
		id=event.physical_keycode if event.physical_keycode else event.keycode
		pressed=event.pressed
		if id in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
			if phase==Phase.FIND:
				keys[id]=pressed
				arrows=Vector2(int(keys.get(KEY_LEFT,false))-int(keys.get(KEY_RIGHT,false)),
					int(keys.get(KEY_UP,false))-int(keys.get(KEY_DOWN,false)))
			elif phase==Phase.SEND and pressed and not button and id in [KEY_LEFT,KEY_RIGHT]:
				sound(.95)
				record(int(id==KEY_RIGHT))
			return
		if id not in [KEY_SPACE,KEY_E]:return
	else:return
	if phase==Phase.FIND and pressed:
		if look.distance_to(goal)>.059:
			hint_time=3.
			return
		enter(Phase.CALL)
	if phase==Phase.CALL and pressed:
		enter(Phase.LISTEN)
		stroke=.29
		sound(1.)
		return
	if phase!=Phase.SEND:return
	if pressed and not button:
		button=id
		press_time=.0
		miss_time=.0
		sound(1.05)
	elif not pressed and button==id:
		button=0
		record(int(press_time>=LONG))
		press_time=.0

func record(mark:int)->void:
	stroke=maxf(.075,(.59 if mark==1 else .21)-press_time)
	miss_time=.0
	if mark!=desired[accepted]:
		missed=mark
		errors+=1
		miss_time=1.46
		return
	accepted+=1
	feedback=.24
	if accepted==desired.size():
		enter(Phase.REPLY)
		answer_accepted.emit()

func receive(word:Array,time:float)->float:
	var amount:=.035
	receive_mark=-1
	for i in word.size():
		var length:=.62 if word[i]==1 else .23
		if time<.0:break
		if time<length:
			amount=2.05*smoothstep(.0,.032,time)*(1.-smoothstep(length-.065,length,time))
			receive_mark=i
			break
		received=maxi(received,i+1)
		time-=length+.34
	if time>=.0 and receive_mark<0:
		if phase==Phase.LISTEN:enter(Phase.SEND)
		elif time>.48:enter(Phase.GATHER)
	return amount

func tick(dt:float)->void:
	if ended or phase==Phase.DONE:return
	elapsed+=dt
	clock+=dt
	hint_time=maxf(.0,hint_time-dt)
	miss_time=maxf(.0,miss_time-dt)
	feedback=maxf(.0,feedback-dt)
	if button:press_time+=dt
	if stroke>.0:
		stroke=maxf(.0,stroke-dt)
		if stroke<=.0 and not button:sound(.71)
	var blink:=.0
	if phase==Phase.ASCEND:
		blink=smoothstep(.15,.55,elapsed)*(1.-smoothstep(.72,1.31,elapsed))
		if elapsed>=1.31:enter(Phase.FIND)
	elif phase==Phase.FIND:
		var gap:=look.distance_to(goal)
		move_sight(arrows.limit_length()*(.21 if gap<.10 else .46)*dt)
		if look.distance_to(goal)<.044:
			caught+=dt
			look=look.lerp(goal,1.-exp(-dt*5.2))
			if caught>.22:enter(Phase.CALL)
		else:caught=.0
	elif phase!=Phase.GATHER:look=look.lerp(goal,1.-exp(-dt*9.))
	var pulse:=maxf(.0,cos(clock*3.1))
	glint=.51+.91*pow(pulse,8.)
	if phase==Phase.LISTEN:glint=receive(CODE[station],elapsed-(.94 if first_call else .39))
	elif phase==Phase.REPLY:glint=receive(desired,elapsed-.74)
	elif phase==Phase.SEND:glint=.37+.12*pulse
	var after:=elapsed if phase==Phase.GATHER else .0
	if phase==Phase.GATHER:
		glint=.8+.24*pulse
		if after>=(11.15 if station==2 else 1.15):
			phase=Phase.DONE
			solved.emit()
			return
	var fov:=lerpf(minf(64.,old_fov),49.,smoothstep(.0,.83,clock))
	if station==2:
		fov=49.
		var wide:=smoothstep(.22,4.49,after)
		look=goal.lerp(Vector2(2.60,-.053),wide) if after>.0 else look
		fov=49.+wide*13.
	if phase!=Phase.ASCEND or elapsed>.61:
		cam.global_transform=Transform3D(Basis.from_euler(Vector3(look.y,look.x,.0)),eye)
		cam.fov=fov
	out=smoothstep(.0,1.02 if station==2 else .81,after)
	var rise:=smoothstep(.0,.69,clock-(.73 if station==2 else .0))
	var spill:=1. if button or stroke>.0 else .0
	var gauge:=clampf(press_time/(LONG*1.35),.0,1.) if button else .0
	lamp.pose(look-goal,spill,gauge,clock,dt)
	var h:=minf(size.y*.63,size.x*.405)
	lamp.size=Vector2(h*992./760.,h)
	lamp.position=Vector2(size.x-lamp.size.x*.966,size.y-h*(.943-rise*.04)+h*(out+1.-rise))
	lamp.visible=out<.999
	shade.set_shader_parameter("blink",blink)
	shade.set_shader_parameter("light",lamp.shutter)
	shade.set_shader_parameter("opacity",1.-out*.74)
	readout.modulate.a=(1.-out)*rise
	readout.queue_redraw()
	lights.show_signal(glint if phase!=Phase.ASCEND else .0,lamp.shutter,clock,after)

func finish()->void:
	if ended:return
	ended=true
	if is_instance_valid(click):click.stop()
	if is_instance_valid(lights):
		lights.hide()
		lights.queue_free()
	if is_instance_valid(cam) and cam.is_inside_tree():
		cam.global_transform=saved
		cam.fov=old_fov
	if is_instance_valid(readout):readout.unit=null
	hide()

func _exit_tree()->void:
	finish()
