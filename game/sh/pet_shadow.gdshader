shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
void fragment() {
	float k = length((UV-.5)*2.);
	float pool = 1.-smoothstep(.061,1.,k);
	ALBEDO = vec3(.001);
	ALPHA = .30*pool;
}

