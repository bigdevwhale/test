extends RefCounted
## Plastic deformation of the driver's private meshes. A closed vehicle and
## the first-person bonnet have identical positions in surface zero. Work on
## one CPU copy and update both buffers only when a new dent is deeper.
var rest:=PackedVector3Array()
var original:=PackedVector3Array()
var vertices:=PackedVector3Array()
var normals:=PackedVector3Array()
var weight:=PackedFloat32Array()
var owner:=PackedByteArray()
var regions:Array[PackedInt32Array]=[]
var clean:=PackedByteArray()
var shading:=PackedByteArray()
var dirty:PackedByteArray:
	get:
		var data:=vertices.to_byte_array()
		data.append_array(shading)
		return data
var outside:ArrayMesh
var inside:ArrayMesh
var normal_at:=0
var stride:=0
var bent:=false
var pending:=false
var inward:=.0

func bind(full:ArrayMesh,cockpit:ArrayMesh,source:Array,size:Vector4)->void:
	var count:=full.surface_get_array_len(0)
	var layout:=full.surface_get_format(0)
	# Body and moving door use uncompressed positions and octahedral
	# normals. Preserve tangents, paint, number, axle and wiper tags.
	if layout!=cockpit.surface_get_format(0) or count!=cockpit.surface_get_array_len(0):return
	if RenderingServer.mesh_surface_get_format_vertex_stride(layout,count)!=12:return
	normal_at=RenderingServer.mesh_surface_get_format_offset(layout,count,Mesh.ARRAY_NORMAL)
	stride=RenderingServer.mesh_surface_get_format_normal_tangent_stride(layout,count)
	clean=RenderingServer.mesh_get_surface(full.get_rid(),0).vertex_data
	if stride<4 or normal_at!=count*12 or clean.size()<(12+stride)*count:return
	outside=full
	inside=cockpit
	rest=source[Mesh.ARRAY_VERTEX]
	original=source[Mesh.ARRAY_NORMAL]
	var tags:PackedVector2Array=source[Mesh.ARRAY_TEX_UV2]
	for i in 4:regions.append(PackedInt32Array())
	for i in count:
		var p:=rest[i]
		if p.y>1.31 or p.y<.107:continue
		var tag:=tags[i]
		if tag.x>3.7 or (absf(tag.x)>.7 and absf(tag.y)>.25):continue
		if absf(p.x)>size.y-.43:regions[0 if p.x>.0 else 1].append(i)
		if absf(p.z)>size.x-.971 and (p.z>.0 or p.y<1.004):regions[2 if p.z>.0 else 3].append(i)
	reset()

func publish()->void:
	if not pending:return
	pending=false
	var buffer:=dirty
	outside.surface_update_vertex_region(0,0,buffer)
	if inside!=outside:inside.surface_update_vertex_region(0,0,buffer)

func reset()->void:
	if not bent and not shading.is_empty():return
	vertices=rest.duplicate()
	normals=original.duplicate()
	shading=clean.slice(normal_at)
	weight.resize(rest.size())
	weight.fill(.0)
	owner.resize(rest.size())
	owner.fill(0)
	inward=.0
	if bent:
		pending=true
		publish()
		bent=false

static func _lift(depth:float)->float:
	return depth*depth if depth<=1. else 1.+.82*(depth-1.)

# On the same bumper the longitudinal compression and vertical fold
# share a linear factor in x. Skip the interval where another zone
# dominates both components. The final per-vertex comparison handles
# every overlap and tie, without repeating a whole bonnet three times.
static func span_x(hit:Vector3,records:PackedVector3Array,radius:float)->Vector2:
	var limits:=Vector2(-INF,INF)
	var bias:=clampf(1.23*hit.x/radius,-1.,1.)
	for other in records:
		if other.z==hit.z:continue
		var next:=clampf(1.23*other.x/radius,-1.,1.)
		var ratio:=maxf(hit.y/other.y,_lift(hit.y)/_lift(other.y))
		var slope:=.461*(ratio*bias-next)/radius
		var offset:=(.921-.427*absf(next))-ratio*(.921-.427*absf(bias))-.002
		if slope>.00001:limits.x=maxf(limits.x,offset/slope)
		elif slope<-.00001:limits.y=minf(limits.y,offset/slope)
	return limits

