shader_type spatial;
// Rectangular porcelain or aluminium cassettes on ventilated facades.
// Size of one tile in metres and how much light is left in the joint.
uniform vec2 pitch=vec2(.61,.604);
uniform float joint_tone=.49;
// Half of the joint as a share of the tile.
uniform float seam=.022;
void fragment() {
	vec2 panels=UV/pitch;
	vec2 edge = abs(fract(panels)-.5);
	vec2 aa = max(fwidth(panels),vec2(.0023));
	vec2 joint=1.-smoothstep(vec2(.5-seam)-aa*.42,vec2(.497)+aa*.42,edge);
	float visibility=1.-smoothstep(.18,.67,max(aa.x,aa.y));
	float key=dot(floor(panels),vec2(23.185,97.213));
	float shade = .979+.036*fract(17.81*sin(key));
	ALBEDO=pow(clamp(COLOR.rgb,vec3(.0),vec3(1.)),vec3(2.2))*shade*mix(1.,joint_tone+(1.-joint_tone)*joint.x*joint.y,visibility);
	ROUGHNESS=.517;
	SPECULAR=.32;
}
