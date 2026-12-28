shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform float lamps;
global uniform vec4 surface_state;
varying float up;
void vertex(){
	up=(MODEL_NORMAL_MATRIX*NORMAL).y;
}
void fragment(){
	vec3 paint=pow(COLOR.rgb,vec3(2.2));
	float metal=UV.y;
	// Predominantly matte painted plywood with bare metal on the rims,
	// gilded faces of the folding stars and glass ornaments.
	float flakes=smoothstep(.64,.99,up)*surface_state.y;
	float snow=flakes*(1.-metal*.92)*(1.-smoothstep(.0,.28,UV.x));
	if(!FRONT_FACING) NORMAL=-NORMAL;
	ALBEDO=mix(paint,vec3(.69,.743,.806),snow*.48);
	METALLIC=.37*metal;
	ROUGHNESS=mix(.812,.288,metal);
	SPECULAR=.207+.261*metal;
	EMISSION=paint*UV.x*lamps;
}
