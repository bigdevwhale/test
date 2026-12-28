shader_type spatial;
// Crushed stone in the wheel tracks of a village lane, pale with a pink cast.
// COLOR.r is one along the middle of a rut and zero on its edge.
#include "res://game/sh/seasons.gdshaderinc"
#include "res://game/sh/rain.gdshaderinc"

uniform sampler2D mineral : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D chips : filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 wp;

void vertex() {
	// The ground map carries the snow, the stones go down under it.
	VERTEX.y-=.14*smoothstep(.15,.6,surface_state.y);
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	float cover=texture(chips,wp.xz*.171).r;
	float broad=texture(chips,wp.zx*.043).r;
	vec3 grit=texture(mineral,wp.xz*.62).rgb;
	float grain=dot(grit,vec3(.35,.45,.2));
	// Broken stones of a few centimetres over the finer grit.
	float stones=dot(texture(mineral,wp.zx*.23+.31).rgb,vec3(.35,.45,.2));
	vec3 c=vec3(.40,.298,.232)*(.3+.95*grain+.75*stones);
	c*=.9+.2*smoothstep(.3,.8,cover)+.16*(broad-.5);
	// Turf eats into the rim in clumps.
	float rim=1.-smoothstep(.08,.62+.5*cover,COLOR.r);
	c=mix(c,vec3(.105,.122,.045)*(.7+.8*grain),.75*rim);
	float wet=surface_state.x;
	float pool=smoothstep(.62,.8,cover)*wet*wet*COLOR.r;
	c*=1.-.4*wet-.1*pool;
	vec2 slope=(texture(relief,wp.xz*.62).xy*2.-1.)*.85*(1.-.8*pool);
	NORMAL=normalize((VIEW_MATRIX*vec4(normalize(vec3(slope.x,1.,-slope.y)),0.)).xyz);
	ALBEDO=c;
	SPECULAR=.16+.2*pool;
	ROUGHNESS=clamp(.94-.3*wet-.33*pool,.12,.95);
}
