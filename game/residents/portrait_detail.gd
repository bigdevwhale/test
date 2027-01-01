extends RefCounted
## An optional mesh extension. Apply selected surfaces once while
## reading PED4, before uploading the arrays. No extra nodes or draw calls.
const PATH:="res://data/portrait_meshes.bin"

## Head landmarks in millimetres. See tools/folk_details.py for the eye
## centres. Columns are eye y/z from the pivot, then offsets from the eyes
## to the nose tip (y/z), mouth, chin, brow and rear jaw (y).
const LANDMARKS:=[
	[ 82.3,121.5, -41,  31,   -75,-108,  25, -84], # 0
	[ 87.1,121.6, -48,  40,   -72,-123,  19, -85], # 1
	[ 83.2,125.3, -46,  42,   -78,-116,  26, -94], # 2
	[ 82.4,123.7, -47,  33,   -76,-116,  16, -97], # 3
	[ 77.1,115.9, -50,  39,   -70,-102,  17, -83], # 4
	[ 71.8,104.8, -28,  41,   -66,-103,  23, -75], # 5
	[ 74.5,108.2, -37,  39,   -69, -99,  23, -69], # 6
	[ 69.4, 98.3, -29,  40,   -62, -97,  21, -74], # 7
	[ 69.2, 99.6, -31,  38,   -64, -98,  20, -77], # 8
	[ 65.4, 93.2, -31,  37,   -59, -93,  30, -75], # 9
	[ 67.1, 94.1, -28,  40,   -60, -93,  21, -74], # 10
	[ 79.3,115.6, -40,  33,   -73,-107,  25, -82], # 11
	[ 88.1,133.2, -50,  35,   -81,-119,  17,-103], # 12
	[ 80.5,120.6, -45,  44,   -77,-116,  22, -91], # 13
	[ 81.3,122.1, -52,  40,   -75,-110,  19, -87], # 14
	[ 82.4,115.2, -44,  36,   -68,-114,  16, -79], # 15
	[ 74.6,110.9, -37,  26,   -66, -96,  21, -76], # 16
	[ 70.3,101.6, -28,  42,   -63, -99,  22, -74], # 17
	[ 76.5,  112, -39,  43,   -69,-100,  24, -71], # 18
	[ 72.5,101.8, -30,  41,   -66,-102,  20, -78], # 19
	[ 71.6,103.3, -33,  41,   -65,-103,  23, -80], # 20
	[ 65.4, 91.7, -28,  40,   -57, -89,  21, -72], # 21
	[ 72.9,106.9, -28,  40,   -67,-104,  23, -77], # 22
	[ 78.1,115.6, -38,  34,   -71,-107,  25, -72], # 23
	[ 78.1,118.8, -31,  29,   -72,-106,  26, -81], # 24
	[ 69.5,104.9, -21,  31,   -60, -91,  22, -71], # 25
	[ 68.8,104.3, -27,  25,   -63, -93,  24, -72], # 26
	[ 76.5,114.8, -23,  35,   -66,-101,  25, -78], # 27
]

