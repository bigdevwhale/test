extends RefCounted
## Living ground cover. One low-frequency patch of the grassland field
## replaces repeated path, plot and climate lookups at every blade vertex.
## Positions are in absolute metres so the same flowers survive a return.
var viewport:SubViewport
var lookup:ShaderMaterial
var materials:Array[ShaderMaterial]=[]
var anchor:=Vector2.INF
var rng:=RandomNumberGenerator.new()
var b
var seed_base:=53314
const STEP:=6.
const RES:=704
const SCAN:=1024

func configure(host:Node,world:World)->void:
	materials.clear()
	anchor=Vector2.INF
	if viewport or DisplayServer.get_name()=="headless":return
	viewport=SubViewport.new()
	viewport.name="Meadow"
	viewport.disable_3d=true
	viewport.transparent_bg=true
	viewport.use_hdr_2d=true
	viewport.size=Vector2i(RES*3/2,RES)
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	viewport.gui_disable_input=true
	host.add_child(viewport)
	lookup=ShaderMaterial.new()
	lookup.shader=preload("res://game/sh/meadow_field.gdshader")
	world.feed(lookup)
	var area:=ColorRect.new()
	area.material=lookup
	area.size=Vector2(RES*1.5,RES)
	viewport.add_child(area)
	scan(host,world.snowpack.pages.material)

# Leaves of a 1.7 m square lawn seen from above, wrapping at its border.
# Drawn once at start, then kept with a full mip chain for the terrain.
func scan(host:Node,land:ShaderMaterial)->void:
	if not land:return
	var view:=SubViewport.new()
	view.name="Turf"
	view.disable_3d=true
	view.transparent_bg=true
	view.size=Vector2i(SCAN,SCAN)
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	view.gui_disable_input=true
	var drawing:=MeshInstance2D.new()
	drawing.mesh=leaves_from_above()
	var plain:=ShaderMaterial.new()
	plain.shader=Shader.new()
	plain.shader.code="shader_type canvas_item;\nrender_mode unshaded,blend_disabled;\nvarying vec4 leaf;\nvoid vertex(){leaf=COLOR;}\nvoid fragment(){COLOR=leaf;}"
	drawing.material=plain
	view.add_child(drawing)
	host.add_child(view)
	for i in 2:await RenderingServer.frame_post_draw
	var im:=view.get_texture().get_image()
	view.queue_free()
	if not im or im.is_empty():return
	im.convert(Image.FORMAT_RGBA8)
	im.generate_mipmaps()
	var small:=im.duplicate() as Image
	small.clear_mipmaps()
	small.resize(1,1,Image.INTERPOLATE_TRILINEAR)
	var mean:=small.get_pixel(0,0)
	land.set_shader_parameter("sward_scan",ImageTexture.create_from_image(im))
	land.set_shader_parameter("sward_mean",Vector4(mean.r,mean.g,mean.b,mean.a))

func leaves_from_above()->ArrayMesh:
	var v:=PackedVector2Array([Vector2.ZERO,Vector2(SCAN,0),Vector2(SCAN,SCAN),Vector2.ZERO,Vector2(SCAN,SCAN),Vector2(0,SCAN)])
	var c:=PackedColorArray()
	for i in 6:c.append(Color(.11,.5,.5,.35))
	rng.seed=seed_base+7
	# Tussocks share a lean. Between them the leaves are short and sparse.
	var tufts:=[]
	for i in 62:tufts.append([Vector2(rng.randf(),rng.randf())*SCAN,rng.randf()*TAU,rng.randf_range(.93,1.07)])
	const COUNT:=12600
	for i in COUNT:
		var p:=Vector2(rng.randf(),rng.randf())*SCAN
		var best:=1e9
		var tuft:Array=tufts[0]
		for t:Array in tufts:
			var gap:Vector2=(p-t[0]).abs()
			gap=Vector2(minf(gap.x,SCAN-gap.x),minf(gap.y,SCAN-gap.y))
			var q:=gap.length_squared()
			if q<best:
				best=q
				tuft=t
		var core:=1.-smoothstep(18.,92.,sqrt(best))
		var layer:=float(i)/COUNT
		if layer>.55 and rng.randf()>.72+.28*core:continue
		var a:float=tuft[1]+rng.randfn(0.,.95)
		var d:=Vector2.from_angle(a)
		var s:=d.orthogonal()
		var long:=rng.randf_range(20.,47.)*(.88+.16*core)
		var wide:=rng.randf_range(1.05,2.1)
		var mid:=p+d*long*.55+s*rng.randf_range(-3.2,3.2)
		var tip:=mid+d.rotated(rng.randf_range(-.5,.5))*long*.45
		var light:float=lerpf(.26,.71,layer)*rng.randf_range(.77,1.23)*lerpf(.95,1.04,core)*tuft[2]
		var tilt:=s*rng.randf_range(-.74,.74)-d*.17
		var straw:=1. if rng.randf()<.075 else rng.randf_range(.0,.33)
		var low:=Color(light*.42,.5+tilt.x*.21,.5+tilt.y*.21,straw)
		var body:=Color(light,.5+tilt.x*.5,.5+tilt.y*.5,straw)
		var end:=Color(minf(1.,light*1.27),.5+tilt.x*.44,.5+tilt.y*.44,straw)
		var shape:=[p-s*wide*.71,p+s*wide*.71,mid+s*wide,p-s*wide*.71,mid+s*wide,mid-s*wide,mid-s*wide,mid+s*wide,tip]
		var hue:=[low,low,body,low,body,body,body,body,end]
		var box:=Rect2(p,Vector2.ZERO).expand(mid).expand(tip).grow(3.)
		for y in range(-1,2):
			for x in range(-1,2):
				var move:=Vector2(x,y)*SCAN
				if not Rect2(0,0,SCAN,SCAN).intersects(Rect2(box.position+move,box.size)):continue
				for k in 9:
					v.append(shape[k]+move)
					c.append(hue[k])
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=v
	data[Mesh.ARRAY_COLOR]=c
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return mesh

