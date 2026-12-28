extends RefCounted
## A free-running dog uses the ordinary companion rig. Steering checks the
## shoulder and nose independently, including while turning on the spot.
const Lawns=preload("res://game/residents/fetch_lawns.gd")
const TAKE:=.526
const RISE:=1.058
const DROP:=.492
const UP:=.955

static func join(pets,g)->void:
	var dog=pets.join(g.index,g.start,g.start.direction_to(g.owner),false,1571+g.id*177,g.breed)
	dog.playing=true
	dog.model.line.hide()
	dog.model.excitement=.65
	pets.dogs[g.index]=dog
	g.pet=dog

static func near(q:Vector2,old:Vector2,other:Vector2,r2:float)->bool:
	var gap:=q.distance_squared_to(other)
	return gap<r2 and gap<old.distance_squared_to(other)

static func clearance(pets,g,q:Vector2,old:Vector2,radius:float)->bool:
	var r2:=radius*radius
	# If someone walked up to a stationary dog it must still be free to
	# move away. Check the nose against its own previous point.
	if pets.near_floor and near(q,old,pets.eye,r2):return false
	if pets.vehicle_centre.is_finite() and pets.car_gap(q)<r2 and pets.car_gap(q)<pets.car_gap(old):return false
	if near(q,old,g.owner,r2):return false
	for i in pets.nearby.size():
		if near(q,old,pets.nearby[i],r2):return false
	for other in pets.dogs.values():
		if other!=g.pet and near(q,old,other.pos,r2):return false
	for other in pets.cats.values():
		if near(q,old,other.pos,r2):return false
	return true

static func step_ok(pets,p,g,q:Vector2,d:Vector2)->bool:
	var dog=g.pet
	var offset:float=dog.model.scale*.704
	var nose:=q+d*offset
	var old_nose:Vector2=dog.pos+Vector2(sin(dog.yaw),cos(dog.yaw))*offset
	if not Lawns.safe(p,g,q,dog.floor_y) or not Lawns.safe(p,g,nose,dog.floor_y):return false
	return clearance(pets,g,q,dog.pos,.676) and clearance(pets,g,nose,old_nose,.362)

static func step_back(pets,p,g,dt:float)->void:
	# Leave the ball at the handler's toe. Two steps backwards keep
	# both their reaching hand and the dog's tail clear of one another.
	var dog=g.pet
	var delta:Vector2=g.start-dog.pos
	var distance:=delta.length()
	var face:Vector2=dog.pos.direction_to(g.owner)
	var yaw:=rotate_toward(float(dog.yaw),atan2(face.x,face.y),dt*2.7)
	var target:=smoothstep(.0,.28,g.time)*minf(.982,sqrt(maxf(.0,distance-.013)*5.))
	dog.speed=move_toward(dog.speed,target,dt*3.94)
	var step:=minf(distance,dt*dog.speed)
	var point:Vector2=dog.pos+delta.normalized()*step
	if step_ok(pets,p,g,point,Vector2(sin(yaw),cos(yaw))):
		dog.yaw=yaw
		dog.pos=point
		dog.floor_y=p.height(point)
	else:
		step=.0
		dog.speed=.0
	dog.model.travel(dt,-step,step/dt)

static func passing(pets,p,g,goal:Vector2,dt:float)->Vector2:
	# Leave room for passers-by before reaching braking distance. Once a
	# side has been chosen, finish that arc instead of weaving each frame.
	var dog=g.pet
	var here:Vector2=dog.pos
	if g.detour.is_finite():
		if here.distance_squared_to(g.detour)>.193 and dog.blocked<.147:return g.detour
		g.detour=Vector2.INF
	dog.probe-=dt
	if dog.probe>.0:return goal
	dog.probe=.115
	var length:=here.distance_to(goal)
	if length<1.381:return goal
	var lane:=here.direction_to(goal)
	var side:=lane.orthogonal()
	var width:=.921
	var closest:=minf(length-.49,3.35)
	var pick:=Vector2.INF
	for index in range(-1,pets.nearby.size()):
		if index==-1 and not pets.near_floor:continue
		var point:Vector2=pets.eye if index==-1 else pets.nearby[index]
		if point.distance_squared_to(here)>12.5:continue
		var across:=point-here
		var forward:=lane.dot(across)
		if forward<.469 or forward>=closest or absf(across.dot(side))>width:continue
		pick=point
		closest=forward
	if not pick.is_finite():return goal
	if (pick-here).dot(side)>.0:side=-side
	for direction:Vector2 in [side,-side]:
		var waypoint:=pick+direction*1.287
		if not clearance(pets,g,waypoint,here,.79):continue
		if not Lawns.route(p,g,here,waypoint) or not Lawns.route(p,g,waypoint,goal):continue
		g.detour=waypoint
		return waypoint
	return goal

