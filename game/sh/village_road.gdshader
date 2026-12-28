shader_type spatial;
// Village roadway laid over the ground map of the outer city.
// COLOR.r runs from the crown of the road (0) over the edge of the surface
// (.4) to the outer rim of the shoulder (1). COLOR.g: 0 old asphalt with sand
// rubbed in, up to .2 the same broken into slabs and patched, .22 even grey
// asphalt, .24 fresh dark asphalt, .44 weeded dark beds, .5 dug garden
// soil, .65 trodden earth, 1 crushed stone. COLOR.b fades the ends out.
#include "res://game/sh/seasons.gdshaderinc"
#include "res://game/sh/rain.gdshaderinc"

uniform sampler2D mineral : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tar : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D chips : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 asphalt=vec3(.335,.282,.202);
uniform vec3 earth=vec3(.265,.19,.115);
uniform vec3 stone=vec3(.345,.29,.22);
uniform vec3 soil=vec3(.07,.042,.031);
uniform vec3 trodden=vec3(.27,.205,.145);
// The grey asphalt of the ground map, the ends of a roadway go over into it.
uniform vec3 plain=vec3(.235,.225,.2);

varying vec3 wp;

void vertex() {
	// The ground map carries the snow, the road goes down under it.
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
	float broad=texture(chips,wp.zx*.031).r;
	float small=texture(chips,wp.zx*.47).r;
	float ragged=.34*(cover-.5)+.2*(small-.5);
	float kind=COLOR.g;
	float seen=COLOR.b;
	if(seen<.99&&seen<.02+.24*cover+.1*(small-.5))discard;
	float side=COLOR.r+ragged*(kind>.75?.35:.8);
	// Trodden places have no outline, turf comes in from all sides.
	float worn_out=kind>.56&&kind<.75?1.:0.;
	side+=max(worn_out,kind>.75?.45:0.)*(.75*(knot(wp.xz*.85+2.)-.5)+.6*(knot(wp.zx*.37+13.)-.5));
	if(side>(kind<.25?mix(.44,.9,smoothstep(.15,.75,seen)):.9))discard;
	float blend=smoothstep(.12,.9,seen+.3*(broad-.5)+.16*(cover-.5));
	float grain=dot(texture(mineral,wp.xz*.61).rgb,vec3(.35,.45,.2));
	float stones=dot(texture(mineral,wp.zx*.23+.31).rgb,vec3(.35,.45,.2));
	vec3 c;
	float bump=.8;
	if(kind>.75) {
		// Pale crushed stone, whiter in the ruts, sand between them.
		c=stone*(.34+.95*grain+.7*stones);
		c*=.9+.22*smoothstep(.3,.75,cover);
		c=mix(c,earth*(.6+.8*grain),.35*smoothstep(.3,.62,side));
		c=mix(asphalt*(.5+.9*grain+.4*stones),c,blend);
	} else if(kind>.56) {
		// Bare trodden earth, paler where it is dry, with small stones.
		c=trodden*(.42+.8*grain+.5*stones)*(.8+.4*smoothstep(.25,.8,broad));
		c=mix(c,plain*(.5+1.1*stones),.4*smoothstep(.56,.72,knot(wp.xz*.8)+.3*(small-.5)));
		bump=1.;
	} else if(kind>.25) {
		float tended=1.-step(.47,kind);
		float furrow=.5+.5*sin(dot(wp.xz,vec2(.857,-.515))*9.4+2.*cover);
		c=soil*(.62+.55*grain+.35*stones)*(.76+.42*furrow);
		c*=(.78+.5*smoothstep(.25,.8,broad))*(1.-.48*tended);
		// Self-sown green between the beds, denser in some plots.
		float weed=smoothstep(.6,.74,.5*small+.5*cover+.24*(broad-.45));
		c=mix(c,vec3(.075,.1,.03)*(.6+.9*grain),(.75-.5*tended)*weed);
		bump=1.1;
	} else {
		float fine=dot(texture(tar,wp.xz*.55).rgb,vec3(.35,.45,.2));
		c=asphalt*(.66+1.3*fine);
		c*=.9+.2*smoothstep(.25,.8,broad)+.08*(cover-.5);
		// Worn stretches where the grey stone of the asphalt shows, dust in the others.
		float worn=smoothstep(.38,.68,.6*knot(wp.xz*vec2(.19,.23))+.4*knot(wp.zx*.83+3.)+.25*(cover-.5));
		c=mix(c,vec3(.262,.247,.215)*(.55+1.5*fine),.72*worn);
		float even=step(.21,kind);
		float fresh=step(.23,kind);
		c=mix(c,mix(vec3(.315,.306,.29),vec3(.17,.168,.166),fresh)*mix(vec3(1.),vec3(2.2,1.98,1.6),step(.2435,kind))*(.6+1.25*fine)*(.94+.12*broad),even);
		// Cracks follow the borders of large slabs and die out between them.
		float near=1.-smoothstep(14.,42.,-VERTEX.z);
		vec2 bent=wp.xz+.5*vec2(knot(wp.xz*1.3),knot(wp.zx*1.3+7.))+.12*vec2(cover,small);
		float a=seam(bent*vec2(.27,.21));
		float crack=(1.-smoothstep(.0,.012,a))*smoothstep(.42,.6,knot(wp.xz*.31+5.)+.25*(cover-.5));
		float wear=smoothstep(.04,.18,kind)*(1.-even);
		c*=1.-.36*crack*near*(1.-.72*wear)*(1.-.55*even)*(1.-fresh);
		// Crossroads: a bleached surface with a fine net of cracks and faint patches.
		float net=1.-smoothstep(.0,.045,seam(bent*vec2(2.3,1.9)+4.));
		c*=1.-.24*wear*near*net*smoothstep(.36,.56,knot(wp.xz*.4+9.)+.25*(cover-.5));
		float patch_=smoothstep(.58,.62,knot(wp.xz*.52+11.)+.16*(cover-.5)+.08*(small-.5));
		c=mix(c,vec3(.2,.187,.165)*(.55+1.4*fine),.24*wear*patch_);
		float torn=smoothstep(.7,.78,knot(wp.zx*1.05+17.)+.3*(small-.5)+.16*(cover-.5));
		c=mix(c,plain*vec3(.8,.76,.7)*(.35+1.1*stones),.34*wear*torn);
		c=mix(plain*(.6+1.3*fine),c,blend);
		float off=smoothstep(.36,.47,side);
		c=mix(c,earth*(.42+.8*grain+.5*stones)*(.86+.3*broad),off);
		bump=mix(.3,.9,max(off,wear*torn));
	}
	// Turf creeps over the rim in clumps.
	float rim=smoothstep(mix(.7,.35,worn_out),.9,side+mix(.1,.5,worn_out)*(small-.5));
	c=mix(c,vec3(.098,.118,.04)*(.7+.8*grain),(kind>.75?.35:kind>.56?.85:.7)*rim);
	float wet=surface_state.x;
	float pool=smoothstep(.62,.8,cover)*wet*wet*(1.-smoothstep(.4,.6,side));
	c*=1.-.42*wet-.1*pool;
	vec2 slope=(texture(relief,wp.xz*.61).xy*2.-1.)*bump*(1.-.8*pool);
	NORMAL=normalize((VIEW_MATRIX*vec4(normalize(vec3(slope.x,1.,-slope.y)),0.)).xyz);
	ALBEDO=c;
	SPECULAR=.16+.2*pool;
	ROUGHNESS=clamp(.94-.3*wet-.33*pool,.12,.95);
}
