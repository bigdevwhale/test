shader_type canvas_item;
render_mode unshaded;

uniform float opacity = 1.;
uniform float light = 0.;
uniform float blink = 0.;

void fragment() {
	vec2 q = UV-.5;
	float p = dot(q,q);
	float edge = .48*smoothstep(.15,.55,p);
	float canopy = .62*smoothstep(.68,.995,UV.y)*(1.-smoothstep(.41,.78,UV.x));
	float a = opacity*max(edge,canopy);
	float amber = .22*light*exp(-4.3*length((UV-vec2(.73,.68))*vec2(1.7,1.)));
	vec4 layer=vec4((vec3(.014,.028,.057)*a+vec3(1.,.44,.086)*amber)/max(.001,a+amber),a+amber);
	COLOR = mix(layer,vec4(.008,.015,.022,1.),blink);
}
