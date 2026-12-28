float scene_depth(vec2 uv, mat4 inv_proj) {
	float z = textureLod(depth_tex, uv, 0.0).r;
	return 1.0 / (inv_proj[2].w * z + inv_proj[3].w);
}

// Trace from the water towards the opposite bank, then bisect the first
// depth crossing. Fade to the sky at the edge of the screen and on misses.
vec4 reflected_scene(vec3 start, vec3 ray, mat4 proj, mat4 inv_proj) {
	float step_len = max(0.13, -start.z * 0.022);
	float distance_ = 0.08;
	float before = 0.0;
	vec2 uv = vec2(0.0);
	for (int i = 0; i < 27; i++) {
		vec3 sample_p = start + ray * distance_;
		vec4 clip = proj * vec4(sample_p, 1.0);
		if (clip.w < .061) { break; }
		uv = clip.xy / clip.w * 0.5 + 0.5;
		if (any(lessThan(uv, vec2(0.0))) || any(greaterThan(uv, vec2(1.0)))) { break; }
		float delta = -sample_p.z - scene_depth(uv, inv_proj);
		if (delta >= 0.0 && delta < step_len + 0.35) {
			float after = distance_;
			for (int j = 0; j < 5; j++) {
				float mid = (before + after) * 0.5;
				sample_p = start + ray * mid;
				clip = proj * vec4(sample_p, 1.0);
				uv = clip.xy / clip.w * 0.5 + 0.5;
				delta = -sample_p.z - scene_depth(uv, inv_proj);
				if (delta > 0.0) { after = mid; }
				else { before = mid; }
			}
			vec2 edge = smoothstep(vec2(0.0), vec2(0.045), min(uv, 1.0 - uv));
			float weight = edge.x * edge.y * (1.0 - smoothstep(0.45, 2.3 + step_len * 0.09, abs(delta)));
			return vec4(textureLod(screen_tex, uv, 0.86).rgb, weight);
		}
		before = distance_;
		distance_ += step_len;
		step_len *= 1.30;
		if (distance_ > 560.0) { break; }
	}
	return vec4(0.0);
}
