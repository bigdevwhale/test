extends RefCounted
## Only the closest few activities need their own sound source. Detect edges
## of the pose clock, so a held frame or a new observer cannot retrigger a cue.
const SHOTS:=["kick1","kick2","kick3","kick4","pop","land","open","close","roll",
	"sweep1","sweep2","sweep3","sweep4","shovel1","shovel2","shovel3","piece1","piece2","piece3","piece4","wrap1","wrap2",
	"coos1","coos2","coos3","flapping1","grain1"]
const EXTRAS:=["cast","splash","cycle_free","drive_tire"]
const LOOPS:=["roll","cycle_free","drive_tire"]
const REACH:=20.
class Wheels:
	var sound:AudioStreamPlayer3D
	var owner:=-1
	var seen:=false
	var gain:=.0
	var rate:=1.
	func halt()->void:
		sound.stop()
		seen=false
		owner=-1
		gain=.0
	func mix(dt:float,target:float,pitch:float,shield:float)->void:
		gain=lerpf(gain,target,1.-exp(-dt*(19. if target>gain else 39.)))
		rate=lerpf(rate,pitch,1.-exp(-dt*7.26))
		sound.pitch_scale=rate
		sound.volume_db=linear_to_db(maxf(.0001,gain))+shield
var ones:Array[AudioStreamPlayer3D]=[]
var wheels:Array[Wheels]=[]
var clips:={}
var events:={}
var doors:=-1.
var previous:={}
var outside:=.0
var frame:=0

func source(parent:Node,unit_size:float,radius:float)->AudioStreamPlayer3D:
	var channel:=AudioStreamPlayer3D.new()
	channel.bus=&"World"
	channel.unit_size=unit_size
	channel.max_distance=radius
	channel.max_db=-1.4
	channel.attenuation_filter_cutoff_hz=8100.
	channel.attenuation_filter_db=-15.
	parent.add_child(channel)
	return channel

func setup(parent:Node)->void:
	if DisplayServer.get_name()=="headless":return
	for id:String in SHOTS+EXTRAS:
		var folder:="street/" if id in SHOTS else ""
		var clip:AudioStreamOggVorbis=load("res://snd/%s%s.ogg"%[folder,id])
		if id in LOOPS:clip.loop=true
		clips[id]=clip
	for i in 6:ones.append(source(parent,3.83,REACH))
	for i in 3:
		var wheel:=Wheels.new()
		wheel.sound=source(parent,3.16,15.)
		wheels.append(wheel)

func hush()->void:
	doors=-1.
	previous.clear()
	for wheel in wheels:wheel.halt()
	for source_node in ones:source_node.stop()

func hit(id:String,position:Vector3,db:float,pitch:=1.)->bool:
	for channel in ones:
		if channel.playing:continue
		channel.global_position=position
		channel.stream=clips[id]
		channel.volume_db=db+outside
		channel.pitch_scale=pitch
		channel.play()
		events[id]=int(events.get(id,0))+1
		return true
	return false

func movement(dt:float,uid:int,id:String,pos:Vector3,level:float,pitch:float)->void:
	var free:Wheels
	for wheel in wheels:
		if wheel.owner==uid:
			wheel.sound.global_position=pos
			wheel.seen=true
			wheel.mix(dt,level,pitch,outside)
			return
		if wheel.owner==-1:free=wheel
	if not free or level<.001:return
	free.owner=uid
	free.seen=true
	free.rate=pitch
	free.sound.stream=clips[id]
	free.sound.global_position=pos
	free.mix(dt,level,pitch,outside)
	free.sound.play(fposmod(uid*.839,free.sound.stream.get_length()))
	events[id]=int(events.get(id,0))+1

func boarding(p,eye:Vector2)->void:
	var bus=p.player.town.streets.line
	if not bus or not bus.online or bus.position.distance_squared_to(eye)>25.*25.:
		doors=-1.
		return
	var current:float=bus.doors
	if doors>=.0 and ((doors<=.01 and current>.01) or (doors>=.99 and current<.99)):
		var pos:Vector3=p.transit.frame*Vector3(-1.3,1.04,p.transit.FRONT)
		hit("open" if current>doors else "close",pos,-6.8)
	doors=current

