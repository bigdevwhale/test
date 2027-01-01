extends SceneTree
## --headless --script res://tests/terrain_pages.gd [-- exhaustive]
## Exercises both survey grids without loading the city or a save file.
const Pack=preload("res://game/nature/snowpack.gd")
const Field=preload("res://game/residents/snow_contact_field.gd")
const Prints=preload("res://game/nature/footprints.gd")
const WIDTH=Prints.PIXELS
const LOW=Vector2(-1100.,-1250.)
const HIGH=Vector2(1500.,950.)
const EDGE=Vector2(-3100.,-1850.)

class Survey:
	var snowpack:=Pack.new()
	var contacts:={"anchor":Vector2.INF,"surface":null}
	func ground(_x:float,_z:float)->float:return .0

var world:=World.new()
var survey:=Survey.new()
var pack:=survey.snowpack
var field:=Field.new()
var exhaustive:=OS.get_cmdline_user_args().has("exhaustive")
var probes:=PackedVector2Array()
var checks:=0
var failures:=0
var peak:=0
var shifts:=0

func check(ok:bool,what:String)->void:
	checks+=1
	if ok:return
	if failures<8:push_error(what+" at "+str(field.center)+", settings "+str(pack.state))
	failures+=1

func terrain()->void:
	var material:=ShaderMaterial.new()
	for layer in 2:
		var step:=100. if layer==0 else 200.
		var org:=LOW if layer==0 else EDGE
		var grid:=Vector2i(26,22) if layer==0 else Vector2i(42,35)
		var base:=world.plate(2,step)
		for x in grid.x:
			for z in grid.y:
				if layer and x>=10 and x<23 and z>=3 and z<14:continue
				var tile:=MeshInstance3D.new()
				var start:=org+Vector2(x,z)*step
				tile.mesh=base
				tile.material_override=material
				tile.custom_aabb=AABB(Vector3.ZERO,Vector3(step,6.,step))
				tile.position=Vector3(start.x,0.,start.y)
				world.add_child(tile)
				pack.register(tile,layer==1)
				probes.append(start+Vector2(1.,1.)*.003)
				if exhaustive:
					for corner in [Vector2(1.,0.),Vector2(0.,1.),Vector2.ONE,Vector2(.5,.5),Vector2(.635,.79)]:
						probes.append(start+Vector2.ONE*.003+corner*(step-.006))
	check(pack.registered[0].size()==572 and pack.registered[1].size()==1327,"Tiles aliased")
	# Exercise the normal live pages even if the caller runs performance
	# tests with the original unsplit terrain in a different process.
	var key:="LN_BENCH_FULL_TERRAIN"
	var benchmarking:=OS.has_environment(key)
	var value:=OS.get_environment(key)
	if benchmarking:OS.unset_environment(key)
	pack.pages.setup(world,pack.registered)
	if benchmarking:OS.set_environment(key,value)
	field.world=survey
	field.enabled=true
	# These include two actual street crossings and the exact inclusive
	# eastern and southern limits of the higher-resolution survey.
	for p in [LOW,HIGH,Vector2(1500.,-1250.),Vector2(-1100.,950.),
			Vector2(457.3225,950.),Vector2(1500.,414.),Vector2(2050.43,960.02)]:
		for d in [Vector2.ZERO,Vector2(.001,.001),Vector2(-.001,-.001)]:
			probes.append(p+d)

