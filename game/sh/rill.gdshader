shader_type spatial;
#include "ground.gdshaderinc"
uniform sampler2D ripples : hint_normal, filter_linear_mipmap, repeat_enable;
varying vec3 wp;
void vertex() { wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
void fragment() {
	float t=TIME*(1.-.91*surface_state.z);
	vec2 ripple=texture(ripples,UV*vec2(.45,.92)-vec2(t*.183,.03*t)).rg-.5;
	vec2 micro=texture(ripples,UV*vec2(1.13,1.51)-vec2(t*.6,-.13*t)+.173*ripple).rg-.5;
	float depth=clamp(wp.y-hgt(wp.xz),0.,.39);
	float edges=1.-smoothstep(.017,.173,depth);
	vec2 wave=.32*ripple+.22*micro;
	float fleck=texture(noise_tex,wp.xz*1.87+wave).x;
	vec3 colour=mix(vec3(.091,.077,.055),vec3(.033,.063,.065),smoothstep(.02,.24,depth));
	colour*=.67+.61*fleck;
	colour+=vec3(.083,.142,.133)*smoothstep(.032,.16,wave.x+micro.y*.1)*(.37+.63*edges);
	float ice=surface_state.z*.89;
	ALBEDO=mix(colour,vec3(.271,.326,.383)+fleck*.12,ice);
	NORMAL_MAP=vec3(.5+wave*(1.-.81*ice),.99);
	ROUGHNESS=.178+.142*edges+.198*ice;
	SPECULAR=.572;
	AO=.781;
}
