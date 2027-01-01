extends RefCounted
## Only the neighbourhood is simulated. The flower heads and banks are indexed
## once, then the active plots are shared between successive four-metre cells.
const Meshes=preload("res://game/nature/wing_mesh.gd")
const Trail=preload("res://game/nature/wing_trail.gd")
const GARDEN=preload("res://game/sh/parterre.gdshader")
const BUTTERFLIES:=[2,5,8]
const SKIMMERS:=[1,2,4]
const MOTES:=[16,39,68]
const CELL:=4.
const FAR:=Vector2i(-200000,-200000)
var butterflies:MultiMesh
var skimmers:MultiMesh
var air:MultiMesh
var air_mat:ShaderMaterial
var world:World
var trunks:Dictionary
var beds:Dictionary={}
var shore:Dictionary={}
var waters:Array[PackedVector2Array]=[]
var bounds:Array[Rect2]=[]
var cell:=FAR
var nearby:Dictionary={}
var trails:Array[Trail]=[]
var eye:=Vector3.ZERO
var clock:=.0
var wind:=.0
var ice:=.0
var flights:=.0
var glints:=.0
var sparks:=.0
var quality:=1
var enabled:=false
var suppressed:=false
var sampled:=0
var strength:=Vector2.ZERO
var airborne:Array[Trail]=[]

static func plot(p:Vector3)->Vector2i:
	return Vector2i(floori(p.x/CELL),floori(p.z/CELL))

func batch(owner:Node,mesh:Mesh,count:int)->MultiMesh:
	var m:=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.use_custom_data=true
	m.mesh=mesh
	m.instance_count=count
	m.visible_instance_count=0
	var draw:=MultiMeshInstance3D.new()
	draw.multimesh=m
	draw.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	draw.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	draw.extra_cull_margin=2.
	owner.add_child(draw)
	return m

func build(owner:Node,w:World,town:Node,trees:Dictionary)->void:
	world=w
	trunks=trees
	if town:blossoms(town)
	var deck:=Callable(town,"lift") if town and town.has_method("lift") else Callable()
	for lake in world.d.get("water",[]):banks(lake,deck)
	butterflies=batch(owner,Meshes.new().butterfly(),BUTTERFLIES.back())
	skimmers=batch(owner,Meshes.new().dragonfly(),SKIMMERS.back())
	var mesh:=QuadMesh.new()
	mesh.size=Vector2.ONE
	air_mat=ShaderMaterial.new()
	air_mat.shader=preload("res://game/sh/airborne.gdshader")
	mesh.material=air_mat
	air=batch(owner,mesh,MOTES.back())

func blossoms(town:Node)->void:
	# Use the actual parterre transforms, including rotated and terraced beds.
	# There are hundreds of plants per strip. A sparse sample is sufficient.
	for item:MultiMeshInstance3D in town.find_children("*","MultiMeshInstance3D",false,false):
		var m:=item.multimesh
		if not m or not m.mesh or not m.mesh.get_surface_count():continue
		var mat:=m.mesh.surface_get_material(0) as ShaderMaterial
		if not mat or mat.shader!=GARDEN:continue
		var spacing:=clampi(m.instance_count/27,1,7)
		for j in range(0,m.instance_count,spacing):
			var tr:=item.transform*m.get_instance_transform(j)
			var red:=not m.use_colors or m.get_instance_color(j).r<.5
			# The two crowns are at different heights on the crossed planes.
			var top:=Vector3(.034,.952,-.108) if red else Vector3(.001,.764,-.074)
			var head:=tr*top+Vector3.UP*.009
			var key:=plot(head)
			beds.get_or_add(key,[]).append(head)
			sampled+=1

