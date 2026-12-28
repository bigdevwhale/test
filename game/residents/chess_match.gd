extends RefCounted
## Two small opening studies. The players keep their prepared positions
## between lines, walking the pieces back by legal moves, never respawning.
const ROOK:=0
const KNIGHT:=1
const BISHOP:=2
const QUEEN:=3
const KING:=4
const PAWN:=5
const TYPES:=[ROOK,KNIGHT,BISHOP,QUEEN,KING,BISHOP,KNIGHT,ROOK,PAWN,PAWN,PAWN,PAWN,PAWN,PAWN,PAWN,PAWN]
const GRIP:=[.086,.12,.116,.122,.122,.069]
const HEIGHT:=[.105,.124,.135,.147,.162,.089]
const CELL:=.136
const SEAT:=1.236
const ADVANCE:=.168
const SIZE:=.465/.45
const START:=[
	"c2c4 e7e5 g2g3 g7g6 d2d3 d7d6 b2b3 b7b6 e2e3 f7f5",
	"d2d4 d7d5 c2c4 c7c6 b2b3 g7g6 e2e3 e7e6 g2g3 b7b6"]
# The second half of a line is also legal play. Always White to move
# at the start of a variation. The king's file stays closed in both studies.
const LINES:=[
	["g1f3 b8d7 f1g2 c8b7 b1c3 d8e7 d1c2 f8g7 c1b2 g8f6 a1b1 a8b8 " +
	"f3g1 e7d8 b1a1 b8a8 g2f1 f6g8 c2d1 d7b8 c3b1 b7c8 b2c1 g7f8",
	"d1f3 d8f6 b1d2 b8c6 c1b2 c8b7 f1g2 f8g7 g1e2 g8e7 " +
	"e2g1 c6b8 g2f1 e7g8 f3d1 g7f8 d2b1 f6d8 b2c1 b7c8"],
	["b1d2 b8d7 f1g2 f8g7 d1c2 d8c7 g1f3 g8f6 c1b2 c8b7 " +
	"g2f1 c7d8 f3g1 f6g8 c2d1 g7f8 b2c1 d7b8 d2b1 b7c8",
	"b1c3 g8f6 d1d2 f8g7 g1e2 b8d7 c1b2 d8e7 a1b1 c8b7 " +
	"d2d1 e7d8 b1a1 d7b8 c3b1 g7f8 e2g1 f6g8 b2c1 b7c8"]]
const U:=Vector3.UP
const B:=Vector3.BACK
var site:=0
var line:=0
var ply:=0
var phase:="think"
var elapsed:=.0
var span:=.0
var clock:=.0
var record:=PackedStringArray()
var squares:=PackedInt32Array()
var active:=-1
var source:=Vector3.ZERO
var goal:=Vector3.ZERO
var previous_target:=Vector3.ZERO
var attention:=Vector2.ZERO

func _init(index:int)->void:
	site=index
	for side in 2:
		for i in 16:
			var rank:=i>>3
			squares.append((7-rank if side==1 else rank)*8+(i&7))
	for move in START[site].split(" "):
		squares[squares.find(square(move))]=square(move,2)
	record=LINES[site][line].split(" ")
	plan()
	# Different groups should not reach forward in lockstep.
	if site==1:
		commit()
		clock=4.78
		elapsed=span*.87

static func square(move:String,index:=0)->int:
	return move.unicode_at(index)-97+8*(move.unicode_at(index+1)-49)

static func place(cell:int)->Vector3:
	# White sits on the +Z side with its left rook on the dark a1 tile.
	# Iron inlays stand nine millimetres above the painted table.
	var file:=cell&7
	var rank:=cell>>3
	return Vector3((3.5-file)*CELL,.814 if (file+rank)%2==0 else .805,(3.5-rank)*CELL)

