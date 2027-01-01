extends RefCounted
## Local crowd on pavements and dedicated footways. Each path is sampled in
## metres. The distance walked advances the skinned mesh animation as well.
const Figures=preload("res://game/citizens.gd")
const Person=preload("res://game/residents/person.gd")
const Meetings=preload("res://game/residents/social.gd")
const Life=preload("res://game/residents/routine.gd")
const Places=preload("res://game/residents/places.gd")
const Pets=preload("res://game/residents/animals.gd")
const RANGE:=137.
const MAX_SPEED:=1.52
const BIKE_SWEEP:=1.41 # .71 m from centre to wheel plus space for a pedestrian
const CELL:=144.
## Share of walkers with a companion, of paths with two people talking at the
## edge, and of benches in use. Zero switches a group off.
const PAIRS:=.25
const TALKS:=.36
const SITTERS:=.21
class Walk:
	var index:=0
	var guide:=0
	var borders:=PackedByteArray()
	var scale:=.0
	var scene:="street"
	var curve:=Curve2D.new()
	var length:=0.
	var double:=false
	var street:=false
	func at(s:float) -> Vector2:
		return curve.sample_baked(clampf(s,0.,length))
	func heading(s:float) -> Vector2:
		return at(s-.83).direction_to(at(s+.83))
	func edge(s:float,sign_:float)->float:
		if borders.is_empty():return 2.
		var at_edge:=clampf(s*scale,.0,float((borders.size()>>1)-1))
		var slot:=mini(floori(at_edge),(borders.size()>>1)-2)
		var k:=(slot<<1)+int(sign_<.0)
		return .01*lerpf(borders[k],borders[k+2],at_edge-slot)
	func lane_at(s:float,lane:float)->float:
		if absf(lane)<=.397 and (double or absf(lane)<.001):return lane
		return signf(lane)*minf(absf(lane),edge(s,lane))
	func point(s:float,lane:=.0) -> Vector2:
		if absf(lane)<.001:return at(s)
		return at(s)-heading(s).orthogonal()*lane_at(s,lane)

class Resident:
	extends Person
	var pass_time:=.0
	var cruising:=1.22
	var jog:=.0
	var stalled:=.0
	var progressed:=-1.
	var jam:=false  # somebody stands right ahead
	var held:=0.  # seconds held up by that
	var path:Walk
	var base:=0.
	var limit:=0.
	var s:=0.
	var speed:=1.245
	var going:=1.
	var wait:=.0
	var turning:=.0
	var lane:=0.
	var target:=0.
	var backup:=0.
	var started:=false
	## Companion: follows `lead` beside it, or behind where the path is narrow.
	var lead:Resident
	var mate:Resident
	var beside:=0.
	var steer:=.0
	var lean:=.0
	var zone:=Vector2i.ZERO
	var remote_time:=-1.
	var turned_away:=false
	var checked_side:=Vector2.INF
	var side_free:=false
	var previous_step:=0
	var joint_hold:=.0
	var joint_target:=Vector3.ZERO
	var joint_forward:=Vector3.BACK

class Idler:
	extends Person
	var path:Walk
	var other:Idler
	var anchor:=Vector2.ZERO
	var entrance:=Vector2.ZERO
	var home:=.0
	var period:=.0
	var activity:="talk"
	var target_place:=Vector2.ZERO
	var clock:=.0
	var travel:=.0
	var approach:=.0
	var shelter:=false
	var waiting:=.0
	var joint_order:=0
	var ball
	var skate
	var court_ready:=false
	var dry_height:=INF
	## 0 not examined yet, 1 there is room, -1 there is not.
	var state:=0

var walks:Array[Walk]=[]
var grid:Dictionary={}
var locals:Array[Resident]=[]
var corners:Dictionary={}
var idlers:Array[Idler]=[]
var social:=Meetings.new()
var passers:=preload("res://game/residents/passers.gd").new()
var routine:=Life.new()
var scenes:=Places.new()
var pets:=Pets.new()
var snow_contact:=preload("res://game/residents/snow_contact.gd").new()
var transit:=preload("res://game/residents/transit.gd").new()
var anglers:=preload("res://game/residents/anglers.gd").new()
var painters:=preload("res://game/residents/painters.gd").new()
var market:=preload("res://game/residents/market.gd").new()
var keepers:=preload("res://game/residents/keepers.gd").new()
var crosswalks:=preload("res://game/residents/crosswalks.gd").new()
var fetch:=preload("res://game/residents/fetch.gd").new()
var chess:=preload("res://game/residents/chess.gd").new()
var feeding:=preload("res://game/residents/feeding.gd").new()
var buskers:=preload("res://game/residents/busker.gd").new()
var visible_people:Array=[]
var nearby_idlers:Array[Idler]=[]
var local_seconds:=.0
var hour:=18.3
var serial:=0
var bell:=false
var last_chime:=-20.
var road_user:=false
var bicycle:=false
var road_direction:=Vector2.ZERO
var road_speed:=.0
var road_origin:=Vector2.ZERO
var cell:=Vector2i(-200,-200)
var models:Figures
var player:Walker
var level:=1
var count:=0
var instances:=0
var distance_scale:=1.
var disabled:=false
var fresh:=true
var preview_schedule:=false
var next_review:=.0
var check_behind:=false
var view:=Vector2.ZERO

func build(walker:Walker,figures:Figures) -> void:
	player=walker
	models=figures
	snow_contact.build(walker)
	social.setup(walker.get_parent(),self)
	pets.build(walker,models.root)
	var routes:=preload("res://game/residents/walkways.gd").rows()
	var rng:=RandomNumberGenerator.new()
	rng.seed=605194
	for row in routes:
		var path:=Walk.new()
		path.index=walks.size()
		path.guide=row.guide
		path.borders=row.margin
		path.curve.bake_interval=.365
		for p in row.p:path.curve.add_point(Vector2(p[0],p[1]))
		path.length=path.curve.get_baked_length()
		path.scale=float((path.borders.size()>>1)-1)/path.length
		path.double=row.side
		path.street=row.street
		path.scene=routine.district(path)
		walks.append(path)
		spawn(path,rng)
		if path.double and path.length>34. and rng.randf()<TALKS:meet(path,rng)
	# Only the ordinary benches: their seat height is known. The named spots
	# stay free for the player.
	for b in walker.town.d.benches:
		if not b.get("custom",false) and rng.randf()<SITTERS:rest(b,rng)
	scenes.build(self)
	anglers.build(self)
	transit.build(self)
	painters.build(self)
	market.build(self)
	keepers.build(self)
	crosswalks.build(self)
	fetch.build(self)
	chess.build(self)
	buskers.build(self)
	feeding.build(self)
	print("Residents ",count," walkers, ",serial-count," neighbours on ",walks.size()," paths")

func label(a:Person,role:String,seed_value:float)->void:
	serial+=1
	a.identify(serial,role,models,seed_value)
	a.voice=social.voice(a)

func spawn(path:Walk,rng:RandomNumberGenerator) -> void:
	var spacing:=88. if path.street else (24. if path.scene in ["park","centre","lake"] else 31.)
	var n:=maxi(1,roundi(path.length/spacing))
	if not path.double:n=maxi(1,roundi(path.length/(136. if path.street else 73.)))
	var offset:=rng.randf()
	var boulevard:=routine.boulevard(path)
	var previous:=-1
	for i in n:
		var a:=Resident.new()
		a.moving=true
		a.path=path
		var role:String=routine.choose(path,i,n)
		if role=="walk" and path.double and path.length>22. and rng.randf()<PAIRS:role="couple"
		routine.dress(self,a,role,rng,previous)
		previous=a.kind
		a.priority=fposmod(offset+i*.618034,1.)
		if role in ["run","family","leash","stroller","couple","bike"] and not path.street:
			a.priority*=.52
		if path.guide in [28,53,56,8,18] and i<5:a.priority*=.57
		a.going=-1. if rng.randf()<.5 else 1.
		a.base=0.
		a.limit=path.length
		if not path.double:
			# One person between successive passing places on the narrowest banks.
			a.base=i*path.length/n+.68
			a.limit=(i+1)*path.length/n-.68
		else:
			a.lane=a.going*.397
		a.s=(i+rng.randf_range(.13,.87))*path.length/n
		if boulevard and n==9:routine.arrival(a,boulevard)
		if role in ["couple","family"]:a.s=clampf(a.s,1.21,path.length-1.21)
		a.xz=path.point(a.s,a.lane)
		a.facing=path.heading(a.s)*a.going
		a.look=atan2(a.facing.x,a.facing.y)
		count+=1
		if role in ["couple","family"]:
			var b:=Resident.new()
			b.path=path
			b.lead=a
			a.mate=b
			b.moving=true
			routine.dress(self,b,"child" if role=="family" else "couple",rng,a.kind)
			b.partner_side=-1
			b.cruising=a.cruising
			b.speed=a.speed
			if b.dye==a.dye:b.dye=(a.dye+5)%16
			b.priority=a.priority
			b.going=a.going
			b.limit=path.length
			b.s=clampf(a.s-a.going*1.15,0.,path.length)
			b.lane=a.lane
			if boulevard and path.edge(a.s,a.going)>=1.157 and passable(path.point(a.s,a.going*1.157),height(a.xz)):
				b.s=clampf(a.s-a.going*.06,.0,path.length)
				b.lane=a.going*1.157
				b.beside=1.
			b.xz=path.point(b.s,b.lane)
			b.facing=a.facing
			b.look=a.look
			count+=1
		# Use the full path at registration so a winding walk can leave and
		# re-enter the player's visible neighbourhood.
		var cells:={}
		var steps:=ceili((a.limit-a.base)/28.)
		for j in steps+1:
			var p:=path.at(lerpf(a.base,a.limit,float(j)/steps))
			var area:=Rect2(p-Vector2.ONE*(RANGE+16.),Vector2.ONE*2.*(RANGE+16.))
			var low:=Vector2i((area.position/CELL).floor())
			var high:=Vector2i((area.end/CELL).floor())
			for u in range(low.x,high.x+1):
				for v in range(low.y,high.y+1):cells[Vector2i(u,v)]=true
		for key in cells:
			grid.get_or_add(key,[]).append(a)
			if a.mate:grid[key].append(a.mate)

