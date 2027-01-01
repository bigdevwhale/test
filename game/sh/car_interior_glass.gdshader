shader_type spatial;
render_mode cull_disabled,blend_mix,depth_draw_never,shadows_disabled,unshaded;
#include "seasons.gdshaderinc"
#include "car_cracks.gdshaderinc"
uniform vec4 fracture_load=vec4(0.);
uniform float half_length=2.168;
uniform vec4 fracture_at=vec4(0.);
varying flat vec3 fracture;
global uniform float night;
global uniform vec4 daylight_sun;
uniform float serial = 12.;
varying vec3 local;
varying flat float pane;
void vertex() {
	local=VERTEX;
	pane=UV2.x;
	fracture=vec3(.0);
	if(any(greaterThan(fracture_load,vec4(.0)))) {
		fracture=glass_hit(VERTEX*vec3(-1.,1.,-1.),NORMAL,fracture_load,fracture_at,half_length,COLOR.a);
	}
}

vec2 droplet(vec2 coord) {
	vec2 cell=floor(coord);
	float id=weather_seed(cell);
	vec2 centre=.212+.574*vec2(id,fract(id*67.51));
	vec2 v=fract(coord)-centre;
	float size=.038+.194*fract(id*14.37);
	float r=length(v)/size;
	float fill=(1.-smoothstep(.54,1.,r))*smoothstep(.37,.664,id);
	float shine=1.-smoothstep(.016,.44,length(v/size-vec2(.31,-.27)));
	return vec2(fill,shine*fill);
}

float wiped(vec3 p,float wet) {
	// The wiper joints, serial number and sweep function are the same as
	// in car.gdshader. Re-wetting starts only after the blade has passed.
	float rate=(.320+.782*wet)*(1.414+wet*4.76);
	float cycle=TIME*rate+serial*1.516;
	float sweep=smoothstep(.119,.37,wet);
	float amount=.0;
	for(int i=0;i<2;i++) {
		float start=i==0?-.663:-.035;
		float y=i==0?.919:.952;
		vec2 delta=vec2(-p.x-start,(p.y-y)*1.568);
		float r=length(delta);
		float angle=atan(delta.y,delta.x)-.101;
		float arc=1.341*sweep;
		float t=acos(clamp(1.-2.*angle/max(.001,arc),-1.,1.));
		float elapsed=min(mod(cycle-t,6.2831853),mod(cycle+t,6.2831853));
		float fan=smoothstep(.041,.114,r)*(1.-smoothstep(.587,.620,r));
		fan*=smoothstep(-.063,.068,angle)*(1.-smoothstep(arc-.018,arc+.008,angle));
		amount=max(amount,fan*sweep*(.966-.042*elapsed));
	}
	return amount;
}

void fragment() {
	vec2 border=min(UV,vec2(1.)-UV);
	float d=min(border.x*1.64,border.y);
	float film=clamp(surface_state.x*.93+weather_state.y*.71,0.,1.);
	float wet=weather_state.y;
	float front=pane==1.?1.:0.;
	float edge=1.-smoothstep(.0,.13,d);
	float dark=1.-smoothstep(.0,.020,d);
	float top=smoothstep(.814,.998,UV.y);
	float ceramic=1.-smoothstep(.146,.286,length(fract(UV*vec2(270.,130.))-.5));
	float print=(1.-smoothstep(.019,.053,d))*ceramic;
	vec2 beads=vec2(0.);
	if (film>.017) {
		vec2 p=vec2(local.x+.813*local.z,local.y+.039*local.x);
		float fan=front>.5?wiped(local,wet):.0;
		float coverage=mix(.288,.976,edge)*(1.-fan);
		coverage=mix(coverage,max(coverage,.46),1.-front);
		vec2 a=droplet(p*vec2(61.,52.));
		vec2 b=droplet(p*vec2(33.,22.)+vec2(.0,TIME*(.046+.243*wet)));
		beads=(a+b)*film*coverage;
	}
	float winter=surface_state.y*.078*edge;
	float rear=pane==2.?1.:0.;
	float demist=rear*(1.-smoothstep(.007,.036,abs(fract(UV.y*15.)-.5)));
	float glass=.024+.046*edge+.043*top+.016*(1.-front);
	vec3 c=vec3(.257,.354,.394)*(1.-.91*night);
	c=mix(c,vec3(.012,.017,.024),max(dark,print));
	c=mix(c,vec3(.193,.097,.038),demist);
	c=mix(c,vec3(.68,.76,.82),winter);
	c+=vec3(.86,.95,1.)*beads.y*(.94-.58*night);
	ALBEDO=c;
	ALPHA=clamp(glass+.63*dark+.34*print+.43*beads.x+.29*beads.y+.19*demist+winter,.0,.94);
	if(fracture.x>.0) {
		vec2 cut=glass_split(fracture,UV,-local.z,serial);
		// Keep the fractured lip thin in the driver's direct line of sight.
		float sight=1.-smoothstep(.055,.185,length((UV-vec2(.793,.51))*vec2(1.33,1.)));
		cut*=1.-.53*front*sight;
		ALBEDO=ALBEDO*(1.-cut.y)+cut.x*vec3(.84,.927,.986)*(1.48-1.326*night);
		ALPHA=mix(ALPHA,.963,.92*cut.y);
	}
}
