extends "res://tests/spring_water.gd"
## Render the same views in the full town with its installed materials.
## --fixed-fps 30 --script res://tests/spring_water_city.gd -- prefix=walk [movie]
class Scene:
	extends "res://game/main.gd"
	signal assembled
	func run_tour()->void:assembled.emit()

var live:Scene

func view(frame:Transform3D,eye:Vector3,target:Vector3,fov:float)->void:
	var pos:=frame*eye
	if live.walker.position.distance_squared_to(pos)>8.:
		live.walker.put(pos.x,pos.z,.0,.0)
		live.flora.follow(pos)
	super.view(frame,eye,target,fov)

func run()->void:
	if DisplayServer.get_name()=="headless":
		print("The spring street survey requires a rendering device")
		quit()
		return
	live=Scene.new()
	live.tour.append("test_survey,12,survey,-618.7,-234.49")
	root.add_child(live)
	await live.assembled
	live.hud.root.hide()
	live.hud.black.hide()
	live.pause(true)
	live.walker.suspended=true
	live.quality(1)
	stage=live
	town=live.town
	world=live.world
	cam=live.walker.cam
	sky=live.sky
	sky.climate.configure(1,2,true)
	sky.set_hour(14.55,true)
	source=Pushka.new(town,192).walk
	var plan:Dictionary=town.d.park.spring
	var base:=Transform3D(Basis(Vector3.UP,plan.rotation),Vector3(plan.origin[0],.0,plan.origin[1]))
	trough=base.translated_local(Vector3(-1.672,4.875,11.959)).rotated_local(Vector3.UP,PI*.5)
	await process_frame
	await samples(false)
