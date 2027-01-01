extends RefCounted
## Existing walk.json files are read as before. Store a complete replacement
## beside the save, so a failed write cannot truncate the last good walk.
const Climate=preload("res://game/nature/climate.gd")
const PATH:="user://walk.json"
static var SWITCHES:={"people":2,"flow":2,"quality":2,"season":Climate.SEASONS.size()-1,"weather":Climate.WEATHER.size()-1}
const RANGES:={"music":Vector2(0.,1.),"world":Vector2(0.,1.),"fov":Vector2(55.,95.),"mouse":Vector2(.3,2.5)}

static func apply(options:Dictionary,source:Dictionary)->void:
	for key:String in source:
		var v=source[key]
		if not (v is float or v is int) or not is_finite(float(v)):continue
		if SWITCHES.has(key):
			if v>=0 and v<=SWITCHES[key] and int(v)==v:options[key]=int(v)
		elif RANGES.has(key):
			var limits:Vector2=RANGES[key]
			options[key]=clampf(v,limits.x,limits.y)
		elif key=="hour":options.hour=fposmod(v,24.)
		elif key=="forecast":options.forecast=fposmod(v,Climate.FRONT_HOURS*Climate.WEATHER_SEQUENCE.size())
		elif key=="year":options.year=fposmod(v,4.)

static func read_one(path:String)->Dictionary:
	if not FileAccess.file_exists(path):return {}
	var file:=FileAccess.open(path,FileAccess.READ)
	if not file:return {}
	var json:=JSON.new()
	if json.parse(file.get_as_text())!=OK or not json.data is Dictionary:return {}
	return json.data

static func read(path:=PATH)->Dictionary:
	# A crash between renames leaves the previous complete save in place.
	for name:String in [path,path+".bak",path+".new"]:
		var data:=read_one(name)
		if not data.is_empty():return data
	return {}

static func write(data:Dictionary,path:=PATH)->Error:
	var temp:=path+".new"
	var prev:=path+".bak"
	# Dictionary insertion order records the order of the conversations.
	var text:=JSON.stringify(data,"",false)
	var file:=FileAccess.open(temp,FileAccess.WRITE)
	if not file:return FileAccess.get_open_error()
	var ok:=file.store_string(text)
	file.flush()
	var error:=file.get_error()
	file.close()
	if error!=OK:return error
	if not ok or FileAccess.get_file_as_string(temp)!=text:return ERR_FILE_CANT_WRITE
	var old:=read_one(path)
	if not old.is_empty():
		error=DirAccess.rename_absolute(path,prev)
		if error!=OK:return error
	error=DirAccess.rename_absolute(temp,path)
	if error!=OK and not old.is_empty() and not FileAccess.file_exists(path):
		DirAccess.rename_absolute(prev,path)
	return error
