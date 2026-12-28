extends RefCounted
## Figures outside the Palace of Culture, for review shots.
## figure,TYPE,TURN,PHASE[,VIEW[,DYE[,YAW[,X,Z]]]]   TYPE -1 is a row, a phase below zero stands.
## figure,pair|talk|seat,X,Z[,DISTANCE[,TURN]] looks at the nearest such people of the real
## crowd around X,Z.
## figure,march,X,Z,DISTANCE,TYPE,DYE,TURN walks on the footpath nearest to X,Z, 1/60 s per frame.
## TURN 0 comes closer, 180 goes away, 90 crosses the view. Record it with LN_FRAMES.
## VIEW: sit, face, far (last detail level up close), dN (N metres away, with the
## detail level that the game itself would use), wN (the same before a pale wall),
## or lN (level N at 3.4 m).
static func arrange(player:Walker,figures,args:PackedStringArray) -> void:
	if args[3] in ["pair","child","talk","seat"]:
		meet(player,args)
		return
	for n in player.get_parent().get_children():
		if n is March or n.name.begins_with("Щит"):n.free()
	if args[3]=="march":
		var m:=March.new()
		player.get_parent().add_child(m)
		m.begin(player,figures,args)
		return
	var type:=int(args[3])
	var spin:=deg_to_rad(float(args[4]))
	var phase:=float(args[5])
	var view:=args[6] if args.size()>6 else ""
	var width:=5.2 if type<0 else 3.4
	var pitch:=-.135 if type<0 else -.21
	var level:=0
	if view=="face":
		width=.86
		pitch=-.06
	elif view=="far":level=figures.FAR
	elif view.begins_with("l"):level=int(view.substr(1))
	elif view.begins_with("d") or view.begins_with("w"):
		width=float(view.substr(1))
		pitch=-atan2(.72,width)
		level=figures.level_at(width*width)
	var yaw:=deg_to_rad(float(args[8]) if args.size()>8 else -55.)
	var base:=Vector3(122,0,845)
	var here:=base+Basis(Vector3.UP,yaw).z*width
	if args.size()>10:
		# Another place: the last two numbers are the position of the camera.
		here=Vector3(float(args[9]),0.,float(args[10]))
		base=here-Basis(Vector3.UP,yaw).z*width
	player.put(here.x,here.z,yaw,pitch)
	if view.begins_with("w"):
		var wall:=MeshInstance3D.new()
		var box:=BoxMesh.new()
		box.size=Vector3(7.,4.4,.1)
		var pale:=StandardMaterial3D.new()
		pale.albedo_color=Color(.86,.85,.82)
		wall.name="Щит"
		wall.mesh=box
		wall.material_override=pale
		player.get_parent().add_child(wall)
		wall.position=base-Basis(Vector3.UP,yaw).z*3.
		wall.position.y=player.world.ground(base.x,base.z)+1.7
		wall.rotation.y=yaw
	figures.reset()
	for i in (8 if type<0 else 1):
		var id:int=(i+8*(-type-1))%figures.variants if type<0 else type
		var point:=base+Basis(Vector3.UP,yaw).x*((i-3.5)*.94 if type<0 else 0.)
		point.y=player.world.ground(point.x,point.z)+player.town.lift(point.x,point.z)
		var gait:=fposmod(phase+i*.127,1.)
		var style:int=int(args[7]) if args.size()>7 else [11,2,12,1,13,9,6,0][i if type<0 else id%8]
		figures.draw(point,yaw+spin,gait,id,style,1.,1. if phase>=0. else .0,.0,level,view=="sit")
	figures.show()

static func meet(player:Walker,args:PackedStringArray) -> void:
	var game:=player.get_parent()
	var people=game.people
	var from:=Vector2(float(args[4]),float(args[5]))
	var away:=float(args[6]) if args.size()>6 else 4.
	var best=null
	var least:=INF
	var seen:={}
	for bucket in (people.grid if args[3] in ["pair","child"] else people.corners).values():
		for a in bucket:
			if seen.has(a):continue
			seen[a]=true
			if args[3] in ["pair","child"]:
				if a.mate==null or a.priority>.55:continue
				var young:bool=mini(a.kind,a.mate.kind)<game.figures.variants-game.figures.CHILDREN and maxi(a.kind,a.mate.kind)>=game.figures.variants-game.figures.CHILDREN
				if young!=(args[3]=="child"):continue
			elif a.seat!=(args[3]=="seat") or a.priority>.55:continue
			var d:float=from.distance_squared_to(a.xz)
			if d>=least:continue
			if args[3]=="talk" and not (a.other and a.activity=="talk" and people.roomy(a) and people.roomy(a.other)):continue
			least=d
			best=a
	if best==null:
		print("Studio: nobody found for ",args[3])
		return
	var middle:Vector2=best.xz
	if args[3] in ["pair","child"]:
		for i in 90:
			people.locals.assign([best,best.mate])
			people.advance(best,.05,Vector2(9999,9999),people.locals,true)
			people.advance(best.mate,.05,Vector2(9999,9999),people.locals,true)
		people.cell=Vector2i(-200,-200)
		middle=(best.xz+best.mate.xz)*.5
	elif best.other:middle=(best.xz+best.other.xz)*.5
	var turn:float=best.look+deg_to_rad(float(args[7]) if args.size()>7 else 25.)
	var here:=middle+Vector2(sin(turn),cos(turn))*away
	player.put(here.x,here.y,turn,-atan2(.62,away))
	people.reset()
	people.tick(.0,Vector3(here.x,people.height(here)+1.66,here.y),game.sky.night)
	print("Studio ",args[3]," at ",middle," distance ",sqrt(least))

class March extends Node:
	var figures
	var player:Walker
	var at:=Vector2.ZERO
	var dir:=Vector2.ZERO
	var kind:=0
	var dye:=0
	var gone:=0.
	var level:=0
	func begin(w:Walker,f,args:PackedStringArray) -> void:
		player=w
		figures=f
		kind=int(args[7])
		dye=int(args[8])
		var away:=float(args[6])
		var people=w.get_parent().people
		var from:=Vector2(float(args[4]),float(args[5]))
		var best=null
		var least:=INF
		for path in people.walks:
			if not path.double or path.length<away+6.:continue
			var d:float=path.curve.get_closest_point(from).distance_squared_to(from)
			if d<least:
				least=d
				best=path
		var s:float=best.curve.get_closest_offset(from)
		var side:=1. if s+away+3.<best.length else -1.
		s=clampf(s,3. if side>0. else away+3.,best.length)
		var eye:Vector2=best.point(s,-.55)
		at=best.point(s+side*away,.35)
		var look:=eye.direction_to(at)
		w.put(eye.x,eye.y,atan2(-look.x,-look.y),-atan2(.72,away))
		var turn:=deg_to_rad(float(args[9]))
		dir=(-look).rotated(turn)
		if absf(sin(turn))>.7:at-=dir*.5
		level=figures.level_at(away*away)
		print("Studio march from ",eye," to ",at)
		_process(0.)
	func _process(_dt:float) -> void:
		var step:=1.2/60. if _dt>0. else 0.
		gone+=step
		var p:=at+dir*gone
		var y:float=player.get_parent().people.height(p)
		figures.reset()
		figures.draw(Vector3(p.x,y+.006,p.y),atan2(dir.x,dir.y),fposmod(gone/figures.stride(kind),1.),kind,dye,1.,1.,0.,level)
		figures.show()
