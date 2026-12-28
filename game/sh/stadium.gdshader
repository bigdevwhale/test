shader_type spatial;
// Metres on the regulation-sized oval. Keep the paint legible at grazing angles.
uniform sampler2D rubber : source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D turf : source_color,filter_linear_mipmap_anisotropic;

float paint(float d,float w){
	float a=clamp(.65*fwidth(d),.001,.45);
	return smoothstep(-a,a,w-abs(d));
}
float box(vec2 p,vec2 size){
	vec2 q=abs(p)-size;
	return length(max(q,0.))+min(max(q.x,q.y),0.);
}

void fragment(){
	vec2 p=UV;
	vec2 q=abs(p);
	float outer=length(vec2(q.x,max(q.y-44.5,0.)));
	float grit=dot(texture(rubber,p*.716).rgb,vec3(.46));
	float grass=dot(texture(turf,p*.423).rgb,vec3(1.7));
	float stripe=mod(floor(10.+p.y/5.38),2.);
	vec3 col=vec3(.045,.157,.041)*(.71+grass*.51+stripe*.083);
	vec2 edge=vec2(33.32,48.28);
	float border=box(q,edge);
	float white=max(paint(border,.061),paint(p.y,.06));
	white=max(white,paint(length(p)-9.15,.058));
	white=max(white,paint(length(q),.136));
	white=max(white,paint(box(q-vec2(0.,edge.y-8.25),vec2(20.16,8.25)),.06));
	white=max(white,paint(box(q-vec2(0.,edge.y-2.75),vec2(9.16,2.75)),.06));
	float mark=length(q-vec2(0.,edge.y-11.));
	white=max(white,paint(mark,.14));
	white=max(white,paint(mark-9.15,.061)*step(q.y,edge.y-16.5));
	white=max(white,paint(length(q-edge)-1.,.061));
	white*=1.-smoothstep(.064,.171,border);
	vec3 track=vec3(.38,.083,.045)*(.74+grit*.693);
	float lines=0.;
	// Four lanes with a border inside and out. Short perpendicular start marks.
	for(int i=0;i<5;i++){
		lines=max(lines,paint(outer-36.65-1.22*float(i),.034));
	}
	float zone=step(36.65,outer)*step(outer,41.53);
	lines=max(lines,paint(p.y+42.,.058)*step(p.x,0.)*zone);
	lines=max(lines,paint(p.y-23.,.055)*step(0.,p.x)*zone);
	float stepout=smoothstep(36.21,36.31,outer);
	white=mix(white,lines,stepout);
	col=mix(col,track,stepout);
	col=mix(col,vec3(.88,.841,.75),white*(.808+.171*grit));
	col=mix(col,vec3(.57,.529,.456)*(.643+grit*.826),smoothstep(41.94,42.,outer));
	if(outer>42.18){discard;}
	ALBEDO=col;
	ROUGHNESS=.893;
	SPECULAR=.254;
}
