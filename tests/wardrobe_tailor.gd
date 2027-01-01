extends "res://tests/motion_studio.gd"
## Four residents per row, the same lenses, colours and gait offsets before
## and after. Use the shared GPU runner. Example -- lookbook all
const DYES:=[5,6,7,4,0,14,1,1,7,1,7,3,2,0,5,4,5,3,14,5,13,6,12,3,5,2,5,2]
const ROLLED:={2:6,4:3,7:9,9:1,10:5,13:4,14:10,19:8,21:11}
const BELTED:={6:3,7:3,9:4,18:9,19:11}

func test()->void:
	var args:=OS.get_cmdline_user_args()
	var label:=args[0] if not args.is_empty() else "lookbook"
	var dir:="res://build/novellas/humans/"
	DirAccess.make_dir_recursive_absolute(dir)
	setup()
	lens.fov=27.
	for child in stage.get_children():
		if child is DirectionalLight3D and child.shadow_enabled:
			child.look_at_from_position(Vector3(.883,1.15,.496),Vector3.ZERO)
			child.directional_shadow_max_distance=46.
	for i in 4:await process_frame
	var index:=0
	var all:=0
	var rows:=[ [0,1,2,3],[4,11,12,13],[14,15,16,23],[5,6,7,8],[9,10,17,18],[19,20,21,22],[24,25,26,27] ]
	var scenes:=[ [.08,.0,.0,0,0],[1.545,.177,1.,0,0],[3.082,.616,1.,0,0],[.45,.827,1.,0,8] ]
	if args.has("all"):scenes.append_array([[.32,.334,1.,1,2],[1.96,.586,1.,1,7],[.32,.334,1.,2,1],[2.12,.15,1.,2,8]])
	if args.has("repeat"):scenes.append_array([[.11,.041,1.,0,4],[-1.28,.174,1.,0,4],[-2.82,.423,1.,0,4],[.0,.786,1.,0,11]])
	if args.has("compare"):
		rows=[[1,3,15,2],[5,8,7,6],[9,17,19,21],[14,20,22,12]]
		scenes=[[.07,.34,1.,0,0],[1.4,.15,1.,0,0],[3.105,.413,1.,0,0],[.27,.0,.0,0,4]]
	if args.has("motion"):
		rows=[[1,7,8,3],[4,5,9,10],[13,15,18,19],[22,23,24,26]]
		scenes=[]
		for t in 8:scenes.append([1.267,.125*t,1.,0,0])
	var sleeves:=args.has("sleeves")
	if sleeves:
		rows=[[2,4,13],[7,10,19],[9,14,21]]
		scenes=[[.093,.0,.0,0,0],[1.14,.161,1.,0,0],[-1.42,.621,1.,0,0],[.197,.67,1.,0,0],[2.98,.173,1.,0,0]]
		lens.fov=17.
	var dresses:=args.has("dresses")
	if dresses:
		rows=[[6,7,9,18],[19,9,7,6]]
		scenes=[[.18,.0,.0,0,0],[1.41,.138,1.,0,0],[-1.42,.621,1.,0,0],[.197,.67,1.,0,0],[2.98,.173,1.,0,0]]
	var panels:=args.has("panels")
	if panels:
		# Use a wide frame (e.g. 1800x540) for all five hems at once.
		rows=[[6,7,9,18,19]]
		scenes=[]
		lens.fov=15.6
		for angle in [3.04,1.56,.227]:
			for j in 24:scenes.append([angle,float(j)/24.,1.,0,0])
	if args.has("levels"):
		for level in [1,2]:
			var variants:=scenes.slice(0,5).duplicate(true)
			for shot in variants:
				shot.append(level)
			scenes.append_array(variants)
	for params in scenes:
		var angle:float=params[0]
		var phase:float=params[1]
		var pace:float=params[2]
		var layer:int=params[3]
		var detail:int=params[5] if params.size()>5 else 1 if args.has("mid") else 0
		figures.cool=1. if layer>0 else .0
		figures.winter=1. if layer==2 else .0
		for row in rows:
			figures.reset()
			figures.motion.clock=3.4+phase
			var focus:=Vector3(.0,.973,.0)
			if sleeves:focus.y=.948
			if panels:focus.y=.584
			lens.look_at_from_position(focus+Vector3(.0,.165,4.496),focus)
			for i in row.size():
				var k:int=row[i]
				var pos:=Vector3((i-1.5)*.81,.006,.0)
				if sleeves:pos.x=(i-1.)*.67
				if panels:pos.x=(i-2.)*.802
				var step:=fposmod(phase+i*.11,1.)
				var act:={"mode":"walk","run":.0,"freedom":1.,"speed":1.26*pace,
					"clock":3.4+phase,"amount":.86,"smile":.216,"pitch":.031}
				var dye:int=ROLLED[k] if sleeves else (DYES[k]+params[4])%16
				if dresses or panels:dye=BELTED[k]
				if sleeves and params[1]==.67:act.mode="wave"
				figures.draw(pos,angle,step,k,dye,1.,pace,.0,detail,false,3999+k,act)
				all+=1
			figures.show()
			for i in 4:await process_frame
			await RenderingServer.frame_post_draw
			var photo:=root.get_texture().get_image()
			if photo.save_jpg(dir+"%s_%02d.jpg"%[label,index],.971)!=OK:
				quit(1)
				return
			index+=1
	print("Tailor poses ",all)
	stage.queue_free()
	for i in 3:await process_frame
	figures=null
	for i in 3:await process_frame
	quit()
