extends SceneTree
## Build only the static town, without a camera, lights, the crowd, or a
## rendered frame. The walk tests load the result through the real game.
func _initialize()->void:
	start.call_deferred()

func start()->void:
	var clock:=Time.get_ticks_msec()
	var world:=World.new()
	root.add_child(world)
	world.read()
	world.ponds()
	var town:=Town.new()
	town.world=world
	var garden:=Flora.new()
	garden.world=world
	town.hedge=garden.hedge()
	garden.free()
	root.add_child(town)
	town.request_tiles(true)
	print("Data ready in ",Time.get_ticks_msec()-clock," ms")
	await town.build()
	print("Town baked ",town.bake_ok," in ",Time.get_ticks_msec()-clock," ms. Peak static ",roundi(Performance.get_monitor(Performance.MEMORY_STATIC_MAX)/1048576.)," MB")
	quit(0 if town.bake_ok else 1)
