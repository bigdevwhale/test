shader_type canvas_item;
render_mode unshaded;
uniform vec2 extent = vec2(1200.,500.);
uniform float kind = 0.;
uniform vec3 ink : source_color = vec3(.91,.855,.69);
uniform float opening = 0.;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx)*.1031);
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise(vec2 p) {
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x), mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
float box(vec2 p,vec2 span,float r) {
	vec2 q=abs(p)-span+r;
	return min(max(q.x,q.y),0.)+length(max(q,vec2(0.)))-r;
}
float stitch(float u,float v) {
	return (1.-smoothstep(.72,1.52,abs(v)))*(1.-smoothstep(3.,4.,abs(mod(u,12.)-6.)));
}
void fragment() {
	vec2 pos=UV*extent;
	vec2 p=pos-extent*.5;
	float n=hash(floor(pos*1.22));
	float n1=noise(pos*.29);
	float n2=noise(pos*.058);
	float n3=noise(pos*.013);
	vec3 dye=ink;
	float a=1.;
	if(kind<.5) {
		// Vegetable tanned hide, stitched rolled edges, worn piping and a sprung lid.
		float seam=abs(p.y+82.);
		float edge=-box(p,extent*.5,64.);
		float rim=1.-smoothstep(3.,6.,abs(edge-13.));
		float lift=1.-smoothstep(.0,28.,edge);
		float grain=noise(pos*.84+6.*n1)+.5*n1+.3*n2;
		float distress=clamp(.17+lift*.71+.55*n2-.38*n3,.0,1.);
		dye=mix(vec3(.215,.054,.058),vec3(.39,.118,.077),distress);
		dye*=.64+.31*n3+.25*grain+.07*n;
		dye*=1.-.35*UV.y+.14*rim;
		dye+=.15*vec3(1.,.53,.28)*smoothstep(.88,.97,grain*.54+lift*.33);
		float needle=stitch(pos.x,edge-24.)+stitch(pos.y,edge-27.)*step(abs(p.y),extent.y*.5-54.);
		needle+=stitch(pos.x,seam-14.)+.23*stitch(pos.x+5.,seam-20.);
		dye=mix(dye,vec3(.75,.49,.26),.8*needle);
		dye*=.46+.54*smoothstep(.9,9.,abs(edge-15.));
		dye*=.44+.56*smoothstep(.9,8.,abs(edge-5.));
		dye+=vec3(.11,.055,.03)*(1.-smoothstep(1.,4.,abs(p.y+93.)));
		dye*=mix(.095,1.,smoothstep(4.+opening*36.,12.+opening*36.,seam));
		a=clamp(edge,0.,1.);
	} else if(kind<1.5) {
		// Foxing and faint mill lines on uncoated stock.
		float torn=1.2*noise(pos*.47)+.4*n2;
		float edge=-box(p,extent*.5,2.)-torn;
		dye*=.959+.022*n2+.048*(n-.45)+.042*n3;
		dye-=vec3(.027,.051,.103)*(1.-smoothstep(0.,18.,edge));
		dye-=.035*pow(1.-abs(sin(p.y*1.5)),4.);
		float fold=abs(p.x+.201*extent.x+2.6*(n3-.5));
		dye*=1.-.088*exp(-fold*.256)+.062*exp(-abs(fold-5.)*.32);
		a=clamp(edge,0.,1.);
	} else {
		// Tarnished brushed brass. Cold edge, warm reflection.
		float edge=-box(p,extent*.5,21.);
		float spec=exp(-abs(UV.y+.28*UV.x-.34)*11.)+.57*exp(-abs(UV.y-.82)*24.);
		vec3 gold=mix(vec3(.435,.253,.122),vec3(.948,.795,.505),.14+.27*n2+.27*n3+.09*n+spec*.6);
		dye=gold*(.84+.18*hash(vec2(floor(pos.y*1.14),.0)));
		dye*=.53+.47*smoothstep(.0,2.4,abs(edge-10.));
		dye+=vec3(.26,.26,.23)*exp(-abs(edge-5.)*.87);
		dye*=1.-.47*exp(-abs(edge-2.));
		a=clamp(edge,0.,1.);
	}
	COLOR*=vec4(dye,a);
}
