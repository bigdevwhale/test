extends "res://tests/car_impact_studio.gd"
## --headless --script res://tests/impact_damage.gd
## With a renderer, add -- frames to compare the same body between impacts.
## Only the initial run-up changes. Damage comes from actual collisions.
const Damage = Traffic.Damage
const DT := 1./60.
const TARGET := Vector2(.0,-14.)
const START := Vector2(.0,-1.)
const COLOUR := Color(.042,.138,.256,17.)
const GOLD := Color(.577,.263,.052,29.)
var own := -1
var target := -1
var measured := .0
var frames := false
var folder := "res://build/car_impact/damage/"

func setup_street() -> void:
	assemble_road()
	w.active = false
	town.streets = line
	line.host = town
	line.world = ground
	line.lights = ShaderMaterial.new()
	town.mats.auto = ShaderMaterial.new()
	town.mats.auto.shader = preload("res://game/sh/car.gdshader")
	var flat := Image.create(2,2,false,Image.FORMAT_RF)
	flat.fill(Color.BLACK)
	var tex := ImageTexture.create_from_image(flat)
	ground.tex.height_tex = tex
	ground.tex.outer_height = tex
	Traffic.Vehicles.fleet(town,line.models,line.radii)
	town.mats.autoglass.set_shader_parameter("reflections",false)
	line.parked.resize(Traffic.Vehicles.SLOT_COUNT)
	for i in Traffic.Vehicles.SLOT_COUNT:line.batches.append(null)
	if frames:
		light()
		label.hide()
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("folder="):folder=OUTPUT+arg.trim_prefix("folder=").validate_filename()+"/"
		verify(DirAccess.make_dir_recursive_absolute(folder)==OK,"Review directory")
	drive.make(stage,w)
	stage.add_child(recoil)
	recoil.add_child(recoil.marks)
	recoil.add_child(recoil.cabin)
	recoil.add_child(recoil.rub)
	recoil.car_node = drive.body
	recoil.marks.setup(w,drive.body)
	drive.feedback = recoil
	own = line.put_stall(-1,line.aligned(START,Vector2.UP),0,COLOUR)
	target = line.put_stall(-1,line.aligned(TARGET,Vector2.DOWN),1,GOLD)
	verify(own==0 and target==1,"Two different slots")
	board(own)

func board(i:int) -> void:
	var pose := line.stalls[i]
	w.position = pose.origin+pose.basis.x*1.63
	var choice := drive.garage.stall_choice(line,i)
	var shocks := recoil.shocks
	verify(drive.begin(w,stage,choice),"Cannot board "+str(i))
	verify(not line.has_stall(i) and not line.damage.has(i),"Duplicate parked car")
	verify(recoil.shocks==shocks and recoil.marks._active==0 and drive.hit.is_empty(),"Replayed damage")
	verify(drive.garage.finish==choice.paint and drive.body.group==choice.group,"Wrong vehicle")

func reset_approach(where:Vector2,heading:float) -> void:
	# Return the two physical cars to measured start lines without
	# replacing either source, paint, history or mesh.
	verify(line.shocks.is_empty(),"Body has not settled")
	line.relocate(target,line.aligned(TARGET,Vector2.DOWN))
	line.reorder=true
	line.parked_eye=Vector3.INF
	w.position=Vector3(where.x,.0,where.y)
	w.vel=Vector2.ZERO
	drive.heading=heading
	drive.settle()
	drive.residual=Vector2.ZERO
	drive.contact.reset()
	drive.road.elevation=.0
	drive.road.origin=Vector2.INF
	drive.camera.reset()
	drive.update_pose(w,DT,.0)
	line.detail(town,line.stalls[target].origin+Vector3.UP,1.)

func ram(speed:float,heading:=.0) -> void:
	reset_approach(TARGET-Access.forward(heading)*13.,heading)
	drive.gear=3
	drive.speed=speed
	drive.rpm=speed*Drive.REVS[3]
	var before:=drive.contact.serial
	var hit_at:=-1
	var old_pos:=Town.v2(line.stalls[target].origin)
	for i in 300:
		drive.advance(w,DT,Vector2.ZERO,hit_at>=0,.0)
		drive.guard_traffic(w,DT)
		line.move(DT,Town.v2(w.position))
		if hit_at<0 and not drive.hit.is_empty():
			hit_at=i
			measured=drive.hit.closing
			verify(drive.hit.stall==target and drive.hit.kind=="parked","Unintended collision")
		if hit_at>=0 and i-hit_at>137 and line.shocks.is_empty():break
	verify(hit_at>0 and drive.contact.serial==before+1,"One collision per run-up")
	verify(Town.v2(line.stalls[target].origin).distance_to(old_pos)>.08,"Other car did not move")
	verify(line.damage.has(target) and not drive.garage.damage.is_empty(),"Missing damage on either body")
	verify(not line.has_stall(own) and line.damage.size()==1,"Shared damage on an unrelated car")
	reset_approach(START,.0)

