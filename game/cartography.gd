extends Control
## Pan/zoom in projected metres. Handles map gestures only, leaving the sidebar
## and the game's optional album/menu hotkeys independent.
signal picked(data: Dictionary, quick: bool)
signal turned(angle: float)
const Safe = preload("res://game/destination.gd")
const UI=preload("res://game/ui/skin.gd")
const PageSet=preload("res://game/nature/court_pages.gd")
const INK:=UI.INK
const TEAL:=UI.SEA
const ACCENT:=UI.GOLD
const PAPER:=Color("0b1821")
const BLUE:=Color("8fd1f4")
const ROSE:=Color("f7b298")
const CENTER:=Vector2(212,36)
const CITY_SCALE:=.617
const WATERS:=Color("236787")
var sans:=UI.font(560)
var bold:=UI.font(650)
var mat:=ShaderMaterial.new()
var paint:=ColorRect.new()
var survey:PageSet
var rivers:=[]
var main_roads:=[]
var rail:=[]
var footprint_mesh:ArrayMesh
var reserve:=[]
var type_colors:={"grove":TEAL,"water":BLUE,"civic":ROSE,"wheel":Color("d4afff"),"rotunda":UI.GOLD}
var show_streets:=true
var pick_category:=""
var extent:=Rect2()
var focus: Vector2
var me: Vector2
var orientation: float
var startup: bool
var scale_px := 1.
var min_scale := 1.
var active_point := Vector2.INF
var driving_line:=PackedVector2Array()
var walking_goal:=Vector2.INF
var active_yaw := -.75
var active_name := ""
var seen: Dictionary
var atlas
var houses: Array
var hits := []
var road_labels := []
var dragging := false
var down_at := Vector2.INF
var start_focus := Vector2.ZERO
var hover := -1
var last_pick := {}

func setup(main: Node, directory, show_intro: bool) -> void:
	atlas=directory
	me=Town.v2(main.walker.position)
	orientation=main.walker.yaw
	if not show_intro and main.outing.mode=="car":
		orientation=main.outing.drive.heading
		if main.outing.route.state=="road":
			driving_line=main.outing.route.path.duplicate()
			walking_goal=main.people.social.tips.track
	startup=show_intro
	seen=main.seen
	houses=main.world.d.houses+main.world.city.houses
	for street in main.world.city.streets:
		var words: String=street.n.replace("Кузбаса","Кузбасса").replace("улица ","ул. ").replace(" улица"," ул.").replace("проспект ","пр-т ").replace("переулок ","пер. ")
		if words.is_empty():continue
		var text_width := sans.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
		var pts: Array=street.p
		for i in range(1,pts.size()):
			var a := Vector2(pts[i-1][0],pts[i-1][1])
			var b := Vector2(pts[i][0],pts[i][1])
			var distance := a.distance_to(b)
			if distance<24:continue
			var axis := a.direction_to(b)
			if axis.x<0:axis=-axis
			road_labels.append([words,(a+b)*.5,axis,distance,text_width,float(street.w)])
	road_labels.sort_custom(func(a,b):return a[5]>b[5] if a[5]!=b[5] else a[3]>b[3])
	extent=Rect2(Safe.MIN_POINT-Vector2(30,30),Safe.MAX_POINT-Safe.MIN_POINT+Vector2(60,60))
	min_scale=minf(size.x/extent.size.x,size.y/extent.size.y)
	clip_contents=true
	mouse_filter=Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape=Control.CURSOR_CROSS
	mouse_exited.connect(func() -> void: hover=-1;queue_redraw())
	make_plan(main.world)

