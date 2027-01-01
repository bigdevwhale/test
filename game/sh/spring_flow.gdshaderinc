// Horizontal throw, vertical drop and internal radius of the outlet in metres.
// The transit time is exact for an initially horizontal jet. Each point sees
// the same disturbance with the delay of the parcel travelling through it.
uniform vec3 discharge = vec3(.401,1.264,.021);

float spring_flight() {
	return sqrt((2./9.81)*discharge.y);
}

float spring_open() {
	return 1.-smoothstep(.027,.345,season_mix.w);
}

vec2 spring_wobble(float t,float clock) {
	float birth=clock-spring_flight()*t;
	vec2 sway=sin(vec2(17.37,20.23)*birth+vec2(.31,2.4));
	sway+=.51*sin(vec2(43.55,36.73)*birth+vec2(1.34,.0));
	sway+=.26*sin(vec2(72.49,58.17)*birth);
	sway+=.348*sin(vec2(119.,97.3)*birth+1.4*sway);
	return discharge.z*t*t*.329*sway;
}

vec3 spring_axis(float t,float clock) {
	vec2 sway=spring_wobble(t,clock);
	return vec3(sway.x,-discharge.y*t*t,discharge.x*t+sway.y);
}

float spring_radius(float t) {
	float speed=length(vec2(discharge.x,2.*discharge.y*t));
	return discharge.z*sqrt(discharge.x/speed);
}

// Broad reflection from the upper sky, cut by foliage and the shaded
// underside of the parapet. Direction is in world space.
vec3 spring_sky(vec3 ray,float dark) {
	float cover=weather_state.x;
	vec3 canopy=mix(vec3(.104,.145,.096),vec3(.074,.118,.145),cover);
	vec3 sky=mix(vec3(.744,1.084,1.506),vec3(.682,.761,.834),cover);
	vec3 dome=mix(canopy,sky,.074+.926*smoothstep(-.013,.493,ray.y));
	dome*=.29+.71*smoothstep(-.687,.091,ray.y);
	vec3 dusk=vec3(.014,.026,.057)*(.68+.32*ray.y);
	return mix(dome,dusk,dark);
}

vec3 spring_limit(vec3 light,float ceiling) {
	float lum=max(max(light.r,light.g),light.b);
	return light/(1.+max(.0,lum-.61)/ceiling);
}
