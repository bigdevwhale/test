shader_type spatial;
render_mode cull_disabled;
#include "seasons.gdshaderinc"
// Uncut grass of the street verges. Tufts sink into the lawn with distance
// and lie under the snow in winter.
uniform vec2 fade=vec2(40.,58.);
varying float height;
void vertex(){
	vec3 root=MODEL_MATRIX[3].xyz;
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	height=clamp(VERTEX.y*2.6,0.,1.);
	float gust=sin(dot(p.xz,vec2(.73,.65))+1.46*TIME)+.372*sin(p.z*3.47+TIME*4.06);
	VERTEX+=transpose(mat3(MODEL_MATRIX))*vec3(gust*.03,0.,gust*.012)*height*height;
	float keep=1.-smoothstep(fade.x,fade.y,distance(root,CAMERA_POSITION_WORLD));
	keep*=1.-max(season_mix.w,smoothstep(.1,.5,surface_state.y));
	VERTEX.y=mix(-.16,VERTEX.y,keep);
}
void fragment(){
	if(!FRONT_FACING)NORMAL=-NORMAL;
	vec3 up=(VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz;
	NORMAL=normalize(NORMAL*.4+up*.85);
	vec3 c=pow(clamp(COLOR.rgb,vec3(0.),vec3(1.)),vec3(2.2))*mix(.42,1.12,height);
	ALBEDO=season_grass(c,.45);
	ROUGHNESS=mix(.86,.5,surface_state.x);
	SPECULAR=.18;
	BACKLIGHT=c*.4;
	AO=.4+.6*height;
}
