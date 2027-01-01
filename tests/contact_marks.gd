extends "res://tests/drive.gd"
## --headless --path . --script res://tests/contact_marks.gd
## Uses the real contact solver and enamel geometry, without loading the city.
const Marks=preload("res://game/leisure/contact_marks.gd")
const Reader=preload("res://game/moving_mesh.gd")
const Climate=preload("res://game/nature/climate.gd")
var marks:=Marks.new()
var body:=Node3D.new()
var sky:=Climate.new()
var paint:={}
var peak:=0
var max_faces:=0

func make_stage()->void:
	root.add_child(stage)
	w.town=town
	w.world=ground
	w.flora=flora
	town.world=ground
	town.streets=Traffic.new()
	stage.add_child(town)
	stage.add_child(ground)
	stage.add_child(flora)
	stage.add_child(w)
	stage.add_child(body)
	stage.add_child(marks)
	w.set_process(false)
	var f:=FileAccess.open("res://data/cars.bin",FileAccess.READ)
	verify(f.get_buffer(4).get_string_from_ascii()=="CAR5","Expected saloon meshes")
	f.seek(12)
	var shell:=Reader.read(f,StandardMaterial3D.new())
	town.streets.models[0]=shell
	var src:=shell.surface_get_arrays(0)
	var pos:PackedVector3Array=src[Mesh.ARRAY_VERTEX]
	var col:PackedColorArray=src[Mesh.ARRAY_COLOR]
	for i in pos.size():
		if col[i].a<.2:paint[pos[i]]=true
	var start:=Time.get_ticks_usec()
	marks.setup(w,body)
	marks._climate=sky
	print("Contact index %.1f ms, %d enamel vertices"%[(Time.get_ticks_usec()-start)*.001,marks._panels.size()])
	verify(not marks._faces.is_empty(),"Missing shell index")
	for shader in [Marks.HOT,Marks.PIECE,Marks.RUB]:
		verify(shader.has_method("get_shader_uniform_list"),"Missing shader")
		shader.get_shader_uniform_list()

func place(p:Vector3,angle:float)->void:
	w.position=p
	drive.heading=angle
	body.transform=Transform3D(Basis(Vector3.UP,angle),p)

func strike(kind:String,at:Vector2,speed:float,slide:=.0)->void:
	var solver:=drive.contact
	solver.reset()
	var d:=Access.forward(drive.heading)
	var right:=Access.right(d)
	solver.kind=kind
	solver.normal=-d*signf(at.y) if absf(at.y)>absf(at.x) else -right*signf(at.x)
	solver.lever=d*at.y*Access.LENGTH+right*at.x*Access.WIDTH
	var v:Vector2=solver.normal.orthogonal()*slide-solver.normal*speed
	solver.apply(Town.v2(w.position),d,w.position.y,v,.0,1.)
	marks.step(drive,1./60.)
	peak=maxi(peak,marks._active)

func count_of(kind:int)->int:
	var count:=0
	for i in marks._active:
		if marks._grains[i].kind==kind:count+=1
	return count

func tick(dt:float)->void:
	drive.contact.decay(dt,1.)
	marks.step(drive,dt)
	peak=maxi(peak,marks._active)
	verify(marks._active<=Marks.LIMIT,"Unbounded effects")
	var rendered:=0
	for batch in [marks._haze,marks._leaves,marks._bits]:
		rendered+=batch.multimesh.visible_instance_count
	verify(rendered==marks._active,"Wrong number of visible items")
	for i in marks._active:
		var b=marks._grains[i]
		verify(b.pos.is_finite() and b.v.is_finite(),"Invalid particle")
		verify(b.floor_n.dot(b.pos-b.floor_at)>-.002,"Debris below road level")
		if b.kind!=Marks.DUST:
			var local:=body.to_local(b.pos)
			verify(absf(local.x)>.717 or absf(local.z)>.65 or local.y>1.405 or local.y<.134,
				"Debris in the driver's compartment")

func calm()->void:
	for i in 81:tick(1./30.)
	verify(not marks._active,"Stale particles")
	for batch in [marks._haze,marks._leaves,marks._bits]:
		verify(not batch.visible,"Empty draw")

