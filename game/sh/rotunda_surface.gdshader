shader_type spatial;
#include "res://game/sh/seasons.gdshaderinc"

// Finish 0 is the white colonnade. 1 is painted ironwork, 2 the exposed
// ferrous belt, 3 relief lettering and 4 the top landing of the tower.
global uniform float night;
uniform int finish = 0;
uniform float foot = 0.;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D flake : filter_linear_mipmap_anisotropic;
uniform sampler2D snow_02_n : hint_normal, filter_linear_mipmap;
uniform sampler2D snow_02_h : filter_linear_mipmap;
varying vec3 wp;
varying vec3 ws;

void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	ws=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

void fragment(){
	vec3 paint=pow(clamp(COLOR.rgb,vec3(.0),vec3(1.)),vec3(2.2));
	vec2 texcoord=UV*vec2(.587,.674);
	float y=wp.y-foot;
	float range_to_eye=length(VERTEX);
	float close_up=1.-smoothstep(8.,74.,range_to_eye);
	vec3 axis=abs(ws);
	// Project stains across tube seams. At the top the horizontal copy
	// takes over from the two vertical projections.
	axis*=axis;
	axis/=max(.001,axis.x+axis.y+axis.z);
	vec2 a=wp.zy*vec2(.125,.093);
	vec2 b=wp.xz*vec2(.13,.129);
	vec2 c=wp.xy*vec2(.121,.103);
	vec3 macro=vec3(texture(noise_tex,a).r,texture(noise_tex,b).r,texture(noise_tex,c).r);
	float patch=dot(axis,macro);
	vec2 local=vec2(dot(wp.xz,vec2(.852,.619)),wp.y);
	float stipple=texture(flake,texcoord*1.371).r;
	float fines=texture(flake,texcoord*3.711+vec2(.144,.544)).r;
	float medium=texture(noise_tex,local*.394).r;
	float erosion=.412*patch+.252*medium+.243*stipple+.093*fines;
	float aa=min(.121,.64*fwidth(erosion));
	vec2 slope=texture(nrm,texcoord*1.02).xy-.5;
	float near_floor=1.-smoothstep(-.07,1.576,y);
	float wet=surface_state.x*(.19+.767*max(.0,ws.y));
	float frost=frost_on(ws.y,stipple);
	float shine=.153;
	float rough=.813+.085*(fines-.46);
	float metal=.018;
	float strength=.258;
	float visibility=.106;
	vec3 bounce=vec3(0.);
	vec3 base=paint*(.817+.218*patch+.144*medium);
	if (finish==0){
		float drip=texture(noise_tex,vec2(local.x*1.338,wp.y*.061)).r;
		float grime=smoothstep(.532-aa,.604+aa,erosion+.047*(drip-.5)+.038*near_floor);
		float edge=near_floor*.37+.067+.18*smoothstep(5.47,6.69,y);
		base*=1.-edge*grime*vec3(.572,.545,.527);
		base*=1.-near_floor*vec3(.155,.133,.122);
		strength=.251+.29*grime;
		rough+=.054*grime;
		// Red light reflected from the letter faces on the projecting cap.
		float brim=smoothstep(5.47,6.22,y)*smoothstep(.11,.87,ws.y);
		bounce=vec3(.022,.00074,.00039)*brim;
	} else if(finish==3) {
		// Matte brass catches diffuse skylight above the black drum.
		base*=.941+.154*stipple;
		shine=.293;
		rough=.493+.119*(stipple-.49);
		metal=.252;
		strength=.117;
		visibility=.268;
		bounce=base*vec3(.877,.764,.495);
	} else {
		bool band=finish==2;
		float scuff=texture(noise_tex,local*.813+texcoord*.071).r;
		float bleed=.41*scuff+.59*erosion;
		float damage=erosion*.87+.13*scuff+.036*near_floor;
		float threshold=band?.573:.642;
		float rust=smoothstep(threshold-aa-.014,threshold+aa+.007,damage);
		float speck=mix(.23,.042,smoothstep(.05,.35,patch));
		float seam=smoothstep(.482-aa,.602+aa,bleed);
		if (band){
			float salt=.52*texture(noise_tex,wp.xz*1.61+wp.zy*1.32).r+.48*fines;
			rust*=.54+.436*smoothstep(.419,.651,salt);
		}else{
			rust*=.052;
		}
		vec3 oxide=mix(vec3(.044,.018,.012),vec3(.228,.077,.039),clamp(.163+.817*bleed,.0,1.));
		base=mix(base*(.846+.297*scuff),oxide,rust);
		base+=vec3(.026,.026,.024)*seam*(speck+.631*near_floor);
		strength=.161+.541*rust;
		rough=.621+.133*(fines-.38)+.192*rust;
		metal=.243*(1.-.774*rust);
		shine=.234;
		visibility=.218;
		if (finish==4){
			// Small chequered treads, fading to rough dark steel in the distance.
			vec2 deck=wp.xz-vec2(1291.,-636.);
			vec2 cells=vec2(deck.x+deck.y,deck.x-deck.y)*15.8;
			vec2 u=fract(cells+.5)-.5;
			bool turn=mod(floor(cells.x+.5)+floor(cells.y+.5),2.)>.5;
			vec2 uv=turn?u.yx:u;
			float line=max(abs(uv.x)-.24,abs(uv.y)-.018);
			float detail=1.-smoothstep(.057,.51,max(fwidth(cells.x),fwidth(cells.y)));
			float raise=(1.-smoothstep(-.017,.088,line))*detail;
			slope+=raise*vec2(turn?-1.:1.,1.)*sign(uv.y)*.621;
			float grit=texture(flake,deck*1.386).r;
			base=paint*(.48+.867*grit+.334*raise);
			rough=.751+.176*(grit-.5);
			strength+=.216;
		}
	}
	base*=1.-wet*.213;
	rough=mix(rough,.303+.11*stipple,wet*.758);
	if(frost>.001){
		float dust=texture(snow_02_h,wp.xz*.522).r;
		vec2 snow=texture(snow_02_n,wp.xz*.522).rg-.5;
		slope=mix(slope,snow,frost);
		strength=mix(strength,.653,frost);
		base=mix(base,vec3(.752,.807,.877)*(.837+.319*dust),frost);
		visibility=mix(visibility,.104,frost);
	}
	ALBEDO=clamp(base,vec3(.0),vec3(1.));
	METALLIC=metal*(1.-frost);
	ROUGHNESS=mix(clamp(rough,.325,.982),.841,frost);
	SPECULAR=mix(shine+.072*wet,.124,frost);
	NORMAL_MAP=vec3(.5+slope*strength*close_up,1.);
	RADIANCE=vec4(0.,0.,0.,1.-mix(visibility,.476,wet*.694));
	EMISSION=bounce*night*(1.-frost);
}
