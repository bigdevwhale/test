// Pedestrians: skeleton in a texture, dyes in a palette, fabrics in layers.
// INSTANCE_CUSTOM.x = state row + gait phase. Zero row is plain locomotion.
// INSTANCE_CUSTOM.y = person*16+dye, +512 per season, +2048 for an umbrella,
// +4096 seated. Its fraction opens the umbrella. z = movement, w = slope.
uniform sampler2D skin : filter_linear, repeat_disable;
uniform sampler2D postures : filter_linear, repeat_disable;
uniform sampler2D resident_state : filter_nearest, repeat_disable;
uniform sampler2D fabric : source_color,filter_nearest,repeat_disable;
uniform sampler2DArray skins : source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2DArray cloths : filter_linear_mipmap,repeat_enable;
uniform vec2 span;
uniform float walk_rows;
uniform float stand_rows;
uniform float sit_rows;
uniform vec4 posture_rows;
uniform float people;
uniform float dyes;
global uniform float foliage_phase;
varying vec4 garment;
varying vec2 eye_chart;
varying vec3 tint;
varying vec3 second;
varying vec3 plain;
varying flat vec2 cloth;
varying flat float blink;
varying float hem;
varying float shut;
varying float articulation;

// Each bone transforms all four clothing and skin influences identically.
// The three taps are affine rows. Texture filtering interpolates keyframes.
mat4 bone_at(float j,vec4 rows,vec4 act) {
	bool left=act.y>.5 && j>=6. && j<=8.;
	bool right=act.z>.5 && j>=14. && j<=16.;
	bool leg=act.x<0. && ((j>=9. && j<=12.) || (j>=17. && j<=20.));
	if (left || right || leg) {
		int x=leg?22+int((j<13.?j-9.:j-13.)*3.):int((left ? j-5. : j-10.)*3.);
		int y=int(abs(act.x));
		return mat4(texelFetch(resident_state,ivec2(x,y),0),
			texelFetch(resident_state,ivec2(x+1,y),0),
			texelFetch(resident_state,ivec2(x+2,y),0),vec4(0.,0.,0.,1.));
	}
	float x=j*3.+.5;
	vec4 a=vec4(0.),b=vec4(0.),c=vec4(0.);
	float blend=min(1.,act.w);
	float moving=rows.z*(1.-blend);
	float still=(1.-rows.z)*(1.-blend);
	if (moving>.001) {
		a=textureLod(skin,vec2(x*span.x,rows.x),0.)*moving;
		b=textureLod(skin,vec2((x+1.)*span.x,rows.x),0.)*moving;
		c=textureLod(skin,vec2((x+2.)*span.x,rows.x),0.)*moving;
	}
	if (still>.001) {
		a+=textureLod(skin,vec2(x*span.x,rows.y),0.)*still;
		b+=textureLod(skin,vec2((x+1.)*span.x,rows.y),0.)*still;
		c+=textureLod(skin,vec2((x+2.)*span.x,rows.y),0.)*still;
	}
	if (blend>.001 && j<21.) {
		a+=textureLod(postures,vec2(x/63.,rows.w),0.)*blend;
		b+=textureLod(postures,vec2((x+1.)/63.,rows.w),0.)*blend;
		c+=textureLod(postures,vec2((x+2.)/63.,rows.w),0.)*blend;
		// At a stop, just the left leg unfolds onto the pavement. The
		// opposite pedal and the bars keep their own positions.
		if (act.w>1. && j>=9. && j<=12.) {
			float plant=act.w-1.;
			a=mix(a,textureLod(postures,vec2(x/63.,rows.x),0.),plant);
			b=mix(b,textureLod(postures,vec2((x+1.)/63.,rows.x),0.),plant);
			c=mix(c,textureLod(postures,vec2((x+2.)/63.,rows.x),0.),plant);
		}
	}
	return mat4(a,b,c,vec4(0.,0.,0.,1.));
}

