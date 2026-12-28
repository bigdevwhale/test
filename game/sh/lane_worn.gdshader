shader_type spatial;
// Pale worn asphalt or washed sand of a village lane, laid over the ground map.
// COLOR.r is one along the middle and zero on the edge, COLOR.g the share of
// loose sand, COLOR.b a place across the lane, COLOR.a is zero on new asphalt
// one half on a lane with wheel tracks, one quarter on a yard with puddles.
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
}

float dice(vec2 p) {
	p=fract(p*vec2(.1031,.1137));
	p+=dot(p,p.yx+33.33);
	return fract((p.x+p.y)*p.y*17.3);
}

float blot(vec2 p) {
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(dice(i),dice(i+vec2(1.,0.)),f.x),mix(dice(i+vec2(0.,1.)),dice(i+vec2(1.,1.)),f.x),f.y);
}

// Cut and filled places of old asphalt: small slabs with straight sides, each
// one turned a little and gnawed at the rim. One in seven cells has a slab.
float slab(vec2 p, float gnaw) {
	vec2 cell=floor(p/vec2(1.9,1.5));
	float have=dice(cell+vec2(3.7,9.2));
	vec2 q=p-(cell+vec2(.5)+.16*(vec2(dice(cell+vec2(1.3,.4)),dice(cell+vec2(5.1,2.8)))-.5))*vec2(1.9,1.5);
	float a=.7+.5*(dice(cell+vec2(8.2,6.6))-.5);
	q=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*q;
	vec2 size=vec2(.24+.38*dice(cell+vec2(2.9,7.7)),.18+.28*dice(cell+vec2(6.1,1.9)));
	vec2 d=size-abs(q)-.09*gnaw;
	return step(have,.15)*smoothstep(0.,.05,min(d.x,d.y));
}

// Loose pebbles, one in a cell at most: x is the cover, y the shade.
vec2 pebble(vec2 p, float share) {
	vec2 cell=floor(p),f=fract(p)-.5;
	float one=dice(cell+vec2(4.3,1.7));
	vec2 off=.44*(vec2(dice(cell+vec2(7.1,3.3)),dice(cell+vec2(2.2,8.6)))-.5);
	float size=.13+.17*dice(cell+vec2(9.4,5.2));
	float soft=max(.04,fwidth(p.x)+fwidth(p.y));
	return vec2(step(one,share)*(1.-smoothstep(size-soft*.5,size+soft*.5,(length((f-off)*vec2(1.,1.35))+.09*sin(atan(f.y-off.y,f.x-off.x)*3.+one*40.))))*(1.-smoothstep(.5,1.4,soft)),one/share);
}

