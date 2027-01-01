extends RefCounted
## A short game of fetch shared by a handler, the dog and occasionally
## the visitor. The handler is a regular neighbour, the dog a regular pet.
## The one physical ball is owned here, including while held or in the air.
const Lawns=preload("res://game/residents/fetch_lawns.gd")
const Dog=preload("res://game/residents/fetch_dog.gd")
const Pose=preload("res://game/residents/fetch_pose.gd")
const Ball=preload("res://game/residents/fetch_ball.gd")
const RANGE:=61.

class Game:
	var a
	var pet
	var id:int
	var index:int
	var breed:int
	var center:Vector2
	var aim:Vector2
	var owner:Vector2
	var start:Vector2
	var radius:float
	var radius_ball:=Ball.RADIUS
	var height:=1.
	var yaw:=.0
	var state:=0
	var stage:="ready"
	var rounds:=0
	var time:=.0
	var wait:=.0
	var ball:MeshInstance3D
	var position:=Vector3.ZERO
	var pickup:=Vector3.ZERO
	var destination:=Vector2.ZERO
	var delivery:=Vector3.ZERO
	var approach:=Vector2.ZERO
	var heading:=Vector2.ZERO
	var person:=Transform3D.IDENTITY
	var style:Dictionary={}
	var flight:=Ball.new()
	var running:=false
	var inspected:=false
	var from_player:=false
	var asked:=.0
	var visitor:=Vector2.INF
	var origin:=Vector3.ZERO
	var hand:=Vector3.ZERO
	var releases:=0
	var given:=0
	var alert:=.0
	var detour:=Vector2.INF
	var hint:=""
	var hint_origin:=Vector2.INF
	var hint_direction:=Vector2.ZERO
	var hint_until:=.0
	func enter(next:String)->void:
		stage=next
		time=.0
		detour=Vector2.INF
		hint=""

var games:Array[Game]=[]
var residents:Dictionary={}
var active:=0
var last_action:=""
var last_uid:=-1
var last_position:=Vector3.ZERO

func site(uid:int)->int:
	var g:Game=residents.get(uid)
	return g.id if g else -1

func host(uid:int):
	var g:Game=residents.get(uid)
	return g.a if g else null

func build(p)->void:
	for row in Lawns.LAWNS:
		var g:=Game.new()
		g.id=games.size()
		g.center=Vector2(row[0],row[1])
		g.radius=row[2]
		g.aim=Vector2(row[3],row[4]).normalized()
		g.owner=g.center-g.aim*g.radius*.531
		g.breed=row[7]
		g.a=p.neighbour(g.owner,g.aim,"fetch",row[5],row[6],row[8])
		g.a.job="fetch"
		g.a.moving=false
		g.height=p.models.heights[g.a.kind]*g.a.size/1.748
		g.index=-1000000-g.a.uid
		residents[g.a.uid]=g
		games.append(g)

func _hide(g:Game)->void:
	if g.ball:g.ball.hide()
	g.a.off=true
	g.pet=null
	g.alert=.0
	g.visitor=Vector2.INF
	g.running=false
	g.asked=.0
	g.from_player=false
	g.style={}
	g.enter("ready")

func reset()->void:
	active=0
	last_action=""
	last_uid=-1
	last_position=Vector3.ZERO
	for g in games:
		g.a.clear_attention()
		g.inspected=false
		_hide(g)

func _welcome(p,g:Game,rate:float,point:Vector2)->void:
	var eligible:bool=p.hour>=7. and p.hour<21.43 and p.models.rain<.434 and rate>=g.a.priority
	if g.running and g.stage!="ready":return
	if g.inspected and not (p.check_behind and p.reconsider(g.a,null,point)):return
	g.inspected=true
	if g.running and p.road_origin.distance_squared_to(g.center)<(g.radius+4.)*(g.radius+4.):return
	if not eligible:
		if g.running:_hide(g)
		return
	if g.running:return
	if p.road_origin.distance_squared_to(g.start)<1.9:return
	p.admit(g.a,null,true)
	if g.a.off:return
	if not g.ball:
		g.ball=MeshInstance3D.new()
		g.ball.name="Мяч для собаки"
		g.ball.mesh=Ball.mesh(g.id)
		p.pets.root.add_child(g.ball)
		g.ball.hide()
	g.running=true
	g.wait=.644+1.86*g.a.energy
	g.destination=g.center+g.aim*(g.radius*.647)

