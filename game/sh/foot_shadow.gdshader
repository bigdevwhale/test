shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never,cull_disabled,shadows_disabled;

// Both soles are in the visible pedestrian's existing contact surface. The
// extra four vertices need no additional instances, shadow pass or CPU poses.
uniform sampler2D skin : filter_linear,repeat_disable;
uniform sampler2D postures : filter_linear,repeat_disable;
uniform sampler2D resident_state : filter_nearest,repeat_disable;
uniform float walk_rows;
uniform float stand_rows;
uniform float sit_rows;
uniform vec4 posture_rows;
uniform float people;
uniform vec2 span;
global uniform vec4 weather_state;

varying vec2 plane;
varying flat vec4 tread;
varying flat vec2 cover;

vec3 mapped(sampler2D atlas,vec4 q,float x,float width,float row) {
	return vec3(dot(textureLod(atlas,vec2(x*width,row),0.),q),
		dot(textureLod(atlas,vec2((x+1.)*width,row),0.),q),
		dot(textureLod(atlas,vec2((x+2.)*width,row),0.),q));
}

// Only two skin influences are needed per shoe, one near the heel and one
// at the flexing toe. The row selection mirrors walker_figure.gdshaderinc.
vec3 posed(vec3 bind_point,float joint,vec4 rows,float blend,int stairs) {
	vec4 q=vec4(bind_point,1.);
	if (stairs>0) {
		int x=22+int((joint<13.?joint-9.:joint-13.)*3.);
		return vec3(dot(texelFetch(resident_state,ivec2(x,stairs),0),q),
			dot(texelFetch(resident_state,ivec2(x+1,stairs),0),q),
			dot(texelFetch(resident_state,ivec2(x+2,stairs),0),q));
	}
	float x=joint*3.+.5;
	vec3 at=vec3(0.);
	float motion=rows.z*(1.-min(1.,blend));
	float rest=(1.-rows.z)*(1.-min(1.,blend));
	if (motion>.001) at+=mapped(skin,q,x,span.x,rows.x)*motion;
	if (rest>.001) at+=mapped(skin,q,x,span.x,rows.y)*rest;
	if (blend>.001) at+=mapped(postures,q,x,1./63.,rows.w)*min(1.,blend);
	if (blend>1. && joint<13.) at=mix(at,mapped(postures,q,x,1./63.,rows.x),blend-1.);
	return at;
}

void vertex() {
	float id=mod(floor(INSTANCE_CUSTOM.y),2048.);
	float person=floor(mod(id,512.)/16.)+floor(id/512.)*people;
	float phase=fract(INSTANCE_CUSTOM.x);
	float first=person*(walk_rows+stand_rows+sit_rows+4.);
	float walk=(first+phase*walk_rows+.5)*span.y;
	float pace=INSTANCE_CUSTOM.z;
	float own=fract(mod(id,512.)*.618034+.17);
	float idle=fract(TIME*(.13+.05*own)+own);
	bool seated=INSTANCE_CUSTOM.y>=4096.;
	int slot=int(floor(INSTANCE_CUSTOM.x));
	float blend=0.;
	float other=0.;
	float floor_offset=0.;
	float strength=1.;
	int stairs=0;
	bool fitted=false;
	float level=0.;
	float grade=0.;
	if (slot>0) {
		vec4 state=texelFetch(resident_state,ivec2(0,slot),0);
		idle=state.x;
		blend=state.y;
		float bike_end=posture_rows.x+posture_rows.y+posture_rows.z+4.;
		float count=bike_end+posture_rows.w+step(.5,posture_rows.w);
		float frame=person*count+phase*posture_rows.x;
		float rows=float(textureSize(postures,0).y);
		if (state.w>7.5) {
			stairs=slot;
			vec4 step_data=texelFetch(resident_state,ivec2(46,slot),0);
			floor_offset=step_data.x;
			fitted=step_data.w<-.5;
			if (fitted) {
				vec2 slopes=texelFetch(resident_state,ivec2(47,slot),0).xy;
				level=VERTEX.x>0.?step_data.y:step_data.z;
				grade=VERTEX.x>0.?slopes.x:slopes.y;
			}
			// The supporting plane splits into several levels in a bus doorway.
			// Fade out there rather than projecting a disc into empty space.
			strength=clamp(1.+4.*(state.z+1.),0.,1.);
		} else if (state.z>=0.) {
			frame=person*count+posture_rows.x+1.+state.z*posture_rows.y;
			blend=1.-smoothstep(.78,1.,state.z);
			pace=0.;
		} else if (state.z < -4.5) {
			frame=-state.z-5.;
			blend=1.;
		} else if (state.z < -3.5) {
			frame=person*count+bike_end+phase*posture_rows.w;
			blend=1.;
		} else if (state.z < -1.5) {
			frame=person*count+posture_rows.x+posture_rows.y+2.+phase*posture_rows.z;
			walk=(person*count+bike_end-.5)/rows;
			blend=-state.z-1.;
			// The pedalling shoe is high above the road. Only the supporting
			// foot at a stop can leave a contact, even while the frame banks.
			strength=VERTEX.x>0.?smoothstep(1.33,1.98,blend):0.;
		}
		other=(frame+.5)/rows;
	}
	float rest=first+walk_rows+1.+(seated?stand_rows+1.+idle*sit_rows:idle*stand_rows);
	vec4 sample_rows=vec4(walk,(rest+.5)*span.y,pace,other);
	float foot=VERTEX.x>0.?11.:19.;
	vec3 reach=vec3(0.,0.,.66*UV2.x);
	vec3 heel=posed(VERTEX-reach,foot,sample_rows,blend,stairs);
	vec3 toe=posed(VERTEX+reach,foot+1.,sample_rows,blend,stairs);
	vec2 line=toe.xz-heel.xz;
	float length2=max(.00001,dot(line,line));
	vec2 axis=line*inversesqrt(length2);
	float size=UV2.y;
	plane=UV*vec2(.302,.393);
	vec2 ground=.5*(heel.xz+toe.xz)+size*(axis*plane.y+vec2(axis.y,-axis.x)*plane.x);
	float y=fitted?level+dot(ground,axis)*grade:ground.y*INSTANCE_CUSTOM.w;
	VERTEX=vec3(ground.x,.008+y,ground.y);
	if (fitted) {
		heel.y-=level+dot(heel.xz,axis)*grade;
		toe.y-=level+dot(toe.xz,axis)*grade;
	}
	tread=vec4(.5*sqrt(length2)/size,.355*UV2.x/size,(vec2(heel.y,toe.y)+floor_offset)/size);
	float soft=clamp(.24*weather_state.y+.39*weather_state.z+.59*weather_state.w,0.,1.);
	cover=vec2(strength*(1.-.21*soft),soft);
}

void fragment() {
	float t=clamp(.5+.5*plane.y/max(.009,tread.x),0.,1.);
	float gap=max(0.,mix(tread.z,tread.w,t));
	float blur=smoothstep(.004,.096,gap);
	float width=tread.y*(.94+.16*t)+.006*cover.y+.034*blur;
	float d=length(vec2(plane.x,max(abs(plane.y)-tread.x,0.)));
	float contact=1.-smoothstep(width*.43,width+.067+.026*blur,d);
	float ambient=1.-smoothstep(.018,.276,length(plane*vec2(1.,.725)));
	float shade=(.559-.49*blur)*contact+.161*ambient;
	ALBEDO=vec3(.001,.0012,.0014);
	ALPHA=cover.x*shade*(1.-smoothstep(.045,.236,gap));
}
