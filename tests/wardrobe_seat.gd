extends "res://tests/chess_studio.gd"
## Check the belt, the skirt lining and the turn over both knees on the
## actual chess pose and during the approach to a bench.
const PEOPLE:=[[6,9],[7,3],[9,4],[18,14],[19,11],[13,4]]
const Exchange=preload("res://tests/wardrobe_rest.gd")
const DIR:="res://build/novellas/humans/"
var seq:=0
var prefix:="seated"
var errors:=0

func capture(moved:=true)->void:
	if moved:figures.show()
	for j in 4:await process_frame
	await RenderingServer.frame_post_draw
	var frame:=root.get_texture().get_image()
	if frame.save_jpg(DIR+"%s_%02d.jpg"%[prefix,seq],.978)!=OK:errors+=1
	seq+=1

func chess_check()->void:
	table()
	var board:=stage.get_child(-1) as Node3D
	var kit:=ChessSet.new()
	stage.add_child(kit)
	for layer in [0,2]:
		figures.cool=1. if layer else .0
		figures.winter=1. if layer else .0
		for row in 3:
			var game:=Game.new(0)
			if game.phase=="think":game.next()
			game.elapsed=game.span*.577
			game.clock=.577*game.span
			figures.reset()
			for i in 2:
				var entry:Array=PEOPLE[row*2+i]
				var k:int=entry[0]
				var style:={"gaze":.0,"pitch":.0}
				game.pose(style,i,figures.heights[k])
				var at:=B*(1.-2.*i)*(Game.SEAT-Game.ADVANCE)
				figures.draw(at,PI if i==0 else .0,.35,k,entry[1],Game.SIZE,.0,.0,0,true,17+i,style)
			kit.range_squared=1.
			kit.display(game)
			lens.look_at_from_position(Vector3(-3.933,1.421,.0),Vector3(.0,.768,.0))
			await capture()
			lens.look_at_from_position(Vector3(2.993,.875,1.619),Vector3(.0,.717,.472))
			await capture(false)
	kit.hide()
	board.hide()

func bench_check()->void:
	for layer in [0,1,2]:
		figures.cool=1. if layer else .0
		figures.winter=1. if layer==2 else .0
		for position in [[.15,.0],[.15,.31],[.15,.485],[.15,.514],[.15,.731],[.15,1.],[1.41,1.],[2.99,1.],[-1.28,1.]]:
			var angle:float=position[0]
			var phase:float=position[1]
			if layer and phase<.71:continue
			for row in 2:
				var bench:=Parts.new()
				var turn:=Basis(U,angle)
				figures.reset()
				for i in 3:
					var item:Array=PEOPLE[row*3+i]
					var k:int=item[0]
					var pivot:=R*(i-1.)*.939
					var seat:=pivot+U*.429-turn.z*.031
					bench.box(seat,Vector3(.553,.049,.432),Color("82563d"),.0,.62,turn)
					bench.tube(pivot,seat,.11,BLACK)
					var pose:={"mode":"sit","sit":phase,"time":phase*3.1,"clock":phase*3.}
					figures.draw(pivot,angle,.351,k,item[1],1.,.0,.0,0,phase==1.,31+k,pose)
				var mesh:=bench.node(stage,"Seat")
				var look:=Vector3(.0,.811,.0)
				lens.look_at_from_position(look+Vector3(.0,.13,4.036),look)
				await capture()
				mesh.queue_free()

func seated_exchange(winter:bool)->void:
	# Measurements from town.benches(), including slats and raised arms.
	var p:=Parts.new()
	var wood:=Color(.62,.40,.24)
	for i in 4:
		p.box(B*(-.2+i*.125)+U*.42,Vector3(1.8,.035,.105),wood)
	for i in 3:
		p.box(B*(-.285-.035*i)+U*(.56+.135*i),Vector3(1.8,.11,.032),wood,.0,.62,Basis(R,-.22))
	for side in [-.72,.72]:
		var post:=R*float(side)
		p.box(post+B*.17+U*.21,Vector3(.05,.42,.06),BLACK)
		p.box(post-B*.296+U*.471,Vector3(.05,.95,.06),BLACK,.0,.53,Basis(R,-.1))
		p.box(post-B*.03+U*.385,Vector3(.05,.04,.5),BLACK)
		p.box(post+U*.62,Vector3(.05,.035,.46),BLACK)
		p.box(post+B*.19+U*.52,Vector3(.05,.2,.04),BLACK)
	p.node(stage,"Park bench")
	var speaker:=Exchange.make_actor(figures,7,3,-.47)
	var listener:=Exchange.make_actor(figures,6,9,.47)
	figures.cool=1. if winter else .0
	figures.winter=figures.cool
	DirAccess.make_dir_recursive_absolute(DIR+prefix)
	for i in 185:
		var t:=i/30.
		figures.reset()
		figures.motion.clock=t+2.
		Exchange.play(figures,speaker,t,1./30.)
		Exchange.play(figures,listener,t,1./30.,false)
		figures.show()
		var settle:=smoothstep(.0,1.81,t)*(1.-smoothstep(3.92,5.75,t))
		var look:=Vector3(-.097,.896-.18*settle,.14)
		var angle:=lerpf(-.82,.81,smoothstep(-.63,6.52,t))
		var eye:=look+Basis(U,angle)*Vector3(.0,.24+.19*settle,4.27-.949*settle)
		lens.look_at_from_position(eye,look)
		if i==0:
			for j in 4:await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_jpg(DIR+prefix+"/%04d.jpg"%i,.982)!=OK:errors+=1
		seq+=1

func test()->void:
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():prefix=args[0]
	DirAccess.make_dir_recursive_absolute(DIR)
	setup()
	if not figures.motion.enabled:
		quit(1)
		return
	if args.has("movie"):
		await seated_exchange(args.has("winter"))
	else:
		await chess_check()
		await bench_check()
	print("Seated clothing review ",seq," images, ",errors," failures")
	stage.queue_free()
	for j in 3:await process_frame
	figures=null
	quit(1 if errors else 0)
