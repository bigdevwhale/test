shader_type spatial;
// Coursed pale-faced retaining blocks. UV follows the terrain at each joint.
uniform sampler2D diffuse : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bump : hint_normal, filter_linear_mipmap;
void fragment() {
	vec2 tiles = UV / vec2(.435,.205);
	tiles.x += .5*mod(floor(tiles.y),2.);
	vec2 local = (fract(tiles)-.5)*vec2(.435,.205);
	vec2 edge = vec2(.2175,.1025)-abs(local);
	float h = min(edge.x,edge.y);
	vec3 tex = texture(diffuse,UV*.77).rgb;
	vec3 stone = pow(clamp(COLOR.rgb,vec3(.0),vec3(1.)),vec3(2.2)) * clamp(.57 + dot(tex,vec3(1.7)),.69,1.37);
	float raw = fract(sin(dot(floor(tiles),vec2(8.7,5.1)))*4515.);
	float fade = 1.-smoothstep(.2,.72,max(fwidth(tiles.y),fwidth(tiles.x)));
	ALBEDO = stone * mix(.91,(.82+.235*raw)*(.38+.62*smoothstep(.002,.016,h)),fade);
	vec3 n = texture(bump,UV*1.6).xyz;
	n.xy += sign(local) * vec2(1.,-1.) * (vec2(1.)-smoothstep(vec2(.003),vec2(.027),edge)) * .223*fade;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = 1.27;
	ROUGHNESS = .87;
}
