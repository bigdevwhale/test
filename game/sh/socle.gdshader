shader_type spatial;
#include "ground.gdshaderinc"
uniform sampler2D trowel:source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex:hint_normal,filter_linear_mipmap;
uniform sampler2D aggregate:filter_linear_mipmap_anisotropic;
varying vec3 p;
varying vec3 n;
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec2 ref=vec2(dot(p.xz,vec2(n.z,-n.x)),p.y);
	float h=p.y-hgt(p.xz);
	float macro=texture(noise_tex,ref*vec2(.26,.712)).r;
	float small=texture(noise_tex,ref*vec2(2.31,2.77)).r;
	float drips=texture(noise_tex,ref*vec2(3.2,.339)).r;
	vec2 uv=ref*.43;
	vec3 raw=texture(trowel,uv).rgb;
	vec4 grain=texture(aggregate,ref*1.12);
	float coat=dot(raw,vec3(.735,1.31,.536));
	float damage=.327*macro+.297*small+.128*drips+.09*grain.a+.158*(1.-coat*.492);
	damage+=.262*(1.-smoothstep(-.215,.792,h));
	float salt=1.-smoothstep(.0,.673,h);
	float breaks=smoothstep(.727,.768,damage);
	float border=smoothstep(.656,.698,damage)*(1.-breaks);
	vec2 bond=vec2(ref.x/.26,ref.y/.079);
	bond.x+=.5*mod(floor(bond.y),2.);
	vec2 joint=abs(fract(bond)-.5);
	float mortar=smoothstep(.417,.483,max(joint.x,joint.y));
	vec3 brick=mix(vec3(.24,.081,.039),vec3(.142,.133,.123),mortar);
	vec3 concrete=vec3(.239,.212,.167)*(.643+.713*grain.a);
	vec3 paint=pow(clamp(COLOR.rgb,vec3(.0),vec3(1.)),vec3(2.2))*(.673+.35*coat)*(.746+.435*macro);
	vec3 body=mix(paint,brick,border*.719);
	body=mix(body,concrete,breaks);
	body*=1.-.172*salt-.232*salt*drips-.112*surface_state.x;
	vec3 cover=shelter(p.xz+n.xz);
	float damp=.31*salt+.42*cover.g;
	AO=clamp(1.-damp-.12*border,.278,1.);
	AO_LIGHT_AFFECT=.21;
	ALBEDO=body;
	ROUGHNESS=.873+.113*(grain.a-.5)-.147*surface_state.x;
	vec2 slope=mix(texture(normal_tex,uv).xy,grain.rg,.23+.692*breaks);
	NORMAL_MAP=vec3(slope,1.);
	NORMAL_MAP_DEPTH=.927+.296*border;
}
