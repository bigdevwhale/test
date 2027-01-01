extends SceneTree
## Standalone two-person test with a gently uneven grass court. Also supplies
## a deterministic pair to tests/motion_studio.gd for visual inspection.
const Ball=preload("res://game/residents/ball.gd")
const Figures=preload("res://game/citizens.gd")

class Actor:
	var other:Actor
	var joint_order:=0
	var xz:=Vector2.ZERO
	var facing:=Vector2.RIGHT
	var look:=.0
	var kind:=0
	var size:=1.
	var energy:=.347
	var y:=.0
	var eyes_high:=1.68
	var job:="ball"
	var held_for:=.0
	var greet_left:=.0
	var gaze:=.0
	var tilt:=.0
	var body_yaw:=.0
	var pace:=.0
	var run:=.0
	func react(_mode:String,duration:float,_q:Vector2)->void:
		greet_left=duration

class CourtSurface:
	var wheel:={"embarked":-1}
	var ground:="grass"
	func surface(_x:float,_z:float,_y:float)->String:
		return ground

class Speech:
	var steps:Array[AudioStreamPlayer3D]=[]
	func allowed()->bool:return false
	var priority:=.0
	var count:=0
	func say(actor:Actor,key:String,direct:bool)->void:
		if actor.joint_order==0 and key=="thanks" and direct:count+=1

class Court:
	var models:Figures
	var pair:=[Actor.new(),Actor.new()]
	var ball:=Ball.new()
	var player:={"town":CourtSurface.new(),"active":true,"outing":{"mode":""},"on_tower":false,"seat":{},
		"vel":Vector2.ZERO,"position":Vector3.ZERO}
	var social:=Speech.new()
	var road_origin:=Vector2(9.,10.)
	var road_user:=false
	var elapsed:=.0
	var uneven:=.0
	func _init(figures:Figures,adult:=17,child:=26,gap:=4.36,heading:=.0)->void:
		models=figures
		for i in 2:
			var a:Actor=pair[i]
			a.other=pair[1-i]
			a.kind=adult if i==0 else child
			a.joint_order=i
			a.xz=Vector2(sin(heading),cos(heading))*gap*(i-.5)
			a.eyes_high=models.heights[a.kind]*.924
	func height(q:Vector2)->float:
		return uneven*(.021*q.x+.017*sin(q.y*1.76))
	func disconnect_pair()->void:
		for a in pair:a.other=null
	func step(dt:float,reverse:=false)->void:
		elapsed+=dt
		models.reset()
		for i in 2:
			var a:Actor=pair[1-i if reverse else i]
			a.y=height(a.xz)
			a.greet_left=maxf(.0,a.greet_left-dt)
			ball.tick(self,a,dt)
			var style:={"mode":"idle","time":elapsed}
			ball.pose(a,style)
			models.draw(Vector3(a.xz.x,a.y+.006,a.xz.y),a.look,.0,a.kind,2+i,a.size,.0,.0,0,false,a.get_instance_id(),style)
		models.show()

class SnowCourt extends Court:
	var snow:=.0
	func visible_ground(q:Vector2)->float:
		return height(q)+snow

var models:=Figures.new()
var failures:=0
var max_gap:=.0

func check(ok:bool,reason:String)->void:
	if ok:return
	if failures<5:push_error(reason)
	failures+=1

func _initialize()->void:
	call_deferred("test")

func scenario(p:Court,dt:float,manual:bool,stationary:=false)->void:
	var b:=p.ball
	var before:=Vector3.ZERO
	var old_passes:=0
	var catches:=0
	var old_state:=0
	p.uneven=1.
	if not manual:p.social.priority=2.
	for i in ceili(17./dt):
		p.step(dt,i%2==1)
		check(b.ready and b.position.is_finite() and b.roll.is_finite(),"Invalid playground state")
		if not b.ready:break
		check(models.counts[models.motion.props.football]==1,"Duplicate ball")
		check(absf(b.roll.determinant()-1.)<.0005,"Spin accumulated skew")
		check(b.passes>=old_passes and b.passes<=old_passes+1,"Duplicate kick")
		if old_state!=b.state and b.state==Ball.RECEIVE:catches+=1
		old_passes=b.passes
		old_state=b.state
		var point:=Vector2(b.position.x,b.position.z)
		var residual:=b.position.y-p.height(point)-Ball.RADIUS-b.altitude
		max_gap=maxf(max_gap,absf(residual))
		check(absf(residual)<.002,"Ball lost the court")
		if i>0:check(before.distance_to(b.position)<dt*6.2+.008,"Ball teleported")
		before=b.position
		if b.returns==0 and b.state==Ball.FLY and b.distance>.72:
			p.road_origin=point+Vector2(.17,.04)
			p.player.position=Ball.at(p.road_origin,p.height(p.road_origin))
			if manual:
				var eye:Vector3=p.player.position+Vector3.UP*1.66
				var direction:=eye.direction_to(b.position)
				check(not b.can_return(p,p.pair[0],eye,-direction),"Pass behind player")
				check(b.return_pass(p,p.pair[1],eye,direction),"Missed pass")
				check(not b.return_pass(p,p.pair[0],eye,direction),"Double tap")
			elif not stationary:p.player.vel=Vector2.RIGHT
		elif b.returns>0:
			p.player.vel=Vector2.ZERO
			p.road_origin=Vector2(9.,9.)
	check(catches>=3 and b.passes>=5,"Play stopped")
	check(b.returns==1,"Player did not intervene exactly once")
	check(p.social.count==(1 if manual else 0),"Reply missed or interrupted dialogue")
	print("Ball passes ",b.passes,", catches ",catches,", returned ",b.returns,", replies ",p.social.count)
	p.disconnect_pair()

func test()->void:
	var stage:=Node3D.new()
	root.add_child(stage)
	models.build(stage)
	if not models.motion.enabled or models.motion.kick_samples<=0:
		push_error("Missing pass clip")
		quit(1)
		return
	scenario(Court.new(models),1./59.,true)
	var court:=Court.new(models,0,24,5.67,1.34)
	court.player.town.ground="asphalt"
	scenario(court,1./27.,false)
	scenario(Court.new(models,5,27,3.8,-1.),1./45.,false,true)
	var snow:=SnowCourt.new(models)
	snow.uneven=1.
	for j in 128:
		snow.snow=.156 if j>=2 and j<95 else .0
		snow.step(1./30.)
		var ball:=snow.ball
		var q:=Vector2(ball.position.x,ball.position.z)
		check(absf(ball.position.y-snow.visible_ground(q)-Ball.RADIUS-ball.altitude)<.001,"Ball under snow")
		for mark:Transform3D in ball.marks:
			var at:=mark.origin
			check(absf(at.y-snow.visible_ground(Vector2(at.x,at.z))-.007)<.001,"Hidden marker")
	snow.disconnect_pair()
	var sound:=Ball.impact_sample()
	check(sound.get_length()>.14 and sound.get_length()<.15,"Impact duration")
	check(sound.data.decode_s16(0)==0 and sound.data.decode_s16(sound.data.size()-2)==0,"Impact clicks")
	print("Maximum ball height error %.3f mm, failures %d"%[max_gap*1000.,failures])
	quit(0 if failures==0 else 1)

