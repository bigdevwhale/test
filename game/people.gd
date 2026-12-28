extends RefCounted
## Local crowd on pavements and dedicated footways. Each path is sampled in
## metres. The distance walked advances the skinned mesh animation as well.
const Figures=preload("res://game/citizens.gd")
const RANGE:=137.
const MAX_SPEED:=1.52
const CELL:=144.
## Share of walkers with a companion, of paths with two people talking at the
## edge, and of benches in use. Zero switches a group off.
const PAIRS:=.17
const TALKS:=.30
const SITTERS:=.13
class Walk:
	var curve:=Curve2D.new()
	var length:=0.
	var double:=false
	var street:=false
	func at(s:float) -> Vector2:
		return curve.sample_baked(clampf(s,0.,length))
	func heading(s:float) -> Vector2:
		return at(s-.83).direction_to(at(s+.83))
	func point(s:float,lane:=.0) -> Vector2:
		if absf(lane)<.001:return at(s)
		return at(s)-heading(s).orthogonal()*lane

class Resident:
	var jam:=false  # somebody stands right ahead
	var held:=0.  # seconds held up by that
	var path:Walk
	var base:=0.
	var limit:=0.
	var s:=0.
	var speed:=1.245
	var going:=1.
	var phase:=.0
	var wait:=.0
	var turning:=.0
	var pace:=1.
	var look:=.0
	var kind:=0
	var dye:=0
	var size:=1.
	var priority:=0.
	var xz:=Vector2.ZERO
	var facing:=Vector2.RIGHT
	var lane:=0.
	var target:=0.
	var backup:=0.
	var off:=false
	var started:=false
	## Companion: follows `lead` beside it, or behind where the path is narrow.
	var lead:Resident
	var mate:Resident
	var beside:=0.

class Idler:
	## Somebody who stays in one place: two people talking, or one on a bench.
	var xz:=Vector2.ZERO
	var look:=0.
	var kind:=0
	var dye:=0
	var size:=1.
	var priority:=0.
	var seat:=false
	var path:Walk
	var other:Idler
	var y:=0.
	## 0 not examined yet, 1 there is room, -1 there is not.
	var state:=0
	var off:=true

var walks:Array[Walk]=[]
var grid:Dictionary={}
var locals:Array[Resident]=[]
var corners:Dictionary={}
var idlers:Array[Idler]=[]
var cell:=Vector2i(-200,-200)
var models:Figures
var player:Walker
var level:=1
var count:=0
var instances:=0
var disabled:=false
var fresh:=true

func build(walker:Walker,figures:Figures) -> void:
	player=walker
	models=figures
	var routes:Array=JSON.parse_string(FileAccess.get_file_as_string("res://data/footways.json"))
	var rng:=RandomNumberGenerator.new()
	rng.seed=605194
	for row in routes:
		var path:=Walk.new()
		path.curve.bake_interval=.365
		for p in row.p:path.curve.add_point(Vector2(p[0],p[1]))
		path.length=path.curve.get_baked_length()
		path.double=row.side
		path.street=row.street
		walks.append(path)
		spawn(path,rng)
		if path.double and path.length>34. and rng.randf()<TALKS:meet(path,rng)
	# Only the ordinary benches: their seat height is known. The named spots
	# stay free for the player.
	for b in walker.town.d.benches:
		if not b.get("custom",false) and rng.randf()<SITTERS:rest(b,rng)
	print("Residents ",count," on ",walks.size()," paths")

func spawn(path:Walk,rng:RandomNumberGenerator) -> void:
	var spacing:=97. if path.street else 31.
	var n:=maxi(1,roundi(path.length/spacing))
	if not path.double:n=maxi(1,roundi(path.length/(136. if path.street else 73.)))
	var offset:=rng.randf()
	var speed:=rng.randf_range(1.11,1.42)
	for i in n:
		var a:=Resident.new()
		a.path=path
		a.kind=adult(rng)
		a.dye=rng.randi_range(0,15)
		a.size=rng.randf_range(.932,1.065)
		a.speed=minf(MAX_SPEED,speed*rng.randf_range(.956,1.058))
		a.phase=rng.randf()
		a.priority=fposmod(offset+i*.618034,1.)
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
		a.xz=path.point(a.s,a.lane)
		a.facing=path.heading(a.s)*a.going
		a.look=atan2(a.facing.x,a.facing.y)
		count+=1
		if path.double and path.length>16. and rng.randf()<PAIRS:
			var b:=Resident.new()
			b.path=path
			b.lead=a
			a.mate=b
			b.kind=child(rng) if rng.randf()<.45 else adult(rng)
			# A child does not outrun the adult, friends agree on a pace.
			if b.kind>=models.variants-Figures.CHILDREN:a.speed=minf(a.speed,1.16)
			b.dye=(a.dye+rng.randi_range(1,15))%16
			b.size=rng.randf_range(.95,1.04)
			b.speed=a.speed
			b.phase=rng.randf()
			b.priority=a.priority
			b.going=a.going
			b.limit=path.length
			b.s=clampf(a.s-a.going*1.15,0.,path.length)
			b.lane=a.lane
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
	corners.get_or_add(Vector2i((a.xz/CELL).floor()),[]).append(a)

