extends "res://tests/motion_studio.gd"
## Small render stage. --script res://tests/keepers_studio.gd -- sample
const Staff = preload("res://game/residents/keepers.gd")
const Pose = preload("res://game/residents/keepers_pose.gd")
const Kit = preload("res://game/residents/keepers_kit.gd")
const Vests = preload("res://game/residents/keepers_vest.gd")
const Person = preload("res://game/residents/person.gd")
const SHOTS := [
	[0,0,.24,0],[0,0,1.42,1],[0,0,2.88,2],[0,0,4.76,3],
	[3,1,.16,0],[3,1,1.69,1],[3,1,2.51,2],[3,1,4.81,3],
	[4,2,.26,0],[4,2,1.36,1],[4,2,2.49,2],[4,2,4.97,3],
	[5,2,.77,0],[5,2,3.54,4],[5,2,4.75,1],
	[2,0,1.32,0],[6,1,2.19,0],[7,0,3.42,1],[8,0,1.5,0],[1,1,2.33,1],
	[0,0,2.91,4],[4,2,3.4,4],[4,2,4.47,5],[0,0,1.43,5],
	[3,1,.25,6],[1,2,1.29,6],[0,2,.41,0],[0,2,.44,5],
	[0,0,.53,7],[0,0,.94,7],[4,2,2.38,7],[4,2,2.62,7],
	[3,0,.51,5],[9,0,1.48,5],[4,2,3.54,8],[5,2,2.24,8]]


func test() -> void:
	var args := OS.get_cmdline_user_args()
	var prefix := args[0] if not args.is_empty() else "crew"
	out = "res://build/folk/"
	DirAccess.make_dir_recursive_absolute(out)
	setup()
	var clothes := Vests.new()
	clothes.open(figures)
	var surface:MeshInstance3D = stage.get_child(4)
	for i in SHOTS.size():
		var card:Array = SHOTS[i]
		var site:int = card[0]
		var season:int = card[1]
		var focus:int = card[3]
		var row:Array = Staff.SITES[site]
		var a := Person.new()
		a.kind = row[3]
		a.dye = row[4]
		var pose := Pose.new(site,figures.heights[a.kind])
		figures.cool = 1. if season else .0
		figures.winter = 1. if season==2 else .0
		surface.material_override.albedo_color = Color("c6d4dd") if season==2 else Color("767571")
		pose.season(figures.winter)
		pose.elapsed = pose.duration*float(card[2])
		pose.clock = pose.elapsed
		var point := Vector3.UP*.006
		var style := {"gaze":.32,"pitch":.14}
		var kit := Kit.new()
		figures.root.add_child(kit)
		kit.build(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*pose.height),point),figures,a)
		var eye := Vector3(2.83,1.58,3.95)
		var look := Vector3(.0,.808,.349)
		var yaw := .0
		var lod := 0
		if focus==1:
			eye = Vector3(-1.09,1.671,1.894)
			look = Vector3(.0,1.183,.171)
		elif focus==2:
			eye = Vector3(-2.87,1.445,-3.42)
		elif focus==3:
			eye = Vector3(3.76,1.288,.631)
			pose.attention = 1.
			yaw = .193
		elif focus==4:
			eye = Vector3(1.47,.838,2.141)
			look = Vector3(-.085,.211,.692)
		elif focus==5:
			eye = Vector3(.737,1.332,1.27)
			look = Vector3(.0,1.133,.272)
		elif focus==6:lod = 1
		elif focus==7:
			eye = Vector3(1.69,1.292,.253)
			look = Vector3(.0,1.208,.219)
		elif focus==8:
			eye = Vector3(-1.56,.383,-.157)
			look = Vector3(.0,.323,.973)
		pose.motion(style,yaw)
		kit.offer(style,yaw,9.)
		figures.reset()
		figures.draw(point,yaw,.361,a.kind,a.dye,1.,.0,.0,lod,false,a.get_instance_id(),style)
		figures.show()
		kit.attach(pose,clothes)
		lens.look_at_from_position(eye*pose.height,look*pose.height)
		for f in 3:await process_frame
		await RenderingServer.frame_post_draw
		var photo := root.get_texture().get_image()
		photo.save_jpg(out+"%s_%02d.jpg"%[prefix,i],.98)
		kit.queue_free()
	stage.queue_free()
	for f in 3:await process_frame
	print("Rendered ",SHOTS.size()," keeper studies")
	quit()
