extends SceneTree
## --single-threaded-scene --script res://tests/portrait_shapes.gd
## Sample the same deformation used for skin and accessories, including the
## space between them. The displacement must never fold the surface over.
const Detail=preload("res://game/residents/portrait_detail.gd")
const LIBRARY:="res://game/sh/walker_portrait.gdshaderinc"
const INPUT:="""
#version 450
layout(local_size_x=64) in;
layout(set=0,binding=0,std430) restrict readonly buffer Data {vec4 profiles[];};
layout(set=0,binding=1,std430) restrict buffer Stats {uvec4 values[];};
"""
const CHECK:="""
vec3 warped(vec3 pos,float id) {
	vec3 n=vec3(0.,0.,1.);
	sculpt_portrait(pos,n,vec3(0.),id,1.);
	return pos;
}
void main() {
	uint idx=gl_GlobalInvocationID.x;
	uint id=gl_GlobalInvocationID.y;
	vec3 cell=vec3(idx%32u,idx/32u%32u,idx/1024u);
	vec3 q=cell*vec3(.006,.006,.006)-vec3(.096,.144,.123);
	vec3 p=q+vec3(0.,profiles[(id/16u)*uint(PROFILE_STRIDE)].xy);
	vec3 point=p, normal=vec3(0.,0.,1.);
	sculpt_portrait(point,normal,vec3(0.),float(id),1.);
	float h=.00012;
	mat3 d=mat3(warped(p+vec3(h,0.,0.),float(id))-point,
		warped(p+vec3(0.,h,0.),float(id))-point,
		warped(p+vec3(0.,0.,h),float(id))-point)/h;
	float jac=determinant(d);
	float shift=distance(p,point);
	// Require some margin on either side of the identity map, even
	// at the midline where the left and right kernels meet.
	if (!(jac>.20 && jac<2.2) || isnan(shift) || abs(length(normal)-1.)>.001 || any(isnan(normal))) {
		atomicAdd(values[id].w,1);
		return;
	}
	atomicMin(values[id].x,floatBitsToUint(jac));
	atomicMax(values[id].y,floatBitsToUint(jac));
	atomicMax(values[id].z,floatBitsToUint(shift));
}
"""
func _initialize()->void:
	call_deferred("test")

func test()->void:
	if Detail.PROPORTIONS.size()!=Detail.LANDMARKS.size() or Detail.FEATURES.size()!=Detail.LANDMARKS.size() or Detail.PLANES.size()!=Detail.LANDMARKS.size():
		push_error("Expected one profile per cast member")
		quit(1)
		return
	var rows:=Detail.profiles()
	var total:=Detail.LANDMARKS.size()*16
	var library:=FileAccess.get_file_as_string(LIBRARY)
	var signature:="uniform vec4 profiles[%d];"%rows.size()
	if rows.size()!=Detail.LANDMARKS.size()*9 or not library.contains(signature):
		push_error("Portrait measurements and shader layout disagree")
		quit(1)
		return
	var rd:=RenderingServer.create_local_rendering_device()
	if rd==null:
		push_error("Portrait validation needs a rendering device")
		quit(1)
		return
	var code:=RDShaderSource.new()
	code.source_compute=INPUT+library.replace(signature,"")+CHECK
	var spirv:=rd.shader_compile_spirv_from_source(code)
	if not spirv.compile_error_compute.is_empty():
		push_error(spirv.compile_error_compute)
		rd.free()
		quit(1)
		return
	var shader:=rd.shader_create_from_spirv(spirv)
	var pipeline:=rd.compute_pipeline_create(shader)
	var initial:=PackedVector4Array()
	initial.resize(total)
	initial.fill(Vector4(1000.,0.,0.,0.))
	var buffers:Array[RID]=[]
	var uniforms:Array[RDUniform]=[]
	for bytes in [rows.to_byte_array(),initial.to_byte_array()]:
		var data:=rd.storage_buffer_create(bytes.size(),bytes)
		var arg:=RDUniform.new()
		arg.uniform_type=RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
		arg.binding=uniforms.size()
		arg.add_id(data)
		uniforms.append(arg)
		buffers.append(data)
	var bindings:=rd.uniform_set_create(uniforms,shader,0)
	var job:=rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(job,pipeline)
	rd.compute_list_bind_uniform_set(job,bindings,0)
	rd.compute_list_dispatch(job,512,total,1)
	rd.compute_list_end()
	rd.submit()
	rd.sync()
	var report:=rd.buffer_get_data(buffers[1])
	for res in [bindings,pipeline,shader,buffers[0],buffers[1]]:rd.free_rid(res)
	rd.free()
	if report.size()!=16*total:
		push_error("Missing portrait shader output")
		quit(1)
		return
	var problems:=0
	var lo:=1.
	var hi:=1.
	var shift:=.0
	for i in total:
		var invalid:=report.decode_u32(16*i+12)
		var maximum:=report.decode_float(16*i+8)
		if invalid>0 or maximum<.001 or maximum>.023:
			print("Head ",i>>4," palette ",i%16," invalid ",invalid," shift mm ",1000.*maximum)
			problems+=1
		lo=minf(lo,report.decode_float(16*i))
		hi=maxf(hi,report.decode_float(16*i+4))
		shift=maxf(shift,maximum)
	print("PORTRAITS %d palettes, %d samples, Jacobian %.3f to %.3f, peak %.2f mm, %d problems"%[
		total,total*32768,lo,hi,shift*1000.,problems])
	quit(1 if problems else 0)
