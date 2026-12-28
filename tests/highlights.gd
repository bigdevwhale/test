extends CompositorEffect
## Regression for a flash at the parked car headlamps under 2x MSAA.
## Detect a single invalid HDR colour before it can spread into bloom.
## --resolution 1052x694 --disable-vsync -- shots=highlights
const COMPUTE:="""
#version 450
layout(local_size_x=8,local_size_y=8,local_size_z=1) in;
layout(rgba16f,set=0,binding=0) uniform readonly image2D original;
layout(set=0,binding=1,std430) restrict writeonly buffer ImageData {
	uint result[];
};
void main() {
	ivec2 size=imageSize(original);
	ivec2 p=ivec2(gl_GlobalInvocationID.xy);
	if(any(greaterThanEqual(p,size)))return;
	vec4 v=imageLoad(original,p);
	if(any(isnan(v.rgb))||any(isinf(v.rgb))) {
		atomicAdd(result[0],1);
		atomicMax(result[1],uint(p.y*size.x+p.x));
	}else{
		float level=max(0.,max(v.r,max(v.g,v.b)));
		atomicMax(result[2],floatBitsToUint(level));
		if(level>256.)atomicMax(result[3],uint(p.y*size.x+p.x));
	}
}
"""
var active:=false
var frames:=0
var invalid:=0
var peak:=.0
var program:=RID()
var pipeline:=RID()

func _init()->void:
	effect_callback_type=CompositorEffect.EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	access_resolved_color=true

func _render_callback(_kind:int,scene:RenderData)->void:
	if not active:return
	var buffers:=scene.get_render_scene_buffers() as RenderSceneBuffersRD
	if buffers==null:return
	var rd:=RenderingServer.get_rendering_device()
	if not program.is_valid():
		var code:=RDShaderSource.new()
		code.source_compute=COMPUTE
		var spirv:=rd.shader_compile_spirv_from_source(code)
		if spirv.compile_error_compute!="":
			push_error(spirv.compile_error_compute)
			active=false
			return
		program=rd.shader_create_from_spirv(spirv)
		pipeline=rd.compute_pipeline_create(program)
	var dim:=buffers.get_internal_size()
	var buffer:=rd.storage_buffer_create(16,PackedByteArray([0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]))
	var uniforms:Array[RDUniform]=[]
	for i in 2:
		var arg:=RDUniform.new()
		arg.uniform_type=RenderingDevice.UNIFORM_TYPE_IMAGE if i==0 else RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
		arg.binding=i
		arg.add_id(buffers.get_color_layer(0) if i==0 else buffer)
		uniforms.append(arg)
	var stage:=rd.uniform_set_create(uniforms,program,0)
	var compute:=rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(compute,pipeline)
	rd.compute_list_bind_uniform_set(compute,stage,0)
	rd.compute_list_dispatch(compute,ceili(float(dim.x)/8.),ceili(float(dim.y)/8.),1)
	rd.compute_list_end()
	var data:=rd.buffer_get_data(buffer)
	rd.free_rid(buffer)
	if data.size()!=16:return
	var brightest:=data.decode_float(8)
	if brightest>maxf(256.,peak):
		var loc:=data.decode_u32(12)
		print("Specular peak %.2f at frame %d, pixel %d %d"%[brightest,frames,loc%dim.x,loc/dim.x])
	peak=maxf(peak,brightest)
	var count:=data.decode_u32(0)
	if count>0:
		var loc:=data.decode_u32(4)
		invalid+=count
		print("Invalid colour in frame %d at %d, %d"%[frames,loc%dim.x,loc/dim.x])
	frames+=1

func release()->void:
	if program.is_valid():
		RenderingServer.get_rendering_device().free_rid(program)
		program=RID()

func run(game:Node3D)->int:
	if DisplayServer.get_name()=="headless":
		push_error("The highlight test needs a rendered viewport")
		return 1
	var walker:Walker=game.walker
	game.hud.root.hide()
	game.people.level=0
	game.people.reset()
	# Watch both the unfiltered scene and the result just before glow. The
	# first probe catches any new invalid materials independently of rolloff.
	var source_watch:=get_script().new() as CompositorEffect
	var outputs:Array[CompositorEffect]=[source_watch]
	var lens:=walker.cam.compositor
	if lens==null or lens.compositor_effects.is_empty():
		push_error("Missing HDR output pass")
		return 1
	outputs.append_array(lens.compositor_effects)
	outputs.append(self)
	var compositor:=Compositor.new()
	compositor.compositor_effects=outputs
	walker.cam.compositor=compositor
	walker.set_process(false)
	var samples:=0
	for shot in [
		[23.04,50.4,26.,-5.,11.2,1,2], [6.44,42.,-3.,16.,15.6,1,2],
		[18.23,66.08,6.894,9.496,12.69,0,2], [45.72,23.51,93.39,13.61,12.88,0,2],
		[30.77,29.24,-63.,-8.,14.26,1,4], [30.77,29.24,-63.,-8.,21.13,2,1],
		[38.12,23.73,87.,-6.,7.1,1,2], [30.77,29.24,-63.,-8.,12.65,3,1],
		[296.2,303.,-43.,2.,17.65,1,2], [589.06,83.52,-12.67,3.,16.6,1,2]
	]:
		game.sky.climate.configure(shot[5],shot[6],true)
		game.sky.set_hour(shot[4],true)
		walker.put(shot[0],shot[1],deg_to_rad(shot[2]),deg_to_rad(shot[3]))
		game.flora.follow(walker.cam.global_position)
		for j in 4:await RenderingServer.frame_post_draw
		var pos:=walker.cam.global_position
		source_watch.set("active",true)
		active=true
		for j in 24:
			var offset:=Vector3.UP*(-.005+j*.010/13.) if j<14 else walker.cam.basis.x*(j-18.5)*.212
			walker.cam.global_position=pos+offset
			await RenderingServer.frame_post_draw
			samples+=1
		source_watch.set("active",false)
		active=false
	walker.cam.compositor=lens
	RenderingServer.call_on_render_thread(Callable(source_watch,"release"))
	RenderingServer.call_on_render_thread(release)
	await RenderingServer.frame_post_draw
	print("%d/%d HDR frames, %d nonfinite pixels, peak %.2f"%[frames,samples,invalid,peak])
	print("Raw HDR frames ",source_watch.get("frames"),", nonfinite pixels ",source_watch.get("invalid"),", peak ",source_watch.get("peak"))
	var raw_ok:=int(source_watch.get("frames"))>=samples and int(source_watch.get("invalid"))==0
	return 0 if raw_ok and frames>=samples and invalid==0 and peak<=21.01 else 1
