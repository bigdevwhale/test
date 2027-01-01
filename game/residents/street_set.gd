extends RefCounted
## Timing for live guitar performances. The artist, sound and listeners use
## a common clock, including when we first hear a piece halfway through.
const FILE:="res://data/guitar_beats.json"
const NAMES:=["sunpath","round","dusk"]
const TITLES:=["Солнечная тропа","Вальс у фонтана","Вечер на пруду"]
const TEMPO:=[1.721,2.104,1.385]
const GAP:=4.36
var shapes:Array[PackedInt32Array]=[]
var pieces:Array=[]
var voice:=AudioStreamPlayer3D.new()
var taps:Array[AudioStreamPlayer3D]=[]
var palms:Array[AudioStream]=[]
var artist:=0
var song:=0
var offset:=.0
var last:=.0
var playing:=false
var expected:=false
var muted:=false
var tap_id:=0
var count:=0
var attention:=.0
var blend:=.0
var performance:Dictionary={}
var started:=0
var applause:=.0
var delay:=.0

func build(p)->void:
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(FILE))
	for shape in data.grips:shapes.append(PackedInt32Array(shape))
	for i in NAMES.size():
		var id:String=NAMES[i]
		var sound:AudioStream=load("res://snd/busker/"+id+".ogg")
		var times:=PackedFloat32Array()
		var rows:Array=data.tracks[id]
		for row in rows:times.append(float(row[0])*.001)
		pieces.append({"sound":sound,"duration":sound.get_length(),"end":times[-1],"times":times,"rows":rows})
	voice.bus=&"Music"
	voice.unit_size=3.73
	voice.max_db=-1.42
	voice.max_distance=38.
	voice.volume_db=-5.
	var audio=p.player.get_parent().sound
	audio.add_child(voice)
	for i in 2:palms.append(load("res://snd/busker/hands%d.ogg"%(i+1)))
	for i in 5:
		var tap:=AudioStreamPlayer3D.new()
		tap.bus=&"World"
		tap.unit_size=3.72
		tap.max_distance=19.
		tap.max_db=-4.
		audio.add_child(tap)
		taps.append(tap)
	delay=clampf(AudioServer.get_output_latency(),.0,.165)

func clap(at:Vector3,seed_value:float,gain:float)->void:
	if muted:return
	count+=1
	tap_id=(tap_id+1)%taps.size()
	var tap:=taps[tap_id]
	tap.global_position=at
	tap.stream=palms[(count+floori(seed_value*5.))%palms.size()]
	tap.pitch_scale=.879+.295*fposmod(seed_value+.317*count,1.)
	tap.volume_db=gain+.47+.93*sin(float(count)*2.1)
	tap.play()

func pause(hold:bool)->void:
	if muted==hold:return
	muted=hold
	if hold:
		# A play() queued just before opening the map may not have an
		# audio mix yet. Cancel it too, then resume at the stored cursor.
		if playing:voice.stop()
		playing=false
		for tap in taps:tap.stop()

func leave()->void:
	if playing:voice.stop()
	playing=false
	expected=false
	attention=.0
	artist=0
	applause=.0
	for tap in taps:
		if tap.playing:tap.stop()

func set_track(index:int,seconds:float)->void:
	voice.stop()
	playing=false
	song=posmod(index,NAMES.size())
	offset=seconds
	last=offset

func enter(p,a,index:int)->void:
	artist=a.uid
	# Different set orders and phases at the six pitches. The same
	# musician keeps playing while the listener walks out of earshot.
	set_track((index+floori(p.hour/6.))%3,fposmod(p.local_seconds+4.57+index*17.78,26.))
	voice.global_position=Vector3(a.xz.x,a.y+a.eyes_high*.627,a.xz.y)+Vector3(a.facing.x,.0,a.facing.y)*.243
	blend=.0

func encourage()->void:
	applause=1.38

