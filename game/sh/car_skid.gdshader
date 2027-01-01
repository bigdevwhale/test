shader_type spatial;
render_mode cull_disabled, unshaded, blend_mix, depth_draw_never, shadows_disabled;
uniform float clock;
uniform float lifetime;
varying vec2 world;
varying float width;
varying float deposit;
void vertex() {
	world = VERTEX.xz;
	width = sign(UV.x);
	deposit = abs(UV.x)*(1.-smoothstep(.46,1.,(clock-UV.y)/lifetime));
}
void fragment() {
	float u = abs(width);
	float edge = 1.-smoothstep(.64,1.,u);
	float grooves = 1.-.24*(1.-smoothstep(.014,.089,abs(u-.42)));
	vec2 xy = fract(floor(world*47.)*vec2(.1031,.11369));
	float grit = .88+.12*fract(45.514*xy.x*xy.y);
	ALBEDO = vec3(.005,.006,.007);
	ALPHA = .61*edge*grooves*grit*deposit;
}
