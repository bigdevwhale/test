shader_type spatial;
#include "ground.gdshaderinc"
#include "relief.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D bark_depth : filter_linear_mipmap_anisotropic;
uniform sampler2D bark_ao : filter_linear_mipmap_anisotropic;
uniform sampler2D bark_rough : filter_linear_mipmap;
uniform sampler2D white_bark : source_color, filter_linear_mipmap_anisotropic;
uniform vec2 near_fade=vec2(-2.,-1.);
uniform vec2 far_fade=vec2(1e6,2e6);
uniform int species=0;
uniform int preview=0;
uniform float bark_light=1.;
varying float keep_in;
varying float keep_out;
varying float above_earth;
varying float lime_line;
varying float top_facing;
varying float variety;
varying vec3 location;
varying float bough;

void vertex(){
	vec3 o=MODEL_MATRIX[3].xyz;
	float d=distance(o.xz,MAIN_CAM_INV_VIEW_MATRIX[3].xz);
	keep_in=smoothstep(near_fade.x,near_fade.y,d);
	keep_out=1.-smoothstep(far_fade.x,far_fade.y,d);
	float g=textureLod(noise_tex,o.xz*.004-TIME*.012,0.).r;
	float ph=o.x*.21+o.z*.17;
	if(preview==0){
		vec3 gust=vec3(sin(TIME*.9+ph),.0,cos(TIME*.75+ph*1.3));
		VERTEX+=gust*.16*g*COLOR.a*(.297+1.55*surface_state.w);
	}
	location=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	above_earth=location.y-o.y;
	if(preview==0 && above_earth<.47 && d<46.){
		float correction=clamp(hgt(location.xz)-o.y,-.32,.32);
		float off=correction*(1.-smoothstep(.0,.47,above_earth));
		VERTEX.y+=off/max(.1,length(MODEL_MATRIX[1].xyz));
		location.y+=off;
	}
	// Birch boughs are brown: canopy.py darkens them and the thin top of the stem.
	bough=species==0 ? (1.-smoothstep(.62,.88,COLOR.r))*max(smoothstep(1.9,3.1,above_earth),smoothstep(.38,.62,distance(location.xz,o.xz))) : .0;
	top_facing=normalize(MODEL_NORMAL_MATRIX*NORMAL).y;
	variety=INSTANCE_CUSTOM.x;
	lime_line=INSTANCE_CUSTOM.w>.5 && INSTANCE_CUSTOM.w<1.5 ? 1.415+.31*variety-above_earth : -1.;
	if(keep_in<=.0||keep_out<=.0)VERTEX=vec3(.0);
	// The lower boughs of limbed-up street spruces are sawn off at the trunk.
	if(INSTANCE_CUSTOM.w>1.5 && above_earth<2.6 && distance(location.xz,o.xz)>length(MODEL_MATRIX[1].xyz)*mix(.7,.32,smoothstep(.06,.42,above_earth)))VERTEX=vec3(uintBitsToFloat(0x7fc00000u));
}

float bark_value(vec2 q){
	return dot(texture(white_bark,q).rgb,vec3(.278,.585,.137));
}

void fragment(){
	float screen=fract(ign(FRAGCOORD.xy)+(abs(PROJECTION_MATRIX[3].w)<.001?foliage_phase:.0));
	if(screen>=keep_out || screen<1.-keep_in)discard;
	float dist=length(VERTEX);
	vec2 uv=UV+vec2(.429,.781)*variety;
	vec2 dx=dFdx(uv),dy=dFdy(uv);
	if(dist<13. && above_earth<6. && preview==0){
		vec3 view=vec3(dot(TANGENT,VIEW),dot(NORMAL,VIEW),dot(BINORMAL,VIEW));
		float thick=species==0?.014:(species==1?.053:.037);
		uv=relief_projection(bark_depth,uv,dx,dy,view,thick,dist);
	}
	vec3 grain=textureGrad(tex,uv,dx,dy).rgb;
	vec2 relief=textureGrad(nrm,uv,dx,dy).rg-.5;
	float h=textureGrad(bark_depth,uv,dx,dy).r;
	float shade=textureGrad(bark_ao,uv,dx,dy).r;
	float soil=1.-smoothstep(-.012,.338,above_earth-.159*surface_state.y+.092*(h-.51));
	float rough=textureGrad(bark_rough,uv,dx,dy).r;
	float folds=texture(noise_tex,location.xz*.15+location.y*.034).r;
	float blotch=texture(noise_tex,location.xy*.371+location.z*.119).r;
	float dark=1.-smoothstep(.01,.85,above_earth+.173*(h-.51));
	vec3 bark=grain*bark_light*clamp(COLOR.rgb,vec3(.0),vec3(1.));
	bark*=.988+.243*(folds-.5)+.182*(variety-.5);
	if(species==0){
		// In silver birch the white paper peels in horizontal strips. Sample
		// its own luminance gradient, reserving deep grooves for the dark base.
		vec2 q=UV*vec2(1.,.876)+vec2(1.372,.411)*variety;
		vec3 paper=texture(white_bark,q).rgb;
		float torn=smoothstep(.15,.792,above_earth-.568*folds-.253*blotch);
		torn*=.719+.28*smoothstep(.097,.438,h+.158*paper.g);
		torn*=1.-.86*bough;
		bark=mix(bark*mix(.68,.52,bough),paper*vec3(.906,.942,.971),torn);
		if(dist<18.){
			vec2 sx=vec2(.0022,.0);
			vec2 rip=vec2(bark_value(q-sx)-bark_value(q+sx),
				bark_value(q+sx.yx)-bark_value(q-sx.yx));
			relief=mix(relief,relief*.191+rip*.349,torn);
		}
	}
	float wet=preview==0?surface_state.x:.0;
	float snow=preview==0?surface_state.y:(preview==2?1.:.0);
	float frost=top_facing+.154*(blotch-.5)+.124*(h-.5);
	float cap=smoothstep(.184,.719,frost)*snow;
	float mottled=texture(noise_tex,location.xy*2.39+location.z*.997).r;
	float moss=dark*smoothstep(.343,.788,.267*blotch+.317*h+.416*mottled);
	bark=mix(bark,vec3(.087,.114,.036)*(.51+shade*.793),.661*moss);
	float coat=smoothstep(-.037,.041,lime_line+.187*(h-.433)+.045*(mottled-.5));
	coat*=smoothstep(.081,.29,.41*shade+.434*h+.091*blotch);
	bark=mix(bark,vec3(.572,.54,.495)*(.587+.289*shade+.435*h),coat);
	vec3 raw=bark*mix(vec3(1.),vec3(.836,.843,.771),dark)*(1.-.328*wet);
	vec3 snow_colour=vec3(.729,.774,.838)*(.817+.291*mottled+.113*h);
	ALBEDO=mix(raw,snow_colour,cap)*(1.-.546*soil);
	AO=clamp((.56+.443*shade)*(1.-.274*dark),.25,1.);
	AO_LIGHT_AFFECT=.339;
	NORMAL_MAP=vec3(.5+relief,1.);
	NORMAL_MAP_DEPTH=(1.-cap*.711-coat*.143)*(species==3?.871:1.021);
	ROUGHNESS=clamp(mix(rough-.313*wet,.827,cap),.272,1.);
	SPECULAR=.077+.096*wet;
	RADIANCE=vec4(.0,.0,.0,.948-.182*wet);
}
