shader_type spatial;
render_mode cull_disabled,unshaded,shadows_disabled,depth_draw_never,blend_mix;
#include "ground.gdshaderinc"
global uniform float night;
uniform float span=29.;
uniform float far_band=.0;
uniform float sheltering=.0;
uniform vec2 drift;
uniform vec3 sunlight;
uniform float near_lamp=.0;
varying float weight;
varying float flake;
varying float sparkle;

// No spawning or respawning in view. A moving, wrapped volume of droplets is
// fixed in world coordinates, so the walker actually passes through it.
void vertex(){
	vec4 random=INSTANCE_CUSTOM;
	float snow=weather_state.z;
	float rain=weather_state.y;
	float flux=max(rain,snow);
	vec3 eye=MAIN_CAM_INV_VIEW_MATRIX[3].xyz;
	vec3 extent=vec3(span,span*.63,span);
	float r=fract(23.327*random.a);
	flake=step(r,snow/max(.001,rain+snow));
	float drift_speed=mix(.82+random.a*.36,.31+.57*random.a,flake);
	float speed=mix(11.9+random.a*5.2,.716+random.a*.713,flake);
	vec3 fall=vec3(-drift.x*drift_speed,-speed*TIME,-drift.y*drift_speed);
	float phase=random.y*30.47+TIME*(.61+random.z);
	float scoop=sin(phase);
	fall.xz+=flake*vec2(scoop*.341+cos(phase*.67)*.1,cos(phase*.88)*.211);
	vec3 at=(fract(random.xyz+(fall-eye)/extent+.5)-.5)*extent;
	float dist=length(at);
	float cutoff=step(random.w,clamp(.19+flux*.864,.0,1.));
	float edge=max(max(abs(at.x),abs(at.z)),abs(at.y)*1.587);
	float fade=1.-smoothstep(.424*span,.5*span,edge);
	float near=smoothstep(.417,1.643,dist);
	if(far_band>.0)near=smoothstep(8.13,13.11,dist);
	vec3 p=eye+at;
	float height=hgt(p.xz);
	float roof=exposure_at(p.xz).r*42.5;
	float uncovered=smoothstep(-.02,.08,p.y-height-roof);
	// Roof cells are conservative near posts. Attenuate only the close
	// layer when the eye is inside an enclosed passenger cabin.
	float local=1.-sheltering*(1.-smoothstep(1.7,3.8,dist));
	vec3 view=mat3(VIEW_MATRIX)*at;
	vec2 push=(mat3(VIEW_MATRIX)*vec3(-3.166*surface_state.w,-speed,-1.23*surface_state.w)).xy;
	vec2 axis=normalize(push+vec2(.0001));
	vec2 side=vec2(-axis.y,axis.x);
	float stretch=clamp(length(push)/speed,.141,1.);
	float wide=mix((.0052+.0039*random.y)*max(1.,dist*.134),(.018+.025*r),flake);
	float long_=mix((.12+.128*r)*stretch,wide*(1.+.267*scoop),flake);
	view.xy+=side*VERTEX.x*wide+axis*VERTEX.y*long_;
	float phase_light=max(.0,dot(normalize(at+vec3(.001)),sunlight));
	sparkle=pow(phase_light,6.)+near_lamp*(1.-smoothstep(3.,11.,dist));
	weight=fade*cutoff*near*uncovered*local*flux;
	weight*=mix(.48,.81,flake)*(.697+.42*random.z)*(1.-.286*far_band);
	POSITION=PROJECTION_MATRIX*vec4(view,1.);
	if(weight<.003 || view.z>-.173)POSITION=vec4(0.,0.,2.,1.);
}

void fragment(){
	vec2 d=UV*2.-1.;
	float snow=1.-smoothstep(.067,1.,dot(d,d));
	float rain=(1.-smoothstep(.04,1.,abs(d.x)))*(1.-d.y*d.y);
	float fall=mix(rain,snow,flake);
	vec3 day=mix(vec3(.497,.611,.731),vec3(.997,1.041,1.089),flake);
	vec3 dusk=mix(vec3(.037,.068,.122),vec3(.194,.247,.322),flake);
	ALBEDO=mix(day,dusk,night)+vec3(.647,.566,.356)*sparkle;
	ALPHA=fall*weight;
}
