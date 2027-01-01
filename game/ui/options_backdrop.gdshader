shader_type canvas_item;
render_mode unshaded;

// Keep the city at its true exposure beyond the open page.
uniform float page = .344;

void fragment() {
	float y = UV.y;
	float u = UV.x / page;
	float edge = smoothstep(.72, 1.68, u + .08 * (y - .45));
	float fade = (1. - edge) * (.948 - .105 * y + .068 * smoothstep(.46, .96, y));
	float grain = fract(52.982 * fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))));
	vec3 dye = mix(vec3(.118,.128,.140),vec3(.055,.061,.068),smoothstep(.0,.94,y));
	COLOR *= vec4(dye+.012*(grain-.5),fade);
}