func adult(rng:RandomNumberGenerator) -> int:
	return rng.randi_range(0,maxi(1,models.variants-Figures.CHILDREN)-1)

func child(rng:RandomNumberGenerator) -> int:
	return maxi(0,models.variants-rng.randi_range(1,mini(Figures.CHILDREN,models.variants)))

func settle(a:Idler) -> void:
	if not a.uid:label(a,a.activity,fposmod(.7111*serial+a.xz.x*.58,1.))
	a.off=true
	a.anchor=a.xz
	a.entrance=a.xz
	a.home=a.look
	a.facing=Vector2(sin(a.look),cos(a.look))
	a.period=35.+22.*a.beat
	if a.other and a.other.uid:
		a.period=a.other.period
		a.clock=a.other.clock
		a.joint_order=1
	else:a.clock=a.energy*a.period
	corners.get_or_add(Vector2i((a.xz/CELL).floor()),[]).append(a)

func meet(path:Walk,rng:RandomNumberGenerator) -> void:
	## Stop on a widened section where there is still space to pass.
	var s:=path.length*rng.randf_range(.2,.8)
	var side:=1. if rng.randf()<.5 else -1.
	var pair:Array[Idler]=[]
	var priority:=rng.randf()
	var found:=false
	for sign_:float in [side,-side]:
		for j in 17:
			var distance:=s+floorf(float(j+1)*.5)*(-2.27 if j%2 else 2.27)
			if distance<1.6 or distance>path.length-1.6:continue
			if minf(path.edge(distance-.52,sign_),path.edge(distance+.52,sign_))<1.57:continue
			s=distance
			side=sign_
			found=true
			break
		if found:break
	for i in 2:
		var a:=Idler.new()
		a.path=path
		a.xz=path.point(s+(i*2-1)*.52,side*1.70)
		a.kind=adult(rng)
		a.dye=rng.randi_range(0,15)
		a.size=rng.randf_range(.95,1.05)
		a.priority=priority
		pair.append(a)
	if not found:return
	if pair[0].kind==pair[1].kind:pair[1].kind=(pair[1].kind+3)%maxi(1,models.variants-Figures.CHILDREN)
	for i in 2:
		var d:=pair[i].xz.direction_to(pair[1-i].xz).rotated((.22 if i==0 else -.22)*side)
		pair[i].look=atan2(d.x,d.y)
		pair[i].other=pair[1-i]
		settle(pair[i])

func neighbour(origin:Vector2,face:Vector2,activity:String,kind:int,dye:int,
		priority:float,youth:=false,peer:Idler=null)->Idler:
	var a:=Idler.new()
	a.activity=activity
	a.xz=origin
	a.look=atan2(face.x,face.y)
	a.kind=kind
	a.dye=dye%16
	a.priority=priority
	a.size=lerpf(.969,1.035,fposmod(.9167*serial,1.))
	if peer:
		a.other=peer
		peer.other=a
	if youth:a.kind=clampi(a.kind,models.variants-models.CHILDREN,models.variants-1)
	settle(a)
	return a

func rest(b:Dictionary,rng:RandomNumberGenerator) -> void:
	var a:=Idler.new()
	a.seat=true
	a.activity=["read","phone","rest","cup","rest","read","call"][rng.randi_range(0,6)]
	a.sit=1.
	a.state=1
	var side:=Vector2(b.dz,-b.dx)*(.47 if rng.randf()<.5 else -.47)
	a.xz=Vector2(b.x,b.z)+side
	a.look=atan2(b.dx,b.dz)
	a.y=b.y
	a.kind=adult(rng)
	a.dye=rng.randi_range(0,15)
	a.priority=rng.randf()
	settle(a)
	scenes.prepare(self,a)

func roomy(a:Idler) -> bool:
	## Checked once, when the player first comes near.
	var y:=height(a.xz)
	if a.path==null:return scenes.check(self,a)
	if scenes.reserved(a.xz,a):return false
	if absf(y-height(a.path.at(a.path.curve.get_closest_offset(a.xz))))>.17 or not passable(a.xz,y):return false
	for i in 8:
		if not passable(a.xz+Vector2.from_angle(i*TAU/8.)*.34,y):return false
	var seen:={}
	for b in grid.get(Vector2i((a.xz/CELL).floor()),[]):
		if seen.has(b.path):continue
		seen[b.path]=true
		if b.path.curve.get_closest_point(a.xz).distance_squared_to(a.xz)<1.35*1.35:return false
	a.y=y
	return true

func shape_distance(a:Person,delta:Vector2)->float:
	var limit:=.644 if not a.young else .596
	if a.role=="bike" or a.role=="stroller":
		var facing:=a.facing.dot(delta.normalized())
		if a.role=="bike":limit+=.704*facing*facing
		else:limit+=.864*maxf(.0,facing)
	return limit

func clearance(a:Person,b:Person,q:Vector2)->float:
	# Two longitudinal capsules. A pram extends ahead of its owner, while
	# a bicycle extends either way. They can still use adjacent clear lanes.
	var a0:=q-(a.facing*.71 if a.role=="bike" else Vector2.ZERO)
	var a1:=q+a.facing*(.71 if a.role=="bike" else (1.01 if a.role=="stroller" else .0))
	var b0:=b.xz-(b.facing*.71 if b.role=="bike" else Vector2.ZERO)
	var b1:=b.xz+b.facing*(.71 if b.role=="bike" else (1.01 if b.role=="stroller" else .0))
	if a0==a1:return q.distance_squared_to(Geometry2D.get_closest_point_to_segment(q,b0,b1))
	if b0==b1:return b.xz.distance_squared_to(Geometry2D.get_closest_point_to_segment(b.xz,a0,a1))
	var ends:=Geometry2D.get_closest_points_between_segments(a0,a1,b0,b1)
	return ends[0].distance_squared_to(ends[1])

func closing(a:Person,b:Person,q:Vector2)->bool:
	var distance:=q.distance_squared_to(b.xz)
	var gap:=.688-(.048 if a.young else .0)-(.048 if b.young else .0)
	if a.role=="bike" or a.role=="stroller" or b.role=="bike" or b.role=="stroller":
		if distance>7.72:return false
		var d:=clearance(a,b,q)
		if d<gap*gap and d+.000025<clearance(a,b,a.xz):return true
	# Keep bodies separated even when one participant turns in place.
	return distance<gap*gap and distance<a.xz.distance_squared_to(b.xz)

