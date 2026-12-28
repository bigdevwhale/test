// Where flowers, ferns and reeds grow. Shared by the modelled plants close to
// the camera and by the cards behind them.
uniform float span = 70.0;
uniform bool woods = false;
uniform vec3 walker = vec3(0.0);
uniform sampler2D meadow : filter_linear,repeat_disable;
uniform vec2 meadow_origin;
uniform vec4 blanket=vec4(0.);
float outside_mat(vec2 p){
	if(dot(blanket.zw,blanket.zw)<.1)return 1.;
	vec2 rel=p-blanket.xy;
	float across=abs(dot(rel,vec2(-blanket.w,blanket.z)));
	float along=abs(dot(rel,blanket.zw)-.14);
	return smoothstep(.016,.143,max(across-.616,along-1.071));
}
// Size of the plant in metres, 0 where none grows.
float plant_size(vec2 p, float r, float r2, out float kind, out float reed) {
	vec2 field = clamp((p - meadow_origin) / 88.0 + 0.5, 0.0015, 0.9985) * vec2(0.33333, 0.5) + vec2(0.66667, 0.5);
	vec4 room = textureLod(meadow, field, 0.0);
	vec3 s2 = biome_mask(p);
	float near_way = room.a;
	float n = textureLod(noise_tex, p * 0.017, 0.0).r, m = textureLod(noise_tex, p.yx * 0.009 + 0.3, 0.0).r, c = textureLod(noise_tex, p * 0.06, 0.0).r;
	float urban = smoothstep(0.20, 0.58, s2.g);
	float free = 1.0 - smoothstep(0.0, 0.14, near_way);
	free *= 1.0 - step(0.38, s2.b);
	float s; reed = 0.0;
	if (woods) {
		// Forest floor ferns & grasses only deeper inside natural woods, never crowding paved park alleys or urban lawns
		kind = r < 0.68 ? 2.0 : r < 0.92 ? 1.0 : r < 0.94 ? 4.0 : 2.0;
		s = kind == 2.0 ? 0.50 : kind == 1.0 ? 0.38 : 0.72;
		free *= smoothstep(0.62, 0.88, s2.r) * (1.0 - urban) * step(0.62, c * 0.6 + n * 0.4 + r2 * 0.12);
		if (s2.r < 0.5 && urban < 0.15 && r2 > 0.62) {
			free = (1.0 - smoothstep(0.0, 0.14, near_way)) * (1.0 - urban);
			kind = r < 0.5 ? 0.0 : 1.0; s = 0.44;
			free *= step(0.58, c) * (1.0 - step(0.38, s2.b));
		}
		if (s2.b > 0.25 && s2.b < 0.72 && s2.r < 0.6 && urban < 0.10 && p.x < 500.0 && r2 > 0.35) {
			kind = 6.0; s = 1.35;
			vec3 s1 = path_mask(p);
			free = (1.0 - smoothstep(0.0, 0.16, max(s1.r, s1.g))) * step(0.52, n * 0.5 + c * 0.5);
			reed = 1.0;
			if (p.x > 281.0 && p.y > -128.0 && p.y < 6.0) {
				// Upper pond: these cards keep to the wet margin. Along the south
				// quay Banks.bulrushes() plants modelled clumps in the water. The bank below the sports centre is mown.
				free *= 1.0 - smoothstep(0.12, 0.34, hgt(p) + 17.41);
				free *= 1.0 - step(440.0, p.x) * step(p.y, -100.0);
				free *= 1.0 - step(415.0, p.x) * step(-45.0, p.y);
			}
		}
	} else {
		float z = n * 0.55 + m * 0.45;
		kind = z < 0.40 ? 0.0 : z < 0.46 ? 3.0 : z < 0.52 ? 5.0 : z < 0.58 ? 2.0 : 1.0;
		if (r > 0.72) { kind = floor(r2 * 5.99); if (kind == 4.0) { kind = 7.0; } }
		s = kind == 7.0 || kind == 2.0 ? 0.16 : kind == 3.0 ? 0.24 : 0.25;
		// Suppress wild meadow flowers in manicured city yards & boulevards (leave only rare tiny clover/dandelion specks)
		if (urban > 0.3) {
			kind = r < 0.5 ? 2.0 : 7.0;
			s = 0.12;
			free *= step(0.94, r2) * (1.0 - smoothstep(0.55, 0.9, urban));
		} else {
			free *= step(0.57, c * 0.8 + r2 * 0.2) * mix(1.0, step(0.76, r2), smoothstep(0.4, 0.8, s2.r));
		}
	}
	s *= (0.75 + 0.5 * fract(r * 7.3)) * (woods ? 1.0 : 0.82); s *= outside_mat(p) * room.b * free;
	s*=1.-smoothstep(.043,.726,surface_state.y+.37*season_mix.z);
	return s;
}
vec2 plant_sway(vec2 p, float up) {
	float g = textureLod(noise_tex, p * 0.012 - TIME * vec2(0.035, 0.02), 0.0).r;
	vec2 aw = p - walker.xz; float pd = length(aw);
	return (vec2(0.8, 0.45) * (g - 0.35) * 0.3 + vec2(sin(TIME * 1.7 + p.x * 2.0), cos(TIME * 1.5 + p.y)) * 0.02 + aw / max(pd, 0.05) * 0.25 * (1.0 - smoothstep(0.15, 0.8, pd))) * up;
}
