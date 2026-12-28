extends "res://tests/motion_studio.gd"
## Godot --path . --script res://tests/painter_studio.gd -- brush
const Artists=preload("res://game/residents/painters.gd")
const Pose=preload("res://game/residents/painter_pose.gd")
const Stand=preload("res://game/residents/painter_stand.gd")

func test()->void:
	var args:=OS.get_cmdline_user_args()
	var prefix:=args[0] if not args.is_empty() else "brush"
	DirAccess.make_dir_recursive_absolute(out)
	setup()
	var art:=Artists.new()
	var shot:=0
	for site in [0,1,2,3,4,5,6]:
		var card:=art.info_at(site)
		var pose:=Pose.new(site,figures.heights[card.kind],.22)
		var stand:=Stand.new()
		stage.add_child(stand)
		stand.build(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*pose.height),Vector3.UP*.006),pose,card.texture)
		for j in (9 if site==0 else (6 if site==6 else 1)):
			var look:=Vector3(-.2,1.27,.45)
			var eye:=Vector3(-1.32,1.56,-1.69)
			pose.elapsed=pose.span*(9.214 if j==0 else 10.+j*.102)
			if j==1:eye=Vector3(-1.39,1.31,-.626)
			if j==2:eye=Vector3(-.577,1.383,-.21)
			if j==3:eye=Vector3(1.742,1.564,1.44)
			if j==4:eye=Vector3(-3.319,1.57,-1.22)
			if j==5:eye=Vector3(-1.28,1.23,.035)
			if j==6:eye=Vector3(3.716,1.344,.337)
			if j==7:
				pose.elapsed=pose.span*10.835
				eye=Vector3(.695,1.723,.947)
				look=Vector3(.126,1.104,.312)
			if j==8:
				eye=Vector3(1.91,1.644,.906)
				look=Vector3(.0,1.346,.119)
				pose.attention=1.
			if site>0:
				pose.elapsed=pose.span*(15.319 if site%2==1 else 12.35)
				eye=Vector3(-.859,1.548,-.688)
			if site==6 and j>0:
				# Check the lower edge near the retaining clips and the jar,
				# plus the change of grip as the arm rises again.
				pose.elapsed=pose.span*[.0,13.412,13.507,15.446,1.194,15.916][j]
				eye=Vector3(-1.28,1.246,-.231)
				look=Vector3(-.275,1.185,.437)
				if j==4:
					eye=Vector3(-1.215,1.647,-.835)
					look=Vector3(-.206,1.469,.434)
			var style:={"gaze":.84 if j==8 else .0,"pitch":.06 if j==8 else .0}
			if j==8:style.point_yaw=1.05
			pose.motion(style,.0)
			figures.reset()
			stand.offer(style,pose,.0,.0)
			figures.draw(Vector3.UP*.006,.0,.231,card.kind,card.dye,1.,.0,.0,0,false,card.kind+1,style)
			stand.attach(pose)
			figures.show()
			lens.look_at_from_position(eye*pose.height,look*pose.height)
			for k in 3:await process_frame
			await RenderingServer.frame_post_draw
			var picture:=root.get_texture().get_image()
			picture.save_jpg(out+"%s_%02d.jpg"%[prefix,shot],.981)
			shot+=1
		stand.queue_free()
	stage.queue_free()
	art.catalog.clear()
	for k in 6:await process_frame
	figures=null
	for k in 4:await process_frame
	await RenderingServer.frame_post_draw
	print("Rendered ",shot," painter studies")
	quit()