func obstructed(a:Resident,q:Vector2,near:Array[Resident],pos:Vector2,high:bool)->bool:
	if high and near.is_empty():return false
	var d:=pos.distance_squared_to(q)
	if road_user and not bicycle and d<17. and player.outing.drive.obstructs(a.xz,q,pos,shape_distance(a,pos-q)-.134):return true
	var drive=player.outing.drive
	if drive.parked and drive.parked_at.distance_squared_to(q)<17. and drive.obstructs(a.xz,q,drive.parked_at,shape_distance(a,drive.parked_at-q)-.134):return true
	if not high and d<4.2 and d<pos.distance_squared_to(a.xz):
		var radius:=shape_distance(a,pos-q)+(.18 if bicycle else .06)
		if d<radius*radius:return true
	for b in near:
		if b!=a and b.xz.distance_squared_to(q)<7.72 and closing(a,b,q):return true
	for b in nearby_idlers:
		if not b.off and b.xz.distance_squared_to(q)<7.72 and closing(a,b,q):return true
	if not painters.active.is_empty() and painters.push(q)!=q:return true
	if buskers.current>=0 and buskers.push(q)!=q:return true
	return false

func constrain(start:Vector2,finish:Vector2,elevation:float,bike:=false)->Vector2:
	if disabled or level<=0:return finish
	var q:=finish
	if not painters.active.is_empty():
		q=painters.push(q)
	if buskers.current>=0:q=buskers.push(q)
	if q!=finish:
		if bike or not passable(q,elevation) or q.distance_to(start)>start.distance_to(finish)+.002:return start
	for a:Person in visible_people:
		if a.off or absf(a.y-elevation)>1.23:continue
		var distance:=q.distance_squared_to(a.xz)
		if distance>4.8 or distance>=a.xz.distance_squared_to(start):continue
		var delta:=q-a.xz
		var required:=shape_distance(a,delta)+(.33 if bike else .094)
		if distance>=required*required:continue
		if bike:return start
		# Project the desired stride onto the boundary so the player can
		# slide past a shoulder. Do not teleport an already close visitor.
		var radius:=minf(start.distance_to(a.xz),required)
		var proposal:=a.xz+delta.normalized()*radius
		if not passable(proposal,elevation):return start
		q=proposal
	return pets.constrain(self,start,q,elevation,bike)

func release()->void:
	# Couples refer to each other for shared movement and conversations.
	# Break the links explicitly when unloading the city.
	for residents:Array in grid.values():
		for a:Resident in residents:
			a.lead=null
			a.mate=null
	for residents:Array in corners.values():
		for a:Idler in residents:a.other=null

func accompany(a:Resident,dt:float,nearby:Array[Resident],pos:Vector2,high:bool) -> void:
	## The companion keeps to the outer side of the leader and falls in behind
	## where there is no room. At the end of a path they change roles, see turn.
	var lead:=a.lead
	var path:=a.path
	var gap:=(lead.s-a.s)*a.going
	if lead.wait>0. or lead.turning>0. or a.held_for>.0 or lead.held_for>.0:
		if lead.turning>0.:a.facing=lead.facing
		a.pace=move_toward(a.pace,0.,dt*3.5)
		var toward:=(lead.xz-a.xz).normalized() if lead.xz!=a.xz else a.facing
		a.look=lerp_angle(a.look,atan2(toward.x,toward.y),minf(1.,dt*2.))
		return
	if a.xz.distance_squared_to(a.checked_side)>.067:
		a.checked_side=a.xz
		a.side_free=true
		for k in [0.,1.1,2.4]:
			var ahead:=clampf(a.s+a.going*k,0.,path.length)
			var q:=path.point(ahead,a.going*1.10)
			if path.edge(ahead,a.going)<.61 or not passable(q,height(path.at(ahead))):
				a.side_free=false
				break
	var ahead_limit:=path.length-lead.s if a.going>.0 else lead.s
	# Form a single file before swapping the lead at a path end.
	var room:=a.side_free and ahead_limit>5.3 and lead.yielding<=.0 and a.yielding<=.0
	if room:
		var margin:=path.point(a.s+a.going*1.2,a.going*1.10)
		for b in nearby:
			if b==a or b==lead:continue
			if b.xz.distance_squared_to(margin)<2.9:
				room=false
				break
		for b in nearby_idlers:
			if b.seat:continue
			if b.xz.distance_squared_to(margin)<4.4:
				room=false
				break
	a.beside=move_toward(a.beside,1. if room and lead.pace>.55 else 0.,dt*.42)
	# Around the leader on an ellipse, never through it.
	var turn:=smoothstep(0.,1.,a.beside)*PI*.5
	var back:=1.12*cos(turn)+.03
	var side:=.76*sin(turn)
	if a.young and room and a.beside>.96 and lead.wait<=.0 and lead.held_for<=.0:
		# A child can dash ahead on a broad, straight stretch. Stay within
		# arm's reach when the path bends or a bicycle approaches.
		var phase:=fposmod(a.age+2.*a.energy,13.)
		if ahead_limit>6. and lead.facing.dot(path.heading(lead.s+2.*a.going)*a.going)>.946:
			var burst:=smoothstep(1.1,2.4,phase)*(1.-smoothstep(4.,6.,phase))
			back=lerpf(.061,-1.34,burst)
		elif ahead_limit<5.:back=maxf(back,.48)
	var ahead:=(gap-back)
	var most:=minf(MAX_SPEED*1.12,lead.speed*1.22)*dt
	if a.young and a.beside>.87:most=2.14*dt
	var step:=clampf(ahead,0.,most)
	if gap<.78:
		# A child who has run ahead must wait on the outside until the
		# adult has passed, before returning to the parent's wake.
		side=maxf(side,sqrt(maxf(.0,.75*.75-gap*gap)))
	var lane:=move_toward(a.lane,lead.lane+a.going*side,dt*.80)
	var next:=clampf(a.s+step*a.going,0.,path.length)
	var p:=path.point(next,lane)
	var y:=height(a.xz)
	var valid:=passable(p,y)
	if not valid:
		lane=move_toward(a.lane,.397*a.going,dt*1.05)
		p=path.point(next,lane)
		a.beside=maxf(0.,a.beside-dt)
		valid=passable(p,y)
	if not valid or obstructed(a,p,nearby,pos,high):
		var straight:=path.point(next,a.lane)
		if step>.0001 and passable(straight,y) and not obstructed(a,straight,nearby,pos,high):
			lane=a.lane
			p=straight
		else:
			var lateral:=path.point(a.s,lane)
			if not passable(lateral,y) or obstructed(a,lateral,nearby,pos,high):
				a.pace=move_toward(a.pace,0.,dt*3.5)
				return
			next=a.s
			p=lateral
	var moved:=a.xz.distance_to(p)
	a.pace=move_toward(a.pace,clampf(moved/maxf(dt*lead.speed,.0001),0.,1.),dt*3.48)
	a.distance+=moved
	a.run=move_toward(a.run,smoothstep(1.39,1.96,moved/maxf(dt,.001)) if a.young else .0,dt*3.1)
	a.phase=fposmod(a.phase+moved/(models.stride(a.kind,a.run)*a.size),1.)
	a.s=next
	a.lane=path.lane_at(next,lane)
	a.facing=path.heading(next)*a.going
	face_step(a,p-a.xz,dt)
	a.xz=p

# Leave the route tangent in place for avoidance and choose the visible
# heading from the step that actually cleared the obstacle. A companion
# holding hands can turn only as far as the two wrists can follow.
static func face_step(a:Resident,travel:Vector2,dt:float)->void:
	var yaw:=atan2(a.facing.x,a.facing.y)
	if a.role in ["bike","stroller"]:
		a.look=lerp_angle(a.look,yaw,minf(1.,dt*6.96))
		return
	if travel.length_squared()>dt*dt*.0064:
		var speed:=travel.length()/maxf(dt,.001)
		var side:=travel.cross(a.facing)
		var forward:=maxf(travel.dot(a.facing),.096*dt)
		var limit:=lerpf(.901,.282,a.joint_hold)
		var steer:=clampf(atan2(side,forward),-limit,limit)
		yaw+=steer*.904*smoothstep(.087,.54,speed)
	var smooth:=lerp_angle(a.look,yaw,1.-exp(-dt*8.34))
	a.look=rotate_toward(a.look,smooth,dt*3.86)

func turn(a:Resident) -> void:
	## Nobody squeezes past the other: whoever walked behind now leads.
	var b:=a.mate
	b.going=a.going
	b.turning=a.turning
	a.checked_side=Vector2.INF
	b.checked_side=Vector2.INF
	b.wait=0.
	b.target=0.
	b.backup=0.
	b.lead=null
	b.mate=a
	a.mate=null
	a.lead=b
	a.turning=0.
	a.target=0.
	a.beside=b.beside
	b.break_in=a.break_in
	b.break_time=a.break_time
	b.break_count=a.break_count

func height(p:Vector2) -> float:
	var y:=player.world.ground(p.x,p.y)
	return y+player.town.lift(p.x,p.y,y+.258)

