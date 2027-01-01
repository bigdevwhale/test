extends Control
## Pan/zoom in projected metres. Handles map gestures only, leaving the sidebar
## and the game's optional album/menu hotkeys independent.
signal picked(data: Dictionary, quick: bool)
signal turned(angle: float)
const Safe = preload("res://game/destination.gd")
const UI=preload("res://game/ui/skin.gd")
const S=preload("res://game/ui/summer.gd")
const Program=preload("res://game/stories/program.gd")
const PageSet=preload("res://game/nature/court_pages.gd")
## A printed town plan: dark ink on white paper, red for what you chose.
const INK:=Color("24282c")
const TEAL:=Color("d9482f")
const ACCENT:=Color("d9482f")
const PAPER:=Color("fbfbf9")
const BLUE:=Color("3d7188")
const ROSE:=Color("5f6973")
const CENTER:=Vector2(212,36)
const CITY_SCALE:=.617
const WATERS:=Color("a9c4d0")
const SHORE:=Color("5f8496")
const CASING:=Color("8d9297")
const AVENUE:=Color("cdd2d7")
const LANE:=Color("ffffff")
const Glyph:=preload("res://game/ui/glyph.gd")
var sans:=UI.font(560)
var bold:=S.sign_type(620)
var sheet:=ColorRect.new()
var signs:=Control.new()
var used_signs:=0
var mat:=ShaderMaterial.new()
var paint:=ColorRect.new()
var survey:PageSet
var rivers:=[]
var main_roads:=[]
var rail:=[]
var footprint_mesh:ArrayMesh
var reserve:=[]
var type_colors:={"grove":Color("4f7b4e"),"water":BLUE,"civic":ROSE,"wheel":Color("77618c"),"rotunda":Color("b9503f"),"pin":Color("7b8289")}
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
var projector_line:=PackedVector2Array()
var reels:Array[Dictionary]=[]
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
	if not show_intro and main.get("outing") and main.outing.mode=="car":
		orientation=main.outing.drive.heading
		if main.outing.route.state=="road":
			driving_line=main.outing.route.path.duplicate()
			walking_goal=main.people.social.tips.track
	if main.get("cinema") and is_instance_valid(main.cinema.finds):
		var d=main.cinema
		for id:String in Program.IDS:
			var complete:bool=d.journal.at(id)==d.journal.DONE
			var entry:Dictionary=d.location(id)
			if complete or d.journal.at(id)==0:entry=d.finds.arrival(id)
			var title:String=Program.CAST[id].name
			var roll:Dictionary=directory.as_place(title,entry.at,entry.yaw,entry.pitch)
			roll.roll=id
			roll.complete=complete
			roll.active=d.journal.active==id
			reels.append(roll)
		if d.journal.unlocked():
			var pier:Dictionary=directory.as_place(Program.CAST.show.name,d.LAND,d.Jetty.ANGLE,-.06)
			pier.roll="show"
			pier.complete=false
			pier.active=d.journal.pier
			reels.append(pier)
		if d.journal.active!="" and driving_line.is_empty():projector_line=d.path.route.duplicate()
	startup=show_intro
	seen=main.seen
	houses=main.world.d.houses+main.world.city.houses
	for street in joined(main.world.city.streets):
		var words: String=street.n.replace("Кузбаса","Кузбасса").replace("улица ","ул. ").replace(" улица"," ул.").replace("проспект ","пр-т ").replace("переулок ","пер. ")
		if words.is_empty():continue
		var text_width := sans.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
		var pts: Array=street.p
		var i:=1
		while i<pts.size():
			# Survey points split a straight street into short pieces. A name
			# needs the whole straight run, so follow it to the next bend.
			var a:Vector2=pts[i-1]
			var b:Vector2=pts[i]
			while i+1<pts.size():
				var c:Vector2=pts[i+1]
				if absf(a.direction_to(b).angle_to(b.direction_to(c)))>.13 or absf(a.direction_to(c).angle_to(b.direction_to(c)))>.1:break
				i+=1
				b=c
			i+=1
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

