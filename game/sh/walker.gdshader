shader_type spatial;
render_mode cull_disabled;
#include "res://game/sh/walker_figure.gdshaderinc"

void fragment() {
	vec3 n=FRONT_FACING?NORMAL:-NORMAL;
	float slot=cloth.y;
	float ao=COLOR.r;
	vec3 c=tint;
	float dist=length(VERTEX);
	float edge=1.-clamp(dot(n,VIEW),0.,1.);
	ROUGHNESS=.86;
	SPECULAR=.14;
	RADIANCE=vec4(0.,0.,0.,.86);
	bool natural=slot<.5||slot==5.||slot==9.;
	if (cloth.x<-1.5) {
		// The far level has no textures, only averages at the vertices.
		if (natural) c*=pow(plain,vec3(2.2));
		else c=mix(c,second,slot==1.?0.:plain.g)*plain.r*2.;
	} else if (cloth.x>=0.) {
		vec3 uv=vec3(UV,cloth.x);
		if (natural) {
			vec4 t=texture(skins,uv);
			if (slot<.5) {
				// Blood, freckles and beard shadow: more contrast around the mean skin.
				vec3 mean=max(textureLod(skins,vec3(.88,.88,cloth.x),0.).rgb,vec3(.02));
				t.rgb=mean*pow(max(t.rgb,vec3(.001))/mean,vec3(1.08,1.13,1.15));
			}
			c*=t.rgb;
			if (slot<.5) {
				float lum=dot(t.rgb,vec3(.3,.55,.15));
				// Short hairs at the edge of the hairstyle, denser towards it.
				float root=smoothstep(.10,.92,plain.r+(lum-.42)*-1.1*plain.r*(1.-plain.r)*4.);
				float hairy=max(t.a,root*.94);
				if (dist<4.2) {
					// Pores and wrinkles catch the light.
					float px=.0009765625;
					float u=dot(texture(skins,uv+vec3(px,0.,0.)).rgb,vec3(.3,.55,.15))-lum;
					float v=dot(texture(skins,uv+vec3(0.,px,0.)).rgb,vec3(.3,.55,.15))-lum;
					n=bumped(n,VERTEX,UV,vec2(-u,v)*3.4*(1.-smoothstep(2.,4.2,dist))*(1.-hairy),1.);
				}
				float brow=t.a*(1.-smoothstep(.05,.3,plain.r));
				c=mix(c,second*(.30+1.0*lum+.25*brow),hairy*.95);
				ROUGHNESS=.70+.14*hairy-.12*smoothstep(.36,.6,lum)*(1.-hairy);
				SPECULAR=.24*(1.-.6*hairy);
				BACKLIGHT=c*vec3(.15,.048,.027)*(1.-hairy);
			} else if (slot==9.) {
				// An unused corner of every layer holds the mean skin colour.
				vec3 lid=textureLod(skins,vec3(.88,.88,cloth.x),0.).rgb*tint*vec3(.60,.53,.50);
				c=mix(c*.92,lid,step(.5,shut));
				ROUGHNESS=mix(.12,.6,step(.5,shut));
				SPECULAR=.5;
				RADIANCE.a=.3;
				SPECULAR*=ao;
			} else {
				ROUGHNESS=.76;
				SPECULAR=.16;
			}
		} else {
			vec4 t=texture(cloths,uv);
			c=mix(c,second,t.a);
			// Washed cotton and wool, not fresh paint.
			c=mix(c,vec3(dot(c,vec3(.27,.60,.13))),.24)*.93;
			c*=t.r*2.;
			float near=1.-smoothstep(9.,19.,dist);
			vec2 fold=(t.gb-.5)*2.;
			// Creases hold shade, worn ridges are paler.
			c*=1.-.42*smoothstep(.06,.62,length(fold));
			c*=.90+.20*texture(cloths,vec3(UV*.23+.37,cloth.x)).r;
			if (near>.01) n=bumped(n,VERTEX,UV,fold,1.75*near);
			// Threads, only while they are wider than a pixel.
			vec2 weave=UV*vec2(760.,760.);
			float fine=1.-smoothstep(.22,.62,max(fwidth(weave.x),fwidth(weave.y)));
			if (fine>.01) {
				float over=sin(weave.x*6.2832)*sin(weave.y*6.2832);
				float slub=fract(sin(dot(floor(weave),vec2(12.99,78.23)))*43758.5);
				c*=1.+fine*(.10*over+.13*(slub-.5));
			}
			SPECULAR=.05;
			ROUGHNESS=.94;
			// Fuzz lights up softly at the outline.
			c+=c*pow(edge,2.5)*.30;
		}
	} else if (slot==11.) {
		// Leather boots.
		ROUGHNESS=.64;
		SPECULAR=.20;
		RADIANCE.a=.5;
	} else if (slot==10.) {
		METALLIC=.6;
		ROUGHNESS=.3;
		SPECULAR=.44;
		RADIANCE.a=.48;
	}
	ao*=.62+.38*smoothstep(0.,.13,hem);
	NORMAL=n;
	ALBEDO=c*(.45+.55*ao);
	AO=ao;
	AO_LIGHT_AFFECT=.35;
}