func geometry(areas:Array)->ArrayMesh:
	# Tessellate once. Two draws per frame include the extrusion shadows
	# of every district, even when the map is pulled back to the city limit.
	var mesh:=ArrayMesh.new()
	var vertices:=PackedVector2Array()
	var colors:=PackedColorArray()
	var ids:=PackedInt32Array()
	for h:Dictionary in areas:
		var r:Array=h.rect
		var point:=Vector2(r[0],r[1])
		var poly:=PackedVector2Array()
		if not h.get("poly",[]).is_empty():
			for q in h.poly:poly.append(Vector2(q[0],q[1]))
		else:
			var half:=Vector2(r[2],r[3])*.5
			for c in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
				poly.append(point+(c*half).rotated(r[4]))
		if poly.size()<3:continue
		var tri:=Geometry2D.triangulate_polygon(poly)
		if tri.is_empty():continue
		var roof:=Color("385263").lerp(Color("668395"),clampf((float(h.get("lv",1))-1.)/6.,.0,1.))
		if h.kind=="public" or h.kind=="hall":roof=Color("4e6979")
		var base:=vertices.size()
		for j in tri:ids.append(j+base)
		vertices.append_array(poly)
		for j in poly.size():colors.append(roof)
	if not ids.is_empty():
		var surf:=[]
		surf.resize(Mesh.ARRAY_MAX)
		surf[Mesh.ARRAY_VERTEX]=vertices
		surf[Mesh.ARRAY_COLOR]=colors
		surf[Mesh.ARRAY_INDEX]=ids
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surf,[],{},Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	return mesh

func coordinates(path:Array)->PackedVector2Array:
	var pts:=PackedVector2Array()
	for q in path:pts.append(Vector2(q[0],q[1]))
	return pts

func make_plan(world:World)->void:
	mat.shader=preload("res://game/sh/city_plan.gdshader")
	for key in ["splat1","splat2","city_splat1","city_splat2","skylight","city_light","linden","park_family","park_surface","shore_surface","outer_height","height_tex"]:
		mat.set_shader_parameter(key,world.tex[key])
	paint.material=mat
	paint.show_behind_parent=true
	paint.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(paint)
	paint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for body in world.d.water:
		var f:=coordinates(body.poly)
		if f.size()>2 and not Geometry2D.triangulate_polygon(f).is_empty():rivers.append(f)
	for route in world.city.railway:
		if route.size()>1:rail.append(coordinates(route))
	for street in world.city.streets:
		if street.w>=5.2 and street.p.size()>1:
			main_roads.append([coordinates(street.p),float(street.w)])
	footprint_mesh=geometry(houses)
	resized.connect(on_size)
	set_view(me if not startup else CENTER,CITY_SCALE if startup else 1.22)

func on_size()->void:
	if size.x<2. or size.y<2.:return
	var full:=is_equal_approx(scale_px,min_scale)
	min_scale=minf(size.x/extent.size.x,size.y/extent.size.y)
	set_view(focus,min_scale if full else scale_px)

func update_ground()->void:
	mat.set_shader_parameter("focus",focus)
	mat.set_shader_parameter("span",size/scale_px)
	# Independent pages. Panning to the south side of the city must leave
	# the player's terrain pages at the place where walking was paused.
	if scale_px>2.65:
		if not survey:
			survey=PageSet.new()
			survey.setup({},8)
			mat.set_shader_parameter("plot",survey.texture)
		survey.move_window(focus)
		mat.set_shader_parameter("plot_origin",Vector2(survey.last))
	mat.set_shader_parameter("local_lod",smoothstep(2.65,4.35,scale_px))

func backdrop()->void:
	var mul:=Vector2.ONE*scale_px
	var origin:=project(Vector2.ZERO)
	draw_set_transform(origin,0.,mul)
	# Inset water from the same metres as the walkable banks. Fine double
	# lips make narrow inlets visible at the city scale.
	for poly:PackedVector2Array in rivers:
		draw_colored_polygon(poly,WATERS)
		var line:=poly.duplicate()
		line.append(poly[0])
		draw_polyline(line,Color("65bed399"),1.81/scale_px,true)
	for path:PackedVector2Array in rail:
		draw_polyline(path,Color("152732"),maxf(2.4,6./scale_px))
		draw_polyline(path,Color("7c8990"),maxf(.78,1.6/scale_px),true)
	for road in main_roads:
		var width:float=maxf(road[1]*.792,clampf(road[1]*.287,1.76,3.8)/scale_px)
		draw_polyline(road[0],Color("577480") if road[1]>7. else Color("476371"),width,true)
	draw_set_transform(Vector2.ZERO,0.)
	var drop:=Vector2(-.81,1.37)*clampf(scale_px,.67,3.61)
	draw_mesh(footprint_mesh,null,Transform2D(0.,mul,0.,origin+drop),Color("363e49df"))
	draw_mesh(footprint_mesh,null,Transform2D(0.,mul,0.,origin))

