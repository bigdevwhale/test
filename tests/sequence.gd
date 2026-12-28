extends RefCounted
## Record an actual walk (no overlay or start-up screens) at a fixed frame rate.
## Optional shot suffix: frames, speed as a fraction of walking speed, pan, tilt.
static func record(w:Walker, args:PackedStringArray, count:int) -> void:
	var prefix:="res://build/"+args[0].get_file().validate_filename()
	var fps:=maxi(1,Engine.physics_ticks_per_second)
	var viewport:=w.get_viewport()
	var tree:=w.get_tree()
	var first_yaw:=w.yaw
	var first_pitch:=w.pitch
	var speed:=float(args[7]) if args.size()>7 and args[2].is_valid_float() else .0
	var pan:=deg_to_rad(float(args[8])) if args.size()>8 and args[2].is_valid_float() else .0
	var tilt:=deg_to_rad(float(args[9])) if args.size()>9 and args[2].is_valid_float() else .0
	print("Sequence ",prefix," ",count," frames, physics ",fps)
	for i in count:
		var progress:=float(i)/maxi(1,count-1)
		var ease_in_out:=smoothstep(.0,1.,progress)
		w.auto=Vector2(0,-speed)
		w.yaw=first_yaw+ease_in_out*pan
		w.pitch=first_pitch+ease_in_out*tilt
		await tree.process_frame
		await RenderingServer.frame_post_draw
		var frame:=viewport.get_texture().get_image()
		if frame.save_jpg("%s_%04d.jpg"%[prefix,i],.967)!=OK:
			push_error("Cannot save sequence "+prefix)
			tree.quit(1)
			return
	w.auto=Vector2.ZERO
