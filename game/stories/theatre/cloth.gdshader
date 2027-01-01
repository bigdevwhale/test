shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform sampler2D frame_tex : source_color, filter_linear, repeat_disable;
uniform float running=0.;
uniform float clock=0.;
varying vec2 cloth;
varying float ripple;
varying vec2 loom;

void vertex() {
	// Lashed corners are rigid while the sail yields a little to the breeze.
	vec2 p=UV*2.-1.;
	float soft=(1.-p.x*p.x)*(1.-p.y*p.y);
	float air=sin(7.*p.x+clock*.873+1.6*p.y)*.009+sin(19.*p.x+1.9*clock-2.*p.y)*.0034;
	loom=p*vec2(3.12,1.79);
	VERTEX.z+=.038*soft+air*soft;
	VERTEX.y-=.022*(1.-p.x*p.x);
	ripple=air;
	cloth=vec2(1.02631579,1.04678363)*p;
}

void fragment() {
	vec2 at=.5+.5*cloth;
	float dust=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.005837))));
	float edge=max(abs(cloth.x),abs(cloth.y));
	float falloff=1.-.103*dot(cloth,cloth);
	float light=running*falloff*(1.+ripple+.0027*sin(clock*91.));
	float area=1.-smoothstep(.995,1.002,edge);
	vec3 frame=texture(frame_tex,clamp(at,vec2(.001),vec2(.999))).rgb;
	// A little tension at every eyelet, warm reflected light near the
	// ropes and broad folds where the canvas has been stored rolled up.
	vec2 run=vec2(3.12,1.79)-abs(loom);
	float seam=min(run.x,run.y);
	float lace=run.x<run.y?loom.y/.425+.5:loom.x/.396;
	float pinch=sin(length(vec2(fract(lace)-.5,seam*1.72))*16.)*exp(-seam*6.);
	float fold=.53*sin(13.*loom.x+loom.y*1.42+clock*.75)
		+.27*sin(27.*loom.x-2.*loom.y+clock*.76)+.2*sin(47.*loom.x+.7*loom.y);
	float hem=1.-smoothstep(.0,.004,abs(seam-.062));
	float warm=smoothstep(.35,2.9,abs(loom.x))*smoothstep(-.4,.84,loom.y);
	vec3 linen=vec3(.047,.054,.072)*(.94+8.*ripple+.061*dust+.19*pinch+.095*fold-.23*hem);
	linen+=vec3(.048,.019,.004)*warm;
	linen+=vec3(.027,.013,.003)*exp(-max(.0,1.79+loom.y)*3.1);
	// The dark border is still recognisably unbleached cloth when the
	// projection lamp is running. Leave a small reflected black floor.
	linen+=light*(1.-area)*vec3(.059,.055,.047);
	ALBEDO=linen*(1.-running*.901*area)+area*light*frame*vec3(1.42,1.37,1.24);
}
