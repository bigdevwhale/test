extends RefCounted
## A customer owns a place in line, then walks out of it with the purchase.
## The whole party changes attendance together, never at the hand-off.
const Trade=preload("res://game/residents/market_trade.gd")
const Stock=preload("res://game/residents/market_stock.gd")
const BAZAAR:=Vector2(452.419,853.138)
const MARKET_YAW:=.82559
const SUGAR:=Vector2(22.84,-223.18)
const SUGAR_YAW:=1.037
const GAP:=.956

class Visitor:
	var a
	var site:int
	var along:=.0
	var speed:=.0
	var step:=1.14
	var spacing:=1.1
	var pauses:Array[Vector2]=[]
	var since:=-1.
	var visits:=0
	var bought:=false
	var person:=Transform3D.IDENTITY
	var style:Dictionary={}
	var scale:=1.
	var frame:=-1
	var gear:Dictionary={}
	var carrying:=Transform3D.IDENTITY
	var portion:=1.
	var release:=.0
	var eating:=.0

class Pitch:
	var id:int
	var kind:String
	var threshold:float
	var pos:Vector2
	var face:Vector2
	var yaw:float
	var stand:=Transform3D.IDENTITY
	var seller:Visitor
	var people:Array[Visitor]=[]
	var line:Array[Visitor]=[]
	var trail:=Curve2D.new()
	var length:=.0
	var work:=Curve2D.new()
	var travel:=.0
	var turn:=.0
	var duration:=.0
	var time:=-1.
	var next:=.0
	var completed:=0
	var waiting_for_exit:=false
	var state:=0
	var open:=false
	var attendance:=-1
	var last:=-1
	var visible:=-1
	var inspected:=false
	var product:=Transform3D.IDENTITY
	var stall_items:Dictionary={}
	func spot(x:float,z:float)->Vector2:
		return pos+Vector2(face.y,-face.x)*x+face*z
	func front()->Visitor:
		return line[0]

var stalls:Array[Pitch]=[]
var residents:Dictionary={}
var stock:=Stock.new()
var frame:=0
var active:=0

func kind(uid:int)->String:
	var person:Visitor=residents.get(uid)
	return stalls[person.site].kind if person else ""

func site(uid:int)->int:
	var person:Visitor=residents.get(uid)
	return person.site if person else -1

func dialogue(uid:int)->bool:
	var person:Visitor=residents.get(uid)
	if not person or person.a.off:return false
	var t:=stalls[person.site]
	return person==t.seller and t.time>.042 and t.time<.171 and not t.inspected and person.a.other!=null

static func _place(origin:Vector2,yaw:float,x:float,z:float)->Vector2:
	return origin+Vector2(x,z).rotated(-yaw)

func build(p)->void:
	stock.build(p.models.root)
	var wall:=_place(BAZAAR,MARKET_YAW,.0,11.771)
	# Exact open kiosks with the wooden fruit trays from retail.trading_rows.
	# Each faces an aisle; the masked central passage stays open end to end.
	for slot in [[2,3,.04],[1,1,.364],[2,6,.22],[0,2,.56],[0,5,.31],[3,2,.69]]:
		var row:int=slot[0]
		var col:int=slot[1]
		var pitch:=_place(wall,MARKET_YAW,-22.74+5.364*col+.31*(row%2),-38.7-12.148*row)
		var heading:=MARKET_YAW+PI*(row%2)
		_shop(p,"fruit",pitch,heading,Vector2(-.467,2.236),PI*.5,slot[2],
			[2,12,3,13,14,4][stalls.size()],[[9,21,10],[21,10],[10,9],[9,21],[9,10],[10,21]][stalls.size()])
	# Both sides of the short row of covered tables on Gagarina.
	var side:=Vector2(cos(.7608),sin(.7608))
	for i in [1,3]:
		var place:Vector2=Vector2(-506.13,254.98)+side*1152.+Vector2(-side.y,side.x)*(-173.6-i*4.7)
		var sign_:=1. if i==1 else -1.
		_shop(p,"honey",place,PI*.5-.7608,Vector2(-.469,1.052)*sign_,sign_*PI*.5,
			.07 if i==1 else .462,21 if i==1 else 9,[3,12,2] if i==1 else [13,4])
	# One sheltered window of the main hall, clear of the door swing and
	# columns. The stock buckets stand against the glass, inside its setback.
	_shop(p,"flowers",wall,MARKET_YAW,Vector2(4.384,.824),PI*.5,.065,8,[12,3,13])
	_shop(p,"cotton",SUGAR,SUGAR_YAW,Vector2(1.165,-.47),PI*.5,.07,17,[6,19,20])

