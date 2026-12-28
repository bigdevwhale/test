// Glazed balcony of a panel block. The pane is a flat box face, everything
// behind it is traced in metres of that face: x along it, y down from the top.
global uniform float night;
#include "neighbourhood.gdshaderinc"

vec3 pane_sky(vec3 p,vec3 ray){
	// Sky, the crowns across the road and the ground, without the block search.
	vec3 back=distant_sky(ray);
	float t=3.7;
	float open=1.;
	vec3 front=vec3(0.);
	for(int i=0;i<5;i++){
		vec3 q=p+ray*t;
		float h=q.y-hgt(q.xz);
		float top=treetop(q.xz);
		float leafy=textureLod(noise_tex,(q.xz+q.y*vec2(.728,-.526))*.137,1.2).r;
		float crown=smoothstep(-.4,1.3,top+3.1*(leafy-.5)-h)*step(.4,top)*smoothstep(.29,.53,leafy+.09);
		vec3 tint=mix(vec3(.019,.037,.015),vec3(.119,.171,.051),smoothstep(.38,.7,leafy));
		tint=mix(tint,vec3(.26,.117,.031),season_mix.z*.9);
		tint=mix(tint,mix(vec3(.094,.071,.061),vec3(.38,.44,.51),surface_state.y*.5),season_mix.w);
		front+=open*crown*tint*(1.-.96*night);
		open*=1.-crown*(1.-.55*season_mix.w);
		t*=1.79;
	}
	return front+open*back;
}

// rgb of the enclosed space, a the share of daylight that reaches the surface.
vec4 loggia(vec2 uv,vec2 face,vec2 slope,float seed,float pixel){
	bool side_pane=face.x<1.6;
	float deep=side_pane?2.42:1.03;
	float soft=.006+pixel;
	vec2 span=vec2(slope.x>0.?uv.x:face.x-uv.x,slope.y>0.?uv.y:2.51-uv.y)/max(abs(slope),vec2(.0002));
	float t=min(deep,min(span.x,span.y));
	vec2 q=uv-slope*t;
	float s1=fract(seed*17.31);
	float s2=fract(seed*43.77);
	float s3=fract(seed*91.13);
	// Whitewash, varnished matchboard or plastic lining.
	vec3 lining=s1>.62?vec3(.31,.183,.088):s1>.27?vec3(.43,.415,.375):vec3(.36,.4,.385);
	lining*=.85+.3*s2;
	float along=t<deep-.001?t:q.x;
	float plank=abs(fract(along/.094)-.5);
	vec3 c=lining*(1.-.31*smoothstep(.43,.49,plank)*(1.-smoothstep(.01,.05,pixel)));
	if(t>deep-.001 && !side_pane){
		// The flat's own window and balcony door in the wall behind.
		float x=s2>.5?q.x:face.x-q.x;
		vec2 leaf=abs(vec2(x-.98,q.y-1.13))-vec2(.37,1.02);
		vec2 wide=abs(vec2(x-1.77,q.y-.8))-vec2(.42,.69);
		float hole=min(max(leaf.x,leaf.y),max(wide.x,wide.y));
		c=mix(c,vec3(.56,.55,.52),1.-smoothstep(-soft,soft,hole));
		vec3 beyond=mix(vec3(.028,.027,.026),vec3(.33,.3,.25),smoothstep(.35,.8,s3)*(.6+.4*sin(x*47.)));
		c=mix(c,beyond,1.-smoothstep(-soft,soft,hole+.068));
	}else if(span.y<span.x && slope.y>0.){
		c=vec3(.44,.43,.4);
	}
	float light=.12+.5*exp(-1.5*t);
	light*=.62+.38*smoothstep(0.,.5,min(q.x+.12,face.x-q.x+.12));
	// Washing on a line, halfway in.
	if(s3>.63 && !side_pane){
		vec2 w=uv-slope*.52;
		float id=floor(w.x/.39);
		float r=weather_seed(vec2(id,floor(seed*511.)));
		vec2 cloth=abs(vec2(fract(w.x/.39)-.5,0.))-vec2(.29+.17*r,0.);
		float hang=max(cloth.x*.39,w.y-(.52+.66*fract(r*7.7)));
		hang=max(hang,.19-w.y);
		vec3 dye=mix(vec3(.57,.57,.55),.12+.4*fract(r*vec3(13.1,29.7,57.3)),step(.45,fract(r*3.9)));
		float on=(1.-smoothstep(-soft,soft,hang))*step(.23,r);
		c=mix(c,dye*(.86+.14*sin(w.x*61.+r*9.)),on);
		light=mix(light,.62,on);
	}
	// A cupboard at one end and things kept on shelves under the glass.
	vec2 k=uv-slope*.27;
	float end=side_pane?9.:(s1>.5?k.x:face.x-k.x);
	float box=end-.52-.2*s2;
	float cell=floor(k.x/.283);
	float r=weather_seed(vec2(cell+31.,floor(seed*733.)));
	float top=face.y-(.04+.43*r*r*step(.31,fract(r*5.3)));
	float item=max(abs(fract(k.x/.283)-.5)*.283-.09-.05*fract(r*9.1),top-k.y);
	vec3 goods=mix(vec3(.29,.205,.121),.05+.36*fract(r*vec3(7.3,19.9,41.3)),step(.38,fract(r*11.7)));
	float kept=1.-smoothstep(-soft,soft,item);
	float cup=step(.44,s2)*(1.-smoothstep(-soft,soft,max(box,.24-k.y)));
	c=mix(c,goods,kept);
	c=mix(c,mix(lining*.83,vec3(.45,.42,.36),s3)*(1.-.4*(1.-smoothstep(.0,.012+soft,abs(box+.33)))),cup);
	light=mix(light,.57,max(kept,cup));
	// Net curtains or blinds behind some of the sashes.
	vec2 f=uv-slope*.045;
	float sash=floor(f.x/.608);
	float hung=weather_seed(vec2(sash+7.,floor(seed*379.)));
	float open=fract(hung*9.7)*.608;
	float drawn=step(.72-.45*step(.6,s2),hung)*smoothstep(-soft,soft,(hung>.8?1.:-1.)*(fract(f.x/.608)*.608-open)+.21);
	float fold=.5+.5*sin(f.x*71.+3.*sin(f.x*13.+seed*40.));
	vec3 net=mix(vec3(.6,.59,.55),vec3(.55,.43,.27),step(.71,s1))*(.7+.3*mix(fold,.5,smoothstep(.01,.05,pixel)));
	float veil=drawn*(.6+.31*fold);
	c=mix(c,net,veil);
	light=mix(light,.61,veil);
	return vec4(c,light);
}
