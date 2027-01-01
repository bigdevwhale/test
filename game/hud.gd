class_name Hud extends CanvasLayer
## Few words over the view; a paper map with fast jump to landmarks, an album of 16 postcards, the menu.
var root := Control.new()
const Caption=preload("res://game/ui/walk_caption.gd")
var hint:=Caption.new()
var place:=Caption.new(true)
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
var front
var root_visible:=true
signal closing(kind_name:String)
var main: Node
const INK := Color("41332f")
const PAPER := Color("f4efe8")
const F := preload("res://tex/Literata.ttf")

func font(w := 400) -> FontVariation: var f := FontVariation.new(); f.base_font = F; f.variation_opentype = {"wght": w}; return f
func label(l: Label, size: int, col: Color, shade := true) -> Label:
	l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", col); l.add_theme_font_override("font", font(450))
	if shade: l.add_theme_color_override("font_shadow_color", Color(0.05, 0.04, 0.02, 0.22)); l.add_theme_constant_override("shadow_offset_y", 1); l.add_theme_constant_override("shadow_offset_x", 0); l.add_theme_constant_override("shadow_outline_size", 14)
	return l

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; root.set_anchors_preset(Control.PRESET_FULL_RECT); root.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(root)
	root.add_child(hint)
	root.add_child(place)
	label(clock, 30, Color("fbf6ee")); clock.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT); clock.grow_horizontal = Control.GROW_DIRECTION_BEGIN; clock.offset_left = -200; clock.offset_top = 44; clock.offset_right = -56; clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; clock.modulate.a = 0; root.add_child(clock)
	black.color = Color("16181b"); black.set_anchors_preset(Control.PRESET_FULL_RECT); black.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(black)

	tooltips()

## The stock grey tooltip belongs to the editor, not to this city.
static func tooltips()->void:
	const S:=preload("res://game/ui/summer.gd")
	var theme:=ThemeDB.get_default_theme()
	var slip:=S.UI.fill(Color("1c1f23f2"),3,Color("f5f6f738"),1,7)
	slip.content_margin_left=14.
	slip.content_margin_right=14.
	slip.content_margin_top=7.
	slip.content_margin_bottom=8.
	theme.set_stylebox("panel","TooltipPanel",slip)
	theme.set_color("font_color","TooltipLabel",S.LIGHT)
	theme.set_color("font_shadow_color","TooltipLabel",Color.TRANSPARENT)
	theme.set_font("font","TooltipLabel",S.type(520))
	theme.set_font_size("font_size","TooltipLabel",19)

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
	place.reveal=.0
	place.modulate.a=.0
	if t=="":return
	var w:=create_tween()
	title_fade=w
	w.tween_property(place,"modulate:a",1.,.51)
	w.parallel().tween_property(place,"reveal",1.,.88).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	w.tween_interval(hold)
	w.tween_property(place,"modulate:a",.0,1.04)
func hour(h: float, on: bool) -> void: clock.text = "%02d:%02d" % [int(h), int(h * 60) % 60]; clock.modulate.a = move_toward(clock.modulate.a, 0.9 if on else 0.0, 0.03)
func reveal() -> void: var w := create_tween(); w.tween_property(black, "modulate:a", 0.0, 1.24).set_trans(Tween.TRANS_SINE)

func close() -> void:
	get_viewport().disable_3d=false
	picker=null
	reader=null
	if sheet:
		closing.emit(kind)
		if front:
			front.restore()
			front=null
		root.visible=root_visible
		sheet.hide()
		sheet.queue_free()
		sheet=null
		kind=""
func open(k: String) -> Control:
	close()
	kind=k
	root_visible=root.visible
	root.hide()
	sheet=Control.new()
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(sheet)
	var dim:=ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.add_child(dim)
	if k in ["map","album","garage"]:
		get_viewport().disable_3d=true
		dim.color=Color("1c1f22")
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

func home(opening:bool,highlight:="")->void:
	var menu_screen:=preload("res://game/ui/front.gd").new()
	preload("res://game/ui/summer.gd").screen(main,"title" if opening else "pause",menu_screen,1. if opening else 1.17,1. if opening else .79)
	front=menu_screen
	front.setup(main,opening,highlight)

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

func album(spots:Array,seen:Dictionary)->void:
	open("album")
	var pages:=preload("res://game/ui/postcard_album.gd").new()
	sheet.add_child(pages)
	pages.setup(main,spots,seen)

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


func garage()->void:
	open("garage")
	var gallery:=preload("res://game/ui/vehicle_gallery.gd").new()
	sheet.add_child(gallery)
	gallery.setup(main)

func activities()->void:
	open("activities")
	var choices:=preload("res://game/ui/activity_menu.gd").new()
	sheet.add_child(choices)
	choices.setup(main)
