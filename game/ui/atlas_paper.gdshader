shader_type canvas_item;
render_mode unshaded;
float fibre(vec2 p) {
	return fract(52.982 * fract(dot(p,vec2(.06711056,.00583715))));
}
void fragment(){
	vec2 p=UV*vec2(571.,1080.);
	float grain=fibre(floor(p*1.52))-.5;
	float ink=.037*grain+.008*(fibre(vec2(1.,floor(1.7*p.y)))-.5);
	float stain=smoothstep(.86,1.,abs(UV.x*2.-1.))*.053+smoothstep(.88,1.,abs(UV.y*2.-1.))*.055;
	float spine=.34*exp(-abs(p.x-5.)*.13)+.18*exp(-abs(p.x-12.)*.68);
	float fold=.058*exp(-abs(p.y-663.+grain)*.45)-.054*exp(-abs(p.y-665.+grain)*.45);
	vec3 paper=vec3(.945,.943,.932)*(1.+ink-fold-stain-spine);
	float deckle=smoothstep(0.,2.,p.x-568.+2.*grain);
	COLOR=vec4(paper,1.-deckle);
}
