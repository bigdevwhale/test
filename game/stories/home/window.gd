extends Node3D
## The grandfather's window. Fiction placed on a ground-floor opening of a
## block close to the alley. The facade keeps its own glazing underneath.
## Two quick taps, a pause and one more. Nobody can fail this for long.
const Craft=preload("res://game/stories/theatre/craft.gd")
const Glow=preload("res://game/stories/home/window.gdshader")
# Middle of the garden elevation, see folded_block() in kuibysheva_homes.gd.
const WALL:=Vector2(171.865,156.805)
const ANGLE:=.8099
const SPOT:=Vector2(173.53,158.39)
const SILL_HEIGHT:=-.698
const WIDTH:=1.497
const HEIGHT:=1.492
const REPLY:=[1.95,2.21,2.93]
const LINE_AT:=3.95
signal answered
var craft:=Craft.new()
var mat:=ShaderMaterial.new()
var lamp:=OmniLight3D.new()
var tap:=AudioStreamPlayer3D.new()
var voice:=AudioStreamPlayer3D.new()
var gift:=Node3D.new()
var sound:AudioStreamWAV
var hits:=PackedFloat32Array()
var clock:=.0
var tries:=0
var since:=-1.
var lit:=.0

static func glass_tap()->AudioStreamWAV:
	# Knuckles on a thin pane: a dull body and two short, damped partials.
	var rate:=22050
	var n:=int(rate*.17)
	var data:=PackedByteArray()
	data.resize(n*2)
	var noise:=RandomNumberGenerator.new()
	noise.seed=43
	for i in n:
		var t:=float(i)/rate
		var v:=.62*sin(TAU*286.*t)*exp(-t*46.)+.30*sin(TAU*1130.*t)*exp(-t*72.)+.16*sin(TAU*2470.*t)*exp(-t*105.)
		v+=noise.randf_range(-1.,1.)*.34*exp(-t*420.)
		data.encode_s16(i*2,int(clampf(v*smoothstep(.0,.0007,t),-1.,1.)*28000.))
	var wav:=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=rate
	wav.data=data
	return wav

## The last three taps. After two wrong attempts any three will be heard.
static func rhythm(at:PackedFloat32Array,lenient:=false)->bool:
	if at.size()<3:return false
	var a:=at[-2]-at[-3]
	var b:=at[-1]-at[-2]
	if lenient:return a<2.6 and b<2.6
	return a>=.05 and a<=.62 and b>=.3 and b<=2.4 and b>=a*1.3

