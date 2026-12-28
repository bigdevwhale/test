shader_type spatial;
// Fractured, differently coloured granite faces in world coordinates.
// Strong veins are continuous from one facet to the next.
uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D mineral : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : hint_normal, filter_linear_mipmap_anisotropic;
varying vec3 wp;
varying vec3 weights;
void vertex() {
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	weights=pow(abs(MODEL_NORMAL_MATRIX*NORMAL),vec3(3.));
	weights/=max(.001,dot(weights,vec3(1.)));
}
vec3 tri(sampler2D pic,vec3 q,vec3 weight){
	return texture(pic,q.yz).rgb*weight.x+texture(pic,q.xz).rgb*weight.y+texture(pic,q.xy).rgb*weight.z;
}
void fragment(){
	vec3 p=wp+vec3(.132*wp.z,.391*wp.x+.185*wp.z,.0);
	vec3 m=tri(mineral,p*.814,weights);
	float stone_lum=dot(vec3(.32,.54,.14),tri(stone,wp*.633,weights));
	float noise=dot(vec3(.26,.64,.1),m);
	float warm=smoothstep(.04,.211,stone_lum*.59+noise*.41);
	float strata=.24+abs(sin(p.y*8.01+stone_lum*8.))*0.16;
	vec3 flecks=tri(mineral,p*3.51,weights);
	float mica=dot(flecks,vec3(.25,.55,.20));
	vec3 rough=mix(vec3(.367,.356,.381),vec3(1.0,.95,.884),warm);
	float v=clamp(strata+stone_lum*2.09+noise*1.27+mica*.824,.204,1.247);
	ALBEDO=pow(clamp(COLOR.rgb,vec3(.0),vec3(1.)),vec3(2.2))*rough*v;
	NORMAL_MAP=tri(grain,p,weights);
	NORMAL_MAP_DEPTH=1.28;
	if(COLOR.a<.84){
		vec3 seams = tri(mineral, vec3(wp.x,wp.y*2.7+.427*wp.x+.198*wp.z,wp.z)*1.724,weights);
		float cut=.5+.5*sin(wp.y*61.16-6.02*wp.x+wp.z*8.15+seams.r*8.7);
		float light=smoothstep(.851,.98,cut);
		float deep=clamp(.142+.839*smoothstep(.015,.262,seams.r)+.592*mica,.0,1.43);
		vec3 scale = vec3(.383,.334,.427)+deep*vec3(.567,.654,.593);
		ALBEDO=pow(clamp(COLOR.rgb,vec3(.0),vec3(1.)),vec3(2.2))*scale*deep+.23*vec3(.446,.325,.157)*light*deep;
		NORMAL_MAP=tri(grain,p*2.175,weights);
		NORMAL_MAP_DEPTH=1.812;
	}
	ROUGHNESS=.843;
}
