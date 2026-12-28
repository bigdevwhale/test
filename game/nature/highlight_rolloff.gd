extends CompositorEffect
## The sky disc, lens flares and metal glints share a linear HDR buffer.
## Ease only extreme highlights before the glow pyramid can spread a bright
## subpixel over the frame. Leave ordinary illumination and alpha untouched.
const SOURCE:="""
#version 450
layout(local_size_x=8,local_size_y=8,local_size_z=1) in;
layout(rgba16f,set=0,binding=0) uniform restrict image2D scene_colour;
void main(){
	ivec2 p=ivec2(gl_GlobalInvocationID.xy);
	if(any(greaterThanEqual(p,imageSize(scene_colour))))return;
	vec4 source=imageLoad(scene_colour,p);
	float peak=max(source.r,max(source.g,source.b));
	if (peak>6.0){
		float excess=peak-6.;
		float capped=6.+excess/(1.+excess/15.);
		// Chromatic ratios stay constant even for very warm headlights.
		imageStore(scene_colour,p,vec4(source.rgb*(capped/peak),source.a));
	}
}
"""
var shader:=RID()
var pipeline:=RID()
var failed:=false

func _init()->void:
	effect_callback_type=CompositorEffect.EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	access_resolved_color=true

func _render_callback(_kind:int,scene:RenderData)->void:
	var buffers:=scene.get_render_scene_buffers() as RenderSceneBuffersRD
	if buffers==null or failed:return
	var rd:=RenderingServer.get_rendering_device()
	if not rd:return
	if not shader.is_valid():
		var code:=RDShaderSource.new()
		code.source_compute=SOURCE
		var shader_data:=rd.shader_compile_spirv_from_source(code)
		if not shader_data.compile_error_compute.is_empty():
			failed=true
			push_error(shader_data.compile_error_compute)
			return
		shader=rd.shader_create_from_spirv(shader_data)
		pipeline=rd.compute_pipeline_create(shader)
	var size:=buffers.get_internal_size()
	if size.x<1 or size.y<1:return
	for view in buffers.get_view_count():
		var colour:=RDUniform.new()
		colour.uniform_type=RenderingDevice.UNIFORM_TYPE_IMAGE
		colour.binding=0
		colour.add_id(buffers.get_color_layer(view))
		var group:=UniformSetCacheRD.get_cache(shader,0,[colour])
		var compute:=rd.compute_list_begin()
		rd.compute_list_bind_compute_pipeline(compute,pipeline)
		rd.compute_list_bind_uniform_set(compute,group,0)
		rd.compute_list_dispatch(compute,(size.x+7)>>3,(size.y+7)>>3,1)
		rd.compute_list_end()

func _notification(what:int)->void:
	if what==NOTIFICATION_PREDELETE and shader.is_valid():
		var rd:=RenderingServer.get_rendering_device()
		if rd:rd.free_rid(shader)
