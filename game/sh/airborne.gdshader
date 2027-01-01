shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never;

#include "seasons.gdshaderinc"
global uniform vec4 daylight_sun;
// x = daytime pollen, y = night in a summer wood.
uniform vec2 strength=vec2(0.);
varying flat float kind;
varying flat float amount;
varying flat vec3 tone;

void vertex(){
	vec4 id=INSTANCE_CUSTOM;
	float wind=surface_state.w;
	float seed=id.x*6.283185;
	float t=TIME*(.713+.597*id.z)+seed*3.4;
	float age=fract(TIME*(.062+.146*wind+.048*id.x)+id.z);
	float alive=smoothstep(.0,.163,age)*(1.-smoothstep(.782,1.,age));
	vec3 anchor=MODEL_MATRIX[3].xyz;
	kind=id.y;
	float roll=t*.71+.513*sin(.751*t);
	float diameter=.011+.012*id.z;
	if(strength.y>.0){
		kind=1.;
		anchor+=vec3(.633*cos(1.32*t)+.221*sin(2.84*t),-.398+.325*sin(1.5*t+seed),.716*sin(1.14*t+seed));
		float flash=smoothstep(-.293,1.,sin(2.34*t+seed+.718*cos(t*.93)));
		amount=id.w*strength.y*flash*flash;
		diameter=.139+.047*id.x;
		tone=vec3(3.84,3.073,.781);
	} else {
		if(kind>.5){
			// A small knot of gnats making quick turns over sheltered water.
			anchor+=vec3(.137*sin(6.11*t)+.053*sin(14.61*t+seed),.171*cos(6.57*t)+.074*sin(8.013*t),.161*cos(5.41*t+seed));
			anchor.xz+=wind*vec2(.41,.21)*cos(1.647*t+seed);
			diameter=.012+.005*id.x;
			alive=.44+.56*abs(cos(2.4*t+seed));
		} else {
			vec2 drift=(age-.5)*vec2(2.85,1.58)*(.718+1.83*wind);
			anchor.xz+=drift+vec2(.315*sin(t+seed)+.072*sin(3.13*t),.302*cos(.86*t));
			anchor.y+=.179*cos(1.967*t+seed)+.207*sin(.684*t)-.628*(age-.5);
			if(kind>.2)diameter=.028+.018*id.x;
		}
		vec3 view=normalize(anchor-CAMERA_POSITION_WORLD);
		float facing=max(0.,dot(view,daylight_sun.xyz));
		float gleam=(.14+.732*pow(facing,4.))*daylight_sun.w;
		amount=strength.x*alive*(.433+gleam)*(.766+.234*sin(2.11*t));
		tone=mix(vec3(.868,.629,.338),vec3(1.872,1.57,.96),gleam);
	}
	float dist=distance(anchor,CAMERA_POSITION_WORLD);
	amount*=smoothstep(.684,1.481,dist)*(1.-smoothstep(4.628,8.243,dist));
	vec2 local=mat2(vec2(cos(roll),sin(roll)),vec2(-sin(roll),cos(roll)))*VERTEX.xy;
	// World-space centre, with only the tiny plume facing the camera.
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],vec4(anchor,1.));
	VERTEX=vec3(local*diameter,0.);
}

void fragment(){
	vec2 p=UV*2.-1.;
	float d=dot(p,p);
	float a=exp(-d*4.64);
	if(kind>.87){
		a=exp(-d*84.)+.274*exp(-d*6.24);
	} else if(kind>.5){
		a=.92*exp(-dot(p*vec2(.763,1.66),p*vec2(.763,1.66))*3.27);
	} else if(kind>.2){
		// A tawny seed hanging from an off-centre, translucent fan.
		vec2 knot=(p-vec2(-.21,.348))*vec2(3.7,2.43);
		a=exp(-dot(knot,knot)*2.91);
		float fan=length(p*vec2(.82,1.24)+vec2(.0,.158));
		float fibres=.63+.37*abs(sin(atan(p.y-.34,p.x+.21)*9.));
		a+=fibres*(1.-smoothstep(.17,.8,fan))*.725;
	}
	ALBEDO=tone;
	ALPHA=clamp(amount*a,0.,.97);
}
