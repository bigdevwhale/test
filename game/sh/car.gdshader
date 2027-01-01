shader_type spatial;
render_mode cull_disabled;
#include "ground.gdshaderinc"
global uniform float night;
#include "neighbourhood.gdshaderinc"
uniform sampler2D plates : source_color,filter_linear_mipmap,repeat_disable;
// Only the driven car has unsprung wheel motion. Other instances keep
// the compact steering/rotation encoding of their traffic batch.
instance uniform float tyre_track : instance_index(5) = .768;
instance uniform vec4 tyre_x : instance_index(0) = vec4(0.);
instance uniform vec4 tyre_y : instance_index(1) = vec4(0.);
instance uniform vec4 tyre_origin : instance_index(2) = vec4(0.);
instance uniform vec4 tyre_stroke : instance_index(3) = vec4(0.);
instance uniform vec4 tyre_roll : instance_index(4) = vec4(0.);
#include "car_damage.gdshaderinc"
#include "car_scratch.gdshaderinc"
vec4 enamel_wear(vec3 p,int row,vec4 size,out vec2 surface) {
	vec4 result=vec4(0.);
	surface=vec2(0.,.6);
	for(int i=0;i<int(size.w);i++) {
		vec4 hit=damage_data(row,4+i*2);
		bool across=hit.x<1.5;
		float normal=(across?p.x:p.z)*(1.-2.*mod(hit.x,2.));
		if(normal<(across?size.y:size.x)-.32) continue;
		vec4 chip=damage_data(row,5+i*2);
		float seed=chip.a<0.?-1.-chip.a:chip.a;
		vec2 q=vec2((across?p.z:p.x)-hit.y,p.y-crease_height(hit,size,seed));
		float y=hit.x==2. && abs(hit.y)<.241?.036+.069*hit.w:.047+.105*hit.w;
		q/=vec2(.108+.181*hit.w+.225*hit.w*hit.w,y);
		if(abs(q.x)>1. || abs(q.y)>1.45) continue;
		chip.a=chip.a<0.?0.:.57+.43*hit.w;
		vec2 finish;
		vec4 sample_paint=paint_scratch(q,seed,hit.w,chip,finish);
		if(sample_paint.a>result.a) {
			result=sample_paint;
			surface=finish;
		}
	}
	return result;
}

varying flat int scar;
varying flat vec4 dimensions;
varying flat vec4 light_damage;
varying vec3 enamel;
varying vec3 body;
varying flat float drive;
varying flat float serial;
varying flat float indicator;
varying vec3 wheel;
varying vec3 local_n;