func materials()->void:
	place(Vector3(323.43,114.,-1672.),.391)
	strike("car",Vector2.DOWN,.87)
	verify(not marks._active and marks._patches.is_empty(),"Tiny tap caused damage")
	for kind in ["car","bus","parked","lamp","fence","wall","tree","water","terrain"]:
		marks.reset()
		strike(kind,Vector2(.3,1.),13.)
		verify(marks._active>0,"No burst for "+kind)
		verify(count_of(Marks.DUST)>0,"No local plume for "+kind)
		var steel:bool=kind in ["car","bus","parked","lamp","fence"]
		verify((count_of(Marks.SPARK)>0)==steel,"Metal flash on "+kind)
		verify((count_of(Marks.LEAF)>0)==(kind=="tree"),"Out of place leaves")
		verify((count_of(Marks.BARK)>0)==(kind=="tree"),"Out of place splinters")
		verify((count_of(Marks.WATER)>0)==(kind=="water"),"Missing splash")
		verify(marks._patches.size()==(0 if kind in ["terrain","water"] else 1),"Paint and "+kind)
		for j in marks._active:
			var b=marks._grains[j]
			if b.kind==Marks.LEAF:continue
			var contact:Vector3=drive.hit.point
			if kind in ["water","terrain"]:contact.y=w.position.y+.065
			verify(contact.distance_to(b.pos)<.134,"Fragment started outside measured contact")
		var n:=marks._active
		tick(1./60.)
		verify(marks._active==n,"Duplicate impulse")
		calm()

func branches()->void:
	place(Vector3(1.,.0,2.),.0)
	var tree:=Vector2(w.position.x,w.position.z-Access.LENGTH-.19)
	var key:=Vector2i((tree/Flora.CELL).floor())
	flora.cells[key]={Flora.VARS:PackedFloat32Array([1.,0.,0.,tree.x,0.,1.,0.,.0,0.,0.,1.,tree.y,0.,0.,0.,0.])}
	strike("tree",Vector2.DOWN,10.)
	verify(not count_of(Marks.LEAF),"Leaves fell from a pine")
	marks.reset()
	flora.cells.clear()
	sky.months=Vector4(.0,.0,1.,.0)
	strike("tree",Vector2.DOWN,10.)
	verify(count_of(Marks.LEAF)>0,"Autumn tree did not shed")
	for i in marks._active:
		var b=marks._grains[i]
		if b.kind==Marks.LEAF:verify(b.shade.r>b.shade.g,"Green autumn leaves")
	marks.reset()
	sky.months=Vector4(.0,.0,.0,1.)
	strike("tree",Vector2.DOWN,10.)
	verify(not count_of(Marks.LEAF),"Green winter leaves")
	marks.reset()
	drive.snow_cover=.95
	strike("tree",Vector2.DOWN,12.)
	verify(count_of(Marks.SNOW)>0 and not count_of(Marks.LEAF),"Snowy branches")
	calm()
	drive.snow_cover=.0
	sky.months=Vector4(.0,1.,.0,.0)

func shell()->void:
	marks.reset()
	place(Vector3(1693.,42.,-720.),-1.42)
	for side in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		for t in [-.96,-.693,-.2,.0,.33,.787,.95]:
			var q:Vector2=side+side.orthogonal()*t
			strike("wall",q,10.,7.)
			var latest:Array=marks._patches.back()
			verify(latest[0].size()>0,"Mark outside the shell")
			max_faces=maxi(max_faces,latest[0].size()/3)
			var near:=INF
			var desired:=Vector2(q.x*Access.WIDTH,-q.y*Access.LENGTH)
			for vertex:Vector3 in latest[0]:
				verify(paint.has(vertex),"Scratched glass, wheel or plate")
				near=minf(near,desired.distance_to(-Vector2(vertex.x,vertex.z)))
			verify(near<.332,"Patch too far from "+str(q))
			verify(marks._patches.size()<=Marks.PATCHES,"Unbounded marks")
			tick(.018)
	verify(marks._patches.size()==Marks.PATCHES,"Missing lasting scuffs")
	var original:=marks._scratches.mesh
	marks.reset(false)
	place(Vector3(209.,14.,41.),2.67)
	verify(marks._scratches.visible and marks._scratches.mesh==original,"Parking erased scuffs")
	verify(marks._scratches.global_position==body.global_position,"Hull left its paint behind")
	marks.reset()
	verify(not marks._scratches.visible and marks._scratches.mesh==null,"New car inherited paint")
	verify(not marks._active,"Reset left moving chips")

