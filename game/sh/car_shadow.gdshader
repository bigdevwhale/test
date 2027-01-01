shader_type spatial;
render_mode cull_disabled,unshaded,blend_mix,depth_draw_never,shadows_disabled;
#include "ground.gdshaderinc"
uniform vec2 half_size;
uniform float axles;
uniform float centre=.0;
// Same slots and types as the wheel pass in car.gdshader.
instance uniform float tyre_track : instance_index(5) = .768;
instance uniform vec4 tyre_x : instance_index(0) = vec4(0.);
instance uniform vec4 tyre_y : instance_index(1) = vec4(0.);
instance uniform vec4 tyre_origin : instance_index(2) = vec4(0.);
instance uniform vec4 tyre_stroke : instance_index(3) = vec4(0.);
varying vec2 local;
void vertex(){
	local=VERTEX.xz;
	bool independent=tyre_origin.w>.5;
	if(independent){
		// Follow the road frame and each suspension corner, particularly
		// on a raised crossing where hgt() alone projects through the deck.
		vec2 t=clamp(.5+.5*local/vec2(tyre_track,axles),vec2(0.),vec2(1.));
		vec2 stroke=mix(tyre_stroke.wy,tyre_stroke.zx,t.x);
		VERTEX.y=mix(stroke.x,stroke.y,t.y);
		mat3 road=mat3(tyre_x.xyz,tyre_y.xyz,cross(tyre_x.xyz,tyre_y.xyz));
		VERTEX=tyre_origin.xyz+road*VERTEX;
	}
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float ground=hgt(p.xz);
	p.y=independent?max(ground,p.y)+.013:ground+.039;
	VERTEX=(inverse(MODEL_MATRIX)*vec4(p,1.)).xyz;
}
void fragment(){
	vec2 q=abs(local);
	vec2 edge=q-half_size+vec2(.192,.33);
	float core=1.-smoothstep(.006,.639,length(max(edge,vec2(0.))));
	float track=tyre_origin.w>.5?tyre_track:half_size.x-.081;
	float tire=length((abs(local-vec2(0.,centre))-vec2(track,axles))*vec2(1.11,1.));
	float contact=1.-smoothstep(.043,.312,tire);
	ALBEDO=vec3(.0014,.0015,.0017);
	ALPHA=max(contact*(tyre_origin.w>.5?.91:.80),core*.53);
}
