shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled, unshaded;
#include "seasons.gdshaderinc"
global uniform float night;
uniform float height;
uniform float width;
uniform float nozzle;
varying float strength;
void vertex() {
	// Analytic ballistic trajectories. Align the streak with the projected
	// tangent so rising jets gradually break up into falling droplets.
	float a = INSTANCE_CUSTOM.x * TAU;
	float r = INSTANCE_CUSTOM.y;
	bool outer = r > 0.56;
	float h = height * (outer ? 0.46 + 0.19 * INSTANCE_CUSTOM.z : 0.77 + 0.23 * INSTANCE_CUSTOM.z);
	float flight = sqrt(8.0 * h / 9.81);
	float f = fract(TIME / flight + INSTANCE_CUSTOM.w);
	float size = sqrt(height) * (0.014 + 0.019 * fract(r * 173.0));
	float spread = width * (outer ? 0.92 : 0.37);
	float reach = spread * (0.46 + 0.92 * fract(r * 19.0));
	if (outer) {
		a = floor(a * 2.55) * (TAU / 16.0) + 0.042 * (fract(r * 53.0) - 0.5);
		reach = spread * (0.98 + r * 0.23);
	}
	vec2 dir = vec2(cos(a), sin(a));
	float turbulence = sin(f * 7.0 + r * 182.0) * width * 0.06 * f;
	vec2 xz = dir * (reach * f + nozzle * (outer ? 1.45 : r)) + vec2(turbulence, -turbulence);
	vec3 pos = vec3(xz.x, 4.0 * h * f * (1.0 - f), xz.y);
	vec3 tangent = vec3(reach * dir.x, 4.0 * h * (1.0 - 2.0 * f), reach * dir.y);
	vec2 axis = (VIEW_MATRIX * vec4(tangent, 0.0)).xy;
	axis = normalize(axis + vec2(0.0001, 0.0));
	vec2 side = vec2(-axis.y, axis.x);
	vec2 card = VERTEX.xy;
	vec3 view = (MODELVIEW_MATRIX * vec4(pos, 1.0)).xyz;
	float length_ = size + abs(tangent.y) * 0.022 / flight;
	view.xy += side * card.x * size + axis * card.y * length_;
	POSITION = PROJECTION_MATRIX * vec4(view, 1.0);
	strength = (0.42 + 0.58 * INSTANCE_CUSTOM.z) * mix(0.78, 0.34, f);
}
void fragment() {
	vec2 xy = UV * 2.0 - 1.0;
	ALPHA = (1.0 - smoothstep(0.03, 1.0, dot(xy, xy))) * strength*(1.-smoothstep(.041,.312,season_mix.w));
	ALBEDO = mix(vec3(1.48, 1.65, 1.74), vec3(0.25, 0.51, 0.88), night);
}
