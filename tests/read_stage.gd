extends SceneTree
# Layout + non-interactive keyboard and file tests for the in-game reader.
const Shelf=preload("res://game/leisure/library.gd")
const Reader=preload("res://game/leisure/reader.gd")
var folder:=""
var reader:Reader
var prefix:="readstage"
var checks:=0
var problems:=0
var action:=""

func _initialize()->void:
	for k in OS.get_cmdline_user_args():
		if k.begins_with("prefix="):prefix=k.trim_prefix("prefix=")
	run.call_deferred()

func verify(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		problems+=1
		printerr("READ ERROR ",what)

func command(k:String)->void:action=k

func key(k:Key)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=k
	e.pressed=true
	root.push_input(e,true)

func shot(tag:String)->void:
	if DisplayServer.get_name()=="headless":return
	for i in 12:await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	print("Books ",tag," ",img.save_jpg("res://build/%s_%s.jpg"%[prefix,tag],.963))

func run()->void:
	folder="user://reading_test_%d/"%Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var lib:=Shelf.new(folder)
	var bg:=TextureRect.new()
	root.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture=preload("res://tex/lake_view.jpg")
	reader=Reader.new()
	root.add_child(reader)
	reader.setup(self,lib)
	await process_frame
	await shot("first")
	verify(reader.page.next>0 and not reader.shelf,"first page")
	var next:=reader.page.next
	key(KEY_RIGHT)
	verify(lib.place==next,"right")
	key(KEY_LEFT)
	verify(lib.place==0,"left")
	key(KEY_EQUAL)
	verify(lib.pt==27,"resize")
	reader.toggle_light()
	await shot("night")
	key(KEY_TAB)
	verify(reader.shelf,"shelf")
	var input:=folder+"Заметки.txt"
	var text:="Сосновая аллея\n\n"+(Shelf.STORY+"\n").repeat(11)+"\n"+"Толькооднастрока".repeat(115)
	var f:=FileAccess.open(input,FileAccess.WRITE)
	f.store_string(text)
	f.close()
	reader.select_path(input)
	var start:=Time.get_ticks_msec()
	while reader.loader.is_started() and Time.get_ticks_msec()<start+9000:await process_frame
	verify(not reader.shelf and lib.text==text,"open from file signal")
	if not reader.shelf:
		key(KEY_TAB)
		await shot("shelf")
		key(KEY_ESCAPE)
		for point in [19,21,25,33,39]:
			reader.change(point-lib.pt)
			lib.jump(0)
			reader.page.refresh(lib)
			var n:=0
			var combined:=""
			while n<256:
				n+=1
				combined+="".join(reader.page.rows)
				if reader.page.next<0:break
				if reader.page.next<=lib.place:
					verify(false,"page loop")
					break
				reader.turn(1)
			verify(combined.replace(" ","").replace("\n","")==text.replace(" ","").replace("\n",""),"lines at %d px, %d pages"%[point,n])
		key(KEY_HOME)
		verify(lib.place==0,"home key")
		key(KEY_END)
		verify(lib.place>0 and reader.page.next<0,"end key")
		key(KEY_LEFT)
		var prev:=lib.place
		key(KEY_R)
		var reopened:=Shelf.new(folder)
		verify(prev>0 and reopened.open(reopened.selected) and reopened.place==prev and action=="go","close and restore")
	reader.queue_free()
	bg.queue_free()
	await process_frame
	var dir:=DirAccess.open(folder)
	for item in dir.get_files():dir.remove(item)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(folder))
	print("Read stage ",checks," checks, ",problems," problems")
	quit(0 if problems==0 else 1)
