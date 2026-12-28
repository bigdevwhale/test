shader_type spatial;
render_mode cull_back;
uniform sampler2D words : source_color,filter_nearest,repeat_disable;
varying float direction;
void vertex() { direction = 1.-mod(floor(fract(INSTANCE_CUSTOM.a)*8.),2.); }
void fragment() {
	vec2 word=vec2(UV.x,(UV.y+step(.5,direction))*.5);
	vec3 pixel=texture(words,word).rgb;
	vec2 dot_grid=fract(UV*vec2(51.,9.))-.5;
	float gaps=smoothstep(.34,.48,length(dot_grid));
	float fade=1.-smoothstep(.005,.017,fwidth(UV.x));
	ALBEDO=vec3(.008,.015,.013);
	EMISSION=pixel*1.911*(1.-.77*fade*gaps);
	ROUGHNESS=.42;
}
