extends SceneTree
## Standalone probe, no town build. Run Godot --headless --path . --script res://tests/chess.gd
const Game=preload("res://game/residents/chess_match.gd")
const Pavilion=preload("res://game/residents/chess.gd")
const ChessSet=preload("res://game/residents/chess_set.gd")
const Figures=preload("res://game/citizens.gd")
const Poses=preload("res://tests/motion.gd")
const U:=Vector3.UP
var figures:=Figures.new()
var failures:=0
var count:=0
var poses:=0
var contact:=.0
var worst:=""
var board_gap:=1.
var arm_gap:=1.
var discontinuity:=.0
var closest:=""
var jumps:=""
var head_gap:=1.
var piece_gap:=1.
var elbow_below:=1.
var nearest_face:=""
var high_elbow:=""
var wrist_angle:=.0
var bend_key:=""

func _initialize()->void:
	call_deferred("test")

func check(ok:bool,reason:String)->void:
	if ok:return
	if failures<10:push_error(reason)
	failures+=1

static func can_reach(cells:PackedInt32Array,id:int,goal:int,capture:=false)->bool:
	var source:=cells[id]
	var dx:=(goal&7)-(source&7)
	var dz:=(goal>>3)-(source>>3)
	var ax:=absi(dx)
	var az:=absi(dz)
	if ax+az==0:return false
	match Game.TYPES[id&15]:
		Game.KNIGHT:return ax*az==2
		Game.PAWN:
			var front:=1 if id<16 else -1
			if capture:return ax==1 and dz==front
			if ax!=0:return false
			if dz==front:return true
			return dz==front*2 and source>>3==(1 if id<16 else 6) and not cells.has(source+8*front)
		Game.BISHOP:
			if ax!=az:return false
		Game.ROOK:
			if ax*az!=0:return false
		Game.QUEEN:
			if ax*az!=0 and ax!=az:return false
		Game.KING:return maxi(ax,az)==1
	for step in range(1,maxi(ax,az)):
		if cells.has(source+step*(signi(dx)+8*signi(dz))):return false
	return true

func legal(cells:PackedInt32Array,move:String,side:int)->void:
	var source:=Game.square(move)
	var goal:=Game.square(move,2)
	var id:=cells.find(source)
	check(id>=0 and id>>4==side,"Wrong player "+move)
	if id<0:return
	check(not cells.has(goal) and can_reach(cells,id,goal),"Blocked or illegal "+move)
	cells[id]=goal
	var king:=cells[side*16+4]
	for k in 16:
		var enemy:=(1-side)*16+k
		check(not can_reach(cells,enemy,king,true),"King left in check "+move)

