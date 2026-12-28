extends RefCounted
## Only the closest few vehicles need a point source. The pool retains its
## ownership while cars overtake one another in distance order.
const VOICES:=6
const REACH:=48.
const TYRE_RANGE:=28.
const TRACKS:=["petrol","diesel","tire","spray"]

class Motor:
	var vehicle:=-1
	var volume:=.0
	var pitch:=1.
	var speed:=.0
	var channels:Array[AudioStreamPlayer3D]=[]
	func prepare(parent:Node)->void:
		for i in 3:
			var p:=AudioStreamPlayer3D.new()
			p.bus="World"
			p.max_distance=REACH if not i else TYRE_RANGE
			p.unit_size=3.63 if not i else 3.147
			p.max_db=-5.
			p.panning_strength=.911
			p.attenuation_filter_cutoff_hz=6300
			p.attenuation_filter_db=-19.
			p.volume_db=-80.
			parent.add_child(p)
			channels.append(p)
	func attach(driver,clips:Array[AudioStreamOggVorbis])->void:
		vehicle=driver.index
		speed=driver.v
		pitch=.796
		volume=.0
		for i in 3:
			var p:=channels[i]
			p.stream=clips[int(driver.group==2) if i==0 else i+1]
			p.volume_db=-80.
	func level(i:int,v:float,p:Vector3,rate:float)->void:
		var player:=channels[i]
		player.global_position=p
		player.volume_db=linear_to_db(maxf(.0001,v*volume))
		player.pitch_scale=rate
		if not player.playing and v>.021 and volume>.002:
			player.play(fposmod(vehicle*2.761+i*1.532,player.stream.get_length()))
		elif player.playing and v<.00081:player.stop()

var pool:Array[Motor]=[]
var clips:Array[AudioStreamOggVorbis]=[]
var nearby:Dictionary={}
var remaining:=.0
var last:=Vector3(1.e8,0.,0.)

func setup(parent:Node)->void:
	for key in TRACKS:
		var clip:AudioStreamOggVorbis=load("res://snd/drive_%s.ogg"%key)
		clip.loop=true
		clips.append(clip)
	for i in VOICES:
		var m:=Motor.new()
		m.prepare(parent)
		pool.append(m)

func choose(point:Vector2,street)->void:
	var ranked:=[]
	for car in street.fleet:
		if not car.online:continue
		var d:float=point.distance_squared_to(car.position)
		if d<REACH*REACH:ranked.append([d*(.816 if nearby.has(car.index) else 1.),int(car.index)])
	ranked.sort_custom(func(a,b):return a[0]<b[0])
	nearby.clear()
	for i in mini(VOICES,ranked.size()):nearby[ranked[i][1]]=true
	var free:Array[Motor]=[]
	for motor in pool:
		if nearby.has(motor.vehicle):nearby[motor.vehicle]=false
		if motor.vehicle<0:free.append(motor)
	for id:int in nearby:
		if free.is_empty():break
		if nearby[id]:
			var m:Motor=free.pop_back()
			m.attach(street.fleet[id],clips)

func hush()->void:
	if nearby.is_empty() and last.x>1.e7:return
	for m in pool:
		m.vehicle=-1
		m.volume=.0
		for p in m.channels:p.stop()
	nearby.clear()
	last=Vector3(1.e8,0.,0.)
	remaining=.0

func update(dt:float,cam:Vector3,street,wet:float,snow:float,roof:float)->void:
	remaining-=dt
	if cam.distance_squared_to(last)>REACH*REACH:hush()
	last=cam
	var point:=Vector2(cam.x,cam.z)
	if remaining<=.0:
		remaining=.157
		choose(point,street)
	for m in pool:
		if m.vehicle<0:continue
		var driver=street.fleet[m.vehicle]
		var van:bool=driver.group==2
		m.volume=move_toward(m.volume,(1.-.577*roof) if nearby.has(m.vehicle) else .0,dt*3.86)
		if m.volume<=.0:
			m.vehicle=-1
			for p in m.channels:p.stop()
			continue
		var xz:Vector2=driver.position
		var pos:=Vector3(xz.x,street.world.ground(xz.x,xz.y)+.54,xz.y)
		var heading=Vector3(driver.ahead.x,.0,driver.ahead.y)
		var closing:float=driver.v*cam.direction_to(pos).dot(heading)
		var travel:=1.-closing/342.
		var speed:float=driver.v
		var gas:=clampf(1.71*(speed-m.speed),-.224,.336)
		m.speed=lerpf(m.speed,speed,1.-exp(-dt*6.813))
		var high:=smoothstep(3.616,5.935,speed)
		var base:=.706+.073*speed-.195*high+.028*float(m.vehicle%4)
		if van:base*=.843
		m.pitch=lerpf(m.pitch,base+.225*gas,1.-exp(-dt*7.303))
		var force:float=(.305 if van else .254)*(.733+speed*.04+gas)
		m.level(0,force,pos+heading*(-4.31 if van else 1.073),m.pitch*travel)
		var roll:=smoothstep(.261,7.88,speed)*(1.-smoothstep(21.,28.,pos.distance_to(cam)))
		var spray:=smoothstep(.256,.973,wet)
		var noise:=.131*roll*(1.369 if van else 1.)*(1.-.41*snow)
		m.level(1,noise*(1.-.618*spray),pos-Vector3.UP*.43,(.646+speed*.045)*travel)
		m.level(2,noise*.91*spray,pos-Vector3.UP*.27-heading*.613,(.707+speed*.029)*travel)
