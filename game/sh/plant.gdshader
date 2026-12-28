shader_type spatial;
render_mode cull_disabled;
#include "ground.gdshaderinc"
// Flowers, ferns and tall grass: cards from a 4 x 2 sheet that follow the camera; kept clear of paved alleys and mown city lawns.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
#include "plant_place.gdshaderinc"
// Inside this distance bloom.gdshader draws the same plants as solid models.
uniform float hole=0.;
varying float up;
varying float reed;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; vec2 cam = MAIN_CAM_INV_VIEW_MATRIX[3].xz; vec2 p = o.xz; float d = distance(p, cam);
	float reach = (1.0 - smoothstep(span * 0.31, span * 0.374, d)) * smoothstep(1.0, 2.2, d);
	up = 1.0 - UV.y;
	reed = 0.0;
	float kind = 0.0, s = 0.0;
	if (reach > 0.02 && surface_state.y < 0.72) s = plant_size(p, INSTANCE_CUSTOM.x, INSTANCE_CUSTOM.y, kind, reed) * reach;
	// Raspberries have no model of their own.
	if (hole > 0.01 && !(woods && kind == 4.0)) s *= smoothstep(hole * 0.80, hole * 0.96, d + hole * 0.12 * (INSTANCE_CUSTOM.y - 0.5));
	if (s < 0.05) {
		VERTEX = vec3(0.0, -900.0, 0.0);
	} else {
		UV = (vec2(mod(kind, 4.0), floor(kind / 4.0)) + clamp(UV, 0.01, 0.99)) / vec2(4.0, 2.0);
		vec3 v = mat3(MODEL_MATRIX) * VERTEX * s;
		v.xz += plant_sway(p, up);
		vec3 w = vec3(p.x, hgt(p) - 0.03, p.y) + v; VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz; NORMAL = inverse(mat3(MODEL_MATRIX)) * vec3(0.0, 1.0, 0.0);
	}
}
void fragment() {
	vec4 t = texture(tex, UV); vec2 px = fwidth(UV) * vec2(1536.0, 768.0); ALPHA = clamp(t.a * (1.0 + max(0.0, log2(max(px.x, px.y))) * 0.25), 0.0, 1.0); ALPHA_SCISSOR_THRESHOLD = 0.42;
	ALBEDO = t.rgb * mix(0.55, 1.0, up) * (woods ? vec3(0.70, 0.95, 0.62) : vec3(1.0)); ALBEDO=mix(ALBEDO,ALBEDO*vec3(1.43,.676,.364),season_mix.z*.818);
	// Ripe heads are dull brown felt.
	ALBEDO *= mix(vec3(1.0), vec3(0.34, 0.47, 0.72), reed * smoothstep(0.06, 0.2, t.r - t.g));
	BACKLIGHT = (1.0 - reed * 0.6) * t.rgb * 0.45 * up; ROUGHNESS=.924; SPECULAR=.071; RADIANCE=vec4(.0,.0,.0,.936); if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