func tick(p,dt:float,point:Vector2,density:float,night:float)->void:
	active=0
	if not p.level or not p.models.motion.enabled:return
	var rate:float=density*(1.-.52*p.models.winter)*(1.-.87*night)
	for g in games:
		if g.state<0:continue
		if point.distance_squared_to(g.center)>RANGE*RANGE:
			if g.running:_hide(g)
			g.inspected=false
			continue
		if not Lawns.inspect(p,g):continue
		_welcome(p,g,rate,point)
		if not g.running:continue
		active+=1
		var a=g.a
		a.consider(dt)
		g.time+=dt
		g.asked=maxf(.0,g.asked-dt)
		if g.stage=="windup":g.time=minf(g.time,Pose.RELEASE)
		if g.stage in ["player_throw","put_back"]:g.time=minf(g.time,.527)
		var heading:=g.yaw
		if g.stage in ["ready","windup","cancel","flight"] and not g.from_player:
			var toward:=g.destination-g.owner
			heading=atan2(toward.x,toward.y)
		a.look=lerp_angle(a.look,heading,1.-exp(-dt*5.7))
		a.facing=Vector2(sin(a.look),cos(a.look))
		if g.pet:
			a.observation=.23
			a.look_at=g.pet.pos
			a.look_pitch=-.986
		if g.stage in ["flight","windup"]:
			a.look_at=g.destination
			a.look_pitch=-.236
		elif g.stage=="collect":
			a.look_at=Town.v2(g.pickup)
			a.look_pitch=-1.42
		p.nearby_idlers.append(a)
		if p.road_origin.distance_squared_to(a.xz)<441.:p.visible_people.append(a)

func pose(_p,a,style:Dictionary)->void:
	var g:Game=residents.get(a.uid)
	if g and g.running:Pose.pose(g,a,style)

static func _away(q:Vector2,a:Vector2,b:Vector2)->float:
	return Geometry2D.get_closest_point_to_segment(q,a,b).distance_to(q)

static func _space(p,g:Game,from:Vector2,q:Vector2,player_throw:bool)->bool:
	if not Lawns.route(p,g,from,q,true):return false
	if not Lawns.route(p,g,q,g.owner+g.aim*.971,true):return false
	if player_throw:
		if _away(g.owner,from,q)<1.02:return false
	elif _away(p.road_origin,from,q)<.973:return false
	for b in p.visible_people:
		if b!=g.a and not b.off and _away(b.xz,from,q)<1.312:return false
	var drive=p.player.outing.drive
	if drive.parked and _away(drive.parked_at,from,q)<3.42:return false
	return true

static func _throw(p,g:Game,from:Vector2,line:Vector2,player_throw:bool)->Vector2:
	# Solve the ray against the safe field boundary. At most a small turn
	# around a tree is allowed; never throw backwards for the visitor.
	var unit:=line.normalized()
	if unit.length_squared()<.98:return Vector2.INF
	var offset:=g.center-from
	var radius:=g.radius-.937
	var spread:Array=[.0,.172,-.172,.363,-.363] if player_throw else [.0,.213,-.213,.447,-.447,.711,-.711]
	for value:float in spread:
		var direction:=unit.rotated(value)
		var projection:=direction.dot(offset)
		var inside:=projection*projection+radius*radius-offset.length_squared()
		if inside<.0:continue
		var distance:=minf(11.45,projection+sqrt(inside))
		if distance<2.66:continue
		var part:=.916 if player_throw else .854+.086*sin(g.rounds*5.68+g.a.energy*12.3)
		var point:=from+direction*distance*part
		if point.distance_squared_to(g.pet.pos)<2.7:continue
		if _space(p,g,from,point,player_throw):return point
	return Vector2.INF