# Navigation, reservations and the first stair of the bus stay in world
# coordinates. The render pass also follows thin slabs and settled snow.
func visible_ground(p:Vector2) -> float:
	return snow_contact.height(p) if snow_contact.world else height(p)

func restore_ground() -> void:
	for a in nearby_idlers:
		if a.dry_height<INF:
			a.y=a.dry_height
			a.dry_height=INF

func passable(p:Vector2,ref_y:float) -> bool:
	var town:=player.town
	if absf(height(p)-ref_y)>.19:return false
	if town.water_at(p.x,p.y)>ref_y-.083:return false
	return town.push(player.flora_push(p),ref_y).distance_squared_to(p)<.00001

func avoid(a:Resident,pos:Vector2,nearby:Array[Resident],high:bool) -> float:
	var diff:=pos-a.xz
	var front:=a.facing.dot(diff)
	var to_right:=-a.facing.orthogonal()
	var side:=to_right.dot(diff)
	var target:=.0
	var pace:=1.
	if road_user and not high:
		var offset:=a.xz-road_origin
		var reach:=clampf(road_speed*1.16+3.,4.7,18.3)
		var ahead:=road_direction.dot(offset)
		var beside:=offset.dot(road_direction.orthogonal())
		var width:=1.04 if bicycle else 1.65
		if ahead> -1.4 and ahead<reach and absf(beside)<width+.51:
			a.yielding=maxf(a.yielding,.86)
			a.aware=maxf(a.aware,.58)
			if absf(beside)<width:
				var lane_sign:=signf(road_direction.orthogonal().dot(to_right))
				if absf(lane_sign)<.01:lane_sign=1.
				var escape:=signf(beside)*lane_sign if absf(beside)>.085 else 1.
				target=escape*minf(1.17,width-absf(beside)+.17+absf(a.target))
				if ahead<1.6:pace=.0
	# Pick a side early. If movement is restricted, let the player go by.
	if not high and not road_user and front>-.42 and front<2.96 and absf(side)<1.07:
		if absf(a.backup)<.01:a.backup=-1. if side>.0 else 1.
		target=a.backup*minf(1.05,maxf(.0,1.01-absf(side)+absf(a.target)))*(1.-smoothstep(1.26,2.95,front))
		if absf(side)<.754:pace=smoothstep(.81,1.43,front)
	else:
		a.backup=0.
	for b in nearby:
		if b==a or b==a.lead or b==a.mate:continue
		diff=b.xz-a.xz
		if diff.length_squared()>14.44:continue
		front=a.facing.dot(diff)
		side=to_right.dot(diff)
		var heading:=a.facing.dot(b.facing)
		if a.path==b.path and b.turning<=.0:
			# Along a bend two friends on different shoulders may appear to
			# be crossing each other's line. Use signed metres on their route.
			front=(b.s-a.s)*a.going
			side=(b.lane-a.lane)*a.going
			heading=b.going*a.going
		# Two intersecting pavements. Yield before entering the other
		# person's lane, including while that person is waiting to turn.
		if absf(heading)<.75 and front>.0:
			var relative:=a.facing*a.speed-b.facing*b.speed*b.pace
			var when:=clampf(relative.dot(diff)/maxf(relative.length_squared(),.108),.0,1.69)
			var waiting:=b.wait>.0 or b.turning>.0 or b.held_for>.0 or b.break_time>.0
			# When both have slowed at a crossing, only one yields priority.
			if (diff-relative*when).length()<.97 and (a.priority>b.priority or waiting):
				pace=minf(pace,smoothstep(1.09,1.88,front))
		# A bicycle waiting to reverse sweeps both wheels through a half
		# circle. Leave that space on a neighbouring footway even while
		# choosing a place to stop for a photograph or a phone call.
		if b.role=="bike" and (b.wait>.0 or b.turning>.0) and a.path.double and a.path!=b.path and a.role not in ["bike","stroller"]:
			var radius:=BIKE_SWEEP+.08
			if absf(target)<.08 and absf(front)<radius and absf(side)<1.8:
				var away:=1. if side<.0 else -1.
				var arc:=sqrt(maxf(.0,radius*radius-front*front))
				var across:=a.lane*a.going+side
				target=away*clampf(arc+away*(across-.397),.0,1.28)
				if absf(target)>.0:a.yielding=maxf(a.yielding,.42)
		var faster:=a.jog if a.jog>.0 else (a.cruising if a.role=="bike" else .0)
		if faster>.0 and heading>.82 and front> -1.78 and front<1.6 and side<-.32 and a.lane*a.going>.74:
			# Stay on the shoulder until the rear wheel or the slower runner
			# is clear. A time limit alone can strand two people side by side.
			a.pass_time=maxf(a.pass_time,.61)
		if a.mate and heading<-.9 and a.path!=b.path and a.path.double and absf(target)<.08 and absf(side)<1.2:
			# One pavement can carry overlapping routes with different centres.
			# Aim a shoulder-width beyond the other person in world coordinates
			# and hold that side until the trailing companion has also passed.
			var rear:=maxf(.0,(a.xz-a.mate.xz).dot(a.facing))
			if front>=-.38-rear and front<2.45:
				var away:=1. if side<.25 else -1.
				var across:=a.lane*a.going+side
				var shift:=clampf(.854+away*(across-.397),.0,1.21)
				target=away*shift*(1.-smoothstep(.85,2.45,front))
		if front<-.08 or absf(side)>(.699 if heading>.82 else .84):continue
		var runway:=a.limit-a.s if a.going>.0 else a.s-a.base
		if faster>.0 and a.path.double and heading>.8 and b.speed*b.pace<faster-.33 and ((front>1.46 and runway>11.2) or a.pass_time>.0):
			# Pass only on a verified clear shoulder. Otherwise slow to a walk.
			var shift:=.88
			var clear_on_side:=true
			for c in nearby:
				if c==a or c==b:continue
				var offset:=c.xz-a.xz
				if absf(offset.dot(to_right)-shift+a.lane*a.going-.397)<.74 and offset.dot(a.facing)>-.6 and offset.dot(a.facing)<5.4:
					clear_on_side=false
					break
			if clear_on_side:
				for c in nearby_idlers:
					var offset:=c.xz-a.xz
					if offset.length_squared()>51.:continue
					var along:=offset.dot(a.facing)
					if along>-.48 and along<6.87 and absf(offset.dot(to_right)-shift+a.lane*a.going-.397)<1.07:
						clear_on_side=false
						break
			if clear_on_side:
				for step:float in [.0,1.3,2.7,4.1]:
					if a.path.edge(a.s+a.going*step,a.going)<1.17:clear_on_side=false
			if clear_on_side and passable(a.path.point(a.s+a.going,(.397+shift)*a.going),height(a.xz)):
				target=shift
				a.pass_time=1.84
			else:
				pace=minf(pace,smoothstep(.87,3.8,front))
			continue
		if heading<-.39:
			# Somebody who has just turned round may stand right in the way.
			# Slow down until one of the two has stepped aside.
			if absf(side)<.66 and a.held<3.:
				a.jam=true
				pace=minf(pace,smoothstep(.64,1.28,front))
			if side>-.738 and absf(target)<.08:target=(.466 if side<.25 else -.466)*(1.-smoothstep(.85,2.45,front))
		elif b.priority<a.priority or heading>.6:
			var room:=1.52 if a.role in ["stroller","bike"] or b.role=="bike" else .881
			pace=minf(pace,smoothstep(room,room+.71,front))
	if a.pass_time>.0 and absf(target)<.1:target=.88
	for b in nearby_idlers:
		if b.seat:continue
		diff=b.xz-a.xz
		if diff.length_squared()>4.54:continue
		front=a.facing.dot(diff)
		side=to_right.dot(diff)
		if front<-.09 or absf(side)>.8:continue
		target=clampf(-signf(side+.001)*(.89-absf(side)+absf(a.target)),-.84,.84)
		pace=minf(pace,smoothstep(.73,1.2,front))
	if absf(target)>.001:a.target=target
	return pace

func passing_room(a:Resident,nearby:Array[Resident],pos:Vector2,high:bool)->float:
	# Two people have come to a halt. Look for an unoccupied strip on a
	# shoulder, checking both the side step and the path back into the lane.
	var normal:=.397 if a.path.double else .0
	var initial:=height(a.xz)
	var side:=signf(a.lane*a.going-normal)
	if absf(side)<.01:side=1.
	for option:float in [.0,.49*side,-.52*side,.86*side,-.87*side,-1.23]:
		var aim:=clampf(normal+option,-1.27,1.27)*a.going
		aim=a.path.lane_at(a.s,aim)
		if absf(aim-a.lane)<.15:continue
		var safe:=true
		var y:=initial
		for i in 7:
			var lane:=lerpf(a.lane,aim,minf((i+1)*.25,1.))
			var next:=clampf(a.s+maxf(.0,i-2.2)*.34*a.going,a.base,a.limit)
			var q:=a.path.point(next,lane)
			if not passable(q,y) or scenes.covers(scenes.roads,q) or obstructed(a,q,nearby,pos,high):
				safe=false
				break
			y=height(q)
		if safe:return aim*a.going-normal
	return INF

