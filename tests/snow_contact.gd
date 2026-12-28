extends SceneTree
## --headless --script res://tests/snow_contact.gd
## Uses the production surveys, mesh cuts and grain field without a city build.
const Contact=preload("res://game/residents/snow_contact.gd")
const F=Contact.Field

class Terrain:
	var h:=FileAccess.get_file_as_bytes("res://data/height.bin").to_float32_array()
	var outer:=FileAccess.get_file_as_bytes("res://data/city_h.bin").to_float32_array()
	var tex:={"noise_tex":null}
	var snowpack:={"state":Vector4(.0,.0,29.,2.),"pages":{"ready":true,"count":0},"active":{}}
	var contacts:={"anchor":Vector2.INF,"surface":null}
	func ground(x:float,z:float)->float:
		var p:=Vector2(x,z)
		var local:=F.inner(p)
		var org:=F.ORG if local else F.OUTER
		var grid:=(p-org)/2. if local else (p-org)/4.
		var stride:=1301 if local else 2101
		var last:=1101 if local else 1751
		var i:=clampi(floori(grid.x),0,stride-2)
		var j:=clampi(floori(grid.y),0,last-2)
		var u:=clampf(grid.x-i,.0,1.)
		var v:=clampf(grid.y-j,.0,1.)
		var base:=j*stride+i
		var heights:=h if local else outer
		return lerpf(lerpf(heights[base],heights[base+1],u),lerpf(heights[base+stride],heights[base+stride+1],u),v)

class TownMock:
	var above:=.0
	func lift(_x:float,_z:float,_y:float)->float:return above

var world:=Terrain.new()
var town:=TownMock.new()
var support:=Contact.new()
var checks:=0
var bad:=0
var min_depth:=INF
var max_depth:=.0
var peak:=.0
var dry:=.0
var street:={}
var count:=0
var step_count:=0

func _initialize()->void:
	call_deferred("run")

func check(ok:bool,what:String)->void:
	checks+=1
	if ok:return
	if bad<10:push_error(what)
	bad+=1

func grid(p:Vector2,step:float)->void:
	var local:=F.inner(p)
	var origin:=F.ORG if local else F.OUTER
	var q:=(p-origin)/step
	var i:=q.floor()
	var d:=q-i
	var base:=i*step+origin
	var f:=support.terrain
	var a:=f.vertex(base,false)
	var b:=f.vertex(base+Vector2.RIGHT*step,false)
	var c:=f.vertex(base+Vector2.DOWN*step,false)
	var e:=f.vertex(base+Vector2.ONE*step,false)
	var expected:float=a+d.x*(b-a)+d.y*(c-a)
	if d.x+d.y>1.:expected=e+(1.-d.x)*(c-e)+(1.-d.y)*(b-e)
	var actual:=f.level(p)
	check(absf(actual-expected)<.00015,"Wrong diagonal %s, expected %f, received %f"%[p,expected,actual])

func pages()->void:
	var field:=support.terrain
	for root_ in [F.ORG,F.OUTER]:
		var inner:bool=root_==F.ORG
		var scale:=1 if inner else 2
		for i in 12:
			for j in 12:
				var p:Vector2=root_+Vector2(i*25.+6.2,j*25.+9.95)*scale
				var step:float=[.25,.5,1.][posmod(i+j,3)]*scale
				field.grid[Vector3i(i,j,scale)]=step
				grid(p,step)
				var tile:=field.maps.page(p,inner)
				for local in [Vector2(.01,.03),Vector2(.7,.9),Vector2(.91,.18)]:
					var v:Vector2=tile.at+local*64.
					var source:=field.maps.layout(v)
					check(source==tile.exposure(v),"Layout tile")
	# The point immediately either side of a 64 m page boundary samples
	# the two same texels with complementary filter weights.
	for q in [Vector2(-12.,30.),Vector2(-2844.,-1594.),Vector2(1460.,542.)]:
		var local:=F.inner(q)
		var a:=field.maps.page(q,local)
		var b:=field.maps.page(q-Vector2(.02,.02),local)
		check(a!=b,"Did not cross a page at %s"%q)
		check(a.exposure(q)==b.exposure(q),"Exposure discontinuity at %s"%q)
		check(absf(a.sky(q)-b.sky(q))<.000001,"Skylight discontinuity at %s"%q)

