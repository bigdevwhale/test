shader_type spatial;
#include "ground.gdshaderinc"
uniform sampler2D diffuse : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bump : hint_normal, filter_linear_mipmap_anisotropic;
uniform bool painted=false;
uniform vec2 pieces=vec2(1.84,2.38);
uniform float relief=.0161;
varying vec3 wp;
varying vec3 normal_world;
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal_world=MODEL_NORMAL_MATRIX*NORMAL;
}
// Irregular limestone faces. Keep the two nearest distances so a change of
// colour and a recessed band meet at exactly the same boundary.
vec3 block(vec2 p) {
	vec2 cell=floor(p);
	vec2 local=fract(p);
	float d=9.;
	float next_=9.;
	float tint=.0;
	for(int i=-1;i<=1;i++)for(int j=-1;j<=1;j++){
		vec2 k=vec2(float(i),float(j));
		vec2 offset=vec2(weather_seed(k+cell),weather_seed(k+cell+vec2(17.,-47.)));
		vec2 v=abs(k+.15+.71*offset-local);
		float m=mix(length(v),max(v.x,v.y),.52);
		if(m<d){
			next_=d; d=m;
			tint=offset.x*.354+offset.y*.646;
		}else next_=min(next_,m);
	}
	return vec3(next_-d,tint,d);
}
void fragment(){
	float dist=length(VERTEX);
	vec2 uv=UV;
	vec2 dx=dFdx(uv),dy=dFdy(uv);
	vec2 rel=uv*pieces;
	vec2 rugged=texture(noise_tex,uv*.5).xy-.5;
	rugged.y=texture(noise_tex,uv*.879+.842).x-.5;
	vec2 fine=textureGrad(bump,uv*1.72,dx*1.72,dy*1.72).xy-.5;
	vec2 p=rel+.218*rugged+.036*fine;
	vec3 shape=block(p);
	float band=shape.x;
	float wear=1.-smoothstep(.013,.079,band);
	float shadow=1.-smoothstep(.009,.051,band);
	float fade=1.-smoothstep(13.,47.,dist);
	vec3 grain=textureGrad(diffuse,uv*.731,dx*.731,dy*.731).rgb;
	vec3 tint=pow(clamp(COLOR.rgb,vec3(.01),vec3(1.)),vec3(2.2));
	float grey=weather_seed(floor(p));
	vec3 base=tint*clamp(.596+dot(grain,vec3(1.68)),.464,1.31);
	vec2 slope=fine*(.559+22.*(relief-.0161));
	float light=clamp(.819+.436*shape.y-.125*shape.z+.19*rugged.x,.54,1.29);
	if(painted){
		float patch=smoothstep(.16,.38,rugged.y+.162*grain.r+.176*wear);
		base=mix(tint*(.951+.095*light+.179*rugged.x),base*vec3(.898,.876,.74),patch*.838);
		base*=1.-.091*wear;
		slope*=.418;
	}else{
		vec3 rock=mix(vec3(1.015,.917,.896),vec3(.967,1.,1.074),shape.y);
		base*=light*rock;
		base=mix(base,vec3(.129,.106,.091)*(.683+grain.g*1.831),shadow*.796);
		base*=1.+.041*(grey-.5)+.22*rugged.y;
		// Split faces: coarse breaks inside every slab, darker towards the joint.
		float split_=step(.02,relief);
		float chips=textureGrad(diffuse,uv*vec2(2.3,.87),dx*vec2(2.3,.87),dy*vec2(2.3,.87)).g;
		base*=mix(vec3(1.),(.58+.61*shape.y)*(.66+1.13*chips)*(.71+.29*smoothstep(.03,.31,band))*vec3(1.06,1.,.87),split_);
	}
	if(dist<47.){
		float height=(1.-wear)*fade*(painted?.0031:relief);
		vec2 sx=dFdx(uv);
		vec2 sy=dFdy(uv);
		float jac=sx.x*sy.y-sy.x*sx.y;
		if(abs(jac)>.00000001){
			vec2 slope_x=vec2(sy.y,sy.x)*dFdx(height);
			vec2 slope_y=vec2(sx.y,sx.x)*dFdy(height);
			slope-=clamp((slope_x-slope_y)/jac,vec2(-.73),vec2(.73));
		}
	}
	float y=wp.y-hgt(wp.xz);
	float grime=1.-smoothstep(-.008,.49,y+.097*rugged.x+.141*rugged.y);
	float damp=surface_state.x;
	base=mix(base,base*vec3(.348,.413,.225),grime*.72);
	float white=frost_on(normal_world.y,.421+rugged.x);
	ALBEDO=mix(base*(1.-.311*damp),vec3(.735,.779,.823),white);
	NORMAL_MAP=vec3(clamp(slope*.5+.5,vec2(.08),vec2(.92)),.99);
	NORMAL_MAP_DEPTH=1.-.576*white;
	ROUGHNESS=clamp(.845+.116*wear-.275*damp-.073*rugged.y,.38,.972);
	AO=1.-.32*grime-.307*shadow*(painted?.23:1.);
	AO_LIGHT_AFFECT=.242;
}
