extends RefCounted
## Two real pavements plus the strip of zebra between them. The painted
## posts are decoration, so also test their footprint explicitly here.

static func road(p,q:Vector2)->bool:
	# The wider mask used by leisure scenes also includes tiny pedestrian
	# alleys (e.g. the 2.6 m Oilmen's Alley continuing across Kuibysheva).
	for row:Array in p.scenes.roads.get(Vector2i((q/p.scenes.BLOCK).floor()),[]):
		if row[2]<3.24:continue
		if Geometry2D.get_closest_point_to_segment(q,row[0],row[1]).distance_squared_to(q)<row[2]:return true
	return false

static func safe(p,spot,a,q:Vector2,h:float,asphalt:bool)->bool:
	if not p.passable(q,h):return false
	if asphalt:return true
	if not p.scenes.surfaces.paved(q) or road(p,q) or p.scenes.reserved(q,a):return false
	for post:Vector2 in spot.posts:
		if post.distance_squared_to(q)<.327:return false
	return true

# A guide represents one neighbour's itinerary. It can stop before the
# corner, or skip the other side of a street entirely. Use it for priority
# only. At a dead end seek a real paved exit before admitting a traveller.
const WIDTHS:=[2.91,2.214,2.545,3.314,1.836,3.874]
const T_JUNCTION:=Vector2(187.945,352.015)

static func direction(p,spot,side:float)->float:
	var best:=-1.
	var score:=-1
	var q:Vector2=spot.center+spot.across*side*(spot.width*.5+2.54)
	for sign_:float in [-1.,1.]:
		var points:=0
		for i in range(1,13):
			var x:Vector2=q+spot.axis*i*sign_
			if road(p,x):break
			if p.scenes.covers(p.scenes.paths,x):points+=1
		if points>score:
			score=points
			best=sign_
	if score>=4:return best
	for sign_:float in [-1.,1.]:
		var steps:=0
		for i in range(1,9):
			var x:Vector2=q+spot.across*side*i+spot.axis*sign_*.834
			if road(p,x):break
			if p.scenes.covers(p.scenes.paths,x):steps+=1
		if steps>=5:return 2.*sign_
	if side<0 and spot.center.distance_squared_to(T_JUNCTION)<.01:return -1.
	# Two crossings face the central island. Keep right of the turning
	# lane and stay on opposite edges from the other crossing's traffic.
	if side<0 and spot.center.distance_squared_to(Vector2(646.795,752.435))<.01:return 2.
	for sign_:float in [-1.,1.]:
		for width:float in WIDTHS:
			var start:Vector2=spot.center+spot.across*side*(spot.width*.5+width)
			if _clear_run(p,start,spot.axis*sign_):return sign_
		for dist:float in [.883,.479,.0]:
			var start:Vector2=q-spot.across*side*1.1+spot.axis*dist*sign_
			if _clear_run(p,start,spot.across*side):return 2.*sign_
	return .0

static func _clear_run(p,start:Vector2,along:Vector2)->bool:
	for i in 6:
		var q:=start+along*float(i)
		if not p.scenes.surfaces.paved(q) or road(p,q):return false
	return true

# Check the interior of every segment. A shortcut across the grass between
# two adjacent paths must not pass just because both endpoints are paved.
static func _append(p,spot,agent,path:Curve2D,q:Vector2,h:float)->bool:
	if path.point_count>0:
		var prev:=path.get_point_position(path.point_count-1)
		var lateral:=prev.direction_to(q).orthogonal()*.073
		var steps:=ceili(prev.distance_to(q)/.116)
		for j in range(1,steps+1):
			var test:=prev.lerp(q,float(j)/steps)
			if not p.scenes.surfaces.paved(test+lateral) or not p.scenes.surfaces.paved(test-lateral):return false
			if j<steps and (not p.scenes.surfaces.paved(test) or (j%3==0 and not safe(p,spot,agent.a,test,h,false))):return false
	if not safe(p,spot,agent.a,q,h,false):return false
	path.add_point(q)
	return true

static func alley(p,spot,agent,side:int)->Curve2D:
	var curb:Vector2=spot.curb(side,agent.lane)
	var best:Curve2D
	var length:=5.34
	for shift:float in [.883,.479,.0,-.479,-.883]:
		var at:Vector2=curb+spot.across*side*3.861
		if not p.scenes.surfaces.paved(at+spot.axis*(signf(spot.directions[side])*shift-agent.lane)):continue
		var path:=Curve2D.new()
		var h:float=p.height(curb)
		var dx:=signf(spot.directions[side])*shift-float(agent.lane)
		for i in 46:
			var q:Vector2=curb+spot.across*side*(.351*i)+spot.axis*dx*smoothstep(.0,8.,i)
			if not _append(p,spot,agent,path,q,h):break
			h=p.height(q)
			if i*.351>=agent.reach:break
		if path.point_count>1 and path.get_baked_length()>length:
			best=path
			length=path.get_baked_length()
			if length>=agent.reach*.74:break
	return best

