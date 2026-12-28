shader_type spatial;
// Construction mesh tied to a wire fence: see-through where it hangs taut,
// denser where it has slipped and lies double along the foot.
render_mode cull_disabled,depth_prepass_alpha;
uniform vec3 cloth:source_color=vec3(.17,.6,.46);
uniform sampler2D noise_tex:repeat_enable,filter_linear_mipmap;
varying vec2 place;

void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	place=vec2(p.x+p.z,1.-UV.y);
}

void fragment(){
	float wave=texture(noise_tex,vec2(place.x*.043,.37)).r;
	float fine=texture(noise_tex,vec2(place.x*.61,place.y*.23)).r;
	float slipped=1.-smoothstep(.0,.09,place.y-(wave*1.35-.32));
	ALPHA=mix(.5,.84,slipped)+(fine-.5)*.12;
	ALBEDO=cloth*mix(.62,1.05,slipped)*(.86+.28*fine);
	if(!FRONT_FACING)NORMAL=-NORMAL;
	BACKLIGHT=cloth*.35;
	ROUGHNESS=.83;
	SPECULAR=.12;
}
