extends "res://tests/motion_studio.gd"
## Standalone analogue of the installed pavilion table and two stools.
## Godot --path . --script res://tests/chess_studio.gd -- opening
const Pavilion=preload("res://game/residents/chess.gd")
const Game=preload("res://game/residents/chess_match.gd")
const ChessSet=preload("res://game/residents/chess_set.gd")
const Parts=preload("res://game/leisure/props.gd")
const U:=Vector3.UP
const B:=Vector3.BACK
const R:=Vector3.RIGHT
const BLACK:=Color("303237")

func table()->void:
	var p:=Parts.new()
	p.tube(Vector3.ZERO,U*.731,.129,BLACK)
	p.box(U*(.728+.077*.5),Vector3(1.15,.077,1.15),Color("f1eee0"))
	for cell in 64:
		var at:=Game.place(cell)
		if at.y>.811:p.box(at-U*.004,Vector3(.136,.008,.136),BLACK)
	for side:int in [-1,1]:
		var stool:=B*Game.SEAT*float(side)
		p.tube(stool,stool+U*.413,.104,BLACK)
		p.tube(stool+U*.404,stool+U*.465,.289,Color("e27237"),.06,.39,16)
	p.node(stage,"Enamel")

func test()->void:
	var args:=OS.get_cmdline_user_args()
	var prefix:=args[0] if not args.is_empty() else "opening"
	DirAccess.make_dir_recursive_absolute(out)
	setup()
	table()
	var kit:=ChessSet.new()
	stage.add_child(kit)
	var shot:=0
	for site in 2:
		var game:=Game.new(site)
		# Include the largest reach and a rook move on the edge.
		for k in 16:
			# Preserve the consecutive side numbers used by the contact sheets.
			var drawing:=k if k<12 else 11
			var progress:float=[.0,.141,.32,.412,.577,.725,.75,.934,.734,.583,.439,.89][drawing]
			var ply:int=[0,0,0,0,0,0,0,0,1,1,4,6][drawing]
			ply=maxi(ply,1 if site==1 else 0)
			while game.ply<ply:game.commit()
			if game.phase=="think":game.next()
			game.elapsed=progress*game.span
			game.clock=site*5.+game.ply*6.+progress*game.span
			if k>=12:
				game.phase="think"
				game.elapsed=game.span*.46
				game.attention=Vector2.ZERO
				game.clock=1.81-site*.98 if k!=13 else 6.38-site*.98
			figures.reset()
			for side in 2:
				var pos:=B*(1.-2.*side)*(Game.SEAT-Game.ADVANCE)
				var kind:int=Pavilion.ACTORS[site][side*2]
				var style:={"gaze":.0,"pitch":.0}
				if k==11 or k==14:
					game.attention[side]=1.
					style.gaze=.75 if side==0 else -.76
					style.pitch=.12
				game.pose(style,side,figures.heights[kind])
				figures.draw(pos,PI if side==0 else .0,.0,kind,Pavilion.ACTORS[site][side*2+1],Game.SIZE,.0,.0,0,true,17+side,style)
			kit.range_squared=1.
			kit.display(game)
			figures.show()
			var eye:=Vector3(-5.3,1.96,.68)
			var look:=Vector3(.0,.813,.0)
			var centre:=game.carried()+U*.097
			if drawing==0:eye=Vector3(-4.3,2.48,-3.96)
			if drawing==1:eye=Vector3(4.29,1.71,2.89)
			if drawing==2:
				eye=Vector3(-2.218,1.44,.0)
				look=Vector3(.0,.862,.422 if site==0 else -.37)
			if drawing in [3,5,8,9]:
				eye=centre+Vector3(-.737,.36,-.233)
				look=centre
			if drawing==4:
				eye=Vector3(-3.48,1.65,-2.14)
				look=Vector3(.0,.824,.0)
			if drawing==6:
				eye=Vector3(1.916,1.465,-.277)
				look=Vector3(.0,.912,.416 if site==0 else -.428)
			if drawing==7:
				eye=Vector3(3.127,3.478,-1.47)
			if drawing==10:
				eye=Vector3(1.924,1.267,.445)
				look=Vector3(.0,.948,.32)
			if k==12:
				eye=Vector3(-1.77,1.34,.154)
				look=Vector3(.0,1.08,.923)
			elif k==13:
				eye=Vector3(1.84,1.31,-.233)
				look=Vector3(.0,1.07,-.887)
			elif k==15:
				eye=Vector3(-2.141,.713,.295)
				look=Vector3(.0,.405,.993)
			lens.look_at_from_position(eye,look)
			for wait_frame in 3:await process_frame
			await RenderingServer.frame_post_draw
			var picture:=root.get_texture().get_image()
			picture.save_jpg(out+"%s_%02d.jpg"%[prefix,site*12+k if k<12 else 24+site*4+k-12],.981)
			shot+=1
	stage.queue_free()
	for k in 6:await process_frame
	figures=null
	for k in 4:await process_frame
	await RenderingServer.frame_post_draw
	print("Rendered ",shot," chess studies")
	quit()
