shader_type spatial;
render_mode cull_disabled;
global uniform float night;
global uniform vec4 daylight_sun;
global uniform vec4 weather_state;
// Absolute km/h, rpm, steering fraction and headlights.
uniform vec4 engine = vec4(0.,900.,0.,0.);
uniform float trip = 0.;
uniform int gear = 0;
uniform vec3 leather = vec3(1.);
uniform vec3 inlay = vec3(1.);
uniform vec3 phosphor = vec3(1.);
uniform float serial = 12.;
uniform float minutes = 720.;
varying vec3 local;
varying flat float material_kind;
varying flat float on;

// Segments A through G for small seven-segment speed and trip displays.
int bars(int value) {
	if (value==0) return 63;
	if (value==1) return 6;
	if (value==2) return 91;
	if (value==3) return 79;
	if (value==4) return 102;
	if (value==5) return 109;
	if (value==6) return 125;
	if (value==7) return 7;
	if (value==8) return 127;
	return 111;
}

void vertex() {
	local=VERTEX;
	material_kind=floor(COLOR.a*32.);
	on=1.;
	int mark=int(UV2.x+.5);
	if (mark!=0) {
		if (mark==36) {
			// The off-road console's spirit level rises towards the high
			// corner. Project gravity onto the tilted dashboard display.
			vec2 slope=vec2(MODEL_MATRIX[0].y,-MODEL_MATRIX[2].y);
			vec2 shift=.066*slope/max(1.,2.*length(slope));
			VERTEX+=vec3(.987,0.,.159)*shift.x+vec3(.031,.981,-.191)*shift.y;
		} else if (mark>=20) {
			// Engine speed bar and shift lights, 350 rpm per segment.
			on=step(350.*float(mark-19),engine.y);
		} else if (mark<5 || mark>=11) {
			float number=mark==4?float(max(gear,0)):mark<4?floor(engine.x+.5):floor(trip*10.);
			float scale=mark<4?pow(10.,float(3-mark)):mark==4?1.:pow(10.,float(14-mark));
			if (mark>=15) {
				number=floor(minutes/60.)*100.+mod(floor(minutes),60.);
				scale=pow(10.,float(18-mark));
			}
			int digit=int(mod(floor(number/scale),10.));
			bool blank=mark==4?gear<=0:(mark<3 && number<scale);
			int bit=1<<int(UV2.y+.5);
			on=!blank && (bars(digit)&bit)!=0 ? 1.:0.;
		} else if (mark==5) {
			on=gear>0 ? 1.:0.;
		} else if (mark==6) {
			on=gear==0 ? 1.:0.;
		} else if (mark==7) {
			on=gear<0 ? 1.:0.;
		} else if (mark==10) {
			on=engine.w;
		} else {
			// Match the exterior indicators of this plate.
			float side=mark==8?-1.:1.;
			on=step(2.5/35.154,side*engine.z)*step(0.,sin(7.7*TIME+serial*1.337));
		}
	}
}

float grain(vec2 p) {
	vec3 v=fract(p.xyx*vec3(.10319,.1031,.09739));
	v+=dot(v,v.zxy+33.33);
	return fract((v.x+v.z)*v.y);
}

float noise_at(vec2 p) {
	vec2 cell=floor(p);
	vec2 d=fract(p);
	d=d*d*(3.-2.*d);
	return mix(mix(grain(cell),grain(cell+vec2(1.,0.)),d.x),
		mix(grain(cell+vec2(0.,1.)),grain(cell+1.),d.x),d.y);
}

