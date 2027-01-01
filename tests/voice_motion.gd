extends SceneTree
## Verify real audio duration, pause and vowel movement, pitch, and the same
## 32-bit RGBAF encoding that the walker vertex shader reads.
const Speech=preload("res://game/residents/voice_motion.gd")
var problems:=0
var checks:=0

func check(passed:bool,what:String)->void:
	checks+=1
	if passed:return
	if problems<8:push_error(what)
	problems+=1

func _initialize()->void:
	var clock:=Speech.new()
	clock.setup()
	var player:=AudioStreamPlayer3D.new()
	var database:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/street_voices.json"))
	var voices:=0
	var count:=0
	var marks:=0
	var pauses:=0
	for voice:String in database:
		if voice in ["dogs","pets"]:continue
		voices+=1
		for id:String in database[voice]:
			var label:=voice+"_"+id
			count+=1
			clock.start(voice,id)
			var clip:AudioStream=load("res://snd/neighbours/"+label+".ogg")
			var length:=clip.get_length()
			var n:=clock.frames.size()/2
			check(clock.cues.size()==4*n,label+" matched prosody clock")
			var high:=Vector4(-1.,0.,0.,0.)
			var low:=Vector4.ONE
			check(absf(float(n-1)/clock.rate-length)<.043,label+" duration")
			var largest:=.0
			var narrow:=1.
			var broad:=-1.
			for i in n:
				var pos:=clock.at((i+.33)/clock.rate)
				var shape:=clock.inflection((i+.33)/clock.rate)
				high=high.max(shape)
				low=low.min(shape)
				check(shape.is_finite() and shape.abs()[shape.abs().max_axis_index()]<=1.00001 and shape.y>=.0 and shape.z>=.0 and shape.w>=.0,label+" bounded speech")
				largest=maxf(largest,pos.x)
				narrow=minf(narrow,pos.y)
				broad=maxf(broad,pos.y)
				if pos.x<.025:pauses+=1
				var encoded:=Color(0,0,-(256.+roundf(pos.y*127.)*2.+pos.x),0)
				var jaw:=fposmod(-encoded.b,2.)
				var wide:=(floorf(-encoded.b*.5)-128.)/127.
				check(absf(jaw-pos.x)<.00003 and absf(wide-pos.y)<.0041,label+" round trip")
				marks+=1
			check(largest>.27 and broad-narrow>.064,label+" variation")
			check(clock.at(length+.05)==Vector2.ZERO and clock.inflection(length+.05)==Vector4.ZERO,label+" rest")
			check(high.x-low.x>.25 and high.y>.58 and high.z>.008 and high.w>.10,label+" flat inflection")
			for rate in [.91,1.,1.074]:
				clock.start(voice,id)
				player.pitch_scale=rate
				var a:=clock.advance(length*.36,player,false)
				var b:=clock.at(length*.36*rate)
				check(a.distance_to(b)<.0001,label+" speed")
				check(clock.inflection(clock.cursor).distance_to(clock.inflection(length*.36*rate))<.0002,label+" cue drift")
	check(count==clock.index.size() and voices>=5,"voice inventory")
	clock.start("unknown","no clip")
	check(clock.advance(.05,player,false)==Speech.NONE and clock.inflection(.1)==Vector4.ZERO,"silent captions")
	player.free()
	print("VOICE MOTION ",voices," casts, ",count," recordings, ",marks," frames, ",pauses," at rest, ",checks," checks, ",problems," problems")
	quit(1 if problems else 0)
