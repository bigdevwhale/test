shader_type spatial;
#include "ground.gdshaderinc"
varying vec3 wp;
void vertex() {
	vec2 d = min(VERTEX.xz - OUTER_ORG, OUTER_ORG + OUTER_SIZE - VERTEX.xz);
	float edge = min(d.x,d.y);
	if(edge> -140.)VERTEX.y=mix(VERTEX.y,hgt(VERTEX.xz)-.37,smoothstep(-140.,-5.,edge));
	VERTEX.y-=84.0*smoothstep(-2.,100.,edge);
	wp = VERTEX;
}
void fragment() {
	float a = texture(noise_tex, wp.xz * 0.00014).r, b = texture(noise_tex, wp.xz * 0.0011).r, d = texture(noise_tex, wp.xz * 0.022).r;
	float wood = smoothstep(0.42, 0.54, a * 0.62 + b * 0.38);
	vec2 f = floor(wp.xz / vec2(580.0, 390.0) + b * 0.25); float h = fract(sin(dot(f, vec2(12.9, 78.2))) * 4375.5);
	vec3 field = mix(vec3(0.18, 0.24, 0.075), vec3(0.32, 0.30, 0.13), h);
	vec3 forest = vec3(0.075, 0.135, 0.048) * (0.72 + 0.68 * d);
	field=season_grass(field,b);
	forest=mix(forest,vec3(.191,.116,.032),season_mix.z*(.21+.53*b));
	vec3 c=mix(field,forest,wood);
	ALBEDO=mix(c,vec3(.695,.748,.815)*(.84+.233*d),
			surface_state.y*(1.-wood*.422)); ROUGHNESS = 0.98; SPECULAR = 0.02;
}