## Individual displacements in mm, four groups of four per cast member.
## Cheek width, hollow, jaw angle width, chin length.
## Projection of the chin, brow, nasal bridge and tip.
## Nostril width, tip lift, mouth width, outer brow lift.
## Eye spacing, lip corner lift, lip projection, chin width.
const FEATURES:=[
	[ 1.6, 4.7,-1.7, 3.8,   3.4, 2.4, 2.5, 2.9,  -0.9,-1.1, 1.3,-1.1,  -0.4,-0.6, 0.5, 1.2], # 0
	[ 0.5, 2.4,-1.7,-0.5,   1.3, 2.8, 1.6,-1.5,   0.7,-0.4, 1.2,-0.5,  -1.5,-0.1,-0.2, 1.8], # 1
	[ 0.8, 5.0,-2.1, 2.4,   3.6, 2.2,  -1,-2.2,   1.6, 1.4, 6.2, 1.3,   0.9, 0.8, 1.1, 1.8], # 2
	[ 1.5, 5.6,-2.4, 2.8,   3.5, 3.5, 2.1, 1.4,  -1.3,-0.4, 2.3,-1.5,  -0.8,-0.4, 1.4,-1.9], # 3
	[ 1.4, 5.2,-0.4, 1.9,   3.8, 2.7, 0.6,-3.3,   0.7, 1.2,-0.8,  -1,  -0.2,-1.2,-0.8, 1.5], # 4
	[ 2.4, 4.2,-2.7,-1.6,   2.4, 0.8,-1.6,-2.4,  -0.4, 1.3, 0.3, 1.4,     1, 0.8, 1.3,-2.4], # 5
	[ 1.4, 3.2,-1.6,-1.5,   2.8, 1.6, 0.9,-1.1,   1.3, 0.7, 1.7, 1.1,    -1, 0.2, 1.2,-1.6], # 6
	[ 0.6, 4.3,-2.8, 3.4,   2.3, 1.6, 2.3, 0.4,  -1.1,-2.8,-0.4, 1.9,  -0.9,-0.6, 0.1,-1.8], # 7
	[ 0.5, 3.6,-1.8,-2.5,   2.6, 0.9,-1.8,-3.8,   0.7, 1.8,   1,-0.5,   1.5,   1, 1.4,-0.6], # 8
	[ 2.7,   5,-1.4, 1.7,   3.1, 2.4, 2.2, 0.9,  -0.9,-2.3,-0.6,-1.4,  -0.2,-0.8,-0.3,-1.5], # 9
	[ 0.6, 2.6, 1.7,-0.8,   2.3, 1.2,-1.4,-2.5,   1.4,   1, 1.6, 0.6,   0.9, 0.1, 0.7, 1.4], # 10
	[ 3.1, 5.4,-1.9,-1.1,   0.4,1.35,-0.65,-1.1,   0.9, 0.9, 0.6, 1.2,   1.1, 1.5, 1.6,-2.5], # 11
	[   1, 4.7, 3.8,-1.2,     3, 2.1,-1.9,-2.3,   1.9, 1.6, 3.2,-0.5,   1.1, 0.1, 0.6, 3.3], # 12
	[ 1.6, 5.4,-1.2, 0.7,   3.8, 2.7,-0.2,-4.2,  -0.7, 0.7, 4.1,-0.5,    -1,-0.1,-0.1, 0.4], # 13
	[ 2.1, 2.6, 2.8, 1.6,   4.1, 1.4,-1.2,-3.4,   1.7, 2.4, 2.4, 0.7,   0.4, 0.6, 1.0, 2.6], # 14
	[ 1.7, 3.4,-1.6,-2.4,   0.4, 1.3,-0.7,-2.9,  -0.6, 1.8, 0.9, 1.4,   0.4, 0.7, 1.0, 0.2], # 15
	[ 1.6, 3.1, 3.2, 0.8,   2.7, 3.1,-0.4, 1.5,   1.8, 1.2, 4.2,-1.6,   0.3,-0.6,-0.6, 2.8], # 16
	[ 1.8, 5.5,-2.3, 4.6,   2.2, 2.1, 2.8, 0.4,  -1.3,-3.2, 1.2,-1.3,  -0.9,-0.1, 0.2,-1.4], # 17
	[ 2.2, 4.8,-1.2, 2.2,   4.1, 2.1, 0.3,-2.1,  -0.9,-0.2, 0.8,-0.4,   0.8, 0.2, 0.2, 1.8], # 18
	[ 2.5,   5, 2.4,-2.3,   3.1,   1,-0.9,-3.8,   1.6, 1.7, 1.1,-0.9,     0, 0.9, 1.7, 2.7], # 19
	[ 1.1, 4.6, 1.8,-0.8,   3.4, 1.9, 1.2, 0.5,  -0.4, 0.4, 2.8, 1.4,  -0.6, 0.5, 0.4, 1.8], # 20
	[ 2.1, 4.2,-1.6, 1.4,   3.2, 1.5, 1.4,-0.8,  -0.6,-1.4, 1.4, 1.3,   0.3, 0.6,-0.1,-0.8], # 21
	[ 0.4, 3.7,   3,-0.3,   3.2,   2,-1.7,-4.2,   1.8, 0.9, 2.2,-1.1,   0.6,-0.7,-0.3, 3.1], # 22
	[ 1.5, 2.4,-0.9, 1.9,     3, 1.2, 0.5, 0.5,   0.4, 0.4, 1.7, 0.9,  -0.7, 0.4, 0.4, 0.4], # 23
	[ 1.8, 2.7,-2.3, 0.2,   3.8, 0.4,-1.2,-0.8,     1, 0.5,   1, 1.1,   0.9, 0.8, 0.9,-1.8], # 24
	[ 0.8, 1.8,-0.5,-0.3,   1.7,   1,-0.3,-0.6,   0.6,-1.4,-0.3, 0.2,  -0.6, 0.7, 0.5, 0.5], # 25
	[ 0.2, 2.9,   2, 3.5,     4, 1.2, 1.9, 2.8,  -0.6,-2.7, 1.7,-0.9,  -0.6,-0.3, 0.2, 2.2], # 26
	[ 1.8, 3.3,  -2, 2.1,   0.7, 0.6, 1.5, 0.5,  -0.8,-3.6,   2, 1.1,     1, 0.3,-0.4,  -2], # 27
]

