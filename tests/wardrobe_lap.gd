extends SceneTree
## Measure the real skinned mesh, including seasonal clothing and gloves.
## A 6x4 contact sheet uses one tile per adult or youth, keyed in blue.
## Top of lap and underside of hands use exactly the same projected sample.
## GPU, e.g. --resolution 1920x1280 --script res://tests/wardrobe_lap.gd -- lap cycle
const Figures=preload("res://game/citizens.gd")
const DIR:="res://build/novellas/humans/"
const START:="""
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
uniform int contact_pass;
varying vec3 posed;
varying float arm_part;
varying float glove_part;
varying flat float sample_id;
"""
const FINISH:="""
	posed=VERTEX;
	vec4 upper=step(vec4(5.5),joint)-step(vec4(8.5),joint);
	upper+=step(vec4(13.5),joint)-step(vec4(16.5),joint);
	arm_part=dot(upper,load);
	glove_part=dot(vec4(equal(joint,vec4(8.)))+vec4(equal(joint,vec4(16.))),load);
	sample_id=floor(id/16.);
	vec2 tile=vec2(mod(sample_id,6.),floor(sample_id/6.));
	vec2 sample_position=vec2(.5)+vec2(VERTEX.x/.5,(VERTEX.z-.071)/.8);
	float z=contact_pass==0?VERTEX.y:1.-VERTEX.y;
	POSITION=vec4((tile+sample_position)*2./vec2(6.,4.)-1.,z,1.);
}
void fragment() {
	if (abs(posed.x)>.198 || posed.y>.754 || posed.y<.254) discard;
	if (contact_pass==2) {
		if (posed.z<-.174 || posed.z>.153 || arm_part>.4) discard;
	} else {
		if (posed.z<.147 || posed.z>.427 || posed.y<.446) discard;
		if ((contact_pass==1 && glove_part<.5) || (contact_pass==0 && arm_part>.31)) discard;
	}
	float mm=floor(1000.*posed.y+.5);
	vec3 rgb=vec3(floor(mm/32.),mod(mm,32.),sample_id+1.)/31.;
	if (contact_pass==1) rgb.b=clamp(round((posed.z-.1)*80.),1.,30.)/31.;
	ALBEDO=mix(rgb/12.92,pow((rgb+.055)/1.055,vec3(2.4)),step(vec3(.04045),rgb));
}
"""
var figures:=Figures.new()
var sample_material:ShaderMaterial
var stage:=Node3D.new()
var label:="lap"
var failures:=0
var step_size:=2
var hand_min:=999
var hand_max:=-999
var seat_min:=999
var seat_max:=-999
var contacts_checked:=0

func _initialize()->void:
	call_deferred("test")

func setup()->void:
	root.add_child(stage)
	var lens:=Camera3D.new()
	stage.add_child(lens)
	lens.look_at_from_position(Vector3(.0,1.3,4.),Vector3.UP)
	root.msaa_3d=Viewport.MSAA_DISABLED
	root.use_taa=false
	root.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED
	root.use_debanding=false
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color.BLACK
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure=1.
	lens.environment=env
	figures.build(stage)
	var body=figures.sets[0].mesh.surface_get_material(0)
	var shader:=Shader.new()
	var text:=FileAccess.get_file_as_string("res://game/sh/walker_figure.gdshaderinc")
	shader.code=START+text.get_slice("hem=VERTEX.y;",0)+FINISH
	sample_material=ShaderMaterial.new()
	sample_material.shader=shader
	for prop in ["skin","postures","resident_state","span","walk_rows","stand_rows","sit_rows","posture_rows","people","profiles","fabric","dyes","shirt_ink"]:
		sample_material.set_shader_parameter(prop,body.get_shader_parameter(prop))
	var hidden:=ShaderMaterial.new()
	hidden.shader=Shader.new()
	hidden.shader.code="shader_type spatial; void vertex(){POSITION=vec4(1.,1.,1.,1.);}"
	for j in 28*3:
		for lod in 2:
			var surface:ArrayMesh=figures.sets[5*j+lod].mesh
			for i in surface.get_surface_count():
				surface.surface_set_material(i,sample_material if i==0 else hidden)