static func _visitor(p,g:Game,here:Vector2)->Vector2:
	if here.distance_squared_to(g.center)>g.radius*g.radius:return Vector2.INF
	var approach:=here.direction_to(g.pet.pos)
	if approach.length_squared()<.7:approach=here.direction_to(g.center)
	for turn:float in [.0,.55,-.55,1.19,-1.19,1.79,-1.79,2.52,-2.52,PI]:
		var aim:=approach.rotated(turn)
		var point:=here+aim*.782
		var stop:Vector2=point+aim*(g.pet.model.scale*.929)
		if stop.distance_squared_to(g.owner)<1.478 or point.distance_squared_to(g.owner)<1.121:continue
		if stop.distance_to(g.center)>g.radius-.916:continue
		if not Lawns.route(p,g,stop,point,true):continue
		if not Lawns.route(p,g,g.pet.pos,stop,true):continue
		return point
	return Vector2.INF

static func _on_foot(p)->bool:
	return p.player.active and not p.road_user and p.player.outing.mode=="" and not p.player.on_tower and p.player.seat.is_empty()

static func _guest(p,g:Game)->void:
	var spot:=Vector2.INF
	if g.asked>.0 and _on_foot(p):
		spot=_visitor(p,g,p.road_origin)
	if spot.is_finite():
		g.delivery=Ball.at_ground(p,spot)
		g.visitor=p.road_origin
		Dog.approach(g,g.delivery,spot.direction_to(p.road_origin))
	else:
		g.delivery=g.pickup
		g.asked=.0
		g.visitor=Vector2.INF
		Dog.approach(g,g.delivery,-g.aim)

static func _launch(p,g:Game,guest:bool)->void:
	g.from_player=guest
	g.releases+=1
	g.flight.launch(p,g.position,g.destination,.087*sin(.796*g.rounds+g.id))
	g.enter("flight")
	Dog.approach(g,Ball.at_ground(p,g.destination),g.pet.pos.direction_to(g.destination))

static func _kick_aside(p,g:Game,dt:float)->void:
	# A ball under somebody's shoe rolls a little rather than making the
	# dog try to occupy the same space. Do not propel it out of the lawn.
	var q:=Town.v2(g.position)
	var from:Vector2=p.road_origin
	if q.distance_squared_to(from)>.138:return
	var axis:=from.direction_to(q)
	if axis.is_zero_approx():axis=q.direction_to(g.center)
	var next:=q+axis*minf(1.17*dt,.386-q.distance_to(from))
	if not Lawns.safe(p,g,next,g.position.y-Ball.RADIUS):return
	g.position=Ball.at_ground(p,next)
	g.flight.spin=Basis(Vector3(axis.y,.0,-axis.x),q.distance_to(next)/Ball.RADIUS)*g.flight.spin
	Dog.approach(g,g.position,g.pet.pos.direction_to(next))

func _before(p,g:Game,dt:float)->void:
	match g.stage:
		"ready":
			g.position=Pose.hand(g)
			if g.time<g.wait or g.a.held_for>.0 or g.alert>.0:return
			var angle:=sin(g.id*1.445+g.rounds*2.347)*.419
			var shot:=_throw(p,g,Town.v2(g.position),g.aim.rotated(angle),false)
			if shot.is_finite():
				g.destination=shot
				g.enter("windup")
			else:g.wait=g.time+.463
		"windup":
			g.position=Pose.hand(g)
			if g.time>=Pose.RELEASE:
				var point:=Town.v2(g.position)
				if _space(p,g,point,g.destination,false):_launch(p,g,false)
				else:
					g.enter("cancel")
		"cancel":
			g.position=Pose.hand(g)
			if g.time>=Pose.PULLBACK:
				g.wait=1.156
				g.enter("ready")
		"flight":
			g.position=g.flight.step(p,dt)
			if g.flight.elapsed>=g.flight.duration:g.enter("chase")
		"chase":
			_kick_aside(p,g,dt)
		"return":
			if g.visitor.is_finite() and (g.asked<=.0 or not _on_foot(p) or g.visitor.distance_squared_to(p.road_origin)>.233):
				_guest(p,g)
		"visitor":
			if g.time>10. or not _on_foot(p) or p.road_origin.distance_squared_to(Town.v2(g.position))>5.29:
				g.asked=.0
				g.origin=g.position
				g.enter("chase")
		"player_throw","put_back":
			var u:=smoothstep(.0,.527,g.time)
			if g.stage=="put_back":u=1.-u
			g.position=g.origin.lerp(g.hand,u)
			g.position.y+=.237*sin(PI*u)
			if g.time>=.527:
				if g.stage=="put_back":
					g.enter("visitor")
				# Preserve a safe flight even if somebody walked across the
				# chosen line after the player started reaching for the ball.
				elif _on_foot(p) and _space(p,g,Town.v2(g.hand),g.destination,true):
					_launch(p,g,true)
				else:
					g.enter("put_back")
		"collect":
			if g.time>=Pose.GRAB:g.position=Pose.hand(g)
			if g.time>=Pose.LIFT:
				g.rounds+=1
				g.wait=1.264+2.626*fposmod(g.a.energy+g.rounds*.692,1.)
				g.from_player=false
				g.enter("ready")