## Secondary planes, in mm. Temple width, forehead depth, orbit height
## and middle-face length. Bridge width, upper lip peak, lower lip
## projection and mandibular width halfway from the chin to the ear.
## Kept separate from the primary landmarks so relatives need not share
## the same eye spacing, hairline slope or proportions below the nose.
const PLANES:=[
	[-3.4, 2.8, 1.6, 2.5,  -1.1, 1.4, 0.9,-1.7], # 0
	[ 1.4,-3.3,-1.8, 0.1,   1.1, 0.6,-0.6, 1.7], # 1
	[ 2.8, 1.4,-1.6,-1.3,   1.4, 0.9, 0.3,-2.5], # 2
	[-2.2,-2.1, 2.2,-0.4,  -0.5, 1.7, 1.1,-3.1], # 3
	[-2.4,-2.6,-2.1, 1.9,  -1.2, 0.4,-1.1,-1.6], # 4
	[-2.1,-2.4,-1.8, 1.6,   0.4, 1.5, 1.4, 0.7], # 5
	[ 2.6, 3.2, 2.4,-1.4,   0.8, 0.8, 1.6,-1.9], # 6
	[ 0.4,-3.8, 0.9, 2.8,  -1.3, 1.3,-0.2,-2.3], # 7
	[ 2.9, 2.8,-1.6,-2.9,   0.5, 1.2, 1.1,-2.1], # 8
	[-2.4,-2.7,-2.3, 1.3,  -1.2, 0.4,-1.0,-0.4], # 9
	[ 2.6, 2.1,-0.9,-1.6,   1.2, 0.9,-0.4, 1.6], # 10
	[ 3.6,-3.8,-1.6,-2.7,   1.3, 0.6, 1.3, 0.5], # 11
	[ 1.6,-3.4, 1.7,-1.1,   1.5, 1.5, 0.2, 2.1], # 12
	[-3.1,-4.2, 1.8, 2.8,  -0.8, 0.7,-0.6, 0.9], # 13
	[ 2.4, 2.7, 0.4,-1.5,   1.5, 0.5, 0.3, 1.7], # 14
	[-2.6, 2.8, 1.7,-3.1,  -1.0, 1.7, 0.6,-2.1], # 15
	[ 3.4,-2.4,-1.5, 2.1,   1.6, 0.7,-1.1, 2.3], # 16
	[ 1.7, 3.2, 1.9, 3.5,  -1.4, 0.9,-0.5,-1.7], # 17
	[-2.9,-2.3,-1.5, 3.3,  -1.0, 1.7, 0.2, 0.6], # 18
	[ 3.9, 2.9,-1.6,-2.8,   1.5, 0.8, 1.6, 1.9], # 19
	[-3.4,-3.7, 2.4, 2.7,  -1.2, 1.9,-0.7, 1.1], # 20
	[-0.7, 2.1, 0.2, 2.8,  -0.2, 0.6, 0.3,-1.1], # 21
	[ 2.9, 0.8,-0.8,-3.3,   1.5, 0.6,-0.6, 1.9], # 22
	[-2.3,-0.9, 0.2, 1.3,  -0.6, 1.3, 0.5, 1.1], # 23
	[ 1.6, 2.7, 0.6,-1.6,   0.8, 0.8, 1.2,-1.1], # 24
	[ 2.2, 2.9,-1.3,-1.5,   0.1, 0.9, 0.5,-1.7], # 25
	[-1.4, 1.2, 0.0, 2.2,   1.1, 0.7, 0.4, 1.1], # 26
	[ 0.9, 2.7, 1.1,-0.7,  -0.9, 1.2, 1.1,-1.5], # 27
]

