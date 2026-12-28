shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Zinc wires with alternating over-under runs. Fade the subpixel pattern
// before it creates a hard grid across the view.
void fragment(){
	vec2 v=vec2(UV.x+UV.y,UV.x-UV.y)*8.;
	vec2 wires=abs(fract(v)-.5);
	vec2 deriv=fwidth(v);
	vec2 strand=1.-smoothstep(vec2(.019),.037+.43*deriv,wires);
	float fade=1.-smoothstep(.42,1.31,max(deriv.x,deriv.y));
	if(max(strand.x,strand.y)*fade<.516)discard;
	ALBEDO=mix(vec3(.026,.068,.048),vec3(.081,.139,.118),strand.y);
	ROUGHNESS=.873;
}