func meet(path:Walk,rng:RandomNumberGenerator) -> void:
	## Two people talk on the verge, clear of both lanes.
	var s:=path.length*rng.randf_range(.2,.8)
	var side:=1. if rng.randf()<.5 else -1.
	var pair:Array[Idler]=[]
	var priority:=rng.randf()
	for i in 2:
		var a:=Idler.new()
		a.path=path
		a.xz=path.point(s+(i*2-1)*.52,side*1.70)
		a.kind=adult(rng)
		a.dye=rng.randi_range(0,15)
		a.size=rng.randf_range(.95,1.05)
		a.priority=priority
		pair.append(a)
	if pair[0].kind==pair[1].kind:pair[1].kind=(pair[1].kind+3)%maxi(1,models.variants-Figures.CHILDREN)
	for i in 2:
		var d:=pair[i].xz.direction_to(pair[1-i].xz).rotated((.22 if i==0 else -.22)*side)
		pair[i].look=atan2(d.x,d.y)
		pair[i].other=pair[1-i]
		settle(pair[i])

func rest(b:Dictionary,rng:RandomNumberGenerator) -> void:
	var a:=Idler.new()
	a.seat=true
	a.state=1
	var side:=Vector2(b.dz,-b.dx)*(.47 if rng.randf()<.5 else -.47)
	a.xz=Vector2(b.x,b.z)+side
	a.look=atan2(b.dx,b.dz)
	a.y=b.y
	a.kind=adult(rng)
	a.dye=rng.randi_range(0,15)
	a.priority=rng.randf()
	settle(a)

func roomy(a:Idler) -> bool:
	## Checked once, when the player first comes near.
	var y:=height(a.xz)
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

func accompany(a:Resident,dt:float,nearby:Array[Resident]) -> void:
	## The companion keeps to the outer side of the leader and falls in behind
	## where there is no room. At the end of a path they change roles, see turn.
	var lead:=a.lead
	var path:=a.path
	var gap:=(lead.s-a.s)*a.going
	if lead.wait>0. or lead.turning>0.:
		a.pace=move_toward(a.pace,0.,dt*3.5)
		var toward:=(lead.xz-a.xz).normalized() if lead.xz!=a.xz else a.facing
		a.look=lerp_angle(a.look,atan2(toward.x,toward.y),minf(1.,dt*2.))
		return
	var room:=true
	for k in [0.,1.1,2.4]:
		var ahead:=clampf(a.s+a.going*k,0.,path.length)
		var q:=path.point(ahead,a.going*1.10)
		if not passable(q,height(path.at(ahead))):
			room=false
			break
	if room:
		for b in nearby:
			if b==a or b==lead or b==lead.mate:continue
			if b.xz.distance_squared_to(path.point(a.s+a.going*1.2,a.going*1.10))<2.9:
				room=false
				break
		for b in idlers:
			if b.off or b.seat:continue
			if b.xz.distance_squared_to(path.point(a.s+a.going*1.2,a.going*1.10))<4.4:
				room=false
				break
	a.beside=move_toward(a.beside,1. if room and lead.pace>.55 else 0.,dt*.42)
	# Around the leader on an ellipse, never through it.
	var turn:=smoothstep(0.,1.,a.beside)*PI*.5
	var back:=1.12*cos(turn)+.03
	var side:=.70*sin(turn)
	var ahead:=(gap-back)
	var most:=minf(MAX_SPEED*1.12,lead.speed*1.22)*dt
	var step:=clampf(ahead,0.,most)
	var lane:=move_toward(a.lane,lead.lane+a.going*side,dt*.80)
	var next:=clampf(a.s+step*a.going,0.,path.length)
	var p:=path.point(next,lane)
	if not passable(p,height(a.xz)):
		lane=move_toward(a.lane,.397*a.going,dt*1.05)
		p=path.point(next,lane)
		a.beside=maxf(0.,a.beside-dt)
	for b in nearby:
		if b==a:continue
		var d:=b.xz.distance_squared_to(p)
		if d<.64*.64 and d<b.xz.distance_squared_to(a.xz):
			a.pace=move_toward(a.pace,0.,dt*3.5)
			return
	var moved:=a.xz.distance_to(p)
	a.pace=move_toward(a.pace,clampf(moved/maxf(dt*lead.speed,.0001),0.,1.),dt*3.48)
	a.phase=fposmod(a.phase+moved/(models.stride(a.kind)*a.size),1.)
	a.s=next
	a.lane=lane
	a.xz=p
	a.facing=path.heading(next)*a.going
	a.look=lerp_angle(a.look,atan2(a.facing.x,a.facing.y),minf(1.,dt*6.96))

