shader_type spatial;
render_mode cull_disabled;
#include "ground.gdshaderinc"
// Solid flowers, ferns, grasses and reeds for the first metres around the walker.
// One mesh serves every kind: nature/bouquet.gd stores the parts, the kind that
// grows at this spot gives them shape and colour.
#include "plant_place.gdshaderinc"
varying vec3 tone;
varying float up;
varying float along;
varying float side;
varying flat float comb;
varying flat float felt;

vec3 petal_colour(float kind, float dice) {
	if (kind == 0.0) return vec3(.80, .79, .73);
	if (kind == 1.0) return mix(vec3(.17, .16, .60), vec3(.27, .20, .62), dice);
	if (kind == 2.0) return mix(vec3(.50, .12, .27), vec3(.60, .25, .38), dice);
	if (kind == 3.0) return vec3(.74, .72, .64);
	if (kind == 4.0) return vec3(.10, .15, .62);
	if (kind == 5.0) return vec3(.84, .60, .015);
	if (kind == 6.0) return mix(vec3(.56, .10, .20), vec3(.66, .30, .42), dice);
	return vec3(.86, .56, .01);
}

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec2 p = o.xz;
	vec2 cam = MAIN_CAM_INV_VIEW_MATRIX[3].xz;
	float d = distance(p, cam);
	float dice = INSTANCE_CUSTOM.x, dice2 = INSTANCE_CUSTOM.y;
	// The rim matches the hole of the cards.
	float reach = 1. - smoothstep(span * .31, span * .374, d + span * .045 * (dice2 - .5));
	reach *= smoothstep(.25, .75, d);
	float kind = 0., reed = 0., s = 0.;
	if (reach > .02 && surface_state.y < .72) s = plant_size(p, dice, dice2, kind, reed);
	s *= smoothstep(0., .35, reach);
	float part = floor(COLOR.g * 8. + .5);
	float leaf_seed = COLOR.b;
	comb = 0.; felt = 0.;
	if (woods && kind == 4.0) s = 0.;
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	up = clamp(v.y, 0., 1.);
	side = UV.x;
	along = UV.y;
	vec3 green = mix(vec3(.052, .095, .020), vec3(.105, .138, .030), leaf_seed);
	tone = green;
	if (!woods) {
		if (part >= 2.) {
			// CUSTOM0: centre of the head and the turn of the petal around it.
			vec3 centre = CUSTOM0.xyz;
			float turn = CUSTOM0.w;
			float ring = leaf_seed;
			float len = .13, wide = .034, lift = .10, sag = .05, inner = .035;
			if (kind == 1.0) { len = .15; wide = .062; lift = -1.12; sag = -.055; inner = .012; }
			if (kind == 2.0) { len = .085; wide = .020; lift = mix(-.35, 1.45, ring); sag = 0.; inner = .02; }
			if (kind == 3.0) { len = mix(.05, .20, ring); wide = .042; lift = .10; sag = .02; inner = len - .055; }
			if (kind == 4.0) { len = .12; wide = .030; lift = mix(.35, 1.15, ring); sag = .03; inner = .02; }
			if (kind == 5.0) { len = .085; wide = .046; lift = .48; sag = -.03; inner = .01; }
			if (kind == 6.0) { len = .14; wide = .070; lift = .42; sag = .04; inner = .01; }
			if (kind == 7.0) { len = mix(.07, .115, ring); wide = .017; lift = mix(1.25, .12, ring); sag = .03; inner = .01; }
			vec3 out_ = vec3(cos(turn), 0., sin(turn));
			vec3 across = vec3(-out_.z, 0., out_.x);
			// Heads nod a little to one side, not all of them at the sky.
			vec3 axis = normalize(vec3(centre.x * 1.6, 1., centre.z * 1.6 + .28));
			vec3 ex = normalize(cross(vec3(0., 0., 1.), axis));
			vec3 ez = cross(ex, axis);
			mat3 tilt = mat3(ex, axis, ez);
			if (part == 2.) {
				float u = UV.y;
				vec3 dir = out_ * cos(lift) + vec3(0., sin(lift), 0.);
				vec3 q = dir * mix(inner, len, u) - vec3(0., sag * u * u, 0.);
				// Petals are troughs, their middle lies lower than the edges.
				q += across * UV.x * wide * (.45 + .55 * sin(PI * clamp(u * .72 + .2, 0., 1.)));
				q.y += abs(UV.x) * wide * .22;
				v = centre + tilt * q;
				n = tilt * normalize(vec3(0., cos(lift), 0.) - out_ * sin(lift) + across * UV.x * .45 + out_ * u * .3);
				if (n.y < 0. && kind != 1.0) n = -n;
				tone = petal_colour(kind, dice) * (.72 + .28 * u) * (.88 + .24 * fract(turn * 3.7));
				if (kind == 4.0) tone *= mix(.55, 1.15, u);
			} else {
				float big = kind == 0.0 ? 1. : kind == 7.0 ? .55 : kind == 5.0 ? .45 : kind == 6.0 ? .5 : .30;
				v = centre + tilt * ((VERTEX - centre) * big);
				tone = kind == 1.0 ? green : kind == 4.0 ? vec3(.05, .04, .22) : kind == 2.0 ? vec3(.32, .10, .19) : vec3(.72, .42, .012);
			}
		} else {
			tone *= .85 + .45 * up;
			if (part == 1.) tone *= kind == 7.0 ? 1.15 : 1.;
		}
		tone = mix(tone, tone * vec3(1.43, .676, .364), season_mix.z * .8);
	} else {
		float fern = step(1.5, kind) * step(kind, 2.5);
		float tall = reed;
		if (part == 1.) {
			// A blade of grass, a leaf of cattail or a frond, bent by its own weight.
			float u = UV.y;
			vec3 root = CUSTOM0.xyz;
			float turn = CUSTOM0.w;
			vec3 out_ = vec3(cos(turn), 0., sin(turn));
			vec3 across = vec3(-out_.z, 0., out_.x);
			float high = mix(.62, 1.05, leaf_seed);
			float lean = mix(.20, .62, fract(leaf_seed * 7.13));
			float wide = .011;
			if (fern > .5) { high = mix(.42, .74, leaf_seed); lean = mix(.55, .88, fract(leaf_seed * 7.13)); wide = .115; }
			if (tall > .5) { high = mix(.80, 1.12, leaf_seed); lean = mix(.05, .24, fract(leaf_seed * 7.13)); wide = .0085; }
			float drop = fern > .5 ? .55 : tall > .5 ? .10 : .34;
			v = root + out_ * lean * pow(u, 1.5) + vec3(0., high * (u - drop * u * u * u), 0.);
			float taper = fern > .5 ? sin(PI * pow(u, .62) * .96 + .06) : 1. - .95 * pow(u, 2.4);
			v += across * UV.x * wide * taper;
			v.y += abs(UV.x) * wide * taper * (fern > .5 ? .30 : .65);
			vec3 tang = normalize(out_ * lean * 1.5 * sqrt(u + .01) + vec3(0., high * (1. - 3. * drop * u * u), 0.));
			n = normalize(cross(across, tang) + across * UV.x * -.75);
			if (n.y < 0.) n = -n;
			comb = fern;
			tone = mix(green, green * vec3(1.35, 1.12, .8), u) * (1. + .30 * fern);
			if (tall > .5) tone = mix(vec3(.060, .098, .026), vec3(.125, .150, .045), leaf_seed) * mix(1., 1.25, u);
			float dry = smoothstep(.72, 1., u) * (1. - fern) * .55 + step(.86, leaf_seed) * .6 * (1. - fern * .8);
			tone = mix(tone, vec3(.29, .22, .11), dry);
			tone *= mix(.34, 1., smoothstep(0., .5, v.y));
		} else {
			// Brown heads of the cattail. Other plants have none.
			if (tall < .5) v = vec3(0., -40., 0.);
			felt = step(2.5, part);
			tone = felt > .5 ? vec3(.085, .042, .020) : vec3(.15, .16, .055);
		}
		tone = mix(tone, tone * vec3(1.43, .72, .40), season_mix.z * .8);
		up = clamp(v.y * 1.3, 0., 1.);
	}
	if (s < .05) {
		VERTEX = vec3(0., -900., 0.);
	} else {
		mat3 turn_ = mat3(MODEL_MATRIX);
		vec3 w = turn_ * v * s;
		w.xz += plant_sway(p, clamp(v.y, 0., 1.1) * clamp(v.y, 0., 1.1));
		w += vec3(p.x, hgt(p) - .02, p.y);
		VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.)).xyz;
		NORMAL = normalize(n + vec3(0., .25, 0.));
	}
}

void fragment() {
	if (comb > .5) {
		// Leaflets of the frond, narrowing to their ends.
		float rows = 13.;
		float slope = along * rows - abs(side) * .9;
		float cell = abs(fract(slope) - .5) * 2.;
		float px = fwidth(slope);
		float rib = 1. - smoothstep(.04, .07, abs(side));
		float gap = mix(.92 - .55 * abs(side), .84, smoothstep(.35, 1., px));
		if (cell > gap && rib < .5) discard;
	}
	if (!FRONT_FACING) NORMAL = -NORMAL;
	NORMAL = normalize(NORMAL + VIEW_MATRIX[1].xyz * .75 * (1. - felt));
	float vein = 1. - smoothstep(.02, .20, abs(side));
	ALBEDO = tone * (1. - .16 * vein) * (1. - .18 * surface_state.x);
	ROUGHNESS = mix(.80, .95, felt) - .25 * surface_state.x * (1. - felt);
	SPECULAR = .14 * (1. - .7 * felt);
	RADIANCE = vec4(0., 0., 0., .94);
	BACKLIGHT = tone * .75 * (1. - felt) * (.35 + .65 * up);
	AO = .45 + .55 * up;
	AO_LIGHT_AFFECT = .4;
}
