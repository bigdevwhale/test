extends Control
## The corner map. North turns with the view, the goal stays on the rim when it
## is further than the frame, and the way there is one amber line.
## The city is drawn once in metres; walking only moves and turns that drawing.
const S:=preload("res://game/ui/summer.gd")
const Ink:=preload("res://game/ui/driving_ink.gd")
const Plan:=preload("res://game/cartography.gd")
const Program:=preload("res://game/stories/program.gd")
const WIDE:=284.
const TALL:=284.
const STRIP:=42.
const HUB:=Vector2(WIDE*.5,TALL*.57)
const COVER:=520.
var host
var mask:=Panel.new()
var spin:=Control.new()
var ground:=ColorRect.new()
var town:=Node2D.new()
var trace:=Control.new()
var bezel:=Control.new()
var frame:=Control.new()
var mat:=ShaderMaterial.new()
var plan:={}
var here:=Vector2.ZERO
var turn:=.0
var body:=.0
var zoom:=1.75
var goal:=Vector2.INF
var goal_name:=""
var goal_kind:=""
var way:=PackedVector2Array()
var far:=-1.
var goal_text:=""
var elapsed:=.0

func setup(context)->void:
	host=context
	name="Minimap"
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	size=Vector2(WIDE,TALL+STRIP)
	add_child(mask)
	mask.size=Vector2(WIDE,TALL)
	mask.clip_children=CanvasItem.CLIP_CHILDREN_AND_DRAW
	mask.add_theme_stylebox_override("panel",disc())
	mask.add_child(spin)
	spin.position=HUB
	spin.add_child(ground)
	ground.size=Vector2.ONE*COVER
	ground.position=-ground.size*.5
	spin.add_child(town)
	town.draw.connect(func()->void:Plan.draw_plan(town,plan,1.35))
	mask.add_child(trace)
	trace.draw.connect(draw_trace)
	add_child(bezel)
	add_child(frame)
	bezel.draw.connect(draw_bezel)
	frame.draw.connect(draw_frame)
	for c:Control in [mask,spin,ground,trace,bezel,frame]:c.mouse_filter=Control.MOUSE_FILTER_IGNORE
	get_parent_control().resized.connect(place)
	place()
	modulate.a=.0
	hide()
	# Subtitles darken the lower edge. The map stays clear above that.
	get_parent_control().move_child.call_deferred(self,-1)

static func disc()->StyleBoxFlat:
	var style:=S.UI.fill(S.NIGHT,int(WIDE*.5))
	style.corner_detail=24
	return style

func place()->void:
	var area:=get_parent_control().size
	var k:=clampf(minf(area.x/1660.,area.y/1020.),.62,1.)
	scale=Vector2.ONE*k
	position=Vector2(30.*k,area.y-(TALL+STRIP+22.)*k).round()

func allowed()->bool:
	if not host.walker.active or host.outing.hidden:return false
	var film=host.get("cinema")
	if film and is_instance_valid(film.post):
		if film.post.open or (film.post.display>.0 and film.post.delay<=.0):return false
		var slip=film.compass.pocket
		if slip.signature!="" and slip.flashed and not slip.hide and slip.elapsed<11.:return false
	return true

func screen(p:Vector2)->Vector2:
	return HUB+((p-here)*zoom).rotated(turn)

## Whatever the player is following now, in the order the game itself uses.
func seek()->void:
	goal=Vector2.INF
	goal_name=""
	goal_kind=""
	way=PackedVector2Array()
	far=-1.
	var tips=host.people.social.tips
	var film=host.get("cinema")
	var car:bool=host.outing.mode=="car"
	if tips.active!="" and tips.track.is_finite():
		goal=tips.track
		goal_name=tips.active
		goal_kind="film" if goal_name.begins_with("Август · ") else "pin"
		if car and host.outing.route.state=="road":
			way=ahead(host.outing.route.path)
			far=host.outing.route.distance+host.outing.route.walk
		if goal_kind=="pin" or car:
			if far<.0:far=here.distance_to(goal)
			goal_name=goal_name.trim_prefix("Август · ")
			return
	if not film:return
	if film.journal.pier:
		goal=film.LAND
		goal_name=film.Home.PIER
		goal_kind="film"
		far=here.distance_to(goal)
	elif film.journal.sill:
		goal=film.House.SPOT
		goal_name=film.Home.SILL
		goal_kind="film"
		far=here.distance_to(goal)
	elif film.journal.active!="":
		var place_:Dictionary=film.location(film.journal.active)
		goal=place_.at
		goal_name=place_.name
		goal_kind="film"
		way=ahead(film.path.route)
		far=film.path.distance if film.compass.distance>=.0 else here.distance_to(goal)

