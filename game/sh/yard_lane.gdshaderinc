// Trodden earth of the private lanes: two wheel tracks, thin turf between them
// and a ragged edge. COLOR.r is one along the middle and zero on the edge,
// COLOR.g the redness of the earth, COLOR.b a place across the lane, COLOR.a
// grows from zero at an end of the ruts to one twelve metres inside.
#include "res://game/sh/seasons.gdshaderinc"
#include "res://game/sh/rain.gdshaderinc"

uniform sampler2D mineral : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D chips : filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 wp;

void vertex() {
	// The ground map carries the snow, the lane goes down under it.
	VERTEX.y-=.14*smoothstep(.15,.6,surface_state.y);
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
#ifdef FIRST_METRES
	vec3 eye=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz-VERTEX;
	VERTEX+=eye*min(.02,.5/max(length(eye),.1));
#endif
}

void fragment() {
	float cover=texture(chips,wp.xz*.171).r;
	float broad=texture(chips,wp.zx*.037).r;
	float grain=dot(texture(mineral,wp.xz*.62).rgb,vec3(.35,.45,.2));
	// Tongues of turf reach a metre into the lane.
	float bite=COLOR.r-(.12+.75*mix(broad,cover,.6)*mix(broad,cover,.6)+.3*(grain-.4));
#ifdef FIRST_METRES
	// The ruts come up out of the ground map without a border.
	ALPHA=smoothstep(-.02,.1,bite)*smoothstep(0.,1.,clamp(COLOR.a*1.15-.3*(1.-COLOR.a)*(.6*broad+.4*cover),0.,1.));
#else
	if(bite<0.)discard;
#endif
	float whole=COLOR.a;
	float x=(COLOR.b-.5)*6.2+.55*(broad-.5);
	float track=smoothstep(.62,.2,abs(abs(x)-.82));
	float middle=smoothstep(.42,.08,abs(x));
	vec3 earth=mix(vec3(.118,.095,.07),vec3(.136,.095,.063),COLOR.g)*(.62+.72*grain)*(.8+.4*cover);
	earth*=mix(1.12,mix(1.05,.82,whole),track);
	earth*=mix(vec3(2.05,2.2,2.35),vec3(1.5,1.55,1.6),smoothstep(.1,.95,whole));
	float rim=1.-smoothstep(.15,.6+.4*cover,COLOR.r);
	float turf=max(.8*rim*rim,middle*smoothstep(.5,.68,.55*broad+.45*cover));
	vec3 c=mix(earth,vec3(.075,.09,.034)*(.65+.9*grain),turf);
	float wet=surface_state.x;
	float pool=smoothstep(.55,.75,cover)*track*wet*wet;
	c*=1.-.42*wet-.12*pool;
	vec2 slope=(texture(relief,wp.xz*.62).xy*2.-1.)*.75*(1.-.85*pool);
	NORMAL=normalize((VIEW_MATRIX*vec4(normalize(vec3(slope.x,1.,-slope.y)),0.)).xyz);
	ALBEDO=c;
	SPECULAR=.15+.3*pool;
	ROUGHNESS=clamp(.94-.3*wet-.45*pool,.12,.95);
}
