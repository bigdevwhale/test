shader_type spatial;
// Windows and doors from the 5 x 4 sheet. COLOR.r = a random number of this window, COLOR.g = it can be lit.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable; global uniform float night;
void fragment() {
	vec4 t = texture(tex, UV); ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = 0.5; ALBEDO = t.rgb * 0.92; vec2 c = fract(UV * vec2(5.0, 4.0)); float glass = smoothstep(0.2, 0.26, c.x) * smoothstep(0.8, 0.74, c.x) * smoothstep(0.22, 0.28, c.y) * smoothstep(0.82, 0.76, c.y);
	float dark = 1.0 - smoothstep(0.05, 0.25, dot(t.rgb, vec3(0.33))); ROUGHNESS = mix(0.85, 0.18, glass * dark); SPECULAR = 0.5;
	float on = step(COLOR.r, 0.52 * night) * COLOR.g; EMISSION = (t.rgb * 0.9 + 0.18) * vec3(1.0, 0.62, 0.26) * glass * on * 1.5 * mix(0.6, 1.2, fract(COLOR.r * 37.0));
}
