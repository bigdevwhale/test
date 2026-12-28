// Spring, summer, autumn, winter. These are continuous during transitions.
global uniform vec4 season_mix;
// Cloudiness, rainfall, snowfall, fog.
global uniform vec4 weather_state;
// Retained moisture, snow on the ground, ice, wind.
global uniform vec4 surface_state;

float frost_on(float up,float grain) {
	return smoothstep(.32,.68,up+(grain-.5)*.24)*smoothstep(.085,.724,surface_state.y+(grain-.5)*.27);
}
vec3 season_grass(vec3 c,float big_patch){
	vec3 green=c*vec3(1.09,1.228,1.179)+vec3(.007,.009,.001);
	vec3 autumn=mix(c*vec3(1.07,.914,.812),vec3(.248,.162,.062),
		.12+.774*smoothstep(.262,.732,big_patch));
	c=mix(c,green,season_mix.x);
	c=mix(c,autumn,season_mix.z);
	return mix(c,vec3(.148,.107,.067),season_mix.w*.72);
}

float weather_seed(vec2 i) {
	vec3 v=fract(i.xyx*vec3(.10319,.1031,.09739));
	v+=dot(v,v.zxy+33.33);
	return fract((v.x+v.z)*v.y);
}

