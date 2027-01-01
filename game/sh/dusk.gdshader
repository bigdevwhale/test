shader_type canvas_item;
render_mode unshaded;
uniform float strength = 1.;
uniform float sidelight = 1.;

float noise(vec2 p) {
	return fract(52.982 * fract(dot(p,vec2(.06711056,.00583715))));
}

void fragment() {
	vec2 p = UV - 0.5;
	float edge = smoothstep(0.10, 0.53, dot(p,p));
	float left = 1.0 - smoothstep(-.23,.73, UV.x - .08 * p.y);
	float foot = smoothstep(.70,1.11,UV.y);
	float ink = mix(.70+.24*edge, .015+.83*left+.22*edge+.41*foot, sidelight);
	float speck = noise(FRAGCOORD.xy + vec2(39.,7.)*floor(TIME*9.));
	vec3 dye = mix(vec3(.045,.050,.056),vec3(.105,.114,.125),1.0-UV.y);
	COLOR *= vec4(dye+.012*(speck-.5), min(.986,ink)*strength);
}
