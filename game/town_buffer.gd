extends Resource
## Read-only snapshot of static ArrayMeshes. Keep material overrides, moving
## objects, simulation and collisions in the regular builder.
const PATH := "res://data/architecture.res"
const DYNAMIC := ["atlas","cartography","destination","flora","hud","life","main","map_picker",
	"opening","player","sky","sound","vehicles","crowd","people","citizens","pedestrians"]
@export var keys:=PackedStringArray()
@export var tiles:Array[ArrayMesh]=[]
@export var inputs:Dictionary={}
@export var horizon:Array=[]
@export var signs:Dictionary={}

static func signature() -> Dictionary:
	var source := {}
	var street_source:=""
	for name in DirAccess.get_files_at("res://game"):
		if not name.ends_with(".gd") or name.get_basename() in DYNAMIC:continue
		source[name]=FileAccess.get_md5("res://game/"+name)
		street_source+="\n"+FileAccess.get_file_as_string("res://game/"+name)
	var street_files:=DirAccess.get_files_at("res://game/streets") if DirAccess.dir_exists_absolute("res://game/streets") else PackedStringArray()
	var check_more:=true
	while check_more:
		check_more=false
		for name in street_files:
			var path:="streets/"+String(name)
			if not name.ends_with(".gd") or source.has(path) or not street_source.contains("res://game/"+path):continue
			source[path]=FileAccess.get_md5("res://game/"+path)
			street_source+="\n"+FileAccess.get_file_as_string("res://game/"+path)
			check_more=true
	for name in ["world.json","city.json","plot_boundaries.json","plot_lamps.json","height.bin","city_h.bin","transport.json","splat1.bin","splat2.bin","streetpark.bin","yashlek.bin","bronze.bin"]:
		source[name]=FileAccess.get_md5("res://data/"+name)
	if FileAccess.file_exists("res://data/yards.json"):
		source.yards=FileAccess.get_md5("res://data/yards.json")
	source.horizon=FileAccess.get_md5("res://game/nature/city_lod.gd")
	source.craft=FileAccess.get_md5("res://game/nature/rescue_craft.gd")
	source.font=FileAccess.get_md5("res://tex/PTSans-Bold.ttf")
	return source

func current() -> bool:
	if keys.size()!=tiles.size() or keys.is_empty():return false
	if not OS.has_feature("editor"):return true
	return inputs==signature()

func write_out() -> Error:
	# A broken input mesh must never replace a usable older snapshot.
	if keys.size()!=tiles.size() or keys.is_empty() or horizon.is_empty():return ERR_INVALID_DATA
	for t in tiles:
		if not t or t.get_surface_count()==0 or t.surface_get_array_len(0)==0:return ERR_INVALID_DATA
	inputs=signature()
	# A second game can keep using the old complete resource until this one
	# has been written successfully. Only the offline builder writes here.
	var folder:=ProjectSettings.globalize_path("res://build")
	var made:=DirAccess.make_dir_recursive_absolute(folder)
	if made!=OK:return made
	var pending:="res://build/architecture_%d.res"%OS.get_process_id()
	var result:=ResourceSaver.save(self,pending,ResourceSaver.FLAG_COMPRESS)
	if result!=OK:return result
	var check:=FileAccess.open(pending,FileAccess.READ)
	if check==null:return FileAccess.get_open_error()
	var complete:=check.get_length()>tiles.size()*1024 and check.get_buffer(4).get_string_from_ascii() in ["RSCC","RSRC"]
	check.close()
	if not complete:return ERR_FILE_CORRUPT
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(pending),ProjectSettings.globalize_path(PATH))