func ahead(path:PackedVector2Array)->PackedVector2Array:
	if path.size()<2:return PackedVector2Array()
	var best:=INF
	var index:=1
	var foot:=path[0]
	for i in range(1,path.size()):
		var q:=Geometry2D.get_closest_point_to_segment(here,path[i-1],path[i])
		var d:=q.distance_squared_to(here)
		if d<best:
			best=d
			index=i
			foot=q
	var rest:=PackedVector2Array([here,foot])
	rest.append_array(path.slice(index))
	return rest

func _process(dt:float)->void:
	if not host or not is_instance_valid(host.get("walker")) or not get_parent_control().is_visible_in_tree():return
	var show_:=allowed()
	modulate.a=move_toward(modulate.a,1. if show_ else .0,dt*4.5)
	visible=modulate.a>.004
	if not visible:return
	if plan.is_empty():
		plan=Plan.survey_city(host.world)
		Plan.ground_material(mat,host.world)
		ground.material=mat
		mat.set_shader_parameter("slate",1.)
		town.queue_redraw()
	elapsed+=dt
	var w:Walker=host.walker
	here=Town.v2(w.position)
	var look:=Town.v2(-w.cam.global_basis.z)
	if look.length_squared()>.0001:turn=-atan2(look.x,-look.y)
	var mode:String=host.outing.mode
	var wanted:=1.75
	body=.0
	if mode=="car":
		body=turn-host.outing.drive.heading
		wanted=lerpf(1.2,.72,clampf(absf(host.outing.drive.speed)/20.,.0,1.))
	elif mode=="bus":wanted=.85
	elif mode=="bike":wanted=1.35
	zoom=lerpf(zoom,wanted,1.-exp(-dt*1.6))
	seek()
	spin.rotation=turn
	# A little quieter after dark.
	var dusk:=clampf(host.sky.night if host.get("sky") else .0,.0,1.)
	var tone:=Color.WHITE.lerp(Color("b9bcc2"),dusk)
	town.modulate=tone
	mat.set_shader_parameter("lamp",Vector3(tone.r,tone.g,tone.b))
	bezel.queue_redraw()
	town.scale=Vector2.ONE*zoom
	town.position=-here*zoom
	mat.set_shader_parameter("focus",here)
	mat.set_shader_parameter("span",ground.size/zoom)
	trace.queue_redraw()
	var words:="" if goal_name.is_empty() else goal_name+"|"+Ink.distance(far)
	if words!=goal_text:
		goal_text=words
		frame.queue_redraw()

func rim(p:Vector2,inset:=24.)->Vector2:
	# Slide along the line of sight, so the badge still shows the bearing.
	var c:=Vector2.ONE*WIDE*.5
	var reach:=WIDE*.5-inset
	if p.distance_to(c)<=reach:return p
	var d:=HUB.direction_to(p)
	var o:=HUB-c
	var b:=o.dot(d)
	return HUB+d*(-b+sqrt(maxf(.0,b*b-o.length_squared()+reach*reach)))

func badge(p:Vector2,film:bool,r:float,strong:bool)->void:
	trace.draw_circle(p+Vector2(0,1.5),r+2.5,Color("0c0c0c",.6),true,-1.,true)
	trace.draw_circle(p,r+1.5,S.LIGHT if strong else Color(S.LIGHT,.7),true,-1.,true)
	trace.draw_circle(p,r,S.SUN if strong else Color("4b5157"),true,-1.,true)
	if film:
		for i in 5:trace.draw_circle(p+Vector2.from_angle(i*TAU/5.-PI*.5)*r*.52,r*.2,S.LIGHT,true,-1.,true)
	else:trace.draw_circle(p,r*.36,S.LIGHT,true,-1.,true)

