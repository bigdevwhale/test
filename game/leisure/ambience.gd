extends Node
## Short local foley. Mount/unmount, the freewheel and the moving chain
## are separate from the speed-sensitive road layer. Every sound follows
## the World bus, including the page turn while the rest of the HUD is off.
const SOUNDS:={
	"ring":"cycle_ding","mount":"cycle_lock","cast":"cast",
	"splash":"splash","page":"paper","chain":"cycle_turn",
	"wheel":"cycle_free","road":"drive_tire","rain":"drive_spray"
}
const LOOPS:=["wheel","chain","road","rain"]
var voices:Dictionary={}
var gains:Dictionary={}
var bell_gap:=.0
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
	play("ring",-17.4,rng.randf_range(.986,1.016))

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