func _shop(p,kind_:String,center:Vector2,yaw:float,local:Vector2,angle:float,
		priority:float,model:int,buyers:Array)->void:
	var t:=Pitch.new()
	t.kind=kind_
	t.id=stalls.size()
	t.pos=_place(center,yaw,local.x,local.y)
	t.yaw=yaw+angle
	t.face=Vector2(sin(t.yaw),cos(t.yaw))
	t.threshold=priority
	t.stand=Transform3D(Basis(Vector3.UP,yaw),Vector3(center.x,p.player.world.ground(center.x,center.y),center.y))
	stalls.append(t)
	_layout(t)
	var voices:Array={"fruit":["timur","nina"],"honey":["nina","timur"],
		"flowers":["lida","timur"],"cotton":["lena","anna"]}[kind_]
	t.seller=_invite(p,t,t.pos,model,voices[0])
	t.next=[.19,3.8,1.1,6.12,2.61,.3,.85,3.1,.19,.3][t.id]
	for i in buyers.size():
		var distance:=1.146*i
		# A few lines are just forming. Other visitors are looking at a
		# neighbouring display, not already facing the same way in lockstep.
		if i==buyers.size()-1:distance+=t.length*(.21+.171*fposmod(t.id*.648,1.))
		elif i==0 and t.next>2.:distance+=1.02
		var q:=t.trail.sample_baked(t.length-distance)
		var guest:=_invite(p,t,q,buyers[(i+t.id)%buyers.size()],voices[1])
		guest.along=-distance
		guest.spacing=1.145+.133*guest.a.beat
		guest.step=.968+.311*guest.a.energy
		t.line.append(guest)
		if distance>3.1:
			guest.pauses.append(Vector2(guest.along,2.1+guest.a.energy*6.))
			guest.a.look=t.yaw+.84+.48*guest.a.beat
			guest.a.facing=Vector2(sin(guest.a.look),cos(guest.a.look))

func _invite(p,t:Pitch,q:Vector2,body:int,voice:String)->Visitor:
	var r:=Visitor.new()
	r.site=t.id
	var i:=t.people.size()
	var role:="vendor" if i==0 else "customer"
	var tint:int=[2,11,4,9][i] if t.kind=="cotton" else 3+t.id*7+i*5
	r.a=p.neighbour(q,t.face if i==0 else -t.face,role,body,tint,t.threshold)
	r.a.shelter=true
	r.a.voice=voice
	r.scale=p.models.heights[body]*r.a.size/1.748
	t.people.append(r)
	residents[r.a.uid]=r
	return r

func _layout(t:Pitch)->void:
	t.work.add_point(t.pos)
	var corners:Array
	match t.kind:
		"cotton":
			# Round the end of the cart to work at the spinning drum. The
			# pole and the spectators remain on the far side of the umbrella.
			t.work.add_point(t.spot(.302,-.018))
			t.work.add_point(t.spot(.336,-.169))
			t.work.add_point(t.spot(.324,-.586))
			corners=[Vector2(-1.081,1.025),Vector2(-1.596,2.226),Vector2(-1.589,4.532),
				Vector2(-.73,5.117),Vector2(.47,4.433),Vector2(.436,3.048),Vector2(.091,2.02)]
		"flowers":
			corners=[Vector2(-1.11,1.12),Vector2(-1.823,2.89),Vector2(-1.876,6.66),
				Vector2(-.47,7.17),Vector2(-.12,4.27),Vector2(-.227,2.135)]
		"honey":
			# The first counter shares the aisle with another gathering.
			# Stay by the table until the path opens beyond the queue.
			if t.id==6:
				corners=[Vector2(-.689,.754),Vector2(-.695,-1.92),Vector2(-1.443,-2.16),
					Vector2(-1.459,1.94),Vector2(-2.203,3.639),Vector2(-1.165,3.593),Vector2(-.667,2.111)]
			else:
				corners=[Vector2(-.878,.764),Vector2(-.822,-1.89),Vector2(-2.123,-2.16),
					Vector2(-2.203,3.639),Vector2(-1.165,3.593),Vector2(-.667,2.111)]
		_:
			corners=[Vector2(-1.059,.746),Vector2(-1.394,-2.17),Vector2(-2.03,-4.609),
				Vector2(-3.354,-4.21),Vector2(-3.341,.651),Vector2(-2.576,2.66),
				Vector2(-.814,2.691),Vector2(-.115,2.061)]
	t.travel=t.work.get_baked_length() if t.work.point_count>1 else .0
	t.trail.bake_interval=.084
	var q:=t.spot(.0,GAP)
	t.trail.add_point(q)
	# Round inside the verified path, so turns do not cut across a post.
	for i in corners.size():
		var v:Vector2=corners[i]
		var pt:=t.spot(v.x,v.y)
		var next:=q
		if i+1<corners.size():next=t.spot(corners[i+1].x,corners[i+1].y)
		var prev:=t.trail.get_point_position(t.trail.point_count-1)
		var radius:=minf(.564,minf(pt.distance_to(prev),pt.distance_to(next))*.419)
		var u:=pt.direction_to(prev)*radius
		var w:=pt.direction_to(next)*radius
		t.trail.add_point(pt+u,Vector2.ZERO,-u*.666)
		t.trail.add_point(pt+w,-w*.666)
	t.trail.add_point(q)
	t.length=t.trail.get_baked_length()

