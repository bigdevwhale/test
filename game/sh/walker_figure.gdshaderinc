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
varying flat vec4 skin_motion; // cheek, raised brow, knitted brow, narrowed lids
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
#include "res://game/sh/walker_portrait.gdshaderinc"
#include "res://game/sh/walker_expression.gdshaderinc"
#include "res://game/sh/walker_build.gdshaderinc"
#include "res://game/sh/walker_groom.gdshaderinc"

mat2 turn2(float a) {
	return mat2(vec2(cos(a),-sin(a)),vec2(sin(a),cos(a)));
}

#include "res://game/sh/walker_drape.gdshaderinc"
#include "res://game/sh/walker_tailoring.gdshaderinc"

// Both sides of the thumb have their own UV island. On winter gloves
// the opposing pad can be identified by its position across the palm.
bool thumb_pad(vec2 atlas,vec3 local,float mirror) {
	if (atlas.y<=.0) return local.x+local.z+.26*local.y>.056;
	return mirror<.0?
		((atlas.x<.118 && atlas.y>.907 && atlas.y<.973) ||
		(atlas.x>.765 && atlas.x<.831 && atlas.y>.611 && atlas.y<.683)):
		((atlas.x>.598 && atlas.y<.549) || (atlas.x>.721 && atlas.y<.688));
}

// Curl the four fingers at their three joints. The little finger flexes
// more than the index. The thumb has a separate path beside the palm.
void free_fingers(inout vec3 p,inout vec3 n,vec2 atlas,vec3 knuckle,float mirror,float curl,float offer) {
	float scale=abs(knuckle.x)/.24;
	vec3 local=(vec3(mirror*p.x,p.yz)-knuckle)/scale;
	float dist=-local.y;
	if (thumb_pad(atlas,local,mirror)) {
		float opposition=smoothstep(-.011,.023,dist);
		local.x+=opposition*(.004*curl+.004*offer);
		local.z+=opposition*(.007*offer-.029*curl);
		local.y+=opposition*(.006*offer-.013*curl);
	} else if (dist>.0) {
		float outer=1.-smoothstep(-.047,.031,local.z);
		float short_digit=1.-smoothstep(-.044,-.021,local.z);
		float first=.036-.009*short_digit;
		float last=.061-.015*short_digit;
		float fold=curl*(.78+.37*outer);
		float a=.72*fold*smoothstep(.0,.022,dist);
		float b=1.30*fold*smoothstep(first-.013,first+.013,dist);
		float c=.82*fold*smoothstep(last-.011,last+.011,dist);
		// Place the centres inside each phalanx. Bending about the back
		// surface of the hand would squash the fingertip into the joint.
		vec2 tip=vec2(.021+.004*outer,-last);
		vec2 middle=vec2(.017,-first);
		vec2 base=vec2(.014,.0);
		local.xy=tip+turn2(-c)*(local.xy-tip);
		local.xy=middle+turn2(-b)*(local.xy-middle);
		local.xy=base+turn2(-a)*(local.xy-base);
		n.xy=turn2(-(a+b+c)*mirror)*n.xy;
		// Keep a relaxed hand narrow. The outer fingertips ease towards
		// the middle finger as it flexes. Widen them when offering a palm.
		float close=smoothstep(.011,.091,dist);
		local.z+=close*(.16*offer-.379*curl-.037)*(local.z-.004);
	}
	p=knuckle+local*scale;
	p.x*=mirror;
}

