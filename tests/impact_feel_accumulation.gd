extends "res://tests/impact_feel_studio.gd"
## Headless checks all nine shells. An optional label on Vulkan also captures
## repeated individual strikes and a full set of overlapping damaged zones.
const Crush=preload("res://game/leisure/car_crush.gd")
const Damage=preload("res://game/leisure/vehicle_damage.gd")
var filming:=false
var near:=Vector3(-2.218,1.341,-4.273)
var nose:=Vector3(-.25,.592,-1.941)
var left:=Vector3(-2.641,1.013,-1.3)
var side:=Vector3(-.849,.619,-.27)
var tail:=Vector3(-2.213,1.264,4.114)
var boot:=Vector3(-.273,.612,1.916)
var restore_time:=0

func scar(zone:int,depth:float,wear:float)->Dictionary:
	var at:Vector2
	if zone<10:
		at=Vector2(-1. if zone<5 else 1.,(zone%5-2)*.4)
	else:
		at=Vector2((1-(zone-10)%3)*.66,1. if zone<13 else -1.)
	var tint:=Color("e4c690") if zone%2==0 else Color("cccfd6")
	return {"at":at,"scar_at":at,"zone":zone,"side_contact":zone<10,
		"normal":Vector2(-at.x,.0) if zone<10 else Vector2(.0,at.y),
		"kind":"car","strength":.081,"closing":1.1,"slide":1.02,"serial":zone+17,
		"stamp":53+zone*397,"dent":depth,"wear":wear,
		"other_paint":Color(tint.srgb_to_linear(),29.421)}

func snapshot()->Array:
	var marks:=feedback.marks
	var data:=[marks._fixed.dirty,marks._door.dirty,drive.body.panel.armrest.position]
	for lamp in marks._lamps:data.append(lamp.dirty)
	for skin:MeshInstance3D in [marks._scratches,marks._moving]:
		if not skin.mesh:
			data.append(null)
			continue
		var raw:=RenderingServer.mesh_get_surface(skin.mesh.get_rid(),0)
		data.append(raw.vertex_data)
		data.append(raw.attribute_data)
	return data

func amount(part:Crush)->float:
	var high:=.0
	for i in part.vertices.size():high=maxf(high,part.rest[i].distance_to(part.vertices[i]))
	return high

func record_hit(zone:int,depth:float,wear:float)->void:
	var record:=scar(zone,depth,wear)
	contact_event(record.at,5.)
	# Make the actual second contact wander within its zone.
	if zone<10:record.at.y+=.078
	else:record.at.x-=.081
	record.serial=drive.hit.serial
	drive.hit.merge(record,true)
	feedback.tick(drive,1./60.)
	for i in 106:feedback.tick(drive,1./60.)

func progressive(zone:int)->void:
	chassis(0)
	var marks:=feedback.marks
	var part:=marks._door if zone<10 else marks._fixed
	var previous:=.0
	for stage_index in 4:
		if stage_index>0:
			record_hit(zone,[.0,.37,1.,1.6][stage_index],[.0,.18,.55,1.][stage_index])
			var high:=amount(part)
			verify(high>previous+.0007,"Repeated strike not deeper in zone %d"%zone)
			previous=high
			verify(marks._patches.size()==1,"Duplicated paint in one zone")
			verify(marks._patches[0][6]==zone,"Wrong paint panel")
		if filming:
			if zone<10:await inspect(left,side)
			elif zone<13:
				await inspect(near,nose)
				await inspect(Vector3(-.55,1.057,-3.77),nose,44.)
			else:await inspect(tail,boot)
	var old:=snapshot()
	feedback.reset()
	marks._chassis_inverse.basis=Basis(Vector3.UP,1.47)
	var last:=scar(zone,1.6,1.)
	last.serial+=22
	last.slide=9.
	feedback.restore_mark(last)
	verify(snapshot()==old,"Saved dent differs from live repeated impacts, zone %d"%zone)

