shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, skip_vertex_transform, depth_draw_never, shadows_disabled, fog_disabled;
uniform float lamps;
varying float power;
varying float seed;
void vertex(){
	// Quads face the eye. Each point keeps a tiny luminous core at a
	// distance, with its projected energy lowered to prevent flashing.
	vec3 p=(MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	float range=length(p);
	float radius=UV2.x;
	float width=max(radius,range*.00355);
	float falloff=1.-smoothstep(80.,315.,range);
	power=lamps*UV2.y*falloff*min(1.,radius/width);
	seed=dot(VERTEX,vec3(.743,1.076,2.351));
	VERTEX=p+vec3(UV*width,radius*.14);
}
void fragment(){
	float r2=dot(UV,UV);
	float s=COLOR.a*COLOR.a;
	float flash=.955+.045*sin(TIME*1.436+seed);
	float dot_size=exp(-r2*(1.15/s));
	float haze=(.276*exp(-r2*16.)+.073*exp(-r2*4.))*max(0.,1.-r2);
	vec3 fire=pow(COLOR.rgb,vec3(2.08));
	ALBEDO=fire*power*flash*(dot_size*3.94+haze);
	ALPHA=1.;
}