func bind(mat:ShaderMaterial)->ShaderMaterial:
	if viewport:
		mat.set_shader_parameter("meadow",viewport.get_texture())
		materials.append(mat)
	return mat

func cover(cam:Vector2)->void:
	if not viewport:return
	var origin:=cam.snapped(Vector2(STEP,STEP))
	if origin==anchor:return
	anchor=origin
	for mat in materials:mat.set_shader_parameter("meadow_origin",origin)
	lookup.set_shader_parameter("meadow_origin",origin)
	viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func horizontal(a:float)->Vector3:return Vector3(cos(a),0,sin(a))

# Red is distance to root along a blade. Green labels the part (blade,
# stalk, broad leaf, seed or petal). Blue is individual variation.
func point(p:Vector3,n:Vector3,h:float,tag:int,tint:float,cross_pos:float = 0.)->void:
	b.v.append(p)
	b.n.append(n.normalized())
	b.u.append(Vector2(cross_pos,h))
	b.c.append(Color(h,tag/16.,tint))

func strip(start:int,steps:int)->void:
	for k in steps:
		var j:=start+2*k
		b.i.append_array([j,j+1,j+2])
		if k+1<steps:b.i.append_array([j+2,j+1,j+3])

func finish()->ArrayMesh:
	var mesh:=ArrayMesh.new()
	b.add(mesh,null)
	b=null
	return mesh

# Rank 0 is the lawn underfoot, rank 2 the coarse tufts over the far half of
# the field. Fewer, broader leaves cover the same share of the view there.
func grasses(buffer,rank:int)->ArrayMesh:
	b=buffer
	rng.seed=seed_base+rank
	var segments:int=[2,1,1][rank]
	var count:int=[15,13,11][rank]
	var spread:float=[.104,.157,.33][rank]
	for k in count:
		# An even disc of leaves, about a third of them low and bent. Random
		# instance rotation and the field vary openness, curl and length.
		var a:=k*2.399963+rng.randf_range(-.34,.34)
		var base:=horizontal(a)*spread*sqrt((k+.5)/count)
		var d:=horizontal(a+rng.randf_range(-1.7,1.7))
		var across:=d.rotated(Vector3.UP,PI*.5)
		var upright:=k%3!=0
		var length_:=rng.randf_range(.171,.327) if upright else rng.randf_range(.115,.221)
		var width:float=rng.randf_range([.0026,.0071,.0163][rank],[.0045,.0112,.0257][rank])
		var angle:=rng.randf_range(.275,1.21) if upright else rng.randf_range(1.23,1.9)
		var roll:=rng.randf_range(-.974,.974)
		var hue:=rng.randf()
		var start:int=b.v.size()
		for j in segments+1:
			var u:=float(j)/segments
			var turn:=angle*u
			var at:=base+(d*(1.-cos(turn))+Vector3.UP*sin(turn))*(length_/angle)
			var tangent:=d*sin(turn)+Vector3.UP*cos(turn)
			var axis:=across.rotated(tangent,roll*u)
			var normal:Vector3=tangent.cross(axis)
			var radius:=width*(.855+.218*sin(u*PI)-u*u*.933)
			for side:float in ([-1.,1.] if j<segments else [.0]):
				point(at+axis*side*radius,normal+axis*side*.38,u,0,hue,side)
		strip(start,segments)
	return finish()

