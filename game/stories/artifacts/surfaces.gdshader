shader_type spatial;
global uniform float night;
uniform sampler2D portrait: source_color, repeat_disable, filter_linear_mipmap;
varying vec3 position;
float hash(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float fibre(vec2 p) {
	vec2 f=fract(p);
	p=floor(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(p),hash(p+vec2(1.,0.)),f.x),
		mix(hash(p+vec2(0.,1.)),hash(p+vec2(1.)),f.x),f.y);
}
void vertex() {
	position=VERTEX;
}
void fragment() {
	vec2 p=position.xy+position.z*vec2(.38,1.27);
	float stain=fibre(p*23.)-.5;
	float tall=1.-smoothstep(.0012,.004,length(fwidth(p)));
	float speck=(fibre(p*344.)-.5)*tall;
	int m=int(round(COLOR.a*10.));
	vec3 dye=pow(COLOR.rgb,vec3(2.2));
	float rough=.61;
	float metal=0.;
	float luminous=.0;
	float gloss=.25;
	if (m==1) {
		metal=.59;
		rough=.325+speck*.19+stain*.14;
		dye*=.917+speck*.332+stain*.5;
		gloss=.55;
	} else if (m==2) {
		rough=.58-speck*.21;
		dye*=.932+speck*.326+stain*.37;
		dye+=vec3(.118,.054,.024)*smoothstep(.24,.57,stain-speck*.29);
	} else if (m==3) {
		rough=.78;
		dye*=.99+.08*stain+speck*.14;
	} else if (m==4) {
		metal=.31;
		gloss=.72;
		rough=.15;
		vec3 reflection=reflect(-VIEW,NORMAL);
		dye+=vec3(.051,.126,.159)*pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);
		dye+=vec3(.031,.077,.131)*smoothstep(.42,.91,reflection.y);
	} else if (m==5) {
		gloss=.79;
		rough=.12;
		luminous=.48+night*1.17;
	} else if (m==6) {
		float grain=fibre(p*vec2(9.,255.));
		dye*=.82+.45*grain+.21*stain;
		rough=.68;
	} else if (m==7) {
		rough=.4+stain*.08;
		gloss=.49;
	} else if (m==8) {
		rough=.86;
		dye*=.98+speck*.21+stain*.28;
	} else if (m==9) {
		vec3 scene=texture(portrait,UV).rgb;
		dye=mix(vec3(.016,.03,.021),vec3(.79,.628,.42),dot(scene,vec3(.31,.58,.11)));
		dye+=.04*stain;
		rough=.65;
	}
	ALBEDO=dye;
	ROUGHNESS=rough;
	METALLIC=metal;
	SPECULAR=gloss;
	EMISSION=dye*(luminous+.012+.034*night);
}