func sweep(game:Game,season:int)->void:
	var side:=game.ply&1
	var kind:int=Pavilion.ACTORS[game.site][side*2]
	var hand:=0 if game.hand_side(side)>0 else 1
	var coordinate:="contact_l" if hand==0 else "contact_r"
	var radius:="radius_l" if hand==0 else "radius_r"
	var m:=figures.motion
	var last_elbow:=Vector3.ZERO
	var last_palm:=Vector3.ZERO
	figures.reset()
	figures.cool=1. if season==1 else .0
	for step in range(81):
		var progress:=step/80.
		game.elapsed=game.span*progress
		game.clock=game.ply*6.+progress*game.span
		m.clock=game.clock+game.line*31.7+season*13.4
		var style:={}
		game.pose(style,side,figures.heights[kind])
		figures.draw(Vector3.ZERO,.0,.0,kind,3,game.SIZE,.0,.0,0,true,17,style)
		poses+=1
		var pivot:=U*m.states.get_pixel(21,m.row).b
		var turn:=Basis(U,style.twist)*Basis(Vector3.RIGHT,style.lean)
		var upper:=m.joints[m.bind+hand*3+1]
		var forearm:=m.joints[m.bind+hand*3+2]
		var elbow:=pivot+turn*(Poses.posed(m,hand*3+1,upper)-pivot)
		var wrist:=pivot+turn*(Poses.posed(m,hand*3+2,forearm)-pivot)
		var palm:Vector3=style[coordinate]
		var key:="%s actor %d ply %d at %.3f"%[game.record[game.ply],kind,game.ply,progress]
		check(wrist.is_finite() and elbow.is_finite() and palm.is_finite(),"Invalid arm "+key)
		for arm in 2:
			var joint:=m.bind+arm*3
			var lower:=Poses.posed(m,arm*3+1,m.joints[joint+1])
			var end:=Poses.posed(m,arm*3+2,m.joints[joint+2])
			var fingers:=Poses.posed(m,arm*3+2,m.joints[joint+2]-U*.13)
			var bend:=rad_to_deg((end-lower).angle_to(fingers-end))
			if bend>wrist_angle:
				wrist_angle=bend
				bend_key=key+" arm "+str(arm)
		var skull:=pivot+turn*(m.carried(4,m.joints[m.bind+7])-pivot)
		var face:=skull+Vector3(.0,.065,.045)*m.stature
		# Conservative contact envelopes for cheek, palm and sleeve.
		var gap_hand:=face.distance_to(Geometry3D.get_closest_point_to_segment(face,wrist,palm))-.172*m.stature
		if gap_hand<head_gap:
			head_gap=gap_hand
			nearest_face=key
		if face.y-elbow.y<elbow_below:
			elbow_below=face.y-elbow.y
			high_elbow=key
		var current:=game.carried()
		var cell:=game.seat_space(current,side)
		piece_gap=minf(piece_gap,face.distance_to(Geometry3D.get_closest_point_to_segment(face,cell,cell+U*float(Game.HEIGHT[Game.TYPES[game.active&15]])))-.146*m.stature)
		if step>0:
			var change:=maxf(last_elbow.distance_to(elbow),last_palm.distance_to(palm))
			if change>discontinuity:
				discontinuity=change
				jumps=key
		last_elbow=elbow
		last_palm=palm
		for i in 12:
			var at:=elbow.lerp(wrist,i/11.)*game.SIZE
			if at.z>=game.SEAT-game.ADVANCE-.605:board_gap=minf(board_gap,at.y-.814-.04)
		if progress>=.391 and progress<=.766:
			# Recover the point from the actual skin matrices and map it into
			# the board frame independently of the motion's contact value.
			var facing:=1. if side==1 else -1.
			var s:=1. if hand==0 else -1.
			var grip:=m.joints[m.bind+6]
			grip.x*=-s
			grip+=Vector3(-s*float(style[radius]),.005,.0)*m.stature
			var actual:=(pivot+turn*(Poses.posed(m,hand*3+2,grip)-pivot))*game.SIZE
			var on_board:=Vector3(facing*actual.x,actual.y,facing*(actual.z-game.SEAT+game.ADVANCE))
			var goal:=current+U*float(Game.GRIP[Game.TYPES[game.active&15]])
			var error:=on_board.distance_to(goal)
			if error>contact:
				contact=error
				worst=key
		if progress>.18 and progress<.96:
			for i in 32:
				if i==game.active:continue
				var at:=game.seat_space(game.place(game.squares[i]),side)
				var h:=float(Game.HEIGHT[Game.TYPES[i&15]])/game.SIZE
				var closest_point:=Geometry3D.get_closest_points_between_segments(elbow,wrist,at,at+U*h)
				var gap:=closest_point[0].distance_to(closest_point[1])*game.SIZE-.056
				if gap<arm_gap:
					arm_gap=gap
					closest=key+" near "+str(i)
				var obstacle:=game.place(game.squares[i])
				if Vector2(current.x-obstacle.x,current.z-obstacle.z).length()>.082:continue
				check(current.y>=obstacle.y+h*game.SIZE-.001,"Pieces touch "+key)
	# Fully withdraw before applying the next move.
	game.elapsed=game.span

