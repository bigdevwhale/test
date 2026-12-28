shader_type spatial;
uniform sampler2D t_grain: source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D t_stone: source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D n_rock: hint_normal,filter_linear_mipmap_anisotropic;
varying vec3 wp;
varying vec3 axis;
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=abs(MODEL_NORMAL_MATRIX*NORMAL);
	axis*=axis*axis;
	axis/=max(.001,dot(axis,vec3(1.)));
}
vec3 sample_surface(sampler2D pic,vec3 p){
	return texture(pic,p.yz).rgb*axis.x+texture(pic,p.xz).rgb*axis.y+texture(pic,p.xy).rgb*axis.z;
}
void fragment(){
	vec3 p=wp+vec3(.513*wp.y,.341*wp.x+.185*wp.z,0.);
	vec3 macro=sample_surface(t_stone,p*.868);
	vec3 grain=sample_surface(t_grain,p*.451);
	float rock=dot(macro,vec3(.23,.66,.11));
	float cuts=dot(grain,vec3(.32,.54,.14));
	float hue=smoothstep(.041,.122,rock);
	vec3 seams=sample_surface(t_grain,(wp+vec3(.028*rock,cuts*.021,rock*.091))*vec3(.217,.576,.227));
	float vein=dot(seams,vec3(.3,.56,.14));
	float micro=dot(sample_surface(t_grain,p*1.618),vec3(.312,.574,.114));
	float shade=clamp(.05+2.01*rock+.569*cuts+.577*vein+.584*micro,.222,1.349);
	shade*=mix(.48,1.,smoothstep(.082,.231,cuts*.51+vein*.49));
	vec3 sandstone=mix(vec3(.763,.774,.787),vec3(1.,.979,.915),hue);
	vec3 tint=pow(clamp(COLOR.rgb,vec3(.0),vec3(1.)),vec3(2.2));
	ALBEDO=tint*sandstone*shade;
	NORMAL_MAP=sample_surface(n_rock,p*.751);
	NORMAL_MAP_DEPTH=1.912;
	ROUGHNESS=.861;
	SPECULAR=.172;
}
