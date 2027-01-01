shader_type canvas_item;
render_mode unshaded;

// Printed cyan in the shade, a transparent amber emulsion over the lake.
// Hold the ink behind the menu at the same width on wider monitors.
uniform float aspect=1.777778;
uniform float title=1.;
uniform float darken=1.;

float fibre(vec2 p) {
	return fract(52.982 * fract(dot(p,vec2(.06711056,.00583715))));
}

float pulp(vec2 p) {
	vec2 cell=floor(p);
	vec2 d=fract(p);
	d=d*d*(3.-2.*d);
	return mix(mix(fibre(cell),fibre(cell+vec2(1.,0.)),d.x),
		mix(fibre(cell+vec2(0.,1.)),fibre(cell+vec2(1.,1.)),d.x),d.y);
}

void fragment() {
	vec2 p=UV-.5;
	float edge=smoothstep(.087,.515,dot(p,p));
	float left=UV.x*max(1.,aspect*.5625);
	float rough=fibre(FRAGCOORD.xy)-.5;
	float mottle=pulp(FRAGCOORD.xy*.165)-.5;
	float printed=pulp(FRAGCOORD.xy*vec2(.027,.073))-.5;
	float haze=.35*(.65+UV.y*.5)*(.022*rough+.018*mottle+.013*printed);
	float book=1.-smoothstep(.115,.576,left+.045*UV.y+haze);
	float header=1.-smoothstep(.20,.737,left+UV.y*.23);
	float top=1.-smoothstep(.0,.49,UV.y);
	float footer=smoothstep(.57,1.08,UV.y);
	float corners=.6*edge+.37*footer+.1*top;
	float dim=.06+.69*book+.42*corners+.37*header;
	dim=mix(.17+.62*book+.53*corners+.06*header,dim,title);
	vec3 oil=mix(vec3(0.040,0.043,0.047),vec3(0.093,0.100,0.110),top);
	float sky=smoothstep(.28,.92,UV.x)*top*title;
	vec3 tint=mix(oil,vec3(.34,.19,.12),sky);
	tint+=haze*1.6;
	COLOR*=vec4(tint,clamp((dim+haze)*darken,.0,.979));
}