func plan()->void:
	var move:=record[ply]
	previous_target=goal
	active=squares.find(square(move))
	source=place(square(move))
	goal=place(square(move,2))
	if previous_target==Vector3.ZERO:previous_target=source
	phase="think"
	elapsed=.0
	span=1.62+3.94*fposmod(.628*ply+.257*site+.313*line+.143,1.)

func commit()->void:
	squares[active]=square(record[ply],2)
	ply+=1
	if ply==record.size():
		phase="pause"
		active=-1
		elapsed=.0
		span=9.27+4.47*site+.92*line
	else:plan()

func next()->void:
	if phase=="pause":
		line=(line+1)%LINES[site].size()
		record=LINES[site][line].split(" ")
		ply=0
		plan()
	elif phase=="think":
		phase="move"
		elapsed=.0
		span=3.47+source.distance_to(goal)*1.32+.34*fposmod(ply*.613+site*.571,1.)
	else:commit()

func advance(white,black,dt:float)->void:
	clock+=dt
	var pause:=false
	for side in 2:
		var a=white if side==0 else black
		var speaking:bool=a.held_for>.0 or a.greet_left>.0 or a.speak_for>.0
		var contact:=1. if speaking else (.48 if a.aware>.0 else .0)
		attention[side]=lerpf(attention[side],contact,1.-exp(-dt*(6.6 if speaking else 4.2)))
		pause=pause or speaking
	# Finish placing a piece already in the air before turning to listen.
	if pause:
		if phase!="move":return
		if elapsed<.14*span:
			# The hand has not reached the home row yet. Lower it slowly
			# instead of freezing a raised wrist throughout a conversation.
			elapsed=maxf(.0,elapsed-dt)
			return
	elapsed+=dt
	if elapsed>=span:
		var previous:=elapsed-span
		next()
		elapsed=previous

func fraction()->float:
	return clampf(elapsed/span,.0,1.) if phase=="move" else .0

func carried()->Vector3:
	if active<0:return goal
	var t:=fraction()
	var travel:=smoothstep(.495,.665,t)
	var rise:=smoothstep(.431,.542,t)*(1.-smoothstep(.614,.725,t))
	var lift:=.171 if TYPES[active&15]==KNIGHT else .091
	var pos:=source.lerp(goal,travel)
	return pos+U*(rise*(lift+.016*sin(PI*travel)))

func hand_side(side:int)->float:
	var x:=(source.x+goal.x)*(.5 if side==1 else -.5)
	return -1. if x<.0 else 1.

func seat_space(point:Vector3,side:int)->Vector3:
	var sign_z:=1. if side==1 else -1.
	return Vector3(sign_z*point.x,point.y,SEAT-ADVANCE+sign_z*point.z)/SIZE