func project(point: Vector2) -> Vector2:
	return (point-focus)*scale_px+size*.5

func unproject(point: Vector2) -> Vector2:
	return (point-size*.5)/scale_px+focus

func set_view(point: Vector2, factor: float) -> void:
	scale_px=clampf(factor,min_scale,13.5)
	var half := (size*.5/scale_px).min(extent.size*.5)
	focus=point.clamp(extent.position+half,extent.end-half)
	hover=-1
	update_ground()
	queue_redraw()

func zoom(factor: float, anchor: Vector2 = Vector2.INF) -> void:
	if not anchor.is_finite():anchor=size*.5
	var at := unproject(anchor)
	var value := clampf(scale_px*factor,min_scale,13.5)
	set_view(at-(anchor-size*.5)/value,value)

func hit(p: Vector2) -> int:
	# A marker can be selected by its circle or caption. At large scales
	# buildings stay selectable right up to their outlines.
	var best := 256.
	var pick := -1
	for i in hits.size():
		var d: float = p.distance_squared_to(hits[i].center)
		if d<best:
			pick=i
			best=d
	if pick==-1 and scale_px<2.8:
		for i in hits.size():
			if hits[i].box.has_point(p):
				return i
	return pick

func choose_at(p: Vector2,quick: bool) -> void:
	if quick and not last_pick.is_empty():
		picked.emit(last_pick,true)
		return
	var j:=hit(p)
	if j>=0:last_pick=hits[j].item
	else:last_pick=atlas.as_place("Точка на карте",unproject(p),active_yaw,0)
	picked.emit(last_pick,quick)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.pressed:
			var owner := get_viewport().gui_get_focus_owner()
			if owner:owner.release_focus()
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
				if event.pressed:zoom(1.46 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1./1.46,event.position)
			MOUSE_BUTTON_LEFT,MOUSE_BUTTON_MIDDLE:
				if event.pressed:
					start_focus=focus
					down_at=event.position
					dragging=false
					if event.double_click and event.button_index==MOUSE_BUTTON_LEFT:
						down_at=Vector2.INF
						choose_at(event.position,true)
				else:
					if down_at.is_finite() and not dragging and event.button_index==MOUSE_BUTTON_LEFT:
						choose_at(event.position,false)
					down_at=Vector2.INF
					dragging=false
					mouse_default_cursor_shape=Control.CURSOR_CROSS
			MOUSE_BUTTON_RIGHT:
				if event.pressed and active_point.is_finite():
					var dir := unproject(event.position)-active_point
					if dir.length()>.1:
						active_yaw=atan2(-dir.x,-dir.y)
						turned.emit(active_yaw)
						queue_redraw()
		accept_event()
	elif event is InputEventMouseMotion:
		if down_at.is_finite():
			if dragging or event.position.distance_squared_to(down_at)>25:
				dragging=true
				mouse_default_cursor_shape=Control.CURSOR_DRAG
				set_view(start_focus-(event.position-down_at)/scale_px,scale_px)
		else:
			var idx := hit(event.position)
			if idx!=hover:
				hover=idx
				mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if idx>=0 else Control.CURSOR_CROSS
				queue_redraw()

func tag(words:String,p:Vector2,pt:int,clr:Color,stroke:=5,face:Font=null)->void:
	if not face:face=bold
	draw_string_outline(face,p,words,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,stroke,Color(PAPER,.85))
	draw_string(face,p,words,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,clr)

func numbers(used:Array)->void:
	if scale_px<1.78:return
	var rect:=Rect2(unproject(Vector2.ZERO),size/scale_px)
	for address:Dictionary in atlas.index:
		var q:Vector2=address.address
		if not rect.has_point(q):continue
		var word:String=address.title.get_slice(", ",1).get_slice(" · ",0)
		if word.length()>7 or word.is_empty():continue
		var width:=sans.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
		var p:=project(q)-Vector2(width*.5,-6)
		var badge:=Rect2(p-Vector2(1,16),Vector2(width+2.,21.))
		if not vacant(badge,used):continue
		used.append(badge)
		tag(word,p,17,Color("e1edf0"),3,sans)