void vertex() {
	enamel = vehicle_paint(INSTANCE_CUSTOM.rgb);
	int row=damage_row(INSTANCE_CUSTOM.rgb);
	scar=-1;
	dimensions=vec4(0.);
	light_damage=vec4(0.);
	if(row>=0 && row<textureSize(damage_table,0).y) {
		light_damage=damage_data(row,2);
		if(INSTANCE_CUSTOM.g>=0.) {
			scar=row;
			dimensions=damage_data(row,3);
		}
	}
	float speed=fract(INSTANCE_CUSTOM.a);
	serial=mod(floor(INSTANCE_CUSTOM.a),64.);
	drive = floor(speed*8.);
	float steer=(floor(mod(speed*512.,64.))-32.)/63.;
	indicator=drive>.5 && abs(steer)>.037?sign(steer):0.;
	body=VERTEX;
	wheel=vec3(.0);
	local_n=NORMAL;
	if (abs(UV2.x)>7.8) {
		float angle=sign(UV2.x)*1.436*floor(INSTANCE_CUSTOM.a/64.)*.1;
		mat2 hinge=mat2(vec2(cos(angle),-sin(angle)),vec2(sin(angle),cos(angle)));
		vec2 pivot=vec2(-1.242,UV2.y);
		VERTEX.xz=pivot+hinge*(VERTEX.xz-pivot);
		NORMAL.xz=hinge*NORMAL.xz;
	} else if (UV2.x>3.7) {
		vec3 anchor=vec3(UV,UV2.y);
		float a=UV2.x-4.;
		vec3 along=vec3(.0,sin(a),-cos(a));
		float rain=weather_state.y;
		float rate=1.414+rain*4.76;
		float turn=(.5-.5*cos((.320+.782*rain)*TIME*rate+serial*1.516))*1.341;
		if(drive>2.5 && anchor.x<.0)turn=-turn;
		turn*=smoothstep(.119,.37,rain)*step(.5,drive);
		vec3 delta=VERTEX-anchor;
		vec2 rest=vec2(delta.x,dot(delta,along));
		vec2 sweep=mat2(vec2(cos(turn),sin(turn)),vec2(-sin(turn),cos(turn)))*rest;
		VERTEX+=vec3(sweep.x-rest.x,.0,.0)+along*(sweep.y-rest.y);
	} else if (abs(UV2.x)>.7 && abs(UV2.y)>.25) {
		vec2 axle=vec2(abs(UV2.y),UV2.x);
		bool independent=tyre_origin.w>.5;
		int corner=(UV2.x>.7?0:2)+(VERTEX.x>0.?0:1);
		float offset=independent?tyre_track:(drive>2.5?1.131:.774);
		wheel=vec3((VERTEX.yz-axle)/axle.x,abs(VERTEX.x)-offset);
		if (UV2.y>.25) {
			float angle=independent?tyre_roll[corner]:fract(speed*512.)*6.2831853;
			mat2 spin=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)));
			VERTEX.yz=spin*(VERTEX.yz-axle)+axle;
			NORMAL.yz=spin*NORMAL.yz;
		}
		if(independent){
			// A loaded radial tyre has a short, flat contact patch even as
			// the tread rotates. Deform its lower sidewall before steering.
			float hub=sign(VERTEX.x)*offset;
			float stroke=tyre_origin.y+tyre_x.y*hub+tyre_y.y*tyre_stroke[corner]+cross(tyre_x.xyz,tyre_y.xyz).y*UV2.x;
			float load=clamp(.0044+.038*stroke,.0016,.008);
			VERTEX.y=max(.0,VERTEX.y-load);
			float wall=VERTEX.x-hub;
			float bulge=(1.-smoothstep(.012,.077,VERTEX.y))*smoothstep(.044,.109,abs(wall));
			VERTEX.x+=sign(wall)*bulge*load*.52;
		}
		if (UV2.x>.7 && drive>.5) {
			if(independent)steer=corner==0?tyre_x.w:tyre_y.w;
			mat2 yaw=mat2(vec2(cos(steer),-sin(steer)),vec2(sin(steer),cos(steer)));
			vec2 pivot=vec2(sign(VERTEX.x)*offset,UV2.x);
			VERTEX.xz=yaw*(VERTEX.xz-pivot)+pivot;
			NORMAL.xz=yaw*NORMAL.xz;
		}
		if(independent){
			mat3 road=mat3(tyre_x.xyz,tyre_y.xyz,cross(tyre_x.xyz,tyre_y.xyz));
			VERTEX.y+=tyre_stroke[corner];
			VERTEX=tyre_origin.xyz+road*VERTEX;
			NORMAL=road*NORMAL;
		}
	} else if (scar>=0) {
		dent_body(VERTEX,NORMAL,scar,dimensions);
	}
}

vec3 plate(vec2 uv) {
	vec2 p=vec2(uv.x,1.-uv.y);
	vec2 cell=vec2(mod(serial,4.),floor(serial*.25));
	vec2 st=(cell+vec2(.007,.028)+p*vec2(.986,.944))/vec2(4.,16.);
	float light=texture(plates,st).r;
	vec2 size=fwidth(st);
	if (p.x>.888 && p.x<.956 && p.y>.674 && p.y<.856) {
		if (p.y>.795) return vec3(.54,.017,.041);
		if (p.y>.739) return vec3(.013,.066,.401);
	}
	float fade=smoothstep(.0081,.0211,max(size.x,size.y));
	return vec3(mix(light,.443,fade));
}

