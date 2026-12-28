extends Node3D
## A broom or pusher, its ground contact and the separate high-visibility vest.
const Parts = preload("res://game/leisure/props.gd")
const Pose = preload("res://game/residents/keepers_pose.gd")
const Ground = preload("res://game/residents/keepers_ground.gd")
const U := Vector3.UP
const R := Vector3.RIGHT
const B := Vector3.BACK
const O := Vector3.ZERO
const BEECH := Color("bd8550")
const LIGHT := Color("d9a968")
const RUBBER := Color("283235")
const DARK := Color("142930")
const METAL := Color("94a4a5")
const BLUE := Color("23758a")
const RED := Color("b34623")

var seen := false
var detail := true
var models
var kind := 0
var who := -1
var yaw := .0
var winter := false
var hands:Dictionary
var vest := MultiMeshInstance3D.new()
var pole:MeshInstance3D
var edge:MeshInstance3D
var ground:Ground


func handle(p:Parts,snow:bool,accent:Color) -> void:
	var length := Pose.HANDLE
	var wood := BEECH if not snow else Color("ad8054")
	p.tube(O,U*length,.0159,wood,.0,.718,14,.0144)
	for i in 5:
		var s := float(i)*TAU/5.
		var v := R*cos(s)+B*sin(s)
		p.tube(U*.19+v*.0158,U*(.74+.061*i)+v*.0151,.00052,LIGHT,.0,.82,4)
	p.tube(U*.004,U*.141,.024,accent,.19,.53,14,.017)
	p.band(U*.129,U,.019,.011,METAL,.77,.34,14)
	p.band(U*.065,B,.004,.046,METAL,.7,.41,8)
	# Ribbed foam at the top and the leather thong in the end cap.
	var top := length-.071
	p.band(U*top,U,.0169,.133,RUBBER,.0,.82,14)
	for i in 9:p.band(U*(length-.014-i*.013),U,.0175,.0029,DARK,.0,.84,12)
	p.band(U*(length-.144),U,.0176,.009,accent,.11,.44,14)
	p.band(U*length,U,.0171,.01,accent,.13,.42,14)
	p.ellipsoid(U*(length+.005),Vector3(.016,.006,.016),RUBBER,.0,.76,Basis.IDENTITY,12,4)
	p.band(U*.832,U,.0165,.045,accent,.11,.55,14)
	p.band(U*.806,U,.0167,.01,Color("d4d7bf"),.21,.46,14)


func broom(p:Parts,accent:Color) -> void:
	p.box(-U*.015,Vector3(.074,.029,.393),BEECH,.0,.76)
	p.box(-U*.003,Vector3(.076,.009,.396),LIGHT,.0,.69)
	for s in [-1,1]:
		p.box(Vector3(.0,-.013,.191*s),Vector3(.077,.032,.019),accent,.12,.43)
		p.tube(U*.031,B*(.076*s),.0062,METAL,.66,.42,8)
		p.bolt(B*(.076*s)+U*.002,U,.007)
	var rng := RandomNumberGenerator.new()
	rng.seed = 13249
	var colours := [Color("82633f"),Color("aa8151"),Color("785238"),Color("a99267")]
	# Dense tufts are separate tapered bundles. The tips flare out just
	# enough to meet each other at the ground as the bristles flex.
	for i in 23:
		for j in 4:
			var start := Vector3((j-1.5)*.016,-.026,(i-11)*.0164)
			var end := Vector3(start.x*1.52,-Pose.BROOM+rng.randf_range(.0,.004),start.z*1.086)
			var colour:Color = colours[(i+j*3)%4]
			p.tube(start,end,.008,colour,.0,.92,6,.012)
			if j==0 or j==3:
				var fine := end+R*(.011 if j==3 else -.011)
				p.tube(start+R*(.008 if j==3 else -.008),fine,.0023,LIGHT,.0,.89,4,.0012)
	p.tube(O,U*.021,.031,accent,.32,.61,12,.023)


func curve_point(x:float,t:float) -> Vector3:
	return Vector3(x,lerpf(-Pose.SHOVEL,.146,t),Pose.SOCKET-.249*t+.139*t*t+.029*pow(absf(x)/.224,6.))