func check(p,a)->bool:
	var n:=site(a.uid)
	if n<0:return false
	var t:=stalls[n]
	if t.state==0:
		t.state=1 if _clear(p,t) else -1
		if t.state>0:
			for r in t.people:
				r.a.y=p.height(r.a.xz)
				r.a.target_place=t.pos
	return t.state>0

func _clear(p,t:Pitch)->bool:
	# Test the whole public route before admitting any member. No one is
	# silently relocated to a neighbouring kiosk when a route is obstructed.
	for route:Curve2D in [t.work,t.trail]:
		var length:=route.get_baked_length() if route.point_count>1 else .0
		var steps:=maxi(1,ceili(length/.183))
		var last_height:=INF
		for i in steps+1:
			var q:=route.sample_baked(i*length/steps) if route.point_count>1 else t.pos
			var h:float=p.height(q)
			if not p.passable(q,h) or (last_height!=INF and absf(h-last_height)>.072):return false
			if p.scenes.covers(p.scenes.paths,q) or p.scenes.covers(p.scenes.roads,q):return false
			if p.scenes.reserved(q,t.seller.a):return false
			last_height=h
	return true

func _hours(p,t:Pitch,density:float,night:float)->bool:
	if p.level==0:return false
	var hours:Vector2
	match t.kind:
		"honey":hours=Vector2(8.5,18.)
		"flowers":hours=Vector2(9.,20.5)
		"cotton":
			if p.models.rain>=.48 or p.models.winter>=.68:return false
			hours=Vector2(9.,21.5)
		_:hours=Vector2(8.,19.)
	if p.hour<hours.x or p.hour>=hours.y:return false
	var climate:float=1.-.39*p.models.rain-.217*p.models.winter
	return t.threshold<=density*climate*(1.-night*.21)

func _behind(p,t:Pitch)->bool:
	for r in t.people:
		if not p.reconsider(r.a,null,p.road_origin):return false
	return true

func _admit(p,t:Pitch)->bool:
	for r in t.people:
		var q:Vector2=r.a.xz
		if q.distance_squared_to(p.road_origin)<.63 or p.near_vehicle(r.a):return false
		for b in p.visible_people:
			if not b.off and site(b.uid)!=t.id and q.distance_squared_to(b.xz)<.681:return false
	return true

func present(p,a,density:float,night:float)->bool:
	var t:=stalls[site(a.uid)]
	if t.state<0:return false
	if t.attendance==frame:return t.open
	var remote:=t.pos.distance_squared_to(p.road_origin)>4864.
	if t.attendance<0 or remote or p.fresh or p.check_behind and _behind(p,t):
		var visit:=_hours(p,t,density,night)
		if visit and not t.open and not remote:visit=_admit(p,t)
		if visit!=t.open:
			t.open=visit
			for r in t.people:r.a.clear_attention()
	t.attendance=frame
	return t.open

func _blocked(p,t:Pitch,a,q:Vector2)->bool:
	var before:Vector2=a.xz
	var close:float=q.distance_squared_to(p.road_origin)
	if close<18.:
		if p.road_user and not p.bicycle:
			if p.player.outing.drive.obstructs(before,q,p.road_origin,.43):return true
		elif close<(.846 if p.bicycle else .49) and close<before.distance_squared_to(p.road_origin):return true
	var drive=p.player.outing.drive
	if drive.parked and q.distance_squared_to(drive.parked_at)<18. and drive.obstructs(before,q,drive.parked_at,.43):return true
	for b in t.people:
		if b.a!=a and q.distance_squared_to(b.a.xz)<.622 and q.distance_squared_to(b.a.xz)<before.distance_squared_to(b.a.xz):
			return true
	for b in p.visible_people:
		if b==a or b.off or b.xz.distance_squared_to(q)>7.72 or site(b.uid)==t.id:continue
		if p.closing(a,b,q):return true
	return false