func sliding()->void:
	place(Vector3.ZERO,.0)
	var q:=Vector2(-1.,.1)
	strike("lamp",q,1.3,14.)
	var high:=.0
	for j in 60:
		drive.contact.scrape=.81
		place(Vector3(.0,.0,-.191*j),.0)
		marks.step(drive,1./60.)
		for i in marks._active:
			var b=marks._grains[i]
			if b.age<.001:high=maxf(high,-b.pos.z)
	verify(high>10.,"Sliding trail stuck at the initial impact")
	verify(marks._patches.size()==1,"Repeated a single rub")
	calm()

func moving_contact()->void:
	# Bumper-to-bumper travel retains the leader's remaining forward
	# movement. Paint chips must not fly through a moving driver.
	marks.reset()
	place(Vector3.ZERO,.0)
	var solver:=drive.contact
	solver.reset()
	solver.kind="car"
	solver.normal=Vector2.DOWN
	solver.lever=Vector2.UP*Access.LENGTH
	solver.obstacle={"index":6,"ahead":Vector2.UP,"v":15.,"gap":100.}
	var after:=solver.apply(Vector2.ZERO,Vector2.UP,.0,Vector2.UP*24.,.0,1.)
	marks.step(drive,1./60.)
	verify(after.y< -2. and count_of(Marks.SCALE)>0,"Expected a moving contact")
	for i in marks._active:
		var b=marks._grains[i]
		if b.kind==Marks.SCALE:verify(absf(b.v.z-after.y)<.51,"Detached debris momentum")
	for j in 35:
		place(Vector3(.0,.0,after.y*(j+1)/60.),.0)
		tick(1./60.)
	marks.reset()

func bonnet()->void:
	place(Vector3.ZERO,.0)
	for kind in ["car","wall","lamp","tree"]:
		marks.reset()
		strike(kind,Vector2(.3,1.),13.5)
		verify(count_of(Marks.SPARK)<=5,"Oversized steel spray")
		var visible_frames:=0
		for j in 18:
			tick(1./60.)
			for i in marks._active:
				var b=marks._grains[i]
				# At z = -2.2 the line over the bonnet is just under .8 m.
				if b.kind in [Marks.DUST,Marks.SPARK] and b.pos.y>.828 and b.pos.z< -1.86:
					visible_frames+=1
					break
		verify(visible_frames>=4,"No fragments visible above the bonnet for "+kind)

func rates()->void:
	place(Vector3.ZERO,.0)
	drive.pitch=.084
	drive.camber=-.063
	var reference:=Vector3.INF
	for hz in [30.,60.,120.]:
		marks.reset()
		drive.contact.serial=127
		strike("wall",Vector2(.21,1.),11.)
		var plume
		for i in marks._active:
			if marks._grains[i].kind==Marks.DUST:
				plume=marks._grains[i]
				break
		verify(plume!=null,"Missing contact cloud")
		if plume==null:continue
		for j in roundi(hz*.2):tick(1./hz)
		if reference.is_finite():verify(reference.distance_to(plume.pos)<.008,"Display-rate dependent plume")
		reference=plume.pos
		calm()
	drive.pitch=.0
	drive.camber=.0

func run()->void:
	make_stage()
	var start:=Time.get_ticks_usec()
	materials()
	branches()
	shell()
	sliding()
	moving_contact()
	bonnet()
	rates()
	print("Contact checks %d, failed %d, peak %d pieces, largest patch %d triangles, %.1f ms"%[
		checks,failures,peak,max_faces,(Time.get_ticks_usec()-start)*.001])
	stage.free()
	quit(1 if failures>0 else 0)
