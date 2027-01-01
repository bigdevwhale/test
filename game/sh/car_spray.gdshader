shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix, skip_vertex_transform;
global uniform float night;
// time, signed m/s, yaw rate, throttle
uniform vec4 motion;
// water film, snow, dust, stop lights
uniform vec4 contact;
// Rear lateral velocity in m/s and dry rubber scrub.
uniform vec2 shear;
// Half track, axle, rear valance and pipe height for this body.
uniform vec4 frame = vec4(.768,1.323,2.168,.218);
varying vec4 tint;
varying vec2 tile;

float random_value(float x) {
	return fract(93.147*fract(x*3.4371)*fract(x*.6623));
}

void vertex() {
	float id = UV2.x;
	float kind = UV2.y;
	float side = sign(kind);
	float speed = abs(motion.y);
	float t = motion.x;
	float wet = smoothstep(.184,.96,contact.x)*(1.-contact.y);
	float snow = smoothstep(.047,.811,contact.y);
	float road = max(max(snow,wet),contact.z);
	float activity = smoothstep(2.17,15.2,speed);
	float life = abs(kind)<.5 ? 1.174 : abs(kind)<1.5 ? .419 : .217;
	float settle = t/life+id*.68619;
	float age = fract(settle);
	float key = id*7.113+floor(settle);
	float a = random_value(key);
	float b = random_value(key*2.091);
	float c = random_value(key*.4726);
	vec3 origin = vec3(.0);
	float size = .0;
	float fade = .0;
	vec3 colour = vec3(.69,.743,.79);
	if (abs(kind)<.5) {
		// Exhaust vapour dissipates as the car picks up speed.
		origin = vec3(frame.x*.725,frame.w,frame.z+.016);
		origin += vec3(.073*sin(t+id)+.16*(a-.5),.136+.17*b,.719+speed*.32)*age;
		origin.y += age*age*.24;
		size = .052+(.216+.114*b)*age;
		fade = snow*.127*(1.-smoothstep(.42,6.6,speed));
	} else {
		// Distinct sheets of tyre mist and slightly heavier, short-lived
		// droplets. Turn rate offsets older spray along the preceding arc.
		float extent = (1.57+min(5.14,speed*.221))*age;
		float trail = sign(motion.y);
		float curve = .5*motion.z*motion.y*age*age*life*life;
		origin = vec3(side*(frame.x-.014+.133*(a-.5)),.045,(frame.y+.147+.112*b)*trail);
		origin.x += side*(.318+.395*b)*age+curve-shear.x*age*life;
		origin.z += (.66+.34*c)*extent*trail;
		colour = mix(vec3(.497,.554,.611),vec3(.923,.97,.99),snow);
		colour = mix(colour,vec3(.519,.37,.229),contact.z);
		if (abs(kind)<1.5) {
			origin.y += (.227+.318*b)*age;
			size = .046+age*(.232+.467*a);
			float rubber = smoothstep(.08,.98,shear.y);
			origin.y += rubber*.21*age;
			size += rubber*.216*age;
			colour = mix(colour,vec3(.69,.697,.71),rubber);
			fade = (.118*road+.092*rubber)*activity;
		} else {
			origin.y += (.148+.342*b)*4.*age*(1.-age);
			origin.z -= .311*age*trail;
			size = .0041+.008*c;
			fade = .58*max(snow,wet)*activity;
		}
	}
	float k = smoothstep(.0,.11,age)*(1.-smoothstep(.331,1.,age));
	vec4 position = MODELVIEW_MATRIX*vec4(origin,1.);
	position.xy += VERTEX.xy*size;
	VERTEX = position.xyz;
	NORMAL = vec3(.0,.0,1.);
	tile = vec2(a,b)*16.42;
	colour *= (1.-.86*night)*(.714+.267*a);
	colour += vec3(.173,.009,.006)*contact.w*(1.-age)*night;
	tint = vec4(colour,fade*k);
}

void fragment() {
	vec2 q = UV*2.-1.;
	float warp = .099*sin(6.11*q.y+tile.x)*cos(8.534*q.x+tile.y);
	float edge = max(.0,1.-dot(q,q)+warp);
	ALBEDO = tint.rgb;
	ALPHA = tint.a*edge*edge;
}