func _walk(p,t:Pitch,r:Visitor,dest:Vector2,face:Vector2,dt:float)->bool:
	var a=r.a
	if a.held_for>.0:dest=a.xz
	var blocked:bool=a.xz!=dest and _blocked(p,t,a,dest)
	if blocked:
		dest=a.xz
		r.speed=.0
	var distance:float=a.xz.distance_to(dest)
	var speed:=distance/maxf(.001,dt)
	if distance>.00001:
		a.xz=dest
		a.y=p.height(dest)
		a.phase=fposmod(a.phase+distance/(p.models.stride(a.kind)*a.size),1.)
		a.distance+=distance
	if face.length_squared()>.001 and a.held_for<=.0:
		var aim:=atan2(face.x,face.y)
		var turn:=rotate_toward(a.look,aim,dt*(3.52+.617*a.beat))
		if absf(angle_difference(turn,a.look))>dt*1.04 and speed<.24:
			var pivot:=.102*absf(angle_difference(turn,a.look))
			a.phase=fposmod(a.phase+pivot/(p.models.stride(a.kind)*a.size),1.)
			speed=maxf(speed,pivot/maxf(.001,dt))
		a.look=turn
		a.facing=Vector2(sin(a.look),cos(a.look))
	a.pace=move_toward(a.pace,minf(1.,speed/1.26),4.8*dt)
	return not blocked

func _join(p,t:Pitch,r:Visitor,stop:float,dt:float)->void:
	var a=r.a
	if r.since>=.0:
		var greeting:bool=a.held_for>.0 or t.seller.a.held_for>.0
		if t.kind=="cotton" and r.since>5.15:
			var clear:bool=a.pace<.14 and a.greet_left<=.0 and a.aware<=.0
			r.eating=move_toward(r.eating,1. if clear else .0,dt*1.774)
			if clear:r.since+=dt
		elif not (greeting and t.front()==r and t.time>=Trade.CHANGE):r.since+=dt
		if (t.kind=="cotton" and r.since>32.) or (t.kind in ["fruit","honey"] and r.since>9.):r.since=-1.
	var pause:=false
	if not r.pauses.is_empty():
		var at:=r.pauses[0].x
		stop=minf(stop,at)
		if r.along>=at-.003:
			pause=true
			r.pauses[0].y-=dt
			if r.pauses[0].y<=.0:r.pauses.pop_front()
	var left:=maxf(.0,stop-r.along)
	if a.held_for>.0:left=.0
	var view:=t.trail.sample_baked(minf(t.length,t.length+r.along+.275))
	var aim:Vector2=a.xz.direction_to(view)
	if left<.03:
		var waiting:float=.215*sin(.943*a.age)+.18*(a.energy-.5)
		if pause:
			var dir:Vector2=Vector2(3.4,-206.)-a.xz if t.kind=="cotton" else t.spot(.47,r.along*.247)-a.xz
			aim=dir.normalized().rotated(.31*sin(.612*a.age))
		elif r==t.front() and r.along>-.12:
			aim=-t.face
		elif r.along> -3.:aim=(-t.face).rotated(waiting)
	var toward:float=clampf((a.facing.dot(aim)+.38)*1.12,.0,1.) if aim.length_squared()>.1 else 1.
	var desired:=minf(r.step,sqrt(4.3*left))*toward
	r.speed=move_toward(r.speed,desired,dt*(2.63 if desired>r.speed else 3.64))
	var advance:=minf(left,dt*r.speed)
	var dest:=t.trail.sample_baked(t.length+r.along+advance)
	if _walk(p,t,r,dest,aim,dt):r.along=minf(.0,r.along+advance)