# At the T behind the boulevard crossing the two walks run outwards.
# Round the end of the new landing and continue down one of the walks.
static func _turn(p,spot,agent,side:int,sign_:float)->Curve2D:
	var curb:Vector2=spot.curb(side,agent.lane)
	var normal:Vector2=spot.across*side
	var h:float=p.height(curb)
	var offset:float=spot.edge-spot.width*.5
	var length:float=(4.67 if sign_<.0 else 4.93)-sign_*agent.lane
	var path:=Curve2D.new()
	path.bake_interval=.28
	for i in 64:
		var u:=minf(1.,i*.2)
		var theta:=u*PI*.5
		var along:=1.037*(1.-cos(theta))+.361*maxi(0,i-5)
		var extra:=maxf(.0,along-length+1.)
		var arc:=minf(PI*.5,extra)
		var step:=minf(along,length-1.)+sin(arc)
		var out:=(2.54-offset)*sin(theta)+1.-cos(arc)+maxf(.0,extra-arc)
		var q:Vector2=curb+normal*out+spot.axis*step*sign_
		if not _append(p,spot,agent,path,q,h):break
		h=p.height(q)
		if along>=agent.reach:break
	return path if path.point_count>1 and path.get_baked_length()>6.2 else null

static func sidewalk(p,spot,agent,side:int,sign_:float)->Curve2D:
	if side<0 and spot.center.distance_squared_to(T_JUNCTION)<.01:
		return _turn(p,spot,agent,side,sign_)
	if absf(spot.directions[side])>1.5:return alley(p,spot,agent,side)
	var curb:Vector2=spot.curb(side,agent.lane)
	var best:Curve2D
	var length:=5.34
	for width:float in WIDTHS:
		var bend:float=spot.width*.5+width-spot.edge
		if bend<.54:continue
		# Reject a disconnected strip with two cheap bit lookups before
		# sampling the whole curve against every wall, trunk and post.
		var turn:Vector2=curb+spot.across*(side*bend)+spot.axis*(sign_*1.037)
		if not p.scenes.surfaces.paved(turn) or not p.scenes.surfaces.paved(turn+spot.axis*(sign_*1.805)):continue
		var candidate:=Curve2D.new()
		candidate.bake_interval=.28
		var h:float=p.height(curb)
		for i in 50:
			var theta:=minf(1.,i*.2)*PI*.5
			var x:=1.037*(1.-cos(theta))+.361*maxi(0,i-5)
			var q:Vector2=curb+spot.across*(side*bend*sin(theta))+spot.axis*(sign_*x)
			if not _append(p,spot,agent,candidate,q,h):break
			h=p.height(q)
			if x>=agent.reach:break
		if candidate.point_count>1 and candidate.get_baked_length()>length:
			best=candidate
			length=candidate.get_baked_length()
			if length>agent.reach*.74:break
	return best

static func lane_clear(p,spot,agent)->bool:
	var n:Vector2=spot.across
	var c:Vector2=spot.center+spot.axis*agent.lane
	var steps:=ceili(spot.edge*2./.262)
	var h:float=p.height(c-n*spot.edge)
	for i in steps+1:
		var along:=lerpf(-spot.edge,spot.edge,float(i)/steps)
		var q:=c+n*along
		if not safe(p,spot,agent.a,q,h,absf(along)<spot.width*.5+.116):return false
		h=p.height(q)
	return true

static func link_paths(p,spot,agent,preferred:float,first)->bool:
	# Outgoing feet stay on the same side of each zebra on the return
	# journey. Two opposite walkers never have to exchange lanes.
	var lanes:Array=[preferred*.554,preferred*.92]
	if first==null:lanes.append_array([-preferred*.555,.0])
	if spot.shift!=.0:
		if first:return false
		lanes=[spot.shift]
	for lane:float in lanes:
		if first and absf(first.lane-lane)<.984:continue
		agent.lane=lane
		if not lane_clear(p,spot,agent):continue
		var paths:={}
		for side:int in [-1,1]:
			var sign_:=signf(lane) if absf(lane)>.1 else signf(spot.directions[side])
			var path:=sidewalk(p,spot,agent,side,sign_)
			if path==null and not first and spot.directions[side]==-sign_:path=sidewalk(p,spot,agent,side,-sign_)
			if not path:break
			if first:
				var peer:Curve2D=first.paths[side]
				var conflict:=false
				for i in path.point_count:
					var q:=path.get_point_position(i)
					if peer.get_closest_point(q).distance_squared_to(q)<.955:
						conflict=true
						break
				if conflict:break
			paths[side]=path
		if paths.size()==2:
			agent.paths=paths
			return true
	return false