func _after(p,g:Game)->void:
	match g.stage:
		"chase":
			if Dog.arrive(g):
				g.origin=g.position
				g.enter("take")
		"take":
			if g.time>=Dog.TAKE:g.position=g.pet.model.mouth
			if g.time>=Dog.RISE:
				_guest(p,g)
				g.enter("return")
		"return":
			g.position=g.pet.model.mouth
			if Dog.arrive(g):g.enter("lower")
		"lower":
			if g.time<Dog.DROP:g.position=g.pet.model.mouth
			else:g.position=g.delivery
			if g.time>=Dog.UP:
				if g.visitor.is_finite():
					g.given+=1
					g.asked=.0
					g.enter("visitor")
				else:g.enter("collect")

func play(pets,p,dt:float)->void:
	for g in games:
		if not g.running:continue
		if not g.pet:Dog.join(pets,g)
		_before(p,g,dt)
		Dog.move(pets,p,g,dt)
		_after(p,g)
		g.ball.global_transform=Transform3D(g.flight.spin,g.position)
		g.ball.show()

func _focus(p,cam:Vector3,direction:Vector3)->Game:
	if not active or not _on_foot(p):return null
	for g in games:
		if not g.running or not g.pet:continue
		var here:=Town.v2(cam)
		if g.stage=="visitor" and here.distance_squared_to(Town.v2(g.position))<4.64:return g
		if g.asked>.0 or g.stage in ["visitor","player_throw","put_back","lower"]:continue
		if g.stage in ["ready","collect","windup","cancel"] and here.distance_squared_to(g.owner)<1.198:continue
		var delta:Vector3=g.pet.model.body.global_position+Vector3.UP*(.83*g.pet.model.scale)-cam
		if delta.length_squared()>34.1 or delta.normalized().dot(direction)<.963:continue
		if _visitor(p,g,here).is_finite():return g
	return null

func target(p,cam:Vector3,direction:Vector3)->String:
	var g:=_focus(p,cam,direction)
	if not g:return ""
	if g.stage!="visitor":return "fetch"
	var line:=Town.v2(direction).normalized()
	# The HUD can query this every frame. Reuse the preview while looking
	# in the same direction. At the actual key press, recheck every metre.
	var origin:=Town.v2(cam)
	if g.hint!="" and g.time<g.hint_until and origin.distance_squared_to(g.hint_origin)<.0196 and line.dot(g.hint_direction)>.996:
		return g.hint
	var point:=_throw(p,g,origin+line*.58,line,true)
	g.hint="throw" if point.is_finite() else "aim"
	g.hint_origin=origin
	g.hint_direction=line
	g.hint_until=g.time+.238
	return g.hint

func use(p,cam:Vector3,direction:Vector3)->bool:
	var g:=_focus(p,cam,direction)
	if not g:return false
	if g.stage=="visitor":
		var line:=Town.v2(direction).normalized()
		var start:=Town.v2(cam)+line*.58
		var end:=_throw(p,g,start,line,true)
		if not end.is_finite():return false
		g.destination=end
		g.hand=Vector3(start.x,cam.y-.276,start.y)
		g.origin=g.position
		g.asked=.0
		g.enter("player_throw")
		last_action="throw"
	else:
		g.asked=26.
		g.pet.greet_for=1.71
		if g.stage=="return":_guest(p,g)
		last_action="fetch"
	last_uid=g.a.uid
	last_position=g.pet.model.body.global_position+Vector3.UP*g.pet.model.scale
	return true

