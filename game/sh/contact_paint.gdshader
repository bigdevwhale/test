shader_type spatial;
render_mode cull_back, depth_draw_never, blend_mix;

// These triangles come from the painted part of the player's shell. The
// underlying grille, number plate, trim, lamps and windows still occlude it.
void vertex() {
	vec4 p = MODELVIEW_MATRIX*vec4(VERTEX,1.);
	p.xyz -= normalize(p.xyz)*.0011;
	POSITION = PROJECTION_MATRIX*p;
}

#include "car_scratch.gdshaderinc"

void fragment() {
	vec2 finish;
	vec4 mark = paint_scratch(UV,UV2.x,UV2.y,COLOR,finish);
	ALBEDO = mark.rgb;
	METALLIC = finish.x;
	ROUGHNESS = finish.y;
	SPECULAR = .217;
	ALPHA = mark.a;
}