func streets()->void:
	var f:=support.terrain
	for area in [Vector2(290.,299.),Vector2(405.,262.),Vector2(-460.,678.),Vector2(155.,6.),Vector2(-845.,759.)]:
		var tile:=f.maps.page(area,true)
		var data:=tile.roads
		for i in range(0,data.size(),9):
			var q:=Vector2(data[i],data[i+1])
			var layer:=int(data[i+8])
			if street.get(layer,0)>=23:continue
			var x:=Vector2(data[i+2],data[i+3])
			var z:=Vector2(data[i+4],data[i+5])
			# Query an actual instanced vertex. Box top is .083+.043 m.
			var point:=q+x*(.5-2./(5. if layer==0 else 7.))+z*.499
			var base:=f.level(point,true)
			var offset:=.126 if layer==0 else .048 if layer==1 else .031 if layer==4 else .022
			if layer!=0:offset+=minf(.059 if layer==1 else .031,f.depth(point))
			var minimum:float=data[i+6]+(base+offset-data[i+6])*data[i+7]
			var got:=support.height(point)
			street[layer]=street.get(layer,0)+1
			check(got+.005>=minimum,"Street contact %d at %s: expected %f got %f"%[layer,point,minimum,got])
	check(street.size()>=4 and street.has(1) and street.has(3),"Roadside sidewalk, crosswalk and kerb coverage")

func distant_support()->void:
	# Two genuine trouble spots. At z=950 the 4 m terrain on the far
	# survey meets the raised kerb at the edge of the inner survey.
	var field:=support.terrain
	for pair in [[Vector2(462.,860.),Vector2(457.3225,949.968)],[Vector2(368.,242.),Vector2(341.1498,245.6505)]]:
		var cam:Vector2=pair[0]
		var at:Vector2=pair[1]
		var eye:=cam.snapped(Vector2(4.,4.))
		world.snowpack.state=Vector4(eye.x,eye.y,29.,2.)
		var camera:=Vector3(cam.x,world.ground(cam.x,cam.y)+1.64,cam.y)
		support.begin(camera,1.)
		var key:=Vector2i(((at-F.ORG)/25.).floor())
		field.grid[Vector3i(key.x,key.y,1)]=1. if at.y>920. else .25
		var surface:=support.height(at)
		var upper:=surface
		for i in 12:
			var dir:=Vector2.from_angle(PI*i/6.)
			for pace in [.0,.25,.6,1.]:
				var pose:=support.stance(at,surface,dir,pace,1.)
				check(pose.x>=surface-.000002 and pose.x<surface+.130 and absf(pose.y)<=.31701,"Extreme distant pitch at %s: pose %s / %f"%[at,pose,surface])
				upper=maxf(upper,pose.x)
		check(upper>surface+.021,"No compensation at a snow ledge")
		# A station or a live camera can change season without moving.
		support.begin(camera,.0)
		var dry_only:=support.height(at)
		check(dry_only<surface-.005,"Stale winter height")
		check(support.stance(at,dry_only,Vector2.DOWN,1.,1.)==Vector2(dry_only,.0),"Tilt after thaw")
		support.begin(camera,1.)
		check(absf(support.height(at)-surface)<.001,"Stale dry height")

func run()->void:
	support.build(self)
	check(support.terrain.enabled,"Missing snow_contact.bin")
	if bad:
		quit(1)
		return
	support.begin(Vector3(.0,1.63,.0),1.)
	pages()
	streets()
	var field:=support.terrain
	for center in [Vector2(291.96,299.04),Vector2(33.,-235.),Vector2(3.,40.),Vector2(-1340.,-945.),Vector2(406.,259.)]:
		support.begin(Vector3(center.x,world.ground(center.x,center.y)+1.66,center.y),1.)
		var step:=1 if F.inner(center) else 2
		var origin:=F.ORG if step==1 else F.OUTER
		for index in 900:
			var p:Vector2=center+Vector2.from_angle(2.39996*index)*sqrt(index)*.515
			var cell:=Vector2i(((p-origin)/(25.*step)).floor())
			field.grid[Vector3i(cell.x,cell.y,step)]=.25*step
			var dep:=field.depth(p)
			min_depth=minf(min_depth,dep)
			max_depth=maxf(max_depth,dep)
			var floor_y:=support.height(p)
			var exposed:float=field.level(p)
			check(floor_y>=exposed-.0001 and dep>=0. and dep<.9,"Hidden by a snowbank")
			var base:=world.ground(p.x,p.y)
			peak=maxf(peak,floor_y-base)
			check(absf(support.height(p,base+1.6)-base-1.6)<.0001,"Snow beneath a deck")
			if index%31==0:grid(p,.25*step)
	# A spatially constant rise belongs on top of a paving slab only.
	var p:=Vector2(-91.,-65.)
	var y:=world.ground(p.x,p.y)+.236
	support.layers.insert(Vector3(p.x-1.,y,p.y-1.),Vector3(p.x+1.,y,p.y-1.),Vector3(p.x,y,p.y+1.),.034)
	check(absf(support.layers.paving(p,y-.4,y)-y-.034)<.0001,"Missing raised paving")
	check(max_depth>.26 and min_depth<.005,"Both powder and compressed surfaces")
	distant_support()
	check(field.maps.pages.size()<=26,"Unbounded page storage")
	print("Winter levels ",min_depth," .. ",max_depth," highest obstacle ",peak," road layers ",street)
	print("Winter checks ",checks,", failed ",bad,", mapped ",field.maps.loads," pages")
	quit(1 if bad else 0)

