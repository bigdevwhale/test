shader_type spatial;
render_mode cull_disabled;
// An old double window: two gathered curtains, a lamp behind them and, for
// a moment after the knock, the shadow of whoever came to the glass.
uniform float lit=0.;
uniform float figure=0.;
uniform float clock=0.;
uniform float power=1.;
float blob(vec2 p,vec2 c,vec2 r,float soft){return 1.-smoothstep(1.-soft,1.+soft,length((p-c)/r));}
void fragment(){
	vec2 p=vec2(UV.x*2.-1.,1.-UV.y);
	float gap=.27+.10*(1.-p.y)*(1.-p.y);
	float cloth=smoothstep(gap-.012,gap+.012,abs(p.x));
	float fold=.5+.5*sin(abs(p.x)*46.+2.3*sin(p.y*2.1+sign(p.x)));
	float pelmet=smoothstep(.885,.9,p.y);
	float lamp=exp(-3.1*length((p-vec2(-.42,.47))*vec2(.72,1.)));
	vec3 room=mix(vec3(.20,.085,.028),vec3(1.,.50,.16),clamp(lamp*1.35,0.,1.));
	// Six frames on the far wall, as in the film.
	vec2 g=(p-vec2(.0,.60))*vec2(7.,5.);
	vec2 q=abs(fract(g)-.5);
	float frames=step(max(q.x,q.y),.34)*step(abs(p.x),.43)*step(abs(p.y-.60),.2);
	room=mix(room,room*vec3(.34,.30,.28),frames*.8);
	vec3 drape=mix(vec3(.50,.17,.05),vec3(1.,.50,.19),.35+.5*fold*(.45+lamp));
	vec3 glow=mix(room,drape*(.42+.95*lamp),cloth);
	glow=mix(glow,drape*.33,pelmet);
	float sway=.025*sin(clock*.9);
	// Head, bun, neck and sloping shoulders, slightly out of focus.
	float body=blob(p,vec2(.02+sway,.545),vec2(.105,.118),.10);
	body=max(body,blob(p,vec2(.10+sway,.625),vec2(.055,.055),.16));
	float rise=clamp((p.y-.17)/.265,0.,1.);
	float half_=.05+.215*sqrt(1.-rise*rise);
	body=max(body,(1.-smoothstep(half_-.015,half_+.015,abs(p.x-.03-sway*.7)))*(1.-smoothstep(.47,.49,p.y)));
	glow*=1.-.80*body*figure;
	float fres=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	vec3 off=mix(vec3(.035,.043,.047),vec3(.21,.155,.11)*(.55+.45*fold),max(cloth,pelmet)*.75);
	ALBEDO=mix(off,off*.4,lit);
	ROUGHNESS=.62;
	SPECULAR=.12+.3*fres;
	EMISSION=glow*lit*power;
}