void fragment() {
	float cover=texture(chips,wp.xz*.171).r;
	float broad=texture(chips,wp.zx*.037).r;
	float grain=dot(texture(mineral,wp.xz*.62).rgb,vec3(.35,.45,.2));
	float sandy=COLOR.g;
	float worn=sandy*smoothstep(.7,.95,1.-abs(COLOR.a*2.-1.));
	float yard=sandy*(1.-smoothstep(.1,.15,abs(COLOR.a-.25)));
	// The rim breaks into clumps, the ground map shows between them.
	if(COLOR.r<(1.-sandy)*(cover*.45+broad*.4+grain*.2-.12))discard;
	float lump=blot(wp.xz*1.35)*.6+blot(wp.zx*3.4)*.4;
	if(COLOR.r<sandy*(.02+.4*mix(broad,cover,.5)+.5*lump*lump*worn+.22*mix(broad,cover,.55)*(1.-worn)+.2*(grain-.4)))discard;
	vec3 tar=vec3(.3,.272,.226)*(.72+.42*grain)*(.86+.3*broad);
	// Two wheel tracks are polished a little darker, dust lies between them.
	float track=smoothstep(.34,.1,abs(abs(COLOR.b-.5)*4.-1.));
	tar*=1.-.09*track;
	// Mended places: small angular slabs, a shade darker than the rest.
	float mend=slab(wp.xz,cover+lump*.6);
	float torn=texture(chips,wp.zx*.053+vec2(.71,.23)).r;
	tar*=1.-.13*mend*(1.-sandy);
	tar*=1.+.08*smoothstep(.45,.8,torn)*(1.-sandy);
	tar=mix(vec3(.075,.074,.076)*(.7+.6*grain),tar,COLOR.a);
	vec3 sand=mix(vec3(.375,.305,.2),vec3(.29,.245,.175),smoothstep(.35,.7,broad))*(.55+.75*grain)*(.8+.4*cover);
	// Two pressed wheel tracks, loose stones beside them, turf along the crown.
	float rut=worn*smoothstep(.52,.12,abs(abs(COLOR.b-.5)*4.-1.)+.3*(lump-.5));
	sand*=mix(1.+.1*worn,.6+.2*cover,rut);
	float stones=smoothstep(.5,.68,texture(mineral,wp.zx*1.27).g+.22*(lump-.5));
	sand=mix(sand,vec3(.43,.4,.35)*(.55+.8*grain),.6*stones*worn*(1.-.65*rut));
	vec2 small=pebble(wp.xz*13.,.34),large=pebble(wp.zx*6.1,.13);
	float laid=worn*(1.-.7*rut);
	sand*=1.-.25*laid*max(small.x,large.x);
	sand=mix(sand,mix(vec3(.2,.175,.135),vec3(.4,.36,.29),small.y)*(.6+.8*grain),.8*laid*small.x);
	sand=mix(sand,mix(vec3(.19,.17,.135),vec3(.36,.335,.28),large.y)*(.6+.8*grain),.8*laid*large.x);
	float turf=smoothstep(.15,.05,abs(COLOR.b-.5)+.2*(lump-.5))*smoothstep(.36,.6,blot(wp.xz*.43)*.45+lump*.55)*smoothstep(.3,.55,cover*.5+grain*.5+.35*(lump-.3))*worn;
	sand=mix(sand,vec3(.105,.135,.045)*(.6+.9*grain),.82*turf);
	// Rain stays in shallow hollows of the yard: dark damp ground round flat water.
	float hollow=yard*smoothstep(.3,.7,COLOR.r)*(blot(wp.xz*.31+vec2(3.1,.7))*.65+blot(wp.zx*.83)*.35);
	float damp=smoothstep(.6,.72,hollow+.06*(grain-.5));
	float water=smoothstep(.71,.735,hollow);
	sand*=mix(vec3(1.),vec3(.52,.5,.5),damp);
	sand=mix(sand,vec3(.1,.095,.085),.7*water);
	float blown=clamp(sandy+smoothstep(.62,.86,cover)*.22,0.,1.);
	vec3 c=mix(tar,sand,blown);
	// Dust and turf eat into the rim in clumps.
	float rim=1.-smoothstep(.05,.42+.5*cover,COLOR.r);
	c=mix(c,vec3(.33,.262,.182)*(.6+.7*grain),.8*rim*(1.-sandy));
	c=mix(c,vec3(.12,.135,.052)*(.7+.8*grain),.7*rim*rim);
	float wet=surface_state.x;
	float pool=smoothstep(.62,.8,cover+.12*rut*sandy)*wet*wet*COLOR.r;
	pool=max(pool,water*(1.-.8*smoothstep(.1,.5,surface_state.y)));
	c*=1.-.42*wet-.1*pool;
	vec2 slope=(texture(relief,wp.xz*.62).xy*2.-1.)*mix(.35,1.05-.35*rut,blown)*(1.-.8*pool);
	NORMAL=normalize((VIEW_MATRIX*vec4(normalize(vec3(slope.x,1.,-slope.y)),0.)).xyz);
	ALBEDO=c;
	SPECULAR=.18+.2*pool;
	ROUGHNESS=clamp(.92-.33*wet-.33*pool-.45*water,.12,.95);
}