func banks(lake:Dictionary,deck:=Callable())->void:
	var poly:=PackedVector2Array()
	for xy in lake.poly:poly.append(Vector2(xy[0],xy[1]))
	if poly.size()<3:return
	var box:=Rect2(poly[0],Vector2.ZERO)
	for v in poly:box=box.expand(v)
	waters.append(poly)
	bounds.append(box)
	# Put short runs just inside the shoreline, even on a concave stretch.
	var gap:=2.46
	var grade:float=lake.get("slope",.0)
	var start:float=lake.get("start",.0)
	for i in poly.size():
		var a:=poly[i]
		var b:=poly[(i+1)%poly.size()]
		var length_:=a.distance_to(b)
		var tangent:=a.direction_to(b)
		while gap<length_:
			var line:=a+tangent*gap
			gap+=7.43
			var normal:=tangent.orthogonal()
			if not Geometry2D.is_point_in_polygon(line+normal*.84,poly):normal=-normal
			var route:=PackedVector3Array()
			var height:=.0
			for offset:Vector3 in [Vector3(-1.32,1.14,.69),Vector3(.87,.75,1.37),
					Vector3(1.7,2.14,.5),Vector3(-.41,2.76,1.12)]:
				var p:=line+tangent*offset.x+normal*offset.y
				if not Geometry2D.is_point_in_polygon(p,poly):continue
				var level:float=lake.y+grade*(p.x-start)
				var at:=Vector3(p.x,level+offset.z,p.y)
				var bank:=world.ground(p.x,p.y)
				if bank>at.y-.37 or world.roof_cover(at)>.2:continue
				if deck.is_valid():
					var lift:float=deck.call(p.x,p.y)
					if lift>.02:height=maxf(height,bank+lift-level)
				route.append(at)
			if route.size()<2 or height>1.48:continue
			# A low timber landing can bisect a dart. Lift the whole run,
			# keeping the insect above the boards on both sides of the edge.
			if height>.0:
				for j in route.size():route[j].y+=height
			shore[plot(route[0])]=route
		gap-=length_

func meadow(p:Vector2)->bool:
	var land:=world.on(p.x,p.y)
	if maxf(land.r,maxf(land.g,land.b))>.17:return false
	if p.x>=World.X0 and p.x<1500. and p.y>=World.Z0 and p.y<950.:
		var soil:=world.s2.get_pixel(floori(p.x-World.X0),floori(p.y-World.Z0))
		if soil.g>.28 or soil.b>.24:return false
	for i in bounds.size():
		if bounds[i].has_point(p) and Geometry2D.is_point_in_polygon(p,waters[i]):return false
	return true

func wild(p:Vector2,dice:RandomNumberGenerator)->PackedVector3Array:
	var route:=PackedVector3Array()
	if not meadow(p):return route
	# Open glades within the woodland mask still carry flowers. Keep
	# the entire arc outside a tree's trunk and lower branches.
	var key:=Vector2i((p/CELL).floor())
	for z in range(-1,2):
		for x in range(-1,2):
			for trunk:Vector3 in trunks.get(key+Vector2i(x,z),[]):
				var gap:=2.03+trunk.z
				if p.distance_squared_to(Vector2(trunk.x,trunk.y))<gap*gap:return route
	var ground:=world.ground(p.x,p.y)
	var angle:=dice.randf()*TAU
	for i in 5:
		var v:=p+Vector2.from_angle(angle+2.42*i)*dice.randf_range(.62,1.937)
		if not meadow(v):continue
		var y:=world.ground(v.x,v.y)
		var at:=Vector3(v.x,y+dice.randf_range(.423,.852),v.y)
		if absf(y-ground)>.48 or world.roof_cover(at)>.12:continue
		route.append(at)
	if route.size()<3:route.clear()
	return route

func plants(heads:Array,dice:RandomNumberGenerator)->PackedVector3Array:
	var route:=PackedVector3Array()
	var first:int=dice.randi()%heads.size()
	route.append(heads[first])
	# Reject a second head on the same clump, or a long jump over a path.
	for i in mini(32,heads.size()*3):
		var p:Vector3=heads[dice.randi()%heads.size()]
		var gap:=route[-1].distance_squared_to(p)
		if gap<.31 or gap>6.48 or route[0].distance_squared_to(p)>7.63:continue
		if p in route:continue
		route.append(p)
		if route.size()==5:break
	if route.size()<2:route.clear()
	return route