func advance(a:Resident,dt:float,pos:Vector2,nearby:Array[Resident],high:bool) -> void:
	if a.lead:
		accompany(a,dt,nearby,pos,high)
		return
	var pace:=1.
	var before:=a.s
	a.pass_time=maxf(.0,a.pass_time-dt)
	var end:=a.limit if a.going>.0 else a.base
	var remaining:=absf(end-a.s)
	a.target=move_toward(a.target,0.,dt*.49)
	if a.wait>.0:
		a.wait-=dt
		pace=0.
		# Do not pivot a wheel through a walker finishing their own turn.
		# A brief hold leaves the other person free to step out of the arc.
		if a.role=="bike" and a.wait<=.0:
			for b in nearby:
				if a==b or b.path==a.path or b.role in ["bike","stroller"]:continue
				if b.xz.distance_squared_to(a.xz)>=BIKE_SWEEP*BIKE_SWEEP:continue
				if b.wait>.0 or b.turning>.0 or (b.yielding>.0 and b.pace>.0):
					a.wait=.32
					break
		if a.wait<=0.:
			a.going*=-1.
			a.pass_time=.0
			a.turning=1.38
			if a.mate:
				turn(a)
				return
	elif a.turning>.0:
		pace=0.
		a.turning=maxf(.0,a.turning-dt)
		var heading:=a.path.heading(a.s)*a.going
		var spin:=smoothstep(.0,1.38,a.turning)
		a.facing=heading.rotated(spin*PI)
		a.look=atan2(a.facing.x,a.facing.y)
	else:
		a.jam=false
		pace=avoid(a,pos,nearby,high)
		var jam:=a.jam
		if a.mate and not a.mate.off:
			# The leader must be allowed to make space when another walker
			# is passing between the two partners. Wait once a gap has opened.
			var keep:=a.mate.target
			var mate_pace:=avoid(a.mate,pos,nearby,high)
			if a.mate.yielding<=.0 and (a.s-a.mate.s)*a.going>.18:
				mate_pace=maxf(.53,mate_pace)
			pace=minf(pace,mate_pace)
			a.mate.target=keep
			jam=jam or a.mate.jam
			a.mate.jam=false
		# No room to step aside: after three seconds they squeeze past.
		if jam and pace<.2:
			a.held+=dt
			if a.held>=3.:a.held=5.
		else:
			a.held=maxf(0.,a.held-dt)
		if a.mate:a.mate.held=a.held
		if (a.break_time>.0 and a.yielding<=.0) or a.held_for>.0 or (a.mate and a.mate.held_for>.0):pace=.0
		if a.mate:
			var apart:=a.xz.distance_squared_to(a.mate.xz)
			if apart>4.53 or a.mate.held_for>.0:
				pace=minf(pace,.41*(1.-smoothstep(4.53,7.23,apart)))
		var within_reach:=not a.mate or (a.xz.distance_squared_to(a.mate.xz)<3.15 and a.mate.held_for<=.0)
		if a.stalled>1.91 and within_reach and a.held_for<=.0 and a.break_time<=.0:
			var room:=passing_room(a,nearby,pos,high)
			if is_finite(room):
				a.target=room
				a.jam=true
				pace=maxf(.53,pace)
		pace=minf(pace,clampf(sqrt(remaining*1.65),.058,1.))
	a.pace=move_toward(a.pace,pace,dt*3.48)
	var step:=minf(dt*a.speed*a.pace,remaining)
	if a.wait>.0 or a.turning>.0:step=0.
	var next:=a.s+step*a.going
	var desired:=(.397*a.going if a.path.double else .0)+a.target*a.going
	# Pairs share the width of the real sidewalk. Leave enough room on
	# the outside for the other person before drawing level with them.
	if a.mate and a.mate.beside>.001 and absf(a.target)<.11:
		var space:=minf(a.path.edge(next,a.going),a.path.edge(next+1.24*a.going,a.going))
		var inward:=clampf(1.194-space,.0,.68)
		desired-=inward*a.going*smoothstep(.0,.68,a.mate.beside)
	desired=a.path.lane_at(next,desired)
	var sideways:=a.jam or a.yielding>.0 or a.pass_time>.0 or absf(a.target)>.17
	var agility:=maxf(a.pace,.72) if sideways and a.turning<=0. and a.wait<=0. and a.held_for<=.0 else a.pace
	var lane:=move_toward(a.lane,desired,dt*(1.15 if a.yielding>.0 or a.pass_time>.0 else .697)*agility)
	var p:=a.path.point(next,lane)
	if absf(a.target)>.001 or absf(lane)>.406 or (not a.path.double and absf(lane)>.001):
		if not passable(p,height(a.xz)):
			lane=move_toward(a.lane,.397*a.going if a.path.double else .0,dt*1.05)
			p=a.path.point(next,lane)
			if not passable(p,height(a.xz)):
				lane=move_toward(a.lane,.0,dt*1.03)
				next=a.s
				p=a.path.point(next,lane)
	if a.role=="stroller" and not high and a.turning<=.0 and a.wait<=.0:
		var reach:=a.size*1.05
		var forward:=p.direction_to(a.path.point(next+reach*a.going,lane)) if remaining>reach else a.facing
		var front:=p+forward*reach
		var floor_y:=height(p)
		if not passable(front,floor_y):
			if remaining<1.6:
				a.wait=2.5
			elif absf(height(front)-floor_y)<.32 and passable(front,height(front)):
				# Both wheel pairs follow the slope of a steep but walkable ramp.
				pass
			else:
				# Stop short of the obstacle, look to turn and reverse instead
				# of getting stuck pushing the pram against a post.
				a.wait=1.6+a.beat*.82
			if a.wait>.0:
				next=a.s
				p=a.xz
				lane=a.lane
				a.pace=.0
	if obstructed(a,p,nearby,pos,high):
		# A diagonal move into a companion need not prevent a forward step.
		var straight:=a.path.point(next,a.lane)
		if next!=a.s and lane!=a.lane and passable(straight,height(a.xz)) and not obstructed(a,straight,nearby,pos,high):
			lane=a.lane
			p=straight
		else:
			next=a.s
			p=a.path.point(next,lane)
			if obstructed(a,p,nearby,pos,high) or not passable(p,height(a.xz)):
				lane=a.lane
				p=a.xz
			a.pace=move_toward(a.pace,.0,dt*6.32)
	if a.wait>.0 or a.turning>.0 or a.break_time>.0 or a.held_for>.0 or absf(next-a.progressed)>.31:
		a.stalled=.0
		a.progressed=next
	else:
		a.stalled+=dt
		# A blocked path end, a car parked across the footway or a visitor
		# standing in a narrow passage. Step back to the last passing place.
		if a.stalled>5.47+1.6*a.beat and absf(next-before)<dt*.17:
			a.wait=.39+.46*a.energy
			a.stalled=.0
	a.lane=a.path.lane_at(next,lane)
	a.s=next
	var moved:=a.xz.distance_to(p)
	a.distance+=moved
	a.phase=fposmod(a.phase+moved/(models.stride(a.kind,a.run)*a.size),1.)
	var travel:=p-a.xz
	a.xz=p
	if a.wait<=.0 and a.turning<=.0:
		a.facing=a.path.heading(a.s)*a.going
		if a.role=="stroller" and remaining>1.13:
			var toward:=p.direction_to(a.path.point(next+a.going*a.size*1.05,lane))
			if toward.dot(a.facing)>.42:a.facing=toward
		face_step(a,travel,dt)
		if absf(next-end)<.003:
			a.wait=1.93+2.36*a.priority
			a.s=end