func interruptions()->void:
	var game:=Game.new(0)
	var white:={"held_for":.0,"greet_left":1.,"speak_for":.0,"aware":.0}
	var black:={"held_for":.0,"greet_left":.0,"speak_for":.0,"aware":.0}
	game.next()
	game.elapsed=.076*game.span
	var source:=game.carried()
	for i in 12:game.advance(white,black,.042)
	check(game.elapsed==.0 and game.carried()==source and game.attention.x>.91,"Visitor before the lift")
	game.elapsed=.574*game.span
	var goal:=game.goal
	var piece:=game.active
	var previous:=game.carried()
	for i in 90:
		game.advance(white,black,.042)
		var at:=game.carried() if piece==game.active else Game.place(game.squares[piece])
		check(previous.distance_to(at)<.079,"Piece jumped when greeted")
		previous=at
	check(previous==goal and game.ply==1 and game.phase=="think" and game.elapsed<.042,"Did not wait after placing a piece")
	white.greet_left=.0
	for i in 33:game.advance(white,black,.042)
	check(game.elapsed>1. and game.attention.x<.01,"Did not resume after greeting")

func test()->void:
	interruptions()
	var stage:=Node3D.new()
	root.add_child(stage)
	figures.build(stage)
	for site in 2:
		var game:=Game.new(site)
		var expected:=PackedInt32Array()
		for side in 2:
			for i in 16:expected.append((i&7)+8*((i>>3) if side==0 else 7-(i>>3)))
		var white:={"held_for":.0,"greet_left":1.,"speak_for":.0,"aware":.0}
		var black:={"held_for":.0,"greet_left":.0,"speak_for":.0,"aware":.0}
		var old:=game.elapsed
		game.advance(white,black,.33)
		check(game.elapsed==old and game.attention.x>.73,"No pause on greeting")
		game.attention=Vector2.ZERO
		var starter:PackedStringArray=Game.START[site].split(" ")
		for i in starter.size():legal(expected,starter[i],i&1)
		var initial:=expected.duplicate()
		if game.ply>0:legal(expected,game.record[0],0)
		check(expected==game.squares,"Incorrect start")
		game.squares=initial.duplicate()
		game.ply=0
		game.plan()
		var kit:=ChessSet.new()
		stage.add_child(kit)
		for line in 2:
			expected=initial.duplicate()
			for i in game.record.size():
				check(game.phase=="think" and game.ply==i,"Out of sequence")
				game.next()
				legal(expected,game.record[i],i&1)
				for season in 2:sweep(game,season)
				kit.range_squared=1. if i%2==0 else 159.
				kit.display(game)
				game.next()
				check(game.squares==expected,"Pieces misplaced")
				count+=1
			check(game.phase=="pause" and game.squares==initial,"Did not restore prepared position")
			game.next()
		kit.range_squared=512.
		kit.display(game)
		check(kit.detail==0 and kit.slots.size()==32,"LOD change")
	print("Chess ",count," legal plies ",poses," poses; grip ",contact*1000.," mm ",worst)
	print("Board clearance ",board_gap*1000.," mm; arm clearance ",arm_gap*1000.," mm ",closest,"; 1/80 step ",discontinuity*1000.," mm ",jumps)
	print("Face gap ",head_gap*1000.," mm ",nearest_face,"; piece ",piece_gap*1000.," mm; elbow below ",elbow_below*1000.," mm ",high_elbow)
	print("Wrist flexion ",wrist_angle," degrees ",bend_key)
	check(head_gap>.0 and piece_gap>.0,"Hand or piece at the face")
	check(wrist_angle<45.,"Overextended wrist")
	check(contact<.003,"Grip does not track piece")
	check(board_gap>-.006,"Forearm through board")
	check(arm_gap>.0,"Forearm through neighbouring piece")
	check(discontinuity<.116,"Abrupt movement")
	stage.free()
	quit(1 if failures>0 else 0)
