extends "res://tests/motion_studio.gd"
## Same character, same pose. Left rewrites the previous state as in the
## original renderer, right puts each drawn frame in a separate texture bank.
## Run with --fixed-fps 30 --resolution 1200x720 --script res://tests/head_motion.gd -- A
func test()->void:
	var args:=OS.get_cmdline_user_args()
	var label:=str(args[0]) if args.size() else "A"
	out="res://build/head/"+label+"/"
	DirAccess.make_dir_recursive_absolute(out)
	setup()
	if label!="native":
		root.msaa_3d=Viewport.MSAA_DISABLED
		root.scaling_3d_mode=Viewport.SCALING_3D_MODE_FSR2
		root.fsr_sharpness=1.
		root.scaling_3d_scale=.72
		root.use_taa=false
		root.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED
	for i in 6:await process_frame
	var history=figures.motion.poses
	for kind in [14,5]:
		var h:float=figures.heights[kind]
		lens.look_at_from_position(Vector3(.0,h*.909,1.06),Vector3(0,h*.909,0))
		for j in 59:
			figures.reset()
			figures.motion.clock=5.13
			var b:int=history.base
			var pitch:=lerpf(-.48,.415,smoothstep(8.,20.,float(j))-smoothstep(27.,39.,float(j)))
			var gaze:=.24*sin(TAU*clampf((j-8.)/31.,.0,1.))
			var style:={"mode":"idle","pitch":pitch,"gaze":gaze,"time":.13}
			if label=="live":style.dt=1./30.
			for side in 2:
				history.base=0 if side==0 else b
				var x:=-.20+side*.4
				figures.draw(Vector3(x,.0,.0),atan2(-x,1.06),.0,kind,4,1.,.0,.0,0,false,94+137*side,style)
			figures.show()
			await RenderingServer.frame_post_draw
			if j==0 or j==21 or j==36:print("face ",kind," frame ",j," size ",root.size," row ",b," pitch ",pitch)
			if j>=4 and j<50:
				var picture:=root.get_texture().get_image()
				if picture.save_png(out+"%02d_%02d.png"%[kind,j])!=OK:
					quit(2)
					return
			await process_frame
	print("Face comparison complete")
	quit()