func remote(a:Resident,dt:float)->void:
	# Outside the draw distance, progress along the same curve using only the
	# two validated lanes. Compute a new transform four times a second, with
	# phases distributed among the walkers. No shoulder tests in an empty lane.
	if a.lead:return
	if a.remote_time<.0:a.remote_time=a.beat*.27
	a.remote_time+=dt
	if a.remote_time<.27:return
	var elapsed:=a.remote_time
	a.remote_time=.0
	var travel_time:=maxf(.0,elapsed-a.wait)
	a.wait=maxf(.0,a.wait-elapsed)
	var speed:=a.jog if a.jog>.0 else a.cruising
	var step:=travel_time*speed
	var s:=a.s+step*a.going
	# A stationary visitor at a terminus has already turned. Comparing
	# both endpoints again would renew the pause on every distant tick.
	if (a.going>0. and s>=a.limit) or (a.going<0. and s<=a.base):
		s=clampf(s,a.base,a.limit)
		a.going=-a.going
		a.turned_away=true
		a.wait=1.84+a.beat*1.41
	a.s=s
	var pair:=a.mate
	if pair:
		# Keep the rear member on the path through a distant change of direction.
		if a.going>.0:a.s=maxf(a.s,a.base+1.12)
		else:a.s=minf(a.s,a.limit-1.12)
		pair.s=clampf(a.s-1.12*a.going,pair.base,pair.limit)
		pair.going=a.going
		pair.wait=.0
		remote_pose(pair,step,speed)
	remote_pose(a,step,speed)

func remote_pose(a:Resident,step:float,speed:float)->void:
	a.break_time=.0
	a.held_for=.0
	a.turning=.0
	a.aware=.0
	a.greet_left=.0
	a.target=.0
	a.held=.0
	a.stalled=.0
	a.joint_hold=.0
	a.beside=.0
	a.lane=.397*a.going if a.path.double else .0
	a.facing=a.path.heading(a.s)*a.going
	a.xz=a.path.point(a.s,a.lane)
	a.look=atan2(a.facing.x,a.facing.y)
	a.pace=1. if step>.0 else .0
	a.speed=speed
	a.distance+=step
	a.phase=fposmod(a.phase+step/(models.stride(a.kind,a.run)*a.size),1.)

func rejoin(a:Resident,admitted:Array[Resident])->bool:
	# Two people simulated at a distance can reach the same end of a path
	# while the player is away. Restore spacing before drawing the first
	# frame. Keep a travelling pair together, on their original lanes.
	var mate:=a.mate
	for offset:float in [.0,1.34,-1.34,2.71,-2.71,4.03,-4.03,5.51,-5.51]:
		var delta:=offset*a.going
		var place:=a.s+delta
		if place<a.base or place>a.limit:continue
		if mate and (mate.s+delta<mate.base or mate.s+delta>mate.limit):continue
		var q:Vector2=a.xz if delta==.0 else a.path.point(place,a.lane)
		var other:=Vector2.INF
		if mate:other=mate.xz if delta==.0 else mate.path.point(mate.s+delta,mate.lane)
		var free:=true
		for b:Resident in admitted:
			if b.xz.distance_squared_to(q)<.693 or (mate and b.xz.distance_squared_to(other)<.693):
				free=false
				break
		if not free:continue
		if delta==.0:return true
		if q.distance_squared_to(road_origin)<5. or not passable(q,height(q)):continue
		if mate and (other.distance_squared_to(road_origin)<5. or not passable(other,height(other))):continue
		if road_user and not bicycle and (q.distance_squared_to(road_origin)<17. or (mate and other.distance_squared_to(road_origin)<17.)):continue
		if player.outing.drive.parked and (q.distance_squared_to(player.outing.drive.parked_at)<17. or (mate and other.distance_squared_to(player.outing.drive.parked_at)<17.)):continue
		a.xz=q
		a.s=place
		if mate:
			mate.xz=other
			mate.s+=delta
		return true
	return false

func neighbours(near:Array[Resident])->Dictionary:
	# Each cell gets the same set of candidates for passing and for contacts.
	# Two neighbouring cyclists can move less than a metre per simulation step.
	var buckets:={}
	var adjacent:={}
	for a in near:
		a.zone=Vector2i((a.xz/9.).floor())
		buckets.get_or_add(a.zone,[]).append(a)
	for key:Vector2i in buckets:
		var list:Array[Resident]=[]
		for i in range(-1,2):
			for j in range(-1,2):
				var cell_id:=key+Vector2i(i,j)
				if buckets.has(cell_id):list.append_array(buckets[cell_id])
		adjacent[key]=list
	return adjacent

func together(a:Resident,dt:float)->void:
	var b:=a.mate
	if not b:return
	var child:=a.young or b.young
	var unit:=mini(a.uid,b.uid)
	var start:=fposmod(local_seconds+float(unit)*.339,21.)
	var approach:=a.xz.direction_to(b.xz)
	var forward:=(a.facing+b.facing).normalized()
	var along:=absf((b.xz-a.xz).dot(forward))
	var apart:=a.xz.distance_to(b.xz)
	var side:=absf(forward.cross(approach))
	var join:=b.beside>.942 and apart>.704 and apart<.91 and along<.148 and side>.925
	# Hold hands on a clear straight stretch; let go before overtaking,
	# speaking to the player, dashing ahead or reaching a bend.
	if a.facing.dot(b.facing)<.973 or b.off or a.wait>.0 or a.turning>.0 or a.run>.1 or b.run>.1:join=false
	if a.yielding>.0 or b.yielding>.0 or a.held_for>.0 or b.held_for>.0 or a.greet_left>.0 or b.greet_left>.0:join=false
	if a.umbrella>.0 or b.umbrella>.0 or absf(a.y-b.y)>.08:join=false
	if not child and (unit%4==0 or start>13.7):join=false
	if child and (a.kind==23 or b.kind==23 or start>17.):join=false
	var weight:=move_toward(a.joint_hold,1. if join else .0,dt*(2.62 if join else 4.12))
	weight=minf(weight,1.-smoothstep(.19,.62,along))
	if apart>1.17 or side<.51:weight=.0
	a.joint_hold=weight
	b.joint_hold=weight
	if weight<=.0:return
	var h:=maxf(a.eyes_high,b.eyes_high)/.921
	var level:=.006+maxf(a.y,b.y)+h*(.548 if child else .543)
	var center:=a.xz.lerp(b.xz,.5)+forward*(.112+.034*sin(4.5*local_seconds+unit))
	var target:=Vector3(center.x,level+.012*sin(6.7*local_seconds+unit),center.y)
	a.joint_target=target
	b.joint_target=target
	a.joint_forward=Vector3(forward.x,.0,forward.y)
	b.joint_forward=a.joint_forward

func shelter(a:Person,dt:float,close:bool)->void:
	if a.young or a.seat or a.role not in ["walk","family","couple","commute","camera","talk","play","wait"]:return
	var eligible:bool=a.partner_side==0 if a.moving else (not a.shelter and a.joint_order==0)
	if not eligible:return
	var target:=1. if models.wants_umbrella(a.kind,a.dye) else .0
	a.umbrella=target if a.first or not close else move_toward(a.umbrella,target,dt*(.76+.23*a.energy))
	if a.umbrella<=.0:
		a.umbrella_raise=.0
		return
	if a.role in ["family","couple"]:
		# The companion uses the outside shoulder. The adult shelters both.
		a.umbrella_side=-1.
	if a.job not in ["walk","idle","wait","talk","listen","nod","wave","point"]:
		a.job="walk" if a.pace>.16 else ("wait" if a.role=="wait" else "idle")
	var lift:=.0
	if close:
		for b:Person in visible_people:
			if a==b or b.young or a.xz.distance_squared_to(b.xz)>3.7:continue
			var difference:=a.eyes_high-b.eyes_high
			if b.umbrella>.25 and (difference>.03 or absf(difference)<=.03 and a.uid>b.uid):
				lift=maxf(lift,1.-smoothstep(1.05,1.92,a.xz.distance_to(b.xz)))
			elif b.umbrella<.01 and difference<-.08:
				lift=maxf(lift,1.-smoothstep(.73,1.18,a.xz.distance_to(b.xz)))
	a.umbrella_raise=move_toward(a.umbrella_raise,lift,dt*2.7)

func ring()->void:
	if level==0 or local_seconds-last_chime<.39:return
	last_chime=local_seconds
	bell=true

func address(key:Key)->bool:
	if level<=0 or player.outing.mode!="" or player.on_tower or player.town.wheel.embarked>=0:return false
	return social.address(key,self)

func _transport(cam:Vector3)->void:
	var outing=player.outing
	bicycle=outing.mode=="bike"
	road_user=bicycle or outing.mode=="car"
	road_origin=Town.v2(player.position) if road_user else Town.v2(cam)
	if road_user:
		var vehicle=outing.ride if bicycle else outing.drive
		road_direction=Vector2(-sin(vehicle.heading),-cos(vehicle.heading))
		road_speed=absf(vehicle.speed)
		if vehicle.speed<-.02:road_direction=-road_direction
	else:road_speed=.0