func layer(pass_id:int)->PackedByteArray:
	sample_material.set_shader_parameter("contact_pass",pass_id)
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	var frame:=root.get_texture().get_image()
	frame.convert(Image.FORMAT_RGBA8)
	return frame.get_data()

func height(bytes:PackedByteArray,i:int)->int:
	return roundi(bytes[i]*31./255.)*32+roundi(bytes[i+1]*31./255.)

func summary(a:PackedInt32Array)->Array:
	a.sort()
	var n:=a.size()
	if n<18:
		failures+=1
		return [n]
	return [n,a[0],a[int(.05*n)],a[int(.25*n)],a[int(.5*n)]]

func contacts(step_id:int,season:int,lod:int,dye:int,at:float)->Array:
	figures.cool=1. if season>0 else .0
	figures.winter=1. if season==2 else .0
	figures.reset()
	figures.motion.clock=at
	for k in 24:
		var action:={"mode":"sit","time":at,"clock":at,"sit":1.}
		figures.draw(Vector3.ZERO,.0,.35,k,dye,1.,.0,.0,lod,true,31+k,action)
	figures.show()
	var body:=await layer(0)
	var hands:=await layer(1)
	var seat:=await layer(2)
	var w:=int(root.size.x)
	var bins:=[]
	for k in 24:
		bins.append([PackedInt32Array(),PackedInt32Array(),PackedInt32Array(),PackedInt32Array(),PackedInt32Array()])
	for y in range(0,root.size.y,step_size):
		for x in range(0,w,step_size):
			var i:=4*(y*w+x)
			var k:=roundi(seat[i+2]*31./255.)-1
			if k>=0 and k<24:bins[k][2].append(height(seat,i)-438)
			if hands[i+2]==0 or body[i+2]==0:continue
			k=roundi(body[i+2]*31./255.)-1
			if k<0 or k>=24:continue
			var side:=0 if (6*x)%w >= (w>>1) else 1
			var gap:=height(hands,i)-height(body,i)
			bins[k][side].append(gap)
			if roundi(hands[i+2]*31./255.)>=14:bins[k][side+3].append(gap)
	var details:=[]
	for k in 24:
		var row:=[k,summary(bins[k][0]),summary(bins[k][1]),summary(bins[k][2]),summary(bins[k][3]),summary(bins[k][4])]
		if row.any(func(item):return item is Array and item.size()<5):
			print("Not enough contact samples ",season," ",k," ",row)
		else:
			# The middle model has simplified fingers, but the seat must
			# remain at the same height when its detail level changes.
			var under:int=row[3][1]
			seat_min=mini(seat_min,under)
			seat_max=maxi(seat_max,under)
			if under< -15 or under>9:
				print("Seat offset ",under," mm on ",k," season ",season," level ",lod)
				failures+=1
			if lod==0:
				for h in [1,2]:
					var gap:int=row[h][1]
					hand_min=mini(hand_min,gap)
					hand_max=maxi(hand_max,gap)
					contacts_checked+=1
					if gap< -14 or gap>12:
						print("Palm offset ",gap," mm on ",k," season ",season," hand ",h)
						failures+=1
		details.append(row)
	print("Depth survey ",step_id," season ",season," level ",lod," dye ",dye," t ",at)
	return details

func test()->void:
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():label=args[0]
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(DIR)
	setup()
	var samples:=[]
	var series:=[[0,4,.41]]
	if args.has("cycle"):
		series.append_array([[0,9,2.1],[0,13,4.27],[0,0,6.37],[1,4,.41]])
	for step_id in series.size():
		var key:Array=series[step_id]
		var layers:=[]
		for season in 3:
			layers.append(await contacts(step_id,season,key[0],key[1],key[2]))
		samples.append(layers)
	var f:=FileAccess.open(DIR+label+".json",FileAccess.WRITE)
	f.store_string(JSON.stringify(samples))
	f.close()
	print("Closest point in mm, ",contacts_checked," near palms ",hand_min," to ",hand_max,
		", near and mid seat ",seat_min," to ",seat_max)
	print("Seated depth sampling ",samples.size()*72," figures, ",failures," failures")
	stage.queue_free()
	for i in 3:await process_frame
	figures=null
	quit(1 if failures>0 else 0)
