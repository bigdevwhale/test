shader_type spatial;
render_mode cull_disabled;
void vertex(){
	vec3 p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	float phase = TIME*2.85+p.x*.15+p.z*.1+UV.x*6.38-UV.y*.52;
	VERTEX.xyz += vec3(-.031,.057,.127)*sin(phase)*UV.x;
	VERTEX.xyz += vec3(.024,.022,.042)*sin(phase*1.83)*UV.x;
}
void fragment(){
	ALBEDO=pow(clamp(COLOR.rgb,vec3(.0),vec3(1.)),vec3(2.2));
	BACKLIGHT=ALBEDO*.38;
	ROUGHNESS=.75;
}
