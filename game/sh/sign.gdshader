shader_type spatial;
global uniform float night;
uniform vec3 tint : source_color;
uniform float power = 2.0;
void fragment() {
	float face = smoothstep(0.37, 0.83, NORMAL.z);
	ALBEDO = tint * (0.8 + 0.2 * face);
	ROUGHNESS = 0.33;
	METALLIC = 0.15;
	EMISSION = tint * ((0.15+power*night)*(0.69+0.31*face));
}