func vacant(box: Rect2,used: Array) -> bool:
	if not Rect2(Vector2(6,6),size-Vector2(12,12)).encloses(box):return false
	for o: Rect2 in used:
		if o.intersects(box):return false
	return true

func street_names(used: Array) -> void:
	if scale_px<.63:return
	var done := {}
	var whole := Rect2(Vector2(17,15),size-Vector2(34,30))
	for row in road_labels:
		var words: String=row[0]
		var width: float=row[4]
		var length_px: float=row[3]*scale_px
		if length_px<width+8. or (row[5]<7. and scale_px<1.46):continue
		var p := project(row[1])
		var axis: Vector2=row[2]
		if not whole.grow(length_px*.5).has_point(p):continue
		# Slide the label along long straight streets as their midpoint
		# leaves the screen. Always keep the text upright.
		p+=axis*clampf((size*.5-p).dot(axis),-.5*(length_px-width),.5*(length_px-width))
		if done.has(words) and p.distance_to(done[words])<684.:continue
		var half := axis.abs()*(width*.5+4.)+Vector2(8,9)
		var bounds := Rect2(p-half,half*2.)
		if not whole.encloses(bounds) or not vacant(bounds,used):continue
		draw_set_transform(p,axis.angle())
		tag(words,Vector2(-width*.5,5),17,Color("c4d6e0"),4,sans)
		draw_set_transform(Vector2.ZERO,0)
		used.append(bounds.grow(4))
		done[words]=p

func player(p: Vector2,angle: float,c: Color) -> void:
	var tri := PackedVector2Array()
	for v in [Vector2(0,-18),Vector2(11,11),Vector2(0,6),Vector2(-11,11)]:tri.append(p+v.rotated(-angle))
	draw_colored_polygon(tri,c)
	tri.append(tri[0])
	draw_polyline(tri,PAPER,2.4,true)

