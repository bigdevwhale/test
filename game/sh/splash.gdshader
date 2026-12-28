shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "ground.gdshaderinc"
#include "rain.gdshaderinc"
uniform float near_lamp=.0;
varying flat float impact_age;
varying flat float energy;
varying flat float brightness;
varying flat float scatter;

// Each quad follows one cell of the analytic rain field. Snap its grid to
// the eye so advancing to the next cell cannot restart the current event.
void vertex(){
	vec3 eye=MAIN_CAM_INV_VIEW_MATRIX[3].xyz;
	bool second=INSTANCE_ID>=1681;
	int serial=second?INSTANCE_ID-1681:INSTANCE_ID;
	int span=second?47:41;
	vec2 offset=vec2(float(serial%span),float(serial/span))-float(span/2);
	float step_m=second?.347:RAIN_SPACING;
	vec2 centre=second?eye.zx/step_m+SECOND_SHEET:eye.xz/step_m;
	vec2 cell=round(centre)+offset;
	float flux=weather_state.y;
	vec4 event=rain_event(cell,second?TIME*1.271:TIME,second?flux*flux*.874:flux);
	vec2 p=cell+event.xy;
	if(second)p=(p-SECOND_SHEET).yx;
	p*=step_m;
	float dist=distance(eye.xz,p);
	float age=second?event.z/1.271:event.z;
	impact_age=age;
	energy=.0;
	brightness=0.;
	scatter=0.;
	POSITION=vec4(0.,0.,2.,1.);
	if(event.w>.01 && dist<(second?7.2:10.1) && age<.176){
		vec3 path=path_mask(p);
		vec3 road=exposure_at(p);
		float film=surface_state.x*(1.-smoothstep(.007,.039,road.r));
		float hard=smoothstep(.204,.73,max(path.r,path.g));
		float a=textureLod(noise_tex,p*.21,.0).r;
		float b=textureLod(noise_tex,p*.047,.0).r;
		float c=textureLod(noise_tex,p*.9,.0).r;
		float puddle=standing_water(p,film,road,a,b,c);
		float strength=film*(.33+.67*hard)*(.463+.537*puddle);
		float size=mix(.081,.144,event.w)*(second?.842:1.)*(.728+.272*puddle);
		float lift=.009+.039*smoothstep(.34,.728,path.g);
		vec3 start=vec3(p.x,hgt(p)+lift,p.y);
		vec3 view=(VIEW_MATRIX*vec4(start,1.)).xyz;
		// In the first instants a crown bursts outwards. A smaller column
		// then rebounds in the middle as droplets return to the surface.
		view.xy+=vec2(VERTEX.x,(VERTEX.y+.462)*.591)*size;
		float edge=smoothstep(.65,1.,dist/(second?7.2:10.1));
		energy=strength*(1.-edge)*(.713+.287*event.w)*(1.-smoothstep(.118,.176,age));
		brightness=near_lamp*(1.-smoothstep(2.,11.,dist));
		scatter=weather_seed(cell+.372);
		if(energy>.008 && view.z<-.037)POSITION=PROJECTION_MATRIX*vec4(view,1.);
	}
}

void fragment(){
	vec2 q=(vec2(UV.x-.5,.962-UV.y))*vec2(1.,.591);
	float t=impact_age;
	float spray=.0;
	float pixels=clamp(fwidth(q.x)*.47,.007,.177);
	float spike=sin(clamp((t-.016)*9.3,.0,1.)*3.14159);
	float shaft=.276*spike;
	float r=length(vec2(q.x,max(.0,q.y-shaft)));
	float column=(1.-smoothstep(.006,.084+pixels,r))*spike*.788;
	column*=1.-smoothstep(.006,.066,abs(q.x)+q.y*.107);
	for(int j=0;j<5;j++){
		float i=float(j);
		float seed=fract(scatter*9.137+i*.3871);
		float vx=(i-2.37+seed*.741)*(1.032+.637*seed);
		float vy=2.57+3.471*fract(i*.61+scatter*4.175);
		vec2 local=q-vec2(vx,vy-36.35*t)*t;
		float radius=.012+.012*seed;
		float d=length(local*vec2(1.,.697));
		spray+=radius/(radius+pixels)* (1.-smoothstep(max(.0,radius-pixels),radius+pixels,d));
	}
	float base=(1.-smoothstep(.0,.051,abs(length(q*vec2(.718,1.))-.041-t*1.815)))
		*(1.-smoothstep(.006,.046,t));
	float opacity=min(1.,base*.617+column+spray*1.48)*energy;
	ALBEDO=mix(vec3(.663,.787,.881),vec3(.076,.124,.189),night)+vec3(1.,.771,.47)*brightness;
	ALPHA=.826*opacity;
}
