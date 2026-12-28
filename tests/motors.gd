extends SceneTree
# Move two vehicles past a fixed listener. Capture the game's spatial mix
# only, with no soundtrack, environment or microphone.
class FlatStreet:
	func ground(_x:float,_z:float)->float:return .0

var sound:=preload("res://game/nature/engines.gd").new()
var capture:=AudioEffectCapture.new()
var sample:=PackedVector2Array()
var p:=Vector3(.0,1.67,.0)
var t:=.0
var active:=false
var drivers:={"world":FlatStreet.new(),"fleet":[]}

func _initialize()->void:
	call_deferred("test")

func test()->void:
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.position=p
	cam.current=true
	AudioServer.add_bus()
	var id:=AudioServer.bus_count-1
	AudioServer.set_bus_name(id,"World")
	capture.buffer_length=.94
	AudioServer.add_bus_effect(id,capture)
	sound.setup(root)
	drivers.fleet=[{"online":true,"position":Vector2(-32,-3.3),"index":0,"group":1,"v":10.75,"ahead":Vector2.RIGHT},
		{"online":true,"position":Vector2(88.,-4.1),"index":1,"group":2,"v":8.85,"ahead":Vector2.LEFT}]
	active=true

func _process(dt:float) -> bool:
	if not active:return false
	t+=dt
	for car in drivers.fleet:car.position+=car.ahead*car.v*dt
	sound.update(dt,p,drivers,smoothstep(5.961,7.351,t),0.,0.)
	if t>12.966:
		sound.update(dt,p+Vector3.RIGHT*250.,drivers,1.,.0,.0)
	sample.append_array(capture.get_buffer(capture.get_frames_available()))
	if t<13.36:return false
	var rate:=int(AudioServer.get_mix_rate())
	var stream:=AudioStreamWAV.new()
	stream.stereo=true
	stream.mix_rate=rate
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	var pcm:=PackedByteArray()
	pcm.resize(sample.size()*4)
	var peak:=0.
	var folders:=[]
	for i in sample.size():
		var a:=sample[i]
		var m:=maxf(absf(a.x),absf(a.y))
		peak=maxf(peak,m)
		pcm.encode_s16(i*4,roundi(clampf(a.x,-1.,1.)*32767.))
		pcm.encode_s16(i*4+2,roundi(clampf(a.y,-1.,1.)*32767.))
		if i%rate==0:folders.append(Vector2.ZERO)
		folders[-1]+=a*a/float(rate)
	stream.data=pcm
	stream.save_to_wav(ProjectSettings.globalize_path("res://build/drivecheck.wav"))
	print("Spatial mix %.5f, %d Hz, %.2f sec"%( [peak, rate, sample.size()/float(rate)] ))
	for i in folders.size():
		print("%2d %.5f %.5f"%[i,sqrt(folders[i].x),sqrt(folders[i].y)])
	if peak>.8 or sample.size()<12*rate or peak<.003 or not sound.nearby.is_empty():
		push_error("Missing or clipped road mix")
		quit(1)
	else:quit()
	active=false
	return false
