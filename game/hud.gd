class_name Hud extends CanvasLayer
## Few words over the view; a paper map with fast jump to landmarks, an album of 16 postcards, the menu.
var root := Control.new()
var hint := Label.new()
var place := Label.new()
var clock := Label.new()
var black := ColorRect.new()
var sheet: Control = null
var picker
var library
var reader
var atlas
var hint_fade: Tween
var title_fade: Tween
var kind := ""
var main: Node
const INK := Color("3b352b")
const PAPER := Color("efe6d2")
const F := preload("res://tex/Literata.ttf")

func font(w := 400) -> FontVariation: var f := FontVariation.new(); f.base_font = F; f.variation_opentype = {"wght": w}; return f
func label(l: Label, size: int, col: Color, shade := true) -> Label:
	l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", col); l.add_theme_font_override("font", font(450))
	if shade: l.add_theme_color_override("font_shadow_color", Color(0.05, 0.04, 0.02, 0.22)); l.add_theme_constant_override("shadow_offset_y", 1); l.add_theme_constant_override("shadow_offset_x", 0); l.add_theme_constant_override("shadow_outline_size", 14)
	return l

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; root.set_anchors_preset(Control.PRESET_FULL_RECT); root.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(root)
	label(hint, 25, Color("f6efe0")); hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); hint.grow_horizontal = Control.GROW_DIRECTION_BOTH; hint.offset_top = -108; hint.offset_bottom = -60; hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; hint.modulate.a = 0; root.add_child(hint)
	label(place, 58, Color("fbf4e4")); place.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); place.grow_horizontal = Control.GROW_DIRECTION_BOTH; place.offset_top = 120; place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; place.modulate.a = 0; root.add_child(place)
	label(clock, 30, Color("f6efe0")); clock.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT); clock.grow_horizontal = Control.GROW_DIRECTION_BEGIN; clock.offset_left = -200; clock.offset_top = -108; clock.offset_right = -56; clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; clock.modulate.a = 0; root.add_child(clock)
	black.color = PAPER; black.set_anchors_preset(Control.PRESET_FULL_RECT); black.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(black)

func say(t: String) -> void:
	if t == hint.text and (t == "") == (hint.modulate.a < 0.5): return
	if hint_fade and hint_fade.is_valid():hint_fade.kill()
	if t != "": hint.text = t
	var w := create_tween()
	hint_fade=w
	w.tween_property(hint, "modulate:a", 0.0 if t == "" else 0.92, 0.35)
	if t == "": w.tween_callback(func() -> void: hint.text = "")
func title(t: String, hold := 3.5) -> void:
	if title_fade and title_fade.is_valid():title_fade.kill()
	place.text=t
	var w:=create_tween()
	title_fade=w
	w.tween_property(place, "modulate:a", 1.0, 1.4); w.tween_interval(hold); w.tween_property(place, "modulate:a", 0.0, 1.8)
func hour(h: float, on: bool) -> void: clock.text = "%02d:%02d" % [int(h), int(h * 60) % 60]; clock.modulate.a = move_toward(clock.modulate.a, 0.9 if on else 0.0, 0.03)
func reveal() -> void: var w := create_tween(); w.tween_property(black, "color:a", 0.0, 2.6).set_trans(Tween.TRANS_SINE)

func close() -> void:
	get_viewport().disable_3d=false
	picker=null
	reader=null
	if sheet:
		sheet.hide()
		sheet.queue_free()
		sheet=null
		kind=""
func open(k: String) -> Control:
	close()
	kind=k
	sheet=Control.new()
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(sheet)
	var dim:=ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.add_child(dim)
	if k in ["map","album"]:
		get_viewport().disable_3d=true
		dim.color=Color("0c1922")
		if k=="album":
			var m:=ShaderMaterial.new()
			m.shader=preload("res://game/sh/contours.gdshader")
			m.set_shader_parameter("elevation",main.world.tex.outer_height)
			dim.material=m
	else:
		dim.color=Color(.10,.09,.07,.0) if k in ["menu","reader","activities"] else Color(.10,.09,.07,.62)
		sheet.modulate.a=0
		create_tween().tween_property(sheet,"modulate:a",1.,.25)
	return sheet

