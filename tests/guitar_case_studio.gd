extends "res://tests/motion_studio.gd"
## --script res://tests/guitar_case_studio.gd -- case
## Inspect the case, the space in front of the musician and the instrument fit.
const Case=preload("res://game/residents/guitar_case.gd")
const Guitar=preload("res://game/residents/guitar.gd")
const Instrument=preload("res://game/residents/guitar_mesh.gd")
const SHOTS:=[
	[Vector3(-.1,1.58,2.52),Vector3(-.425,.058,.953),42.],
	[Vector3(-.424,1.91,.956),Vector3(-.425,.058,.953),32.],
	[Vector3(-1.28,.741,1.72),Vector3(-.425,.058,.953),41.],
	[Vector3(-.89,.38,1.55),Vector3(-.759,.031,1.064),34.],
	[Vector3(.34,.519,1.409),Vector3(-.166,.084,1.162),38.],
	[Vector3(-1.298,.642,.387),Vector3(-.77,.031,.67),33.],
	[Vector3(-.56,.103,2.251),Vector3(-.344,.074,.993),38.],
	[Vector3(.386,1.56,3.98),Vector3(.0,.785,.309),38.],
	[Vector3(-1.3,1.53,3.39),Vector3(-.254,.306,.69),44.],
	[Vector3(-.4,.629,2.85),Vector3(-.216,.3,.846),41.],
	[Vector3(-.424,1.91,.956),Vector3(-.425,.058,.953),32.]]
var models:Figures

func height(_q:Vector2)->float:return .0

func test()->void:
	var args:=OS.get_cmdline_user_args()
	var label:=args[0] if not args.is_empty() else "case"
	if not label.is_valid_filename():
		quit(1)
		return
	out="res://build/folk/"
	DirAccess.make_dir_recursive_absolute(out)
	setup()
	models=figures
	var actor:={"kind":1,"dye":8,"size":1.,"home":.0,"xz":Vector2.ZERO,"body_yaw":.0,"look":.0,"y":.0}
	var guitar:=Guitar.new()
	guitar.build(self)
	var kit:=Case.new()
	stage.add_child(kit)
	kit.build(self,actor)
	var instrument:=Instrument.new().guitar(stage,true)
	instrument.hide()
	for index in SHOTS.size():
		if index==7:
			var style:={}
			figures.reset()
			guitar.pose(self,actor,style,{"time":2.4,"attack":.19})
			figures.draw(Vector3.UP*.006,.0,.31,actor.kind,actor.dye,1.,.0,.0,0,false,77,style)
			guitar.draw(self,actor,style,9.)
			guitar.finish()
			figures.show()
		elif index==10:
			figures.root.hide()
			instrument.show()
			# A second visual check confirms the acoustic body and tuners
			# lie inside the tray. The people in the game always hold it.
			instrument.transform=kit.transform*Transform3D(Basis(Vector3.RIGHT,-PI*.5),
				Vector3(-Case.OFFSET,.129,Case.SIDE))
		var shot:Array=SHOTS[index]
		lens.look_at_from_position(shot[0],shot[1])
		lens.fov=shot[2]
		for frame in 4:await process_frame
		await RenderingServer.frame_post_draw
		var image:=root.get_texture().get_image()
		if image.save_jpg(out+"%s_%02d.jpg"%[label,index],.983)!=OK:
			quit(1)
			return
	print("Rendered ",SHOTS.size()," guitar case studies")
	guitar.reset()
	stage.queue_free()
	for frame in 3:await process_frame
	quit()
