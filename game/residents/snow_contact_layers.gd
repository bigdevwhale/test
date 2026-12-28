extends RefCounted
## Physical layers mounted above the terrain. The road builder stores
## non-uniform transforms in a MultiMesh. Its first layer is a BoxMesh,
## the others are PlaneMeshes with 7 x 1 or 7 x 5 cells.
const Field=preload("res://game/residents/snow_contact_field.gd")
const Page=preload("res://game/residents/snow_contact_channels.gd").Page
const CELL:=6.
const HALF:=Vector2(.5,.5)
const PAVED:={"av_footway":.034,"av_paving":.034,"alley_paving":.034,"gate_paving":.034,
	"roadmetal":.02,"lm_trodden":.02,"lz_trodden":.02,"terrace_asphalt":.030,
	"rotunda_terrace":-.078,"stair_paver":.0}

class Cut:
	var points:=PackedVector3Array()
	var raises:=PackedFloat32Array()

	var count:int:
		get:return raises.size()

var field:Field
var cuts:={}
var pump
var last_layer:=-1

func setup(town,land:Field)->void:
	field=land
	if not town is Node:return
	var materials:={}
	for name in PAVED:
		if town.mats.has(name):materials[town.mats[name]]=PAVED[name]
	pump=town.yashlek
	# These few stone meshes are mounted identically by both the cached
	# and the procedural builder. Never query geometry during a game tick.
	for mi in town.get_children():
		if not mi is MeshInstance3D or not mi.visible:continue
		if not materials.has(mi.material_override):continue
		var amount:float=materials[mi.material_override]
		var mesh:Mesh=mi.mesh
		for surface in mesh.get_surface_count():
			var array:=mesh.surface_get_arrays(surface)
			if array.size()<Mesh.ARRAY_MAX:continue
			var points:PackedVector3Array=array[Mesh.ARRAY_VERTEX]
			var indices:PackedInt32Array=array[Mesh.ARRAY_INDEX]
			var transform:Transform3D=mi.transform
			for i in range(0,indices.size(),3):
				insert(transform*points[indices[i]],transform*points[indices[i+1]],transform*points[indices[i+2]],amount)

func insert(a:Vector3,b:Vector3,c:Vector3,amount:float)->void:
	var ex:=b-a
	var ez:=c-a
	if absf(ex.x*ez.z-ex.z*ez.x)<.000001:return
	var lo:=a.min(b).min(c)/CELL
	var hi:=a.max(b).max(c)/CELL
	for z in range(floori(lo.z),floori(hi.z)+1):
		for x in range(floori(lo.x),floori(hi.x)+1):
			var key:=Vector2i(x,z)
			var cut:Cut=cuts.get(key)
			if not cut:
				cut=Cut.new()
				cuts[key]=cut
			cut.points.append(a)
			cut.points.append(b)
			cut.points.append(c)
			cut.raises.append(amount)

func road_vertex(q:Vector2,layer:int)->float:
	var rise:=.126 if layer==0 else .048 if layer==1 else .031 if layer==4 else .022
	if layer!=0 and field.cover>.0:
		rise+=minf(field.depth(q),.059 if layer==1 else .031)
	return field.level(q,true)+rise

func roadside(q:Vector2,level:float)->float:
	last_layer=-1
	if q.x< -3100. or q.y< -1850. or q.x>5300. or q.y>5150.:return level
	var tile:Page=field.maps.page(q,Field.inner(q))
	var k:=tile.cell(q)
	var roads:=tile.roads
	for j in range(tile.start[k],tile.start[k+1],9):
		var origin:=Vector2(roads[j],roads[j+1])
		var dx:=Vector2(roads[j+2],roads[j+3])
		var dz:=Vector2(roads[j+4],roads[j+5])
		var d:=q-origin
		var area:=dx.cross(dz)
		if absf(area)<.00001:continue
		var local:=Vector2(d.cross(dz),dx.cross(d))/area
		if absf(local.x)>.500002 or absf(local.y)>.500002:continue
		var layer:=int(roads[j+8])
		var scale:=Vector2(5.,1.) if layer==0 else Vector2(7.,5. if layer==1 or layer==4 else 1.)
		var sub:=(local+HALF)*scale
		var cell:=sub.floor().clamp(Vector2.ZERO,scale-Vector2.ONE)
		var u:=(sub-cell).clamp(Vector2.ZERO,Vector2.ONE)
		var start:=cell/scale-HALF
		var a:=origin+dx*start.x+dz*start.y
		var x:=dx/scale.x
		var z:=dz/scale.y
		if u.x+u.y>1.:
			a+=x+z
			u=Vector2.ONE-u
			x=-x
			z=-z
		var y:=(1.-u.x-u.y)*road_vertex(a,layer)+u.x*road_vertex(a+x,layer)+u.y*road_vertex(a+z,layer)
		# A short stretch of kerbs is deliberately taller than the rest.
		y=roads[j+6]+(y-roads[j+6])*roads[j+7]
		if y>level:
			level=y
			last_layer=layer
	return level

func paving(q:Vector2,level:float,base:float)->float:
	var cut:Cut=cuts.get(Vector2i(floori(q.x/CELL),floori(q.y/CELL)))
	if not cut:return level
	for j in cut.count:
		var a:=cut.points[j*3]
		var b:=cut.points[j*3+1]
		var c:=cut.points[j*3+2]
		var o:=Vector2(a.x,a.z)
		var dx:=Vector2(b.x,b.z)-o
		var dz:=Vector2(c.x,c.z)-o
		var area:=dx.cross(dz)
		var x:=(q-o).cross(dz)/area
		var z:=dx.cross(q-o)/area
		if minf(x,z)<-.000001 or x+z>1.000001:continue
		var dry:=(1.-x-z)*a.y+x*b.y+z*c.y
		if dry>base+.328:continue
		var shift:=cut.raises[j]
		if shift<.0:
			# rotunda_paver.gdshader uses a capped version of the drift
			# at each vertex, independently of the terrain underneath.
			var limit:=-shift
			var h0:=minf(limit,field.depth(o))
			var hx:=minf(limit,field.depth(o+dx))
			var hz:=minf(limit,field.depth(o+dz))
			level=maxf(level,dry+(1.-x-z)*h0+x*hx+z*hz)
		else:level=maxf(level,dry+shift*field.cover)
	return level

func pump_height(q:Vector2,level:float)->float:
	if not pump or absf(q.x+524.5)>=35. or absf(q.y-34.)>=35. or pump.points.is_empty():return level
	var local:Vector3=pump.inverse*Vector3(q.x,.0,q.y)-pump.points[0]
	var uv:Vector2=Vector2(local.x,local.z)/pump.step
	var col:=floori(uv.x)
	var row:=floori(uv.y)
	if col<0 or row<0 or col>=pump.cols-1 or row>=pump.rows-1:return level
	var nw:int=row*pump.cols+col
	var se:int=nw+pump.cols+1
	var f:=uv-uv.floor()
	var mid:int=nw+1 if f.x>f.y else nw+pump.cols
	var y:=(1.-maxf(f.x,f.y))*bank(nw)+absf(f.x-f.y)*bank(mid)+minf(f.x,f.y)*bank(se)
	return maxf(level,y)

func bank(index:int)->float:
	return pump.points[index].y+field.cover*lerpf(.019,.059,smoothstep(.02,.17,pump.verge[index].x))

