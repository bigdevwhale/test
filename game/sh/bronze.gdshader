shader_type spatial;

global uniform float night;
uniform sampler2D relief : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 panel_uv = vec2(0.0, 1.0);
uniform vec2 texel;

float luminance_at(vec2 p) {
	return dot(texture(relief, p).rgb, vec3(0.48, 0.42, 0.10));
}
void fragment() {
	vec2 p = vec2(UV.x, panel_uv.x + UV.y * panel_uv.y);
	vec3 patina = texture(relief, p).rgb;
	vec2 d = texel * 1.5;
	vec2 grad = vec2(luminance_at(p - vec2(d.x, 0.0)) - luminance_at(p + vec2(d.x, 0.0)),
		luminance_at(p + vec2(0.0, d.y)) - luminance_at(p - vec2(0.0, d.y)));
	float relief_height = dot(patina, vec3(0.46, 0.44, 0.1));
	NORMAL_MAP = vec3(clamp(0.5 + grad * 0.82, 0.18, 0.82), 1.0);
	ALBEDO = patina * vec3(0.94, 0.84, 0.75);
	METALLIC = 0.63;
	ROUGHNESS = mix(0.66, 0.34, smoothstep(0.02, 0.45, relief_height));
	AO = smoothstep(0.0, 0.12, relief_height) * 0.52 + 0.48;
	// Two warm downlights per span, grazing the bronze from beneath the rim.
	float x = fract(UV.x * 2.0) - 0.5;
	float cone = exp(-x * x / (0.008 + 0.13 * UV.y * UV.y)) * exp(-UV.y * 2.8);
	EMISSION = patina * vec3(1.0, 0.52, 0.17) * night * (0.4 + 8.0 * cone);
}
