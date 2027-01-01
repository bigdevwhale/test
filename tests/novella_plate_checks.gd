extends SceneTree
## Lightweight deterministic checks. No city build or GPU needed.
const Finder=preload("res://game/stories/plate/instrument.gd")
const Driver=preload("res://tests/novella_plate.gd")
const Optics=preload("res://game/stories/plate/optics.gd")

func _initialize()->void:call_deferred("run")

func run()->void:
	var camera:=Camera3D.new()
	root.add_child(camera)
	var driver:=Driver.new()
	var failed:=0
	var game:={"walker":{"cam":camera}}
	for index in 3:
		if not Optics.plate(index):failed+=1
		var finder:=Finder.new()
		root.add_child(finder)
		finder.setup(game,index)
		if not driver.exercise(finder,index):
			print("STATE ",finder.age," ",finder.exposed," ",finder.overlay," ",finder._error()," camera ",finder.camera.fov," size ",finder.size," ",finder.format," failed ",finder.failed)
			push_error("Mouse exercise "+str(index))
			failed+=1
		finder.finish()
		finder.free()
		finder=Finder.new()
		root.add_child(finder)
		finder.setup(game,index)
		var count:=[0]
		finder.solved.connect(func()->void:count[0]+=1)
		var delta:Vector2=driver.ANGLES[index]
		for axis in 2:
			var positive:Key=[KEY_RIGHT,KEY_DOWN][axis]
			var negative:Key=[KEY_LEFT,KEY_UP][axis]
			var key:=positive if delta[axis]>0. else negative
			driver.key(finder,key,true)
			driver.frames(finder,roundi(deg_to_rad(absf(delta[axis]))/.252*60.))
			driver.key(finder,key,false)
		for j in driver.STEPS[index]:
			driver.key(finder,KEY_E,true)
			driver.key(finder,KEY_E,false)
		driver.frames(finder,22)
		driver.key(finder,KEY_ENTER,true)
		driver.key(finder,KEY_ENTER,false)
		driver.frames(finder,130)
		if index==2:driver.key(finder,KEY_SPACE,true)
		driver.frames(finder,270)
		if count[0]!=1:
			failed+=1
			push_error("Keyboard exercise "+str(index))
		finder.finish()
		finder.free()
		finder=Finder.new()
		root.add_child(finder)
		finder.setup(game,index)
		driver.pose(finder,index)
		finder.finish()
		finder.finish()
		if driver.exercise(finder,index) or not finder.ended:failed+=1
		finder.free()
	camera.free()
	# Let the audio thread release stopped voices before shutdown.
	await create_timer(.45).timeout
	print("Camera, three sites, mouse, keyboard, interrupted and repeated use. Failures ",failed)
	quit(0 if not failed else 1)
