// Shared by the player's hinged panel and parked or moving cars.
float fleck(vec2 cell) {
	vec3 v = fract(cell.xyx*vec3(.10319,.1031,.09739));
	v += dot(v,v.zxy+33.33);
	return fract((v.x+v.z)*v.y);
}

float broken_edge(vec2 p) {
	vec2 q = floor(p);
	vec2 w = smoothstep(vec2(.0),vec2(1.),fract(p));
	return mix(mix(fleck(q),fleck(q+vec2(1.,.0)),w.x),
			   mix(fleck(q+vec2(.0,1.)),fleck(q+vec2(1.)),w.x),w.y);
}

vec4 paint_scratch(vec2 p,float seed,float force,vec4 donor,out vec2 finish) {
	p.y += p.x*(.293*sin(seed))+.034*sin(4.7*p.x+seed);
	float broad = 1.-smoothstep(.48,1.,length(p));
	float coarse = broken_edge(vec2(p.x*8.+seed,p.y*27.+p.x*3.1));
	float aa = max(.037,fwidth(p.y));
	float resolve = 1.-smoothstep(.08,.31,aa);
	float grain = broken_edge(vec2(p.x*107.,p.y*96.)+seed);
	float flake = mix(.52,.63*grain+.37*coarse,resolve);
	float scratch = .0;
	float primer = .0;
	float dye = .0;
	for(int i=0;i<6;i++){
		float row = float(i)-2.5;
		float key = seed+row*2.77;
		float line = p.y-row*.2-.079*sin(key+p.x*1.7)-row*p.x*.054+.047*(flake-.5);
		float span = 1.-smoothstep(.24,.87,abs(p.x+.31*sin(key)));
		float y = abs(line);
		float core = 1.-smoothstep(.0,.037+.021*sin(key)+aa,y);
		scratch = max(scratch,core*span*clamp(.15/aa,.0,1.));
		primer = max(primer,(1.-smoothstep(.025,.153+aa,abs(line+.055)))*span);
		float smear = 1.-smoothstep(.003,.101+aa,abs(line-.078));
		dye = max(dye,smear*span*(.71+.29*sin(key)));
	}
	// Contact paint is already linear. A thin dragged edge deposits colour,
	// while the deepest point shows chipped primer and bare metal.
	float paint = smoothstep(.229,.583,flake);
	float worn = mix(.31,.91,force);
	float transfer = donor.a*smoothstep(.04,.62,dye*paint);
	vec3 substrate = mix(vec3(.046,.047,.045),vec3(.485,.493,.472),scratch*(.63+.37*flake));
	finish = vec2(scratch*.58*(1.-transfer),.47+.356*flake);
	float alpha = worn*broad*paint*min(1.,.15+.52*primer+.55*scratch+.72*transfer);
	return vec4(mix(substrate,donor.rgb,transfer),alpha);
}
