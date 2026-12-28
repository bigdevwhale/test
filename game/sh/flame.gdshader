shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
varying vec3 local;
void vertex() {
	local = VERTEX;
	float h = 1.-UV.y;
	VERTEX.x += h*h*(.062*sin(TIME*9.+h*4.)+.037*sin(TIME*15.25+h*5.));
	VERTEX.z += h*h*(.065*cos(TIME*7.777+h*3.)+.029*sin(TIME*21.35+h*2.));
	VERTEX.y *= 1.+.096*cos(TIME*16.+VERTEX.x*31.);
}
void fragment() {
	float h=1.-UV.y;
	vec2 p=vec2(UV.x*2.+local.y*.372,h*.77-TIME*.86);
	float edge=.55*texture(noise_tex,p*.683).r+.45*texture(noise_tex,p*vec2(1.94,.97)+vec2(1.7,TIME*-.27)).g;
	float level=smoothstep(.02,.18,h)*(1.-smoothstep(edge-.09,edge+.28,h));
	vec3 tint=mix(vec3(1.,.232,.013),vec3(1.,.826,.253),smoothstep(.15,.55,edge-h*.615));
	ALBEDO=tint*3.93;
	ALPHA=.77*level;
}