static func stride(pets,p,g,goal:Vector2,speed:float,dt:float)->void:
	var dog=g.pet
	var gap:Vector2=goal-dog.pos
	var distance:=gap.length()
	var wanted:=atan2(gap.x,gap.y) if distance>.036 else atan2(g.heading.x,g.heading.y)
	var angle:=angle_difference(dog.yaw,wanted)
	var yaw:float=dog.yaw+clampf(angle,-dt*5.09,dt*5.09)
	var course:=Vector2(sin(yaw),cos(yaw))
	var target:=minf(speed,sqrt(maxf(.0,distance-.021)*14.62))
	target*=1.-smoothstep(.336,1.311,absf(angle))
	if distance<.036:target=.0
	dog.speed=move_toward(dog.speed,target,(6.363 if dog.speed<target else 9.91)*dt)
	var step:=minf(distance,dog.speed*dt)
	var next:Vector2=dog.pos+course*step
	if not step_ok(pets,p,g,next,course):
		dog.blocked+=dt
		step=.0
		# Wait for the closest person; then arc round them. Test both
		# endpoints before committing the turn, as a dog has a long snout.
		if dog.blocked>.139:
			for side:float in [dog.side,-dog.side]:
				var alternate:=course.rotated(side*minf(1.69,.706+dog.blocked))
				var amount:=minf(distance,minf(1.76,dog.speed)*dt)
				var point:Vector2=dog.pos+alternate*amount
				var turn:=rotate_toward(float(dog.yaw),atan2(alternate.x,alternate.y),dt*4.52)
				if not step_ok(pets,p,g,point,Vector2(sin(turn),cos(turn))):continue
				step=amount
				next=point
				yaw=turn
				dog.side=side
				break
		if step<.00001:
			dog.speed=move_toward(dog.speed,.0,dt*7.61)
			yaw=dog.yaw
	else:dog.blocked=.0
	dog.yaw=yaw
	if step>.00001:
		dog.pos=next
		dog.floor_y=p.height(next)
	var velocity:=step/dt
	dog.model.dash=move_toward(dog.model.dash,smoothstep(2.24,3.98,velocity),dt*4.76)
	dog.model.travel(dt,step,velocity)

static func arrive(g)->bool:
	var difference:float=angle_difference(g.pet.yaw,atan2(g.heading.x,g.heading.y))
	return g.pet.pos.distance_squared_to(g.approach)<.0025 and absf(difference)<.121 and g.pet.speed<.197 and g.pet.model.walk<.293 and g.pet.model.sit<.131

static func approach(g,target:Vector3,heading:Vector2)->void:
	g.heading=heading.normalized()
	g.approach=Town.v2(target)-g.heading*(.929*g.pet.model.scale)

static func near_ball(pets,p,g)->void:
	# A visitor can take the dog's intended spot while the ball bounces.
	# Reach around the ball from another side without moving it.
	var dog=g.pet
	var offset:float=dog.model.scale*.929
	var target:=Town.v2(g.delivery if g.stage=="return" else g.position)
	if dog.pos.distance_squared_to(target)>12.:return
	for turn:float in [.0,.71,-.71,1.31,-1.31,1.92,-1.92,2.44,-2.44,PI]:
		var aim:Vector2=g.heading.rotated(turn)
		var point:=target-aim*offset
		if not clearance(pets,g,point,Vector2(1e6,1e6),.703):continue
		if not clearance(pets,g,point+aim*offset*.761,Vector2(1e6,1e6),.393):continue
		if turn==.0:return
		if not Lawns.route(p,g,point,target):continue
		g.heading=aim
		g.approach=point
		g.detour=Vector2.INF
		return

static func give_way(pets,p,g,dt:float)->bool:
	var dog=g.pet
	dog.retreat=maxf(.0,dog.retreat-dt)
	if pets.rush<=1.36 or not pets.near_floor or not (pets.bike or pets.car):return dog.retreat>.0
	var course:Vector2=p.road_direction
	if course.length_squared()<.42:return dog.retreat>.0
	var delta:Vector2=dog.pos-pets.eye
	var along:=delta.dot(course)
	var limit:=2.05 if pets.car else 1.24
	if along<.34 or along>minf(13.,pets.rush*1.43+2.) or absf(delta.cross(course))>limit:return dog.retreat>.0
	if dog.retreat>.0:return true
	var side:=course.orthogonal()
	if side.dot(delta)<.0:side=-side
	for direction:Vector2 in [side,-side]:
		var aim:=direction*(limit+.74-delta.dot(direction))
		if aim.length()>3.8:continue
		var point:Vector2=dog.pos+aim+course*.18
		if not clearance(pets,g,point,dog.pos,.85):continue
		if not Lawns.route(p,g,dog.pos,point,true):continue
		dog.goal=point
		dog.retreat=1.137
		g.alert=1.568
		g.detour=Vector2.INF
		return true
	return false