func stalk(from:Vector3,to:Vector3,radius:float,hue:float)->void:
	var axis:=(to-from).normalized()
	var sideways:=axis.cross(Vector3.FORWARD).normalized()*radius
	for j in 2:
		var start:int=b.v.size()
		var side:=sideways.rotated(axis,j*PI*.5)
		for s:float in [-1.,1.]:point(from+side*s,side.cross(axis),.05,1,hue,s)
		for s:float in [-1.,1.]:point(to+side*s*.76,side.cross(axis),.902,1,hue,s)
		b.i.append_array([start,start+1,start+2,start+2,start+1,start+3])

func leaflet(o:Vector3,r:float,h:float,a:float,width:float,tag:int,hue:float)->void:
	var d:=horizontal(a)
	var s:=horizontal(a+PI*.5)
	var start:int=b.v.size()
	for j in 4:
		var u:=j/3.
		var centre:=o+d*r*u+Vector3.UP*(h*u+r*.21*sin(PI*u))
		var t:=.08 if j==0 else .761 if j==1 else 1.
		for q:float in ([-1.,1.] if j<3 else [.0]):
			var normal:=Vector3.UP+s*q*.51+d*(.26*u-h/maxf(.008,r))
			point(centre+s*q*width*t+Vector3.UP*width*absf(q)*.125,normal,clampf(centre.y*6.4+.12,.13,1.),tag,hue,q)
	strip(start,3)

func clover(o:Vector3,angle:float,tall:float,hue:float)->void:
	var centre:=o+horizontal(angle)*.028+Vector3.UP*tall
	stalk(o,centre,.0011,hue)
	for leaf in 3:leaflet(centre,.024,.009,angle+leaf*2.0944,.0096,2,hue)

func bud(centre:Vector3,tag:int,hue:float,radius:float,petals:int)->void:
	for i in petals:
		var y:=(i+.5)/petals
		var d:=horizontal(i*2.399963)*sqrt(1.-y*y)+Vector3.UP*y
		var s:=horizontal(i*2.399963+PI*.5)
		var start:int=b.v.size()
		var spread:=radius*.241
		var tip:=centre+radius*d
		var base:=centre+d*radius*.32
		point(base,d,.87,tag,hue)
		point(tip-s*spread,d,1.,tag,hue,-1.)
		point(tip+s*spread,d,1.,tag,hue,1.)
		point(tip+d.cross(s)*spread*.94,d,.968,tag,hue)
		b.i.append_array([start,start+1,start+2,start+1,start+3,start+2])

func herbs(buffer)->ArrayMesh:
	b=buffer
	rng.seed=seed_base+41
	# A patch of trifoliate clover and a smaller rosette of longer leaves.
	for k in 6:
		var a:=k*2.4
		var o:=horizontal(a)*(.015+k*.014)
		clover(o,a,rng.randf_range(.046,.089),rng.randf())
	var spike:=Vector3(.003,.128,.004)
	stalk(Vector3.ZERO,spike,.0014,.66)
	bud(spike,3,.75,.016,23)
	var plantain:=Vector3(.147,0,.051)
	for k in 7:leaflet(plantain,.069,.049,k*2.4,.013,4,rng.randf())
	return finish()

func meadow_flowers(buffer)->ArrayMesh:
	b=buffer
	rng.seed=seed_base+55
	# A late dandelion with a broad basal rosette. Pale seed heads use
	# three-dimensional florets rather than discs facing the camera.
	for k in 9:
		leaflet(Vector3.ZERO,rng.randf_range(.074,.131),rng.randf_range(.021,.077),k*2.4,.015,4,rng.randf())
	var flower:=Vector3(.047,.214,.032)
	stalk(Vector3.ZERO,flower,.00245,.614)
	bud(flower,5,.75,.023,41)
	var other:=Vector3(-.052,.168,-.017)
	stalk(Vector3.ZERO,other,.0021,.52)
	bud(other,5,.823,.019,29)
	return finish()

func seedheads(buffer)->ArrayMesh:
	b=buffer
	rng.seed=seed_base+101
	for j in 3:
		var bend:=horizontal(j*2.27)
		var bottom:=bend*.014
		var top:=bend*(.075+.031*j)+Vector3.UP*(.323+.062*j)
		stalk(bottom,top,.0016,.321)
		for i in 12:
			var start:int=b.v.size()
			var origin:=top+(bottom-top)*(.001+.015*i)
			var dir:=horizontal(i*2.4+j)
			var left:=horizontal(i*2.4+j+1.57)
			var l:=rng.randf_range(.021,.043)
			var flare:=dir*l*(.19+.03*i)
			for s:float in [-1.,1.]:point(origin+left*s*.0029,dir,.86,6,.067*i,s)
			point(origin+flare+Vector3.UP*l,dir,1.,6,.08*i)
			b.i.append_array([start,start+1,start+2])
	return finish()