## Ways with one name that touch end to end become one line.
static func joined(streets:Array)->Array:
	var result:=[]
	var by_name:={}
	for street in streets:
		if street.n.is_empty() or street.p.size()<2:continue
		var line:=Array(coordinates(street.p))
		var group:Array=by_name.get_or_add(street.n,[])
		var merged:=true
		while merged:
			merged=false
			for other in group:
				var q:Array=other.p
				if absf(float(other.w)-float(street.w))>2.:continue
				if q[0].distance_to(line[0])<1.:q.reverse()
				elif q[-1].distance_to(line[-1])<1.:line.reverse()
				if q[-1].distance_to(line[0])<1.:line=q+line.slice(1)
				elif line[-1].distance_to(q[0])<1.:line=line+q.slice(1)
				else:continue
				group.erase(other)
				merged=true
				break
		group.append({"n":street.n,"p":line,"w":street.w})
	for group in by_name.values():result.append_array(group)
	return result

static func geometry(areas:Array,plain:=false)->ArrayMesh:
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
		var roof:=Color("d2d3d2").lerp(Color("b3b6b9"),clampf((float(h.get("lv",1))-1.)/6.,.0,1.))
		if h.kind=="public" or h.kind=="hall":roof=Color("9fa9b3")
		if plain:roof=Color("6a7078") if h.kind=="public" or h.kind=="hall" else Color("555a61")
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

static func coordinates(path:Array)->PackedVector2Array:
	var pts:=PackedVector2Array()
	for q in path:pts.append(Vector2(q[0],q[1]))
	return pts

static var charted:Dictionary={}

## Shared by the big map and the corner map. The mesh of every roof in the city
## is built once per loaded world.
static func survey_city(world)->Dictionary:
	if charted.get("world",0)==world.get_instance_id():return charted
	var water:=[]
	var rails:=[]
	var streets:=[]
	for body in world.d.water:
		var f:=coordinates(body.poly)
		if f.size()>2 and not Geometry2D.triangulate_polygon(f).is_empty():water.append(f)
	for track in world.city.railway:
		if track.size()>1:rails.append(coordinates(track))
	for street in world.city.streets:
		if street.w>=5.2 and street.p.size()>1:
			streets.append([coordinates(street.p),float(street.w)])
	charted={"world":world.get_instance_id(),"water":water,"rail":rails,"roads":streets,"roofs":geometry(world.d.houses+world.city.houses),"plain":geometry(world.d.houses+world.city.houses,true)}
	return charted

static func ground_material(m:ShaderMaterial,world)->void:
	m.shader=preload("res://game/sh/city_plan.gdshader")
	for key in ["splat1","splat2","city_splat1","city_splat2","skylight","city_light","linden","park_family","park_surface","shore_surface","outer_height","height_tex"]:
		m.set_shader_parameter(key,world.tex[key])

## The same city in plain metres, for a canvas that is moved instead of redrawn.
static func draw_plan(c:CanvasItem,city:Dictionary,px:float)->void:
	if city.is_empty():return
	for poly:PackedVector2Array in city.water:
		c.draw_colored_polygon(poly,Color("3c5362"))
		var lip:=poly.duplicate()
		lip.append(poly[0])
		c.draw_polyline(lip,Color("6b8494"),2./px,true)
	for path:PackedVector2Array in city.rail:
		c.draw_polyline(path,Color("1b1d20"),5./px)
		c.draw_polyline(path,Color("8a9096"),1.6/px,true)
	for road in city.roads:c.draw_polyline(road[0],Color("1f2225"),maxf(road[1]*.86,3./px)+2.4/px,true)
	for road in city.roads:c.draw_polyline(road[0],Color("b9bec3") if road[1]>7. else Color("8c9298"),maxf(road[1]*.86,3./px),true)
	if city.plain.get_surface_count()>0:c.draw_mesh(city.plain,null)

func make_plan(world:World)->void:
	ground_material(mat,world)
	paint.material=mat
	paint.show_behind_parent=true
	paint.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(paint)
	paint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var city:=survey_city(world)
	rivers=city.water
	rail=city.rail
	main_roads=city.roads
	footprint_mesh=city.roofs
	signs.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(signs)
	var aged:=ShaderMaterial.new()
	aged.shader=preload("res://game/sh/atlas_sheet.gdshader")
	sheet.material=aged
	sheet.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(sheet)
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(on_size)
	set_view(me if not startup else CENTER,CITY_SCALE if startup else 1.22)

func on_size()->void:
	if size.x<2. or size.y<2.:return
	var full:=is_equal_approx(scale_px,min_scale)
	min_scale=minf(size.x/extent.size.x,size.y/extent.size.y)
	set_view(focus,min_scale if full else scale_px)

