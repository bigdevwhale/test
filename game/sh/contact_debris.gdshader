shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

varying flat vec4 matter;

void vertex() {
	matter = INSTANCE_CUSTOM;
}

void fragment() {
	if (!FRONT_FACING) NORMAL=-NORMAL;
	vec3 tone = matter.rgb;
	if (UV2.x>.5) {
		float vein = 1.-smoothstep(.0,.044,abs(UV.x-.5));
		float ribs = 1.-smoothstep(.0,.103,abs(fract(UV.y*5.9-abs(UV.x-.5)*2.5)-.5));
		tone *= .81+.17*UV.y+.31*vein+.096*ribs;
		BACKLIGHT = tone*.53;
	}
	ALBEDO = tone;
	ROUGHNESS = matter.a;
	SPECULAR = .54-.37*matter.a;
}
