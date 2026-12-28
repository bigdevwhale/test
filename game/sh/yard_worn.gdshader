shader_type spatial;
render_mode blend_mix, depth_draw_never;
// Two faint worn bands and rare shallow holes over a broad earth lane that the
// ground map draws. COLOR as in yard_lane.gdshader: r one along the middle,
// g redness, b place across the lane, a grows from the ends.
#include "res://game/sh/seasons.gdshaderinc"
#include "res://game/sh/rain.gdshaderinc"

uniform sampler2D mineral : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D chips : filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 wp;

void vertex() {
	VERTEX.y-=.14*smoothstep(.15,.6,surface_state.y);
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 eye=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz-VERTEX;
	VERTEX+=eye*min(.02,.5/max(length(eye),.1));
}

void fragment() {
	float cover=texture(chips,wp.xz*.171).r;
	float broad=texture(chips,wp.zx*.037).r;
	float slow=texture(chips,wp.xz*.011).r;
	float grain=dot(texture(mineral,wp.xz*.62).rgb,vec3(.35,.45,.2));
	float x=(COLOR.b-.5)*6.2+.9*(broad-.5);
	float band=smoothstep(.62,.1,abs(abs(x)-.84))*smoothstep(.15,.7,.5*slow+.5*broad+.12*(cover-.5));
	float hole=smoothstep(.62,.8,.7*texture(chips,wp.xz*.053+.21).r+.3*cover);
	float edge=smoothstep(.25,.6,COLOR.r)*COLOR.a;
	float wet=surface_state.x;
	vec3 earth=mix(vec3(.118,.095,.07),vec3(.136,.095,.063),COLOR.g)*(.62+.72*grain)*(.8+.4*cover);
	ALBEDO=earth*(1.-.3*hole)*(1.-.42*wet);
	ALPHA=edge*clamp(.85*band+.5*hole*(1.-.5*band),0.,.8)*(1.-smoothstep(.1,.4,surface_state.y));
	SPECULAR=.15+.3*hole*wet;
	ROUGHNESS=clamp(.94-.3*wet-.4*hole*wet,.15,.95);
}
