extends RefCounted
## The two existing ground grids keep their original coarse and distant
## meshes. Only tiles on which the observer can resolve a pile at a curb get
## a more finely tessellated copy. No mesh generation during a season change.
var pages:=preload("res://game/nature/ground_pages.gd").new()
var registered:=[{},{}]
var active:={}
var dense:ArrayMesh
var state:=Vector4(0,0,-1,-1)
var marks:=preload("res://game/nature/footprints.gd").new()

func textures(target: Dictionary) -> void:
	target.boot_depth=marks.texture
	var field:=Image.new()
	var result:=field.load_png_from_buffer(FileAccess.get_file_as_bytes("res://data/snow_routes.bin"))
	assert(result==OK)
	field.convert(Image.FORMAT_RG8)
	target.snow_routes=ImageTexture.create_from_image(field)
	for layer in ["01","02","03"]:
		for map in ["n","d","h","r"]:
			var key:String="snow_"+layer+"_"+map
			target[key]=load("res://tex/"+key+".jpg")

func register(tile:MeshInstance3D,outer:bool) -> void:
	var side:=200. if outer else 100.
	var key:=(Vector2(tile.position.x,tile.position.z)/side).round()
	registered[int(outer)][key]=[tile,tile.mesh,side]

func around(coordinates:Vector2,coverage:float,level:int)->void:
	marks.update(coordinates,coverage)
	var radius:=([0.,21.,29.][level] as float) if coverage>.029 else 0.
	var eye:=coordinates.snapped(Vector2(4,4)) if radius>.0 else Vector2.ZERO
	var settings:=Vector4(eye.x,eye.y,radius,float(level))
	if settings==state:return
	state=settings
	RenderingServer.global_shader_parameter_set("detail_grid",settings)
	pages.reset()
	var visible_tiles:={}
	if radius>.0:
		for grid in 2:
			var side:=200. if grid else 100.
			var key:=(eye/side).floor()
			for j in range(-1,2):
				for i in range(-1,2):
					var candidate:=key+Vector2(i,j)
					var dx:=eye-(candidate+.5*Vector2.ONE)*side
					if maxf(absf(dx.x),absf(dx.y))>side*.5+radius:continue
					var row:Array=registered[grid].get(candidate,[])
					if row.is_empty():continue
					var cell:MeshInstance3D=row[0]
					visible_tiles[cell]=row
					if pages.ready:
						cell.hide()
						pages.fill(cell,eye,radius)
						continue
					if not active.has(cell):
						cell.mesh=dense
						cell.scale=Vector3(side*.01,1.,side*.01)
						var bounds:=cell.custom_aabb
						bounds.size.x=100.
						bounds.size.z=100.
						cell.custom_aabb=bounds
	for cell:MeshInstance3D in active:
		if visible_tiles.has(cell):continue
		if pages.ready:
			cell.show()
			continue
		cell.mesh=active[cell][1]
		cell.scale=Vector3.ONE
		var bounds:=cell.custom_aabb
		bounds.size.x=active[cell][2]
		bounds.size.z=active[cell][2]
		cell.custom_aabb=bounds
	pages.finish()
	active=visible_tiles
