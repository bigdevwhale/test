extends "res://tests/motion_studio.gd"
## Tight views of props during walking and two-handed gestures when stopped.
## Run with --script res://tests/motion_grip_studio.gd -- grip
const VIEWS:=[
	["cup",.77,1.,-.55,.0],["cup",4.16,1.,-.87,.0],["phone",1.24,.0,.38,.0],
	["phone",2.3,1.,-1.11,.0],["photo",1.9,.0,.185,.0],["talk",1.16,.0,.51,.0],
	["talk",1.92,1.,-.31,.0],["call",1.53,1.,-1.141,.0],["selfie",2.18,.0,-.726,.0],
	["cup",3.99,1.,1.512,.0],["cup",2.3,1.,1.838,.0],
	["walk",1.8,1.,.343,.0],["run",.23,1.,.743,1.]]
const CAST:=[[1,0],[5,0],[10,2],[16,2],[17,1],[19,1],[25,0],[7,2]]

func test()->void:
	var args:=OS.get_cmdline_user_args()
	var prefix:=args[0] if not args.is_empty() else "grip"
	var directory:=out+prefix+"/"
	DirAccess.make_dir_recursive_absolute(directory)
	setup()
	if not figures.motion.enabled:
		push_error("Missing or incompatible motion data")
		quit(1)
		return
	lens.fov=27.
	for j in 4:await process_frame
	for variant in CAST.size():
		var kind:int=CAST[variant][0]
		figures.cool=1. if CAST[variant][1]>0 else .0
		figures.winter=1. if CAST[variant][1]>1 else .0
		var h:=figures.heights[kind]
		for i in VIEWS.size():
			var mode:String=VIEWS[i][0]
			var t:float=VIEWS[i][1]
			var pace:float=VIEWS[i][2]
			var az:float=VIEWS[i][3]
			var run:float=VIEWS[i][4]
			var style:={"mode":mode,"run":run,"amount":1.,"time":t,"speaking":.8 if mode=="talk" else .0,"dt":1./60.}
			var id:=1234+kind*20+i
			figures.reset()
			figures.motion.clock=t+3.1
			figures.draw(Vector3(.0,.006,.0),.0,fposmod(.78*t,1.),kind,2,1.,pace,.0,0,false,id,style)
			figures.show()
			var m:=figures.motion
			var point:=m.wrist+m.forearm*.068
			var distance:=.823
			if mode in ["phone","photo"]:
				if pace<.5:point.x=.0
				distance=1.034
			if mode=="talk":
				distance=1.51
				point.x*=.35
			if mode in ["walk","run"]:
				point=Vector3(.0,h*(.689 if run>.5 else .517),.04)
				distance=2.153
			lens.look_at_from_position(point+Vector3(sin(az)*distance,.147,cos(az)*distance),point)
			for j in 3:await process_frame
			await RenderingServer.frame_post_draw
			var picture:=root.get_texture().get_image()
			if picture.save_jpg(directory+"%02d_%02d_%s.jpg"%[variant,kind,mode+str(i)],.974)!=OK:
				quit(2)
				return
	print("Captured ",VIEWS.size()*CAST.size()," poses")
	stage.queue_free()
	for j in 3:await process_frame
	figures=null
	quit()