#include "res://game/sh/guitar_hands.gdshaderinc"

mat2 turn2(float a) {
	return mat2(vec2(cos(a),-sin(a)),vec2(sin(a),cos(a)));
}

void vertex() {
	float id=floor(INSTANCE_CUSTOM.y);
	float seated=step(4096.,id);
	id-=4096.*seated;
	float carrying=step(2048.,id);
	id-=2048.*carrying;
	float season=floor(id/512.);
	id-=512.*season;
	float person=floor(id/16.)+season*people;
	float phase=fract(INSTANCE_CUSTOM.x);
	float pace=INSTANCE_CUSTOM.z;
	float slope=INSTANCE_CUSTOM.w;
	float block=walk_rows+stand_rows+sit_rows+4.;
	float first=person*block;
	float info=(first+block-.5)*span.y;
	float walk=(first+phase*walk_rows+.5)*span.y;
	float own=fract(id*.6180340+.17);
	float idle=fract(TIME*(.13+.05*own)+own);
	int slot=int(floor(INSTANCE_CUSTOM.x));
	vec4 focus=vec4(0.);
	vec4 hands=vec4(0.);
	vec4 act=vec4(0.);
	vec4 torso=vec4(0.);
	float alternate=0.;
	vec4 stairs=vec4(0.);
	if (slot>0) {
		vec4 state=texelFetch(resident_state,ivec2(0,slot),0);
		bool stepping=state.w>7.5;
		if (stepping) {
			stairs=texelFetch(resident_state,ivec2(46,slot),0);
			state.w-=8.;
		}
		if (state.w>3.5) {
			torso=texelFetch(resident_state,ivec2(21,slot),0);
			state.w-=4.;
		}
		hands=texelFetch(resident_state,ivec2(2,slot),0);
		own=hands.z;
		idle=state.x;
		float block_end=posture_rows.x+posture_rows.y+posture_rows.z+4.;
		float total=block_end+posture_rows.w+step(.5,posture_rows.w);
		bool lowering=state.z>=0.;
		float frame=lowering ? posture_rows.x+1.+state.z*posture_rows.y : phase*posture_rows.x;
		float height=float(textureSize(postures,0).y);
		act=vec4(float(stepping?-slot:slot),mod(state.w,2.),floor(state.w*.5),
			lowering?1.-smoothstep(.78,1.,state.z):state.y);
		if (lowering) pace=0.;
		if (state.z < -4.5) {
			// Only the selected riders need this atlas extension. The row
			// comes from the same clock as the deck and wheel contact.
			frame=-state.z-5.-person*total;
			act.w=1.;
		} else if (state.z < -3.5) {
			frame=block_end+phase*posture_rows.w;
			act.w=1.;
		} else if (state.z < -1.5) {
			frame=posture_rows.x+posture_rows.y+2.+phase*posture_rows.z;
			walk=(person*total+block_end-.5)/height;
			act.w=-state.z-1.;
		}
		alternate=(person*total+frame+.5)/height;
	}
	float stand=(first+walk_rows+1.+(seated>.5?stand_rows+1.+idle*sit_rows:idle*stand_rows)+.5)*span.y;
	vec4 joint=floor(CUSTOM0*255.+.5);
	vec4 load=CUSTOM1;
	float head=dot(vec4(equal(joint,vec4(4.))),load)+.4*dot(vec4(equal(joint,vec4(3.))),load);
	vec3 rest=VERTEX;
	garment=vec4(rest,id);
	eye_chart=UV;
	if (carrying>.5) joint+=vec4(7.)*vec4(greaterThanEqual(joint,vec4(14.)))*vec4(lessThanEqual(joint,vec4(16.)));
	articulation=0.;
	shut=0.;
	if (head>.01) {
		if (slot>0) focus=texelFetch(resident_state,ivec2(1,slot),0);
		vec3 pivot=textureLod(skin,vec2(.5*span.x,info),0.).xyz;
		float t=TIME+own*47.3;
		// Irregular spacing, fast close, a short hold and a slower release.
		// The phase of the lids is common to the lash strip and the skin.
		float period=3.12+2.03*own;
		float span_id=floor(t/period);
		float mark=.5+.24*sin(2.237*span_id+17.*own);
		float age=t-(span_id+mark)*period;
		if (sin(span_id*4.178+11.*own)>.923 && age>.217) age-=.289;
		shut=smoothstep(-.064,-.003,age)*(1.-smoothstep(.023,.144,age));
		// A negative value carries the two channels from the recording.
		// Only unvoiced background conversations use a procedural rhythm.
		float width=0.;
		if (focus.z<0.) {
			width=(floor(-focus.z*.5)-128.)/127.;
			articulation=mod(-focus.z,2.);
			focus.z=articulation;
		} else {
			float rhythm=TIME*(20.8+5.9*own)+own*7.+1.78*sin(t*6.246);
			articulation=focus.z*(.08+.91*pow(.5+.5*sin(rhythm),.73))*(.84+.16*sin(9.*t));
		}
		float attention=max(mod(hands.w,2.),smoothstep(.04,.31,length(focus.xy)));
		float wander=(.131*sin(t*.71)+.119*sin(t*.37+1.6))*(1.-.94*attention);
		float turn=clamp(wander+.836*focus.x,-1.03,1.03);
		float tilt=clamp(.895*focus.y+.024*sin(t*.92)+.014*sin(t*2.35)*focus.z,-.584,.451);
		if (UV2.y==9.) {
			float side=sign(VERTEX.x);
			// Hold a fixation between saccades. A conversation narrows the
			// search to the listener's eyes and mouth.
			float tick=t*(.73+.26*own)+.131*sin(2.41*t);
			float choice=floor(tick)+smoothstep(.90,.998,fract(tick));
			float wide=1.-.79*attention;
			float horizontal=.16*focus.x+.093*wide*sin(2.72*choice+19.*own);
			float vertical=.15*focus.y+.051*wide*cos(1.86*choice+.4);
			vec2 glance=vec2(3.26,-.445*side)*horizontal;
			glance+=vec2(-.435*side,-3.335)*vertical;
			UV-=glance*.0109;
		}
		// The packed face is rotated in the skin layer: x runs from the
		// hairline to the chin. Lash UVs stay on the upper lid as it closes.
		vec2 face_uv=UV;
		bool rim=UV2.y<.5 && UV.x>1.5 && UV.y>=1.;
		if (rim) face_uv=vec2(fract(UV.y),.49962+(floor(UV.y)-1.)/8192.);
		if ((UV2.y<.5 || UV2.y==12.) && UV2.x>=0. && face_uv.x<.535) {
			float across=abs(face_uv.y-.49962);
			float eyelid=1.-smoothstep(.009,.018,abs(across-.047));
			float lower=smoothstep(.300,.305,face_uv.x);
			float band=1.-smoothstep(.006,.021,abs(face_uv.x-.301));
			float brow=(1.-smoothstep(.004,.016,abs(face_uv.x-.273)))*(1.-smoothstep(.017,.036,abs(across-.049)));
			float lift=.0019*focus.w+.0013*focus.z*(.45+.55*sin(t*4.05));
			VERTEX.y+=brow*lift+mix(-.009,.0023,lower)*eyelid*shut*band;
			VERTEX.z+=.0023*eyelid*shut*band;
			float chin=smoothstep(.404,.408,face_uv.x)*(1.-smoothstep(.435,.476,face_uv.x))*(1.-smoothstep(.017,.048,across));
			float corner=(1.-smoothstep(.012,.03,abs(face_uv.x-.402)))*(1.-smoothstep(.003,.023,abs(across-.025)));
			// Jaw opening narrows at the corners. The smile lifts both
			// cheeks slightly and softens the eyelids above them.
			float cheek=(1.-smoothstep(.005,.047,abs(face_uv.x-.348)))*(1.-smoothstep(.006,.041,abs(across-.064)));
			float smile=focus.w*(.948+.052*sign(VERTEX.x))*(1.-.48*articulation);
			float rounding=articulation*max(0.,-width);
			float peak=(1.-smoothstep(.006,.026,abs(face_uv.x-.397)))*(1.-smoothstep(.002,.021,across));
			float fall=.0081*articulation*chin*(1.-.84*smoothstep(.006,.024,across));
			VERTEX.y+=.00147*peak*articulation-.0015*corner*(rounding+.39*articulation);
			VERTEX.y+=smile*(.00252*corner+.0017*cheek+.00062*eyelid*lower*band)-.00183*corner-fall;
			VERTEX.z+=.0015*cheek*smile;
			VERTEX.x+=sign(VERTEX.x)*corner*(.00196*smile+.0038*width-.0033*rounding-.00094);
			float lips=(1.-smoothstep(.006,.021,abs(face_uv.x-.406)))*(1.-smoothstep(.012,.029,across));
			VERTEX.z+=.0037*lips*max(0.,-width)-chin*.0022*articulation;
		}
		if (rim) UV.x+=4.*(VERTEX.y-rest.y);
		// The hair tie follows the skull. Longer strands lag behind turns
		// and lift slightly on each landing instead of swinging as a block.
		if (UV2.y==1. && UV2.x>=12. && UV2.x<=13.) {
			vec3 delta=rest-pivot;
			float tail=UV2.x==13.?1.:.33;
			float soft=smoothstep(.03,.208,.078-delta.y)*smoothstep(.056,.116,-delta.z);
			if (tail>.5) soft*=1.-smoothstep(.039,.075,abs(delta.x));
			float jog=pace*act.w;
			float step_phase=phase*6.2831853-.82*soft;
			float drag=-.011*pace-.217*jog+(.058*pace+.148*jog)*cos(2.*step_phase+.38);
			float swing=sin(step_phase+.47)*(.075*pace+.128*jog)+.024*sin(t*2.39);
			vec3 pin=pivot+vec3(0.,.078,-.124);
			vec3 lock=VERTEX-pin;
			mat2 nod=turn2(soft*tail*drag);
			mat2 wave=turn2(soft*tail*swing);
			lock.yz=nod*lock.yz;
			lock.xy=wave*lock.xy;
			NORMAL.yz=nod*NORMAL.yz;
			NORMAL.xy=wave*NORMAL.xy;
			VERTEX=pin+lock;
		}
		mat2 glance=turn2(turn*head);
		mat2 incline=turn2(tilt*head);
		mat2 roll=turn2((.024*sin(t*.86)+.018*focus.w)*head);
		vec3 offset=VERTEX-pivot;
		offset.xy=roll*offset.xy;
		offset.yz=incline*offset.yz;
		offset.xz=glance*offset.xz;
		VERTEX=offset+pivot;
		NORMAL.xy=roll*NORMAL.xy;
		NORMAL.yz=incline*NORMAL.yz;
		NORMAL.xz=glance*NORMAL.xz;
	}
	if ((joint.x==23. || joint.x==8. || joint.x==16.) && load.x>.5) {
		float grip=joint.x==23.?1.:(joint.x==8.?hands.x:hands.y);
		bool swinging=pace>.001 && (joint.x==8.?act.y<.5:act.z<.5);
		bool clapping=grip>7.99;
		if (clapping) grip-=8.;
		bool playing=grip>5.99;
		if (playing) grip-=6.;
		bool ball_grip=grip>3.99;
		if (ball_grip) grip-=4.;
		bool paint_grip=grip>1.99;
		if (paint_grip) grip-=2.;
		if (abs(grip)>.01) {
			vec3 knuckle=textureLod(skin,vec2(1.5*span.x,info),0.).xyz;
			float mirror=joint.x==8.?-1.:1.;
			float size=clamp(knuckle.y/.78,.68,1.18);
			float d=max(0.,knuckle.y-VERTEX.y);
			float across=(VERTEX.z-knuckle.z)/size;
			float relaxed=.24+.175*smoothstep(-.012,.025,-across);
			if (swinging && grip>0. && grip<.8) {
				// Bring free fingertips together without altering prop grips.
				float fold=smoothstep(.011,.075,d/size)*pace;
				VERTEX.z-=fold*(VERTEX.z-knuckle.z)*.242;
				grip*=1.-.172*smoothstep(-.009,.033,across);
			}
			if (clapping) {
				VERTEX.x-=mirror*relaxed*d*grip;
			} else if (playing && joint.x==8.) {
				fret_hand(VERTEX,NORMAL,UV,knuckle,slot);
			} else if (ball_grip) {
				// Wrap the knuckle-to-tip distance along a sphere. The outer
				// fingers follow shorter arcs than the middle pair. Raise the
				// palm while gathering the ball from the ground.
				float ball=.043/max(.1,length(MODEL_MATRIX[0].xyz));
				float ground=smoothstep(.193,.396,-stairs.x);
				vec3 centre=knuckle+ball*vec3(1.21-.21*ground,-.72*ground,0.);
				float side=smoothstep(.005,.04,abs(VERTEX.z-knuckle.z));
				float bend=d*(.49+.757*grip-.222*ground)/(ball*(1.16-.156*side)*size);
				vec3 delta=VERTEX-centre;
				delta.x-=relaxed*d*.87;
				delta.y+=d;
				float reach=max(length(delta.xy),.0001);
				float skin_radius=sqrt(max(0.,1.074*ball*ball-delta.z*delta.z));
				float radius=skin_radius+.36*ball*smoothstep(.22,1.29,-delta.x/ball);
				delta.xy=turn2(-bend)*delta.xy*max(1.,radius/reach);
				float take=smoothstep(.052,.453,grip);
				VERTEX=mix(VERTEX,centre+delta,take);
				NORMAL.xy=turn2(-bend*take)*NORMAL.xy;
			} else if (grip<=-1.) {
				// Waving: fan the fingers slightly and open the palm.
				float open=clamp(-1.-grip,0.,1.);
				VERTEX.x-=open*mirror*d*relaxed*.94;
				VERTEX.z+=open*across*d*2.;
			} else {
				// Pointing leaves the index finger extended. For a grip the
				// knuckle-to-tip distance becomes arc length around the handle.
				if (grip<0.) grip=-grip*(1.-smoothstep(.014,.028,across));
				float r=.023*size/max(.001,grip);
				float bend=min(3.64,d/r);
				if (d>0. && bend>.002) {
					float x=mirror*VERTEX.x-knuckle.x-relaxed*d*grip;
					vec2 curve=turn2(-bend)*vec2(x-r,0.);
					VERTEX.xy=vec2(mirror*(knuckle.x+r+curve.x),knuckle.y+curve.y);
					NORMAL.xy=turn2(-bend*mirror)*NORMAL.xy;
				}
				if (playing) pick_hand(VERTEX,rest,UV,knuckle,slot);
				if (paint_grip) {
					// Bring the thumb opposite the index pad, with a second
					// point of support on the middle finger. Both UV islands
					// of each fingertip have to follow the same displacement.
					vec4 pin=texelFetch(resident_state,ivec2(22,slot),0);
					vec3 shaft=normalize(vec3(0.,-.47,1.));
					vec3 tangent=vec3(0.,shaft.z,-shaft.y);
					vec3 local=(rest-knuckle)/pin.w;
					bool thumb=(UV.x>.598 && UV.y<.549) || (UV.x>.721 && UV.y<.688);
					int pad=thumb?0:(local.z>.013?1:2);
					float contact=pad==0?smoothstep(-.011,.014,-local.y):
						(pad==1?smoothstep(.012,.048,-local.y):
						step(-.01,local.z)*smoothstep(.014,.056,-local.y));
					vec3 delta=texelFetch(resident_state,ivec2(23+pad,slot),0).xyz;
					vec3 radial=(VERTEX-knuckle)/pin.w-pin.xyz;
					radial+=contact*(vec3(delta.x,0.,0.)+tangent*delta.y+shaft*delta.z);
					vec3 outside=radial-shaft*dot(shaft,radial);
					float radius=max(.00001,length(outside));
					radial+=outside*max(0.,.0058/radius-1.);
					// The index wraps over the top, the middle finger supports
					// the shaft. Rotate the pads without changing clearance.
					float wrap=contact*(pad==1?.91:(pad==2?.49:.13));
					float co=cos(wrap),si=sin(wrap);
					radial+=cross(shaft,radial)*si+(radial-shaft*dot(shaft,radial))*(co-1.);
					NORMAL+=cross(shaft,NORMAL)*si+(NORMAL-shaft*dot(shaft,NORMAL))*(co-1.);
					VERTEX=knuckle+(pin.xyz+radial)*pin.w;
				}
			}
		}
	}
	if (joint.x==24.) {
		float open=fract(INSTANCE_CUSTOM.y);
		float edge=smoothstep(.03,.095,length(VERTEX.xz))*step(.514,VERTEX.y);
		VERTEX.y-=length(VERTEX.xz)*.68*(1.-open)*edge;
		VERTEX.xz*=1.-edge*(1.-open)*.909;
	}
	vec4 rows=vec4(walk,stand,pace,alternate);
	mat4 m=bone_at(joint.x,rows,act)*load.x;
	if (load.y>.003) m+=bone_at(joint.y,rows,act)*load.y;
	if (load.z>.003) m+=bone_at(joint.z,rows,act)*load.z;
	if (load.w>.003) m+=bone_at(joint.w,rows,act)*load.w;
	VERTEX=(vec4(VERTEX,1.)*m).xyz;
	NORMAL=normalize((vec4(NORMAL,0.)*m).xyz);
	if (hands.w<-.5) {
		// Inertia in a vehicle. The lap belt holds the pelvis. The
		// driver's wrists stay on the rim while the head moves furthest.
		vec3 kick=texelFetch(resident_state,ivec2(3,slot),0).xyz;
		float chest=dot(vec4(equal(joint,vec4(2.))),load);
		float arms=dot(vec4(equal(joint,vec4(6.)))+vec4(equal(joint,vec4(14.))),load);
		float travel=clamp(head+chest*.23+arms*.12,0.,1.);
		VERTEX+=kick*travel;
	}
	if (hands.y>7.99 && (joint.x==8. || joint.x==16.)) {
		// As the palms meet, compress the pads against their shared midline.
		float side=joint.x==8.?1.:-1.;
		float depth=max(0.,.005-side*VERTEX.x);
		float touch=depth-.005*depth*inversesqrt(depth*depth+.000025);
		VERTEX.x+=side*touch*smoothstep(.55,.88,load.x);
	}
	if (hands.w>1.5 && (joint.x==8. || joint.x==16.)) {
		// Fingers compress softly at the plane between two palms. Only the
		// hand holding a partner can touch it; the opposite one gestures.
		vec4 plane=texelFetch(resident_state,ivec2(21,slot),0);
		float side=joint.x==8.?1.:-1.;
		float load_hand=max(0.,plane.w*side)*smoothstep(.51,.91,load.x);
		float depth=max(0.,.011+side*(dot(plane.xy,VERTEX.xz)+plane.z));
		float touch=depth-.015*depth*inversesqrt(depth*depth+.000225);
		VERTEX.xz-=plane.xy*(touch*load_hand*side);
	}
	if (act.x<0. && rest.y<stairs.w+.33 && (UV2.y==4. || UV2.y==6.)) {
		// A high step pushes the loose fabric away from the raised knee.
		// Carry the fold across the centre line rather than splitting the hem.
		float cut=floor(id/16.);
		bool skirt=cut==6. || cut==7. || cut==9. || cut==18. || cut==19.;
		if ((season==0. && skirt && UV2.y==4.) || (season>0. && UV2.y==6.)) {
			float pressure=mix(stairs.z,stairs.y,smoothstep(-.156,.156,rest.x));
			pressure*=smoothstep(-.068,.064,rest.z)*(1.-smoothstep(.067,.321,rest.y-stairs.w));
			VERTEX+=pressure*vec3(.017*clamp(rest.x*8.,-1.,1.),.048,.052);
		}
	}
	if (torso.z>.1) {
		// Blend the bend through the existing lumbar skin weights. The feet
		// stay planted and the two inverse-solved hands meet their prop.
		vec4 spine=step(vec4(.5),joint)-step(vec4(8.5),joint);
		vec4 arm=step(vec4(12.5),joint)-step(vec4(16.5),joint);
		float upper=dot(load,spine+arm);
		mat2 dip=turn2(-torso.x*upper);
		mat2 sweep=turn2(torso.y*upper);
		VERTEX.y-=torso.z;
		VERTEX.yz=dip*VERTEX.yz;
		VERTEX.xz=sweep*VERTEX.xz;
		NORMAL.yz=dip*NORMAL.yz;
		NORMAL.xz=sweep*NORMAL.xz;
		if (abs(torso.w)>.001) {
			mat2 bank=turn2(upper*torso.w);
			VERTEX.xy=bank*VERTEX.xy;
			NORMAL.xy=bank*NORMAL.xy;
		}
		VERTEX.y+=torso.z;
	}
	if ((act.x>=0. || stairs.w<-.5) && pace<.99 && seated<.5 && act.w<.01 && act.y+act.z<.5 && carrying<.5) {
		float lean=(1.-pace)*smoothstep(.09,1.26,rest.y);
		VERTEX.x+=lean*(.013*sin(TIME*.943+own*37.)+.016*sin(TIME*.39+own*49.));
		VERTEX.z+=lean*.005*sin(TIME*1.52+own*36.);
	}
	// A negative floor tag means each leg already follows its own incline.
	VERTEX.y+=stairs.x+(stairs.w<-.5?0.:slope*VERTEX.z*(1.-smoothstep(.05,.75,rest.y)));
	hem=VERTEX.y;
	if (abs(PROJECTION_MATRIX[3].w)>.001) {
		// Soft sun shadows look for blockers with a few samples over a wide
		// radius. A blocker closer than a forearm is missed by some of them,
		// and the body gets a dotted shadow of itself. Move the caster along
		// the ray instead: the shadow on the ground stays where it is, and
		// the baked occlusion covers the lost contact on the figure.
		vec3 light=normalize(transpose(mat3(MODELVIEW_MATRIX))*vec3(0.,0.,1.));
		VERTEX-=light*min(.78,max(0.,hem-.50*seated)*.92);
	}
	cloth=UV2;
	float row=(id+.5)*dyes;
	tint=textureLod(fabric,vec2((UV2.y+.5)/16.,row),0.).rgb;
	float other=UV2.y<.5||UV2.y>8.5?1.:3.;
	second=textureLod(fabric,vec2((other+.5)/16.,row),0.).rgb;
	plain=CUSTOM2.gba;
	COLOR=vec4(CUSTOM2.r,0.,0.,1.);
}
vec3 bumped(vec3 n,vec3 p,vec2 uv,vec2 xy,float strength) {
	// Cotangent frame from screen derivatives.
	vec3 px=dFdx(p),py=dFdy(p);
	vec2 ux=dFdx(uv),uy=dFdy(uv);
	vec3 a=cross(py,n),b=cross(n,px);
	vec3 t=a*ux.x+b*uy.x;
	vec3 s=a*ux.y+b*uy.y;
	float k=inversesqrt(max(max(dot(t,t),dot(s,s)),1.e-20));
	return normalize(n+(t*xy.x-s*xy.y)*k*strength);
}
