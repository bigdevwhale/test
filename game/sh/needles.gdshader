shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "seasons.gdshaderinc"
global uniform vec4 daylight_sun;
global uniform float night;
global uniform float foliage_phase;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform bool fine;
uniform bool pine;
uniform float radius=5.;
uniform float inner=2.;
varying float chill;
varying float density;
varying float sky;
varying float seed;
varying float maturity;
varying float load_;
varying float type;
varying vec3 spot;
varying vec2 cell;
// The tint of the whole tree, shared with leaf.gdshader.
instance uniform float tree_hue=.5;
// Boughs of a limbed-up street tree start above this height.
instance uniform float lowest=-10000.;
varying vec3 breadth;
varying vec3 axis;

// Rounded mass of a spray: its opacity over a few neighbouring twigs.
float mound(vec2 p,float lod){
	return textureLod(tex,(cell+clamp(p,vec2(.03),vec2(.97)))*.5,lod).a;
}

void vertex(){
	vec3 p=MODEL_MATRIX[3].xyz;
	vec3 scale=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec3 up=vec3(MODEL_MATRIX[0].y,MODEL_MATRIX[1].y,MODEL_MATRIX[2].y)/max(scale,vec3(.001));
	float reach=distance(MAIN_CAM_INV_VIEW_MATRIX[3].xyz,p);
	density=INSTANCE_CUSTOM.x;
	seed=INSTANCE_CUSTOM.y;
	maturity=INSTANCE_CUSTOM.w;
	type=COLOR.r;
	chill=surface_state.y;
	float pick=floor(seed*3.999);
	cell=vec2(mod(pick,2.),floor(pick*.5));
	load_=0.;
	if(type>.73){
		// Snow lies on level boughs only. It slides off a drooping tip.
		float level=smoothstep(.42,.86,up.z);
		load_=level*smoothstep(.18,.74,chill)*smoothstep(.21,.72,INSTANCE_CUSTOM.z+.31*seed);
		float swell=mound(UV,5.4);
		float depth=smoothstep(.13,.57,swell)*(.021+.027*seed)*load_;
		VERTEX+=up/max(scale,vec3(.001))*(depth+.002);
		if(load_<.06)VERTEX=vec3(.0);
	}
	float wind=surface_state.w;
	VERTEX.xz+=vec2(.024,.012)*VERTEX.y*sin(3.21*TIME+dot(p,vec3(.83,.72,.67)))*wind;
	spot=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	sky=dot(up,NORMAL);
	breadth=normalize((MODELVIEW_MATRIX*vec4(1.,.0,.0,.0)).xyz);
	axis=normalize((MODELVIEW_MATRIX*vec4(.0,1.,.0,.0)).xyz);
	if(reach>(fine?inner:radius)+.89 || p.y<lowest+.45*seed)VERTEX=vec3(.0);
}

