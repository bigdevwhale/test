extends Node
## Short physical sounds. These are all mixed on World, independently of the score.
const Echo=preload("res://game/stories/echo/field_sound.gd")
const STREAMS:={
	"clasp":preload("res://snd/august_clasp.ogg"),
	"paper":preload("res://snd/august_paper.ogg"),
	"metal":preload("res://snd/august_metal.ogg"),
	"stamp":preload("res://snd/august_stamp.ogg"),
	"key":preload("res://snd/august_key.ogg"),
	"train":preload("res://snd/august_train.ogg"),
	"projector":preload("res://snd/august_projector.ogg"),
}
var pool:=[]

static func echo_track(knocking:bool)->AudioStreamWAV:
	# Use Asya's own recording from the field recorder. Both cuts have a
	# complete visual subtitle and work with the game's effect volume at zero.
	var f:=FileAccess.open(Echo.FILE,FileAccess.READ)
	if not f or f.get_buffer(4).get_string_from_ascii()!="EC96":return null
	var rate:=f.get_32()
	f.get_32()
	var source:=2 if knocking else 0
	for i in source+1:
		var len:=f.get_32()*2
		if i<source:
			f.seek(f.get_position()+len)
			continue
		var pcm:=AudioStreamWAV.new()
		pcm.format=AudioStreamWAV.FORMAT_16_BITS
		pcm.mix_rate=rate
		pcm.data=f.get_buffer(mini(len,rate*(5 if source else 7)))
		return pcm
	return null

func play(kind:String,gain:=.0,rate:=1.,at:=.0)->AudioStreamPlayer:
	var voice:AudioStreamPlayer
	for player:AudioStreamPlayer in pool:
		if not player.playing:
			voice=player
			break
	if not voice:
		if pool.size()>=10:voice=pool.pop_front()
		else:
			voice=AudioStreamPlayer.new()
			voice.bus="World"
			add_child(voice)
		pool.append(voice)
	voice.stream=STREAMS[kind]
	voice.volume_db=gain
	voice.pitch_scale=rate
	voice.play(at)
	return voice