# Natural time and rain only change attendance when a person and their
# companion are behind the observer. The settings preview can update at once.
func reconsider(a:Person,partner:Person,point:Vector2)->bool:
	if not preview_schedule:
		if (a.xz-point).dot(view)>-4. or a.greet_left>.0 or a.speak_for>.0:return false
		if partner and ((partner.xz-point).dot(view)>-4. or partner.greet_left>.0 or partner.speak_for>.0):return false
	return true

func near_vehicle(a:Person)->bool:
	var drive=player.outing.drive
	if drive.parked and drive.parked_at.distance_squared_to(a.xz)<14.:return true
	return road_user and a.xz.distance_squared_to(road_origin)<(4. if bicycle else 14.)

func space_for(a:Person,partner:Person)->bool:
	if a.xz.distance_squared_to(road_origin)<5. or near_vehicle(a):return false
	for b in locals:
		if b!=a and b!=partner and not b.off and b.xz.distance_squared_to(a.xz)<3.24:return false
	for b in idlers:
		if b!=a and b!=partner and not b.off and b.xz.distance_squared_to(a.xz)<1.76:return false
	return true

func admit(a:Person,partner:Person,eligible:bool)->void:
	if a.off!=eligible:return
	if eligible and (not space_for(a,partner) or (partner and not space_for(partner,a))):return
	a.off=not eligible
	a.clear_attention()
	if partner:
		partner.off=a.off
		partner.clear_attention()
		if a is Resident and partner is Resident:
			a.joint_hold=.0
			partner.joint_hold=.0

func tick(dt:float,cam:Vector3,night:float) -> void:
	restore_ground()
	if level==0:
		preview_schedule=false
		if not disabled:
			models.root.hide()
			disabled=true
			reset()
		social.finish(self,cam,dt)
		return
	if disabled:
		models.root.show()
		disabled=false
	local_seconds+=dt
	var game=player.get_parent()
	hour=game.sky.hour
	keepers.cover=game.sky.climate.ground.y
	snow_contact.begin(cam,keepers.cover)
	# Match detail to projected height, including the player's right-click
	# zoom. Keep all contact and attendance distances in actual metres.
	var projection:=clampf(tan(deg_to_rad(player.cam.fov)*.5)/.674509,.397,1.)
	distance_scale=projection*projection
	_transport(cam)
	var point:=Vector2(cam.x,cam.z)
	check_behind=preview_schedule or local_seconds>=next_review
	if check_behind:
		view=Town.v2(-player.cam.global_basis.z)
		next_review=local_seconds+.93
	var here:=Vector2i((point/CELL).floor())
	if here!=cell:
		cell=here
		locals.assign(grid.get(cell,[]))
		idlers.clear()
		for i in range(-1,2):
			for j in range(-1,2):idlers.append_array(corners.get(cell+Vector2i(i,j),[]))
	var near:Array[Resident]=[]
	var high:=not road_user and cam.y-player.world.ground(cam.x,cam.z)>3.33
	var density:=Life.street_density(level,hour,night,models.winter)
	var hostile:=models.rain>.35 or models.winter>.62
	var owners:Array=[]
	visible_people.clear()
	nearby_idlers.clear()
	models.reset()
	# Only ordinary pedestrians are advanced in the outer ring. Details,
	# reactions and props belong to the people still in view.
	for a in locals:
		var dist:=point.distance_squared_to(a.xz)
		if dist>RANGE*RANGE:
			var partner:=a.lead if a.lead else a.mate
			# Both members of a pair cross the simulation boundary together.
			if not partner or partner.xz.distance_squared_to(point)>RANGE*RANGE:
				if dt>.0 and not a.lead:remote(a,dt)
				continue
		var returning:=a.remote_time>=.0 or not a.started or a.off or fresh
		a.remote_time=-1.
		# A walker returning to full simulation may still be resting after
		# turning at a distant endpoint. Never turn a second time on arrival.
		if a.turned_away:
			a.turned_away=false
			a.break_time=maxf(a.wait,a.break_time)
			a.wait=.0
		if not a.started or dist>6810.:
			var attendance:=routine.attendance(a,hour,models.rain,models.winter)
			a.off=a.priority>density*attendance
			if not a.started and not a.off:
				a.off=dist<4. or near_vehicle(a) or (a.mate!=null and (point.distance_squared_to(a.mate.xz)<4. or near_vehicle(a.mate)))
			if a.mate:
				a.mate.off=a.off
				a.mate.started=true
			if a.lead:a.off=a.lead.off
			a.started=true
		elif check_behind and not a.lead and reconsider(a,a.mate,point):
			var attendance:=routine.attendance(a,hour,models.rain,models.winter)
			admit(a,a.mate,a.priority<=density*attendance)
		if a.off:continue
		if returning and not a.lead and not rejoin(a,near):
			a.off=true
			if a.mate:a.mate.off=true
			continue
		near.append(a)
	for a in near:
		if dt>0.:routine.outing(a,self,dt,hostile,point.distance_squared_to(a.xz)<1369.)
		if a.xz.distance_squared_to(point)<441.:visible_people.append(a)
	buskers.tick(self,dt,point,night)
	feeding.tick(self,dt,point,night)
	stay(dt,point,density,night)
	crosswalks.tick(self,dt,point,density,night)
	fetch.tick(self,dt,point,density,night)
	preview_schedule=false
	transit.tick(self,dt,cam)
	for a in nearby_idlers:
		if not a.seat and not a.skate:
			a.dry_height=a.y
			a.y=visible_ground(a.xz)
	social.begin(self,dt,cam,night,bell)
	var sparse:=neighbours(near) if near.size()>19 else {}
	for a in near:
		if a.pace<=.0001 and a.role!="bike":a.phase=Figures.rest_phase(a.phase)
		a.previous_step=floori(2.*(a.phase-.081))
		var old_yaw:=a.look
		if dt>0.:advance(a,dt,road_origin,sparse.get(a.zone,near),high)
		if a.role=="bike":
			var angular:=wrapf(a.look-old_yaw,-PI,PI)/maxf(.002,dt)
			var speed:=a.pace*a.speed
			a.steer=move_toward(a.steer,clampf(atan2(angular*1.04,maxf(.87,speed)),-.36,.36),dt*1.4)
			a.lean=lerpf(a.lean,clampf(atan2(angular*speed,9.81),-.19,.19),1.-exp(-dt*5.72))
		a.y=visible_ground(a.xz)
		if models.rain>.01 or a.umbrella>.0:shelter(a,dt,point.distance_squared_to(a.xz)<441.)
	passers.tick(self,dt)
	# Both partners must have completed this frame's step before choosing
	# the shared hand position. Render only after the pair has agreed.
	for a in near:
		if a.mate:
			if point.distance_squared_to(a.xz)*distance_scale<784.:together(a,dt)
			else:
				a.joint_hold=.0
				a.mate.joint_hold=.0
	for a in near:
		var p:=a.xz
		var dist:=p.distance_squared_to(point)
		var detail:=Figures.level_at(dist*distance_scale)
		var y:=a.y
		var phase:=floori(2.*(a.phase-.081))
		if a.role!="bike" and phase>=0 and a.previous_step!=phase and dist<96.:
			if player.world.snowpack.marks.active:
				var fwd:=Vector2(sin(a.look),cos(a.look))
				var part:=a.phase-(.5 if phase==1 else 0.)
				var centre:=lerpf(Figures.CENTRE,Figures.RUN_CENTRE,a.run)
				var offset:=(models.stride(a.kind,a.run)*(centre-part)+.054)*a.size
				player.world.snowpack.marks.stamp(p+fwd*offset,fwd,1. if phase==0 else -1.,a.size,.913)
			if dist<41.:social.foot(a,dist)
		var slope:=.0
		if keepers.cover>.018 and dist*distance_scale>=484. and a.role!="bike":
			var support:=snow_contact.stance(p,y,a.facing,a.pace,a.size)
			y=support.x
			slope=support.y
		elif detail<Figures.FAR:
			var d:=.366*a.facing
			slope=clampf((visible_ground(p+d)-visible_ground(p-d))/.732,-.29,.29)
		var location:=Vector3(p.x,y+.006,p.y)
		var anim:Dictionary={}
		var who:=a.get_instance_id()
		if detail<Figures.FAR or a.role in ["stroller","leash","bike"] or a.run>.01 or a.umbrella>.0:
			anim=a.pose(dt,cam,Vector2.INF,.0,dist<70.)
			anim.dt=dt
			anim.speed=a.pace*a.speed
			if a.role=="bike":
				anim.steer=a.steer
				anim.lean=a.lean
			elif dist*distance_scale<484.:
				anim.ground=snow_contact
			else:anim.erase("ground")
		var yaw:=a.look+a.body_yaw
		if not anim.is_empty() and (a.lead or a.mate):
			if a.umbrella>.0:
				# The original carrier keeps the umbrella when the two turn
				# around and exchange the lead. Use both current ground levels.
				var guest:=a.mate if a.mate else a.lead
				var together_now:=a.mate.beside if a.mate else a.beside
				var middle:=p.lerp(guest.xz,.5)
				var top:=maxf(y+models.heights[a.kind]*a.size,guest.y+models.heights[guest.kind]*guest.size)
				var shared:=smoothstep(.86,.95,together_now)*(1.-smoothstep(.908,1.08,p.distance_to(guest.xz)))
				anim.umbrella_share=.0 if guest.off else shared
				anim.umbrella_target=Basis(Vector3.UP,-yaw)*(Vector3(middle.x,top+.006,middle.y)-location)/a.size
			anim.joint_hold=a.joint_hold
			if a.joint_hold>.0:
				var local:=Basis(Vector3.UP,-yaw)
				anim.joint_target=local*(a.joint_target-location)/a.size
				anim.joint_forward=local*a.joint_forward
		models.draw(location,yaw,a.phase,a.kind,a.dye,a.size,a.pace,slope,detail,false,who,anim)
		if a.role=="leash" and dist<85.*85.:
			owners.append({"who":who,"appearance":a.uid,"position":location,"yaw":yaw,"speed":a.speed*a.pace,"scale":a.size,"phase":a.phase,
				"sniff":a.break_time>.0 or a.wait>.0,"yielding":a.yielding>.0,"height":models.heights[a.kind]*a.size,
				"hand":models.leash_point(location,yaw,a.kind,a.size)})
	for a in nearby_idlers:
		var d:=a.xz.distance_squared_to(point)
		var style:Dictionary={}
		if models.rain>.01 or a.umbrella>.0:shelter(a,dt,d<441.)
		if d*distance_scale<1024. or a.skate or a.activity in ["angler","painter","vendor","customer","keeper","chess","fetch","guitarist","audience","feed"] or (a.ball and d<1600.) or a.umbrella>.0:
			var toward:=Vector2.INF
			var dy:=.0
			if a.other and a.pace<.27 and a.activity!="play" and a.other.pace<.27:
				toward=a.other.xz
				dy=a.other.y+a.other.eyes_high-.47*a.other.sit-(a.y+a.eyes_high-.47*a.sit)
			style=a.pose(dt,cam,toward,dy,d<70.)
			style.dt=dt
			if not a.seat and not a.skate and d*distance_scale<484.:
				style.ground=snow_contact
			else:style.erase("ground")
			if a.ball:a.ball.pose(a,style)
			if a.skate:a.skate.pose(a,style)
		if a.activity=="angler":anglers.draw(self,a,style,d,dt)
		elif a.activity=="painter":painters.draw(self,a,style,d,dt)
		elif a.activity=="keeper":keepers.draw(self,a,style,d,dt)
		elif a.activity=="chess":chess.draw(self,a,style,d,dt)
		elif a.activity=="fetch":fetch.pose(self,a,style)
		elif a.activity=="feed":feeding.pose(self,a,style)
		elif a.activity in ["audience","guitarist"]:buskers.pose(self,a,style)
		elif a.activity in ["vendor","customer"]:market.draw(self,a,style,d,dt)
		var seated:=a.seat and a.sit>.51
		var detail:=Figures.level_at(d*distance_scale)
		# The reflective bib is skinned to the actual winter coat.
		if a.activity in ["keeper","guitarist","feed"]:detail=mini(detail,Figures.MIDDLE)
		var level_y:=a.y
		var pitch:=.0
		if keepers.cover>.018 and d*distance_scale>=484. and not a.seat and not a.skate:
			var support:=snow_contact.stance(a.xz,level_y,a.physical_face(),a.pace,a.size)
			level_y=support.x
			pitch=support.y
		models.draw(Vector3(a.xz.x,level_y+(.0 if seated else .006),a.xz.y),a.look+a.body_yaw,a.phase,a.kind,a.dye,a.size,
			a.pace,pitch,detail,seated,a.get_instance_id(),style)
		if a.activity=="guitarist":buskers.guitar.draw(self,a,style,d*distance_scale)
		elif a.activity=="feed":feeding.draw(self,a,style,d*distance_scale)
	buskers.guitar.finish()
	anglers.finish()
	painters.finish()
	market.finish()
	chess.finish()
	transit.draw(self,dt,cam)
	if player.get_parent().get("cinema"):player.get_parent().cinema.audience(self)
	instances=near.size()
	models.show()
	keepers.finish()
	var sudden_sound:=bell or social.traffic.noise
	pets.tick(dt,cam,night,self,owners,sudden_sound)
	feeding.finish(self,dt,cam,sudden_sound)
	bell=false
	social.finish(self,cam,dt)

