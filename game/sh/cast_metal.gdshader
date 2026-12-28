shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
#include "seasons.gdshaderinc"
// Cavity and sky visibility come from the individual sculpt, not a
// common darkening ramp. Cool patina remains on recessed parts.
uniform vec4 body : source_color=vec4(.66,.49,.282,1.);
uniform float metal=.53;
uniform float micro=.406;
uniform sampler2D flecks:filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 world_n;
varying vec3 object_pos;
varying vec3 axis;

void vertex(){
	object_pos=VERTEX;
	world_n=MODEL_NORMAL_MATRIX*NORMAL;
	axis=pow(abs(NORMAL),vec3(3.));
	axis/=max(dot(axis,vec3(1.)),.001);
}

void fragment(){
	vec3 p=object_pos;
	float dist=length(VERTEX);
	vec3 w=normalize(world_n);
	float area=clamp(UV.x,0.,1.);
	float bend=clamp((UV.y-.447)*3.61,-1.,1.);
	float facing=clamp(UV2.x,0.,1.);
	float occluded=clamp(UV2.y,0.,1.);
	float rubbed=smoothstep(.145,.931,bend);
	float crease=smoothstep(.145,.644,-bend);
	float grain=.52;
	float blot=.45;
	if(dist<48.){
		vec3 texcoord=p*1.022;
		vec3 m=texture(flecks,texcoord.yz).rgb*axis.x+texture(flecks,texcoord.xz).rgb*axis.y+texture(flecks,texcoord.xy).rgb*axis.z;
		vec2 fine_uv=p.xy*axis.z+p.yz*axis.x+p.xz*axis.y;
		grain=dot(m,vec3(.373,.521,.106));
		blot=texture(flecks,fine_uv*3.7).g;
	}
	float variation=clamp((grain-.43)*.874+.28*(blot-.46),-.27,.34);
	float paint=clamp((metal-.121)*2.,.0,1.);
	float worn=paint*rubbed*smoothstep(.021,.916,area);
	float stain=smoothstep(.142,.856,occluded+.198*crease+variation*.852+max(-w.y,.0)*.162);
	float oxidation=paint*stain;
	vec3 c=body.rgb*(.946+variation*.742);
	c*=mix(.588,1.139,smoothstep(.167,.922,area));
	c=mix(c,vec3(.057,.083,.061),oxidation*.448);
	c=mix(c,c*1.32+vec3(.083,.064,.029),worn*.641);
	c*=1.-.278*crease;
	vec3 up=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
	float frost=frost_on(min(w.y,up.y),clamp(.441+variation,.0,1.))*smoothstep(.19,.8,facing);
	float rain=surface_state.x*mix(.17,1.,facing);
	ALBEDO=mix(c*(1.-rain*.26),vec3(.767,.818,.872),frost);
	METALLIC=clamp((metal+.119*worn-.093*oxidation)*(1.-frost),.0,.889);
	float gloss=clamp(micro+.144*oxidation-.086*worn+.112*variation-.081*rain,.249,.94);
	ROUGHNESS=mix(gloss,.848,frost);
	SPECULAR=mix(.312,.477,paint);
	AO=clamp(.294+.737*area-.166*crease,.11,1.);
	AO_LIGHT_AFFECT=.328;
	RADIANCE=vec4(.0,.0,.0,clamp(.213+.491*occluded-.082*worn,.08,.886));
}
