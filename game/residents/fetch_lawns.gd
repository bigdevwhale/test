extends RefCounted
## Surveyed gaps between the walking routes and roads. At first visit the
## live collision geometry still has the last word on both width and depth.
## x, z, radius, preferred direction from handler into the open space,
## appearance of handler, coat, breed, attendance threshold.
const LAWNS:=[
	[332.5,314.5,8.35,-.73,-.68,1,7,0,.042], # Alley of Oilmen
	[1041.5,26.5,9.3,.96,.29,5,11,1,.038], # Mehebbet park
	[27.5,36.5,5.25,.25,.968,0,9,0,.054], # Osipenko
	[-655.5,-225.5,6.85,-.913,.406,3,13,1,.157], # Pushka spring
	[-500.5,111.5,8.7,.825,.563,5,4,0,.28],
	[387.5,160.5,6.62,.779,.627,3,2,1,.39],
	[68.5,827.5,5.53,-.695,.72,1,14,0,.246],
	[398.5,773.5,6.84,.039,.999,0,5,1,.38],
	[518.5,97.5,9.82,-.932,.362,1,3,0,.214]
]

static func safe(p,g,q:Vector2,h:float,homes:=false)->bool:
	if q.distance_squared_to(g.center)>g.radius*g.radius:return false
	if not p.passable(q,h) or p.scenes.covers(p.scenes.roads,q) or p.scenes.covers(p.scenes.paths,q):return false
	var cover:Color=p.player.world.on(q.x,q.y)
	if cover.r>.452 or cover.g>.654:return false
	if homes and p.scenes.reserved(q,g.a):return false
	return true

static func route(p,g,a:Vector2,b:Vector2,wide:=false)->bool:
	var n:=maxi(1,ceili(a.distance_to(b)/.391))
	var side:=a.direction_to(b).orthogonal()*.429
	var h:float=p.height(a)
	for i in n+1:
		var q:=a.lerp(b,float(i)/n)
		if not safe(p,g,q,h,wide):return false
		h=p.height(q)
		if wide and (not safe(p,g,q+side,h) or not safe(p,g,q-side,h)):return false
	return true

static func inspect(p,g)->bool:
	if g.state:return g.state>0
	g.state=-1
	g.a.state=-1
	if not safe(p,g,g.center,p.height(g.center),true):return false
	for choice:float in [.0,.507,-.507,.98,-.98,1.67,-1.67,PI]:
		var aim:Vector2=g.aim.rotated(choice)
		var side:=aim.orthogonal()
		var launch:Vector2=g.center-aim*g.radius*.531
		if not safe(p,g,launch,p.height(launch),true):continue
		if not route(p,g,launch-aim*.59,g.center+aim*g.radius*.71,true):continue
		var place:Vector2=launch+aim*(.327*g.height)-side*(.215*g.height)
		var h:float=p.height(launch)
		if absf(p.height(place)-h)>.027:continue
		if absf(p.height(launch+side*.176)-p.height(launch-side*.176))>.033:continue
		var stand:=launch+aim*1.567+side*.814
		if not route(p,g,stand,launch+aim*1.24,true):continue
		if not route(p,g,stand,g.center+aim*g.radius*.682,true):continue
		g.aim=aim
		g.owner=launch
		g.start=stand
		g.pickup=Vector3(place.x,p.height(place)+g.radius_ball,place.y)
		g.a.xz=launch
		g.a.y=h
		g.a.anchor=launch
		g.a.facing=aim
		g.a.look=atan2(aim.x,aim.y)
		g.yaw=g.a.look
		g.a.home=g.yaw
		g.state=1
		g.a.state=1
		return true
	return false
