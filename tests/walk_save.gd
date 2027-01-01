extends SceneTree
## Exercise recovery and old settings without loading or modifying the player's walk.
const Save=preload("res://game/leisure/walk_save.gd")
var checks:=0
var problems:=0

func check(ok:bool,what:String)->void:
	checks+=1
	if ok:return
	problems+=1
	printerr("WALK SAVE ",what)

func _initialize()->void:
	var opts:={"quality":1,"flow":1,"people":2,"season":1,"weather":0,"fov":68.,"hour":18.3}
	Save.apply(opts,{"quality":3,"flow":"3","people":-2,"hour":INF,"season":2.5,"weather":30,"bad":2})
	check(opts=={"quality":1,"flow":1,"people":2,"season":1,"weather":0,"fov":68.,"hour":18.3},"reject bad menus")
	Save.apply(opts,{"quality":0.,"people":1.,"flow":2.,"year":3.58,"forecast":2.08,"hour":10.25,"fov":84.})
	check(opts.quality==0 and opts.people==1 and opts.flow==2,"preserve player preferences")
	check(is_equal_approx(opts.year,3.58) and is_equal_approx(opts.forecast,2.08) and opts.hour==10.25,"preserve climate")
	Save.apply(opts,{"fov":250,"music":-1.,"world":4.,"mouse":.0,"hour":-2.})
	check(opts.fov==95. and opts.music==.0 and opts.world==1. and opts.mouse>=.29 and opts.hour==22.,"finite bounds")
	var dir:="user://walk-test-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	var path:=dir+"/sample.json"
	check(DirAccess.make_dir_absolute(dir)==OK,"unique folder")
	var data:={"opt":opts,"seen":{"Берег":true},"notes":{"Яблони":true,"Аллея":false},"goal":"Аллея",
		"pin":{"x":35.25,"z":981.83,"title":"Старая тропинка","radius":2.5,"sx":36.75,"sz":984.25},
		"stories":{"cat":2.,"bun":1.},"topics":["anna/ch_vase","lida/ch_fish"],"photo_notes":{"cat":{"x":1.0,"z":24.2,"where":"Фонтан"}}}
	for i in 4:
		data.opt.hour=i+7.
		check(Save.write(data,path)==OK,"write %d"%i)
		var loaded:=Save.read(path)
		check(loaded.get("opt",{}).get("hour")==i+7,"read %d"%i)
		check(loaded.get("notes",{}).keys()==["Яблони","Аллея"],"conversation order")
		check(loaded.get("pin")==data.pin and loaded.get("photo_notes")==data.photo_notes,"pin and photograph")
		check(loaded.get("stories")==data.stories,"keep discoveries and unfinished stories")
		check(loaded.get("topics")==data.topics,"retain the order of recent anecdotes")
	check(Save.read_one(path+".bak").get("opt",{}).get("hour")==9.,"previous walk")
	var interrupted:=FileAccess.open(path,FileAccess.WRITE)
	if interrupted:
		interrupted.store_string('{"opt":')
		interrupted.close()
	check(Save.read(path).get("opt",{}).get("hour")==9.,"recover after interruption")
	check(Save.write(data,path)==OK and Save.read(path).get("opt",{}).get("hour")==10.,"write after recovery")
	check(Save.read_one(path+".bak").get("opt",{}).get("hour")==9.,"damaged save never replaces backup")
	check(DirAccess.make_dir_absolute(path+".new")==OK,"block temporary path")
	check(Save.write(data,path)!=OK and Save.read(path).get("opt",{}).get("hour")==10.,"failed write leaves current save")
	for file in [path+".new",path,path+".bak",dir]:
		check(DirAccess.remove_absolute(file)==OK,"remove test file")
	print("WALK SAVE ",checks," checks, ",problems," problems")
	quit(1 if problems else 0)