func verge(trail:Trail,dice:RandomNumberGenerator)->void:
	# Once in a circuit one visitor may swing out over a strip of grass.
	# Its two endpoints are still real flowers; never arc across a road.
	if dice.randf()<.368:return
	var n:=trail.stops.size()
	var from:=dice.randi()%n
	for j in n:
		var leg:=(j+from)%n
		var a:=trail.stops[leg]
		var b:=trail.stops[(leg+1)%n]
		var mid:=a.lerp(b,.5)
		var out:=Vector2(a.z-b.z,b.x-a.x).normalized()
		var width:=dice.randf_range(2.49,3.682)
		for side:float in [-1.,1.]:
			var end:=mid+Vector3(out.x,0.,out.y)*width*side
			var key:=plot(end)
			if beds.has(key) or shore.has(key) or trunks.has(key):continue
			var room:=true
			for i in range(1,4):
				var p:=mid.lerp(end,i/3.)
				var mask:=world.on(p.x,p.z)
				if maxf(mask.r,maxf(mask.g,mask.b))>.14 or world.roof_cover(p)>.16 or absf(mid.y-world.ground(p.x,p.z)-.59)>.57:
					room=false
					break
			if not room:continue
			trail.excursion=leg
			trail.detour=width*side
			return

func forage(key:Vector2i)->Trail:
	var dice:=RandomNumberGenerator.new()
	dice.seed=hash(key)+758173
	if shore.has(key):return Trail.new(Trail.WATER,shore[key],dice)
	if beds.has(key):
		var route:=plants(beds[key],dice)
		if not route.is_empty():
			var visitor:=Trail.new(Trail.BED,route,dice)
			# Stagger neighbouring colours on the long diagonal flowerbeds.
			visitor.colour=.5*posmod(key.x+2*key.y+2,3)
			verge(visitor,dice)
			return visitor
	if dice.randf()>.137:return null
	var p:=(Vector2(key)+Vector2(dice.randf_range(.29,.71),dice.randf_range(.29,.71)))*CELL
	var route:=wild(p,dice)
	if route.is_empty():return null
	return Trail.new(Trail.GRASS,route,dice)

func populate(key:Vector2i)->void:
	var jump:=cell==FAR or cell.distance_squared_to(key)>5
	cell=key
	var remaining:={}
	trails.clear()
	var trees:Array[Vector2i]=[]
	var middle:=Vector3(cell.x*CELL+CELL*.5,eye.y,cell.y*CELL+CELL*.5)
	for z in range(-4,5):
		for x in range(-4,5):
			var k:=cell+Vector2i(x,z)
			var trail:Trail=nearby[k] if nearby.has(k) else forage(k)
			remaining[k]=trail
			if trail:trails.append(trail)
			if abs(x)<=2 and abs(z)<=2 and (trunks.has(k) or shore.has(k) or beds.has(k)):
				trees.append(k)
	nearby=remaining
	trails.sort_custom(func(a:Trail,b:Trail)->bool:
		return a.home.distance_squared_to(middle)<b.home.distance_squared_to(middle))
	trees.sort_custom(func(a:Vector2i,b:Vector2i)->bool:
		return a.distance_squared_to(cell)<b.distance_squared_to(cell))
	scatter(trees)
	# Keep the old occupants until they have faded. Ordering them first
	# also stops a new plot claiming a slot halfway through that fade.
	var next:Array[Trail]=[]
	if not jump:
		for trail in airborne:
			if trail.visible>.0 and trail in trails:
				trail.chosen=false
				next.append(trail)
	var small:=0
	var large:=0
	for trail in trails:
		if trail.habitat==Trail.WATER:
			if large>=SKIMMERS[quality]:continue
			large+=1
		else:
			if small>=BUTTERFLIES[quality]:continue
			small+=1
		trail.chosen=true
		if trail not in next:
			trail.visible=1. if jump else .0
			next.append(trail)
	airborne=next

# Pollen, an occasional tuft of poplar fluff, and pulsing fireflies in
# summer share world-space anchors. A move within a plot needs no CPU work.
func scatter(trees:Array[Vector2i])->void:
	var used:=0
	var limit:int=MOTES[quality]
	var dice:=RandomNumberGenerator.new()
	for k in trees:
		dice.seed=hash(k)+751627
		var water:=shore.has(k)
		var tree:=trunks.has(k)
		var count:=7 if water else (8 if tree else 4)
		if trees.size()>7:count=mini(count,ceili(1.235*limit/trees.size()))
		var pond:Vector3=shore[k][0] if water else Vector3.ZERO
		for i in count:
			if used>=limit:break
			var p:=Vector2(k)*CELL+Vector2(dice.randf(),dice.randf())*CELL
			var high:=world.ground(p.x,p.y)+dice.randf_range(.76,3.83)
			var kind:=.32 if tree and i%4==0 else .0
			if water:
				p=Vector2(pond.x,pond.z)+Vector2.from_angle(TAU*dice.randf())*dice.randf_range(.02,.604)
				high=pond.y+dice.randf_range(-.146,.84)
				kind=.66
			var origin:=Vector3(p.x,high,p.y)
			if world.roof_cover(origin)>.26:continue
			air.set_instance_transform(used,Transform3D(Basis.IDENTITY,origin))
			air.set_instance_custom_data(used,Color(dice.randf(),kind,dice.randf(),1. if tree and i%2==0 else .0))
			used+=1
		if used>=limit:break
	air.visible_instance_count=used