func _serve(p,t:Pitch,dt:float)->void:
	var r:=t.seller
	var a=r.a
	var b:=t.front()
	var u:=t.time
	var blocked:bool=a.held_for>.0 or b.a.held_for>.0
	if u<.0:
		t.next=maxf(.0,t.next-dt)
		if not blocked and t.next<=.0 and b.along>-.002 and b.a.pace<.128:
			a.other=b.a
			t.inspected=(t.kind=="flowers" and b.bought) or (t.kind=="cotton" and b.since>=.0)
			t.time=.0
			t.duration=8.21+1.467*absf(sin(a.energy*4.12+t.completed*7.7+b.a.beat))
			if t.kind=="cotton":t.duration+=2.63
			elif t.inspected:t.duration=4.37
		else:
			var angle:=.38*sin(a.age*.536)+.09*sin(a.age*1.347)
			if b.along < -2. and t.kind!="cotton":angle+=.815
			_walk(p,t,r,t.pos,t.face.rotated(-angle),dt)
			return
	var upcoming:=minf(1.,t.time+dt/t.duration) if not blocked else t.time
	# The seller faces the trays to select an item. Only the candy maker
	# needs to walk round the corner to reach the drum.
	var turn:=smoothstep(.164,.304,upcoming)*(1.-smoothstep(.526,.684,upcoming))
	var aim:=t.face
	var dest:=t.pos
	if not t.inspected:
		if t.travel>.0:
			dest=t.work.sample_baked(t.travel*turn)
			aim=t.face.rotated(PI*.5*turn)
		else:aim=t.face.rotated(-PI*.5*turn)
	if not _walk(p,t,r,dest,aim,dt):return
	t.time=upcoming
	t.turn=turn
	if b.since<.0 and upcoming>=Trade.CHANGE and not t.inspected:
		b.since=.0
		b.eating=.0
		b.bought=true
	if t.time<1.:return
	a.other=null
	t.time=-1.
	t.turn=.0
	t.next=1.253+1.63*fposmod(.622*t.completed+.41*b.a.beat+.23*t.id,1.)
	if not t.inspected:t.completed+=1
	t.inspected=false
	b.visits+=1
	b.along=-t.length
	b.speed=.0
	var linger:=fposmod(.632*b.a.beat+.57*b.visits+.122*t.id,1.)
	b.pauses=[Vector2(-t.length*(.71-.115*b.a.energy),3.7+6.6*linger),
		Vector2(-t.length*(.282+.037*b.a.beat),4.21+4.74*b.a.energy)]
	if t.kind=="cotton":
		b.pauses[0].y+=11.27
		b.pauses[1].y+=9.35
	t.line.pop_front()
	t.line.append(b)
	t.waiting_for_exit=true

func update(p,a,dt:float)->void:
	var station:=stalls[site(a.uid)]
	if station.last==frame:return
	station.last=frame
	if dt<=.0:return
	var n:=maxi(1,ceili(dt/.058))
	for tick in n:
		var step:=dt/n
		if station.waiting_for_exit:
			var tail:Visitor=station.line.back()
			if tail.along+station.length>.972:station.waiting_for_exit=false
		var stop:=.0
		for r in station.line:
			if station.waiting_for_exit and r==station.front():stop=r.along
			_join(p,station,r,stop,step)
			stop=r.along-r.spacing
			if r.bought and r.since>16. and station.kind=="flowers" and p.check_behind and p.reconsider(r.a,null,p.road_origin):
				r.bought=false
				r.since=-1.
		_serve(p,station,step)

func draw(p,a,style:Dictionary,distance_squared:float,_dt:float)->void:
	var r:Visitor=residents[a.uid]
	var t:=stalls[r.site]
	var d:float=distance_squared*p.distance_scale
	r.frame=frame
	r.style=style
	r.gear.close=d<22.*22.
	if r==t.seller and r.gear.close:
		var bias:=fposmod((a.kind*16+a.dye)*.8873+.157,1.)
		r.gear.layer=2 if p.models.winter>.16+bias*.65 else 1 if p.models.cool>.115+bias*.728 else 0
	r.gear.visible=d<64.*64.
	r.person=Transform3D(Basis(Vector3.UP,a.look+a.body_yaw).scaled(Vector3.ONE*a.size),
		Vector3(a.xz.x,a.y+.006,a.xz.y))
	t.visible=frame
	Trade.pose(t,r)

func finish()->void:
	# IK writes the two actual contact points into the actor's pose during
	# models.draw. Attach stock only after both participants have been drawn.
	active=0
	for t in stalls:
		if t.visible!=frame:continue
		active+=1
		if t.seller.frame==frame and t.seller.gear.visible:
			Trade.stand(stock,t)
		for r in t.line:
			if r.frame==frame and r.gear.visible:Trade.carry(stock,t,r)
	stock.finish()
	frame+=1

func reset()->void:
	for t in stalls:
		t.attendance=-1
		t.open=false
	stock.reset()
	active=0
	frame+=1