func marks() -> void:
	hits.clear()
	var used:=reserve.duplicate()
	var whole:=Rect2(Vector2.ZERO,size)
	var sel:=project(active_point) if active_point.is_finite() else Vector2(-100,-100)
	var word:=active_name
	if word.length()>40:word=word.left(39)+"…"
	var w:=bold.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x
	var selected:=Rect2(clampf(sel.x-w*.5-17.,15.,size.x-w-49.),sel.y-91. if sel.y>=172. else sel.y+36.,w+34.,44.)
	if is_finite(sel.x) and whole.grow(34.).has_point(sel):
		used.append(Rect2(sel-Vector2(31,46),Vector2(62,76)))
		used.append(selected.grow(8))
	var current:=project(me)
	if not startup:
		player(current,orientation,Color("58acff"))
		used.append(Rect2(current-Vector2(14,23),Vector2(28,38)))
	var zoom:=scale_px
	var gap:=clampf(19.+28./maxf(.28,scale_px),23.,76.)
	var labeled:=0
	var limit:=roundi(size.x*size.y/65000.*clampf(2.31*zoom,.61,1.58))
	for entry:Dictionary in atlas.suggested:
		var p:=project(entry.point)
		if not whole.has_point(p) or p.distance_squared_to(sel)<625.:continue
		var shape:=UI.type_for(entry.title)
		if not pick_category.is_empty() and not pick_category.contains(shape):continue
		var crowded:=false
		for old:Dictionary in hits:
			if p.distance_squared_to(old.center)<gap*gap:
				crowded=true
				break
		if crowded or not vacant(Rect2(p-Vector2(12,12),Vector2(24,24)),used):continue
		var highlight:=hits.size()==hover
		var caption:=Rect2()
		var width:=bold.get_string_size(entry.title,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
		if labeled<limit or highlight:
			for q in [Vector2(17,-14),Vector2(-17-width,-14),Vector2(-width*.5,19),Vector2(-width*.5,-44)]:
				var test:=Rect2(p+q,Vector2(width,27.))
				if not vacant(test.grow(4),used):continue
				caption=test
				used.append(test.grow(6.))
				labeled+=1
				break
		if zoom<.285 and not caption.has_area():continue
		var color:Color=UI.GOLD if highlight else type_colors.get(shape,Color("c7dce5"))
		hits.append({center=p,box=caption,item=entry})
		used.append(Rect2(p-Vector2(12,12),Vector2(24,24)))
		if caption.has_area():tag(entry.title,caption.position+Vector2(0,20),20,color if highlight else INK,6)
		if highlight:draw_circle(p,19.,Color(UI.GOLD,.26),true,-1,true)
		var radius:=7. if caption.has_area() else 5.3
		if entry.album:radius+=2.2
		draw_circle(p,radius+2.6,Color(PAPER,.94),true,-1,true)
		draw_circle(p,radius,color,true,-1,true)
		if entry.album and not seen.has(entry.title):draw_circle(p,radius-3.1,PAPER,true,-1,true)
	numbers(used)
	if show_streets:street_names(used)
	if zoom>.39 and zoom<1.6:
		var m:=project(Vector2(-429,-617))
		var forest:="Л Е С О П А Р К"
		if vacant(Rect2(m-Vector2(0,23),Vector2(232,32)),used):
			tag(forest,m,22,Color("7bb9aa"),2,sans)
	if whole.grow(48).has_point(sel):
		var dir:=Vector2.UP.rotated(-active_yaw)
		# Width of the lobe is the intended first-person sight direction.
		for k in range(4,0,-1):
			var wedge:=PackedVector2Array([sel])
			for i in 17:wedge.append(sel+dir.rotated((i-8)*.081)*(11.+k*22.))
			draw_colored_polygon(wedge,Color(ACCENT,.099))
		draw_circle(sel,23.,Color(ACCENT,.284),true,-1,true)
		draw_circle(sel,13.2,PAPER,true,-1,true)
		draw_circle(sel,10.1,UI.GOLD,true,-1,true)
		draw_circle(sel,5.,PAPER,true,-1,true)
		var tri:=PackedVector2Array([sel+dir*29.,sel+dir.rotated(-.425)*15.,sel+dir.rotated(.425)*15.])
		draw_colored_polygon(tri,ACCENT)
		draw_style_box(UI.fill(UI.GOLD,14,Color.TRANSPARENT,1,7),selected)
		draw_string(bold,selected.position+Vector2(17,29),word,HORIZONTAL_ALIGNMENT_LEFT,-1,21,UI.NIGHT)

func scale_bar()->void:
	var dist:=5.
	for step in [10,20,25,50,100,200,250,500,1000,2000]:
		if step*scale_px<151:dist=step
	var start:=Vector2(38,size.y-32)
	var w:=dist*scale_px
	for pass_ in 2:
		var clr:=INK if pass_ else PAPER
		var width:=2.5 if pass_ else 5.2
		draw_line(start,start+Vector2(w,0),clr,width,true)
		for s in [0,w/2,w]:draw_line(start+Vector2(s,-7.3),start+Vector2(s,2.4),clr,width,true)
	tag(str(int(dist))+" м",start+Vector2(0,-14),17,INK,4)
	var line:="© Участники OpenStreetMap · ODbL"
	var sw:=sans.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
	tag(line,Vector2(size.x-sw-28,size.y-25.),16,Color("bfd3de"),4,sans)

func trip_bounds()->Rect2:
	var bounds:=Rect2(me,Vector2.ZERO)
	for q:Vector2 in driving_line:bounds=bounds.expand(q)
	if walking_goal.is_finite():bounds=bounds.expand(walking_goal)
	return bounds

func show_drive()->void:
	if driving_line.size()<2 or not walking_goal.is_finite():return
	var line:=PackedVector2Array()
	for q:Vector2 in driving_line:line.append(project(q))
	draw_polyline(line,Color("10202e"),10.,true)
	draw_polyline(line,TEAL,5.5,true)
	var end:=line[-1]
	# Only the road section has a solid route. The walking goal is a bearing.
	draw_circle(end,10.,PAPER,true,-1,true)
	draw_circle(end,6.,TEAL,true,-1,true)
	if end.distance_to(project(walking_goal))>41.:
		var badge:=Rect2(end+Vector2(-12.,-39.),Vector2(24,27))
		draw_rect(badge,PAPER)
		draw_string(bold,badge.position+Vector2(6.,20.),"P",HORIZONTAL_ALIGNMENT_LEFT,-1,18,TEAL)

func _draw() -> void:
	if not footprint_mesh:return
	backdrop()
	show_drive()
	marks()
	scale_bar()