void fragment() {
	vec3 n=FRONT_FACING?NORMAL:-NORMAL;
	float type=material_kind;
	if (on<.5) discard;
	vec3 c=pow(max(COLOR.rgb,vec3(.0)),vec3(2.2));
	if (type==1. || type==2. || type==3.) c*=mix(vec3(1.),leather*1.32,.72);
	if (type==4.) c*=inlay;
	if (type==10. || type==12.) c*=phosphor;
	if (type==14.) c*=mix(vec3(1.),phosphor,.79);
	float edge=1.-clamp(dot(n,VIEW),0.,1.);
	float metal=0.;
	float rough=.784;
	float spec=.26;
	float ao=.94;
	vec3 glow=vec3(.0);
	float low_light=max(night,.32*weather_state.y);
	float dim=mix(1.,.66,low_light);
	// The dash grain is fixed in each part's local frame, so it turns with
	// the rim, stays still on the doors and fades out beyond a pixel.
	vec2 p=local.xy+local.z*vec2(.38,.93);
	float close=1.-smoothstep(.0012,.004,max(fwidth(p.x),fwidth(p.y)));
	if (type<4.) {
		float textile=type==1.?1.:0.;
		float scale=type==1.?422.:type>=2.?384.:516.;
		float cell=noise_at(p*scale);
		float grainy=noise_at(p*scale*1.93+.318);
		float pattern=.61*cell+.39*grainy-.5;
		if (textile>.5) {
			float weave=sin((p.x+p.y)*2451.)*sin((p.y-p.x)*2932.);
			pattern+=.29*weave;
		}
		if (type==3.) {
			vec2 cell_id=UV*vec2(26.,34.);
			cell_id.x+=.5*mod(floor(cell_id.y),2.);
			float d=length(fract(cell_id)-.5);
			float hole=1.-smoothstep(.08,.219,d);
			c*=1.-.77*hole*close;
			pattern-=.37*hole;
		}
		c*=1.+pattern*(textile>.5?.34:.24)*close;
		vec2 bump=vec2(dFdx(pattern),dFdy(pattern))*close;
		n=normalize(n+vec3(bump,0.)*(textile>.5?.38:.235));
		rough=(type<2.?.82:.61)-pattern*.12*close;
		spec=type<2.?.195:.253;
		c*=1.+edge*edge*(type==1.?.43:.15);
	} else if (type==4. || type==5.) {
		float line=noise_at(p*vec2(9.,950.));
		c*=.935+line*.119*close;
		metal=type==5.?.88:.51;
		rough=type==5.?.215:.385;
		spec=.46;
		glow=c*(.047+.135*edge)*(1.-.96*low_light);
	} else if (type==6.) {
		rough=.874;
		spec=.116;
	} else if (type==7. || type==8.) {
		rough=type==7.?.498:.269;
		spec=type==7.?.267:.314;
		glow=vec3(.018,.022,.025)*edge*dim;
	} else if (type==9. || type==13.) {
		rough=.354;
		spec=.103;
		glow=c*(type==13.?.65:.14);
		glow+=vec3(.008,.010,.011)*edge*dim;
	} else if (type>=10. && type<=12.) {
		float power=type==10.?.678:type==11.?1.48:1.021;
		vec3 hue=mix(vec3(1.),vec3(.77,.98,1.),engine.w*.68);
		glow=c*power*on*dim*(type==11.?vec3(1.):hue);
		c*=on*.31+.045;
		rough=.508;
		spec=.088;
	} else if (type==16.) {
		float warp=sin(86.*p.x+sin(25.*p.x))*.53+noise_at(p*vec2(11.,33.))*1.74;
		float grain=.5+.5*sin(p.y*1340.+warp);
		c*=.77+.18*grain+.26*noise_at(p*vec2(68.,380.));
		rough=.327;
		spec=.32;
	} else if (type==17.) {
		vec2 strand=fract(vec2(p.x+p.y,p.x-p.y)*198.);
		float tow=sin(strand.x*6.283)*sin(strand.y*6.283);
		c*=1.+.416*tow*close;
		rough=.34+.071*tow*close;
		spec=.29;
	} else if (type==14.) {
		rough=.809;
		spec=.147;
	} else {
		rough=.57;
		spec=.125;
	}
	// The footwell receives less light from the panes than the dashboard.
	vec3 world=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	float drop=clamp(CAMERA_POSITION_WORLD.y-world.y-.34,.0,.55);
	ao*=1.-drop*.87;
	// Light from the windscreen and two front windows reaches the upper
	// dashboard even while the roof and the instrument visor shade it.
	vec3 up=(INV_VIEW_MATRIX*vec4(n,0.)).xyz;
	vec3 item=normalize((vec4(up,0.)*MODEL_MATRIX).xyz);
	float side=abs(item.x);
	float bounce=(.137+.225*side+.385*max(.0,item.y))*(1.-.93*low_light);
	if (type<9. || type>=14.) glow+=c*bounce*ao;
	if (type>=2. && type<9.) {
		vec3 outgoing=normalize(reflect(-VIEW,n));
		vec3 ray=(INV_VIEW_MATRIX*vec4(outgoing,0.)).xyz;
		float soft=smoothstep(-.23,.57,ray.y);
		float reflectance=type==5.?.261:type==4.?.114:type==8.?.033:.008;
		glow+=vec3(.69,.78,.85)*soft*reflectance*(1.-.94*low_light);
	}
	NORMAL=n;
	ALBEDO=c*ao;
	EMISSION=glow;
	METALLIC=metal;
	SPECULAR=spec;
	ROUGHNESS=rough;
	RADIANCE=vec4(0.,0.,0.,type==5.?.51:.884);
	AO=ao;
	AO_LIGHT_AFFECT=.29;
}
