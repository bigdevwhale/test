extends "res://tests/motion_studio.gd"
## --script res://tests/grain_studio.gd -- feed "4,0,9,2,21,0"
const Grain=preload("res://game/residents/grain_bag.gd")
const KEY:=[.0,.142,.206,.283,.377,.458,.517,.597,.734,.913,.155,.221,.368,.490,.534,.601,.781,.157,.188,.37,.09,.16,.548,.423]
var feeding:=Grain.new()
func test()->void:
	var args:=OS.get_cmdline_user_args()
	var prefix:=args[0] if not args.is_empty() else "feed"
	var cast:=(args[1] if args.size()>1 else "4,0,9,2").split(",")
	DirAccess.make_dir_recursive_absolute(out)
	setup()
	var p:={"models":figures}
	feeding.build(p)
	var shot:=0
	var headless:=DisplayServer.get_name()=="headless"
	for pair in cast.size()>>1:
		var kind:=int(cast[pair*2])
		var layer:=int(cast[pair*2+1])
		figures.cool=1. if layer>=1 else .0
		figures.winter=1. if layer>=2 else .0
		var unit:=figures.heights[kind]/1.748
		var a:={"kind":kind,"uid":kind,"dye":(kind*5+4)%16,"size":1.,"look":.0,"body_yaw":.0,"xz":Vector2.ZERO,"y":.0}
		for k in KEY.size():
			var phase:float=KEY[k]
			var style:={"gaze":-.23,"pitch":.1,"time":phase*3.1}
			figures.reset()
			figures.motion.clock=phase*3.1
			feeding.pose(p,a,style,phase,.0 if k==16 else 1.,pair)
			figures.draw(Vector3.UP*.006,.0,.161,a.kind,a.dye,1.,.0,.0,1 if k==23 else 0,false,80564,style)
			var hand:=feeding.draw(p,a,style,345. if k==23 else 1.)/unit
			feeding.finish()
			figures.show()
			if headless:continue
			var bag:Vector3=style.contact_l/unit
			var eye:=Vector3(-.25,1.52,2.52)
			var look:=Vector3(.0,1.186,.088)
			lens.fov=27.
			match k:
				10,11:eye=bag+Vector3(-.281,.573,.822);look=bag+Vector3.UP*.056
				12,13,14,15:eye=hand+Vector3(-.411,.424,.668);look=hand
				17:eye=bag+Vector3(.066,.772,.314);look=bag
				18:eye=bag+Vector3(.522,.006,.594);look=bag
				19:eye=bag+Vector3(-.484,.0,.558);look=bag
				20:eye=Vector3(.0,1.496,3.98);look=Vector3(.0,.935,.0)
				21,22:eye=Vector3(-2.532,1.719,.486);look=Vector3(-.096,1.112,.189)
				23:eye=Vector3(1.069,1.496,4.52);look=Vector3(.0,.935,.0)
			lens.look_at_from_position(eye*unit,look*unit)
			for wait_frame in 2:await process_frame
			await RenderingServer.frame_post_draw
			var picture:=root.get_texture().get_image()
			picture.save_jpg(out+"%s_%02d.jpg"%[prefix,shot],.981)
			shot+=1
	feeding.reset()
	stage.queue_free()
	for k in 6:await process_frame
	figures=null
	if not headless:await RenderingServer.frame_post_draw
	print("Rendered ",shot," bird feeding studies")
	quit()
