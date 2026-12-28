shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "seasons.gdshaderinc"
uniform sampler2D rock : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D finish : source_color,filter_linear_mipmap_anisotropic;
varying vec3 world_p;
varying vec3 world_n;
varying vec3 tint;

float cell(vec3 p){
	vec3 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	vec2 o=i.xy+i.z*vec2(37.,17.),e=o+vec2(37.,17.);
	vec4 a=vec4(weather_seed(o),weather_seed(o+vec2(1.,0.)),weather_seed(o+vec2(0.,1.)),weather_seed(o+vec2(1.)));
	vec4 b=vec4(weather_seed(e),weather_seed(e+vec2(1.,0.)),weather_seed(e+vec2(0.,1.)),weather_seed(e+vec2(1.)));
	a=mix(a,b,f.z);
	return mix(mix(a.x,a.y,f.x),mix(a.z,a.w,f.x),f.y);
}

void vertex(){
	world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	world_n=MODEL_NORMAL_MATRIX*NORMAL;
	tint=pow(clamp(COLOR.rgb,vec3(0.),vec3(1.)),vec3(2.2));
}

void fragment(){
	vec3 p=world_p;
	vec3 d=abs(normalize(world_n));
	vec3 w=d*d*d*d;
	w/=max(dot(w,vec3(1.)),.0001);
	vec3 r=p*vec3(1.5,2.41,1.46);
	float grit=texture(rock,r.yz).g*w.x+texture(rock,r.xz).g*w.y+texture(rock,r.xy).g*w.z;
	float chip=texture(finish,p.yz*1.666).r*w.x+texture(finish,p.xz*1.666).r*w.y+texture(finish,p.xy*1.666).r*w.z;
	float chalk=clamp(.741+.588*chip+.539*grit,.651,1.142);
	float bottom=1.-smoothstep(-.02,.21,UV.y+.17*chip-.3*grit);
	float low=1.-smoothstep(.78,1.77,UV.y);
	float sat=smoothstep(.016,.14,chip)*smoothstep(.002,.25,grit);
	float dirt=clamp(.57*bottom+.13*low*(1.-sat),.0,.993);
	float snow=frost_on(world_n.y,grit+.327);
	float damp=surface_state.x;
	vec3 stone=tint*vec3(.917,.951,.993)*chalk;
	// Fine cracks in the whitewash and flakes that expose the ochre rubble.
	// They gather at the waist, as in the photograph.
	float dist=length(VERTEX);
	float n0=cell(p*3.7),n1=cell(p*vec3(8.1,11.7,8.1)+7.),n2=cell(p*27.);
	float line=abs(n1+.31*n2-.655);
	float crack=(1.-smoothstep(.006,.027+.002*dist,line))*smoothstep(.41,.63,n0)*(1.-smoothstep(9.,24.,dist));
	float zone=exp(-pow((UV.y-1.72)/.33,2.));
	float flake=smoothstep(.735,.765,n1*.61+n2*.24+n0*.2+.149*zone-.079);
	flake*=1.-step(2.2,UV.y);
	stone*=1.-.53*crack;
	stone=mix(stone,mix(vec3(.196,.169,.131),vec3(.341,.249,.13),n0)*(.6+grit),flake*.91);
	stone*=mix(vec3(1.),vec3(.279,.336,.191),dirt)*(1.-damp*.208);
	ALBEDO=mix(stone,vec3(.783,.812,.899),snow);
	AO=clamp(1.-.411*dirt-(1.-chalk)*.35,.373,1.);
	ROUGHNESS=.796+.089*sat-damp*.259;
	RADIANCE=vec4(.0,.0,.0,.783);
	SPECULAR=.204;
	float b=.004*(grit+chip*.52);
	vec3 i=dFdx(VERTEX),j=dFdy(VERTEX);
	vec3 t=cross(j,NORMAL),u=cross(NORMAL,i);
	float det=dot(t,i);
	vec3 slope=(dFdx(b)*t+dFdy(b)*u)*sign(det)/max(1.e-9,abs(det));
	NORMAL=normalize(NORMAL-clamp(slope,vec3(-.411),vec3(.411))*(1.-.871*snow));
}
