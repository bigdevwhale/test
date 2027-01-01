shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;

instance uniform vec4 lamp = vec4(1.,.51,.18,0.);
instance uniform vec2 spread = vec2(0.,1.);

void vertex() {
	// Keep the billboard on the actual terrain. Trunks and the tower railing
	// can occlude it, even while the operator is looking away.
	float span = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1],
			INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX.xy *= span;
}

void fragment() {
	vec2 p = (UV-.5)*2.;
	p = mat2(vec2(cos(spread.x),sin(spread.x)),vec2(-sin(spread.x),cos(spread.x))) * p;
	float r = length(p);
	float edge = 1.-smoothstep(.72,1.,r);
	float cut = max(.018, .75*fwidth(r));
	float bulb = 1.-smoothstep(max(.0,.049-cut),.049+cut,r);
	float veil = .32*exp(-r*4.4)+1.08*exp(-r*13.4);
	float flare = .0;
	for(int i=0;i<3;i++){
		flare += exp(-abs(p.y)*105.)*exp(-abs(p.x)*4.7);
		p = mat2(vec2(.5,.8660254),vec2(-.8660254,.5))*p;
	}
	ALBEDO = ((veil+flare*.55*spread.y)*lamp.rgb+mix(lamp.rgb,vec3(1.),.66)*bulb*3.1)
			* edge * lamp.a;
	ALPHA = 1.;
}
