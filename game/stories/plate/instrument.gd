extends Control
## Finder over the actual camera. The old print and today's view share one 36 × 24 mm gate.
signal answer_accepted
signal solved

const Optics=preload("res://game/stories/plate/optics.gd")
const Mechanics=preload("res://game/stories/plate/mechanics.gd")
const Marks=preload("res://game/stories/plate/marks.gd")
const Glass=preload("res://game/stories/plate/finder.gdshader")
const FOCUS_NEAR:=0
const FOCUS_FAR:=18
const SENSITIVITY:=.00082
const RELEASE:=1.52

var camera:Camera3D
var sound:=Mechanics.new()
var glass:=ShaderMaterial.new()
var marks:=Marks.new()
var site:Dictionary
var index:int
var yaw:float
var pitch:float
var setting:float
var wheel:float
var match_view:=false
var comparing:=false
var overlay:=0.
var age:=0.
var failed:=0
var rebound:=0.
var hint_time:=0.
var exposed:=-1.
var pulling:=false
var margin:=0.
var shown:=0.
var complete:=false
var ended:=false
var held:Dictionary={}
var repeat:=0.
var shade:=0.
var card:Vector4
var fresh:Vector4
var format:=Vector2.ONE

static func sites()->Array:return Optics.sites()

func setup(game,step:int)->void:
	index=step
	site=sites()[index]
	camera=game.walker.cam
	yaw=site.yaw
	pitch=site.pitch
	setting=[site.lens,24.,7.][index]
	wheel=setting
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(sound)
	var ground:=ColorRect.new()
	ground.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ground.material=glass
	glass.shader=Glass
	glass.set_shader_parameter("negative",Optics.plate(index))
	glass.set_shader_parameter("mode",index)
	add_child(ground)
	marks.mouse_filter=Control.MOUSE_FILTER_IGNORE
	marks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	marks.finder=self
	add_child(marks)
	sound.play(Mechanics.PAPER,.89)
	_apply()

func _direction(plus:Key,minus:Key)->int:
	return int(held.has(plus))-int(held.has(minus))

func _look(dx:float,dy:float)->void:
	yaw=clampf(yaw-dx,site.bearing-.53,site.bearing+.53)
	pitch=clampf(pitch-dy,site.tilt-.39,site.tilt+.39)

func _dial(direction:int)->void:
	if index==0:return
	var previous:=setting
	if index==1:setting=clampf(setting+direction*2.,20.,68.)
	else:setting=clampf(setting+direction,FOCUS_NEAR,FOCUS_FAR)
	if setting!=previous:sound.play(Mechanics.DETENT,1.+direction*.062)
	else:sound.play(Mechanics.STOP,.87)

func _error()->Vector3:
	# Roughly two percent of the print height in each direction. As in a
	# viewfinder, precise placement is less critical with a short lens.
	var tolerance:=atan(24.*(.023+.002*minf(4.,failed))/float(site.lens))
	var focus:=0.
	if index==1:focus=(setting-site.lens)*.77
	if index==2:focus=(setting-site.focus)*(1.12 if failed<4 else .84)
	return Vector3((yaw-site.bearing)/tolerance,(pitch-site.tilt)/tolerance,focus)

func _ready_to_take()->bool:
	var err:=_error().abs()
	return maxf(maxf(err.x,err.y),err.z)<=1.

func _release()->void:
	if rebound>.31:return
	if _ready_to_take():
		exposed=0.
		held.clear()
		comparing=false
		wheel=setting
		sound.play(Mechanics.SHUTTER)
		# The final print still needs to be uncovered by hand.
		if index!=2:answer_accepted.emit()
	else:
		failed+=1
		rebound=.57
		hint_time=3.4
		sound.play(Mechanics.STOP)

func handle(event:InputEvent)->void:
	if ended or complete:return
	var key:Key=KEY_NONE
	if event is InputEventKey:
		if event.echo:return
		key=event.keycode
		if event.physical_keycode in [KEY_Q,KEY_E] or key==KEY_NONE:key=event.physical_keycode
		if event.pressed:held[key]=true
		else:held.erase(key)
	if exposed>=0.:
		if index==2 and exposed>=RELEASE and margin<1.:
			if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
				pulling=event.pressed
			if event is InputEventMouseMotion and pulling:
				_uncover(event.relative.y/186.)
		return
	if event is InputEventMouseMotion:
		var ratio:=SENSITIVITY*camera.fov/45.
		_look(event.relative.x*ratio,event.relative.y*ratio)
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:_release()
			MOUSE_BUTTON_WHEEL_UP:_dial(1)
			MOUSE_BUTTON_WHEEL_DOWN:_dial(-1)
			MOUSE_BUTTON_RIGHT:_compare()
	elif event is InputEventKey and event.pressed:
		match key:
			KEY_SPACE:_compare()
			KEY_Q,KEY_E:
				_dial(1 if key==KEY_E else -1)
				repeat=.365
			KEY_ENTER,KEY_KP_ENTER:_release()

