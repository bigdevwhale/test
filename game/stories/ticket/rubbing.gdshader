shader_type canvas_item;
render_mode unshaded;
uniform sampler2D print_mask : filter_linear,repeat_disable;
uniform float fixative=0.;
varying vec2 slip;
void vertex(){
	slip=VERTEX/vec2(820.,240.);
}
void fragment(){
	vec2 p=slip;
	float n=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))));
	float lead=texture(print_mask,p).r;
	float stripe=sin((p.y+.15*p.x)*594.+4.*sin(4.*p.x));
	float tooth=.82+.2*n+.122*stripe;
	COLOR.a*=mix(clamp(lead*tooth,0.,1.),1.,fixative);
}
