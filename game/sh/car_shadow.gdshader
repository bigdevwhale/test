shader_type spatial;
render_mode cull_disabled,unshaded,blend_mix,depth_draw_never,shadows_disabled;
#include "ground.gdshaderinc"
uniform vec2 half_size;
uniform float axles;
uniform float centre=.0;
varying vec2 local;
void vertex(){
	local=VERTEX.xz;
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	p.y=hgt(p.xz)+.039;
	VERTEX=(inverse(MODEL_MATRIX)*vec4(p,1.)).xyz;
}
void fragment(){
	vec2 q=abs(local);
	vec2 edge=q-half_size+vec2(.192,.33);
	float core=1.-smoothstep(.006,.639,length(max(edge,vec2(0.))));
	float tire=length((abs(local-vec2(0.,centre))-vec2(half_size.x-.081,axles))*vec2(1.11,1.));
	float contact=1.-smoothstep(.043,.312,tire);
	ALBEDO=vec3(.0014,.0015,.0017);
	ALPHA=max(contact*.80,core*.53);
}