func quiet()->void:
	if not enabled:return
	enabled=false
	cell=FAR
	butterflies.visible_instance_count=0
	skimmers.visible_instance_count=0
	air.visible_instance_count=0

func follow(p:Vector3,night:float,wood:float,climate,level:int,inside:bool)->void:
	if suppressed or inside:
		quiet()
		return
	eye=p
	var months:Vector4=climate.months
	var weather:Vector4=climate.air
	var ground:Vector4=climate.ground
	wind=ground.w
	ice=smoothstep(.016,.143,ground.z)
	var clear:float=(1.-smoothstep(.012,.103,maxf(weather.y,weather.z)))*(1.-smoothstep(.083,.489,weather.w))
	clear*=(1.-smoothstep(.067,.248,ground.y))*(1.-smoothstep(.42,.722,wind))
	var day:float=clear*(1.-smoothstep(.073,.475,night))
	flights=day*(.834*months.x+months.y+.164*months.z)*(1.-smoothstep(.43,.984,weather.x)*.711)
	glints=day*(months.x+.856*months.y+.19*months.z)*(1.-.938*weather.x)*(1.-.872*ground.x)
	sparks=clear*months.y*smoothstep(.625,.94,night)*smoothstep(.06,.388,wood)
	var awake:=maxf(flights,maxf(glints,sparks))>.022
	if awake:
		var h:=p.y-world.ground(p.x,p.z)
		awake=h<10. and h>-.29 and world.roof_cover(p)<.671
	if not awake:
		quiet()
		return
	enabled=true
	# A small overlap avoids rebuilding the neighbourhood for every
	# head bob when stopping exactly on the edge of two plots.
	var offset:=Vector2(p.x,p.z)-(Vector2(cell)+Vector2(.5,.5))*CELL
	if maxf(absf(offset.x),absf(offset.y))>CELL*.5+.317 or level!=quality:
		quality=clampi(level,0,2)
		populate(plot(p))
	if strength!=Vector2(glints,sparks):
		strength=Vector2(glints,sparks)
		air_mat.set_shader_parameter("strength",strength)

func update(dt:float)->void:
	clock+=minf(.126,dt)
	if not enabled:return
	var n:=0
	var m:=0
	var radius:float=[9.4,12.4,14.4][quality]
	for trail in airborne:
		var water:=trail.habitat==Trail.WATER
		var layer:=skimmers if water else butterflies
		var index:=m if water else n
		var limit:int=SKIMMERS[quality] if water else BUTTERFLIES[quality]
		var distance:=eye.distance_to(trail.home)
		var gain:=flights*(1.-ice) if water else flights
		if index>=limit:
			trail.visible=.0
			continue
		trail.visible=move_toward(trail.visible,1. if trail.chosen else .0,dt*2.9)
		var weight:float=trail.visible*smoothstep(trail.onset,trail.onset+.195,gain)
		weight*=1.-smoothstep(radius-3.7,radius,distance)
		if weight<.007:continue
		trail.advance(clock,dt,wind,eye)
		var proximity:=eye.distance_to(trail.transform.origin)
		var scale:=trail.span*weight*smoothstep(.23,.573,proximity)
		if scale<.016:continue
		var tr:=trail.transform
		tr.basis=tr.basis.scaled_local(Vector3.ONE*scale)
		layer.set_instance_transform(index,tr)
		layer.set_instance_custom_data(index,trail.wings)
		if water:m+=1
		else:n+=1
	if butterflies.visible_instance_count!=n:butterflies.visible_instance_count=n
	if skimmers.visible_instance_count!=m:skimmers.visible_instance_count=m