func neighbours(p,a,pos:Vector3,d:float)->void:
	var uid:int=a.uid
	var prev:Vector4=previous.get(uid,Vector4.ZERO)
	var continued:=prev.w==frame-1 and frame>1
	match a.role:
		"keeper":
			var motion=p.keepers.work.get(uid)
			if not motion:return
			if continued and motion.stroke>=.032 and (prev.x<.032 or prev.y!=motion.pass_id) and motion.pressure>.8:
				var patch:Vector3=p.keepers.active[uid].global_transform*motion.head
				var pass_no:int=motion.cycle*5+motion.pass_id
				var sound:String=("shovel%d"%(1+pass_no%3)) if motion.snow else ("sweep%d"%(1+pass_no%4))
				hit(sound,patch,-8.7 if motion.snow else -10.6,.93+.073*sin(1.47*pass_no+uid))
			previous[uid]=Vector4(motion.stroke,motion.pass_id,.0,frame)
		"chess":
			if d>100.:return
			var who:int=p.chess.owners[uid]
			if who&1:return
			var table:=who>>1
			var turn=p.chess.games[table]
			var t:float=turn.fraction()
			if continued and prev.x<.719 and t>=.719:
				var end:Vector3=p.chess.tables[table]*turn.goal
				hit("piece%d"%(1+(turn.ply+table*3)%4),end,-11.23,.974+.057*sin(float(turn.ply)*3.27))
			previous[uid]=Vector4(t,.0,.0,frame)
		"vendor":
			if d>74.:return
			var stall=p.market.stalls[p.market.site(uid)]
			if stall.kind=="cotton":return
			if continued and prev.x>.0 and prev.x<.699 and stall.time>=.699:
				var item:Vector3=stall.product.origin
				if item.distance_squared_to(pos)>8.:item=pos+Vector3.UP
				hit("wrap%d"%(1+(stall.completed+stall.id)%2),item,-8.21,1.+.093*sin(uid*.39))
			previous[uid]=Vector4(stall.time,.0,.0,frame)

func tick(p,dt:float,eye:Vector2,shield:float)->void:
	if ones.is_empty():return
	outside=shield
	frame+=1
	boarding(p,eye)
	for wheel in wheels:wheel.seen=false
	for a in p.visible_people:
		if a.off or a.role not in ["bike","skate","stroller","angler","keeper","chess","vendor"]:continue
		var d:float=a.xz.distance_squared_to(eye)
		if d>REACH*REACH:continue
		var pos:=Vector3(a.xz.x,a.y+.102,a.xz.y)
		var uid:int=a.uid
		if a.role in ["keeper","chess","vendor"]:
			neighbours(p,a,pos,d)
			continue
		if a.role=="bike" or a.role=="stroller":
			if d>225. or a.pace<.1:continue
			var speed:float=a.speed*a.pace
			if a.role=="bike":
				movement(dt,uid,"cycle_free",pos,.141*smoothstep(.15,2.4,speed),.68+.086*speed)
			else:
				movement(dt,uid,"drive_tire",pos,.073*smoothstep(.11,1.24,speed),.517+.237*speed)
			continue
		var prev:Vector4=previous.get(uid,Vector4.ZERO)
		var continued:=prev.w==frame-1 and frame>1
		if a.role=="skate":
			var f:float=a.skate.frame
			if continued and prev.x>=90.:
				if prev.x<104. and f>=104.:hit("pop",pos,-6.1,1.04)
				if prev.x<117. and f>=117.:hit("land",pos,-3.9,.982)
			previous[uid]=Vector4(f,.0,.0,frame)
			if d>225.:continue
			var speed:float=a.skate.speed
			var grounded:=.0 if f>=104. and f<117. else 1.
			movement(dt,uid,"roll",pos,.253*grounded*smoothstep(.14,2.85,speed),.577+.138*speed)
		else:
			var trip=p.anglers.trips.get(uid)
			if not trip or not p.anglers.active.has(uid):continue
			if continued:
				if prev.x==.0 and trip.launch>.0 and not trip.frosty:hit("cast",pos+Vector3.UP,-16.,1.02)
				if prev.y<.15 and trip.lift>=.15:hit("splash",trip.water,-18.7,1.36)
				if prev.z<1. and trip.toss>=1.:hit("splash",trip.hole,-11.2,.974)
			previous[uid]=Vector4(trip.launch,trip.lift,trip.toss,frame)
	for wheel in wheels:
		if wheel.owner<0 or wheel.seen:continue
		wheel.mix(dt,.0,wheel.rate,outside)
		if wheel.gain<.00031:wheel.halt()
