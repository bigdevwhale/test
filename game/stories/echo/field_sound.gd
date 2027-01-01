extends Node
## Six seconds of mono location stems sit under a moving stereo pickup.
## Mix the three audible sources together before the tunable analogue filter.
const FILE:="res://data/story_echo.bin"
const LAYERS:=[[0,4,3],[1,5,3],[2,6,3]]
const RATE:=24000
const CYCLE:=153600
const HZ:=[160.,260.,430.,700.,1100.,1800.,2900.]
const LATCH:=0
const STOP:=1
const TICK:=2
const KNOCK:=3
const REPLAY:=4
var index:=0
var stems:Array[PackedByteArray]=[]
var effects:Array[AudioStreamWAV]=[]
var keys:Array[AudioStreamPlayer]=[]
var next:=0
var player:=AudioStreamPlayer.new()
var monitor:AudioStreamGeneratorPlayback
var capacity:=0
var queued:=0
var reserve:=.142
var cursor:=0
var gain:=[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
var previous:=[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
var x1:=Vector2.ZERO
var x2:=Vector2.ZERO
var y1:=Vector2.ZERO
var y2:=Vector2.ZERO
var band:=.0
var ready_for_input:=false

func read_effect(pcm:PackedByteArray)->void:
	var sound:=AudioStreamWAV.new()
	sound.format=AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate=RATE
	sound.data=pcm
	effects.append(sound)

func start(site:int)->void:
	index=site
	var f:=FileAccess.open(FILE,FileAccess.READ)
	if not f or f.get_buffer(4).get_string_from_ascii()!="EC96" or f.get_32()!=RATE or f.get_32()!=CYCLE:
		push_error("Run python tools/novella_echo.py")
		return
	stems.resize(3)
	for i in 11:
		var count:=f.get_32()*2
		if i>=7:
			read_effect(f.get_buffer(count))
		elif i in LAYERS[index]:
			stems[LAYERS[index].find(i)]=f.get_buffer(count)
		else:f.seek(f.get_position()+count)
	if index==2:read_effect(stems[0].slice(0,roundi(RATE*2.35)*2))
	var route:="World" if AudioServer.get_bus_index("World")>=0 else "Master"
	for i in 4:
		var key:=AudioStreamPlayer.new()
		key.bus=route
		add_child(key)
		keys.append(key)
	var audio:=AudioStreamGenerator.new()
	audio.mix_rate=RATE
	audio.buffer_length=.28
	player.stream=audio
	player.bus=route
	add_child(player)
	player.play()
	monitor=player.get_stream_playback()
	if monitor:capacity=monitor.get_frames_available()
	ready_for_input=true

func sound(id:int)->void:
	if not ready_for_input:return
	if id==KNOCK or id==REPLAY:
		for key in keys:
			if key.playing and key.stream==effects[REPLAY]:key.stop()
	var effect:=keys[next]
	next=(next+1)%keys.size()
	effect.stream=effects[id]
	effect.pitch_scale=1.+(.05*next if id==KNOCK else .0)
	effect.volume_db=[-4.,-5.,-6.,-2.,-.3][id]
	effect.play()

static func pair(offset:float,strength:float)->Vector2:
	var right:=.92*clampf(offset*2.13,-1.,1.)
	return strength*Vector2(sqrt(.5-.5*right),sqrt(.5+.5*right))

func mix(count:int)->PackedVector2Array:
	var frames:=PackedVector2Array()
	frames.resize(count)
	var step0:Vector2=(gain[0]-previous[0])/count
	var step1:Vector2=(gain[1]-previous[1])/count
	var step2:Vector2=(gain[2]-previous[2])/count
	var main:Vector2=previous[0]
	var other:Vector2=previous[1]
	var air:Vector2=previous[2]
	var carrier:=TAU*float(HZ[roundi(band)])/RATE
	var alpha:=sin(carrier)*.24
	var b:=alpha/(1.+alpha)
	var a1:=-2.*cos(carrier)/(1.+alpha)
	var a2:=(1.-alpha)/(1.+alpha)
	var dry:=stems[0]
	var side:=stems[1]
	var trees:=stems[2]
	for i in count:
		main+=step0
		other+=step1
		air+=step2
		var p:=cursor*2
		var x:Vector2=(main*dry.decode_s16(p)+other*side.decode_s16(p)+air*trees.decode_s16(p))/32768.
		if index==1:
			var y:Vector2=b*(x-x2)-a1*y1-a2*y2
			x2=x1
			x1=x
			y2=y1
			y1=y
			x=.11*x+1.23*y
		frames[i]=x.clamp(Vector2(-.98,-.98),Vector2(.98,.98))
		cursor=(cursor+1)%CYCLE
	for j in 3:previous[j]=gain[j]
	return frames

func deliver(dt:float)->void:
	if not monitor:return
	# Keep enough headroom at low framerates, but retain steering response.
	var space:=monitor.get_frames_available()
	var available:=capacity-space
	# Some drivers pull 4096 samples in one callback. A small fixed
	# queue would produce a click each time such a device wakes up.
	var pulled:=float(queued-available)/RATE
	reserve=maxf(reserve-dt*.032,pulled+.026)
	var target:=roundi(clampf(maxf(1.7*dt+.045,reserve),.074,.243)*RATE)
	var count:=mini(space,target-available)
	queued=available
	if count>0:
		if monitor.push_buffer(mix(count)):queued+=count

func envelope(at:float)->float:
	if not ready_for_input:return .0
	var p:=roundi(fposmod(at,6.4)*RATE)
	var peak:=.0
	for i in 27:
		var j:=(p+13*i)%CYCLE
		peak=maxf(peak,absf(stems[0].decode_s16(2*j)/32768.))
	return peak

func shut()->void:
	if not ready_for_input:return
	player.stop()
	monitor=null
	for key in keys:key.stop()
	ready_for_input=false