func photo(tag:String,centre:Vector3,angle:float) -> void:
	if not frames:return
	lens.current=true
	lens.fov=31.
	var rot:=Basis(Vector3.UP,angle)
	var eye:=centre+rot*Vector3(3.2,1.63,4.28)
	lens.look_at_from_position(eye,centre+rot*Vector3(.0,.758,.733))
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	verify(root.get_texture().get_image().save_jpg(folder+tag+".jpg",.977)==OK,"Saving "+tag)

func compare(step:int) -> void:
	if not frames:return
	await photo("blue_%d"%step,drive.body.global_position,PI)
	await photo("gold_%d"%step,line.stalls[target].origin,.0)
	drive.view_mode=Drive.DRIVER
	w.cam.current=true
	drive.reset_camera(w)
	for i in 4:await process_frame
	await RenderingServer.frame_post_draw
	verify(root.get_texture().get_image().save_jpg(folder+"inside_%d.jpg"%step,.975)==OK,"Saving driver's view")
	drive.view_mode=Drive.CHASE
	drive.reset_camera(w)
	lens.current=true

func transfer_cars() -> void:
	var blue:=drive.garage.damage.duplicate(true)
	var gold:Dictionary=line.damage[target].duplicate(true)
	var vertices:=recoil.marks._fixed.dirty
	drive.force_exit(w)
	verify(line.damage.get(own)==blue and line.damage.get(target)==gold,"Lost damage on return")
	board(target)
	verify(drive.garage.damage==gold and recoil.marks._fixed.bent,"Second vehicle did not keep its damage")
	verify(drive.body.cabin.glass.get_shader_parameter("fracture_load")==gold.glass,"Window marks lost")
	await photo("gold_boarded",drive.body.global_position,.0)
	drive.force_exit(w)
	board(own)
	verify(drive.garage.damage==blue,"Returned to the wrong car")
	verify(vertices==recoil.marks._fixed.dirty,"Restored a different shape")
	await photo("blue_return",drive.body.global_position,PI)
	no_grinding_damage()
	blue=drive.garage.damage.duplicate(true)
	drive.force_exit(w)
	var clean:=line.put_stall(-1,line.aligned(Vector2(14.,.0),Vector2.UP),0,COLOUR)
	board(clean)
	verify(drive.garage.damage.is_empty() and not recoil.marks._fixed.bent,"Identical car inherited creases")
	verify(drive.body.cabin.glass.get_shader_parameter("fracture_load")==Vector4.ZERO,"Identical car inherited glass")
	verify(line.damage.get(own)==blue and line.damage.get(target)==gold,"Original vehicle histories changed")
	drive.force_exit(w)

