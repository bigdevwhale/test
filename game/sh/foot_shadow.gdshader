shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never,cull_disabled,shadows_disabled;
varying vec2 local;
void vertex() {
	local=VERTEX.xz;
	VERTEX.y=.026+INSTANCE_CUSTOM.w*local.y;
}
void fragment() {
	float fade=1.-smoothstep(.091,.568,length(local*vec2(1.2,.913)));
	ALBEDO=vec3(.0009);
	ALPHA=.229*fade;
}
