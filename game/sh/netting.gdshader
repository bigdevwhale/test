shader_type spatial;
render_mode cull_disabled,depth_prepass_alpha;
void fragment() {
	vec2 st=vec2(UV.x/.064,UV.y/.093);
	vec2 lines=vec2(st.x+st.y,st.x-st.y);
	vec2 grad=clamp(fwidth(lines),vec2(.002),vec2(1.));
	vec2 edge=abs(fract(lines)-.5);
	vec2 wire=(1.-smoothstep(.049-.499*grad,.049+.499*grad,edge));
	float blend=smoothstep(.22,.91,max(grad.x,grad.y));
	ALPHA=mix(max(wire.x,wire.y),.137,blend);
	if(!FRONT_FACING) NORMAL=-NORMAL;
	ALBEDO=pow(clamp(COLOR.rgb,vec3(.0),vec3(1.)),vec3(2.2))*(1.32-.38*wire.x);
	ROUGHNESS=.538;
	METALLIC=.394;
	SPECULAR=.283;
}
