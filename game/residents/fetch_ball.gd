extends RefCounted
## A small felt-covered ball with a continuous curved, recessed seam.
## Free flight, two diminishing bounces and a short rolling stop.
const RADIUS:=.043
const GRAVITY:=9.81
const COLORS:=[Color("e1f326"),Color("ff7824"),Color("24d8b8")]
var elapsed:=.0
var duration:=.0
var points:=PackedVector3Array()
var times:=PackedFloat32Array()
var spin:=Basis.IDENTITY
var axis:=Vector3.RIGHT
var distance:=.0
var bounces:=0
var last:=0

static func mesh(index:int)->ArrayMesh:
	var vertices:=PackedVector3Array()
	var colors:=PackedColorArray()
	var normals:=PackedVector3Array()
	var indices:=PackedInt32Array()
	var tint:Color=COLORS[index%COLORS.size()].srgb_to_linear()
	var white:=Color("fffbe4").srgb_to_linear()
	var n:=48
	for i in n+1:
		var az:=TAU*i/n
		var seam:=.783*cos(az*2.)
		for j in 18:
			var lat:=lerpf(-PI*.5,seam-.09,j/6.) if j<=6 else lerpf(seam+.09,PI*.5,(j-11)/6.)
			if j in [7,8,9,10]:lat=seam+[-.058,-.043,.043,.058][j-7]
			var norm:=Vector3(cos(az)*cos(lat),sin(lat),sin(az)*cos(lat))
			var edge:=absf(seam-lat)
			var color:Color=white if edge<.046 else tint*(.63 if edge<.073 else .97+.03*sin(i*7.7+j*3.1))
			color.a=1.
			vertices.append(norm*(RADIUS-(.00083 if edge<.073 else .0)))
			colors.append(color)
			normals.append(norm)
			if i and j:
				var k:=i*18+j
				indices.append_array(PackedInt32Array([k-19,k-1,k,k-19,k,k-18]))
	var ar:=[]
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX]=vertices
	ar[Mesh.ARRAY_NORMAL]=normals
	ar[Mesh.ARRAY_COLOR]=colors
	ar[Mesh.ARRAY_INDEX]=indices
	var shape:=ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ar)
	var felt:=StandardMaterial3D.new()
	felt.vertex_color_use_as_albedo=true
	felt.roughness=.827
	shape.surface_set_material(0,felt)
	return shape

static func at_ground(p,q:Vector2)->Vector3:
	var y:float=p.visible_ground(q) if p.has_method("visible_ground") else p.height(q)
	return Vector3(q.x,y+RADIUS,q.y)

func launch(p,from:Vector3,to:Vector2,loft:float)->void:
	var start:=Town.v2(from)
	var path:=start.distance_to(to)
	var forward:=start.direction_to(to)
	points=PackedVector3Array([from])
	times=PackedFloat32Array([.0])
	for fraction:float in [.726,.908,.954,1.]:
		points.append(at_ground(p,start.lerp(to,fraction)))
	var air_time:=clampf(.597+.027*path+loft,.614,1.172)
	var speed:=path*.726/air_time
	var launch_y:float=(points[1].y-from.y)/air_time+.5*GRAVITY*air_time
	var spring:float=.318-.079*p.models.rain-.084*p.models.winter
	var up:=maxf(.66,(GRAVITY*air_time-launch_y)*spring)
	var hop:=clampf(2.*up/GRAVITY,.218,.476)
	var skip:=hop*.426
	var rolling:=clampf(2.*.046*path/maxf(.53,.047*path/skip*.875),.163,.58)
	duration=air_time+hop+skip+rolling
	times.append_array(PackedFloat32Array([air_time,air_time+hop,air_time+hop+skip,duration]))
	elapsed=.0
	distance=.0
	bounces=0
	last=0
	axis=Vector3(forward.y,.0,-forward.x)

func sample(p,t:float)->Vector3:
	if t>=duration:return at_ground(p,Town.v2(points[4]))
	var j:=0
	while j<3 and t>times[j+1]:j+=1
	var period:=times[j+1]-times[j]
	var part:=clampf(t-times[j],.0,period)
	var u:=part/period
	var result:=points[j].lerp(points[j+1],u*(2.-u) if j==3 else u)
	var ground:=at_ground(p,Town.v2(result)).y
	if j==3:result.y=ground
	else:result.y=maxf(ground,result.y+.5*GRAVITY*part*(period-part))
	return result

func step(p,dt:float)->Vector3:
	elapsed=minf(duration,elapsed+dt)
	var q:=sample(p,elapsed)
	var now:=Town.v2(q).distance_to(Town.v2(points[0]))
	while last<3 and elapsed>=times[last+1]:
		bounces+=1
		last+=1
	var slip:float=[.119,.324,.697,1.][last]
	spin=(Basis(axis,(now-distance)*slip/RADIUS)*spin).orthonormalized()
	distance=now
	return q
