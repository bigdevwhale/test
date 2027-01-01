shader_type spatial;
render_mode cull_disabled, unshaded, blend_mix, depth_draw_never, shadows_disabled;
uniform vec2 size;
varying vec2 point;

void vertex() {
	point=VERTEX.xz;
}

void fragment() {
	vec2 edge=abs(point)-size*.5+.047;
	float d=min(max(edge.x,edge.y),.0)+length(max(edge,vec2(.0)))-.047;
	float contact=1.-smoothstep(-.012,.052,d);
	float diffuse=1.-smoothstep(-.063,.17,d);
	ALBEDO=vec3(.0019,.0017,.0015);
	ALPHA=.419*contact+.303*diffuse;
}