func inspect(p:Vector2,snow:float,level:int)->void:
	pack.around(p,snow,level)
	field.begin(Vector3(p.x,1.3,p.y),snow)
	var inner:=p.x>=LOW.x and p.x<=HIGH.x and p.y>=LOW.y and p.y<=HIGH.y
	var winter:=snow>.029 and level>0
	var expected:float=(.25 if inner else .5) if winter else 1.
	check(field.grid_size(p)==expected,"Foot contact grid")
	check(field.road_size(p)==expected,"Road grid")
	var pages:=pack.pages
	peak=maxi(peak,pages.count)
	check(pages.count==pack.active.size()*(16 if winter else 4),"Wrong number of patches")
	check(pages.subtiles.size()==64,"Unexpected runtime allocation")
	for tile in pack.active:check(not tile.visible,"Old tile still visible")
	if inner and not winter:return
	var sample:=p.min(HIGH-Vector2.ONE*.001) if inner else p
	for i in pages.count:
		var patch:MeshInstance3D=pages.subtiles[i]
		var side:=patch.custom_aabb.size.x*patch.transform.basis.x.x
		var at:=Vector2(patch.position.x,patch.position.z)
		if not Rect2(at,Vector2.ONE*side).has_point(sample):continue
		check(patch.visible,"Hidden patch")
		var n:=100 if patch.mesh==pages.base or patch.mesh==pages.snow else 50 if patch.mesh==pages.fine else 25
		check(side/n==expected,"Mounted mesh does not match contact")
		return
	check(false,"Missing terrain")

func coverage()->void:
	# A shallow cover selects the winter LOD without uploading footprints.
	for mode in [[.0,2],[.07,0],[.07,1],[.07,2]]:
		for q in probes:inspect(q,mode[0],mode[1])
	check(peak==64,"Failed to visit a four-tile crossing")
	for snow:float in [.0,.07,.0,.07]:
		inspect(Vector2(1499.99,949.98),snow,1)
		inspect(Vector2(-.01,-50.),snow,2)
	pack.around(Vector2.ZERO,.0,1)
	for grid:Dictionary in pack.registered:
		for row:Array in grid.values():check(row[0].visible,"Tile not restored")
	for node in pack.pages.subtiles:check(not node.visible,"Stale patch after thaw")

func footprints()->void:
	# Fill all bytes, including consecutive rows with different values.
	# Every texel must match the single-channel reference after clipping.
	var raw:=PackedByteArray()
	raw.resize(WIDTH*WIDTH)
	var random:=RandomNumberGenerator.new()
	random.seed=1608
	for i in raw.size():raw[i]=random.randi()&255
	var original:=Image.create_from_data(WIDTH,WIDTH,false,Image.FORMAT_R8,raw)
	var marks:=Prints.new()
	var jumps:=[Vector2(4,0),Vector2(-4,0),Vector2(0,-6),Vector2(0,8),
		Vector2(4,-2),Vector2(-4,2),Vector2(22,8),Vector2(-22,-8)]
	if exhaustive:
		jumps.clear()
		for z in range(-11,12):
			for x in range(-11,12):
				var d:=Vector2(x,z)*2.
				if d.length_squared()>10.24 and d.length()<Prints.WIDTH:jumps.append(d)
	# Exercise the non-block-aligned fallback on both sides of a stride.
	for extra:int in [0,-17,-16,-15,-1,1,15,16,17]:
		for to:Vector2 in jumps:
			if extra!=0 and absf(to.x)!=4.:continue
			marks.centre=Vector2(float(extra)/Prints.PPM,.0)
			marks.surface=original.duplicate()
			var offset:=Vector2i((marks.centre-to)*Prints.PPM)
			var reference:=Image.create(WIDTH,WIDTH,false,Image.FORMAT_R8)
			reference.blit_rect(original,Rect2i(0,0,WIDTH,WIDTH),offset)
			marks.update(to,1.)
			check(marks.centre==to and marks.dirty,"Track origin or dirty flag")
			check(marks.surface.get_data()==reference.get_data(),"Track pixels at offset "+str(offset))
			shifts+=1
	marks.update(marks.centre+Vector2(32.,-12.),1.)
	check(marks.surface.get_data().count(0)==raw.size(),"Stale tracks across a teleport")
	marks.update(Vector2.ZERO,.0)
	check(not marks.active and not marks.centre.is_finite() and not marks.dirty,"Tracks still active after thaw")

func _initialize()->void:
	terrain()
	coverage()
	footprints()
	world.free()
	print("Terrain ",probes.size()," sites, ",peak," peak patches, ",shifts," field shifts, ",checks," checks, ",failures," failures")
	quit(1 if failures>0 else 0)
