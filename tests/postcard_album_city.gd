extends SceneTree
## Verify the taking position as well as the map destination in the actual city.
## Godot --path . --single-threaded-scene --headless --script res://tests/postcard_album_city.gd
const Album=preload("res://game/ui/postcard_album.gd")
const Destination=preload("res://game/destination.gd")

class Stage:
	extends "res://game/main.gd"
	signal assembled
	func run_tour()->void:assembled.emit()

func _initialize()->void:call_deferred("run")

func run()->void:
	var g:=Stage.new()
	g.tour.append("test_album")
	root.add_child(g)
	await g.assembled
	g.hud.close()
	g.walker.set_process(false)
	var bad:=0
	var spots:Array=g.world.d.spots
	for i in spots.size():
		var album:=Album.new()
		g.hud.open("album").add_child(album)
		album.setup(g,spots,{})
		album._page(floori(i/4.),i%4)
		album._show_map()
		var target:Dictionary=g.hud.picker.data
		var point:Vector2=target.point
		var wanted:Dictionary=spots[i]
		var closest:=""
		var reach:=2.1
		for candidate:Dictionary in spots+g.world.d.benches:
			var d:=point.distance_to(Vector2(candidate.x,candidate.z))
			if d<reach:
				reach=d
				closest=candidate.name
		var safe:=Destination.clear_point(g.walker,point)
		var rides:=point.distance_to(Town.v2(g.town.lookout))<5.18 or point.distance_to(g.town.wheel.queue)<3.65
		var ok:bool=not g.hud.picker.go.disabled and target.title==wanted.name and closest==wanted.name and point.distance_to(safe)<.001 and not rides
		if not ok:bad+=1
		print("Stop ",i," ",wanted.name," ",point," safe ",safe.distance_to(point)," nearby ",closest," distance ",reach," other actions ",rides," ",ok)
		g.hud.picker.submit()
		if g.hud.kind!="" or Town.v2(g.walker.position).distance_to(point)>.005:bad+=1
		await process_frame
	print("Postcard arrivals ",spots.size()," failures ",bad)
	quit(1 if bad else 0)
