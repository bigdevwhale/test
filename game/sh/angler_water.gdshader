shader_type spatial;
render_mode cull_disabled, depth_draw_never;
instance uniform float spread = .0;
instance uniform float strength = .0;
instance uniform float ice = .0;

void fragment() {
	vec2 p = (UV-.5)*1.8;
	float d = length(p);
	float edge = max(.004,fwidth(d));
	float angle = atan(p.y,p.x+.00001);
	float rough = .004*sin(angle*13.)+.006*cos(angle*8.)+.002*sin(angle*41.);
	float gap = d+rough-.236;
	float pool = ice*(1.-smoothstep(-edge,edge,gap));
	float rim = ice*(1.-smoothstep(.01,.042+edge,abs(gap)));
	float trail = d - mix(.061,.754,spread)*mix(1.,.276,ice);
	float crest = sin(trail*52.);
	float front = (1.-smoothstep(.018,.051+edge,abs(trail))) +
		.59*(1.-smoothstep(.011,.046+edge,abs(trail+.126)));
	float wave = strength*front*(1.-smoothstep(.024,.121,edge));
	vec3 high = vec3(.70,.837,.827);
	vec3 colour = mix(vec3(.021,.055,.059),high,.5+.48*crest);
	colour = mix(colour,vec3(.013,.079,.095)+colour*wave*.43,pool);
	ALBEDO = mix(colour,vec3(.63,.744,.836),rim);
	ALPHA = clamp(pool*.945+rim*.75+wave*.58,.0,.978);
	ROUGHNESS = mix(.103,.57,rim);
	SPECULAR = .54;
}
