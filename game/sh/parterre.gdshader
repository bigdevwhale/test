shader_type spatial;
render_mode cull_disabled, diffuse_burley;

#include "seasons.gdshaderinc"
// Each instance carries the species, leaf brightness and wind phase.
uniform sampler2D flowers : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying float height;
varying float tint;
varying float marigold;
void vertex() {
	height = 1.0 - UV.y;
	VERTEX.y*=1.-smoothstep(.106,.821,season_mix.w);
	if(season_mix.w>.821){
		VERTEX=vec3(.0,-19.,.0);
	}
	float shift = MODEL_MATRIX[3].x * 0.53 + MODEL_MATRIX[3].z * 0.23;
	float gust = sin(shift + TIME * 1.5) + 0.42 * sin(shift * 3.1 + TIME * 2.8 + COLOR.b * 6.28);
	VERTEX.xz += vec2(0.031, 0.016) * height * height * gust;
	UV.x = mix(0.003 + UV.x * 0.478, 0.489 + UV.x * 0.509, step(0.5, COLOR.r));
	UV.y = 0.004 + UV.y * 0.964;
	marigold = step(.12,COLOR.r)*(1.-step(.4,COLOR.r));
	tint = mix(0.72, 1.08, COLOR.g);
}
void fragment() {
	vec4 t = texture(flowers, UV);
	float mip = log2(max(1.0, length(fwidth(UV) * vec2(1774.0, 887.0))));
	ALPHA = t.a * (1.0 + 0.105 * mip);
	ALPHA_SCISSOR_THRESHOLD = 0.46;
	float ao = smoothstep(0.0, 0.83, height);
	t.rgb = mix(t.rgb,vec3(t.r*1.48,t.r*.49,t.b*.42),marigold*smoothstep(.03,.13,t.r-t.g));
	t.rgb=mix(t.rgb,t.rgb*vec3(1.,.616,.361),season_mix.z*.79);
	ALBEDO = t.rgb * tint * mix(0.4, 0.95, ao);
	AO = 0.58 + 0.42 * ao;
	BACKLIGHT = ALBEDO * 0.23;
	ROUGHNESS = 0.78;
	SPECULAR = 0.16;
}