void vertex() {
	float id=floor(INSTANCE_CUSTOM.y);
	float seated=step(4096.,id);
	float cloth_seat=seated;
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
	vec4 balance=vec4(0.);
	bool extended=slot>0 && textureSize(resident_state,0).x>=50;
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
		// People in vehicles have a separate, four-column pose texture.
		if (extended) balance=texelFetch(resident_state,ivec2(49,slot),0);
		own=hands.z;
		idle=state.x;
		float block_end=posture_rows.x+posture_rows.y+posture_rows.z+4.;
		float total=block_end+posture_rows.w+step(.5,posture_rows.w);
		bool lowering=state.z>=0.;
		if (lowering) cloth_seat=smoothstep(.04,.944,state.z);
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
	float cloth_shade=CUSTOM2.r;
	garment=vec4(rest,id);
#ifdef FOLK_HAIR
	// Hair can be weighted to the shoulders as well as the head. All of
	// it needs the same undeformed comb coordinates, including the ends.
	int cast_index=clamp(int(id/16.),0,27);
	vec3 anchor=textureLod(skin,vec2(.5*span.x,info),0.).xyz+vec3(.0,profiles[cast_index*PROFILE_STRIDE].xy);
	garment.xyz=rest-anchor-vec3(.0,.016,-.095);
	vec3 comb=comb_axis(garment.xyz,UV2.x,float(cast_index));
	if(UV2.x==12. && (cast_index==6 || cast_index==18))
		hair_over_coat(VERTEX,NORMAL,joint,load,head,rest-anchor,cast_index,season);
#endif
	eye_chart=UV;
	// Shoe surfaces can reuse the eye coordinates for their cut index.
	if (UV2.y==5.) eye_chart.x=shoe_fit(VERTEX,NORMAL,id,season);
	if (season>.0 && UV2.y==8. && rest.y<.56) {
		// Compress the stocking underneath a tall leather shaft. Its
		// knee weights otherwise bring the calf through the turned rim.
		float kind=floor(id/16.);
		if (kind==6. || kind==18.) {
			float rim=(season==2.?.493:.456)*(kind==18.?1.0293:1.);
			VERTEX.xz-=NORMAL.xz*(.0116*(1.-smoothstep(rim-.036,rim+.048,rest.y)));
		}
	}
	bool sling=UV2.y==7. && UV2.x==-1. && rest.x>.0 && crossbody_bag(floor(id/16.),season);
	if (sling || (UV2.y==8. && UV2.x<.0 && season>.0 && id>=368. && rest.z<.0)) {
		float neck=textureLod(skin,vec2(.5*span.x,info),0.).y;
		strap_fit(VERTEX,neck/(id>=384.?.869:.883),floor(id/16.),season);
	}
	if (UV2.y==11. && season>.0) {
		// The shaft of a boot sits inside the collar of its shoe. At the same
		// radius the two leathers cut through each other in ragged teeth.
		float stature=textureLod(skin,vec2(.5*span.x,info),0.).y/.883;
		vec2 shin=vec2(sign(rest.x)*.056,-.010)*stature;
		float y=rest.y/stature;
		VERTEX.xz+=(rest.xz-shin)*(.035*smoothstep(.085,.115,y)*(1.-smoothstep(.17,.21,y))-.12*(1.-smoothstep(.050,.078,y)));
		if (y>.205) {
			// Leather does not follow the thigh. Hold the rim on the shin, or
			// a bent knee tears the edge into steps.
			joint=vec4(rest.x>.0?10.:18.,.0,.0,.0);
			load=vec4(1.,.0,.0,.0);
		}
	}
	if (UV2.y==8. && season>.0) {
		// Leggings end inside the tall boots, also when the knee bends.
		int wearer=int(id/16.);
		if (wearer==6 || wearer==18) {
			float stature=textureLod(skin,vec2(.5*span.x,info),0.).y/.883;
			float y=rest.y/stature;
			VERTEX.xz-=(rest.xz-vec2(sign(rest.x)*.060,-.010)*stature)*.13*(1.-smoothstep(.258,.292,y));
		}
	}
	bool drawstring=UV2.y==8. && CUSTOM2.g>.794 && CUSTOM2.g<.803;
	bool layered=UV2.y==14. && UV2.x>=.0; // (-1,14) is a hair clip in PED4.
	bool cargo=layered && (UV2.x==16. || UV2.x==17.);
	bool wrist=layered && UV2.x==18.;
	bool belt=layered && UV2.x>=19.;
	if (wrist) {
		float stature=1.1+CUSTOM2.b;
		float inside=smoothstep(-.003,.022,rest.y/stature-cuff_height(id));
		VERTEX.xz-=(UV-.875)*stature*(.493*inside);
	}
	if (UV2.y==2. || UV2.y==4. || UV2.y==6. || (layered && !wrist) || drawstring) {
		// Choose the sleeve by its attachment, including the turned edge.
		// A spatial threshold alone would also catch the sides of a long coat.
		vec4 arms=step(vec4(6.),joint)-step(vec4(9.),joint)+step(vec4(14.),joint)-step(vec4(17.),joint);
		vec4 cloth_data=CUSTOM2;
		if (UV2.x< -1.5) {
			// The distant mesh keeps colour in the height channel. Recover
			// stature from its neck pivot (the same row used by the head).
			float neck=textureLod(skin,vec2(.5*span.x,info),0.).y;
			cloth_data.b=neck/(id>=384.?.869:.883)-1.1;
		}
		vec2 panel=layered?vec2(.0,(cargo || belt)?4.:2.):UV2;
		eye_chart=drape(VERTEX,NORMAL,cloth_shade,panel,cloth_data,vec4(id,season,phase,pace),
			vec4(idle,cloth_seat,act.yz),dot(arms,load));
		if (layered && (UV2.x==14. || UV2.x==15.)) {
			// A free end lags as the wearer moves. The metal aglet and
			// its braid share the same distance from the eyelet.
			float cord=cloth_data.g;
			float t=6.283185*phase-.71*cord+.37*sign(rest.x);
			VERTEX.x+=cord*cord*(.008*sin(t)*pace+.0017*sin(idle*6.28+.67*id));
			VERTEX.z+=.0053*cord*cord*(.62+.58*sin(2.*t))*pace;
		}
	}
	if (head<.99 && rest.y>.38 && joint.x<21.) {
		float collar=textureLod(skin,vec2(.5*span.x,info),0.).y;
		build_frame(VERTEX,NORMAL,rest,joint,load,id,collar,cloth_seat);
	}
	if (carrying>.5) joint+=vec4(7.)*vec4(greaterThanEqual(joint,vec4(14.)))*vec4(lessThanEqual(joint,vec4(16.)));
	articulation=0.;
	shut=0.;
	skin_motion=vec4(0.);
	if (head>.01) {
		if (slot>0) focus=texelFetch(resident_state,ivec2(1,slot),0);
		vec4 expression=vec4(0.);
		if (extended) expression=texelFetch(resident_state,ivec2(48,slot),0);
		vec4 fixation=vec4(0.);
		vec4 brows=vec4(0.);
		vec4 cheek=vec4(.71*focus.w,.0,.0,.0);
		if (extended && textureSize(resident_state,0).x>=53) {
			fixation=texelFetch(resident_state,ivec2(50,slot),0);
			if (fixation.z>.5) {
				brows=texelFetch(resident_state,ivec2(51,slot),0);
				cheek=texelFetch(resident_state,ivec2(52,slot),0);
				focus.w*=1.-smoothstep(.26,.64,brows.z);
			}
		}
		skin_motion=vec4(cheek.x,brows.x+.44*expression.y,brows.z,brows.w);
		vec3 pivot=textureLod(skin,vec2(.5*span.x,info),0.).xyz;
		// The high brushed cut on figure 16 flares out by about a
		// centimetre above the ears. Bring the two temple locks back in.
		if (UV2.y==1. && floor(id/16.)==16. && season<2.) {
			float side=sign(rest.x);
			vec3 delta=rest-pivot-vec3(.081*side,.088,.035);
			portrait_shape(VERTEX,NORMAL,delta,vec3(.041,.045,.089),
				vec3(-.0056*side,-.0027,.0));
		}
		if(UV2.y==1. && UV2.x>=7.) {
			int member=clamp(int(id/16.),0,27);
			vec3 roots=rest-pivot-vec3(.0,profiles[member*PROFILE_STRIDE].xy);
			bool fringe=CUSTOM2.g>.98 && CUSTOM2.a>.5 && CUSTOM2.a<.8;
			bool tail_lock=CUSTOM2.g>.98 && CUSTOM2.a>.913 && CUSTOM2.a<.954;
#ifdef FOLK_HAIR
			// Separate cards, locks and flyaways meet at slightly different
			// angles. Lean their normals towards one rounded head, or every
			// layer of the cut catches the light as a patch of its own.
			if(!(UV2.x==13. && tail_strip(UV,CUSTOM2.g>.98,tail_lock))) {
				vec3 dome=normalize(vec3(roots.x*1.15,max(roots.y-.018,-.03)*.95,roots.z+.090));
				NORMAL=normalize(mix(NORMAL,dome,.64*smoothstep(-.17,-.02,roots.y)));
			}
#endif
			comb_hair(VERTEX,NORMAL,roots,member,season,UV2.x,fringe,UV,CUSTOM2.g>.98,id,tail_lock);
		}
		sculpt_portrait(VERTEX,NORMAL,pivot,id,head);
		if (UV2.y<.5) {
			// Under a bob the ear lies flat. Standing free, its rim came
			// through the hair as a stray patch of skin.
			int member=clamp(int(id/16.),0,27);
			if (member==7 || member==8 || member==9 || member==10 || member==19 || member==21 || member==27) {
				vec3 ear=rest-pivot-vec3(.0,profiles[member*PROFILE_STRIDE].xy);
				float flap=1.-smoothstep(.55,1.15,length((ear.yz-vec2(-.022,-.094))/vec2(.047,.036)));
				float reach=max(.0,abs(ear.x)-.062);
				VERTEX.x-=sign(ear.x)*.82*flap*reach;
			}
		}
		float t=TIME+own*47.3;
		// Irregular spacing, fast close, a short hold and a slower release.
		// The phase of the lids is common to the lash strip and the skin.
		float period=3.12+2.03*own;
		float span_id=floor(t/period);
		float mark=.5+.24*sin(2.237*span_id+17.*own);
		float age=t-(span_id+mark)*period;
		if (sin(span_id*4.178+11.*own)>.923 && age>.217) age-=.289;
		shut=smoothstep(-.064,-.003,age)*(1.-smoothstep(.023,.144,age));
		if (fixation.z>.5) shut=clamp(fixation.z-1.,0.,1.);
		// A negative value carries the two channels from the recording.
		// Only unvoiced background conversations use a procedural rhythm.
		float width=0.;
		if (focus.z<0.) {
			width=(floor(-focus.z*.5)-128.)/127.;
			articulation=mod(-focus.z,2.);
			articulation*=1.-.68*cheek.w;
			articulation=mix(articulation,.156,cheek.z*.81);
			width+=.29*cheek.z;
			focus.z=articulation;
		} else {
			float rhythm=TIME*(20.8+5.9*own)+own*7.+1.78*sin(t*6.246);
			articulation=focus.z*(.08+.91*pow(.5+.5*sin(rhythm),.73))*(.84+.16*sin(9.*t));
		}
		float attention=max(mod(hands.w,2.),smoothstep(.04,.31,length(focus.xy)));
		float wander=(.131*sin(t*.71)+.119*sin(t*.37+1.6))*(1.-.94*attention);
		float turn=clamp(wander+.836*focus.x,-1.03,1.03);
		float tilt=clamp(.895*focus.y+.024*sin(t*.92)+.014*sin(t*2.35)*focus.z,-.584,.451);
		float elevation=clamp(.15*focus.y+expression.w+fixation.y,-.178,.14);
		if (UV2.y==9.) {
			float side=sign(VERTEX.x);
			// Hold a fixation between saccades. A conversation narrows the
			// search to the listener's eyes and mouth.
			float tick=t*(.73+.26*own)+.131*sin(2.41*t);
			float choice=floor(tick)+smoothstep(.90,.998,fract(tick));
			float wide=fixation.z>.5?0.:1.-.79*attention;
			float horizontal=clamp(.16*focus.x+expression.z+fixation.x-side*fixation.w+.093*wide*sin(2.72*choice+19.*own),-.29,.29);
			float vertical=elevation+.051*wide*cos(1.86*choice+.4);
			vec2 glance=vec2(3.26,-.445*side)*horizontal;
			glance+=vec2(-.435*side,-3.335)*vertical;
			UV-=glance*.0109;
			// A smooth optical axis for the cornea. Apply the same bone
			// and head rotations to it as to the rest of the face.
			NORMAL=vec3(0.,0.,1.);
		}
		// The packed face is rotated in the skin layer: x runs from the
		// hairline to the chin. Lash UVs stay on the upper lid as it closes.
		vec2 face_uv=UV;
		bool rim=UV2.y<.5 && UV.x>1.5 && UV.y>=1.;
		if (rim) face_uv=vec2(fract(UV.y),.49962+(floor(UV.y)-1.)/8192.);
		// The incisal reference belongs to the sculpted head. Both the
		// inner mouth wall and the incisors already moved with the face.
		float upper_jaw=VERTEX.y;
		if (UV2.y<.5 && UV.x>1.5) skin_motion=vec4(width,cheek.z,focus.w,cheek.w);
		if ((UV2.y<.5 || UV2.y==12.) && UV2.x>=0. && face_uv.x<.535) {
			int member_expr=clamp(int(id/16.),0,27);
			play_expression(VERTEX,NORMAL,face_uv,own,expression,brows,cheek,shut,elevation,
				vec2(articulation,width),focus.w,rest.y-pivot.y-profiles[member_expr*PROFILE_STRIDE].x,member_expr>22?.76:1.);
		}
		if (rim) UV.x+=4.*(VERTEX.y-upper_jaw);
#ifdef FOLK_HAIR
		float drift=CUSTOM2.g>.98 ? (CUSTOM2.b*2.-1.)*smoothstep(.21,.89,UV.y) : .0;
		if(UV2.x==13. && front_tail(cast_index,season) && tail_strip(UV,CUSTOM2.g>.98,CUSTOM2.g>.98 && CUSTOM2.a>.913 && CUSTOM2.a<.954))
			drape_tail(VERTEX,NORMAL,comb,joint,load,head,anchor,rest-anchor,cast_index,phase,pace,t);
		else
			swing_hair(VERTEX,NORMAL,comb,anchor,rest-anchor,UV2.x,season,phase,pace,act.w,turn,t,drift);
#endif
		mat2 glance=turn2(turn*head);
		mat2 incline=turn2(tilt*head);
		mat2 roll=turn2((.021*sin(t*.86)+.016*focus.w+expression.x)*head);
		vec3 offset=VERTEX-pivot;
		offset.xy=roll*offset.xy;
		offset.yz=incline*offset.yz;
		offset.xz=glance*offset.xz;
		VERTEX=offset+pivot;
		NORMAL.xy=roll*NORMAL.xy;
		NORMAL.yz=incline*NORMAL.yz;
		NORMAL.xz=glance*NORMAL.xz;
#ifdef FOLK_HAIR
		comb.xy=roll*comb.xy;
		comb.yz=incline*comb.yz;
		comb.xz=glance*comb.xz;
#endif
	}
	if ((joint.x==23. || joint.x==8. || joint.x==16.) && load.x>.5) {
		float grip=joint.x==23.?1.:(joint.x==8.?hands.x:hands.y);
		float present=joint.x==8.?balance.z:balance.w;
		if (slot==0 && joint.x!=23.) {
			present=-1.;
			grip=seated>.5?.085+.02*own:.44+.11*own+pace*(.15+.04*sin(6.283185*phase+.69));
		}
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
			if (present==.0 && swinging && grip>0. && grip<.8) {
				// Bring free fingertips together without altering prop grips.
				float fold=smoothstep(.011,.075,d/size)*pace;
				VERTEX.z-=fold*(VERTEX.z-knuckle.z)*.242;
				grip*=1.-.172*smoothstep(-.009,.033,across);
			}
			if (present!=.0) {
				free_fingers(VERTEX,NORMAL,UV,knuckle,mirror,grip,max(.0,present));
			} else if (clapping) {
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
				vec3 palm=(vec3(mirror*VERTEX.x,VERTEX.yz)-knuckle)/size;
				if (thumb_pad(UV,palm,mirror)) {
					// The thumb holds the opposite side of the handle.
					// Following the other fingers around it would fold the
					// extended pad backwards across the top of the fist.
					float strength=smoothstep(-.011,.024,-palm.y)*grip;
					VERTEX.z-=size*strength*.033;
					VERTEX.x-=size*strength*mirror*.01;
				} else if (d>0. && bend>.002) {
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
	if (pace>.002 && seated<.5 && act.w<.01 && rest.y<1.064 && rest.y>.074) {
		bool lower=UV2.y==4. || cargo;
		bool skirt=lower && season==.0 && summer_skirt(floor(id/16.));
		bool tape=UV2.y==8. && UV2.x<-.5 && (abs(CUSTOM2.g*255.-12.)<.5 ||
			(abs(rest.x)<.018 && rest.z>.04));
		bool jacket=season>.0 && (UV2.y==6. || UV2.y==3. || tape);
		if (skirt || jacket) {
			float h=textureLod(skin,vec2(.5*span.x,info),0.).y/(id>=384.?.869:.883);
			loose_hem(VERTEX,NORMAL,rest,rows,act,h,phase,skirt);
		} else if (lower && UV2.x>=-.5) {
			trouser_knee(VERTEX,NORMAL,eye_chart,rest,m,1.1+CUSTOM2.b,pace);
		}
	}
	if (cloth_seat>.001 && season==.0 && UV2.y==4. && summer_skirt(floor(id/16.))) {
		float stature=UV2.x< -1.5?textureLod(skin,vec2(.5*span.x,info),0.).y/.884:1.1+CUSTOM2.b;
		seated_skirt(VERTEX,NORMAL,rest,floor(id/16.),stature,cloth_seat);
	}
	if (cloth_seat>.57 && id<384.) {
		bool skirt=UV2.y==4. && season==.0 && summer_skirt(floor(id/16.));
		bool fabric_above_knee=rest.y>.567 && (UV2.y==2. || UV2.y==3. || UV2.y==4. ||
			UV2.y==7. || UV2.y==8. || cargo);
		if (skirt || UV2.y==6. || fabric_above_knee)
			bench_contact(VERTEX,NORMAL,cloth_seat,length(MODEL_MATRIX[1].xyz));
		if (season>.0 && UV2.y==6. && (joint.x<6. || joint.x==9. || joint.x==17.))
			lap_padding(VERTEX,NORMAL,cloth_seat,season,floor(id/16.));
	}
#ifdef FOLK_HAIR
	hair_direction=normalize(mat3(MODELVIEW_MATRIX)*(vec4(comb,0.)*m).xyz);
#endif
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
	if (act.x<0. && rest.y<stairs.w+.33 && (UV2.y==4. || UV2.y==6. || UV2.y==8.)) {
		// A high step pushes the loose fabric away from the raised knee.
		// Carry the fold across the centre line rather than splitting the hem.
		float cut=floor(id/16.);
		bool skirt=cut==6. || cut==7. || cut==9. || cut==18. || cut==19.;
		// The close zip has an explicit tape tag. The original middle
		// meshes carry a narrow untextured strip down the coat centre.
		bool tape=UV2.y==8. && UV2.x<-.5 && (abs(CUSTOM2.g*255.-12.)<.5 ||
			(abs(rest.x)<.018 && rest.z>.04));
		if ((season==0. && skirt && UV2.y==4.) || (season>0. && (UV2.y==6. || tape))) {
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
		if (cloth_seat>.7) {
			// A resting wrist is supported by the lap. Let the elbow take
			// the breathing motion while the palms stay on the knees.
			float contact=smoothstep(.7,.961,cloth_seat)*smoothstep(.061,.227,VERTEX.z);
			contact*=1.-smoothstep(.625,.749,VERTEX.y);
			vec4 forearm=step(vec4(6.5),joint)-step(vec4(8.5),joint)
				+step(vec4(14.5),joint)-step(vec4(16.5),joint);
			upper*=1.-.94*contact*dot(load,forearm);
		}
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
		// Carry the weight shift into the legs above the ankles. The
		// breath travels through the clavicles, sleeves, head and hair.
		VERTEX.x+=balance.x*smoothstep(.226,max(.24,torso.z),rest.y);
		VERTEX.y+=upper*balance.y;
		VERTEX.z+=upper*balance.y*.72*smoothstep(-.035,.13,rest.z);
	}
	if (torso.z<=.1 && (act.x>=0. || stairs.w<-.5) && pace<.99 && seated<.5 && act.w<.01 && act.y+act.z<.5 && carrying<.5) {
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
		VERTEX-=light*min(.78,max(0.,hem-.14*seated)*.92);
	}
	cloth=UV2;
	float row=(id+.5)*dyes;
	float cut=(UV2.y==2. || layered)?summer_cut(id,season):.0;
	if (UV2.y==4. || cargo) cut=cargo_cut(id,season)?5.:shirt_dress(id,season)?6.:.0;
	if (layered) {
		bool enabled=cut!=.0;
		if (cut==6.) enabled=belt || SUMMER_CUT[clamp(int(id/16.),0,27)]==4;
		if (belt) enabled=cut==6.;
		if (wrist) enabled=rolled_shirt(id,season);
		if (!enabled) VERTEX=vec3(.0);
	}
	float dye_slot=layered?(cargo?4.:2.):UV2.y;
	if (wrist) {
		// New forearms continue the open wrist edge. Select the same
		// skin layer and the same complexion as the original hands.
		plain=vec3(.0,.0,CUSTOM2.a);
		cloth=vec2(round(CUSTOM2.g*255.),.0);
		dye_slot=.0;
	}
	tint=textureLod(fabric,vec2((dye_slot+.5)/16.,row),0.).rgb;
	float other=dye_slot<.5||dye_slot>8.5?1.:3.;
	second=textureLod(fabric,vec2((other+.5)/16.,row),0.).rgb;
	if (dye_slot==2. || dye_slot==4. || dye_slot==6.) outfit(tint,second,dye_slot,id,season);
	if (cut==5.) tint=cargo_dye(id,tint);
	// Keep the scalp, separate cards, facial hair and lash roots in
	// the same shade. Silver hair retains its original neutral palette.
	if (UV2.y<1.5 || UV2.y==12.) {
		float member=floor(id/16.);
		bool grey=member==4. || member==14. || member==9. || member==21.;
		if (!grey) {
			float shade=fract(.2861*(member+1.)+.48);
			float warmth=fract(.61803*member+.35);
			vec3 hair_dye=mix(vec3(.466,.463,.452),vec3(1.165,1.203,1.249),shade);
			hair_dye*=mix(vec3(.896,1.,1.088),vec3(1.094,.989,.852),warmth);
			if (member==10.) hair_dye=vec3(.56,.44,.34);
			if (member==20.) hair_dye=vec3(.44,.39,.38);
			if (UV2.y==1.) tint*=hair_dye;
			else second*=hair_dye;
		} else if (member==21.) {
			vec3 cool_silver=vec3(.74,.76,.80);
			if (UV2.y==1.) tint*=cool_silver;
			else second*=cool_silver;
		}
	}
	if (UV2.y==7. && floor(id/16.)==14. && rest.y>1.42) {
		tint=mix(tint,vec3(.07,.085,.105),.62);
	}
	if (!wrist) plain=CUSTOM2.gba;
	COLOR=vec4(cloth_shade,cut*.125,0.,1.);
	if (wrist) COLOR.r*=1.-.49*smoothstep(-.008,.016,rest.y/(1.1+CUSTOM2.b)-cuff_height(id));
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
