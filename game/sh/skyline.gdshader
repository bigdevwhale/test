shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
#include "seasons.gdshaderinc"
global uniform float night;
varying float top;
void vertex(){
	top=NORMAL.y;
}
void fragment(){
	vec3 tint=pow(clamp(COLOR.rgb,vec3(.0),vec3(1.)),vec3(2.2));
	vec3 light=vec3(.0);
	if(COLOR.a>.7){
		light=vec3(1.4,1.01,.625)*night;
		tint=vec3(.79,.76,.7);
	}else if(COLOR.a>.19){
		float glowing=step(COLOR.r,.433*night)*step(.26,COLOR.g);
		float hue=fract(COLOR.b*13.47+COLOR.r*9.38);
		tint=mix(vec3(.051,.079,.102),vec3(.172,.21,.241),hue);
		tint+=vec3(.085)*(1.-night);
		light=mix(vec3(.94,.541,.21),vec3(.58,.461,.349),hue)*glowing*night;
	}else{
		tint*=.906-.211*surface_state.x;
		tint=mix(tint,vec3(.722,.76,.82),surface_state.y*smoothstep(.57,.936,top));
	}
	ALBEDO=tint;
	EMISSION=light;
	ROUGHNESS=.956;
	RADIANCE=vec4(.0,.0,.0,.9);
}
