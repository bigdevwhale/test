shader_type spatial;
render_mode cull_disabled;

varying vec3 paint;
varying vec3 local_p;
varying float display_light;
global uniform vec4 weather_state;

void vertex() {
	// An alpha tag reserves unbleached cloth for each commuter's colour.
	paint=pow(max(COLOR.rgb,vec3(.001)),vec3(2.2));
	if (COLOR.a<.75) paint*=INSTANCE_CUSTOM.rgb;
	display_light=max(0.,-UV.y);
	local_p=VERTEX;
	// Keep the shadow of a fine brake cable or a watch on the ground, while
	// suppressing noisy close-range soft shadows across the rider's clothes.
	// As on the wearer, the caster only moves along the light ray.
	if (abs(PROJECTION_MATRIX[3].w)>.001 && INSTANCE_CUSTOM.a>=0.) {
		float h=(mat3(MODEL_MATRIX)*VERTEX).y+INSTANCE_CUSTOM.a;
		vec3 light=normalize(transpose(mat3(MODELVIEW_MATRIX))*vec3(0.,0.,1.));
		float scale=max(.01,length(MODEL_MATRIX[1].xyz));
		VERTEX-=light*(min(.78,max(0.,h)*.92)/scale);
	}
}

void fragment() {
	vec3 n=FRONT_FACING?NORMAL:-NORMAL;
	float cloth=smoothstep(.70,.86,UV.x);
	float detail=1.-smoothstep(.85,3.8,length(VERTEX));
	float fibre=sin(1320.*(local_p.x+.77*local_p.z))*sin(1760.*local_p.y);
	fibre*=detail*(1.-smoothstep(.65,1.9,1230.*length(fwidth(local_p))))*cloth;
	float wet=weather_state.y*(1.-cloth);
	ALBEDO=paint*(1.+.118*fibre-.065*wet);
	NORMAL=n;
	METALLIC=clamp(UV.y,0.,.925);
	ROUGHNESS=clamp(UV.x+.072*fibre-.125*wet,.14,.97);
	SPECULAR=.245+.21*METALLIC;
	RADIANCE=vec4(vec3(.0),.78*(1.-METALLIC)*smoothstep(.31,.88,UV.x));
	EMISSION=paint*display_light;
}
