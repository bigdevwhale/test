extends Node
signal rang
## Short local foley. Mount/unmount, the freewheel and the moving chain
## are separate from the speed-sensitive road layer. Every sound follows
## the World bus, including the page turn while the rest of the HUD is off.
const SOUNDS:={
	"ring":"cycle_ding","mount":"cycle_lock","cast":"cast",
	"splash":"splash","page":"paper","chain":"cycle_turn",
	"wheel":"cycle_free","road":"drive_tire","rain":"drive_spray",
	"engine":"drive_petrol","rolling":"drive_tire","spray":"drive_spray","skid":"drive_skid",
	"horn":"car_horn","door":"car_door","open":"car_open","start":"car_start"
}
const LOOPS:=["wheel","chain","road","rain","engine","rolling","spray","skid"]
var voices:Dictionary={}
var gains:Dictionary={}
var bell_gap:=.0
var horn_gap:=.0
var start_time:=-1.
var pitch:=.78
var door_wait:=-1.
var rng:=RandomNumberGenerator.new()

func _ready()->void:
	for id in SOUNDS:
		var file:="res://snd/%s.ogg"%SOUNDS[id]
		var clip:=load(file) as AudioStreamOggVorbis
		if not clip:continue
		var p:=AudioStreamPlayer.new()
		p.name=id
		p.stream=clip
		p.bus="World"
		p.volume_db=-80.
		add_child(p)
		voices[id]=p
		if id in LOOPS:
			clip.loop=true
			gains[id]=.0

func play(id:String,db:float,pitch:=1.)->void:
	if not voices.has(id):return
	var p:AudioStreamPlayer=voices[id]
	p.volume_db=db
	p.pitch_scale=pitch
	p.play()

func ring()->void:
	if bell_gap>.0:return
	bell_gap=.294
	rang.emit()
	play("ring",-17.4,rng.randf_range(.986,1.016))

func horn()->void:
	if horn_gap>.0:return
	horn_gap=.79
	play("horn",-9.8,rng.randf_range(.986,1.014))
	rang.emit()

func door()->void:
	play("open",-14.3)
	door_wait=.71

func engine_on(note:=1.)->void:
	door_wait=-1.
	start_time=.0
	play("door",-12.8)
	play("start",-9.8,note)
	pitch=.71

func engine_off()->void:
	start_time=-1.
	for k in ["engine","rolling","spray","skid","start","horn"]:
		if voices.has(k):voices[k].stop()
		if gains.has(k):gains[k]=.0

func drive(dt:float,r,active:bool,wet:float,snow:float)->void:
	horn_gap=maxf(.0,horn_gap-dt)
	if door_wait>.0:
		door_wait-=dt
		if door_wait<=.0:play("door",-16.,.966)
	if start_time<.0:return
	if not active:
		for k in ["engine","rolling","spray","skid","start","horn"]:
			if voices.has(k) and voices[k].playing:voices[k].stop()
			if gains.has(k):gains[k]=.0
		return
	start_time+=dt
	var rolling:=smoothstep(.15,4.,absf(r.speed))
	var travel:=clampf(absf(r.speed)/20.,.0,1.3)
	var inside:bool=r.view_mode==r.DRIVER and not r.camera.rear
	var revs:=smoothstep(725.,4830.,r.rpm)
	var pedal:=clampf(r.throttle,.0,1.)
	var road:float=1. if r.texture in ["stone","asphalt"] else 1.28
	var onset:=smoothstep(.47,1.33,start_time)
	var motor:float=onset*(.226+pedal*.286+revs*.146)*(.956 if inside else 1.055)
	var shift:=smoothstep(.0,.13,r.shift_time)
	motor*=1.-.26*shift
	pitch=lerpf(pitch,(.693+revs*.84+pedal*.068-.032*shift)*r.spec.note,1.-exp(-dt*15.3))
	blend("engine",dt,motor,pitch)
	var tire:float=rolling*(.052+.178*travel)*road*(1.-snow*.4)*(.54 if inside else 1.)
	var grit:float=1.+.21*r.pressure+.53*r.skid
	blend("rolling",dt,tire*grit,.59+.72*travel)
	blend("spray",dt,tire*wet*1.35*(1.-snow),.78+travel*.4)
	# Dry tyre scrub gives way to water hiss and loose material. Small
	# steering corrections on a straight road should never squeal.
	var rubber:float=(1.-snow)*(1.-wet*.67) if road==1. else .0
	var skid_gain:float=rubber*rolling*r.skid*(.24 if inside else .47)
	var note:=.79+.18*travel+.12*smoothstep(.0,7.,absf(r.slip))
	blend("skid",dt,skid_gain,note)

func leaf()->void:
	play("page",-24.4,rng.randf_range(.91,1.097))

func water(event:String,frozen:bool)->void:
	var ice:=-3. if frozen else .0
	match event:
		"cast":play("cast",-21.+ice,rng.randf_range(.964,1.094))
		"bite":play("cast",-21.5+ice,rng.randf_range(.746,.882))
		"pull":play("splash",-24.+ice,1.327)
		"release":play("splash",-17.+ice,rng.randf_range(.919,1.023))

func blend(k:String,dt:float,to:float,pitch:float)->void:
	if not voices.has(k):return
	var p:AudioStreamPlayer=voices[k]
	var v:=lerpf(gains[k],to,1.-exp(-dt*(8.4 if to>.0001 else 14.)))
	gains[k]=v
	if v<.00012:
		if p.playing:p.stop()
		return
	p.volume_db=linear_to_db(v)
	p.pitch_scale=pitch
	if not p.playing:p.play(rng.randf()*p.stream.get_length())

func ride(dt:float,r,active:bool,wet:float,snow:float)->void:
	bell_gap=maxf(.0,bell_gap-dt)
	if not active:
		var rolling:=false
		for k in gains:
			if voices[k].playing:
				rolling=true
				break
		if not rolling:return
	var v:=absf(r.speed) if active else .0
	var g:=smoothstep(.028,1.57,v)*lerpf(.52,1.,smoothstep(.1,7.23,v))
	var k:=clampf(v/4.64,.375,1.95)
	var pedaling:bool=r.pedaling and r.speed>.0
	var on_road:bool=r.texture in ["asphalt","stone"]
	var rain:=wet if on_road else wet*.497
	blend("chain",dt,g*(.019 if pedaling else .0),.43+k*.48)
	blend("wheel",dt,g*(.009 if pedaling else .095),.29+k*.786)
	blend("road",dt,g*(.051 if on_road else .092)*(1.-snow*.403),.416+.144*k)
	blend("rain",dt,g*.114*rain*(1.-snow),.583+.174*k)
