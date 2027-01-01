extends "res://tests/motion_studio.gd"
## --script res://tests/motion_rain_studio.gd -- shared
## The same hand carries the pole even after the two walkers swap sides.
const SHOTS:=[
	[1,21,-1.,.317,1.,1.,-.39],[1,21,-1.,.19,1.,1.,.37],
	[1,21,1.,.317,1.,1.,.14],[1,21,1.,.317,1.,1.,-1.6],
	[21,1,-1.,.772,1.,1.,-.18],[21,1,1.,.584,1.,1.,-.09],
	[3,25,-1.,.34,1.,1.,.69],[18,26,1.,.51,1.,1.,.31],
	[4,10,1.,.27,.49,1.,.34],[4,10,1.,.27,0.,1.,.45],
	[17,10,-1.,.472,1.,.473,-.42],[3,12,-1.,.19,1.,1.,3.02]]

func test()->void:
	var args:=OS.get_cmdline_user_args()
	var prefix:=args[0] if not args.is_empty() else "pair_rain"
	DirAccess.make_dir_recursive_absolute(out)
	setup()
	figures.cool=1.
	figures.rain=1.
	for i in SHOTS.size():
		var line:Array = SHOTS[i]
		var kind:int = line[0]
		var guest:int = line[1]
		var phase:float = line[3]
		var share:float = line[4]
		var angle:float = line[6]
		var separation:=Vector3(.759*line[2],.0,-.041)
		if share==.0:separation=Vector3(.057,.0,-1.132)
		var top:=maxf(figures.heights[kind],figures.heights[guest])
		var focus:=Vector3(.0,top*.67,.0)
		var action:={"mode":"walk","umbrella":line[5],"umbrella_side":-1.,
			"umbrella_target":.5*separation+Vector3.UP*top,"umbrella_share":share,
			"umbrella_raise":.0,"time":phase*6.}
		var direction:=Vector3(sin(angle),.0,cos(angle))
		lens.look_at_from_position(focus+direction*(top*3.23)+Vector3.UP*.241,focus)
		figures.reset()
		figures.draw(-separation*.5,.0,phase,kind,11,1.,1.,.0,0,false,kind+10,action)
		figures.draw(separation*.5,.0,phase+.327,guest,2,1.,1.,.0,0,false,guest+90,{"mode":"walk","umbrella":.0})
		figures.show()
		for frame in 3:await process_frame
		await RenderingServer.frame_post_draw
		var result:=root.get_texture().get_image().save_jpg(out+"%s_%02d.jpg"%[prefix,i],.964)
		assert(result==OK)
	stage.queue_free()
	await process_frame
	print("Shared rain portraits ",SHOTS.size())
	quit()
