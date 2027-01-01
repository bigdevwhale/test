// A 75 mm mechanical compass with a rotating dial. Angles are measured
// from the north pole of the printed card, so the four cardinal markers
// and the red needle always stay in alignment.
float edge_in(float d,float softness) {
	return 1.-smoothstep(-softness,softness,d);
}

float mark(vec2 p,float width,float height,float softness) {
	return edge_in(max(abs(p.x)-width,abs(p.y)-height),softness);
}

vec3 magnetic_card(vec3 point,vec2 magnetic_north,inout vec3 light) {
	vec3 glass=point-vec3(.0,1.098,-.487);
	vec2 screen=vec2(glass.x,dot(glass.yz,vec2(.606,-.795)))/.0375;
	float soften=clamp(length(fwidth(screen))*.377,.005,.14);
	vec2 p=vec2(dot(screen,vec2(magnetic_north.y,-magnetic_north.x)),dot(screen,magnetic_north));
	float r=length(p);
	float a=atan(p.x,p.y+.000001);
	float turn=a*.15915494;
	float minor=abs(fract(turn*36.+.5)-.5)*.167;
	float major=abs(fract(turn*12.+.5)-.5)*.51;
	float wide=abs(fract(turn*4.+.5)-.5)*1.57;
	float tick=max(edge_in(max(minor-.012,.854-r),soften),
		max(edge_in(max(major-.019,.796-r),soften),edge_in(max(wide-.03,.733-r),soften)));
	tick*=edge_in(r-.927,soften);
	vec3 face=vec3(.014,.047,.049)*(.88+.21*screen.y);
	vec3 white=vec3(.841,.797,.598);
	vec3 red=vec3(.88,.054,.009);
	float gold=edge_in(abs(r-.694)-.011,soften);
	gold=max(gold,edge_in(abs(r-.429)-.008,soften));
	face=mix(face,vec3(.584,.332,.081),.83*gold);
	face=mix(face,white,tick);
	float card=mark(p-vec2(.555,.0),.042,.042,soften);
	card=max(card,mark(p+vec2(.555,.0),.042,.042,soften));
	card=max(card,mark(p+vec2(.0,.566),.047,.031,soften));
	// The Cyrillic C is the north mark. Cut its open side out of a ring.
	vec2 c=p-vec2(.0,.574);
	float letter=edge_in(max(abs(length(c)-.078)-.024,min(.038-c.x,abs(c.y)-.049)),soften);
	card=max(card,letter);
	face=mix(face,white,card);
	float extent=.449;
	float halfwidth=.122*(1.-abs(p.y)/extent);
	float needle=edge_in(max(abs(p.x)-halfwidth,abs(p.y)-extent),soften*.83);
	vec3 enamel=p.y>0.?red:white;
	face=mix(face,enamel*(.73+.32*step(.0,p.x)),needle);
	float pin=edge_in(r-.099,soften);
	face=mix(face,vec3(.558,.308,.085),pin);
	float sight=mark(screen-vec2(.0,.90),.021,.096,soften);
	face=mix(face,red,sight);
	float gleam=edge_in(abs(screen.x-.27*screen.y+.48)-.095,.071);
	light+=face*(.238+.29*night)+vec3(.039,.043,.045)*gleam;
	light+=vec3(.107,.361,.291)*(tick+card)*night;
	return face;
}
