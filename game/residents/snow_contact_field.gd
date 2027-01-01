extends RefCounted
## Vertex heights of terrain.gdshader, sampled on the two actual triangle
## grids. A ground trace must follow the mesh, not a continuous heightmap
## evaluated inside its triangles. The path through the snow changes LOD.
const Channels=preload("res://game/residents/snow_contact_channels.gd")
const ORG:=Vector2(-1100.,-1250.)
const END:=Vector2(1500.,950.)
const OUTER:=Vector2(-3100.,-1850.)
const HALF:=Vector2(.5,.5)
const GALLERY:=Vector2(394.1,198.1)
const AXIS:=Vector2(.731,.682)
const PAGE:=25.
const MAX_VERTICES:=24576

var maps:=Channels.new()
var world
var noise:Image
var roots:Image
var socket:=Vector2.INF
var center:=Vector2.ZERO
var camera:=Vector3.ZERO
var cover:=.0
var grade:=Vector2.ZERO
var state:=Vector4.INF
var grid:={}
var tiles:={}
var elevations:={}
var vertices:={}
var enabled:=false
var paged:=false

func setup(w)->void:
	world=w
	var textures=world.get("tex") if world is Object else world.get("tex",{})
	if not textures or not textures.has("noise_tex"):return
	# Keep the tiny repeatable source only. The renderer is never asked
	# to read back the exposure or skylight textures of the whole city.
	if textures.noise_tex and DisplayServer.get_name()!="headless":
		noise=textures.noise_tex.get_image()
	if not noise or noise.is_empty():
		var n:=FastNoiseLite.new()
		n.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency=.014
		n.fractal_octaves=5
		n.seed=4
		noise=n.get_seamless_image(512,512)
		noise.convert(Image.FORMAT_L8)
	enabled=maps.open()
	# The renderer selects whole-tile LOD by distance to the custom
	# bounding box centre, which is not generally at the centre height.
	if "registered" in world.snowpack:
		for row:Array in world.snowpack.registered[0].values():
			var node:MeshInstance3D=row[0]
			var key:=Vector2i(((Vector2(node.position.x,node.position.z)-ORG)*.01).round())
			elevations[key]=node.custom_aabb.get_center().y+node.position.y

static func inner(q:Vector2)->bool:
	return q.x>=ORG.x and q.y>=ORG.y and q.x<=END.x and q.y<=END.y

func begin(cam:Vector3,snow:float)->void:
	camera=cam
	center=Vector2(cam.x,cam.z)
	cover=snow if snow>.018 else .0
	if not enabled:return
	var pack=world.snowpack
	var pages=pack.pages
	if state!=pack.state or paged!=pages.ready:
		state=pack.state
		paged=pages.ready
		grid.clear()
		# Use the actual mounted pages, including the outer 2x scale and
		# chunks straddling a registration seam in the two survey grids.
		if pages.ready and state.z>.1:
			for i in pages.count:
				var patch:MeshInstance3D=pages.subtiles[i]
				var side:=patch.transform.basis.x.x
				var org:=ORG if side<1.5 else OUTER
				var start:=Vector2(patch.position.x,patch.position.z)
				var cell:=Vector2i(((start-org)/(PAGE*side)).round())
				var step:=.25 if patch.mesh==pages.snow else .5 if patch.mesh==pages.fine else 1.
				grid[Vector3i(cell.x,cell.y,int(side))]=step*side
		elif not pages.ready:
			for tile in pack.active:
				var side:float=pack.active[tile][2]*.01
				var org:=ORG if side<1.5 else OUTER
				var start:=Vector2(tile.position.x,tile.position.z)
				var cell:=Vector2i(((start-org)/(PAGE*side)).round())
				for i in 4:
					for j in 4:grid[Vector3i(cell.x+i,cell.y+j,int(side))]=.25*side
	var trunks=world.contacts
	if trunks.anchor!=socket:
		# contacts.gd publishes a completed texture only after its worker
		# has finished. Hold that image while the next block is stamped.
		socket=trunks.anchor
		roots=trunks.surface
		vertices.clear()
	elif vertices.size()>MAX_VERTICES:vertices.clear()
	tiles.clear()

# Dry outer cells mount four 100 m sections, independent of the smaller
# winter windows. The sign of detail_grid.z distinguishes the two cases.
func dry_outer(p:Vector2)->float:
	if state.z>=-.1:return 4.
	var mid:=OUTER+(((p-OUTER)/200.).floor()+HALF)*200.
	var gap:=(mid-Vector2(state.x,state.y)).abs()
	return 1. if maxf(gap.x,gap.y)<100.-state.z+.001 else 4.

func grid_size(p:Vector2)->float:
	var central:=inner(p)
	var org:=ORG if central else OUTER
	var k:=1 if central else 2
	var relative:=p-org
	var cell:=Vector2i((relative/(PAGE*k)).floor())
	if central:cell=cell.min(Vector2i(103,87))
	var page:float=grid.get(Vector3i(cell.x,cell.y,k),.0)
	if page>.0:return page
	if not central:return dry_outer(p)
	var tile:=Vector2i(cell.x>>2,cell.y>>2)
	if tiles.has(tile):return tiles[tile]
	var origin:=org+Vector2(tile)*100.
	var mid:=origin+Vector2(50.,50.)
	var vertical:float=elevations[tile] if elevations.has(tile) else world.ground(mid.x,mid.y)
	var d:=camera.distance_to(Vector3(mid.x,vertical,mid.y))
	var span:=(1. if paged else .5) if d<103. else 2. if d<330. else 100./12.
	tiles[tile]=span
	return span