static func move(pets,p,g,dt:float)->void:
	var dog=g.pet
	var body=dog.model
	dog.seen=pets.frame
	dog.action=g.stage
	dog.timer-=dt
	if dog.timer<=.0 and g.stage in ["chase","return"]:
		dog.timer=.182
		near_ball(pets,p,g)
	var watching:Vector3=g.position
	var goal:Vector2=g.start
	var joy:=.834
	var grip:=.0
	var lower:=.0
	var speed:=1.621
	var rest:=false
	var sit:=.0
	match g.stage:
		"ready","windup","cancel","collect":
			g.heading=g.start.direction_to(g.owner)
			if g.stage=="ready" and g.wait-g.time>.73 and g.rounds%3==1:
				if dog.pos.distance_squared_to(g.start)<.08:sit=.62
			if g.asked>.0:watching=Vector3(pets.eye.x,dog.floor_y+1.4,pets.eye.y)
		"flight","chase":
			goal=g.approach
			speed=4.116+.469*dog.mood
			joy=1.
			rest=g.stage=="flight" and g.time<.107
		"take":
			rest=true
			var t:float=g.time
			lower=smoothstep(.0,TAKE-.056,t)*(1.-smoothstep(TAKE+.092,RISE,t))
			grip=smoothstep(.134,.409,t)
			body.fetch_target=g.origin
			watching=g.origin
		"return":
			goal=g.approach
			speed=3.063+.419*dog.mood
			grip=1.
			watching=g.delivery+Vector3.UP*.94
		"lower":
			rest=true
			var t:float=g.time
			lower=smoothstep(.0,DROP-.041,t)*(1.-smoothstep(DROP+.116,UP,t))
			grip=1.-smoothstep(DROP,DROP+.212,t)
			body.fetch_target=g.delivery
			watching=g.delivery
		"visitor","player_throw","put_back":
			rest=true
			joy=1.
			watching=Vector3(pets.eye.x,dog.floor_y+1.468,pets.eye.y)
			if g.stage=="visitor" and g.time>1.364:sit=.844
	if pets.near_floor and ((pets.rush>2.66 and pets.eye.distance_squared_to(dog.pos)<19.) or (p.bell and pets.eye.distance_squared_to(dog.pos)<91.)):
		g.alert=1.071
	g.alert=maxf(.0,g.alert-dt)
	if g.alert>.0:
		watching=Vector3(pets.eye.x,dog.floor_y+1.22,pets.eye.y)
		speed=minf(speed,.826)
		sit=.0
		joy=.36
	if not rest and g.stage!="collect" and give_way(pets,p,g,dt):
		goal=dog.goal
		speed=3.116
		sit=.0
	elif not rest and g.stage in ["flight","chase","return"]:
		goal=passing(pets,p,g,goal,dt)
	var time:=dt
	while time>.00001:
		var step:=minf(time,.024)
		if rest or body.sit>.217:
			dog.speed=.0
			body.dash=move_toward(body.dash,.0,step*4.72)
			body.travel(step,.0,.0)
		elif g.stage=="collect":step_back(pets,p,g,step)
		else:stride(pets,p,g,goal,speed,step)
		time-=step
	var aim:=Town.v2(watching)-Vector2(dog.pos)
	var glance:=angle_difference(dog.yaw,atan2(aim.x,aim.y))
	var pitch:=clampf(atan2(watching.y-pets.visual_floor(dog.pos)-body.scale,aim.length()),-.35,.45)
	if g.stage in ["take","lower","return"]:
		glance=clampf(glance,-.213,.213)
		pitch=.026 if g.stage=="return" else -.031
	# Do not swivel to follow a ball already behind the shoulders.
	if absf(glance)>1.983 and g.stage=="flight":glance=.0
	pets.look(dog,dt,glance,pitch,.0,sit,.0,joy)
	body.retrieve=lower
	body.grip=grip
	pets.draw(dog,pets.eye.distance_to(dog.pos))
