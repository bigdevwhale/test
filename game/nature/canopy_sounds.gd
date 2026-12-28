extends RefCounted
## A short, spatial bird call occasionally carries over from the canopy.
## Its source stays in world space while you walk by.
var channel:=AudioStreamPlayer3D.new()
var clips:Array[AudioStream]=[]
var until:=3.2
var last:=-1
var next_gain:=.0
var rest:=.0

func setup(parent:Node)->void:
	channel.bus=&"World"
	channel.unit_size=8.6
	channel.max_distance=42.
	channel.max_db=-11.
	for i in 5:clips.append(load("res://snd/street/woodland%d.ogg"%(i+1)))
	parent.add_child(channel)

func tick(audio,dt:float,wood:float,pond:float,night:float,winter:float,rain:float)->void:
	var activity:float=(1.-night)*(1.-winter)*(1.-rain)*(1.-audio.shelter)
	var tree:=clampf(wood+pond*.613,.0,1.)
	if channel.playing:
		rest=move_toward(rest,activity,dt*1.21)
		channel.volume_db=next_gain+audio.outside_db+audio.ambience_db+linear_to_db(maxf(.0001,rest))
		if rest<=.003:channel.stop()
		return
	if activity<.43 or audio.at_performance:return
	var cam:=channel.get_viewport().get_camera_3d()
	if not cam:return
	until-=dt*lerpf(.434,1.,tree)*activity
	if until>.0:return
	var angle:float=audio.rng.randf()*TAU
	var offset:Vector3=Vector3(sin(angle),.0,cos(angle))*audio.rng.randf_range(8.7,14.4)
	channel.global_position=cam.global_position+offset+Vector3.UP*audio.rng.randf_range(2.81,6.17)
	last=(last+audio.rng.randi_range(1,clips.size()-1))%clips.size()
	channel.stream=clips[last]
	channel.pitch_scale=audio.rng.randf_range(.917,1.083)
	next_gain=audio.rng.randf_range(-10.7,-6.8)+tree*2.7
	rest=activity
	channel.volume_db=next_gain+audio.outside_db+audio.ambience_db+linear_to_db(rest)
	channel.play()
	until=audio.rng.randf_range(8.65,19.37)