func pose(style:Dictionary,side:int,height:float)->void:
	var t:=fraction()
	var active_turn:=(ply&1)==side and phase!="pause"
	var moving:=active_turn and phase=="move"
	var work:=smoothstep(.0,.202,t)*(1.-smoothstep(.806,1.,t)) if moving else .0
	var mind:=clock+side*2.6+site*.98
	var considering:=1.-smoothstep(.1,.63,work)
	var listen:=attention[side]*considering
	var glance:=.42*attention[side]*(1.-considering)
	var notice:=maxf(listen,smoothstep(.27,.58,cos(mind*1.14)) if phase=="pause" else .0)
	var stature:=height/1.748
	var here:=seat_space(carried(),side)
	var away:=seat_space(goal,side)
	var check:=here.lerp(away,.31+.29*sin(mind*1.28))
	if phase=="think":check=seat_space(previous_target,side).lerp(check,smoothstep(.0,.47,elapsed))
	elif phase=="pause":check=away
	var lean:=lerpf(.152+.034*sin(mind*1.62),.043,notice)
	var s:=hand_side(side)
	var target:=here+U*float(GRIP[0 if active<0 else TYPES[active&15]])/SIZE
	var reach:=smoothstep(.068,.325,t)*(1.-smoothstep(.805,.953,t)) if moving else .0
	var launch:=smoothstep(.31,.391,t)*(1.-smoothstep(.767,.845,t)) if moving else .0
	var bow:=clampf(.375+.927*(target.z-.468)+(.993-stature)*1.37,.32,.837)
	style.mode="chess"
	style.sit=1.
	style.lean=lerpf(lean,bow,reach)
	style.twist=lerpf(.032*sin(mind*1.83),-s*.213,reach)
	style.gaze=lerpf(atan2(check.x,check.z)+.058*sin(mind*1.74),float(style.get("gaze",.0)),maxf(notice,glance))
	style.pitch=lerpf(-.367-.034*sin(mind*.97),float(style.get("pitch",.0))+.097,notice)
	if phase=="pause":style.smile=maxf(float(style.get("smile",.0)),.52*notice)
	for hand in 2:
		var sign_x:=1. if hand==0 else -1.
		var left:=hand==0
		var palm:=Vector3(sign_x*.136*stature,.45+.219*stature,.247*stature)
		var pointing:=Vector3(-.2*sign_x,-.22,.93)
		var axis:=Vector3(-sign_x,.53,.0)
		var elbow:=Vector3(.58*sign_x,-.84,-.99)
		var grip:=.22
		if moving and s==sign_x:
			# Pass over the edge rather than drawing a straight line from
			# the knee through the table and the home row.
			var gate:=Vector3(s*.279,1.051,.332)
			var raised:=smoothstep(.0,.148,t)*(1.-smoothstep(.836,1.,t))
			var outward:=smoothstep(.135,.308,t)*(1.-smoothstep(.808,.952,t))
			palm=palm.lerp(gate,raised).lerp(target+U*(.126*(1.-launch)),outward)
			var guard:=1.-smoothstep(.066,.173,absf(target.x))
			pointing=pointing.lerp(Vector3(-(.097+.161*guard)*s,-.69,.75),work)
			axis=axis.lerp(Vector3(-s*.792,.586,.225),work)
			grip=lerpf(grip,.735,smoothstep(.371,.43,t)*(1.-smoothstep(.725,.783,t)))
			var carrying:=smoothstep(.918,1.029,palm.y)
			var beyond:=smoothstep(.644,.81,palm.z)
			var outward_elbow:=Vector3(s*(1.021+.102*guard+.123*carrying),.59-1.094*carrying+beyond*.646*(1.-carrying)+.137*guard,-.249)
			var frame:=Basis(U,style.twist)*Basis(Vector3.RIGHT,style.lean)
			var lift_arm:=smoothstep(.058,.313,t)*(1.-smoothstep(.774,.995,t))
			elbow=elbow.lerp(frame.transposed()*outward_elbow,lift_arm)+Vector3.RIGHT*s*(.674*sin(PI*lift_arm))
		elif (hand+site+side)%2==0:
			# The waiting player sometimes brings knuckles to the chin.
			var pondering:=smoothstep(.28,.92,sin(mind*.87))*considering*(1.-notice)
			pondering*=smoothstep(.0,.83,elapsed)*(1.-smoothstep(span-.91,span,elapsed))
			var chin:=.184 if site==1 and side==0 else .212
			palm=palm.lerp(Vector3(sign_x*.065,.45+.601*stature,chin*stature),pondering)
			pointing=pointing.lerp(Vector3(-.694*sign_x,.88,-.055),pondering)
			axis=axis.lerp(Vector3(-.11*sign_x,.29,.943),pondering)
			grip+=.768*pondering
		style["trade_l" if left else "trade_r"]=palm
		style["forward_l" if left else "forward_r"]=pointing
		style["axis_l" if left else "axis_r"]=axis
		style["grip_l" if left else "grip_r"]=grip
		style["radius_l" if left else "radius_r"]=.023+.008*work if moving and s==sign_x else .023
		style["elbow_l" if left else "elbow_r"]=elbow
