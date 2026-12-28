shader_type spatial;
// Lamps sunk into the canopy of the filling station, lit after dark.
global uniform float night;
void fragment(){
	vec2 p=abs(UV-.5);
	float lamp=1.-smoothstep(.40,.47,max(p.x,p.y));
	ALBEDO=mix(vec3(.72,.73,.72),vec3(.93,.94,.92),lamp);
	ROUGHNESS=.42;
	EMISSION=vec3(1.,.95,.86)*night*lamp*3.1;
}