func update_ground()->void:
	if sheet.material:sheet.material.set_shader_parameter("area",size)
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
		draw_polyline(line,SHORE,1.9/scale_px,true)
	for path:PackedVector2Array in rail:
		draw_polyline(path,INK,4.6/scale_px)
		draw_polyline(path,LANE,1.7/scale_px,true)
	# All the edges first, then the surfaces, so crossings stay open.
	for pass_ in 2:
		for road in main_roads:
			var width:float=maxf(road[1]*.86,clampf(road[1]*.34,1.8,4.6)/scale_px)
			if pass_==0:draw_polyline(road[0],CASING,width+clampf(scale_px*2.4,1.1,2.6)/scale_px,true)
			else:draw_polyline(road[0],AVENUE if road[1]>7. else LANE,width,true)
	draw_set_transform(Vector2.ZERO,0.)
	# Printed a little out of register: a dark pull under the coloured one.
	# The mesh tint multiplies, hence an ink much darker than the edge.
	var drop:=Vector2(.75,1.1)*clampf(scale_px,.55,2.)
	draw_mesh(footprint_mesh,null,Transform2D(0.,mul,0.,origin+drop),Color(.36,.37,.39,.9))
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
	if pick==-1:
		for i in hits.size():
			if (scale_px<2.8 or hits[i].item.has("roll")) and hits[i].box.has_point(p):
				return i
	return pick

func choose_at(p: Vector2,quick: bool) -> void:
	if quick and not last_pick.is_empty():
		picked.emit(last_pick,true)
		return
	var j:=hit(p)
	if j>=0:last_pick=hits[j].item
	else:
		last_pick={}
		if scale_px>1.1:last_pick=atlas.house_at(unproject(p),houses)
		if last_pick.is_empty():last_pick=atlas.as_place("Точка на карте",unproject(p),active_yaw,0)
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
	draw_string_outline(face,p,words,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,stroke,Color(PAPER,.9))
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
		tag(word,p,17,INK,3,sans)

func vacant(box: Rect2,used: Array) -> bool:
	if not Rect2(Vector2(20,20),size-Vector2(40,40)).encloses(box):return false
	for o: Rect2 in used:
		if o.intersects(box):return false
	return true

## A slanted name only needs its own strip, not the whole box around it.
func clear_line(p:Vector2,axis:Vector2,width:float,used:Array)->bool:
	var n:=maxi(2,ceili(width/15.))
	for i in n+1:
		var box:=Rect2(p+axis*width*(i/float(n)-.5)-Vector2(9,9),Vector2(18,18))
		for o:Rect2 in used:
			if o.intersects(box):return false
	return true

func street_names(used: Array) -> void:
	if scale_px<.45:return
	var done := {}
	var whole := Rect2(Vector2(17,15),size-Vector2(34,30))
	for row in road_labels:
		var words: String=row[0]
		var width: float=row[4]
		var length_px: float=row[3]*scale_px
		if length_px<width+8. or (row[5]<7. and scale_px<.95):continue
		var p := project(row[1])
		var axis: Vector2=row[2]
		if not whole.grow(length_px*.5).has_point(p):continue
		# Slide the label along long straight streets as their midpoint
		# leaves the screen. Always keep the text upright.
		var free:=.5*(length_px-width)
		var middle:=p
		var half := axis.abs()*(width*.5+4.)+Vector2(8,9)
		var placed:=false
		for step in [.0,-.22,.22,-.45,.45,-.75,.75]:
			p=middle+axis*clampf((size*.5-middle).dot(axis)+step*minf(size.x,length_px),-free,free)
			var test:=Rect2(p-half,half*2.)
			if whole.encloses(test) and clear_line(p,axis,width,used):
				placed=true
				break
		if not placed:continue
		if done.has(words) and p.distance_to(done[words])<560.:continue
		draw_set_transform(p,axis.angle())
		tag(words,Vector2(-width*.5,6),17,Color("33383d"),5,sans)
		draw_set_transform(Vector2.ZERO,0)
		for k in range(-2,3):used.append(Rect2(p+axis*width*.22*k-Vector2(13,13),Vector2(26,26)))
		done[words]=p

func player(p: Vector2,angle: float,c: Color) -> void:
	var tri := PackedVector2Array()
	draw_circle(p+Vector2(0,2),22.,Color(INK,.3),true,-1,true)
	draw_circle(p,21.,PAPER,true,-1,true)
	draw_arc(p,20.,.0,TAU,48,c,2.6,true)
	for v in [Vector2(0,-14),Vector2(9.5,10),Vector2(0,5.5),Vector2(-9.5,10)]:tri.append(p+v.rotated(-angle))
	draw_colored_polygon(tri,c)

