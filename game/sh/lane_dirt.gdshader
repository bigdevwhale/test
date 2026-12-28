shader_type spatial;
// Unpaved lane or yard laid over the ground map of the outer city.
// UV: metres across the lane from its axis and metres along it.
// COLOR.r runs from the middle (0) over the edge of the surface (.4) to the
// outer rim (1), COLOR.g: 1 lane with ruts, .8 yard without them, COLOR.b
// thins the dust out over the asphalt at the mouths.
#include "res://game/sh/seasons.gdshaderinc"
#include "res://game/sh/rain.gdshaderinc"

uniform sampler2D mineral : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tar : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D chips : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 stone=vec3(.365,.305,.215);
uniform vec3 earth=vec3(.25,.195,.125);

varying vec3 wp;

void vertex() {
	// The ground map carries the snow, the lane goes down under it.
	VERTEX.y-=.16*smoothstep(.15,.6,surface_state.y);
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

float knot(vec2 p) {
	vec2 i=floor(p);
	vec2 f=fract(p);
	f*=f*(3.-2.*f);
	return mix(mix(weather_seed(i),weather_seed(i+vec2(1.,0.)),f.x),mix(weather_seed(i+vec2(0.,1.)),weather_seed(i+vec2(1.,1.)),f.x),f.y);
}

// Distance to the nearest border between irregular slabs, metres.
float seam(vec2 p) {
	vec2 cell=floor(p);
	vec2 best=vec2(9.);
	for(int j=-1;j<2;j++)for(int i=-1;i<2;i++) {
		vec2 c=cell+vec2(float(i),float(j));
		float d=length(c+.1+.8*vec2(weather_seed(c),weather_seed(c.yx+31.))-p);
		if(d<best.x)best=vec2(d,best.x);else best.y=min(best.y,d);
	}
	return best.y-best.x;
}

void fragment() {
	float cover=texture(chips,wp.xz*.137).r;
	float small=texture(chips,wp.zx*.47).r;
	float near=1.-smoothstep(16.,48.,-VERTEX.z);
	// The surface breaks off in tongues of one to three metres. Under them lies
	// the ground map with its own trodden shoulder and grass.
	float tongue=.6*knot(wp.xz*.39)+.4*knot(wp.zx*1.07+9.)-.5;
	float side=COLOR.r+.8*tongue+.22*(small-.5)+.12*(cover-.5);
	float crumb=.5*small+.3*cover+.2*texture(chips,wp.xz*1.9).r;
	if(side>.38+.42*crumb)discard;

	// Two faint wheel tracks. They wander, break off for metres and now and
	// then run together where the cars keep to one side.
	float lane=smoothstep(.9,.97,COLOR.g);
	float x=UV.x+.42*sin(UV.y*.047)+.9*(knot(vec2(UV.y*.11,3.))-.5);
	float gauge=mix(.16,.8,smoothstep(.22,.5,knot(vec2(UV.y*.057,29.))));
	float track=abs(abs(x)-gauge-.3*(knot(vec2(UV.y*.21,7.+4.*step(0.,x)))-.5));
	float hold=smoothstep(.4,.68,knot(vec2(UV.y*.115,5.+3.*step(0.,x)))+.35*(cover-.5));
	float rut=(1.-smoothstep(.08,.42,track+.3*(cover-.5)+.16*(small-.5)))*hold;
	// A second pair where cars give way to each other.
	float other=abs(abs(x-.95)-.76);
	rut=max(rut,.5*(1.-smoothstep(.04,.34,other+.3*(small-.5)))*smoothstep(.6,.8,knot(vec2(UV.y*.083,17.))));
	rut*=lane;

	float thin=COLOR.b-.12*rut;
	float dust=.24*knot(wp.xz*.61+3.+.7*cover)+.2*knot(wp.zx*1.9+small)+.3*cover+.26*small;
	if(COLOR.b<.99&&thin<.06+.86*dust)discard;

	float grain=dot(texture(mineral,wp.xz*.61).rgb,vec3(.35,.45,.2));
	float stones=dot(texture(mineral,wp.zx*.23+.31).rgb,vec3(.35,.45,.2));
	float fine=dot(texture(tar,wp.xz*.55).rgb,vec3(.35,.45,.2));
	vec3 c=stone*(.36+.95*grain+.68*stones);
	// Drifts of pale dust and greyer stretches where the packed stone shows.
	float broad=.62*knot(wp.xz*.085+2.)+.38*knot(wp.zx*.27);
	c*=.86+.28*smoothstep(.3,.7,broad);
	float worn=smoothstep(.47,.66,.55*knot(wp.xz*vec2(.17,.21)+11.)+.45*knot(wp.zx*.71)+.2*(cover-.5));
	c=mix(c,vec3(.232,.212,.176)*(.52+1.25*fine+.35*stones),.8*worn);
	// Filled holes: compact spots of darker gravel with a soft outline.
	float hole=smoothstep(.705,.76,knot(wp.xz*.52+21.)+.12*(small-.5));
	c=mix(c,earth*(.62+.9*grain+.4*stones),.8*hole);
	// Cracks of the crust, open mostly where it is worn.
	vec2 bent=wp.xz+.5*vec2(knot(wp.xz*1.3),knot(wp.zx*1.3+7.))+.12*vec2(cover,small);
	float a=seam(bent*vec2(.31,.25));
	float crack=(1.-smoothstep(.003,.02,a))*(.45+.55*worn)*smoothstep(.3,.46,knot(wp.xz*.29+5.)+.25*(cover-.5));
	c*=1.-.52*crack*near;
	// Darker, smoother ruts with loose stone thrown between them.
	c=mix(c,earth*(.5+.5*grain+.3*fine),.39*rut);
	c*=1.+.1*lane*(1.-smoothstep(.0,.34,abs(x)))*smoothstep(.45,.6,stones);
	// Earth of the shoulder.
	float shoulder=smoothstep(.22,.5,side);
	c=mix(c,earth*(.46+.8*grain+.45*stones),.68*shoulder);
	// Dust thins to the tone of the asphalt under it.
	c=mix(c,vec3(.2,.19,.168)*(.5+1.3*fine),.55*(1.-smoothstep(.2,1.,COLOR.b)));

	float wet=surface_state.x;
	float pool=smoothstep(.56,.74,.34*cover+.4*knot(wp.xz*.7+13.)+.24*rut)*wet*wet*(1.-shoulder);
	c*=1.-.42*wet-.1*pool;
	float bump=mix(.95,.5,rut)*(1.-.8*pool);
	vec2 slope=(texture(relief,wp.xz*.61).xy*2.-1.)*bump;
	NORMAL=normalize((VIEW_MATRIX*vec4(normalize(vec3(slope.x,1.,-slope.y)),0.)).xyz);
	ALBEDO=c;
	SPECULAR=.16+.2*pool;
	ROUGHNESS=clamp(.94-.3*wet-.33*pool,.12,.95);
}
