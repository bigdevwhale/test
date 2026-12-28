shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled, skip_vertex_transform;
#include "seasons.gdshaderinc"
global uniform float night;
uniform sampler2D opaque_depth : hint_depth_texture, filter_nearest, repeat_disable;
varying flat vec3 source;
varying flat vec3 radiance;
varying flat vec3 profile;

void vertex() {
	vec3 p = MODELVIEW_MATRIX[3].xyz;
	float d = length(p);
	float down = INSTANCE_CUSTOM.x;
	float intensity = INSTANCE_CUSTOM.y;
	float reach = INSTANCE_CUSTOM.z;
	float haze = clamp(.09+.45*weather_state.y+.87*weather_state.w+.39*weather_state.z,.0,1.);
	float under = (MODEL_MATRIX[3].y-CAMERA_POSITION_WORLD.y)/max(1.,d);
	float cone = mix(1.,smoothstep(-.074,.039,under),down);
	float distant = smoothstep(13.,83.,d);
	float emit = night*smoothstep(.0,.072,night);
	emit *= smoothstep(1.47,4.,d)*(1.-smoothstep(.586*reach,reach,d));
	emit *= 1.-weather_state.w*smoothstep(39.,215.,d)*.944;
	// Keep the distant luminous centre just large enough to survive
	// temporal reconstruction. The nearby diffuser supplies its own core.
	float pixel = 2.*max(.01,-p.z)/(abs(PROJECTION_MATRIX[1][1])*VIEWPORT_SIZE.y);
	float radius = max(.434+.238*distant+.417*haze,pixel*3.47);
	float bulb = clamp(max(.059,.793*pixel)/radius,.079,.311);
	float peak = smoothstep(16.,71.,d)*(.965-.375*smoothstep(104.,267.,d));
	profile = vec3(bulb,peak,.055+.173*haze);
	radiance = COLOR.rgb*(intensity*emit*cone);
	vec4 centre = PROJECTION_MATRIX*vec4(p,1.);
	source = vec3(centre.xy/max(.001,centre.w)*.5+.5,p.z);
	if (d>reach || p.z>-.2) radius=.0;
	VERTEX = p+vec3(VERTEX.xy*radius,.022);
	NORMAL = vec3(.0,.0,1.);
}

void fragment() {
	// Test the emitter as well as each pixel. This prevents a light hidden
	// behind a tree or a wall from outlining the edge of that obstruction.
	float depth = texture(opaque_depth,source.xy).r;
	vec4 sample_pos = INV_PROJECTION_MATRIX*vec4(source.xy*2.-1.,depth,1.);
	float gap = sample_pos.z/max(sample_pos.w,.00001)-source.z;
	float unobstructed = 1.-smoothstep(.264,.427,gap);
	vec2 q = UV*2.-1.;
	float rr = dot(q,q);
	float core = exp(-rr/(profile.x*profile.x))*profile.y;
	float veil = profile.z*exp(-rr*5.73)+.048*exp(-rr*29.);
	ALBEDO = radiance*(core+veil);
	ALPHA = unobstructed*(1.-smoothstep(.528,.978,rr));
}
