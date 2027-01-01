shader_type spatial;
render_mode cull_disabled;
uniform bool wall;
uniform vec2 heading=vec2(1.,0.);
uniform vec2 footprint=vec2(.887,2.168);
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; wp.y-=512.;}
float tr(vec2 p){
	vec3 a=fract(vec3(p.xyx)*.1031);
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
float noise2(vec2 uv){
	vec2 i=floor(uv);
	vec2 r=fract(uv);
	r=r*r*(3.-2.*r);
	return mix(mix(tr(i),tr(i+vec2(1.,.0)),r.x),mix(tr(i+vec2(.0,1.)),tr(i+vec2(1.)),r.x),r.y);
}
void fragment(){
	vec2 p=wall?wp.xy:wp.xz;
	float grain=noise2(p*58.)*.072+noise2(p*8.6)*.127+noise2(p*2.7)*.183+noise2(p*.61)*.27;
	if(wall){
		vec3 m=mix(vec3(.042,.065,.083),vec3(.132,.183,.196),smoothstep(.15,2.1,wp.y));
		if(wp.y<.57)m=vec3(.031,.048,.057);
		if(wp.y>.68&&wp.y<1.014)m=vec3(.026,.213,.186);
		if(wp.y>1.047&&wp.y<1.082)m=vec3(.744,.816,.738);
		float rib=1.-smoothstep(.008,.015,abs(fract(wp.x*.764)-.5));
		float edge=1.-smoothstep(.008,.014,abs(fract(wp.x*.764)-.514));
		ALBEDO=m*(.57+grain)*(.89-.4*rib+.14*edge);
		ROUGHNESS=.79;
	}else{
		vec3 tone=vec3(.082,.104,.124);
		float edge=max(smoothstep(3.,7.,abs(p.x)),smoothstep(1.62,4.,abs(p.y)));
		float grout=1.-smoothstep(.0008,.0023,min(abs(fract(p.x*.233)-.5),abs(fract(p.y*.197)-.5)));
		float hatch=(1.-smoothstep(.039,.042,abs(abs(p.y)-2.32)))*step(abs(p.x),9.);
		tone=mix(tone,vec3(.487,.527,.47),hatch*.73);
		vec2 body=abs(mat2(heading,vec2(-heading.y,heading.x))*p);
		float shadow=1.-smoothstep(.04,.77,length(max(vec2(0.),body-footprint+vec2(.146,.246))));
		float contact=1.-smoothstep(.03,.25,length(body-footprint+vec2(.125,.82)));
		tone*=1.-max(.49*shadow,.86*contact);
		ALBEDO=tone*(.72+grain*.836)*(1.-.38*edge)*(.986-.298*grout);
		ROUGHNESS=.473+grain*.297;
		SPECULAR=.226;
	}
}
