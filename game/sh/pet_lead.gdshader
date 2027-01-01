shader_type spatial;
render_mode cull_disabled;
uniform vec3 hand;
uniform float slack;
uniform vec3 dye : source_color;

void vertex() {
	// Tube spans the moving collar and the handle. Tension straightens it.
	float t = VERTEX.y;
	vec3 up = vec3(0.,1.,0.);
	vec3 d = normalize(hand - up * (4. - 8.*t) * slack);
	vec3 axis = normalize(cross(d, abs(d.y) < .99 ? up : vec3(1.,0.,0.)));
	vec3 normal = axis*VERTEX.x + cross(d,axis)*VERTEX.z;
	float r = .0064 * clamp(.82 + length(MODELVIEW_MATRIX[3].xyz)*.031, 1., 1.63);
	VERTEX = hand * t - up*(4.*t*(1.-t)*slack) + normal*r;
	NORMAL = normal;
}
void fragment() {
	ALBEDO = dye;
	ROUGHNESS = .706;
	SPECULAR = .241;
}

