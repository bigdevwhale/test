class_name Sound extends Node
## Layers of ambience that follow the place and the hour, footsteps, a little music with long pauses.
var amb := {}
var engines:=preload("res://game/nature/engines.gd").new()
var moisture:=.0
var snow:=.0
var shelter:=.0
var last_step:Dictionary={}
var foot := {}
var fp: Array[AudioStreamPlayer] = []
var fi := 0
var music := AudioStreamPlayer.new()
var one := AudioStreamPlayer.new()
var wait := 25.0
var spring := AudioStreamPlayer3D.new()
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	for b in ["Music", "World"]: AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	engines.setup(self)
	for n in ["amb_forest", "amb_street", "amb_night", "amb_hill", "amb_pond", "leaves", "amb_snow", "amb_rain"]:
		var s: AudioStreamOggVorbis = load("res://snd/%s.ogg" % n); s.loop = true; var p := AudioStreamPlayer.new(); p.stream = s; p.volume_db = -80; p.bus = "World"; add_child(p); p.play(rng.randf() * s.get_length()); amb[n] = p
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

func mix(dt: float, wood: float, height: float, pond: float, night:float,seated:bool,climate,under_cover:float)->void:
	var day := 1.0 - night; var hill := smoothstep(14.0, 24.0, height) * (1.0 - wood * 0.75); var t := {"amb_forest": wood * day, "amb_street": (1.0 - wood) * (1.0 - hill) * (1.0 - pond * 0.7) * day, "amb_night": night * 0.9, "amb_hill": hill * day, "amb_pond": pond * (0.35 + 0.65 * day), "leaves": 0.22 + 0.35 * wood}
	moisture=climate.ground.x
	snow=climate.ground.y
	shelter=lerpf(shelter,under_cover,1.-exp(-dt*5.31))
	var winter:float=climate.months.w
	var rain:float=climate.air.y
	var windy:float=climate.ground.w
	# Leaves and songbirds give way to the winter air. Public squares and
	# exposed hilltops feel windier. Keep footfalls audible during a shower.
	var warm:=1.-smoothstep(.21,.869,winter)
	for key in ["amb_night","amb_pond","amb_forest","amb_street","leaves"]:
		t[key]*=warm*(1.-.694*rain)
	t.amb_hill*=1.-.557*winter
	t.amb_rain=rain*(.608+.331*rain)*(1.-.526*shelter)
	t.amb_snow=(winter*.438+.466*windy+.091*hill)*(.926-.409*wood)*(1.-.627*shelter)
	for k in t: var p: AudioStreamPlayer = amb[k]; var now := db_to_linear(p.volume_db); p.volume_db = linear_to_db(maxf(0.0001, lerpf(now, float(t[k]) * 0.55, 1.0 - exp(-dt * 0.9))))
	if music.playing: return
	wait -= dt * (2.2 if seated else 1.0)
	if wait <= 0: music.stream = load("res://snd/%s.ogg" % ("music_night" if night > 0.6 else "music_bench" if seated else "music_walk")); music.volume_db = -9; music.play(); wait = rng.randf_range(70, 130)
