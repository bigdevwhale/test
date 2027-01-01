shader_type spatial;
render_mode unshaded, cull_front, depth_test_disabled, depth_draw_never, blend_add, shadows_disabled;
#include "seasons.gdshaderinc"
global uniform float night;
uniform sampler2D opaque_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform float local_reach = 94.;
varying flat vec3 source;
varying flat vec3 flux;
varying flat vec2 size;

void vertex() {
	source = MODELVIEW_MATRIX[3].xyz;
	float d = length(source);
	float height = INSTANCE_CUSTOM.x;
	float weight = INSTANCE_CUSTOM.y;
	float score = d*INSTANCE_CUSTOM.z;
	float radius = min(16.,6.1+1.36*height);
	// The near set uses exactly the complementary weight on its real
	// OmniLight3Ds. A dense square can have a smaller cutoff than a street.
	float mix_in = smoothstep(local_reach*.421,local_reach,score);
	float gain = night*smoothstep(.0,.072,night)*mix_in*(1.-smoothstep(122.,229.,d));
	gain *= 1.-weather_state.w*smoothstep(46.,174.,d)*.951;
	flux = COLOR.rgb*(weight*gain);
	size = vec2(height,radius);
	// The box bounds the transparent draw. Its pixels shade actual opaque
	// surfaces, including cambered asphalt, stepped paths and snow.
	VERTEX *= vec3(radius,3.54,radius)*step(.0001,gain);
	VERTEX.y -= height;
}

void fragment() {
	float depth = texture(opaque_depth,SCREEN_UV).r;
	vec4 sample_pos = INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
	vec3 p = sample_pos.xyz/max(sample_pos.w,.00001);
	vec3 delta = mat3(INV_VIEW_MATRIX)*(source-p);
	vec3 n = cross(dFdx(p),dFdy(p));
	float up = abs((mat3(INV_VIEW_MATRIX)*n).y)*inversesqrt(max(.000000000001,dot(n,n)));
	// Reject vertical facades, foliage above the lamp and other floors.
	float accept = smoothstep(.49,.86,up)*(1.-smoothstep(.69,2.638,abs(delta.y-size.x)));
	float distance_sq = dot(delta.xz,delta.xz);
	float taper = 1.-smoothstep(.258,1.,distance_sq/(size.y*size.y));
	float falloff = size.x/(size.x*size.x+distance_sq);
	float snow = smoothstep(.09,.86,surface_state.y);
	float diffuse = mix(.274,.539,snow)*(1.-.225*surface_state.x);
	ALBEDO = flux*(falloff*diffuse);
	ALPHA = accept*taper;
}
