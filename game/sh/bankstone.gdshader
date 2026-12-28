shader_type spatial;
#include "ground.gdshaderinc"
// Fieldstone retaining wall. Colour, relief and the stone mask come from
// tools/bankstone.py; weather, soil and moss are added here.
uniform sampler2D stones : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : filter_linear_mipmap_anisotropic, repeat_enable;
// The pale stones of the low wall and of the slope use the same shader.
uniform vec3 tint=vec3(1.);
uniform float soil=1.;
uniform float tide=-1000.;
varying vec3 wp;
varying float facing_up;
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	facing_up=normalize(MODEL_NORMAL_MATRIX*NORMAL).y;
}
void fragment(){
	vec3 base=texture(stones,UV).rgb*tint;
	vec3 shape=texture(relief,UV).rgb;
	vec2 along=vec2(wp.x+wp.z*.41,wp.y);
	float broad=texture(noise_tex,along*.037).r;
	float patchy=texture(noise_tex,along*.31+.37).r;
	float grit=texture(noise_tex,along*2.7).r;
	// The pointing is only a little darker than the stones on the photograph.
	base*=mix(1.42,1.,shape.b);
	base*=mix(vec3(.89,.815,.77),vec3(1.05,.96,.915),smoothstep(.25,.75,broad))*(.9+.2*patchy);
	float height=wp.y-hgt(wp.xz);
	float grime=1.-smoothstep(.0,.42,height+.21*(patchy-.5)+.08*(grit-.5));
	base=mix(base,base*vec3(.46,.49,.36),grime*.7*soil);
	float weed=1.-smoothstep(.03,.24,wp.y-tide+.12*(patchy-.5));
	base*=mix(vec3(1.),vec3(.4,.41,.31),weed);
	// Rain darkens the stones less than the pointing, which stays soaked.
	float damp=surface_state.x;
	base*=1.-damp*mix(.43,.29,shape.b);
	// Slope is stored as minus the gradient, the second axis pointing down.
	vec2 slope=(shape.rg-.5)*2.4;
	vec3 bent=normalize(vec3(slope.x,-slope.y,1.));
	// Snow is caught on the upper edges of the stones.
	float ledge=smoothstep(.28,.62,bent.y+.19*(grit-.5))*smoothstep(.2,.8,surface_state.y)*.62;
	float white=max(ledge,frost_on(facing_up,grit));
	ALBEDO=mix(base,vec3(.735,.779,.823),white);
	NORMAL_MAP=bent*.5+.5;
	NORMAL_MAP_DEPTH=1.-.5*white;
	ROUGHNESS=mix(clamp(.93-.06*grit-.27*damp*shape.b,.45,1.),.86,white);
	SPECULAR=.36;
	AO=mix(.78,1.,shape.b)*(1.-.25*grime*soil);
	AO_LIGHT_AFFECT=.3;
}