func physical_hits()->void:
	chassis(0)
	var marks:=feedback.marks
	var history:={}
	# Finish each series with very low normal speed and a fast swipe.
	# The latter should add colour and leave the deeper crease intact.
	for zone:int in [2,12,10,11,7,13,15]:
		var before:=.0
		var wear:=.0
		var count:int=history.get("marks",{}).size()
		var anchor:Vector2=scar(zone,.0,.0).at
		for speed:float in [14.5,14.2,9.,.8]:
			var drift:=(Vector2.DOWN if zone<10 else Vector2.RIGHT)*(.0 if before==.0 else .046)
			contact_event(anchor+drift,speed,10.4 if speed<1. else 1.15)
			var hit:=drive.hit
			verify(Damage.accumulate(history,hit,0),"Missed incoming panel "+str(zone))
			verify(hit.zone==zone and hit.scar_at==anchor,"Serial changed the panel anchor")
			verify(hit.dent>=before and hit.wear>wear,"A glancing contact repaired damage")
			before=hit.dent
			wear=hit.wear
			feedback.tick(drive,1./60.)
			verify(marks._patches.size()==count+1,"Duplicate accumulated mark")
	var prior:=snapshot()
	feedback.reset()
	var records:Array=history.marks.values()
	records.reverse()
	for i in records.size():feedback.restore_mark(records[i],i==records.size()-1)
	var restored:=snapshot()
	for i in prior.size():verify(prior[i]==restored[i],"Live and saved overlaps differ at "+str(i))

func mixed_bumpers()->void:
	# Compare the batched restoration with an unbatched reference even
	# when the different lift and compression curves cross each other.
	var rng:=RandomNumberGenerator.new()
	rng.seed=341
	for _pass in 4:
		chassis(39)
		var records:Array[Dictionary]=[]
		for i in range(10,16):
			var hit:=scar(i,rng.randf_range(.12,1.6),rng.randf_range(.21,.98))
			hit.scar_at.x+=rng.randf_range(-.21,.21)
			feedback.restore_mark(hit)
			records.append(hit)
		var prior:=snapshot()
		feedback.reset()
		for i in 6:feedback.restore_mark(records[5-i],i==5)
		verify(snapshot()==prior,"Batch clipping changed a bumper crease")

func combined(group:int)->void:
	chassis(group)
	var marks:=feedback.marks
	var mounting:=drive.body.panel.armrest.position
	var start:=Time.get_ticks_usec()
	for i in 16:
		feedback.restore_mark(scar(i,1.6,1.),i==15)
		if i<15:verify(not marks._scratches.visible and not marks._moving.visible,"Published intermediate patch")
	var took:=Time.get_ticks_usec()-start
	restore_time+=took
	verify(marks._patches.size()==16,"Not all panels marked for car %d"%group)
	verify(drive.body.panel.armrest.position.x>mounting.x,"Door liner did not follow impact")
	var old:=snapshot()
	if filming:
		await inspect(near,nose)
		await inspect(left,side)
		await inspect(tail,boot)
		drive.body.door(.8)
		await inspect(Vector3(-3.647,1.27,-1.689),side)
		drive.body.door(.0)
		drive.body.pose(drive.body.global_transform,drive,true,.0)
		var eye:=drive.body.eye()
		await inspect(eye,eye+Vector3(.0,-.222,-1.),73.)
		drive.body.pose(drive.body.global_transform,drive,false,.0)
	feedback.reset()
	verify(drive.body.panel.armrest.position==mounting,"Door liner leaked into new car")
	for i in 16:feedback.restore_mark(scar(15-i,1.6,1.),i==15)
	var current:=snapshot()
	for i in old.size():verify(old[i]==current[i],"Zone order changed car %d component %d"%[group,i])
	print(group," full restore ",took/1000.," ms, ",marks._patches.size()," zones, ",
		marks._scratches.mesh.surface_get_array_len(0)," static, ",
		marks._moving.mesh.surface_get_array_len(0)," door verts")

func run()->void:
	var args:=OS.get_cmdline_user_args()
	filming=DisplayServer.get_name()!="headless" and args.size()>0 and args[0].is_valid_filename()
	if filming:
		prefix="res://build/novellas/impact_feel/"
		DirAccess.make_dir_recursive_absolute(prefix)
		prefix+=args[0]
	prepare()
	physical_hits()
	mixed_bumpers()
	for zone in [12,2,15]:await progressive(zone)
	for group in Vehicles.BODY:await combined(group)
	await release_stage()
	print("Accumulation ",checks," checks, ",failures," failures, ",
		restore_time*.001/float(Vehicles.BODY.size())," ms average for 16 zones")
	quit(1 if failures>0 else 0)