func shovel(p:Parts,accent:Color) -> void:
	for side in [-1,1]:
		var begin := p.p.size()
		for i in 19:
			var x := -.224+i*(.448/18.)
			for j in 14:
				var t := j/13.
				var q := curve_point(x,t)
				var dx := curve_point(x+.001,t)-q
				var dy := curve_point(x,t+.001)-q
				var normal := dx.cross(dy).normalized()*float(side)
				p.append(q+normal*.0027,normal,accent if j>1 else DARK,Vector2(.523,.095))
				if i>0 and j>0:
					var v := begin+i*14+j
					if side>0:p.face(v-15,v-1,v,v-14)
					else:p.face(v-14,v,v-1,v-15)
	for i in 7:
		var points:Array = []
		var x := (i-3)*.073
		for j in 9:points.append(curve_point(x,.087+j*(.913/8.))-B*(.0079 if i%3==0 else .0055))
		p.curve(points,.0073 if i%3==0 else .0047,accent.darkened(.18),.0,.62,6)
		p.bolt(curve_point(x,.093)+B*.003,B,.0048)
	p.box(curve_point(.0,.015),Vector3(.444,.018,.009),METAL,.78,.34,Basis(R,-.76))
	p.tube(curve_point(-.218,1.),curve_point(.218,1.),.0081,accent,.07,.53,10)
	p.tube(U*.026,B*.09-U*.018,.032,DARK,.21,.6,12,.024)
	p.tube(U*.025,curve_point(.0,.673)-B*.015,.022,accent,.07,.53,10,.013)
	for s in [-1,1]:
		p.tube(O,curve_point(.129*s,.65)-B*.006,.0118,DARK,.13,.57,8,.008)
		p.tube(curve_point(.221*s,.0),curve_point(.221*s,.58),.009,accent,.02,.56,8)


func build(location:Transform3D,figures,a) -> void:
	name = "Дворник"
	transform = location
	models = figures
	who = a.get_instance_id()
	kind = a.kind
	vest.name = "Сигнальный жилет"
	add_child(vest)


func equip(snow:bool) -> void:
	if pole:
		pole.hide()
		edge.hide()
		ground.hide()
		pole.queue_free()
		edge.queue_free()
		ground.queue_free()
	var accent := BLUE if kind%3 else RED
	winter = snow
	var pieces := Parts.new()
	handle(pieces,snow,accent)
	pole = pieces.node(self,"Черенок")
	if snow:shovel(pieces,accent)
	else:broom(pieces,accent)
	edge = pieces.node(self,"Лопата" if snow else "Щётка")
	ground = Ground.new()
	add_child(ground)
	ground.build(snow,kind)


func offer(style:Dictionary,turn:float,distance_squared:float) -> void:
	seen = true
	yaw = turn
	hands = style
	hands.erase("contact_l")
	hands.erase("contact_r")
	detail = distance_squared<441.


func attach(pose:Pose,vests) -> void:
	seen = false
	var held := hands.has("contact_l") and hands.has("contact_r")
	if not held:
		# If the matrix atlas is full this frame, row zero belongs to the
		# plain idle pose. Neither glove should read it as an arm transform.
		vest.hide()
		if pole:
			pole.hide()
			edge.hide()
			ground.hide()
		hands = {}
		return
	vests.wear(vest,models,who,kind)
	if not pole or winter!=pose.snow:equip(pose.snow)
	pole.show()
	edge.show()
	ground.visible = detail
	vest.set_instance_shader_parameter("grip_high",hands.contact_l)
	vest.set_instance_shader_parameter("grip_low",hands.contact_r)
	var hub := pose.socket(hands,yaw)
	pole.transform = Transform3D(Parts.axes(pose.shaft),hub)
	var swivel := .113*pose.stroke-.05
	var frame := pose.surface*Basis(U,swivel)
	if winter:
		frame*=Basis(R,-.206*pose.cast)
	else:
		frame.y.x-=.132*pose.pressure*sin(PI*pose.stroke)
	edge.transform = Transform3D(frame,hub)
	if detail:ground.move(pose)
	hands = {}