func progression() -> void:
	reset_approach(START,.0)
	await compare(0)
	var blue:=.0
	var gold:=.0
	var wear:=.0
	var front:=Vector4.ZERO
	var step:=0
	for speed:float in [10.4,18.9,24.5]:
		ram(speed)
		step+=1
		if not line.damage.has(target) or drive.garage.damage.is_empty():return
		var mine:Dictionary=drive.garage.damage.marks
		var other_marks:Dictionary=line.damage[target].marks
		verify(mine.size()==1 and mine.has(11),"Front damage did not stay centred")
		verify(other_marks.size()==1 and other_marks.has(11),"Other vehicle changed panel")
		if not mine.has(11) or not other_marks.has(11):return
		verify(mine[11].dent>blue and other_marks[11].dent>gold,"Second impact did not add damage")
		verify(mine[11].wear>wear and mine[11].other_paint==GOLD and other_marks[11].other_paint==COLOUR,"Missing paint exchange")
		blue=mine[11].dent
		gold=other_marks[11].dent
		wear=mine[11].wear
		var pane:Vector4=line.damage[target].glass
		verify(pane.z>=front.z and pane.x+pane.y+pane.w==.0,"Wrong glass cracked")
		front=pane
		verify(blue<=Damage.LIMIT and gold<=Damage.LIMIT,"Panel collapse limit")
		verify(drive.garage.damage.row!=line.damage[target].row,"Shared visual state")
		print("Impact ",step," closing %.1f km/h, dents %.3f / %.3f, wear %.3f, windscreen %.3f"%[3.6*measured,blue,gold,wear,front.z])
		await compare(step)
	verify(front.z>.5,"Windscreen stayed intact")
	var old:Dictionary=line.damage[target].marks[11].duplicate(true)
	ram(20.8,PI*.5)
	var state:Dictionary=line.damage[target]
	verify(state.marks.size()==2 and state.marks.has(2) and state.marks[11]==old,"Side impact erased bonnet")
	verify(state.glass.x>.0 and state.glass.z==front.z and state.glass.y==.0,"Wrong side glass")
	await photo("gold_side",line.stalls[target].origin,.0)
	ram(18.9,PI)
	verify(state.marks.size()==3 and state.marks.has(14) and state.marks[11]==old,"Rear impact erased other panels")
	await photo("gold_rear",line.stalls[target].origin,PI*.76)
	await transfer_cars()

func no_grinding_damage() -> void:
	# Several seconds of pushing a stationary bumper into a wall is one
	# contact. It must not be added again for every rendered frame.
	var old:=drive.garage.damage.duplicate(true)
	var revision:=int(old.revision)
	var d:=Access.forward(drive.heading)
	var p:=Town.v2(w.position)+d*6.3
	town.rail(p-d.orthogonal()*4.,p+d.orthogonal()*4.)
	drive.road.origin=Vector2.INF
	drive.speed=12.
	for i in 6*60:
		drive.advance(w,DT,Vector2.UP,false,.0)
	verify(drive.blocked and absf(drive.speed)<.01,"Crossed solid fence")
	verify(int(drive.garage.damage.revision)==revision+1,"One held contact added damage multiple times")
	var with_fence:=drive.garage.damage.duplicate(true)
	for i in 150:drive.advance(w,DT,Vector2.DOWN,false,.0)
	verify(drive.speed< -1. and drive.garage.damage==with_fence,"Cannot reverse cleanly from damaged bumper")
	for i in 144:drive.advance(w,DT,Vector2.ZERO,true,.0)
	verify(drive.stop(w) and drive.parked,"Damaged car exit")
	var prior:=recoil.marks._fixed.dirty
	var before:=recoil.shocks
	verify(drive.begin(w,stage,drive.garage.personal(drive)),"Damaged car re-entry")
	verify(drive.garage.damage==with_fence and recoil.marks._fixed.dirty==prior and recoil.shocks==before,"Replayed parked damage")
	town.lines.clear()

func table_growth() -> void:
	# Filling more than one texture page must not move any existing
	# vehicle to somebody else's row, including the temporary hire.
	var atlas:=line.damage_table
	var first_row:int=line.damage[own].row
	var first_profile:=atlas.buffer.get_pixel(4,first_row)
	var row_count:=atlas.next
	var data:={}
	for j in 71:
		var record:Dictionary=line.damage[own].duplicate(true)
		record.erase("row")
		record.focus=Vector4(.0,.0,float(j)/100.,.0)
		atlas.upload(line.models,record,j<3)
		if j<3:
			verify(record.row==0,"A second rental took a permanent row")
		else:
			verify(not data.has(record.row) and record.row>0,"Vehicle row reused")
			data[record.row]=j
	verify(atlas.next==row_count+68 and atlas.texture.get_width()==atlas.WIDTH,"Wrong atlas size")
	for row:int in data:
		verify(absf(atlas.buffer.get_pixel(1,row).b-data[row]*.01)<.00001,"Wrong glass profile after resize")
	verify(atlas.buffer.get_pixel(4,first_row)==first_profile,"Original body changed across resize")

func run() -> void:
	frames="frames" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
	setup_street()
	await progression()
	if line.damage.has(own):table_growth()
	# This isolated lot doesn't build the pedestrian or passenger pools.
	seats.root.free()
	figures.root.free()
	if not frames:
		lens.free()
		label.free()
	stage.free()
	print("Accumulated damage ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
