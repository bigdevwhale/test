shader_type spatial;
// Gravel road of the new streets at Podlesny, laid over the ground map.
// UV: metres across the road from its axis and metres along it.
// COLOR.r: 0 in the middle, .4 at the edge, 1 at the outer rim, COLOR.b fades
// the gravel out at the mouths.
#include "res://game/sh/seasons.gdshaderinc"
#include "res://game/sh/rain.gdshaderinc"

uniform sampler2D mineral : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 stone=vec3(.46,.30,.215);
uniform vec3 earth=vec3(.29,.185,.13);

varying vec3 wp;

void vertex() {
	VERTEX.y-=.16*smoothstep(.15,.6,surface_state.y);
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

float knot(vec2 p) {
	vec2 i=floor(p);
	vec2 f=fract(p);
	f*=f*(3.-2.*f);
	return mix(mix(weather_seed(i),weather_seed(i+vec2(1.,0.)),f.x),mix(weather_seed(i+vec2(0.,1.)),weather_seed(i+vec2(1.,1.)),f.x),f.y);
}

float grey(vec3 c) {return dot(c,vec3(.35,.45,.2));}

void fragment() {
	float dist=length(VERTEX);
	float small=grey(texture(mineral,wp.xz*.61).rgb);
	float mid=grey(texture(mineral,wp.zx*.21+.31).rgb);
	float big=grey(texture(mineral,wp.xz*.083+.17).rgb);

	// Edge: a gently wandering line where single stones thin out into the grass.
	float tongue=.55*knot(wp.xz*.7)+.45*knot(wp.zx*2.3+9.)-.5;
	float side=COLOR.r+.2*tongue;
	float crumb=.45*knot(wp.xz*17.)+.55*knot(wp.zx*43.+5.);
	if(side>.2+.5*crumb)discard;
	if(COLOR.b<.99&&COLOR.b<.05+.5*knot(wp.xz*.8+3.)+.45*crumb)discard;

	// Stones of four to nine centimetres pressed into the crust.
	vec2 cell=wp.xz*11.+.4*vec2(knot(wp.xz*5.),knot(wp.zx*5.));
	vec2 id=floor(cell);
	float seed=weather_seed(id);
	float d=length(fract(cell)-.3-.4*vec2(weather_seed(id+7.),weather_seed(id.yx+19.)));
	float close=1.-smoothstep(7.,20.,dist);
	float pebble=smoothstep(.62,.66,seed)*(1.-smoothstep(.17,.3,d))*close;

	vec3 c=stone*(.3+.62*small+.8*mid+.55*big);
	c*=1.+(seed-.45)*.9*pebble;
	c=mix(c,vec3(grey(c))*vec3(1.08,1.,.9),.35*pebble*step(.82,seed));
	// Broad soft drifts, two worn wheel tracks and a looser middle.
	float broad=.6*knot(wp.xz*.11+2.)+.4*knot(wp.zx*.37);
	c*=.88+.24*broad;
	float x=UV.x+.4*sin(UV.y*.047)+.5*(knot(vec2(UV.y*.09,3.))-.5);
	float rut=(1.-smoothstep(.12,.55,abs(abs(x)-.8)))*(.3+.7*knot(vec2(UV.y*.07,5.+3.*step(0.,x))));
	c=mix(c,earth*(.62+.6*small+.55*mid),.3*rut);
	// Shallow hollows with greyer fine stone.
	float hole=smoothstep(.68,.84,knot(wp.xz*.45+21.)+.1*(knot(wp.xz*3.)-.5));
	c=mix(c,vec3(.25,.225,.19)*(.55+.7*small+.6*mid),.5*hole);
	float shoulder=smoothstep(.2,.55,side);
	c=mix(c,earth*(.6+.75*small+.5*mid),.36*shoulder);

	float wet=surface_state.x;
	float pool=smoothstep(.5,.72,.7*knot(wp.xz*.7+13.)+.3*rut+.2*hole)*wet*wet*(1.-shoulder);
	c*=1.-.42*wet-.1*pool;
	vec2 slope=(texture(relief,wp.xz*.61).xy*2.-1.)+.8*(texture(relief,wp.zx*.21+.31).yx*2.-1.);
	slope+=pebble*.8*(fract(cell)-.5);
	slope*=1.-.8*pool;
	NORMAL=normalize((VIEW_MATRIX*vec4(normalize(vec3(slope.x,1.,-slope.y)),0.)).xyz);
	ALBEDO=c;
	SPECULAR=.16+.2*pool;
	ROUGHNESS=clamp(.95-.3*wet-.33*pool,.12,.95);
}