void fragment(){
	float dist=length(VERTEX);
	float tip=1.-smoothstep(fine?inner*.651:radius*.68,fine?inner:radius,dist);
	// Sprays brushing the lens dissolve before a single one can fill the view.
	float fade=smoothstep(.31,.49,dist);
	float keep=tip*fade;
	float dither=fract(52.9829*fract(dot(FRAGCOORD.xy,vec2(.06711,.00584))));
	if(keep<.999 && fract(foliage_phase+dither)>=keep)discard;
	vec3 c;
	vec3 normal=NORMAL;
	float cold=0.;
	if(type>.73){
		float crumb=texture(noise_tex,spot.xz*4.1+spot.y*2.7).r;
		float grain=texture(noise_tex,spot.xz*17.3-spot.y*11.9).r;
		float drift=texture(noise_tex,spot.xz*1.37+spot.y*.83).r;
		float mass=mound(UV,4.1);
		// Separate pads, broken by gaps where a gust has shaken the twigs.
		float body=mass+.41*(crumb-.5)+.23*(grain-.5)+.76*(drift-.5);
		float edge=mix(.69,.419,load_);
		if(body<edge+.07*(dither-.5))discard;
		float round_=smoothstep(-.06,.57,body-edge);
		// The side of a clump turns down towards the needles.
		const float e=.047;
		vec2 slope=vec2(mound(UV+vec2(e,.0),5.)-mound(UV-vec2(e,.0),5.),mound(UV+vec2(.0,e),5.)-mound(UV-vec2(.0,e),5.));
		vec3 zenith=VIEW_MATRIX[1].xyz;
		normal=normalize(zenith-(breadth*slope.x-axis*slope.y)*2.91+VIEW_MATRIX[0].xyz*.9*(crumb-.5)+VIEW_MATRIX[2].xyz*.9*(grain-.5));
		// Thin rims let the dark needles through. The crest is brightest.
		c=mix(vec3(.551,.603,.659),vec3(.853,.871,.894),round_)*(.851+.22*grain);
		cold=1.;
		AO=(.61+.39*density)*(.73+.27*round_);
	}else{
		vec4 t;
		if(type>.45){
			// Separate needles in front of the photographed spray.
			vec2 q=vec2(COLOR.g,UV.x);
			t=vec4(mix(vec3(.052,.079,.017),vec3(.139,.187,.041),q.x*(.55+.45*q.y)),1.);
			if(type<.6)t.rgb=mix(vec3(.071,.041,.021),vec3(.123,.071,.034),COLOR.g);
		}else{
			t=texture(tex,(cell+UV)*.5);
			vec2 px=fwidth(UV)*512.;
			float mip=max(0.,log2(max(.001,max(px.x,px.y))));
			t.a*=1.+min(4.,mip)*.196;
			if(t.a<.431)discard;
		}
		// The same chain of tints as the cards of the next tier.
		c=t.rgb*(pine?vec3(.5,.66,.58):vec3(.4,.6,.62));
		c=mix(c,vec3(dot(c,vec3(.213,.715,.072))),.218);
		c*=mix(vec3(.877,.941,.921),vec3(1.027,1.021,.974),seed);
		c*=mix(vec3(.838,.891,.974),vec3(1.011,1.014,.987),density);
		c*=mix(vec3(.819,.871,.871),vec3(1.103,1.063,.969),tree_hue);
		c*=mix(vec3(.861,1.,1.187),vec3(1.043,1.,.893),tree_hue);
		c*=(.574+.479*density)*(.93+.21*maturity);
		float light=dot(t.rgb,vec3(.2126,.7152,.0722));
		float top=clamp(sky*.5+.5,.0,1.);
		float dust=texture(noise_tex,spot.xz*3.1+spot.y*2.3).r;
		// Rime on the tips. Shaded wood and the inner needles stay dark.
		float pile=light*2.3+.52*top+.61*(dust-.5)+.26*seed;
		cold=smoothstep(.61,1.31,pile)*smoothstep(.06,.71,chill)*.63;
		c*=1.-surface_state.x*.147;
		c=mix(c,vec3(.612,.667,.717)*(.71+.35*density),cold);
		normal=normalize(NORMAL+VIEW_MATRIX[1].xyz*.37);
		AO=.55+.45*density;
	}
	NORMAL=normal;
	AO_LIGHT_AFFECT=.12;
	SPECULAR=.0;
	ROUGHNESS=mix(.823-.21*surface_state.x,.87,cold);
	ALBEDO=c;
	RADIANCE=vec4(.0,.0,.0,1.);
	BACKLIGHT=vec3(.71,.78,.42)*(type>.73?.12:.41*(1.-cold*.73));
	// Match the skylight scattered among the sprays of leaf.gdshader.
	float daylight=(1.-night)*smoothstep(-.074,.167,daylight_sun.y);
	vec3 bounce=mix(vec3(.789,.857,1.034),vec3(1.018,.963,.819),daylight_sun.w);
	EMISSION=c*bounce*daylight*mix(.227,.074,cold)*(1.-.317*weather_state.y);
}

void light(){
	float nl=dot(NORMAL,LIGHT);
	float forward=max(.0,-dot(VIEW,LIGHT));
	forward*=forward;
	float wrap=max(.0,nl*.873+.127)*.87;
	float transmit=max(.0,.153-nl)*(.414+.857*forward*forward);
	DIFFUSE_LIGHT+=LIGHT_COLOR*(ATTENUATION/PI)*(wrap+BACKLIGHT*transmit);
}
