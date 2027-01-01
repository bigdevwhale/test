shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Keep the grip straight while the guides follow the flexing blank.
// The shortening at the tip is shared with the line in angler_kit.gd.
instance uniform float tension = 0.;
varying vec3 tint;
void vertex() {
	float t = clamp((-VERTEX.z - .095) / 2.265, 0., 1.);
	float derivative = .883 * tension * t;
	float angle = atan(derivative);
	mat2 bend = mat2(vec2(cos(angle),-sin(angle)),vec2(sin(angle),cos(angle)));
	NORMAL.yz = bend*NORMAL.yz;
	float dist = length((MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz);
	float width = mix(1., 1. + min(3.2, dist*.022), smoothstep(.0,.48,t));
	VERTEX.xy *= width;
	VERTEX.y -= tension*t*t;
	VERTEX.z += .294*tension*tension*t*t*t;
	// Suppress soft shadow dithering across the angler's face and cuffs.
	if (abs(PROJECTION_MATRIX[3].w)>.001) {
		vec3 light = normalize(transpose(mat3(MODELVIEW_MATRIX))*vec3(0.,0.,1.));
		VERTEX -= light*(.74/max(.01,length(MODEL_MATRIX[1].xyz)));
	}
	tint=pow(max(COLOR.rgb,vec3(.0)),vec3(2.2));
}

void fragment() {
	ALBEDO=tint;
	METALLIC=UV.y;
	ROUGHNESS=UV.x;
	SPECULAR=.26+.19*UV.y;
}
