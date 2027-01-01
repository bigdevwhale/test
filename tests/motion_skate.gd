extends SceneTree
## Standalone validation on the actual triangulated skate bowl.
const Figures=preload("res://game/citizens.gd")
const Skating=preload("res://game/residents/skating.gd")
const Person=preload("res://game/residents/person.gd")
class Study extends Figures:
	var trucks:Array[Transform3D]=[]
	func add(j:int,m:Transform3D,data:Color,who:int)->void:
		if j==motion.props.skate_wheels:trucks.append(m)
		super.add(j,m,data,who)

var models:=Study.new()
var failures:=0
var max_twist:=.0
var max_tyre:=.0
var min_gap:=INF

class Actor extends Person:
	var skate
	var anchor:=Vector2.ZERO
	var entrance:=Vector2.ZERO
	var home:=.0

class Bowl:
	var cols:=0
	var rows:=0
	var step:=.0
	var vertices:=PackedVector3Array()
	var bars:=[
		[Vector2(-4.561,3.502),Vector2(-1.892,3.367),.57],
		[Vector2(-5.788,-.562),Vector2(-2.885,-2.019),.368],
		[Vector2(-6.776,-5.789),Vector2(-3.331,-5.792),.368],
		[Vector2(7.094,1.841),Vector2(9.978,1.812),.368]]
	var inverse:=Transform3D(Basis(Vector3.UP,-1.42),Vector3(-588.44,3.81,101.995)).inverse()
	func _init()->void:
		var file:=FileAccess.open("res://data/streetpark.bin",FileAccess.READ)
		cols=file.get_32()
		rows=file.get_32()
		step=file.get_float()
		file.get_32()
		vertices=file.get_buffer(cols*rows*12).to_vector3_array()
	func surface(x:float,z:float)->float:
		var q:Vector3=(inverse*Vector3(x,.0,z)-vertices[0])/step
		var i:=floori(q.x)
		var j:=floori(q.z)
		if i<0 or j<0 or i>=cols-1 or j>=rows-1:return -INF
		var u:=q.x-i
		var v:=q.z-j
		var nw:=i+j*cols
		var se:=nw+cols+1
		var mid:=nw+1 if u>v else nw+cols
		var h:float=(1.-maxf(u,v))*vertices[nw].y+minf(u,v)*vertices[se].y+absf(u-v)*vertices[mid].y
		return 3.81+h if h>.0 else -INF

	func clear(q:Vector2)->bool:
		var point:=inverse*Vector3(q.x,0.,q.y)
		var pos:=Vector2(point.x,point.z)
		for bar in bars:
			var closest:=Geometry2D.get_closest_point_to_segment(pos,bar[0],bar[1])
			if pos.distance_to(closest)<bar[2]:
				print("Board route too close to rail at ",pos," nearest ",closest)
				return false
		return true

class Ground:
	var skate:=Bowl.new()
	func surface(x:float,z:float,_h:float)->String:
		return "stone" if x>-590. or is_finite(skate.surface(x,z)) else "grass"

class Area:
	var fields:={}
	var roads:={}
	var paths:={}
	func covers(_area:Dictionary,_q:Vector2)->bool:return false
	func reserved(_q:Vector2,_a)->bool:return false
	func _cell(q:Vector2)->Vector2i:return Vector2i((q/5.).floor())

class Session:
	var scenes:=Area.new()
	var player:={"town":Ground.new()}
	var road_user:=false
	var road_origin:=Vector2.ZERO
	var visible_people:=[]
	var riders:=[]
	var models:Figures
	func _init(fig:Figures)->void:
		models=fig
	func height(q:Vector2)->float:
		var h:float=player.town.skate.surface(q.x,q.y)
		return h if is_finite(h) else .0
	func passable(q:Vector2,ref_y:float)->bool:
		return absf(height(q)-ref_y)<.19 and player.town.skate.clear(q)
	func neighbour(pos:Vector2,heading:Vector2,role:String,kind:int,dye:int,priority:float)->Actor:
		var a:=Actor.new()
		a.xz=pos
		a.anchor=pos
		a.facing=heading
		a.kind=kind
		a.dye=dye
		a.priority=priority
		a.identify(605+riders.size(),role,models,.58)
		riders.append(a)
		return a