func text(p: Control, t: String, pos: Vector2, size: int, col := INK, w := 400) -> Label: var l := Label.new(); l.text = t; label(l, size, col, false); l.add_theme_font_override("font", font(w)); l.position = pos; p.add_child(l); return l
func center(size: Vector2) -> Control:
	var c := Control.new(); c.set_anchors_preset(Control.PRESET_CENTER); c.position = -size / 2; c.size = size; var h := Control.new(); h.set_anchors_preset(Control.PRESET_CENTER); sheet.add_child(h); c.set_anchors_preset(Control.PRESET_TOP_LEFT); c.position = -size / 2; h.add_child(c); return c

func map(intro := false) -> void:
	open("map")
	if not atlas: atlas=preload("res://game/atlas.gd").new(main.world.d.spots)
	var c:=sheet
	picker=preload("res://game/map_picker.gd").new()
	c.add_child(picker)
	picker.setup(main,atlas,intro)

func notes()->void:
	open("notes")
	var notebook:=preload("res://game/ui/neighbour_notes.gd").new()
	sheet.add_child(notebook)
	notebook.setup(main)

func album(spots: Array, seen: Dictionary) -> void:
	open("album"); var cw := 336.0; var ch := 236.0; var c := center(Vector2(cw * 4 + 72, ch * 4 + 20)); text(c, "Открытки Лениногорска", Vector2(0, -8), 44, Color("f6efe0"))
	for i in spots.size():
		var s: Dictionary = spots[i]; var p := Vector2((i % 4) * (cw + 24), 66 + int(i / 4) * (ch + 14)); var card := Panel.new(); var sb := StyleBoxFlat.new(); var got: bool = seen.has(s.name); sb.bg_color = PAPER if got else Color(PAPER, 0.16); card.add_theme_stylebox_override("panel", sb); card.position = p; card.size = Vector2(cw, ch - 10); c.add_child(card)
		if got:
			var path := "user://cards/%d.jpg" % i
			if FileAccess.file_exists(path): var t := TextureRect.new(); t.texture = ImageTexture.create_from_image(Image.load_from_file(path)); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; t.position = Vector2(10, 10); t.size = Vector2(cw - 20, ch - 56); card.add_child(t)
			text(card, s.name, Vector2(12, ch - 45), 18, INK, 500)
		else:
			text(card, s.name, Vector2(14, ch * 0.42), 18, Color("cfc5b0", 0.55), 450)

var panel
func menu_time(h:float,condition:String)->void:
	if is_instance_valid(panel):panel.update_time(h,condition)

func menu(set_: Dictionary) -> void:
	open("menu")
	panel=preload("res://game/ui/pause_panel.gd").new()
	sheet.add_child(panel)
	panel.setup(main,set_)
	panel.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	panel.position=Vector2(42.,(sheet.size.y-panel.size.y)*.5)
	panel.grow_vertical=Control.GROW_DIRECTION_BOTH


func read_book()->void:
	if is_instance_valid(reader):return
	var preparing:=kind=="map" and is_instance_valid(picker)
	if preparing:
		# Keep the exact point, search, zoom and look angle for the return.
		picker.search.release_focus()
		picker.process_mode=Node.PROCESS_MODE_DISABLED
	else:open("reader")
	if not library:library=preload("res://game/leisure/library.gd").new()
	reader=preload("res://game/leisure/reader.gd").new()
	sheet.add_child(reader)
	reader.setup(main,library,preparing)
	if preparing:reader.back_to_map.connect(return_to_map)
	if main.get("outing"):reader.page_turned.connect(main.outing.fx.leaf)


func return_to_map()->void:
	if not is_instance_valid(reader) or not is_instance_valid(picker):return
	reader.hide()
	reader.queue_free()
	reader=null
	picker.process_mode=Node.PROCESS_MODE_INHERIT


func activities()->void:
	open("activities")
	var choices:=preload("res://game/ui/activity_menu.gd").new()
	sheet.add_child(choices)
	choices.setup(main)
