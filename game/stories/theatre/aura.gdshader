shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
uniform float gain=1.;
uniform bool dust=false;
uniform float clock=0.;
varying float brightness;

void vertex() {
	vec3 position=(VIEW_MATRIX*MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz;
	if (dust) {
		float id=float(INSTANCE_ID)*1.71563;
		position.xy+=vec2(.063*sin(clock*.41+id),.058*cos(clock*.67+id*11.));
		brightness=.14+.74*pow(.5+.5*cos(clock*2.4+id*54.1),3.);
	} else brightness=1.;
	MODELVIEW_MATRIX=mat4(vec4(1.,0.,0.,0.),vec4(0.,1.,0.,0.),vec4(0.,0.,1.,0.),vec4(position,1.));
}
void fragment() {
	vec2 uv=UV*2.-1.;
	float d=length(uv);
	float aura=.39*exp(-d*d*30.)+.076*(1.-smoothstep(.03,1.,d));
	ALBEDO=dust?vec3(.66,.79,.96):vec3(1.,.386,.079);
	ALPHA=gain*brightness*(dust?1.-smoothstep(.08,.84,d):aura);
}