func dent(face:int,along:float,height:float,size:Vector4,depth:float,drag:float,
		zone:=-1,upload:=true,limits:=Vector2(-INF,INF))->bool:
	if not outside or depth<.01:return false
	# Depth is an absolute value. Continued compression after the first
	# hard hit folds the same panel instead of lifting it into the glass.
	depth=minf(depth,1.6)
	var first:=minf(depth,1.)
	var extra:=depth-first
	var spread:=first+.25*extra
	var side:=face<2
	var out:=Vector3.RIGHT if side else Vector3.BACK
	if face%2:out=-out
	var centre:=Vector3(out.x*(size.y-.028),height,along)
	var span:=Vector3(.379,.191+.208*spread,.437+.497*spread+.172*drag)
	var inverse:=Vector3.ONE/span
	var push:=-out*depth*(.022 if side else (.193 if face==2 else .114))
	var ridges:=Vector3(3.2,41.,8.15)
	var bias:=clampf(1.23*along/size.y,-1.,1.)
	var skew_base:=.921-.427*absf(bias)
	var tilt:=.461*bias/size.y
	var lift:=.0 if side else (.126 if face==2 else .049)*_lift(depth)
	var slope:=.63*lift
	var count:=0
	for i:int in regions[face]:
		var p:=rest[i]
		if p.x<limits.x or p.x>limits.y:continue
		var scale:float
		var gradient:Vector3
		var shift:=push
		var rise:=Vector3(.0,slope,.0)
		if side:
			var q:=(p-centre)*inverse
			var s:=1.-q.length_squared()
			if s<=.0:continue
			var phase:=ridges.dot(p-centre)
			var wrinkle:=.793+.207*cos(phase)
			scale=s*s*wrinkle
			gradient=-2.*s*wrinkle*q*inverse-.207*s*s*sin(phase)*ridges
		else:
			# The licence plate, beams and grilles have long triangles
			# overlapping a much finer shell. Tilt the whole hard fascia
			# together. Put the folds behind it, above the wheel arches.
			var inset:=size.x-out.z*p.z
			var blend:=clampf((inset-.258)/.713,.0,1.)
			var upper:=clampf((p.y-.753)/.251,.0,1.) if face==3 else .0
			if blend>=1. or upper>=1.:continue
			var taper:=1.-blend*blend*(3.-2.*blend)
			var shoulder:=1.-upper*upper*(3.-2.*upper)
			var skew:=skew_base+tilt*p.x
			scale=skew*taper*shoulder
			gradient=Vector3(tilt*taper*shoulder,-6.*upper*(1.-upper)*skew*taper/.251,
				out.z*skew*6.*blend*(1.-blend)*shoulder/.713)
			if face==3 and absf(p.x)>.33 and p.y>.42:
				# Keep the rear lamp housing clear of the D pillar.
				var outside_x:=minf(1.,(absf(p.x)-.33)/.4)
				var above:=minf(1.,(p.y-.42)/.33)
				var a:=outside_x*outside_x*(3.-2.*outside_x)
				var b:=above*above*(3.-2.*above)
				var guard:=1.-.61*a*b
				gradient*=guard
				gradient.x-=scale*.61*b*signf(p.x)*6.*outside_x*(1.-outside_x)/.4
				gradient.y-=scale*.61*a*6.*above*(1.-above)/.33
				scale*=guard
			shift.y=slope*(p.y-.43)
			if p.y>.649 and absf(p.x)<.843:
				var y:=minf(1.,(p.y-.649)/.162)
				var x:=maxf(.0,(absf(p.x)-.63)/.213)
				var lid:=y*y*(3.-2.*y)
				var edge:=1.-x*x*(3.-2.*x)
				var phase:=12.4*inset+3.46*p.x
				var fold:=lift*(.32+.51*sin(phase))
				shift.y+=lid*edge*fold
				rise.x-=signf(p.x)*6.*x*(1.-x)*lid*fold/.213
				rise.y+=6.*y*(1.-y)*edge*fold/.162
				rise+=Vector3(3.46,.0,-12.4*out.z)*(.51*lift*lid*edge*cos(phase))
		var move:=shift*scale
		# Overlapping dents must reconstruct identically in any order.
		# Compare the offset from rest at full vertex precision. Use
		# the zone index to break ties along a shared panel edge.
		if zone>=0:
			var score:=move.length_squared()
			if score<weight[i] or (score==weight[i] and zone<owner[i]):continue
			weight[i]=score
			owner[i]=zone
		elif bent and vertices[i].distance_squared_to(p)>=move.length_squared():continue
		vertices[i]=p+move
		if face==0:inward=maxf(inward,-move.x)
		# Inverse-transpose of the displacement gradient, so highlights
		# wrap across the dent without flattening the original bevels.
		var n:=original[i]
		if not side:
			rise*=scale/maxf(.42,1.+scale*rise.y)
			n-=rise*n.y
			gradient-=rise*gradient.y
		n=(n-gradient*(n.dot(shift)/maxf(.42,1.+gradient.dot(shift)))).normalized()
		normals[i]=n
		var oct:=n.octahedron_encode()
		shading.encode_u16(i*stride,roundi(oct.x*65535.))
		shading.encode_u16(i*stride+2,roundi(oct.y*65535.))
		count+=1
	if count==0:return false
	bent=true
	pending=true
	if upload:publish()
	return true

# Resolve ambiguous bumper corners once, in the vehicle's own axes at
# impact. Changing heading or opening the door must not move this dent.
static func panel(hit:Dictionary,local_side:=false)->int:
	var at:Vector2=hit.get("scar_at",hit.at)
	var side:=absf(at.x)>absf(at.y)
	if absf(at.x)>.94 and absf(at.y)>.94:side=hit.get("side_contact",local_side)
	return (0 if at.x<.0 else 1) if side else (2 if at.y>.0 else 3)

static func seam(face:int,at:Vector2,size:Vector4)->float:
	if face<2:return clampf(at.y*(size.x+.05),.26-size.x,size.x-.26)
	return clampf(-at.x*(size.y+.029),.121-size.y,size.y-.121)

static func severity(hit:Dictionary)->float:
	var mass:=maxf(1.,hit.get("mass",1360.))
	var delta:Vector2=hit.get("delta",Vector2.ZERO)
	var normal:Vector2=hit.normal
	var impulse:Vector2=hit.get("impulse",delta*mass)
	var dv:=absf(impulse.dot(normal))/mass
	# Energy alone includes rubbing. Require a compressive impulse too.
	# Parking taps are below the crush threshold even on a rigid barrier.
	var lost:=sqrt(maxf(.0,2.*float(hit.get("loss",.5*mass*dv*dv))/mass))
	var speed:=minf(dv*1.41,.63*lost+.37*dv)
	return smoothstep(1.48,11.8,speed)
