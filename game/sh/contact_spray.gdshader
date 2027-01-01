shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix, skip_vertex_transform;

global uniform float night;
uniform sampler2D opaque_depth : hint_depth_texture, filter_nearest, repeat_disable;
varying flat vec4 tint;
varying flat float phase;
varying flat float hot;

void vertex() {
	// Hot motes trace their last few milliseconds of real motion. The other
	// quads expand around one point and roll in the plane of the camera.
	vec3 p = MODELVIEW_MATRIX[3].xyz;
	vec2 q = UV*2.-1.;
	float radius = length(MODELVIEW_MATRIX[1].xyz);
	hot = step(1.,INSTANCE_CUSTOM.w);
	tint = INSTANCE_CUSTOM;
	phase = .0;
	if (hot>.5) {
		vec2 trail = MODELVIEW_MATRIX[0].xy;
		float span = length(trail);
		vec2 along = span>.00001 ? trail/span : vec2(1.,0.);
		vec2 across = vec2(-along.y,along.x);
		float width = max(radius,-p.z*.00113);
		p.xy += along*((UV.x-1.)*max(span,width*2.7)+width)+across*width*q.y;
		tint.a -= 1.;
	} else {
		// The last axis keeps this plume's turbulence seed stable if
		// the visible instances are packed again after another expires.
		phase = (length(MODEL_MATRIX[2].xyz)/radius-1.)*7.;
		vec2 turn = MODEL_MATRIX[0].xy/radius;
		p.xy += radius*(q.x*turn+q.y*vec2(-turn.y,turn.x));
		tint.rgb *= 1.-.84*night;
	}
	VERTEX = p;
	NORMAL = vec3(.0,.0,1.);
}

void fragment() {
	vec2 q = UV*2.-1.;
	if (hot>.5) {
		float head = 1.-smoothstep(.032,.163,length(vec2(UV.x-.817,q.y*.19)));
		float edge = 1.-smoothstep(.04,1.,abs(q.y));
		float tail = smoothstep(.0,.584,UV.x)*(1.-smoothstep(.879,1.,UV.x));
		ALBEDO = tint.rgb*(2.5+head*3.7);
		ALPHA = tint.a*edge*tail;
	} else {
		float depth = texture(opaque_depth,SCREEN_UV).r;
		vec4 scene = INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
		float soft = smoothstep(.0,.073,VERTEX.z-scene.z/max(scene.w,.00001));
		float ripple = sin(q.x*11.+phase)*cos(q.y*13.7-phase)*.118;
		ripple += sin((q.x-q.y)*21.)*cos(q.x*16.8+phase)*.046;
		float cloud = max(.0,1.-dot(q,q)+ripple);
		ALBEDO = tint.rgb*(.924+ripple);
		ALPHA = tint.a*cloud*cloud*soft;
	}
}
