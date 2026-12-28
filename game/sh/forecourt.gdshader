shader_type spatial;
// Rusty concrete bricks of a private forecourt, 20 by 10 cm, tinted by the
// vertex colour. Rain and snow follow game/sh/gate_paving.gdshader.
#include "res://game/sh/seasons.gdshaderinc"
#include "res://game/sh/rain.gdshaderinc"

uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D chips : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D snow : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 wp;

void vertex() {
	// In winter the ground map with its bank of snow covers the tiles.
	VERTEX.y-=.15*smoothstep(.15,.6,surface_state.y);
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	float cover=texture(chips,wp.xz*.202).r;
	vec3 grain=texture(stone,wp.xz*.712).rgb;
	float variance=clamp(dot(grain,vec3(.39,.42,.19))-.117,-.114,.316);
	vec2 tile=UV/vec2(.2,.1);
	tile.x+=.5*mod(floor(tile.y),2.);
	vec2 index=floor(tile);
	vec2 q=fract(tile);
	vec2 joints=min(q,1.-q)*vec2(.2,.1);
	// Each direction keeps its joints as long as it is resolved on the screen.
	vec2 aa=clamp(.5*fwidth(UV),vec2(.0006),vec2(.2));
	vec2 line=(1.-smoothstep(max(.0055-aa*.5,vec2(0.)),.0055+aa,joints))*clamp(.0075/aa,0.,1.);
	float fade=1.-smoothstep(.03,.11,max(aa.x*.5,aa.y));
	float mortar=max(line.x,line.y);
	// Bricks of two firings are laid at random.
	vec3 c=pow(clamp(COLOR.rgb,vec3(0.),vec3(1.)),vec3(2.2));
	c*=mix(vec3(1.),mix(vec3(.74,.66,.62),vec3(1.16,1.2,1.22),weather_seed(index+3.7)),fade);
	// Batches of a slightly different firing, a few bricks across.
	c*=mix(vec3(.93,.9,.88),vec3(1.05,1.06,1.07),weather_seed(floor(index/vec2(4.,6.))+11.3));
	c*=.96+variance+.14*(cover-.5);
	c*=1.-.55*mortar;
	float wet=surface_state.x;
	float pool=smoothstep(.625,.831,cover)*wet*wet*(1.-mortar);
	float frost=surface_state.y;
	vec2 slope=(texture(relief,wp.xz*.841).xy*2.-1.)*.4;
	float rough=.84+.1*variance;
	float gloss=.163;
	c*=1.-wet*.325-.116*pool;
	slope*=1.-.229*wet-.705*pool;
	rough-=wet*.386+.291*pool;
	gloss+=.105*wet+.098*pool;
	if(wet>.015 && weather_state.y>.012) {
		vec4 impacts=rain_impacts(wp.xz,length(VERTEX),TIME);
		float strength=mix(.102,.948,pool)*(1.-frost);
		slope+=impacts.xy*vec2(1.,-1.)*strength;
		EMISSION=caught_light(impacts,strength);
	}
	float thick=clamp(frost*(.89+.31*(cover-.58)+.257*mortar),0.,1.);
	c=mix(c,texture(snow,UV*.219).rgb*vec3(1.46,1.58,1.674),thick);
	slope*=1.-.6*thick;
	rough=mix(rough,.913,thick);
	NORMAL=normalize((VIEW_MATRIX*vec4(normalize(vec3(slope.x,1.,-slope.y)),0.)).xyz);
	ALBEDO=c;
	SPECULAR=mix(gloss,.127,thick);
	ROUGHNESS=clamp(rough,.097,.948);
}
