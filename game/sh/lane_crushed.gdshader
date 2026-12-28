shader_type spatial;
// Crushed limestone of the earth lanes. Grain, pebbles and hollows follow
// podlesny_gravel.gdshader; the rim melts into the grass and two wheel tracks
// run 1.6 m apart.
// UV.x is one along the middle and zero on the edge, UV.y metres from the axis.
// The vertex colour is the paint of the far city model.
#include "res://game/sh/seasons.gdshaderinc"
#include "res://game/sh/rain.gdshaderinc"
render_mode blend_mix,depth_draw_never;

uniform sampler2D mineral : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 stone=vec3(.81,.468,.21);
uniform vec3 earth=vec3(.5,.285,.13);

varying vec3 wp;

void vertex() {
	VERTEX.y-=.14*smoothstep(.15,.6,surface_state.y);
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
	float lump=knot(wp.xz*1.35)*.6+knot(wp.zx*3.4)*.4;

	// Stones of three to nine centimetres pressed into the crust.
	vec2 cell=wp.xz*11.+.4*vec2(knot(wp.xz*5.),knot(wp.zx*5.));
	vec2 id=floor(cell);
	float seed=weather_seed(id);
	float d=length(fract(cell)-.3-.4*vec2(weather_seed(id+7.),weather_seed(id.yx+19.)));
	float close=1.-smoothstep(8.,24.,dist);

	// Two rolled tracks, loose stones on the crown and beside them.
	float x=UV.y+.3*(knot(wp.xz*.11+3.)-.5);
	float off=abs(abs(x)-.8);
	float rut=(1.-smoothstep(.16,.46,off+.16*(lump-.5)))*(.62+.38*knot(wp.xz*.16+5.));
	float berm=smoothstep(.3,.5,off)*(1.-smoothstep(.55,.95,off));
	float pebble=smoothstep(.5+.26*rut,.56+.26*rut,seed)*(1.-smoothstep(.17,.31,d))*close;

	vec3 c=stone*(.3+.62*small+.8*mid+.55*big);
	// Broad drifts and patches of another shade.
	float broad=.6*knot(wp.xz*.13+2.)+.4*knot(wp.zx*.41);
	c*=.74+.52*broad;
	float patch_=smoothstep(.56,.74,knot(wp.zx*.29+11.)*.7+lump*.3);
	c=mix(c,c*vec3(.74,.75,.79),.7*patch_);
	c*=1.+.1*berm*(lump+.4);
	c=mix(c,earth*(.55+.6*small+.6*mid),.72*rut);
	c*=1.+(seed-.62)*1.5*pebble;
	c=mix(c,vec3(grey(c))*vec3(1.1,1.,.88),.4*pebble*step(.8,seed));
	// Dry turf holds here and there on the crown.
	float turf=(1.-smoothstep(.1,.34,abs(x)+.2*(lump-.5)))*smoothstep(.56,.74,knot(wp.xz*.33+31.)*.55+lump*.45);
	c=mix(c,vec3(.19,.2,.075)*(.5+1.2*small),.6*turf);
	// Shallow hollows with greyer fine stone.
	float hole=smoothstep(.68,.84,knot(wp.xz*.62+21.)+.1*(knot(wp.xz*3.)-.5));
	c=mix(c,vec3(.36,.29,.2)*(.55+.7*small+.6*mid),.45*hole);

	// The rim thins out over half a metre and more: earth, then grass.
	float edge=UV.x+.42*(lump-.5)+.2*(small-.4)+.34*(knot(wp.xz*9.)-.5)*(.35+.65*close);
	float cover=smoothstep(.12,.88,edge)*smoothstep(0.,.12,UV.x);
	c=mix(earth*(.5+.6*small+.5*mid),c,smoothstep(.25,.95,edge));

	float wet=surface_state.x;
	float pool=smoothstep(.5,.72,.7*knot(wp.xz*.7+13.)+.34*rut+.2*hole)*wet*wet*cover;
	c*=1.-.42*wet-.1*pool;
	vec2 slope=(texture(relief,wp.xz*.61).xy*2.-1.)*(1.-.45*rut)+.8*(texture(relief,wp.zx*.21+.31).yx*2.-1.);
	slope+=pebble*.9*(fract(cell)-.5);
	slope*=1.-.8*pool;
	NORMAL=normalize((VIEW_MATRIX*vec4(normalize(vec3(slope.x,1.,-slope.y)),0.)).xyz);
	ALBEDO=c;
	ALPHA=cover;
	SPECULAR=.16+.2*pool;
	ROUGHNESS=clamp(.95-.3*wet-.33*pool,.12,.95);
}
