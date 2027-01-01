extends RefCounted
## Both tracks use the source clip's playback clock. Only the two live
## audio channels need to decode and retain their current control data.
const SOURCE:="res://data/voice_motion.json"
const NONE:=Vector2(-1.,0.)
var rate:=50.
var index:Dictionary={}
var frames:=PackedByteArray()
var prosody:Dictionary={}
var cues:=PackedByteArray()
var cursor:=.0
var lag:=.0

func setup()->void:
	if not FileAccess.file_exists(SOURCE):return
	var data=JSON.parse_string(FileAccess.get_file_as_string(SOURCE))
	if not data is Dictionary or not data.get("clips") is Dictionary:return
	rate=clampf(float(data.get("rate",50)),1.,120.)
	index=data.clips
	if data.get("prosody") is Dictionary:prosody=data.prosody
	lag=clampf(AudioServer.get_output_latency(),.0,.165)

func start(voice:String,key:String)->void:
	var path:=voice+"_"+key
	frames=Marshalls.base64_to_raw(index[path]) if index.has(path) else PackedByteArray()
	cues=Marshalls.base64_to_raw(prosody[path]) if prosody.has(path) else PackedByteArray()
	if cues.size()!=2*frames.size():cues.clear()
	cursor=.0

func inflection(seconds:float)->Vector4:
	# Relative pitch, syllable prominence, sibilance and lip pressure.
	# Older data with just a jaw and width track remains playable.
	var sample:=maxf(.0,seconds)*rate
	var i:=floori(sample)*4
	if i+7>=cues.size():return Vector4.ZERO
	var t:=sample-floorf(sample)
	return Vector4((lerpf(cues[i],cues[i+4],t)-128.)/127.,
		lerpf(cues[i+1],cues[i+5],t)/255.,
		lerpf(cues[i+2],cues[i+6],t)/255.,
		lerpf(cues[i+3],cues[i+7],t)/255.)

func at(seconds:float)->Vector2:
	if frames.size()<4:return NONE
	var sample:=maxf(.0,seconds)*rate
	var offset:=floori(sample)*2
	if offset+3>=frames.size():return Vector2.ZERO
	var t:=sample-floorf(sample)
	var jaw:=lerpf(frames[offset],frames[offset+2],t)/255.
	var wide:=(lerpf(frames[offset+1],frames[offset+3],t)-128.)/127.
	return Vector2(jaw,wide)

func advance(dt:float,audio:AudioStreamPlayer3D,use_mix:bool)->Vector2:
	if frames.is_empty():return NONE
	# For a live game use the hardware clock, including output latency.
	# Movie Maker and tests use the fixed simulation clock. They may run
	# much faster or slower than a wall-clock second.
	var progress:=cursor+dt*audio.pitch_scale
	if use_mix and audio.playing:
		var mixed:=audio.get_playback_position()
		var offset:=clampf(AudioServer.get_time_since_last_mix(),.0,.057)-lag
		if mixed>.0:
			progress=maxf(cursor,mixed+offset*audio.pitch_scale)
	cursor=progress
	return at(cursor)