func movie_markers(used:Array,sel:Vector2)->void:
	var area:=Rect2(Vector2(24,22),size-Vector2(48,44))
	for reel:Dictionary in reels:
		if reel.complete and pick_category!="film":continue
		var p:=project(reel.point)
		if not area.has_point(p) or p.distance_squared_to(sel)<1089.:continue
		if not vacant(Rect2(p-Vector2(16,16),Vector2(32,32)),used):continue
		var hot:=hover==hits.size()
		var color:=S.BRASS if hot or reel.active else S.GREEN if reel.complete else Color("e8ebed")
		var title:String=reel.title
		var width:=bold.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x
		var caption:=Rect2()
		if hot or reel.active or pick_category=="film" or scale_px>.36:
			for offset in [Vector2(29,-15),Vector2(-30-width,-15),Vector2(-width*.5,-61),Vector2(-width*.5,30)]:
				var test:=Rect2(p+offset,Vector2(width,30))
				if vacant(test.grow(5.),used):
					caption=test
					used.append(test.grow(7.))
					break
		used.append(Rect2(p-Vector2(23,23),Vector2(46,46)))
		hits.append({"center":p,"box":caption,"item":reel})
		if caption.has_area():
			tag(title,caption.position+Vector2(0,22),22,ACCENT,6)
		draw_circle(p+Vector2(0,2),22.,Color(INK,.3),true,-1,true)
		draw_circle(p,21.,INK,true,-1,true)
		if hot:draw_arc(p,26.,.0,TAU,48,ACCENT,2.4,true)
		S.reel(self,p,17.,color)
		if reel.complete:S.diamond(self,p+Vector2(14.,14.),5.6,S.GREEN)

func walking_trail()->void:
	if projector_line.size()<2 or pick_category not in ["","film"]:return
	var line:=PackedVector2Array()
	for q:Vector2 in projector_line:line.append(project(q))
	draw_polyline(line,Color(PAPER,.9),9.,true)
	var gap:=.0
	for i in range(1,line.size()):
		var len:=line[i].distance_to(line[i-1])
		while gap<len:
			draw_circle(line[i-1].move_toward(line[i],gap),3.6,ACCENT,true,-1,true)
			gap+=13.
		gap-=len
	S.diamond(self,line[0],6.8,ACCENT)

