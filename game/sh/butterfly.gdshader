shader_type spatial;
render_mode cull_disabled, diffuse_burley;

// Shared outline, three distinct local colour patterns. The rim coordinate
// travels with the scallops, even as the wings fold upright over the body.
varying flat float kind;
varying float radius;
varying flat float part;
varying float down;

void vertex() {
	kind=INSTANCE_CUSTOM.y;
	radius=COLOR.g;
	part=COLOR.r;
	down=0.;
	if(part>.56 && part<.95){
		float side=sign(VERTEX.x);
		float hind=step(.73,part);
		float folded=INSTANCE_CUSTOM.w;
		float x=abs(VERTEX.x)-.00155;
		float phase=6.283185*(INSTANCE_CUSTOM.x-.058*radius-.042*hind);
		float stroke=sin(phase)+.087*sin(2.*phase+.83);
		float angle=.121+.161*INSTANCE_CUSTOM.z+.933*stroke*INSTANCE_CUSTOM.z;
		angle=mix(angle,1.296,folded)+.118*folded*hind;
		// The outer third lags the shoulder and cups on the downbeat.
		angle+=.064*radius*(1.-folded)*sin(phase+2.6);
		angle+=.0018*UV.y*(1.-folded);
		if(kind>.34 && kind<.68) {
			x*=1.-.109*radius;
			VERTEX.z*=1.-.076*radius;
		}
		if(kind>.68)VERTEX.z-=.003*radius*(1.-hind)*smoothstep(.0,18.,-UV.y);
		VERTEX.x=side*(.00155+x*cos(angle));
		VERTEX.y+=x*sin(angle);
		NORMAL=vec3(-side*sin(angle),cos(angle),.04*radius);
		down=dot(MODEL_NORMAL_MATRIX*NORMAL,normalize(CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz));
	} else if(part>.29 && part<.38) {
		VERTEX.z+=.0032*(1.-INSTANCE_CUSTOM.w)*max(0.,-.001-VERTEX.y)*200.;
	}
	// Follow the breeze in parterre.gdshader while the feet are planted.
	float roost=(1.-smoothstep(.0,.29,INSTANCE_CUSTOM.z))*smoothstep(.06,.32,INSTANCE_CUSTOM.w);
	if(roost>.001) {
		float offset=dot(MODEL_MATRIX[3].xz,vec2(.53,.23));
		vec2 sway=vec2(.0135,.0067)*sin(offset+TIME*1.5)*roost;
		MODELVIEW_MATRIX[3].xyz+=(VIEW_MATRIX*vec4(sway.x,0.,sway.y,0.)).xyz;
	}
}

float mark(vec2 p,vec2 c,vec2 r,float blur) {
	float d=length((p-c)/r);
	float a=min(.82,blur/min(r.x,r.y));
	return 1.-smoothstep(1.-a,1.+a,d);
}

void fragment() {
	vec3 ink=vec3(.014,.007,.004);
	vec3 cream=vec3(1.,.883,.55);
	vec3 tint=ink;
	if(part<.16){
		float bars=step(.78,fract(UV.y*.37));
		tint=mix(vec3(.062,.035,.017),vec3(.183,.114,.055),bars*.56);
	} else if(part<.28)tint=vec3(.015,.021,.011);
	else if(part>.95)tint=vec3(.412,.203,.041);
	else if(part>.56){
		vec2 p=UV;
		bool front=part<.74;
		float blur=clamp(.37*length(fwidth(UV)),.14,4.);
		float feather=clamp(.47*fwidth(radius),.006,.115);
		float a=atan(p.y+(front?4.4:.6),p.x-1.6);
		float cells=front?(a+.47)*6.54:(a+.031)*5.01;
		float arc=abs(fract(cells+.5)-.5);
		float veins=1.-smoothstep(.013,.037+.021*blur,arc);
		float fine=1.-smoothstep(.51,1.83,blur);
		float scales=fract(52.982*fract(dot(floor(p*4.3),vec2(.06711,.005837))));
		float band=radius+.026*cos(cells*6.283)+.014*cos(1.19*p.x+.47*p.y)+.015*fine*(scales-.5);
		float edge=smoothstep(.807-feather,.834+feather,band);
		float border=smoothstep(.947-feather,.954+feather,radius);
		float dots=(1.-smoothstep(.011,.045+feather*.41,abs(radius-.872)))*(1.-smoothstep(.073,.21+.014*blur,arc));
		if(kind<.34){
			// Amber tortoiseshell, ivory patch on the forewing and a row of blue lunules.
			tint=mix(vec3(.68,.056,.006),vec3(.976,.341,.015),smoothstep(.13,.796,radius));
			tint=mix(tint,ink,edge);
			if(front){
				float costal=mark(p,vec2(13.4,-12.1),vec2(2.8,4.7),blur)
					+mark(p,vec2(20.3,-17.2),vec2(3.43,5.23),blur)
					+mark(p,vec2(29.3,-22.3),vec2(3.54,5.64),blur);
				float spots=mark(p,vec2(16.1,-.93),vec2(3.26,3.98),blur)
					+mark(p,vec2(23.7,-8.6),vec2(2.04,2.38),blur)
					+mark(p,vec2(29.6,-4.58),vec2(1.81,1.92),blur);
				tint=mix(tint,ink,min(1.,costal+spots));
				tint=mix(tint,cream,mark(p,vec2(34.9,-22.4),vec2(2.23,1.58),blur));
				tint=mix(tint,cream,mark(p,vec2(38.1,-19.7),vec2(1.18,1.13),blur));
			} else tint=mix(tint,ink,1.-smoothstep(.24,.489,band));
			tint=mix(tint,vec3(.087,.442,.934),dots);
			tint=mix(tint,cream,.46*border);
		} else if(kind<.68){
			// Blue upper scales and a narrow pale fringe.
			tint=mix(vec3(.103,.133,.617),vec3(.089,.49,.879),smoothstep(.056,.73,radius));
			tint=mix(tint,vec3(.013,.029,.087),smoothstep(.838-feather,.898+feather,band));
			tint=mix(tint,vec3(.94,.94,1.),border*.88);
			if(!front)tint=mix(tint,ink,dots*.83);
			tint=mix(tint,vec3(.64,.523,.35),.721*(1.-smoothstep(-.37,.1,down)));
		} else {
			// A pale yellow sulphur with a charcoal tip.
			tint=mix(vec3(.576,.602,.099),vec3(.959,.818,.22),smoothstep(.08,.57,radius));
			float tips=smoothstep(.85,1.,band+.173*smoothstep(8.,24.,-p.y));
			tint=mix(tint,vec3(.027,.031,.011),tips*(front?1.:.63));
			tint=mix(tint,front?ink:cream,mark(p,front?vec2(21.3,-7.3):vec2(15.,10.4),vec2(1.89,2.37),blur));
			tint=mix(tint,cream,.63*border);
		}
		tint*=1.-.376*veins*smoothstep(.04,.39,radius)*(1.-smoothstep(1.,3.,blur));
		tint*=1.+fine*(.245*(scales-.5)+.058*sin(75.*a+.29*p.x));
		tint*=.512+.488*smoothstep(.01,.38,radius);
		tint=mix(tint,tint*.65+vec3(.058,.034,.014),.619*(1.-smoothstep(-.45,.086,down)));
		BACKLIGHT=tint*.62;
	}
	ALBEDO=tint;
	EMISSION=tint*.099;
	SPECULAR=part<.27?.266:.134;
	ROUGHNESS=.739;
}
