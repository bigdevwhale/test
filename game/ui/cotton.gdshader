shader_type canvas_item;
render_mode unshaded;

// The coarse fibres stay on the print. A fine grain breaks up the flat
// areas of the brush and paper without disturbing the live scene below.
float paper(vec2 p) {
	return fract(52.982 * fract(dot(p,vec2(.06711056,.00583715))));
}

void fragment() {
	vec2 p=FRAGCOORD.xy;
	float grain=paper(p)-.5;
	float fleck=paper(floor(p*vec2(.135,.517)))-.5;
	float pulp=paper(floor(p*vec2(.031,.265)))-.5;
	float scatter=grain*.13+fleck*.049+pulp*.032;
	COLOR.rgb*=1.+scatter;
}
