shader_type spatial;
// A sun-bleached vinyl roller blind on a timber kiosk. The beach scene
// is drawn procedurally. No photographs are sampled or shipped.
render_mode cull_disabled;

float fronds(vec2 p, float aa) {
	// Slit ends and drooping tips of the leaves are part of the print.
	float x=abs(p.x);
	float y=p.y+.17*x+.79*x*x;
	float seam=abs(y-.102*sin(x*5.77));
	float fin=smoothstep(.02,.11,x)*(1.-smoothstep(.59,.72,x));
	float stripe=.72+.28*sin(208.*(x-.237*y)+2.32*sin(x*44.));
	float leaf=.149*fin*stripe;
	float v=1.-smoothstep(leaf,leaf+aa,seam);
	return v*(1.-smoothstep(.632,.709,x));
}

float palm(vec2 uv,vec2 foot, float lean,float height, float aa) {
	vec2 p=(uv-foot)/height;
	float u=p.y;
	p.x-=lean*(.27*p.y+.73*p.y*p.y);
	float stem=1.-smoothstep(.009,.013+aa,abs(p.x));
	stem*=smoothstep(-.02,.02,p.y)*(1.-smoothstep(.77,.8,p.y));
	p-=vec2(0.,.78);
	p.x+=lean*p.y*1.1;
	float crown=fronds(p,aa);
	crown=max(crown,fronds(mat2(vec2(.63,.777),vec2(-.777,.63))*p*1.39,aa));
	crown=max(crown,fronds(mat2(vec2(.723,-.691),vec2(.691,.723))*p*1.63,aa));
	return max(stem,crown)*(1.-smoothstep(.98,1.05,u));
}

void fragment() {
	vec2 p=vec2(UV.x,1.-UV.y);
	float fold=sin(21.33*p.x+1.23*sin(5.2*p.y))+sin(90.61*p.x-.72*p.y);
	p+=vec2(.0016,.0032)*fold;
	// Four repeated islands, palms and reflections, between the hanging folds.
	vec2 aa=max(vec2(.0001),fwidth(p));
	float k=abs(fract(p.x*4.+.076)-.5);
	vec2 local=vec2(k*1.325,p.y);
	float ridge=sin(114.*p.x+sin(137.*p.y))+sin(211.*p.x)+.511*cos(437.*p.x);
	float hills=.38+.108*k+.023*sin(72.81*p.x)+.011*ridge;
	float sky=smoothstep(.57,.846,p.y+.061*sin(62.5*p.x)+.051*cos(136.*p.x));
	vec3 dye=mix(vec3(.594,.653,.685),vec3(.041,.072,.191),sky);
	dye=mix(dye,vec3(.091,.086,.129),1.-smoothstep(hills-.007,hills+.006,p.y));
	dye=mix(dye,vec3(.076,.319,.417)+.042*sin(166.*p.y),1.-smoothstep(.352,.366,p.y));
	dye=mix(dye,vec3(.697,.631,.514),1.-smoothstep(.27,.302,p.y-.04*sin(44.*p.x)));
	float cliff=smoothstep(.13,.21,k)*(1.-smoothstep(.27,.288,k));
	float island=smoothstep(.318,.345,p.y)*(1.-smoothstep(.48,.69,p.y+.16*k-.038*ridge));
	dye=mix(dye,vec3(.037,.071,.044),island*cliff);
	float leaf=palm(local,vec2(.251,.353),.037,.237,aa.x*5.);
	float large=fronds((local-vec2(.17,.921))*1.243,aa.x*4.);
	float edge=fronds((mat2(vec2(.423,.906),vec2(-.906,.423))*(local-vec2(.029,.649)))*1.31,aa.x*4.);
	dye=mix(dye,vec3(.021,.036,.027),max(leaf,max(large,edge))*.971);
	float border=min(p.y,1.-p.y);
	dye=mix(dye,vec3(.026,.021,.022),1.-smoothstep(.012,.024+aa.y,min(.5-k,border)));
	float drape=1.-smoothstep(.138,.153+aa.x,k);
	vec3 rust=mix(vec3(.454,.222,.086),vec3(.608,.099,.071),smoothstep(.047,.69,p.x));
	dye=mix(dye,rust*(.81+.22*sin(308.*p.x)-.24*cos(51.*k)),drape);
	float threads=.963+.037*cos(1377.*p.y)*(1.-smoothstep(.0008,.0031,aa.y));
	dye=mix(dye,vec3(.434,.371,.305),.137);
	ALBEDO=dye*threads*(.84+.052*fold);
	ROUGHNESS=.78;
	SPECULAR=.234;
	NORMAL_MAP=vec3(.5+.078*fold,.5-.043*sin(23.*p.y),1.);
}
