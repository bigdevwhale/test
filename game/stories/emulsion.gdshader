shader_type canvas_item;
render_mode unshaded;
uniform float run=0.;
float hash(vec2 p) {
	return fract(52.982 * fract(dot(p,vec2(.06711056,.00583715))));
}
void fragment(){
	float frame=floor(run*24.);
	float ghost=hash(vec2(frame,71.));
	vec2 p=UV-.5;
	vec2 weave=vec2(ghost-.5,hash(vec2(31.,frame))-.5)*vec2(.0017,.0024);
	vec2 at=.5+p*.992+weave;
	vec3 col=texture(TEXTURE,at).rgb;
	float luma=dot(col,vec3(.29,.585,.125));
	float speck=hash(FRAGCOORD.xy+vec2(frame*7.,13.*frame));
	col=mix(col,vec3(luma),.119)*vec3(1.035,1.,.945);
	col=pow(max(col,vec3(.0)),vec3(1.118));
	col=mix(vec3(.091,.071,.053),col,.956);
	col+=vec3(.041,.011,.0)*smoothstep(.62,.92,luma);
	col*=.98+.046*ghost;
	float edge=1.-smoothstep(.14,.57,dot(p,p));
	float fibres=smoothstep(.90,1.,hash(vec2(frame,24.)))*max(0.,1.-abs(at.x-.76-.0002*sin(at.y*27.+run))*1222.);
	col+=.062*(speck-.5)+.055*fibres;
	col*=.63+.37*edge;
	float strip=1.-smoothstep(.987,.993,max(abs(p.x),abs(p.y))*2.);
	COLOR*=vec4(col*strip,1.);
}