func check_site(a:Idler)->bool:
	# A photo hint can ask for this space before the first visit. Use
	# exactly the same placement and reservation as a normal arrival.
	if a.state==0:
		a.state=1 if roomy(a) and (a.other==null or roomy(a.other)) else -1
		if a.state>0:scenes.prepare(self,a)
		if a.other:
			if a.state>0 and a.other.state==0:scenes.prepare(self,a.other)
			a.other.state=a.state
	return a.state>0

func stay(dt:float,point:Vector2,density:float,night:float) -> void:
	var seats:=density*(1.-smoothstep(.05,.22,models.rain))*(1.-smoothstep(.12,.34,models.winter))*(1.-.7*models.cool)*(1.-night*.7)
	for a in idlers:
		if a.activity in ["cross","fetch","guitarist","audience","feed"]:continue
		if a.activity=="wait" and transit.owns(a):continue
		var dist:=point.distance_squared_to(a.anchor)
		if dist>RANGE*RANGE:
			a.off=true
			continue
		if not check_site(a):continue
		var trading:=a.activity in ["vendor","customer"]
		if trading:
			a.off=not market.present(self,a,density,night)
		elif dist>4200. or fresh or (check_behind and a.joint_order==0 and reconsider(a,a.other,point)):
			var rate:=density*routine.attendance(a,hour,models.rain,models.winter)
			if a.activity=="chess":
				rate=seats*smoothstep(7.,9.,hour)*(1.-smoothstep(19.25,21.5,hour))
				if not player.seat.is_empty():
					var occupied:=Vector2(player.seat.x,player.seat.z)
					if occupied.distance_squared_to(a.anchor)<.52 or occupied.distance_squared_to(a.other.anchor)<.52:rate=.0
			elif a.seat:rate=seats
			elif a.activity=="keeper":
				if keepers.cover>.108:rate*=1.24
			elif not a.shelter:rate*=1.-.71*smoothstep(.16,.77,models.rain)
			if a.shelter and models.rain>.1:rate+=.28
			if fresh or dist>4200.:
				a.off=a.priority>rate
				if fresh and not a.off:
					# A visitor can choose any point on the map, including the
					# position of a stationary local. Keep a little landing space.
					a.off=road_origin.distance_squared_to(a.xz)<.595 or near_vehicle(a)
					if a.other:a.off=a.off or road_origin.distance_squared_to(a.other.xz)<.595 or near_vehicle(a.other)
				if a.other:a.other.off=a.off
			else:admit(a,a.other,a.priority<=rate)
		if a.off:continue
		var watching:=dist<1600. or (distance_scale<.99 and dist*distance_scale<1024.)
		if trading:watching=dist<4096. or dist*distance_scale<2304.
		elif a.activity in ["painter","keeper"]:watching=dist<1600.
		if watching or (a.skate and dist<3600.):
			if a.pace<=.0001 and not a.skate and not a.seat and not a.ball:
				a.phase=Figures.rest_phase(a.phase)
			scenes.update(self,a,dt)
			if a.xz.distance_squared_to(point)<441.:visible_people.append(a)
		nearby_idlers.append(a)
	fresh=false

func reset() -> void:
	restore_ground()
	fresh=true
	bell=false
	social.reset()
	passers.reset()
	fetch.reset()
	chess.reset()
	buskers.reset()
	feeding.reset()
	pets.reset()
	anglers.reset()
	painters.reset()
	market.reset()
	keepers.reset()
	crosswalks.reset()
	transit.reset()
	for a in idlers:
		a.off=true
		a.clear_attention()
	for a in locals:
		a.started=false
		a.joint_hold=.0
		a.clear_attention()
	visible_people.clear()
	nearby_idlers.clear()
	cell=Vector2i(-200,-200)
