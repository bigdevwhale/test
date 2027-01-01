extends SceneTree
## --headless --path . --script res://tests/busker_sites.gd [-- --city]
## The full pass checks against the same collisions and residents as a walk.
const Sites = preload("res://game/residents/busker_sites.gd")
var failures := 0
var checks := 0

class Stage:
	extends "res://game/main.gd"
	signal assembled
	func run_tour() -> void:
		assembled.emit()


func _initialize() -> void:
	call_deferred("run")


func check(ok:bool,what:String) -> void:
	checks+=1
	if ok:return
	if failures<12:push_error(what)
	failures+=1


func sample(at:Vector2,fwd:Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array([at])
	for j in range(1,11):
		var r := .28*j
		var n := ceili(TAU*r/.28)
		for k in n:pts.append(at+fwd.rotated(TAU*k/n)*r)
	for j in range(9):
		var r := 2.5+.25*j
		for k in 37:pts.append(at+fwd.rotated(deg_to_rad(55.*(k/18.-1.)))*r)
	return pts


func review(g) -> void:
	var p = g.people
	g.pause(false)
	g.walker.set_process(false)
	p.level=2
	for row in Sites.SITES:
		var at:Vector2 = row[1]
		var fwd:Vector2 = row[2].normalized()
		g.walker.put(at.x,at.y,.0,.0)
		p.reset()
		p.tick(.0,g.walker.cam.global_position,g.sky.night)
		var y:float = p.height(at)
		var top := .0
		var closest := INF
		for a in p.idlers:
			if a.state<=0 or a.activity in ["audience","guitarist"]:continue
			var path:=Geometry2D.get_closest_point_to_segment(at,a.anchor,a.entrance)
			closest=minf(closest,path.distance_to(at))
		check(closest>5.7,"%s, neighbour crosses the stage %.2f"%[row[0],closest])
		for q in sample(at,fwd):
			var level:float = p.height(q)
			top=maxf(top,absf(level-y))
			check(p.passable(q,level),"%s, collision at %s"%[row[0],q])
			check(not p.scenes.covers(p.scenes.paths,q),"%s, footpath at %s"%[row[0],q])
			check(not p.scenes.covers(p.scenes.roads,q),"%s, traffic at %s"%[row[0],q])
		check(top<.25,row[0]+" steep site")
		print(row[0]," ",at," terrain delta ",top," nearest activity ",closest)


func run() -> void:
	var visited := {}
	for row in Sites.SITES:
		check(row.size()>=3 and row[1].is_finite(),"Invalid point")
		check(absf(row[2].length()-1.)<.001,"Facing must be a unit direction")
		for at:Vector2 in visited:
			check(at.distance_to(row[1])>25.,"Crowded stages")
		visited[row[1]]=true
	if "--city" in OS.get_cmdline_user_args():
		# A non-empty tour keeps the test independent of the saved game.
		var g := Stage.new()
		g.tour=PackedStringArray(["busker_sites"])
		root.add_child(g)
		await g.assembled
		review(g)
	print("Busker sites ",Sites.SITES.size(),", checks ",checks,", failures ",failures)
	quit(1 if failures>0 else 0)
