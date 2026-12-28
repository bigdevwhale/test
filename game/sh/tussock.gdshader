shader_type spatial;
render_mode cull_disabled;
#include "seasons.gdshaderinc"
varying float height;
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	height=clamp(VERTEX.y*1.41+.146,0.,1.);
	float gust=sin(dot(p.xz,vec2(.73,.65))+1.46*TIME)+.372*sin(p.z*3.47+TIME*4.06);
	vec3 lean=vec3(gust*.073,0.,gust*.023)*height*height;
	VERTEX+=transpose(mat3(MODEL_MATRIX))*lean;
}
void fragment(){
	if (!FRONT_FACING) NORMAL=-NORMAL;
	vec3 up=(VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz;
	NORMAL=normalize(NORMAL*.54+up*.742);
	vec3 dry=pow(clamp(COLOR.rgb,vec3(.0),vec3(1.)),vec3(2.2));
	vec3 c=mix(vec3(.029,.049,.008),dry,smoothstep(.02,.91,height));
	c=mix(c,vec3(.29,.181,.076)*(.713+.431*height),season_mix.w);
	c=mix(c,vec3(.716,.764,.811),smoothstep(.831,.971,height)*surface_state.y);
	ALBEDO=c*(.83+.28*abs(UV.x-.5));
	ROUGHNESS=.813;
	SPECULAR=.164;
	BACKLIGHT=c*.38;
	AO=.42+.58*height;
}
