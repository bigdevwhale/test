extends Node
## Short, deterministic foley for the metal catch, the two curtains and card stock.
## Kept on the World bus so the camera follows the player's effects volume.
const RATE:=24000
enum { DETENT, STOP, SHUTTER, PAPER, INDEX }
static var sounds:Array[AudioStreamWAV]=[]
var channels:Array[AudioStreamPlayer]=[]

static func _impact(t:float,body:float,noise:float)->float:
	if t<0. or t>.086:return 0.
	return exp(-t*108.)*(.46*sin(TAU*body*t)+.18*sin(TAU*body*2.83*t)) \
		+exp(-t*391.)*(noise*.82+sin(TAU*body*5.79*t)*.21)

static func _sound(code:int)->AudioStreamWAV:
	var length:float=[.092,.133,.331,.274,.14][code]
	var frames:=int(length*RATE)
	var bytes:=PackedByteArray()
	bytes.resize(frames*2)
	var rnd:=RandomNumberGenerator.new()
	rnd.seed=7045+code
	var low:=0.
	var fast:=0.
	for i in frames:
		var t:=float(i)/RATE
		var n:=rnd.randf_range(-1.,1.)
		low=lerpf(low,n,.102)
		fast=lerpf(fast,n,.67)
		var x:=0.
		match code:
			DETENT:x=_impact(t,1168.,n)*.4+_impact(t-.009,703.,n)*.32
			STOP:x=_impact(t,314.,n)*.71+_impact(t-.031,458.,n)*.33
			SHUTTER:
				x=_impact(t,978.,n)*.48+_impact(t-.018,342.,n)*.83
				x+=.39*_impact(t-.038,791.,n)+.88*_impact(t-.091,263.,n)
				x+=.44*_impact(t-.112,616.,n)+.28*_impact(t-.15,519.,n)
				x+=.5*low*smoothstep(.011,.026,t)*(1.-smoothstep(.068,.135,t))
				if t>.164 and t<.247:
					x+=.15*_impact(fposmod(t-.164,.009),882.-t*716.,n)
				x+=.45*_impact(t-.248,432.,n)
			PAPER:
				x=(.58*low+.37*(fast-low))*(.84+.16*sin(212.*t))*sin(PI*t/length)
				x+=.23*_impact(t-.186,589.,n)
			INDEX:x=_impact(t,1638.,n)*.46+_impact(t-.017,1008.,n)*.38
		bytes.encode_s16(i*2,roundi(tanh(x*1.35)*26100.))
	var clip:=AudioStreamWAV.new()
	clip.format=AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate=RATE
	clip.data=bytes
	return clip

func _ready()->void:
	for i in 5:
		if i>=sounds.size():sounds.append(_sound(i))
		var player:=AudioStreamPlayer.new()
		if AudioServer.get_bus_index(&"World")>=0:player.bus=&"World"
		player.stream=sounds[i]
		player.volume_db=[-19.,-13.,-5.,-10.,-16.][i]
		add_child(player)
		channels.append(player)

func play(code:int,rate:=1.)->void:
	var channel:=channels[code]
	channel.pitch_scale=rate
	channel.play()

func stop()->void:
	for p in channels:p.stop()
