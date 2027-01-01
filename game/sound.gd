class_name Sound extends Node
## Layers of ambience that follow the place and the hour, footsteps, a little music with long pauses.
var amb := {}
var layer_levels:={}
var ambience_db:=.0
var outside_db:=.0
var engines:=preload("res://game/nature/engines.gd").new()
var canopy:=preload("res://game/nature/canopy_sounds.gd").new()
var moisture:=.0
var snow:=.0
var shelter:=.0
var last_step:Dictionary={}
var foot := {}
var fp: Array[AudioStreamPlayer] = []
var fi := 0
var music := AudioStreamPlayer.new()
var at_performance:=false
var cinema:=""
var soundtrack_gain:=1.
var one := AudioStreamPlayer.new()
var wait := 25.0
var spring := AudioStreamPlayer3D.new()
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	for b in ["Music", "World"]: AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	engines.setup(self)
	canopy.setup(self)
	for n in ["amb_forest", "amb_street", "amb_night", "amb_hill", "amb_pond", "leaves", "amb_snow", "amb_rain"]:
		var filename:String="street/courtyards" if n=="amb_street" else n
		var s: AudioStreamOggVorbis = load("res://snd/%s.ogg" % filename); s.loop = true; var p := AudioStreamPlayer.new(); p.stream = s; p.volume_db = -80; p.bus = "World"; add_child(p); p.play(rng.randf() * s.get_length()); amb[n] = p
	for k in ["asphalt", "dirt", "grass", "stone","snow","wet"]:
		foot[k] = []; for i in 8: if ResourceLoader.exists("res://snd/step_%s_%d.ogg" % [k, i]): foot[k].append(load("res://snd/step_%s_%d.ogg" % [k, i]))
	for i in 3: var p := AudioStreamPlayer.new(); p.bus = "World"; add_child(p); fp.append(p)
	music.bus = "Music"; add_child(music); one.bus = "World"; add_child(one)
	var w: AudioStreamOggVorbis = load("res://snd/spring.ogg"); w.loop = true; spring.stream = w; spring.unit_size = 3.5; spring.max_distance = 45; spring.bus = "World"; add_child(spring)

func step(what: String, run: bool) -> void:
	if snow>.43 and shelter<.68:what="snow"
	elif moisture>.39 and what in ["asphalt","stone","dirt"] and shelter<.64:what="wet"
	var options:Array=foot[what]
	if options.is_empty():return
	var id:=rng.randi_range(0,options.size()-1)
	if id==last_step.get(what,-1):id=(id+1)%options.size()
	last_step[what]=id
	fi=(fi+1)%3
	fp[fi].stream=options[id]
	fp[fi].volume_db=(-12. if run else -16.)+rng.randf_range(-1.6,.89)
	fp[fi].pitch_scale=rng.randf_range(.917,1.077)
	fp[fi].play()

func play(n: String, db := -10.0) -> void: one.stream = load("res://snd/%s.ogg" % n); one.volume_db = db; one.play()

func foreground(dt:float,driving:bool,cabin:bool,neighbour:bool,pet:bool)->void:
	# Keep exterior sounds out of the cabin. A short ramp keeps the transition
	# natural on a camera change, or between two lines of dialogue.
	outside_db=lerpf(outside_db,-10.7 if cabin else .0,1.-exp(-dt*8.46))
	var target:float=-3.9 if driving else -.65
	if neighbour or pet:target-=3.8
	if cinema=="screening":target-=24.
	elif cinema in ["puzzle","darkroom"]:target-=11.
	elif not cinema.is_empty():target-=3.
	var response:=11.64 if target<ambience_db else 2.77
	ambience_db=lerpf(ambience_db,target,1.-exp(-dt*response))

func mix(dt: float, wood: float, height: float, pond: float, night:float,seated:bool,climate,under_cover:float)->void:
	var day := 1.0 - night; var hill := smoothstep(14.0, 24.0, height) * (1.0 - wood * 0.75); var t := {"amb_forest": wood * day, "amb_street": (1.0 - wood) * (1.0 - hill) * (1.0 - pond * 0.7) * day, "amb_night": night * 0.9, "amb_hill": hill * day, "amb_pond": pond * (0.35 + 0.65 * day), "leaves": 0.22 + 0.35 * wood}
	moisture=climate.ground.x
	snow=climate.ground.y
	shelter=lerpf(shelter,under_cover,1.-exp(-dt*5.31))
	var winter:float=climate.months.w
	var rain:float=climate.air.y
	var windy:float=climate.ground.w
	canopy.tick(self,dt,wood,pond,night,winter,rain)
	# Leaves and songbirds give way to the winter air. Public squares and
	# exposed hilltops feel windier. Keep footfalls audible during a shower.
	var warm:=1.-smoothstep(.21,.869,winter)
	for key in ["amb_night","amb_pond","amb_forest","amb_street","leaves"]:
		t[key]*=warm*(1.-.694*rain)
	# Carry insects out of the thickets and reed beds, well behind the
	# traffic on open streets. Cabin glass muffles their high notes first.
	t.amb_night*=lerpf(.236,.492,clampf(maxf(wood,pond*.78),.0,1.))*(1.-windy*.411)
	t.amb_hill*=1.-.557*winter
	t.amb_street*=.795*(1.-.73*pond)
	t.amb_pond*=.37 if at_performance else .62
	t.amb_rain=rain*(.608+.331*rain)*(1.-.526*shelter)
	t.amb_snow=(winter*.438+.466*windy+.091*hill)*(.926-.409*wood)*(1.-.627*shelter)
	for k in t:
		var p:AudioStreamPlayer=amb[k]
		var now:float=layer_levels.get(k,.0001)
		# Snow can arrive with a single calendar change. Let insects fall
		# silent within that transition, while retaining long location fades.
		var cold_cut:bool=k in ["amb_night","amb_forest","amb_pond","leaves"] and warm<.023
		var level:=lerpf(now,float(t[k])*.55,1.-exp(-dt*(6.47 if cold_cut else .9)))
		layer_levels[k]=level
		var shield:float=.31 if k in ["amb_snow","amb_rain"] else 1.
		if k=="amb_night":shield=1.49
		p.volume_db=linear_to_db(maxf(.0001,level))+ambience_db+shield*outside_db
	# Yield the Music channel to a performer within earshot. Fade and hold
	# the background piece until the street performance is behind us.
	var foreground_music:=at_performance or cinema in ["puzzle","screening","darkroom"]
	soundtrack_gain=move_toward(soundtrack_gain,.0 if foreground_music else 1.,dt*(1.82 if foreground_music else .44))
	if music.stream:
		music.volume_db=-9.+linear_to_db(maxf(.0001,soundtrack_gain))
		music.stream_paused=soundtrack_gain<=.0
	if foreground_music or music.playing:return
	wait -= dt * (2.2 if seated else 1.0)
	if wait <= 0: music.stream = load("res://snd/%s.ogg" % ("music_night" if night > 0.6 else "music_bench" if seated else "music_walk")); music.volume_db = -9.+linear_to_db(maxf(.0001,soundtrack_gain)); music.play(); wait = rng.randf_range(70, 130)
