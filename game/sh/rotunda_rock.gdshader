shader_type spatial;
#include "res://game/sh/seasons.gdshaderinc"
uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D mineral : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D snow_02_n : hint_normal, filter_linear_mipmap;
uniform float foot = 0.;
varying vec3 wp;
varying vec3 weights;

void vertex() {
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	weights=pow(abs(MODEL_NORMAL_MATRIX*NORMAL),vec3(3.));
	weights/=max(dot(weights,vec3(1.)),.001);
}

vec3 grains(sampler2D pic,vec3 p){
	return texture(pic,p.yz).rgb*weights.x+texture(pic,p.xz).rgb*weights.y+texture(pic,p.xy).rgb*weights.z;
}

vec2 veins(vec2 p){
	// Distances to two neighbouring breaks. Skew the lattice along the
	// bedding so the channels converge in short slanted strokes.
	vec2 cell=floor(p);
	vec2 local=fract(p);
	float a=4.;
	float b=4.;
	for(int j=-1;j<2;j++){
		for(int i=-1;i<2;i++){
			vec2 off=vec2(float(i),float(j));
			vec2 point=vec2(weather_seed(cell+off),weather_seed(cell+off+vec2(2.41,88.83)));
			vec2 q=off+.13+.74*point-local;
			float d=dot(q,q);
			b=min(b,max(a,d));
			a=min(a,d);
		}
	}
	float k=sqrt(b)-sqrt(a);
	return vec2(k,a);
}

void fragment() {
	vec3 local=wp-vec3(410.729,foot,-289.256);
	float elev=local.y;
	vec3 al=grains(stone,wp*.643);
	vec3 m=grains(mineral,wp*1.77);
	vec3 detail=grains(mineral,wp*4.77);
	float fine=dot(detail,vec3(.279,.573,.148));
	float fleck=dot(m,vec3(.301,.527,.172));
	float variation=dot(al,vec3(.31,.52,.17));
	float grit=.39*variation+.46*fleck+.15*fine;
	vec2 chip=vec2(dot(local.xz,vec2(.738,.651))-.212*elev,elev+.244*local.x+.167*local.z);
	vec2 cells=chip*vec2(5.18,10.36)+vec2(.721,.053)+.284*(m.xy-.216)+.098*(detail.zy-.183);
	vec2 delta=veins(cells);
	float aa=min(.112,.57*fwidth(delta.x));
	float nearby=1.-smoothstep(8.,18.,length(VERTEX));
	float depth=(1.-smoothstep(.019-aa,.047+aa,delta.x))*nearby;
	float bevel=(1.-smoothstep(.052,.109+aa,delta.x))*nearby;
	float veil=smoothstep(.112,.193,grit);
	float tear=(.287+.636*veil)*depth;
	vec3 paint=pow(COLOR.rgb,vec3(2.2));
	vec3 colour=paint*clamp(.441+1.84*grit+.29*delta.y,.516,1.52);
	colour*=.947-.469*tear+.216*bevel;
	colour+=vec3(.056,.061,.061)*smoothstep(.211,.443,fine)*(.437+veil*.576);
	colour*=.751+.249*smoothstep(-.02,.246,elev);
	float rain=surface_state.x;
	vec3 bump=grains(grain,wp*1.867);
	// Screen derivatives recover the actual planes of the fractured stone.
	vec3 plane=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	plane*=sign(dot(plane,NORMAL));
	vec3 normal=normalize(mix(NORMAL,plane,.327));
	float relief=.0119*fleck-.0051*tear+.0021*bevel;
	vec3 vx=dFdx(VERTEX),vy=dFdy(VERTEX);
	vec3 a=cross(vy,normal),b=cross(normal,vx);
	float det=dot(vx,a);
	vec3 grade=dFdx(relief)*a+dFdy(relief)*b;
	NORMAL=normalize(max(abs(det),.00000003)*normal-sign(det)*grade);
	float up=dot(normal,VIEW_MATRIX[1].xyz);
	float frost=frost_on(up,clamp(fleck*2.519,.0,1.));
	NORMAL_MAP=mix(bump,texture(snow_02_n,wp.xz*.522).rgb,frost);
	NORMAL_MAP_DEPTH=mix(.907+nearby*.411,.64,frost);
	ALBEDO=mix(colour*(1.-rain*.244),vec3(.731,.777,.823),frost);
	AO=1.-.336*tear;
	ROUGHNESS=mix(.859-.216*rain,.814,frost);
	SPECULAR=.163+.075*rain;
	RADIANCE=vec4(0.,0.,0.,.917);
}
