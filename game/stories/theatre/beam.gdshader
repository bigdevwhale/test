shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
uniform sampler2D frame_tex : source_color, filter_linear, repeat_disable;
uniform vec3 lens;
uniform vec3 target;
uniform float running;
uniform float clock;
varying vec3 eye;
varying vec3 point;

void vertex() {
	eye=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
	point=VERTEX;
}

void fragment() {
	// Integrate a short scattering path through the widening pyramid.
	// Keep the coarse variation in the image so bright frames and cuts
	// change the shaft of light without reading textures back on the CPU.
	vec3 dir=normalize(point-eye);
	float rays=0.;
	vec3 colour=vec3(0.);
	for(int i=0;i<14;i++){
		vec3 p=point+dir*(float(i)+.33)*.267;
		float t=(p.z-lens.z)/(target.z-lens.z);
		vec2 uv=(p.xy-mix(lens,target,t).xy)/(.022+vec2(3.04,1.71)*max(.0,t));
		float edge=max(abs(uv.x),abs(uv.y));
		float weight=(1.-smoothstep(.93,1.,edge))*(1.-smoothstep(.77,1.,t))*smoothstep(-.01,.018,t);
		weight*=1./(.066+5.4*t*t);
		vec3 sample_col=textureLod(frame_tex,clamp(.5+uv*vec2(.5,-.5),vec2(.002),vec2(.998)),0.).rgb;
		rays+=weight;
		colour+=sample_col*weight;
	}
	float grain=fract(52.982*fract(dot(FRAGCOORD.xy+fract(clock)*3.,vec2(.06711,.005837))));
	vec3 haze=vec3(.79,.81,.94)*.00153*rays+colour*.0041;
	ALBEDO=haze*(.938+.105*grain);
	ALPHA=running*smoothstep(-.47,1.66,eye.z-lens.z);
}