func advance(p,a,dt:float,distance:float)->void:
	var row:Dictionary=pieces[song]
	last=offset
	if dt>.0 and not muted:
		var progress:=offset+dt
		if playing and p.social.mixer_clock and voice.playing:
			var mixed:=voice.get_playback_position()
			if mixed>.0:
				progress=maxf(offset,mixed+clampf(AudioServer.get_time_since_last_mix(),.0,.057)-delay)
		offset=progress
		var rest:=clampf(5.87+float(row.end)-float(row.duration),.82,GAP)
		if offset>=float(row.duration)+rest:
			set_track(song+1,-.38)
			row=pieces[song]
		if applause>.0:
			var before:=applause
			applause=maxf(.0,applause-dt)
			if floori(before*3.04)>floori(applause*3.04):
				var eye:Camera3D=p.player.cam
				clap(eye.global_position-eye.global_basis.z*.51-Vector3.UP*.34,.57,-7.2)
	expected=distance<39.
	var audible:=expected and offset>=.0 and offset<float(row.duration)
	if audible and not playing and not muted and dt>.0:
		voice.stream=row.sound
		voice.play(offset)
		started+=1
		playing=true
	elif playing and not audible:
		voice.stop()
		playing=false
	# Remove the competing background track before fading into earshot.
	var game=p.player.get_parent()
	if distance<43.:game.sound.at_performance=true
	var foreground:float=1. if p.social.speaking_now>.0 else .0
	blend=lerpf(blend,foreground,1.-exp(-dt*(13. if foreground>blend else 3.84)))
	voice.volume_db=-2.6-10.7*blend+game.sound.outside_db
	attention=move_toward(attention,1. if a.greet_left>.0 or a.aware>.0 or a.observation>.0 else .0,dt*3.17)
	performance=at(song,offset)
	performance.attention=attention
	performance.greet=sin(PI*smoothstep(.04,.75,a.wave_time)) if a.greet_left>.0 else .0
	performance.time=a.age

func at(index:int,sec:float)->Dictionary:
	# Two neighbouring attacks share the travel between their strings.
	# A repeated downstroke returns above the strings, an upstroke stays
	# on the far side. Hand and pick are continuous across the midpoint.
	var track:Dictionary=pieces[index]
	var times:PackedFloat32Array=track.times
	var notes:Array=track.rows
	var next:=times.bsearch(sec,false)
	var i:=clampi(next-1,0,times.size()-1)
	var j:=mini(i+1,times.size()-1)
	var t:=times[i]
	var distance:=maxf(.001,times[j]-t)
	var before:=minf(.098,.46*distance)
	var after:=minf(.09,.42*distance)
	var old:Array=notes[i]
	var upcoming:Array=notes[j]
	var lift:=.0
	var attack:=.0
	var direction:=int(old[2])
	var force:=float(old[1])*.01
	if sec<t:
		attack=clampf((sec-t)/.11,-1.,.0)
	elif i==j:
		attack=minf(1.,(sec-t)/.096)
	else:
		var back:=maxf(t+after,times[j]-before-.254)
		var winding:=smoothstep(back,times[j]-before,sec)
		force=lerpf(float(old[1]),float(upcoming[1]),winding)*.01
		if sec<t+after:
			attack=(sec-t)/after
		elif sec>times[j]-before:
			direction=int(upcoming[2])
			attack=(sec-times[j])/before
		elif int(old[2])==int(upcoming[2]):
			lift=sin(PI*winding)
			attack=1.-2.*winding
		else:
			attack=1.
	var grip_start:=maxf(t+.037,times[j]-.201)
	var change:=smoothstep(grip_start,times[j]-.017,sec) if old[3]!=upcoming[3] else .0
	var playing_now:=smoothstep(times[0]-.39,times[0]-.093,sec)*(1.-smoothstep(times[-1]+.28,times[-1]+1.11,sec))
	if distance>1.17:
		playing_now*=1.-smoothstep(t+.29,t+.87,sec)*(1.-smoothstep(times[j]-.6,times[j]-.081,sec))
	return {"play":playing_now,"attack":attack,"force":force,"direction":direction,"lift":lift,
		"grip":shapes[int(old[3])],"next_grip":shapes[int(upcoming[3])],"change":change,
		"time":sec,"beat":(sec-times[0])*TEMPO[index],"attention":.0,"greet":.0}
