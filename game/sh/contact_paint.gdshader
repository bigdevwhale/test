shader_type spatial;
render_mode cull_back, depth_draw_never, blend_mix;

// These triangles come from the painted part of the player's shell. The
// underlying grille, number plate, trim, lamps and windows still occlude it.
void vertex() {
	vec4 p = MODELVIEW_MATRIX*vec4(VERTEX,1.);
	p.xyz -= normalize(p.xyz)*.0011;
	POSITION = PROJECTION_MATRIX*p;
}

float fleck(vec2 cell) {
	vec3 v = fract(cell.xyx*vec3(.10319,.1031,.09739));
	v += dot(v,v.zxy+33.33);
	return fract((v.x+v.z)*v.y);
}

void fragment() {
	float seed = UV2.x;
	float force = UV2.y;
	vec2 p = UV;
	p.y += p.x*(.281*sin(seed))+.053*sin(5.*p.x+seed);
	float broad = 1.-smoothstep(.37,1.,length(p));
	float coarse = fleck(floor(vec2(p.x*7.+seed,p.y*15.)));
	float aa = max(.037,fwidth(p.y));
	float scratch = .0;
	float primer = .0;
	for(int i=0;i<5;i++){
		float row = float(i)-2.;
		float key = seed+row*2.12;
		float line = p.y-row*.217-.048*sin(key+p.x*2.7)-row*p.x*.041;
		float span = 1.-smoothstep(.48,.97,abs(p.x+.221*sin(key)));
		float y = abs(line);
		float core = 1.-smoothstep(.0,.05+aa,y);
		scratch = max(scratch,core*span*clamp(.15/aa,.0,1.));
		primer = max(primer,(1.-smoothstep(.024,.131+aa,abs(line+.075)))*span);
	}
	float grain = fleck(floor(vec2(p.x*46.,p.y*37.)+seed));
	float resolve = 1.-smoothstep(.08,.31,aa);
	float flake = mix(.48,.6*grain+.4*coarse,resolve);
	float paint = smoothstep(.11,.38,flake);
	float worn = mix(.31,.82,force);
	ALBEDO = mix(vec3(.021,.039,.051),vec3(.437,.439,.406),scratch*(.52+.48*flake));
	METALLIC = scratch*.49;
	ROUGHNESS = .47+.356*flake;
	SPECULAR = .217;
	ALPHA = worn*broad*paint*(.3+.38*primer+.6*scratch);
}