func turn(a:Resident) -> void:
	## Nobody squeezes past the other: whoever walked behind now leads.
	var b:=a.mate
	b.going=a.going
	b.turning=a.turning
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

func height(p:Vector2) -> float:
	var y:=player.world.ground(p.x,p.y)
	return y+player.town.lift(p.x,p.y,y+.258)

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
	# Pick a side early. If movement is restricted, let the player go by.
	if not high and front>-.42 and front<2.96 and absf(side)<1.07:
		if absf(a.backup)<.01:a.backup=-1. if side>.0 else 1.
		target=a.backup*minf(1.05,maxf(.0,1.01-absf(side)+absf(a.target)))*(1.-smoothstep(1.26,2.95,front))
		if absf(side)<.754:pace=smoothstep(.81,1.43,front)
	else:
		a.backup=0.
	for b in nearby:
		if b==a or b==a.lead or b==a.mate:continue
		diff=b.xz-a.xz
		if diff.length_squared()>6.25:continue
		front=a.facing.dot(diff)
		side=to_right.dot(diff)
		var heading:=a.facing.dot(b.facing)
		# Two intersecting pavements. Yield before entering the other
		# person's lane, including while that person is waiting to turn.
		if absf(heading)<.75 and front>.0:
			var relative:=a.facing*a.speed-b.facing*b.speed*b.pace
			var when:=clampf(relative.dot(diff)/maxf(relative.length_squared(),.108),.0,1.69)
			if (diff-relative*when).length()<.97 and (a.priority>b.priority or b.pace<.27):
				pace=minf(pace,smoothstep(1.09,1.88,front))
		if front<-.08 or absf(side)>.84:continue
		if heading<-.39:
			# Somebody who has just turned round may stand right in the way.
			# Slow down until one of the two has stepped aside.
			if absf(side)<.66 and a.held<3.:
				a.jam=true
				pace=minf(pace,smoothstep(.64,1.28,front))
			if side>-.738 and absf(target)<.08:target=(.466 if side<.25 else -.466)*(1.-smoothstep(.85,2.45,front))
		elif b.priority<a.priority or heading>.6:
			pace=minf(pace,smoothstep(.881,1.51,front))
	if absf(target)>.001:a.target=target
	return pace

func advance(a:Resident,dt:float,pos:Vector2,nearby:Array[Resident],high:bool) -> void:
	if a.lead:
		accompany(a,dt,nearby)
		return
	var pace:=1.
	var end:=a.limit if a.going>.0 else a.base
	var remaining:=absf(end-a.s)
	a.target=move_toward(a.target,0.,dt*.49)
	if a.wait>.0:
		a.wait-=dt
		pace=0.
		if a.wait<=0.:
			a.going*=-1.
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
			# Together they stop for anybody who is in the way of either.
			var keep:=a.mate.target
			pace=minf(pace,avoid(a.mate,pos,nearby,high))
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
		pace=minf(pace,clampf(sqrt(remaining*1.65),.058,1.))
	a.pace=move_toward(a.pace,pace,dt*3.48)
	var step:=minf(dt*a.speed*a.pace,remaining)
	if a.wait>.0 or a.turning>.0:step=0.
	var next:=a.s+step*a.going
	var desired:=(.397*a.going if a.path.double else .0)+a.target*a.going
	var lane:=move_toward(a.lane,desired,dt*.697*(maxf(a.pace,.55) if a.jam and a.turning<=0. and a.wait<=0. else a.pace))
	var p:=a.path.point(next,lane)
	if absf(a.target)>.001 or absf(lane)>.406 or (not a.path.double and absf(lane)>.001):
		if not passable(p,height(a.xz)):
			lane=move_toward(a.lane,.397*a.going if a.path.double else .0,dt*1.05)
			p=a.path.point(next,lane)
			if not passable(p,height(a.xz)):
				lane=move_toward(a.lane,.0,dt*1.03)
				next=a.s
				p=a.path.point(next,lane)
	a.lane=lane
	a.s=next
	a.phase=fposmod(a.phase+a.xz.distance_to(p)/(models.stride(a.kind)*a.size),1.)
	a.xz=p
	if a.wait<=.0 and a.turning<=.0:
		a.facing=a.path.heading(a.s)*a.going
		var yaw:=atan2(a.facing.x,a.facing.y)
		a.look=lerp_angle(a.look,yaw,minf(1.,dt*6.96))
		if absf(next-end)<.003:
			a.wait=1.93+2.36*a.priority
			a.s=end