func marks() -> void:
	hits.clear()
	used_signs=0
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
		player(current,orientation,ACCENT)
		used.append(Rect2(current-Vector2(23,23),Vector2(46,46)))
	var zoom:=scale_px
	var gap:=clampf(24.+33./maxf(.28,scale_px),28.,86.)
	var labeled:=0
	var limit:=roundi(size.x*size.y/87700.*clampf(1.98*zoom,.54,1.39))
	if pick_category in ["","film"]:movie_markers(used,sel)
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
		if crowded or not vacant(Rect2(p-Vector2(14,14),Vector2(28,28)),used):continue
		var highlight:=hits.size()==hover
		var caption:=Rect2()
		var width:=bold.get_string_size(entry.title,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
		if labeled<limit or highlight:
			for q in [Vector2(19,-14),Vector2(-19-width,-14),Vector2(-width*.5,15),Vector2(-width*.5,-42)]:
				var test:=Rect2(p+q,Vector2(width,27.))
				if not vacant(test.grow(4),used):continue
				caption=test
				used.append(test.grow(6.))
				labeled+=1
				break
		if zoom<.285 and not caption.has_area():continue
		var color:Color=ACCENT if highlight else type_colors.get(shape,type_colors.pin)
		hits.append({center=p,box=caption,item=entry})
		used.append(Rect2(p-Vector2(14,14),Vector2(28,28)))
		if caption.has_area():tag(entry.title,caption.position+Vector2(0,20),20,color if highlight else INK,7)
		if not caption.has_area():
			draw_circle(p,7.4,PAPER,true,-1,true)
			draw_circle(p,5.2,color,true,-1,true)
			continue
		# A printed sign. A second ring marks a view that is not in the
		# album yet.
		if entry.album and not seen.has(entry.title):draw_arc(p,16.4,.0,TAU,44,color,1.7,true)
		draw_circle(p,14.6,PAPER,true,-1,true)
		draw_circle(p,12.6,color,true,-1,true)
		sign_at(p,shape,16.)
	numbers(used)
	if show_streets:street_names(used)
	if zoom>.39 and zoom<1.6:
		var m:=project(Vector2(-429,-617))
		var forest:="Л Е С О П А Р К"
		if vacant(Rect2(m-Vector2(0,23),Vector2(232,32)),used):
			tag(forest,m,23,Color("4b6148"),2)
	if whole.grow(48).has_point(sel):
		var dir:=Vector2.UP.rotated(-active_yaw)
		# Width of the lobe is the intended first-person sight direction.
		for k in range(4,0,-1):
			var wedge:=PackedVector2Array([sel])
			for i in 17:wedge.append(sel+dir.rotated((i-8)*.081)*(11.+k*22.))
			draw_colored_polygon(wedge,Color(ACCENT,.085))
		draw_circle(sel,23.,Color(ACCENT,.284),true,-1,true)
		draw_circle(sel,13.6,PAPER,true,-1,true)
		draw_circle(sel,11.,ACCENT,true,-1,true)
		draw_circle(sel,5.,PAPER,true,-1,true)
		var tri:=PackedVector2Array([sel+dir*29.,sel+dir.rotated(-.425)*15.,sel+dir.rotated(.425)*15.])
		draw_colored_polygon(tri,ACCENT)
		# A paper flag pinned over the place, with its tail towards the point.
		var below:=selected.position.y>sel.y
		var root:=Vector2(clampf(sel.x,selected.position.x+16.,selected.end.x-16.),selected.position.y+2. if below else selected.end.y-2.)
		var tail:=PackedVector2Array([root-Vector2(9,0),root+Vector2(9,0),root+Vector2(0,-15. if below else 17.)])
		draw_colored_polygon(tail,INK)
		S.ticket(self,selected,INK,Color(PAPER,.35),1.,5.)
		draw_string(bold,selected.position+Vector2(17,29),word,HORIZONTAL_ALIGNMENT_LEFT,-1,21,PAPER)

func scale_bar()->void:
	var dist:=5.
	for step in [10,20,25,50,100,200,250,500,1000,2000]:
		if step*scale_px<151:dist=step
	var start:=Vector2(38,size.y-32)
	var w:=dist*scale_px
	for pass_ in 2:
		if pass_==0:draw_rect(Rect2(start-Vector2(4,8),Vector2(w+8.,12.)),Color(PAPER,.9))
		else:
			draw_rect(Rect2(start-Vector2(0,5),Vector2(w,6.)),INK,false,1.5)
			for k in [0,2]:draw_rect(Rect2(start+Vector2(w*k*.25,-5),Vector2(w*.25,6.)),INK)
	tag(str(int(dist))+" м",start+Vector2(0,-14),17,INK,4)
	var line:="© Участники OpenStreetMap · ODbL"
	var sw:=sans.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
	tag(line,Vector2(size.x-sw-28,size.y-25.),16,Color("5b6167"),4,sans)

func trip_bounds()->Rect2:
	var bounds:=Rect2(me,Vector2.ZERO)
	for q:Vector2 in driving_line:bounds=bounds.expand(q)
	if walking_goal.is_finite():bounds=bounds.expand(walking_goal)
	return bounds

func show_drive()->void:
	if driving_line.size()<2 or not walking_goal.is_finite():return
	var line:=PackedVector2Array()
	for q:Vector2 in driving_line:line.append(project(q))
	draw_polyline(line,PAPER,10.,true)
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
	walking_trail()
	show_drive()
	marks()
	for i in signs.get_child_count():signs.get_child(i).visible=i<used_signs
	scale_bar()
	neatline()

## Signs are children, because one drawing can only hold one icon's transform.
func sign_at(p:Vector2,shape:String,side:float)->void:
	if used_signs>=signs.get_child_count():Glyph.create(signs,shape,p,side,PAPER)
	var icon=signs.get_child(used_signs)
	icon.size=Vector2.ONE*side
	icon.position=p-icon.size*.5
	icon.set_glyph(shape,PAPER)
	used_signs+=1

func neatline()->void:
	var margin:=Color("f1f1ee")
	for strip in [Rect2(0,0,size.x,12),Rect2(0,size.y-12.,size.x,12),Rect2(0,0,12,size.y),Rect2(size.x-12.,0,12,size.y)]:draw_rect(strip,margin)
	draw_rect(Rect2(Vector2.ONE*12.,size-Vector2.ONE*24.),INK,false,2.4)
	draw_rect(Rect2(Vector2.ONE*7.,size-Vector2.ONE*14.),INK,false,1.)
