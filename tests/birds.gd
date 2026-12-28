extends RefCounted

static func run(w:Walker,birds:RefCounted)->int:
	var count:=0
	var bad:=0
	var submerged:=.0
	for track in birds.routes:
		for i in ceili(track.length*5.):
			var p:Vector2=track.point(i*.2)
			var g:=w.world.ground(p.x,p.y)
			var level:=w.town.water_at(p.x,p.y)
			var highest:=g+w.town.lift(p.x,p.y)
			if absf(level-track.level)>.005 or highest>level-.03:
				if bad<6:print("Bird outside pond at ",p," ground ",g," water ",level," highest ",highest)
				bad+=1
			count+=1
			submerged=minf(submerged,g-level)
	print("Birds ",birds.routes.size()," paths, ",count," positions, ",bad," obstacles, water depth up to %.2f m" % -submerged)
	return 1 if bad else 0

static func view(w:Walker,birds:RefCounted,args:PackedStringArray) -> void:
	var route=birds.routes[int(args[3])]
	var s:=float(args[4])
	var p:Vector2=route.point(s)
	var yaw:=deg_to_rad(float(args[5]))
	var back:=Vector2(sin(yaw),cos(yaw))*float(args[6])
	var q:=p+back
	var lift:=float(args[7])
	var elevation:=atan2((.36 if args[3] in ["0","1"] else .14)-lift,back.length())
	birds.clock=.0
	route.offset=s
	birds.eye=q
	birds.update(.0)
	w.put(q.x,q.y,yaw,elevation)
	w.position.y=route.level+lift-1.66
	w.eye=w.position.y
	w.cam.global_position=Vector3(q.x,route.level+lift,q.y)
	w.set_process(false)