func _compare()->void:
	comparing=not comparing
	sound.play(Mechanics.PAPER,1.24 if comparing else 1.07)

func _uncover(delta:float)->void:
	var old:=margin
	margin=clampf(margin+delta,0.,1.)
	if old==0. and margin>0.:sound.play(Mechanics.PAPER,.78)
	if old<1. and margin>=1.:
		sound.play(Mechanics.PAPER,1.15)
		pulling=false
		answer_accepted.emit()

func tick(dt:float)->void:
	if ended or complete:return
	age+=dt
	rebound=maxf(0.,rebound-dt)
	hint_time=maxf(0.,hint_time-dt)
	if exposed<0.:
		var amount:=minf(dt,.1)*.252
		_look(_direction(KEY_RIGHT,KEY_LEFT)*amount,_direction(KEY_DOWN,KEY_UP)*amount)
		if _direction(KEY_E,KEY_Q)!=0:
			repeat-=dt
			if repeat<=0.:
				_dial(_direction(KEY_E,KEY_Q))
				repeat=.126
		wheel=lerpf(wheel,setting,1.-exp(-22.*dt))
		if absf(wheel-setting)<.01:wheel=setting
		var ready:=_ready_to_take()
		if ready and not match_view:sound.play(Mechanics.INDEX)
		match_view=ready
	else:
		if exposed<.33 and exposed+dt>=.33:sound.play(Mechanics.PAPER,.94)
		exposed+=dt
		if index==2:
			if exposed>=RELEASE and margin<1. and (held.has(KEY_SPACE) or held.has(KEY_DOWN)):
				_uncover(minf(dt,.1)*.89)
			if margin>=1.:shown+=dt
		if (index!=2 and exposed>3.) or (index==2 and shown>3.1):
			complete=true
			solved.emit()
			return
	overlay=move_toward(overlay,float(comparing),dt*4.8)
	shade=lerpf(shade,float(match_view),1.-exp(-dt*12.))
	_apply()

func _apply()->void:
	if size.x<1. or size.y<1.:return
	format=size/minf(size.y,size.x/1.53)
	var mm:float=wheel if index==1 else site.lens
	camera.fov=rad_to_deg(2.*atan(12.*format.y/(mm*Optics.GATE)))
	camera.global_basis=Basis.from_euler(Vector3(pitch,yaw,0.))
	var arrival:=smoothstep(.0,.54,age)
	var project:=smoothstep(0.,1.,overlay)
	var lay:=smoothstep(.075,.81,exposed)
	var across:=minf(.628,format.x*.5-.169)
	card=Vector4(-across,.152+(1.-arrival)*.58+project*.559,.437,-.116-(1.-arrival)*.1)
	card=card.lerp(Vector4(-.298,-.049,.651,-.059),lay)
	fresh=Vector4(.327,1.-.973*lay,.637,.067+(1.-lay)*.1)
	var defocus:=clampf((wheel-float(site.get("focus",wheel)))*.12,-1.,1.)
	glass.set_shader_parameter("shape",format)
	glass.set_shader_parameter("card",card)
	glass.set_shader_parameter("fresh",fresh)
	glass.set_shader_parameter("lens",Vector4(defocus,project,wheel,shade))
	glass.set_shader_parameter("shutter",Vector4(exposed,lay,smoothstep(.57,1.705,exposed),margin))
	glass.set_shader_parameter("catch",rebound)
	marks.queue_redraw()

func instruction()->String:
	if exposed>=0.:
		if index==2 and exposed>=RELEASE and margin<1.:
			return "Тяните обложку вниз с зажатой ЛКМ или держите пробел"
		return ""
	if match_view:return "Можно снимать"
	if hint_time>0. or age>13.:
		var e:=_error()
		if absf(e.z)>1. and (absf(e.z)>maxf(absf(e.x),absf(e.y))*.58 or age>18.):
			if index==1:return "Отдалите мозаику" if e.z>0. else "Приблизьте мозаику"
			return "Переведите резкость ближе" if e.z>0. else "Переведите резкость дальше"
		if absf(e.x)>absf(e.y):return "Чуть правее" if e.x>0. else "Чуть левее"
		return "Чуть ниже" if e.y>0. else "Чуть выше"
	return ["Совместите башенку с её силуэтом на снимке","Подберите масштаб по двум круглым окнам",
		"Сведите половинки колонны в кружке"][index]

func finish()->void:
	if ended:return
	ended=true
	held.clear()
	sound.stop()
	marks.finder=null
	hide()
