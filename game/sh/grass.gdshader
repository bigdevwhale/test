shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
#include "ground.gdshaderinc"
uniform float span=40.;
uniform float tall=.34;
uniform float hole=0.;
uniform int plant_type=0;
uniform vec3 walker=vec3(0.);
uniform vec4 blanket=vec4(0.);
uniform vec2 meadow_origin;
uniform sampler2D meadow : filter_linear,repeat_disable;
#define TURF_ONLY
#include "terrain_relief.gdshaderinc"
varying vec3 col;
varying float shade;
varying float up;
varying float petal;
float outside_mat(vec2 p){
	if(dot(blanket.zw,blanket.zw)<.1)return 1.;
	vec2 rel=p-blanket.xy;
	float across=abs(dot(rel,vec2(-blanket.w,blanket.z)));
	float along=abs(dot(rel,blanket.zw)-.14);
	return smoothstep(.024,.158,max(across-.616,along-1.071));
}

void vertex(){
	vec3 o=MODEL_MATRIX[3].xyz;
	vec2 cam=MAIN_CAM_INV_VIEW_MATRIX[3].xz;
	vec2 p=o.xz;
	float d=distance(p,cam);
	float dice=INSTANCE_CUSTOM.x;
	float hue=INSTANCE_CUSTOM.y;
	vec2 field=clamp((p-meadow_origin)/88.+.5,.0015,.9985);
	vec4 turf=textureLod(meadow,field*vec2(.66667,1.),0.);
	// Individual tufts retire one by one, so a layer has no visible rim.
	float distance_fade=1.-smoothstep(span*.298,span*.374,d+span*.09*(dice-.5));
	float k=turf.x*distance_fade*outside_mat(p);
	if(hole>.01)k*=smoothstep(hole*.62,hole,d+hole*.3*(dice-.5));
	k*=1.-smoothstep(.061,.712,surface_state.y);
	k*=.732+.566*hue;
	// Leaves of low-growing crops tolerate a mown lawn. Flower heads
	// concentrate into groups and become sparse as autumn approaches.
	if(plant_type==1){
		k*=smoothstep(.315,.486,turf.z*.55+dice*.45);
		k*=1.-smoothstep(.58,.933,season_mix.z+.94*season_mix.w);
	}else if(plant_type==2){
		k*=smoothstep(.386,.512,.4*dice+.43*turf.z+.193*turf.w-.134*turf.g);
		k*=1.-smoothstep(.29,.83,season_mix.z+season_mix.w);
	}else if(plant_type==3){
		k*=smoothstep(.377,.694,.28*dice+.51*turf.z+.31*turf.w-.206*turf.g);
	}
	up=COLOR.r;
	petal=.0;
	shade=turf.w;
	col=vec3(.029,.049,.008);
	if(k<.076){
		VERTEX=vec3(p.x,-216.,p.y);
		NORMAL=vec3(0.,1.,0.);
	}else{
		vec3 v=VERTEX-o;
		float fullness=min(1.,k);
		float lift=plant_type==0?k:mix(k,1.,smoothstep(.064,.375,k)*.634);
		v.y*=lift;
		v.xz*=mix(.642,1.,fullness);
		v*=tall/.34;
		float gust=textureLod(noise_tex,p*.015-TIME*vec2(.022,.016),.16).r;
		vec2 wind=vec2(.833,.434)*(gust-.451)*(.174+.364*surface_state.w);
		float flicker=sin(dot(p,vec2(1.71,2.38))+TIME*(2.107+surface_state.w));
		vec2 bend=wind+.0121*vec2(1.,-.39)*flicker;
		vec2 aw=p-walker.xz;
		float pd=length(aw);
		bend+=aw/max(.048,pd)*.167*(1.-smoothstep(.12,.619,pd));
		float lean=clamp(v.y*3.48,.0,1.83);
		v.xz+=bend*lean*lean;
		v.y-=dot(bend,bend)*lean*.763;
		vec2 half_=vec2(field.x*.33333+.66667,field.y*.5);
		vec2 slope=textureLod(meadow,half_+vec2(0.,.5),0.).xy;
		vec3 rise=vec3(slope.x,sqrt(max(.04,1.-dot(slope,slope))),slope.y);
		// A wide tuft stands on the incline, not on a level plate.
		v.y-=dot(v.xz,rise.xz)/rise.y;
		VERTEX=vec3(p.x,hgt(p)-.0106,p.y)+v;
		float label=floor(COLOR.g*16.+.5);
		float age=COLOR.b;
		// Exactly the colour of the ground, varied from leaf to leaf.
		vec3 foliage=sward_season(textureLod(meadow,half_,0.));
		foliage*=mix(vec3(.83,.96,1.07),vec3(1.19,1.05,.84),clamp(.55*age+.45*hue,0.,1.));
		if(plant_type==0){
			// Pale tips, old straw and a slightly translucent green rib.
			foliage=mix(foliage,vec3(.183,.154,.077),step(.87,fract(age*7.31+hue))*(.31+.5*up));
			foliage*=mix(vec3(.47,.53,.49),vec3(1.77,1.817,1.54),up);
		}else{
			if(label==2.||label==4.){
				foliage=mix(foliage,vec3(.031,.079,.017),.53*(1.-season_mix.z));
				foliage*=.69+.38*up;
			}else if(label==3.){
				petal=1.;
				foliage=mix(vec3(.81,.784,.57),vec3(.617,.223,.326),step(.75,hue));
			}else if(label==5.){
				petal=1.;
				float seed=step(.49+.324*season_mix.x,dice);
				foliage=mix(vec3(.965,.493,.012),vec3(.744,.702,.542),seed);
				foliage*=.839+.26*up;
			}else if(label==6.){
				foliage=mix(foliage,vec3(.387,.279,.108),.34+.42*age+.13*hue);
			}
		}
		col=foliage*(.78+.24*dice+.2*age)*(1.-.206*surface_state.x);
		float tilt=plant_type==0?.24+.16*up:.694;
		vec3 leaf=vec3(NORMAL.x,abs(NORMAL.y),NORMAL.z);
		NORMAL=normalize(mix(rise,leaf,tilt)+vec3(-bend.x,.0,-bend.y)*lean*.7);
	}
}
void fragment(){
	if(!FRONT_FACING)NORMAL=-NORMAL;
	float vein=1.-smoothstep(.021,.147,abs(UV.x));
	float glint=.946+.084*vein+.053*abs(UV.x);
	ALBEDO=col*glint;
	ROUGHNESS=.861+.086*petal-.146*surface_state.x;
	SPECULAR=.043+.084*surface_state.x;
	RADIANCE=vec4(.0,.0,.0,.952);
	BACKLIGHT=col*vec3(.616,.643,.314)*up;
	AO=(.63+.37*up)*shade;
	AO_LIGHT_AFFECT=.423;
}
