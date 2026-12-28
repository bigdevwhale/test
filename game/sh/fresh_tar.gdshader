shader_type spatial;
// New black asphalt of Stepnaya with its sandy shoulder and the earth thrown
// up along the lawn, and the old pale surface farther south.
// UV.x: metres outward from the edge of the asphalt (negative on it), UV.y:
// metres along the street. COLOR.r: 1 where the old surface begins, COLOR.g:
// presence of the shoulder, COLOR.b: presence of the earth, COLOR.a: fades the
// ends into the ground map.
#include "res://game/sh/seasons.gdshaderinc"
#include "res://game/sh/rain.gdshaderinc"

uniform sampler2D mineral : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tar : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D chips : filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 wp;

void vertex() {
	// The ground map carries the snow, the surface goes down under it.
	VERTEX.y-=.2*smoothstep(.15,.6,surface_state.y);
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

float knot(vec2 p) {
	vec2 i=floor(p);
	vec2 f=fract(p);
	f*=f*(3.-2.*f);
	return mix(mix(weather_seed(i),weather_seed(i+vec2(1.,0.)),f.x),mix(weather_seed(i+vec2(0.,1.)),weather_seed(i+vec2(1.,1.)),f.x),f.y);
}

void fragment() {
	float cover=texture(chips,wp.xz*.137).r;
	float small=texture(chips,wp.zx*.47).r;
	float grain=dot(texture(mineral,wp.xz*.61).rgb,vec3(.35,.45,.2));
	float fine=dot(texture(tar,wp.xz*.8).rgb,vec3(.35,.45,.2));
	float broad=.6*knot(wp.xz*.09+4.)+.4*knot(wp.zx*.31);
	float old=smoothstep(.49,.51,COLOR.r+.04*(small-.5));
	if(COLOR.a<.99&&COLOR.a<.1+.7*mix(cover,small,.5))discard;
	// The edge is straight on new asphalt and crumbles on the old one.
	float out_=UV.x+mix(.05,.34,old)*(small-.5)+mix(.04,.5,old)*(knot(wp.xz*.8)-.5);
	float ragged=.35*knot(wp.xz*1.1+3.)+.25*knot(wp.zx*4.3+8.)+.4*small;
	if(out_>0.) {
		if(COLOR.g<.25+.5*ragged)discard;
		// Torn strip of thrown earth: 0.3 to 1.2 m, gaps and grass between.
		float run=.6*knot(wp.xz*.23+7.)+.4*knot(wp.zx*.9+2.);
		float far=mix(.05,1.25,smoothstep(.27,.74,run))*mix(.8,1.1,COLOR.b);
		if(out_>far*(.35+1.*ragged+.5*grain))discard;
		if(out_>.14&&.4*knot(wp.xz*3.7+5.)+.3*knot(wp.zx*9.1)+.3*small+.3*(grain-.4)>.56)discard;
	}
	vec3 fresh=vec3(.071,.071,.075)*(.74+.72*fine);
	fresh*=.95+.1*broad;
	// Dust that wheels carry in from the shoulder lies only by the edge.
	fresh=mix(fresh,vec3(.2,.17,.125),.34*smoothstep(-.55,0.,out_)*smoothstep(.3,.7,ragged));
	vec3 worn=vec3(.255,.235,.2)*(.55+1.1*fine)*(.92+.16*broad);
	worn=mix(worn,vec3(.34,.285,.2)*(.55+.8*grain),.6*smoothstep(-.9,.1,out_+.5*(ragged-.5)));
	vec3 c=mix(fresh,worn,old);
	float soil=smoothstep(-.02,.03,out_);
	vec3 sand=vec3(.37,.3,.2)*(.5+.9*grain);
	vec3 clod=vec3(.155,.108,.066)*(.35+.75*grain+.65*small);
	// Clods lie in heaps, more of them where the earth was thrown up.
	float clods=smoothstep(.42,.6,.6*knot(wp.xz*3.1)+.4*knot(wp.zx*6.7+3.));
	float heap=clamp(clods*mix(.55,1.,COLOR.b)+COLOR.b*smoothstep(.3,.6,out_+.3*(ragged-.5)),0.,1.);
	soil*=mix(1.,.8,knot(wp.xz*.7));
	c=mix(c,mix(sand,clod,heap),soil);
	float wet=surface_state.x;
	float pool=smoothstep(.6,.78,.45*cover+.55*knot(wp.xz*.5+13.))*wet*wet*(1.-soil);
	c*=1.-.42*wet-.1*pool;
	vec2 slope=(texture(relief,wp.xz*.61).xy*2.-1.)*mix(mix(.12,.4,old),1.5,soil)*(1.-.8*pool);
	NORMAL=normalize((VIEW_MATRIX*vec4(normalize(vec3(slope.x,1.,-slope.y)),0.)).xyz);
	ALBEDO=c;
	SPECULAR=mix(.3,.16,max(old,soil))+.2*pool;
	ROUGHNESS=clamp(mix(.8,.94,max(old,soil))-.33*wet-.33*pool,.12,.95);
}
