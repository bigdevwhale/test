shader_type spatial;
// Regulation-style field markings scaled to the actual plots.
render_mode cull_disabled;
uniform sampler2D gravel : source_color,filter_linear_mipmap_anisotropic;
float line(float d,float w) {
	float f=max(.001,fwidth(d)*.7);
	return smoothstep(-f,f,w-abs(d));
}
float box(vec2 p,vec2 size){
	vec2 q=abs(p)-size;
	return length(max(q,0.))+min(max(q.x,q.y),0.);
}
void fragment(){
	vec2 p=UV;
	vec2 q=abs(p);
	vec3 paint=pow(clamp(COLOR.rgb,vec3(.0),vec3(1.)),vec3(2.2));
	float stripe=mod(floor(p.x/4.5),2.);
	float border=0.;
	float white=0.;
	vec3 c=paint;
	if(COLOR.b>.362 && COLOR.g<.5 && COLOR.r<.33){
		vec2 service=vec2(6.4,4.115);
		border=box(p,vec2(11.887,5.486));
		white=max(line(border,.042),line(box(p,vec2(11.887,4.115)),.042));
		white=max(white,line(box(p,service),.037));
		white=max(white,line(p.y,.038)*(1.-smoothstep(6.4,6.43,q.x)));
		c*=.707+.169*smoothstep(-.2,.1,border);
	}else if(COLOR.r>.54){
		vec2 goal=vec2(12.76,0.);
		float a=box(p,vec2(13.955,7.27));
		float zone=box(q-vec2(11.02,0.),vec2(2.879,2.426));
		c=mix(c,vec3(.257,.056,.031),smoothstep(.0,.08,-zone));
		float arc=length((q-goal)*vec2(1.,.98))-6.48;
		float ring=length(q-vec2(8.165,0.))-1.77;
		white=max(max(line(a,.051),line(p.x,.039)),line(length(p)-1.77,.047));
		white=max(white,max(line(ring,.037),line(zone,.045)));
		white=max(white,line(arc,.048));
		border=a;
	}else{
		bool field=COLOR.g<.46;
		float d=length(vec2(max(0.,q.x-36.4),q.y));
		if(field) {
			float street=smoothstep(22.84,23.31,d)*(1.-smoothstep(27.29,27.7,d));
			c=mix(paint,vec3(.283,.211,.145),street);
			c*=1.+.037*stripe;
			for(int i=0;i<5;i++){
				white=max(white,line(d-23.48-.887*float(i),.034)*.513);
			}
		}
		vec2 size=field?vec2(39.,19.46):vec2(18.47,10.36);
		float radius=field?6.72:2.965;
		border=box(p,size);
		float g=field?10.07:5.007;
		float zone=box(q-vec2(size.x-g*.5,0.),vec2(g*.5,field?10.211:5.321));
		float inside=box(q-vec2(size.x-1.773,0.),vec2(1.773,field?5.151:2.873));
		white=max(white,max(line(zone,.057),line(inside,.049)));
		white=max(white,max(line(length(q)-radius,.052),line(border,.054)));
		white=max(white,max(line(p.x,.047),1.-smoothstep(.085,.156,length(q))));
		white=max(white,line(length(q-size)-.873,.056));
	}
	float grain=dot(texture(gravel,p*.431).rgb,vec3(.549));
	c=mix(c,vec3(.787,.743,.616),white*(1.-smoothstep(.03,.113,border))+.323*white);
	ALBEDO=c*(.643+grain*.631);
	ROUGHNESS=.961;
}
