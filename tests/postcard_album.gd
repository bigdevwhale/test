extends "res://tests/ui_stage.gd"
## Reuses the real map backdrop but never reads a player's postcards or writes
## to their save. Godot --path . --single-threaded-scene --script res://tests/postcard_album.gd -- <prefix>.
const Album=preload("res://game/ui/postcard_album.gd")
const OUT:="res://build/novellas/postcards/"
class SampleAlbum:
	extends "res://game/ui/postcard_album.gd"
	func _card_path(index:int)->String:
		# A private, generated test image, never any user data.
		return "res://build/novellas/postcards/sample.jpg" if index==0 else ""

var album:Control
var gpu:=false
var tag:="album"

func _initialize()->void:
	call_deferred("go")

func shot(title:String)->void:
	await process_frame
	await process_frame
	if not gpu:return
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	print("Capture ",title," ",img.save_jpg(OUT+tag+"_"+title+".jpg",.972))

func show_album(collected:Dictionary)->void:
	var sheet:=game.hud.open("album")
	album=Album.new()
	sheet.add_child(album)
	album.setup(game,game.world.d.spots,collected)
	sheet.modulate.a=1.

func settle(control:Control=null)->void:
	var view:=control if control else album
	view._process(1.)
	await process_frame
	await process_frame

func go()->void:
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():tag=args[0]
	gpu=DisplayServer.get_name()!="headless"
	DirAccess.make_dir_recursive_absolute(OUT)
	root.add_child(game)
	game.setup()
	show_album(game.seen)
	await shot("book")
	var original:Dictionary=game.seen.duplicate()
	expect(album.owned.size()==7 and album.spreads==4 and album.selected==0,"opening spread")
	expect(album.captured.is_empty(),"preview collection must not read any user files")
	key(KEY_ENTER)
	await settle()
	expect(album.large==0,"enlarge first")
	await shot("front")
	key(KEY_RIGHT)
	expect(album.large==2,"arrows skip unknown views")
	mouse(Vector2(960.,500.),MOUSE_BUTTON_WHEEL_DOWN)
	expect(album.large==4,"wheel across pages")
	key(KEY_ESCAPE)
	expect(album.large<0 and album.selected==4 and album.spread==1,"back to same spread")
	await settle()
	await shot("ponds")
	key(KEY_DOWN)
	expect(album.selected==5,"next card")
	key(KEY_ENTER)
	expect(game.last.get("action")=="map","missing postcard points to map")
	key(KEY_RIGHT)
	expect(album.selected==7,"other leaf")
	key(KEY_PAGEDOWN)
	album._process(.133)
	await shot("turn")
	await settle()
	expect(album.spread==2 and album.selected==11,"page turn")
	key(KEY_END)
	await settle()
	expect(album.spread==3 and album.selected==15,"last postcard")
	var pos:Vector2=album.layout*Album.Leaf.centre(15)
	mouse(pos)
	expect(album.large==15,"click postcard")
	key(KEY_O)
	expect(game.last.get("action")=="back","O closes viewer and album")
	key(KEY_ESCAPE)
	await settle()
	mouse(album.layout*album.hit[Album.TAB].get_center())
	await settle()
	expect(album.spread==0 and album.selected==0,"index tabs")
	mouse(album.layout*Album.Leaf.centre(1))
	expect(game.last.get("action")=="map","mouse on blank")
	key(KEY_ESCAPE)
	expect(game.last.get("action")=="back","leave album")
	expect(original==game.seen,"album preserves save data")
	show_album({})
	await shot("empty")
	expect(album.owned.is_empty() and album.large<0,"new game")
	key(KEY_ENTER)
	expect(game.last.get("action")=="map","empty collection can be started")
	var all_seen:={}
	for spot in game.world.d.spots:all_seen[spot.name]=true
	show_album(all_seen)
	await shot("full")
	for i in 4:
		key(KEY_PAGEDOWN)
		await settle()
	for i in 16:
		expect(album.pictures.get(i)!=null,"fallback photograph "+str(i))
	await shot("end")
	# Decode an actual JPEG using the same loader as a player's card. The
	# 2:3 portrait exercises the containment and caption in the large view.
	var sample:=Image.create(320,480,false,Image.FORMAT_RGB8)
	sample.fill(Color("e39f59"))
	sample.fill_rect(Rect2i(0,200,320,280),Color("28494b"))
	expect(sample.save_jpg(OUT+"sample.jpg",.91)==OK,"fixture JPEG")
	var sample_album:=SampleAlbum.new()
	game.hud.open("album").add_child(sample_album)
	sample_album.setup(game,game.world.d.spots,game.seen)
	expect(sample_album.captured.has(0) and not sample_album.captured.has(2),"file takes precedence over fallback")
	expect(sample_album.pictures[0].get_size()==Vector2(320.,480.),"stored dimensions")
	key(KEY_ENTER)
	await settle(sample_album)
	expect(sample_album.large==0,"own shot opened")
	key(KEY_RIGHT)
	expect(sample_album.large==2,"own and archival shots paged together")
	game.finish()
	game.queue_free()
	await process_frame
	print("Postcards ",checks," checks, ",failures," failures")
	quit(1 if failures>0 else 0)