func draw_trace()->void:
	if way.size()>1:
		var line:=PackedVector2Array()
		for p in way:
			var q:=screen(p)
			if line.is_empty() or q.distance_squared_to(line[-1])>1.:line.append(q)
		if line.size()>1:
			trace.draw_polyline(line,Color("15171a"),9.5,true)
			trace.draw_polyline(line,S.SUN,5.4,true)
	var film=host.get("cinema")
	if film and is_instance_valid(film.finds) and film.journal.active=="" and not film.journal.pier and not film.journal.sill:
		for id:String in Program.IDS:
			if film.journal.at(id)==film.journal.DONE:continue
			var p:=screen(film.location(id).at)
			if Rect2(-12.,-12.,WIDE+24.,TALL+24.).has_point(p):badge(p,true,10.,false)
	if goal.is_finite():
		var p:=screen(goal)
		var held:=rim(p)
		if held==p:
			var beat:=fposmod(elapsed*.6,1.)
			trace.draw_arc(p,12.+beat*16.,.0,TAU,40,Color(S.SUN,(1.-beat)*.9),2.6,true)
		badge(held,goal_kind=="film",12.,true)
	# The player. A cone shows the view, the arrow shows the body or the car.
	var cone:=PackedVector2Array([HUB])
	var tones:=PackedColorArray([Color(S.LIGHT,.34)])
	for i in 13:
		cone.append(HUB+Vector2.UP.rotated((i-6)*.092)*66.)
		tones.append(Color(S.LIGHT,.0))
	trace.draw_polygon(cone,tones)
	trace.draw_set_transform(HUB,body)
	trace.draw_colored_polygon(PackedVector2Array([Vector2(0,-16),Vector2(13,13),Vector2(0,6.5),Vector2(-13,13)]),Color("121417"))
	trace.draw_colored_polygon(PackedVector2Array([Vector2(0,-11.5),Vector2(9,9.5),Vector2(0,4.5),Vector2(-9,9.5)]),Color("ffffff"))
	trace.draw_set_transform(Vector2.ZERO)

func draw_frame()->void:
	if goal_text.is_empty():return
	var distance:=goal_text.get_slice("|",1)
	var far_width:=S.width(distance,20,680)
	var room:=330.-far_width-54.
	var face:=S.type(600)
	var words:=goal_name
	while words.length()>4 and face.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x>room:words=words.left(words.length()-1)
	if words!=goal_name:words=words.rstrip(" ")+"…"
	var span:=face.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
	# A small name board hung on the lower edge of the compass.
	var full:=span+far_width+54.
	var x:=maxf(-14.,(WIDE-full)*.5)
	S.board(frame,Rect2(x,TALL-8.,full,38.),1.,8.)
	frame.draw_string(face,Vector2(x+18.,TALL+18.),words,HORIZONTAL_ALIGNMENT_LEFT,-1,20,S.LIGHT)
	S.label(frame,distance,Vector2(x+full-18.,TALL+18.),20,S.BRASS,680,false,0,1.)

## A graphite ring with a pale lip. The marks and the north turn with the view.
func draw_bezel()->void:
	var c:=Vector2.ONE*WIDE*.5
	var r:=WIDE*.5
	bezel.draw_arc(c+Vector2(0,5),r+1.,.0,TAU,96,Color("0c0d0d",.16),22.,true)
	bezel.draw_arc(c+Vector2(0,3),r,.0,TAU,96,Color("0c0d0d",.4),17.,true)
	bezel.draw_arc(c,r-1.,.0,TAU,96,Color("15171a"),17.,true)
	bezel.draw_arc(c,r,.0,TAU,96,Color("2a2e32"),12.,true)
	bezel.draw_arc(c,r-8.5,.0,TAU,96,Color("101214"),3.6,true)
	bezel.draw_arc(c,r-8.,.0,TAU,96,Color("aeb4ba"),1.6,true)
	for i in 24:
		if i==0:continue
		var d:=Vector2.UP.rotated(turn+i*TAU/24.)
		var main_:=i%6==0
		bezel.draw_line(c+d*(r-(5. if main_ else 3.)),c+d*(r+(5. if main_ else 3.)),Color("eef0f2",.9 if main_ else .38),2.6 if main_ else 1.5,true)
	var at:=c+Vector2.UP.rotated(turn)*r
	bezel.draw_circle(at+Vector2(0,1.5),14.5,Color("0c0d0d",.5),true,-1.,true)
	bezel.draw_circle(at,13.5,Color("eef0f2"),true,-1.,true)
	bezel.draw_arc(at,13.5,.0,TAU,40,Color("15171a"),1.6,true)
	S.label(bezel,"С",at+Vector2(0,6.2),17,S.INK,740,false,0,.5)
