extends "res://tests/drive.gd"
## --headless --script res://tests/drive_shore.gd
## Reproduce the join between paving and asphalt above the western stairs of
## the Lower Pond. Exercise the real controller on the shipped height field.
const Vehicles=preload("res://game/vehicles.gd")
const POINT:=Vector2(682.64,-93.08)
const YAW:=1.043-PI

func start(p:Vector2,a:float,group:int)->bool:
	drive.dimensions(group)
	drive.heading=a
	drive.settle()
	drive.residual=Vector2.ZERO
	drive.blocked=false
	drive.impact=.0
	drive.contact.reset()
	drive.rpm=836.
	drive.sample_at=p
	drive.travelled=.0
	var y:=Access.ground(w,p,w.world.ground(p.x,p.y))
	if not drive.road.terrain(w,p,Access.forward(a),y,true):return false
	drive.pitch=drive.road.pitch
	drive.camber=drive.road.camber
	w.position=Vector3(p.x,drive.road.elevation,p.y)
	w.eye=w.position.y
	w.vel=Vector2.ZERO
	drive.texture=w.town.surface(p.x,p.y,w.position.y)
	return true

func shore()->void:
	var map:=World.new()
	stage.add_child(map)
	map.nx=1301
	map.nz=1101
	map.h=FileAccess.get_file_as_bytes("res://data/height.bin").to_float32_array()
	map.s1=read_mask("splat1")
	map.s2=read_mask("splat2")
	town.world=map
	w.world=map
	var passes:=0
	var routes:=0
	for group:int in Vehicles.BODY:
		for pedal:float in [-1.,1.]:
			for steer:float in [-1.,.0,1.]:
				routes+=1
				var tag:="group %d steer %+.1f pedal %+.1f"%[group,steer,pedal]
				if not start(POINT,YAW,group):
					verify(false,"Could not settle "+tag)
					continue
				var ok:=true
				for i in 144:
					drive.advance(w,1./60.,Vector2(steer,pedal),false,.0)
					if drive.blocked or not drive.road.hubs.is_finite():
						ok=false
						break
				ok=ok and drive.travelled>(8. if pedal<.0 else 3.) and drive.speed*pedal<-.5
				verify(ok,"Stopped without a wall "+tag+" at "+str(w.position))
				if ok:passes+=1
	print("Shore manoeuvres ",passes,"/",routes)
	# The front of the car has reached level ground while one rear wheel
	# remains on the taper. It used to get caught between two rejections.
	for p:Vector2 in [Vector2(682.7195,-93.03367),Vector2(682.5328,-93.14323)]:
		for pedal:float in [-1.,1.]:
			verify(start(p,YAW,0),"Rest at old cutoff")
			for i in 90:drive.advance(w,1./60.,Vector2(.0,pedal),false,.0)
			verify(not drive.blocked and drive.travelled>1.,"Cannot pull away at "+str(p))
	pushed_car()
	w.world=ground
	town.world=ground

func pushed_car()->void:
	# The rear tread changes material when rolling back just 4 cm. No
	# step exists there, even though the asphalt mask goes from .89 to 0.
	var body:=Traffic.Reaction.new()
	body.walker=w
	body.controller=weakref(drive)
	body.width=.903
	body.length=2.17
	w.position=Vector3(662.,1.,-93.)
	var d:=Access.forward(YAW)
	for j in 2:
		var step:=d*(.04 if j else -.04)
		for i in 12:
			var p:=POINT+d*(i*.04-.24)
			body.anchor=Transform3D(Basis(Vector3.UP,YAW+PI),Vector3(p.x,w.world.ground(p.x,p.y),p.y))
			verify(body.can_fit(p+step,d,p,d),"Road paint stopped the other vehicle at "+str(p))
	var old:=w.world
	w.world=ground
	town.world=ground
	body.anchor=Transform3D.IDENTITY
	var z:=-body.length*.605-.02
	town.add_deck(Transform3D(Basis.IDENTITY,Vector3(0,0,z-1.)),4.,2.,.32)
	verify(not body.can_fit(Vector2.UP*.04,Vector2.UP,Vector2.ZERO,Vector2.UP),"Pushed through a kerb")
	town.floor_cells.clear()
	town.decks.clear()
	var pond:=PackedVector2Array([Vector2(-2,-4),Vector2(2,-4),Vector2(2,z),Vector2(-2,z)])
	town.pools.append([Rect2(-2,-4,4,4.+z),pond,.18,.0,.0])
	verify(not body.can_fit(Vector2.UP*.04,Vector2.UP,Vector2.ZERO,Vector2.UP),"Pushed into the pond")
	town.pools.clear()
	w.world=old
	town.world=old

func controls()->void:
	var road=drive.road
	drive.dimensions(0)
	# A tall step under just one wheel exceeds the old diagonal limit.
	town.add_deck(Transform3D(Basis.IDENTITY,Vector3(road.track,0,-road.axle)),.4,.4,.32)
	verify(not road.terrain(w,Vector2.ZERO,Vector2.UP,.0),"Individual wheel mounted an abrupt ledge")
	town.floor_cells.clear()
	town.decks.clear()
	# A stair at an axle or the centre must not become a ramp.
	for off:float in [-.81,.0,.63]:
		town.add_deck(Transform3D(Basis.IDENTITY,Vector3(0,0,off-2.)),4.,4.,.51)
		verify(not road.terrain(w,Vector2.ZERO,Vector2.UP,.0),"Crossed a step at "+str(off))
		town.floor_cells.clear()
		town.decks.clear()
	ground.asphalt=false
	ground.incline=Vector2(.31,-.17)
	for i in 16:
		var d:=Vector2.from_angle(i*PI/8.)
		verify(road.terrain(w,Vector2.ZERO,d,.0),"Smooth bank lost traction at "+str(i))
	ground.incline=Vector2(.51,.0)
	verify(not road.terrain(w,Vector2.ZERO,Vector2.UP,.0),"Crossed a slope above the limit")
	ground.incline=Vector2.ZERO
	ground.asphalt=true
	ground.ledge=-.7
	verify(not road.terrain(w,Vector2.ZERO,Vector2.UP,.0),"Climbed a wall")
	ground.ledge=-INF
	var lake:=PackedVector2Array([Vector2(-2,-3),Vector2(2,-3),Vector2(2,-1),Vector2(-2,-1)])
	town.pools.append([Rect2(-2,-3,4,2),lake,.18,.0,.0])
	verify(not road.terrain(w,Vector2.ZERO,Vector2.UP,.0) and road.hit_kind=="water","Drove into the pond")

func run()->void:
	assemble_road()
	w.suspended=true
	drive.active=true
	shore()
	controls()
	print("Shore checks ",checks,", failed ",failures)
	stage.free()
	quit(1 if failures else 0)
