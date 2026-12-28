shader_type spatial;
// Long split-faced concrete courses beside the forest walk. The weathered top
// course is greyer than the pale ones below it, with damp runs on the face.
#include "seasons.gdshaderinc"
uniform sampler2D diffuse : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bump : hint_normal, filter_linear_mipmap_anisotropic;
varying vec3 normal_world;
void vertex(){ normal_world=MODEL_NORMAL_MATRIX*NORMAL; }
void fragment() {
	const vec2 size=vec2(2.38,.174);
	vec2 tiles=UV/size;
	float row=floor(tiles.y);
	tiles.x+=weather_seed(vec2(row,3.))*.21;
	vec2 local=(fract(tiles)-.5)*size;
	vec2 edge=size*.5-abs(local);
	float width=max(fwidth(UV.y),.0005);
	float fade=1.-smoothstep(.03,.1,width);
	float joint=max(1.-smoothstep(.004,.013+width,edge.y),.67*(1.-smoothstep(.003,.009+width,edge.x)));
	vec3 tex=texture(diffuse,UV*vec2(1.31,.93)).rgb;
	float broad=texture(diffuse,UV*vec2(.77,.09)+.31).g;
	float face=step(abs(normal_world.y),.6);
	float top_row=1.-smoothstep(.15,.2,UV.y);
	vec3 stone=pow(clamp(COLOR.rgb,vec3(0.),vec3(1.)),vec3(2.2))*clamp(.51+dot(tex,vec3(1.81)),.61,1.39);
	float streak=smoothstep(.17,.43,broad)*(1.-smoothstep(.1,.63,UV.y));
	stone*=mix(vec3(1.),vec3(.54,.555,.53),clamp(.71*top_row+.33*streak,0.,1.)*face);
	stone*=mix(vec3(.61,.62,.58),vec3(1.),face);
	stone*=1.-.73*joint*fade*face;
	vec3 n=texture(bump,UV*vec2(2.7,3.1)).xyz;
	n.xy=(n.xy-.5)*1.74+.5;
	n.y-=sign(local.y)*(1.-smoothstep(.003,.031,edge.y))*.27*fade*face;
	float white=frost_on(normal_world.y,.34+tex.g*.4);
	float damp=surface_state.x;
	ALBEDO=mix(stone*(1.-.37*damp),vec3(.735,.779,.823),white);
	NORMAL_MAP=clamp(n,vec3(.05),vec3(1.));
	NORMAL_MAP_DEPTH=mix(1.18,.3,white);
	ROUGHNESS=.9-.31*damp*(1.-white);
	AO=1.-.41*joint*fade*face;
	AO_LIGHT_AFFECT=.24;
}