func _initialize()->void:
	call_deferred("test")

func check(ok:bool,reason:String)->void:
	if ok:return
	if failures<6:push_error(reason)
	failures+=1

func channel(p:Session,a:Actor,dt:float)->void:
	var route:Skating.Route=a.skate
	if not route.check(p,a):
		push_error("Route %d rejected"%route.site)
		failures+=1
		return
	var before:=a.xz
	var parked:=false
	var pointing:=false
	var met:=false
	var closest:=INF
	var roll:=.0
	for i in ceili(47./dt):
		var time:=i*dt
		if i==floori(7./dt):a.react("point",3.1,a.xz+a.facing*5.+a.facing.orthogonal()*1.94,3.1)
		if i==floori(23./dt):p.road_origin=route.at(route.path+3.46)
		if i==floori(29./dt):p.road_origin=Vector2.ZERO
		a.consider(dt)
		route.update(p,a,dt)
		if time>8.6 and time<9.5 and route.speed<.013 and route.frame==76.:parked=true
		if time>23.1 and time<29.:
			closest=minf(closest,p.road_origin.distance_to(a.xz))
			if route.speed<.013 and route.frame==76.:met=true
		max_twist=maxf(max_twist,route.wheel_error)
		roll=maxf(roll,absf(route.bank))
		var delta:=a.xz.distance_to(before)
		check(delta<dt*4.2+.004,"Rider teleported")
		before=a.xz
		if i%13!=0:continue
		models.reset()
		models.trucks.clear()
		var anim:=a.pose(dt,Vector3(26.,2.,.0),Vector2.INF,.0,true)
		route.pose(a,anim)
		models.draw(Vector3(a.xz.x,a.y+.006,a.xz.y),a.look,.0,a.kind,a.dye,a.size,.0,.0,1,false,a.uid,anim)
		models.show()
		if parked and time<9.5 and models.motion.arm_mask>0:pointing=true
		if route.state!=Skating.Route.JUMP:
			for truck in models.trucks:
				for side:int in [-1,1]:
					var wheel:=truck*Vector3(Figures.Motion.Props.Skate.WIDTH*side,.0,.0)
					var axis:=Basis(Vector3.UP,a.look)*route.board.y
					var patch:=wheel-axis*Figures.Motion.Props.Skate.RADIUS*route.size
					var actual:=p.height(Vector2(patch.x,patch.z))
					max_tyre=maxf(max_tyre,absf(actual-patch.y))
		check(models.counts[models.motion.props.deck]==1 and models.counts[models.motion.props.skate_wheels]==2,"Lost board")
		check(absf(route.board.determinant()-1.)<.0002,"Board lost orthogonality")
	print("Skate site ",route.site," length %.2f m, travel %.1f m, pushes %d, ollies %d, stops %d, closest %.2f m, roll %.3f"%[route.length,a.distance,route.pushes,route.hops,route.stops,closest,roll])
	min_gap=minf(min_gap,closest)
	check(closest>.687 and parked and met and pointing,"Rider missed a player or speech")
	check(route.pushes>2 and route.stops>=2 and a.distance>42. and roll>.08,"Inactive rider")
	if route.site==0:check(route.hops>0,"No jump on long flat")

func test()->void:
	var stage:=Node3D.new()
	root.add_child(stage)
	models.build(stage)
	var p:=Session.new(models)
	Skating.invite(p)
	check(p.riders.size()==Skating.SITES.size(),"Missing SKT1")
	for rider in p.riders:
		if rider.skate.site>1:continue
		channel(p,rider,1./60. if rider.skate.site==0 else 1./27.)
	check(max_twist<.016 and max_tyre<.016,"Truck left ground")
	print("Maximum tyre distance from rendered triangle %.2f mm"%(1000.*max_tyre))
	print("Skating failure count ",failures," minimum player gap %.2f m, maximum wheel plane residual %.1f mm"%[min_gap,1000.*max_twist])
	quit(0 if failures==0 else 1)
