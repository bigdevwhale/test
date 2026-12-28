shader_type spatial;
render_mode cull_disabled;
global uniform float night;
// Laser-cut, folded metal sheet. Holes stay open against the leaves and sky.
void fragment() {
	vec2 cell = UV / vec2(.244,.223);
	cell.y += floor(cell.x)*.5;
	vec2 p = (fract(cell)-.5)*2.;
	p.x = abs(p.x);
	float leaf = min(max(p.y-.38,p.x-.49+.88*abs(p.y-.051)),
		max(max(p.y+.096,p.x-.235),.594*p.x-p.y-.655));
	leaf = min(leaf,max(p.x-.052,abs(p.y-.348)-.21));
	if(leaf<.0)discard;
	vec3 dir = (INV_VIEW_MATRIX * vec4(reflect(-VIEW,NORMAL),0.)).xyz;
	vec3 tone = mix(vec3(.115,.151,.093),vec3(.453,.54,.595),smoothstep(-.37,.55,dir.y));
	ALBEDO = tone*.69+vec3(.06);
	METALLIC=.59;
	ROUGHNESS=.274;
	EMISSION=vec3(.052,.026,.008)*night;
}
