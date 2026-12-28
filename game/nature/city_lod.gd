extends RefCounted
## Bake one simplified surface per group of city blocks. A building stays
## full resolution in the street. From the hill it keeps the original roof,
## window pattern, parapets, night lights and silhouette in one draw.
const SURFACE:=preload("res://game/sh/skyline.gdshader")
const GLASS:=["facade","rooms","glazing","window_glass","curtain","store","room","mirror"]
const LIGHT:=["lamp","lit","led","glow"]
const STOP:=["water","jet","flame","falls","leaves","hedge","parterre","flower","lawn","rope_leaf","traffic"]
const DISTANCE:=462.
var tiles:={}
var detail_triangles:=0
var distant_triangles:=0

class Lot:
	var points:=PackedVector3Array()
	var normal:=PackedVector3Array()
	var colors:=PackedColorArray()
	var index:=PackedInt32Array()
	var ids:=PackedInt32Array()

	func simplify(a:Array,glass:bool,light:bool)->void:
		var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var n:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
		var c:PackedColorArray=a[Mesh.ARRAY_COLOR]
		for j in range(0,v.size(),4):
			var u:=v[j+1]-v[j]
			var w:=v[j+3]-v[j]
			var us:=u.length_squared()
			var ws:=w.length_squared()
			# Thin flashings and interior slats fall below a pixel. Keep long
			# structural lines, eaves, larger railings and all lit openings.
			var small:=minf(us,ws)
			# At 462 m a pixel is about .6 m wide. Undersides of eaves are not seen from there.
			if not glass and not light and (us*ws<.06 or (small<.0225 and maxf(us,ws)<64.) or small<.005 or (n[j].y<-.7 and small<4.)):continue
			if light and us*ws<.0026:continue
			var color:=c[j]
			if glass:
				color.a=.417
			elif light:color.a=.847
			else:color.a=.0
			for i in range(j,j+4):
				points.append(v[i])
				normal.append(n[i])
				colors.append(color)
			var pos:=points.size()-4
			index.append(pos)
			index.append(pos+2)
			index.append(pos+1)
			index.append(pos)
			index.append(pos+3)
			index.append(pos+2)

	func finish()->ArrayMesh:
		var mesh:=ArrayMesh.new()
		var a:=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=points
		a[Mesh.ARRAY_NORMAL]=normal
		a[Mesh.ARRAY_COLOR]=colors
		a[Mesh.ARRAY_INDEX]=index
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		return mesh

func collect(id:int,key:String,a:Array)->void:
	if key.count("|")!=2:return
	var mat:=key.get_slice("|",0)
	if mat in STOP:return
	var vertices:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var indices:PackedInt32Array=a[Mesh.ARRAY_INDEX]
	if vertices.size()%4 or vertices.size()/4*6!=indices.size():return
	# All of Town.quad uses the same winding and independent corner normals.
	if indices[1]!=2 or indices[2]!=1 or indices[-2]!=vertices.size()-1:return
	var group:=Vector2i(int(key.get_slice("|",1)),int(key.get_slice("|",2)))
	if not tiles.has(group):tiles[group]=Lot.new()
	var lot:Lot=tiles[group]
	lot.ids.append(id)
	lot.simplify(a,mat in GLASS,mat in LIGHT)
	detail_triangles+=indices.size()/3

func pack()->Array:
	var out:=[]
	for lot:Lot in tiles.values():
		if lot.index.size()<24:continue
		out.append([lot.ids,lot.finish()])
		distant_triangles+=lot.index.size()/3
	print("City horizon ",out.size()," tiles, ",detail_triangles," -> ",distant_triangles," triangles")
	tiles.clear()
	return out

static func mount(owner:Node3D,detail:Array[MeshInstance3D],data:Array)->void:
	if DisplayServer.get_name()=="headless" or OS.has_environment("LN_BENCH_FULL_CITY"):return
	var mat:=ShaderMaterial.new()
	mat.shader=SURFACE
	for row in data:
		var node:=MeshInstance3D.new()
		node.mesh=row[1]
		node.material_override=mat
		node.visibility_range_begin=DISTANCE
		node.visibility_range_begin_margin=16.
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		owner.add_child(node)
		for id:int in row[0]:
			var child:=detail[id]
			child.visibility_parent=child.get_path_to(node)