# The roadside shader uses the original plate cuts before lifting the
# pavement / zebra meshes. Its step selection differs from the terrain.
func road_size(p:Vector2)->float:
	var central:=inner(p)
	var org:=ORG if central else OUTER
	var side:=100. if central else 200.
	var probe:=p.min(END-Vector2.ONE*.001) if central else p
	var mid:=org+(((probe-org)/side).floor()+HALF)*side
	if state.z>.1:
		var to:=(mid-Vector2(state.x,state.y)).abs()
		if maxf(to.x,to.y)<side*.5+state.z+.001:
			if paged and not grid.is_empty():return grid_size(p)
			return .25 if central else .5
	if not central:return dry_outer(p)
	return (1. if paged else .5) if center.distance_squared_to(mid)<103.*103. else 2.

static func sample_r(tex:Image,uv:Vector2,repeat:bool=false)->float:
	var w:=tex.get_width()
	var h:=tex.get_height()
	var point:=uv*Vector2(w,h)-HALF
	var cell:=Vector2i(point.floor())
	var x:=point.x-cell.x
	var z:=point.y-cell.y
	var x0:=posmod(cell.x,w) if repeat else clampi(cell.x,0,w-1)
	var x1:=posmod(cell.x+1,w) if repeat else clampi(cell.x+1,0,w-1)
	var z0:=posmod(cell.y,h) if repeat else clampi(cell.y,0,h-1)
	var z1:=posmod(cell.y+1,h) if repeat else clampi(cell.y+1,0,h-1)
	return lerpf(lerpf(tex.get_pixel(x0,z0).r,tex.get_pixel(x1,z0).r,x),
		lerpf(tex.get_pixel(x0,z1).r,tex.get_pixel(x1,z1).r,x),z)

func tree_socket(p:Vector2)->float:
	if not roots:return .0
	var d:=p-socket
	var rim:=maxf(absf(d.x),absf(d.y))
	if rim>=20.:return .0
	return sample_r(roots,HALF+d/40.)*(1.-smoothstep(14.,20.,rim))

# snow_banks.gdshaderinc. The shader multiplies this coefficient by the
# current coverage *after* taking the maximum of the two hollow masks.
func depth_unit(p:Vector2)->float:
	var geom:=maps.layout(p)
	var sky:=1.-smoothstep(.007,.041,geom.r)
	if sky<.001:return .0
	var small:=sample_r(noise,p*.217,true)-.5
	var wind:=sample_r(noise,p*Vector2(.055,.122)+Vector2(.219,.0),true)-.5
	var patch:=sample_r(noise,p*.043,true)-.5
	var fringe:=(geom.a-.5)*5.3125+.333*small+.193*wind
	var street:=(geom.b+.0059-.5)*5.3125
	var road:=smoothstep(-1.687,-.549,street)
	var soft:=smoothstep(-.379,.411,fringe)
	var furrow:=(fringe-.358-.419*wind)/(.416+.176*patch+.123*wind)
	var bank:=pow(2.,-furrow*furrow)
	var turf:=.177+.069*small+.106*wind+.127*patch
	var plough:=.117+.174*road+.185*patch+.113*small+.079*wind
	var compact:=lerpf(.027,.009,road)+(.013+.006*road)*small
	compact+=.021*wind+.009*patch-.018*geom.g
	var depth:=lerpf(maxf(.002,compact),maxf(.073,turf),soft)+bank*maxf(.007,plough)
	if soft>.01:
		var hollow:=maxf(maps.shelter(p)*.437,tree_socket(p)*.862)
		depth*=1.-hollow*soft
	var d:=p-GALLERY
	var x:=absf(d.dot(AXIS))
	var y:=d.dot(Vector2(-AXIS.y,AXIS.x))
	if y>24. and y<193. and x<3.1:
		var z:=absf(fposmod(y,24.)-12.)
		var bed:=(1.-smoothstep(1.38,2.84,x))*(1.-smoothstep(8.18,9.96,z))
		depth+=bed*(.194+.061*wind)
	return sky*depth

func depth(p:Vector2)->float:
	if cover<=.0 or not enabled:return .0
	var coeff:float=vertices.get(p,-1.)
	if coeff<.0:
		coeff=depth_unit(p)
		vertices[p]=coeff
	return coeff*cover

func vertex(p:Vector2,road:bool)->float:
	var ground:float=world.ground(p.x,p.y)
	if road or cover<=.0:return ground
	var distance:=center.distance_squared_to(p)
	if distance<127.*127.:return ground+depth(p)
	return ground+depth(p)*(1.-smoothstep(127.,273.,sqrt(distance)))

func level(p:Vector2,road:=false)->float:
	var side:=road_size(p) if road else grid_size(p)
	var origin:=ORG if inner(p) else OUTER
	var q:=(p-origin)/side
	var a:=q.floor()
	var d:=q-a
	a=a*side+origin
	# world.plate indices 00,10,01 and 10,11,01 give the NE-SW diagonal.
	if d.x+d.y>1.:
		a+=Vector2.ONE*side
		d=Vector2.ONE-d
		side=-side
	var y:=vertex(a,road)
	var x:=vertex(a+Vector2(side,.0),road)-y
	var z:=vertex(a+Vector2(.0,side),road)-y
	if not road:grade=Vector2(x,z)/side
	return y+d.x*x+d.y*z

