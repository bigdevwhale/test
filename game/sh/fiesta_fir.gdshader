shader_type spatial;
render_mode cull_disabled,diffuse_burley;
uniform sampler2D needles : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
global uniform vec4 surface_state;
uniform float lamps;
varying float top;
varying vec4 tint;
void vertex(){
	top=normalize(MODEL_NORMAL_MATRIX*NORMAL).y;
	tint=INSTANCE_CUSTOM;
}
void fragment(){
	vec4 fir=texture(needles,UV);
	vec2 dx=dFdx(UV);
	vec2 dy=dFdy(UV);
	float mip=max(0.,log2(max(.001,1024.*max(length(dx),length(dy)))));
	ALPHA=clamp(fir.a*(1.+min(mip,4.6)*.178),0.,1.);
	ALPHA_SCISSOR_THRESHOLD=.432;
	// The dark artificial spruce is bluer than a living branch. Frost
	// settles mostly on the exposed upper side of the outermost tips.
	float gain=COLOR.r*tint.x;
	vec3 needle=fir.rgb*vec3(.264,.759,1.947)+vec3(.003,.008,.017);
	float f=top*.36+COLOR.g*.34+fir.g*.49+tint.y*.318;
	float snow=smoothstep(.741,.973,f)*surface_state.y;
	needle=mix(needle,vec3(.53,.61,.654)*(.54+fir.g),snow*.57);
	vec3 c=needle*gain;
	ALBEDO=c;
	ROUGHNESS=.846;
	SPECULAR=.194;
	BACKLIGHT=c*.043;
	EMISSION=c*(.015+.086*lamps);
}