float dust_sample(vec2 coord) {
	vec2 cell=floor(coord);
	vec2 part=fract(coord);
	part=part*part*(3.-2.*part);
	return mix(mix(weather_seed(cell),weather_seed(cell+vec2(1.,0.)),part.x),
		mix(weather_seed(cell+vec2(0.,1.)),weather_seed(cell+vec2(1.,1.)),part.x),part.y);
}

void fragment() {
	// Do not exponentiate extrapolated negative colour samples on subpixel reflectors.
	vec3 base=pow(clamp(COLOR.rgb,vec3(.0),vec3(1.)),vec3(2.2));
	float kind = COLOR.a;
	if (!FRONT_FACING) NORMAL=-NORMAL;
	vec3 ray=normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW,NORMAL),0.)).xyz);
	float dist=length(VERTEX);
	vec3 wp=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 reflection=distant_sky(ray);
	if((kind<.403 || (kind<.594 && dist<15.)) && dist<35.){
		vec3 scene=neighbourhood(wp,ray,dist,.078);
		reflection=mix(scene,reflection,smoothstep(21.,35.,dist));
	}
	float edge=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	float base_ao=mix(.465,1.,smoothstep(.131,.79,body.y));
	float wet=surface_state.x;
	float close=1.-smoothstep(3.,21.,dist);
	float dim=max(night,.623*weather_state.y+.45*weather_state.w+.416*weather_state.z);
	ROUGHNESS = .78;
	SPECULAR = .172;
	RADIANCE=vec4(.0,.0,.0,.773);
	ALBEDO = base;
	if (kind < .2) {
		vec2 patch=vec2(body.z+.913*body.x,2.4*body.y+.271*body.x);
		float speck=.0;
		float spray=.45;
		if(close>.001) {
			speck=weather_seed(floor(patch*197.));
			spray=dust_sample(patch*vec2(3.41,6.12)+serial);
		}
		float dust=.030+.085*(1.-wet)*weather_seed(vec2(serial,3.8));
		dust+=.218*pow(1.-smoothstep(.114,.569+spray*.189,body.y),1.75)*(.431+.875*spray);
		float slush=smoothstep(.53,.978,spray+.317*speck)*close*(1.-smoothstep(.125,.528,body.y));
		dust+=.086*slush;
		float snow=frost_on(local_n.y,spray+speck*.22-.09)*step(.0,body.y);
		snow*=drive>.5?.166:1.;
		vec3 hue=mix(enamel,vec3(.157,.129,.099),dust);
		ALBEDO=hue*base*base_ao;
		// Lacquer mirrors the street like glass: little from the front, much at a glancing angle.
		float lacquer=.050+.72*pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),4.4);
		lacquer*=1.-.85*clamp(dust*2.6,0.,1.);
		ALBEDO*=(1.-.6*lacquer)*mix(.86,1.,clamp(local_n.y*.5+.6,0.,1.));
		EMISSION=reflection*lacquer*base_ao*(1.-snow);
		ALBEDO=mix(ALBEDO,vec3(.753,.815,.874)*(.876+.116*spray),snow);
		METALLIC=.232*(1.-snow);
		RADIANCE.a=.686+.217*snow;
		ROUGHNESS=mix(.30+min(.238,dust)-.10*wet,.873,snow);
		SPECULAR=.267;
		CLEARCOAT=(.62+.20*wet)*(1.-snow);
		CLEARCOAT_ROUGHNESS=.085-.03*wet+.42*dust;
		if(scar>=0 && close>.0) {
			vec2 finish;
			vec4 chip=enamel_wear(body,scar,dimensions,finish);
			float wear=chip.a*close*(1.-snow);
			ALBEDO=mix(ALBEDO,chip.rgb,wear);
			CLEARCOAT*=1.-wear;
			ROUGHNESS=mix(ROUGHNESS,finish.y,wear);
			METALLIC=mix(METALLIC,finish.x,wear);
			EMISSION*=1.-.6*wear;
		}
	} else if (kind < .4) {
		// Distant glazing on the reduced silhouettes. It has no cabin behind it,
		// so the dark interior, the thin reflection and the frost of
		// autoglass.gdshader are put together here.
		vec2 edge_uv=min(UV,vec2(1.)-UV);
		float edge_shade=smoothstep(.005,.046,min(edge_uv.x,edge_uv.y));
		float shade=(.53+.47*edge_shade)*(1.-.35*smoothstep(.76,1.,UV.y));
		float rime=surface_state.y*(drive>.5?.037:1.)*(1.-smoothstep(.041,.6,UV.y))*.66;
		ALBEDO=mix(vec3(.031,.034,.036)*shade,vec3(.588,.665,.763),rime);
		EMISSION=reflection*(.085+.27*edge)*shade*(1.-rime);
		ROUGHNESS=.159+.234*rime;
		SPECULAR=.229;
		RADIANCE=vec4(.0,.0,.0,.947);
	} else if (kind < .6) {
		METALLIC=.772;
		RADIANCE.a=.372;
		ROUGHNESS=.281;
		EMISSION=base*reflection*.156;
	} else if (kind < .78) {
		float moving=step(.51,drive);
		ROUGHNESS=.233;
		if (kind<.688) {
			EMISSION=base*moving*(.644+dim*1.015);
		} else if (COLOR.r>COLOR.g*1.19) {
			float turn=step(.01,indicator*body.x)*step(.0,sin(7.7*TIME+serial*1.337));
			EMISSION=base*moving*(.019+dim*.156+turn*3.742);
		} else {
			EMISSION=base*moving*(.009+dim*4.465);
			ALBEDO*=.42+.2*edge;
		}
	} else if (kind<.85) {
		ROUGHNESS=.177;
		float rib=.73+.27*cos(body.x*481.);
		float level=(drive==2. || drive>4.5)?3.47:(drive>.5?.112+dim*1.054:.0);
		EMISSION=base*level*mix(1.,rib,close);
		ALBEDO*=.736+.264*rib;
	} else if (kind>.89 && kind<.94) {
		ALBEDO=plate(UV);
		ROUGHNESS=.54;
	} else if (kind>.944 && kind<.98) {
		float radius=length(wheel.xy);
		float ang=atan(wheel.y,wheel.x);
		float tread=smoothstep(.912,.992,radius);
		float block=abs(fract(ang*8.599+abs(wheel.z)*3.756)-.5);
		float groove=1.-smoothstep(.027,.071,block);
		float lane=1.-smoothstep(.08,.169,abs(fract(wheel.z*19.257)-.5));
		float line=1.-smoothstep(.187,.317,abs(fract(radius*58.)-.5));
		float walls=1.+.117*line+.23*smoothstep(.746,.931,radius);
		float wear=mix(walls,1.-.649*max(groove,lane),tread);
		ALBEDO=base*mix(1.,wear,close)*(.881-.164*wet);
		ROUGHNESS=.827-.389*wet;
		SPECULAR=.225;
	}
	if(kind>=.6 && kind<.85 && abs(body.z)>1.24) {
		float broken=body.z>0.?(body.x>0.?light_damage.x:light_damage.y)
			:(body.x>0.?light_damage.z:light_damage.w);
		float chip=weather_seed(floor(vec2(body.x+body.z*.39,body.y)*58.));
		EMISSION*=1.-broken*(.78+.22*chip);
		ALBEDO*=1.-broken*(.33+.46*chip);
		ROUGHNESS+=.29*broken;
	}
	// Coverage samples can lie just outside a tiny chrome triangle.
	ALBEDO=clamp(ALBEDO,vec3(.0),vec3(1.));
	EMISSION=clamp(EMISSION,vec3(.0),vec3(8.));
	AO=base_ao;
}
