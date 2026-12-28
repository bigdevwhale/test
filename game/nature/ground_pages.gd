extends RefCounted
## A height sample represents 2 m in town, 4 m farther out. Shadows only
## need that grid. Split an active snow tile into smaller square patches
## so that the 25 cm snow surface is submitted just around the walker.
var subtiles:Array[MeshInstance3D]=[]
var base: ArrayMesh
var snow: ArrayMesh
var field: ArrayMesh
var fine: ArrayMesh
var material: ShaderMaterial
var count:=0
var ready:=false

func setup(world:World,grids:Array)->void:
	if OS.has_environment("LN_BENCH_FULL_TERRAIN"):return
	ready=true
	base=world.plate(100,100.)
	snow=world.plate(100,25.)
	field=world.plate(25,25.)
	fine=world.plate(50,25.)
	var occluder:=ShaderMaterial.new()
	occluder.shader=preload("res://game/sh/ground_shadow.gdshader")
	world.feed(occluder)
	var proxy:=world.plate(50,100.)
	var large:=world.plate(50,200.)
	for i in 2:
		for row:Array in grids[i].values():
			var tile:MeshInstance3D=row[0]
			material=tile.material_override
			if i==0:
				row[1]=base
				tile.mesh=base
			tile.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var low:=MeshInstance3D.new()
			low.mesh=large if i else proxy
			low.material_override=occluder
			low.custom_aabb=tile.custom_aabb
			low.position=tile.position
			low.visibility_range_end=tile.visibility_range_end+7.5
			low.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			world.add_child(low)

func reset()->void:
	count=0

func fill(tile:MeshInstance3D,eye:Vector2,radius:float)->void:
	var rect:=tile.custom_aabb
	var side:=rect.size.x
	var k:=side*.01
	rect.size.x=25.
	rect.size.z=25.
	var axes:=Basis.from_scale(Vector3(k,1,k))
	var root:=Vector2(tile.position.x,tile.position.z)
	var look:=eye-root
	for j in 4:
		for i in 4:
			var p:=Vector2(i,j)*25.*k
			var d:=(look-(p+Vector2.ONE*(12.5*k))).abs() - Vector2.ONE*(12.5*k)
			var near:=maxf(d.x,d.y)
			var mesh:=snow if near<radius*.747 else (fine if near<radius+9. else field)
			if count>=subtiles.size():
				var mi:=MeshInstance3D.new()
				mi.material_override=material
				mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				subtiles.append(mi)
				tile.get_parent().add_child(mi)
			var block:=subtiles[count]
			if block.mesh!=mesh:block.mesh=mesh
			block.custom_aabb=rect
			block.transform=Transform3D(axes,tile.position+Vector3(p.x,0,p.y))
			block.show()
			count+=1

func finish()->void:
	for i in range(count,subtiles.size()):subtiles[i].hide()
