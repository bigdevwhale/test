shader_type spatial;
// Interior display cases have their own lighting, with the reflection
// on a second plane at the street face.
uniform sampler2D rooms : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
#include "ground.gdshaderinc"
global uniform float night;
#include "neighbourhood.gdshaderinc"
void fragment() {
	float id=floor(COLOR.r*9.);
	vec2 tile=vec2(mod(id,3.),floor(id/3.));
	vec2 ray = vec2(dot(VIEW,TANGENT),dot(VIEW,BINORMAL));
	vec2 point=clamp(.5+(UV-.5)*.81-ray*.103/max(.48,dot(VIEW,NORMAL)),.025,.975);
	vec3 room=texture(rooms,(tile+point)/3.).rgb;
	vec3 r=(INV_VIEW_MATRIX * vec4(reflect(-VIEW,NORMAL),0.)).xyz;
	vec3 wp=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	float edge=clamp(1.-dot(VIEW,NORMAL),0.,1.);
	float trim=.64+.36*smoothstep(.005,.08,min(min(UV.x,1.-UV.x),min(UV.y,1.-UV.y)));
	vec3 glass=neighbourhood(wp,r,length(VERTEX),min(.182,length(fwidth(UV))*.428));
	ALBEDO=room*.131*trim;
	ROUGHNESS=.184;
	SPECULAR=.325;
	METALLIC=.0;
	RADIANCE=vec4(.0,.0,.0,.98);
	float lamp=.274+COLOR.g*.155+night*(.23+COLOR.g*.394);
	EMISSION=room*trim*lamp+glass*trim*(.088+.528*pow(edge,4.2));
}