func setup()->void:
	transform=Transform3D(Basis(Vector3.UP,ANGLE),Vector3(WALL.x,SILL_HEIGHT,WALL.y))
	mat.shader=Glow
	var pane:=MeshInstance3D.new()
	var quad:=QuadMesh.new()
	quad.size=Vector2(WIDTH,HEIGHT)
	pane.mesh=quad
	pane.position=Vector3(.0,HEIGHT*.5,.125)
	pane.material_override=mat
	pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pane)
	var w:=WIDTH*.5
	var c:=craft
	# Painted boxes hide the plastic frame of the ordinary window.
	for s:float in [-1.,1.]:c.box(Vector3(s*(w+.03),HEIGHT*.5,.085),.12,HEIGHT+.2,.17,c.PINE)
	c.box(Vector3(.0,HEIGHT+.035,.085),WIDTH+.18,.12,.17,c.PINE)
	c.box(Vector3(.0,-.045,.15),WIDTH+.3,.06,.34,c.PINE)
	for x:float in [-.25,.25]:c.box(Vector3(x,HEIGHT*.5,.143),.05,HEIGHT,.036,c.PINE)
	c.box(Vector3(.0,HEIGHT*.76,.143),WIDTH,.042,.034,c.PINE)
	c.rod(Vector3(.222,.63,.16),Vector3(.222,.63,.19),.008,c.BRASS)
	c.rod(Vector3(.222,.63,.19),Vector3(.222,.55,.19),.009,c.BRASS)
	c.finish(self)
	# An empty film reel has always stood here. The envelope comes later.
	var hub:=Vector3(-.52,.09,.235)
	for z:float in [-.014,.014]:
		c.circle(hub+Vector3(.0,.0,z),Vector3.BACK,.098,.007,c.TIN)
		for i in 3:
			var r:=Vector2.from_angle(TAU*i/3.+.3)*.094
			c.rod(hub+Vector3(.0,.0,z),hub+Vector3(r.x,r.y,z),.006,c.ZINC,6)
	c.rod(hub-Vector3.BACK*.018,hub+Vector3.BACK*.018,.03,c.COPPER,18)
	c.finish(self)
	c.box(Vector3(.46,-.006,.235),.24,.012,.165,c.ROPE,Basis(Vector3.UP,.21))
	c.box(Vector3(.455,.006,.233),.2,.01,.135,Color("f4ead2"),Basis(Vector3.UP,-.08))
	c.finish(gift)
	gift.hide()
	add_child(gift)
	lamp.position=Vector3(.0,.72,.62)
	lamp.light_color=Color("ffb469")
	lamp.omni_range=4.6
	lamp.omni_attenuation=1.35
	lamp.light_specular=.0
	lamp.light_energy=.0
	add_child(lamp)
	tap.position=Vector3(.1,.7,.16)
	tap.bus=&"World"
	tap.unit_size=3.2
	tap.max_distance=24.
	sound=glass_tap()
	tap.stream=sound
	add_child(tap)
	voice.position=Vector3(.1,1.2,.1)
	voice.bus=&"World"
	voice.unit_size=3.4
	voice.max_distance=26.
	voice.attenuation_filter_cutoff_hz=6200.
	add_child(voice)

func play(gain:float,rate:float)->void:
	tap.volume_db=gain
	tap.pitch_scale=rate
	tap.play()

## Lida answers through the open casement. Returns the length of her line.
func speak()->float:
	var path:="res://snd/neighbours/lida_window.ogg"
	if not ResourceLoader.exists(path):return .0
	voice.stream=load(path)
	voice.play()
	return voice.stream.get_length()

func busy()->bool:return since>=.0

## Returns true when the person inside has recognised the signal.
func knock()->bool:
	if busy():return false
	play(-1.,1.+.03*sin(clock*7.))
	if not hits.is_empty() and clock-hits[-1]>2.6:
		if hits.size()>=2:tries+=1
		hits.clear()
	hits.append(clock)
	if hits.size()<3:return false
	if rhythm(hits,tries>=2):
		since=.0
		hits.clear()
		tries=0
		return true
	# A stray tap shifts the phrase along, so a fourth can still complete it.
	hits=hits.slice(-2)
	tries+=1
	return false

func tick(dt:float,night:float,open:bool,waiting:bool)->void:
	clock+=dt
	var from:=since
	if busy():
		since+=dt
		for i in REPLY.size():
			if from<REPLY[i] and since>=REPLY[i]:play(-8.,.86)
		if from<LINE_AT and since>=LINE_AT:answered.emit()
		if since>7.5:since=-1.
	var on:=(1. if waiting else smoothstep(.12,.4,night)) if open else .0
	if busy():on=smoothstep(.7,1.5,since)
	lit=move_toward(lit,on,dt*1.6)
	gift.visible=waiting and (not busy() or since>LINE_AT-.3)
	mat.set_shader_parameter("lit",lit)
	mat.set_shader_parameter("clock",clock)
	mat.set_shader_parameter("power",lerpf(.95,.68,night))
	mat.set_shader_parameter("figure",smoothstep(1.1,1.9,since)*(1.-smoothstep(5.6,7.4,since)) if busy() else .0)
	lamp.light_energy=lit*lerpf(.25,1.15,night)
	lamp.visible=lit>.01
