shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
varying flat vec4 pose;
varying vec2 point;

void vertex() {
	pose=INSTANCE_CUSTOM;
	point=VERTEX.xz;
}

void fragment() {
	vec2 at=UV-.5;
	float body=1.-smoothstep(.016,.481,length(at));
	float wing=1.-smoothstep(.017,.467,length(at*vec2(.73,1.65)));
	float shadow=(.313*body+.065*wing)*(1.-smoothstep(.016,1.53,pose.x));
	if (pose.x<.108) {
		// Elongated contact where the moving toes actually meet the
		// tangent plane. Remove it under the lifted foot on each step.
		float a=length((point+vec2(.021,-pose.y)-vec2(.0,.009))*vec2(54.,27.));
		float b=length((point-vec2(.021,pose.z)-vec2(.0,.009))*vec2(54.,27.));
		float left=(1.-smoothstep(.14,1.43,a))*(1.-smoothstep(.0,.012,-pose.w));
		float right=(1.-smoothstep(.14,1.43,b))*(1.-smoothstep(.0,.012,pose.w));
		shadow+=.536*max(left,right)*(1.-smoothstep(.001,.108,pose.x));
	}
	ALBEDO=vec3(.003,.004,.007);
	ALPHA=shadow;
}

