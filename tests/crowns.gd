extends SceneTree
## Bake two colour atlases and one compact normal atlas in an offscreen viewport.
## The editable project automatically falls back to in-game rendering if the
## tree geometry, materials or branch textures have since changed.
func _initialize()->void:
	capture.call_deferred()

func capture()->void:
	var w:=World.new()
	var plant:=Flora.new()
	root.add_child(w)
	w.add_child(plant)
	plant.world=w
	plant.materials()
	plant.read_trees()
	plant.bake()
	await process_frame
	await RenderingServer.frame_post_draw
	var images:=await plant.render_atlas()
	var dst:=FileAccess.open("res://build/crowns.new",FileAccess.WRITE)
	if dst==null:
		quit(1)
		return
	dst.store_32(0x33495246)
	dst.store_pascal_string(plant.atlas_key())
	for i in images.size():
		var im:=images[i]
		var coverage:=0
		var probes:=0
		for z in range(0,im.get_height(),5):
			for x in range(0,im.get_width(),5):
				if im.get_pixel(x,z).a>.48:coverage+=1
				probes+=1
		var silhouette:=float(coverage)/probes
		if silhouette<.037 or silhouette>.81:
			push_error("Empty or invalid tree atlas")
			quit(1)
			return
		var result:=im.compress(Image.COMPRESS_S3TC)
		print("Atlas ",i," coverage ",snappedf(silhouette,.001)," format ",im.get_format()," compression ",result)
		if im.get_format() not in [Image.FORMAT_RGBA8,Image.FORMAT_DXT5]:
			quit(1)
			return
		var source:=im.get_data()
		var packed:=source.compress(FileAccess.COMPRESSION_ZSTD)
		dst.store_16(im.get_width())
		dst.store_16(im.get_height())
		dst.store_16(im.get_format())
		dst.store_32(source.size())
		dst.store_32(packed.size())
		dst.store_buffer(packed)
	dst.close()
	if DirAccess.rename_absolute(ProjectSettings.globalize_path("res://build/crowns.new"),
		ProjectSettings.globalize_path(Flora.CROWN_DATA))!=OK:
		quit(1)
		return
	var ready:=plant.load_atlas()
	quit(0 if ready else 1)