func tick(dt:float,cam:Vector3,night:float) -> void:
	if level==0:
		if not disabled:
			models.root.hide()
			disabled=true
		return
	if disabled:
		models.root.show()
		disabled=false
	var point:=Vector2(cam.x,cam.z)
	var here:=Vector2i((point/CELL).floor())
	if here!=cell:
		cell=here
		locals.assign(grid.get(cell,[]))
		idlers.clear()
		for i in range(-1,2):
			for j in range(-1,2):idlers.append_array(corners.get(cell+Vector2i(i,j),[]))
	var near:Array[Resident]=[]
	var high:=cam.y-player.world.ground(cam.x,cam.z)>3.33
	var density:=(1. if level==2 else .604)*(1.-night*.78)
	models.reset()
	for a in locals:
		var dist:=point.distance_squared_to(a.xz)
		if dist>RANGE*RANGE:
			if dt>0.:advance(a,dt,point,[],true)
			continue
		if not a.started or dist>6810.:
			a.off=a.lead.off if a.lead else a.priority>density or (not a.started and dist<6.25)
			a.started=true
		if a.off:continue
		near.append(a)
	for a in near:
		var step_phase:=floori(2.*(a.phase-.081))
		if dt>0.:advance(a,dt,point,near,high)
		var p:=a.xz
		var detail:=Figures.level_at(p.distance_squared_to(point))
		var y:=height(p)
		var phase:=floori(2.*(a.phase-.081))
		if phase>=0 and step_phase!=phase and p.distance_squared_to(point)<96. and player.world.snowpack.marks.active:
			# Record full sole contact 8.1% into each gait. The foot stays
			# planted until toe-off, even while the body continues forward.
			var fwd:=Vector2(sin(a.look),cos(a.look))
			var part:=a.phase-(.5 if phase==1 else 0.)
			var offset:=(models.stride(a.kind)*(Figures.CENTRE-part)+.054)*a.size
			player.world.snowpack.marks.stamp(p+fwd*offset,fwd,1. if phase==0 else -1.,a.size,.913)
		var slope:=.0
		if detail<Figures.FAR:
			var d:=.366*a.facing
			slope=clampf((height(p+d)-height(p-d))/.732,-.29,.29)
		models.draw(Vector3(p.x,y+.006,p.y),a.look,a.phase,a.kind,a.dye,a.size,a.pace,slope,detail,false,a.get_instance_id())
	stay(point,density,night)
	instances=near.size()
	models.show()

func stay(point:Vector2,density:float,night:float) -> void:
	## Nobody sits in rain or snow, few at night. Changes happen out of sight.
	var weather:=1.-smoothstep(.05,.22,models.rain)
	var seats:=density*weather*(1.-smoothstep(.12,.34,models.winter))*(1.-.7*models.cool)*(1.-night*.7)
	var talk:=density*(1.-.8*smoothstep(.1,.5,models.rain))*(1.-night*.6)
	for a in idlers:
		var dist:=point.distance_squared_to(a.xz)
		if dist>RANGE*RANGE:
			a.off=true
			continue
		if a.state==0:
			a.state=1 if roomy(a) and (a.other==null or roomy(a.other)) else -1
			if a.other:
				if a.state>0 and a.other.state==0:a.other.y=height(a.other.xz)
				a.other.state=a.state
		if a.state<0:continue
		if dist>4200. or not a.off or fresh:
			a.off=a.priority>(seats if a.seat else talk) and (dist>1600. or fresh or models.rain>.3)
		if a.off:continue
		models.draw(Vector3(a.xz.x,a.y+(0. if a.seat else .006),a.xz.y),a.look,0.,a.kind,a.dye,a.size,.0,.0,Figures.level_at(dist),a.seat,a.get_instance_id())
	fresh=false

func reset() -> void:
	fresh=true
	for a in idlers:a.off=true
	for a in locals:a.started=false
	cell=Vector2i(-200,-200)
