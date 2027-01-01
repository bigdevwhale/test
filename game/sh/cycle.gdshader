shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// CycleParts stores the component in the unused byte of vertex colour.
// The pressure, bell pull and rotating compass share the same state on all
// the moving assemblies, without adding separate draws for the controls.
global uniform float night;
global uniform vec4 surface_state;
global uniform vec4 weather_state;
uniform vec4 controls=vec4(0.); // both brakes, bell, card angle correction, front lamp
uniform vec4 pedalling=vec4(0.); // crank, effort, spring of the striker, distance
instance uniform vec3 joint=vec3(0.);
instance uniform vec3 tip=vec3(0.);
varying vec3 rest;
varying vec3 grain_axis;
varying vec3 paint;
varying flat int material_id;
varying flat vec2 north;
const float SWEEP=.222;
const vec2 ORIGIN=vec2(.326,-.474);
const vec2 BRAKE=vec2(-.081,-.043);

mat2 twist(float a) {
	return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
}

void vertex() {
	int part=int(COLOR.a*255.+.5);
	material_id=part;
	rest=VERTEX;
	grain_axis=NORMAL;
	paint=pow(clamp(COLOR.rgb,vec3(0.),vec3(1.)),vec3(2.2));
	north=vec2(.0,1.);
	if (part==10) {
		// Project the axis of the compass base into world XZ rather than
		// reading the gaze. Looking around does not rotate the card.
		north=twist(controls.z)*normalize(vec2(-MODEL_MATRIX[0].z,MODEL_MATRIX[0].x));
	} else if (part==13) {
		float push=smoothstep(.011,.046,abs(VERTEX.x)-.175);
		VERTEX+=vec3(.017,-.004,-.009)*controls.y*push;
	} else if (part==11) {
		VERTEX.x+=.0012*pedalling.z;
	} else if (part==12 || (part>=14 && part<=16)) {
		float side=sign(VERTEX.x);
		mat2 mirror=mat2(vec2(side,.0),vec2(.0,1.));
		mat2 grip=mirror*twist(SWEEP);
		vec2 local=transpose(grip)*(VERTEX.xz-mirror*ORIGIN);
		rest=vec3(local.x,VERTEX.y-1.091,local.y);
		if (part==12 || part==15) {
			float pressure=controls.x;
			if (part==15) {
				pressure*=smoothstep(.012,.071,-local.y);
				VERTEX.y+=.006*pressure*(1.-smoothstep(.032,.067,-local.y));
			}
			mat2 bend=twist(.299*pressure);
			vec2 moved=BRAKE+bend*(local-BRAKE);
			VERTEX.xz=grip*moved+mirror*ORIGIN;
			NORMAL.xz=grip*bend*transpose(grip)*NORMAL.xz;
		} else if (part==16) {
			float push=smoothstep(.03,.065,-local.x);
			VERTEX+=vec3(.017,-.004,-.009)*controls.y*push;
		}
	} else if (part==21) {
		// The long housing flexes as the brake is pulled. Both ferrules
		// remain seated at the lever and the head tube.
		float wave=1.-smoothstep(-.736,-.611,rest.z);
		VERTEX.y-=wave*.0048*controls.x;
	} else if (part==23) {
		rest.z+=.082*pedalling.x*(rest.y>.315?-1.:1.);
	}
	if(dot(tip,tip)>.0001){
		// Bend a continuous sleeve about the solved elbow. The hip and
		// knee use a longer rest length for the denim weave.
		const float ARC=.31;
		float s=VERTEX.y;
		vec3 lower=tip-joint;
		vec3 a=joint*(1.-ARC);
		vec3 b=joint+lower*ARC;
		float k=clamp((s-1.+ARC)/(2.*ARC),0.,1.);
		vec3 axis=normalize(mix(joint-a,b-joint,k));
		vec3 centre=mix(mix(a,joint,k),mix(joint,b,k),k);
		centre+=joint*min(0.,s-1.+ARC)+lower*max(0.,s-1.-ARC);
		vec3 hinge=normalize(cross(joint,lower));
		mat3 frame=mat3(hinge,axis,cross(hinge,axis));
		vec3 section=vec3(VERTEX.x,0.,VERTEX.z);
		if (part==19) {
			float fold=smoothstep(1.23,1.55,s)*(1.-smoothstep(1.73,1.88,s));
			section*=1.+fold*.024*sin(8.7*s+4.*controls.x+pedalling.y*1.6);
		}
		VERTEX=centre+frame*section;
		NORMAL=normalize(frame*NORMAL);
	}
}

