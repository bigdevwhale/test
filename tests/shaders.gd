extends SceneTree
## Check every project shader with the same renderer used by the game. A
## GDScript --check-only pass cannot detect errors in runtime ShaderMaterials.
func _initialize()->void:
	var total:=0
	for file in DirAccess.get_files_at("res://game/sh"):
		if not file.ends_with(".gdshader"):continue
		var shader:Shader=load("res://game/sh/"+file)
		if not shader:
			quit(1)
			return
		var material:=ShaderMaterial.new()
		material.shader=shader
		material.get_rid()
		shader.get_shader_uniform_list()
		total+=1
	print("Loaded ",total," shaders")
	quit(0)