## Frontal proportions fitted to the actual neutral meshes, before
## applying personal variation. Width and lower face height in parts per
## thousand, then vertical and forward offsets of the oral plane in mm.
## The two long-jawed heads need a shorter chin but a lower lip line.
const PROPORTIONS:=[
	[-56,-17, 1.4,-1.7], [-22,-112,-1.0,-1.1], [-56,-26, 1.8, 0.4], [-14,-39, 2.2,-1.2],
	[  5,  1, 1.2, 1.5], [-32,-22, 1.8,-2.3], [-17,  7, 2.0,-2.1], [-26, -8, 1.5,-1.5],
	[-39,  0, 0.6,-2.1], [-12, 13, 0.3,-1.5], [-35, 18,-0.5,-1.3], [-21, -2, 0.7,-1.1],
	[-43,-44, 2.6,-0.5], [-52,-20, 1.8, 0.8], [-17,-11, 0.4, 1.2], [  7,-104,-1.2,-1.5],
	[-24, 21,-0.7,-0.9], [-37,-11, 1.1,-2.1], [-21,  3, 1.2,-1.4], [-41,  8, 0.6,-2.2],
	[-26, -9, 0.5,-1.9], [ -9, 16, 0.3,-0.9], [-43,  3, 0.7,-2.4], [-35,-27, 1.7,-0.9],
	[-50,-10, 1.4,-0.4], [-42, 18, 1.0,-1.4], [-24, -4, 1.2, 0.0], [-58, -6, 1.1,-1.6],
]

var stream:FileAccess
var layers:=PackedByteArray()
var block:=PackedByteArray()
var offset:=0

static func profiles()->PackedVector4Array:
	# Two vec4s of landmarks and seven of adjustments per person. Hair, lashes,
	# glasses and skin read the same small uniform block in every season.
	var data:=PackedVector4Array()
	for i in LANDMARKS.size():
		for values in [LANDMARKS[i],FEATURES[i],PLANES[i],PROPORTIONS[i]]:
			for j in range(0,values.size(),4):
				data.append(Vector4(values[j],values[j+1],values[j+2],values[j+3])*.001)
	return data

func open(base:FileAccess,figures:int)->void:
	if FileAccess.file_exists(PATH):
		stream=FileAccess.open(PATH,FileAccess.READ)
	var format_:=stream.get_buffer(4).get_string_from_ascii() if stream else ""
	if format_ not in ["PHD1","PHD2"] or stream.get_32()!=base.get_length() or stream.get_32()!=figures:
		disable()
		return
	if format_=="PHD1":
		# Older files contain just the near surfaces.
		layers.resize(figures)
		layers.fill(1)
	else:
		layers=stream.get_buffer(figures)
		if layers.size()!=figures:
			disable()
			return
		for mask in layers:
			if mask!=1 and mask!=3:
				disable()
				return

func applies(figure:int,lod:int)->bool:
	return stream!=null and (layers[figure] & (1<<lod))!=0

func disable()->void:
	stream=null
	push_warning("Using original pedestrian meshes. Run tools/folk_closeup.py after rebuilding PED4.")

func take(count:int)->PackedByteArray:
	offset+=count
	return block.slice(offset-count,offset)

func refine(arrays:Array)->void:
	if not stream:return
	var n:=stream.get_32()
	var faces:=stream.get_32()
	var changed:=stream.get_32()
	var split:=stream.get_32()
	var extra:=stream.get_32()
	var added:=stream.get_32()
	var length:=stream.get_32()
	var packed:=stream.get_32()
	var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	if vertices.size()!=n or indices.size()!=3*faces or changed*28+split*16+extra*52+added*12!=length:
		disable()
		return
	if length==0:return
	block=stream.get_buffer(packed).decompress(length,FileAccess.COMPRESSION_DEFLATE)
	if block.size()!=length:
		disable()
		return
	offset=0
	var ids:=take(changed*4).to_int32_array()
	var points:=take(changed*12).to_vector3_array()
	var directions:=take(changed*12).to_vector3_array()
	for i in changed:
		vertices[ids[i]]=points[i]
		normals[ids[i]]=directions[i]
	var affected:=take(split*4).to_int32_array()
	var corners:=take(split*12).to_int32_array()
	for i in split:
		var j:=affected[i]*3
		indices[j]=corners[i*3]
		indices[j+1]=corners[i*3+1]
		indices[j+2]=corners[i*3+2]
	vertices.append_array(take(12*extra).to_vector3_array())
	normals.append_array(take(12*extra).to_vector3_array())
	for channel in [Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2]:
		arrays[channel].append_array(take(8*extra).to_vector2_array())
	for channel in [Mesh.ARRAY_CUSTOM0,Mesh.ARRAY_CUSTOM1,Mesh.ARRAY_CUSTOM2]:
		arrays[channel].append_array(take(4*extra))
	indices.append_array(take(12*added).to_int32_array())
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_INDEX]=indices
	block.clear()
