shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "ground.gdshaderinc"
// Modelled bulrushes at the edge of the ponds. Felt heads have dark colours.
varying float height;
varying float seed;
void vertex(){
	vec3 o=MODEL_MATRIX[3].xyz;
	height=VERTEX.y;
	seed=weather_seed(floor(o.xz*7.));
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float bend=height*height*.021*(.35+1.9*surface_state.w);
	float gust=textureLod(noise_tex,o.xz*.012-TIME*vec2(.035,.02),0.).r;
	p.xz+=vec2(.87,.41)*bend*(gust*1.6-.3+.34*sin(TIME*1.9+dot(p.xz,vec2(2.1,1.7))));
	VERTEX=(inverse(MODEL_MATRIX)*vec4(p,1.)).xyz;
}
void fragment(){
	vec3 c=pow(COLOR.rgb,vec3(2.2));
	float felt=1.-smoothstep(.0,.05,c.g-c.b*1.6);
	felt*=step(c.g,c.r*.72);
	// Dry tips, and whole blades turning to straw through the autumn.
	float dry=smoothstep(.72,1.,1.-UV.y)*.45+.18*seed;
	dry=mix(dry,1.,max(season_mix.z*(.55+.4*seed),season_mix.w));
	vec3 straw=vec3(.33,.245,.125)*(.8+.4*seed);
	c=mix(mix(c,straw,clamp(dry,0.,1.)),c,felt);
	c*=mix(.42,1.,smoothstep(.0,.75,height));
	c*=1.-.2*surface_state.x;
	if(!FRONT_FACING)NORMAL=-NORMAL;
	// Every blade is a shallow trough: one half faces the light, the other is darker.
	vec3 across=dFdx(VERTEX)*dFdx(UV.x)+dFdy(VERTEX)*dFdy(UV.x);
	across*=inversesqrt(max(dot(across,across),1e-20));
	NORMAL=normalize(NORMAL+VIEW_MATRIX[1].xyz*.34*(1.-felt)+across*(UV.x-.5)*1.25*(1.-felt));
	c*=1.-.24*(1.-smoothstep(.03,.17,abs(UV.x-.5)))*(1.-felt);
	ALBEDO=mix(c,vec3(.7,.74,.79),.35*frost_on(.5,seed)*(1.-felt));
	BACKLIGHT=c*1.05*(1.-felt);
	ROUGHNESS=.86;
	SPECULAR=.12;
}