#include "res://game/sh/cycle_dial.gdshaderinc"
#include "res://game/sh/cycle_finishes.gdshaderinc"

void fragment() {
	vec3 colour=paint;
	int part=material_id;
	float metal=clamp(UV.y,0.,.97);
	float rough=clamp(UV.x,.173,.954);
	float spec=.295+.197*metal;
	vec3 shine=vec3(.0);
	float occlusion=1.;
	float sun=1.-.94*night-.15*weather_state.y;
	vec3 reflection=normalize(reflect(-VIEW,NORMAL));
	vec3 outgoing=(INV_VIEW_MATRIX*vec4(reflection,0.)).xyz;
	float sky=smoothstep(-.035,.29,outgoing.y);
	vec3 high=vec3(.667,.803,.949);
	vec3 low=vec3(.367,.253,.163);
	float close=1.-smoothstep(.95,3.8,length(VERTEX));
	float facing=max(.0,dot(NORMAL,VIEW));
	if (part==10) {
		colour=magnetic_card(rest,north,shine);
		rough=.252;
		spec=.317;
		metal=.076;
		shine+=vec3(.058,.075,.090)*sky*sun;
	} else if (part==9) {
		shine=vec3(1.,.823,.485)*controls.w*1.85;
	} else if (part==11) {
		float r=length(rest.xz-vec2(-.175,-.501));
		float groove=sin(r*2451.)*(1.-smoothstep(.00041,.00185,fwidth(r)));
		rough+=.047*groove;
		colour*=1.+.083*groove;
	} else if (part==7) {
		shine=paint*(.24+.17*night);
		spec=.406;
	} else if (part>=14 && part<=20 || part==27) {
		textile(part,rest,grain_axis,colour,rough,occlusion);
		colour*=.921+.079*facing;
		spec=part==17?.295:.151;
	} else {
		hardware(part,rest,grain_axis,colour,rough,occlusion);
	}
	if (part<14 || (part>20 && part<27)) {
		// Exterior enamel, satin steel, raw brass and the clipped edges of
		// black anodised parts pick up the sky on the upward-facing side.
		float fresnel=pow(1.-facing,3.);
		float reflectivity=metal*(.042+.158*(1.-rough))+.031*fresnel;
		shine+=mix(low,high,sky)*reflectivity*mix(vec3(1.),colour,.63)*sun;
		if (surface_state.x>.01 && close>.0) {
			vec3 detector=rest;
			float water=surface_state.x*close;
			float bead=bead_cover(detector,grain_axis)*water;
			rough=mix(rough,.179,(.126+.71*bead)*water);
			shine+=high*bead*(.071+.164*sky)*sun;
			colour*=1.-water*(.073+.115*bead);
		}
	}
	float cloth=part>=14 && part<=20 || part==27 ? 1.:.0;
	ALBEDO=colour;
	METALLIC=metal;
	ROUGHNESS=clamp(rough,.155,.96);
	SPECULAR=spec;
	EMISSION=shine+colour*(.074+.075*cloth)*max(0.,sun);
	RADIANCE=vec4(vec3(.0),.15+.68*cloth);
	AO=occlusion;
	AO_LIGHT_AFFECT=.38;
}
