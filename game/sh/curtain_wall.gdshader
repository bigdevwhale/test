shader_type spatial;
// Insulated glazing in classrooms, shops and office blocks. The curved
// reflections are continuous across adjacent panes of a single opening.
#include "ground.gdshaderinc"
global uniform float night;
#include "neighbourhood.gdshaderinc"
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
void fragment() {
	vec3 v = normalize(VIEW);
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-v, NORMAL),0.)).xyz;
	float glancing = 1.-max(0.,dot(NORMAL,v));
	float interior_id = floor(COLOR.g*8.98);
	vec2 sheet = vec2(mod(interior_id,3.),floor(interior_id/3.));
	vec2 ray = vec2(dot(v,TANGENT), dot(v,BINORMAL));
	vec2 q = clamp(UV-.086*ray/max(.36,dot(v,NORMAL)),.01,.99);
	vec3 room=texture(atlas,(sheet+.042+.916*q)/3.).rgb;
	float slat = .6+.4*smoothstep(.04,.19,fract(q.y*32.));
	slat=mix(slat,.876,smoothstep(.12,1.,fwidth(q.y)*32.));
	float draw = max(COLOR.g-.34,0.) * 1.07;
	float blind = 1.-smoothstep(draw,draw+.006,q.y);
	room=mix(room*.58,vec3(.39,.377,.332)*slat,blind);
	float curve = sin(UV.x*15.+.72)*.021 + sin(UV.y*24.)*.008;
	vec3 wp=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 reflection=neighbourhood(wp,normalize(r+vec3(.0,curve*.58,.0)),length(VERTEX),min(.18,length(fwidth(UV))*.48));
	vec2 edge = smoothstep(vec2(.0),vec2(.045),min(UV,1.-UV));
	float ao = .51+.49*edge.x*edge.y;
	float mix_sky = .094+.538*pow(clamp(glancing,.0,1.),3.71);
	vec3 tint = COLOR.r < .3 ? vec3(.79,.882,.966) : (COLOR.r<.6 ? vec3(.13,1.14,1.05) : vec3(1.,.51,.255));
	float mirror = smoothstep(.27,.44,COLOR.r);
	vec3 glass=mix(room*.351,room*.079+vec3(.034,.051,.056),mirror)*tint;
	ALBEDO=glass*ao;
	ROUGHNESS=.144;
	SPECULAR=.237;
	METALLIC=.0;
	RADIANCE=vec4(.0,.0,.0,.979);
	float lit = smoothstep(COLOR.b,COLOR.b+.17,.78*night);
	EMISSION = ao*(mix(vec3(1.,.58,.246),vec3(.875,.945,1.),COLOR.g)*
		lit*(room*.93+.17)*mix(1.,.36,mirror) + reflection*tint*(mix_sky+.139*mirror)*(1.-lit*.411));
}
