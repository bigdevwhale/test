shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "ground.gdshaderinc"
global uniform vec4 daylight_sun;
global uniform float night;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 near_fade = vec2(-2.0, -1.0); uniform vec2 far_fade = vec2(1e6, 2e6);
uniform vec3 tint : source_color = vec3(1.0); uniform float thin = 0.55; uniform bool flat_look = false; uniform float wind = 1.0;
#include "broadleaf.gdshaderinc"
uniform sampler2D seasonal : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform int species=0;
uniform int preview=0;
uniform bool shadow_model=false;
uniform bool conifer=false;
uniform float needles=.0;
uniform bool trailing=false;
// Number of small sprays across one card. A photographed shoot stretched
// over 1.4 m would carry leaves the size of a dinner plate.
uniform float sprays=1.;
// Trees next to the camera whose leaves are drawn by fine_leaf.gdshader:
// x, z and how far the change has got. Their cards still cast the shadow.
uniform int wholes=0;
uniform vec4 whole[8];
varying float canopy;
varying flat float shed;
varying float canopy_leaf;
varying float top_facing;
varying vec3 branch_axis;
varying float keep_in; varying float keep_out; varying float hue;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; float d = distance(o.xz, MAIN_CAM_INV_VIEW_MATRIX[3].xz);
	keep_in=smoothstep(near_fade.x,near_fade.y,d);
	keep_out=1.-smoothstep(far_fade.x,far_fade.y,d);
	// The larger crown impostor follows the sun. Fade the near cluster
	// at the edge of its own streaming radius in the other light maps.
	if(shadow_model && abs(PROJECTION_MATRIX[3].w)<.001)keep_out*=1.-smoothstep(11.9,17.1,d);
	if(wholes>0 && preview==0 && !shadow_model && abs(PROJECTION_MATRIX[3].w)<.001){
		for(int k=0;k<wholes;k++){
			if(abs(o.x-whole[k].x)+abs(o.z-whole[k].y)<.06)keep_out=min(keep_out,1.-whole[k].z);
		}
	}
	hue = INSTANCE_CUSTOM.x;
	top_facing=normalize(MODEL_NORMAL_MATRIX*NORMAL).y;
	branch_axis=NORMAL;
	// Keep the anchor term identical to bark.gdshader. A gust moves the
	// trunk and leaf bases together, then pulls on the flexible twigs.
	if(preview==0 && wind>.0) {
		float power=surface_state.w;
		float g=textureLod(noise_tex,o.xz*.004-TIME*.012,.0).r;
		float ph=o.x*.21+o.z*.17;
		vec3 anchor=vec3(sin(TIME*.9+ph),.0,cos(TIME*.75+ph*1.3));
		vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
		float phase=dot(p,vec3(.69,.304,.323));
		float burst=sin(TIME*1.873+phase*.47);
		float sweep=sin(TIME*2.351+phase+burst*(.876+power*.712));
		float flicker=sin(TIME*(4.857+3.173*COLOR.g)+phase*1.17+COLOR.g*32.+sweep*power*.773);
		float flex=(trailing?.134:conifer?.047:.079)*COLOR.a*wind;
		vec2 breeze=vec2(-.947,-.317);
		vec3 air=normalize(vec3(dot(MODEL_MATRIX[0].xz,breeze),.0,dot(MODEL_MATRIX[2].xz,breeze)));
		vec3 arm=air*(.334*power+.448*sweep+.317*burst+.183*flicker);
		arm+=vec3(-air.z,.0,air.x)*(.097*sweep-.221*flicker);
		arm.y=.372*flicker+.224*sweep;
		VERTEX+=(anchor*.16*g*COLOR.b+arm*flex)*(.297+1.55*power);
		NORMAL=normalize(NORMAL+arm*(flex*1.036));
	}
	shed=.0;
	if(!conifer && species<11){
		float cold=preview==0?season_mix.w:(preview==2?1.:0.);
		if(cold>.002 && smoothstep(.035,.978,cold)>.064+.83*COLOR.g)shed=1.;
		float thinning=species==7?.471:species==0?.457:species==8?.493:.548;
		if(fract(COLOR.g*12.761)<thinning*smoothstep(.18,.917,cold))VERTEX=vec3(0.);
	}
	if (keep_in <= 0.0 || keep_out <= 0.0) { VERTEX = vec3(0.0); }
	// Street spruces that have been limbed up. An undefined corner removes the
	// whole triangle, so no other tree pays for a test in every pixel.
	if(conifer && INSTANCE_CUSTOM.w>1.5 && (MODEL_MATRIX*vec4(VERTEX,1.)).y-o.y<2.3+.55*COLOR.g)VERTEX=vec3(uintBitsToFloat(0x7fc00000u));
}
void fragment() {
	float i=fract(ign(FRAGCOORD.xy)+(!shadow_model && abs(PROJECTION_MATRIX[3].w)<.001?foliage_phase:.0)); if (i >= keep_out || i < 1.0 - keep_in) { discard; }
	// Let the camera pass through a low branch without large leaves
	// covering the entire field of view.
	if(!shadow_model && preview==0 && VERTEX.z>-.588 && i>smoothstep(.062,.588,-VERTEX.z))discard;
	if(needles>.0 && !shadow_model && abs(PROJECTION_MATRIX[3].w)<.001){
		if(i>smoothstep(needles*.471,needles*.901,length(VERTEX)))discard;
	}
	vec2 tap=UV;
	if(species==7 && preview==0 && UV.y<.5 && COLOR.g>.173+.816*season_mix.x)tap.y+=.5;
	vec2 dx=dFdx(UV);
	vec2 dy=dFdy(UV);
	float winter=preview==0?season_mix.w:(preview==2?1.:0.);
	// One branch, one threshold: a whole spray sheds at a time.
	bool bare=shed>.5;
	vec3 bud=vec3(.5);
	// The shadow map is too coarse for single leaves, whole cards do there.
	bool camera=!shadow_model && abs(PROJECTION_MATRIX[3].w)<.001;
	if(sprays>1.5 && !bare && (camera || preview>0)){
		// Fan of shoots: one at the fork, more towards the outside. Rows
		// are staggered and mirrored, and draw on both cuts of a species.
		vec2 cell=floor(UV*2.);
		vec2 q=UV*2.-cell;
		bool hanging=species==0 && cell.y<.5;
		float up=hanging?q.y:1.-q.y;
		float row=min(sprays-1.,floor(up*sprays));
		float stagger=mod(row,2.)<.5?.5:.0;
		float x=q.x*sprays+stagger;
		float column=floor(x);
		if(stagger>.0 && (column<.5 || column>sprays-.5))discard;
		bud=fract(vec3(.731,.417,.893)*(COLOR.g*41.7+column*3.17+row*7.31)+.13*column);
		vec2 leafy=vec2(x-column,fract(up*sprays*.9999));
		if(bud.x<.5)leafy.x=1.-leafy.x;
		if(!hanging)leafy.y=1.-leafy.y;
		if(species!=4 && species!=5 && species!=9 && bud.y<.5)cell.x=1.-cell.x;
		tap=(cell+.006+.988*leafy)*.5;
		// The temporal filter resolves leaves finer than one pixel. Keep a
		// sharper level of detail than a single frame would allow.
		dx*=sprays*.56;
		dy*=sprays*.56;
	}
	vec2 px=(abs(dx)+abs(dy))*vec2(textureSize(tex,0));
	float mip=max(0.,log2(max(.001,max(px.x,px.y))));
	// One isotropic tap. The shoots are small and face every way, anisotropic
	// filtering only costs time here. The derivatives jump between cells.
	vec4 t=textureLod(tex,tap,max(.0,mip-.5));
	float preserve=conifer?.216:.162;
	float spring=preview==0?season_mix.x:.0;
	float snow=preview==0?surface_state.y:winter;
	bool apple=false;
	if(!conifer && species<11 && (winter>.002 || (species==6 && spring>.02))){
		apple=!bare && species==6 && COLOR.g<.717*spring;
		if(bare || apple){
			vec2 local=fract(UV*(species==7?vec2(4.,2.):vec2(2.)));
			bool down=species==8 || (species==0 && UV.y<.5);
			if(down)local.y=1.-local.y;
			vec2 sprig=vec2(step(.489,COLOR.g),.0);
			if(species==0||species==8)sprig=vec2(.0,1.);
			if(apple)sprig=vec2(1.);
			// Each bare stem starts at x≈.46 of its patch. Match it
			// to the point from which the summer branch grows.
			float root=.5;
			if(species==8 && UV.x>.5 && UV.y<.5)root=.609;
			if(species==0 && down)root=.526;
			local.x-=smoothstep(.522,.986,local.y)*(root-.463);
			vec2 coord=(sprig+.019+.962*clamp(local,.0,1.))*.5;
			t=textureGrad(seasonal,coord,dFdx(UV)*.943,dFdy(UV)*.943);
			if(bare)preserve=.431;
		}
	}
	// Fade edge-on sprays before the mip pyramid turns a fine tip into
	// a solid dark line. A trailing leaf can be narrow even face-on.
	float skew=abs(dx.x*dy.y-dx.y*dy.x)/max(.000000001,max(dot(dx,dx),dot(dy,dy)));
	float tip=smoothstep(preview==0&&conifer?.12:preview==0&&!bare?.19:sprays>1.5?.047:.011,preview==0&&conifer?.34:preview==0&&!bare?.44:bare?.086:trailing?.204:sprays>1.5?.307:.194,skew);
	if(!bare && sprays>1.5)preserve=.121;
	ALPHA=clamp(t.a*(1.+min(4.5,mip)*preserve),0.,1.)*(.172+.828*tip);
	ALPHA_SCISSOR_THRESHOLD=bare?.392:.453;
	// Distant foliage is partly open. Resolve its coverage over several
	// frames, instead of closing every shoot into a solid silhouette.
	// Shift the pattern per shoot, so layers behind each other fill in.
	if(!bare && preview<3 && !shadow_model && abs(PROJECTION_MATRIX[3].w)<.001 || preview==1){
		float grain=fract(ign(FRAGCOORD.xy)+(preview==0?foliage_phase:.0)+COLOR.g*7.31+bud.x*3.17+bud.y);
		ALPHA_SCISSOR_THRESHOLD+=(grain-.5)*(conifer?.41:.74)*smoothstep(1.6,4.3,mip);
	}
	vec3 c=t.rgb*tint;
	if(bare || apple)c=t.rgb;
	if(!conifer && !bare && !apple && preview==0)c=deciduous_color(c,float(species),hue,COLOR.g,COLOR.r);
	if(bare)c=mix(c,vec3(dot(c,vec3(.3,.5,.2))),.589)*vec3(.886,.917,.971);
	if(species==7 && tap.y<.5 && !bare)c*=vec3(1.081,1.021,1.157);
	float frost=0.;
	float light=dot(t.rgb,vec3(.2126,.7152,.0722));
	vec2 relief=vec2(-dFdx(light),dFdy(light));
	float ridge=(1.-smoothstep(1.37,3.8,mip))*smoothstep(.51,.96,t.a);
	if(conifer||species==11){
		float pile=max(-.317,top_facing)*.286+COLOR.g*.215+COLOR.r*.493+light*1.117;
		frost=smoothstep(.385,.881,pile)*smoothstep(.047,.797,snow);
		c=mix(c,vec3(.683,.737,.779)*(.632+.974*t.g),frost);
	}
	if(preview==0)c*=1.-surface_state.x*.147;
	float grey=dot(c,vec3(.213,.715,.072));
	c=mix(c,vec3(grey),conifer?.218:preview==0?mix(.317,.131,season_mix.z):.317);
	if(!conifer && !bare)c*=mix(vec3(.763,.806,.914),vec3(1.043,1.017,.921),bud.z);
	c*=mix(vec3(.877,.941,.921),vec3(1.027,1.021,.974),COLOR.g);
	c*=mix(vec3(.838,.891,.974),vec3(1.011,1.014,.987),COLOR.r);
	float exposure=.574+.479*COLOR.r;
	if(flat_look){
		// Avoid nonuniform atlas scaling. Store the original branch
		// direction in tree space, before projection into the cell.
		float open_sky=smoothstep(conifer?.669:.53,conifer?.968:.913,COLOR.r);
		float shadow=bare?.937:mix(preview==2?.614:.237,.964,open_sky*open_sky);
		ALBEDO=preview>=3?.5+.5*normalize(branch_axis):c*exposure*shadow;
		if(preview==4)ALPHA=1.;
		SPECULAR=.0;
		NORMAL=vec3(0.,0.,1.);
	}else{
		c*=mix(vec3(.819,.871,.871),vec3(1.103,1.063,.969),hue);
		if(conifer)c*=mix(vec3(.861,1.,1.187),vec3(1.043,1.,.893),hue);
		// Normals follow the sky visibility gradient around a living twig.
		// Keep them continuous when crossing the plane of the branch.
		// Each small shoot faces its own way, so no card is lit as one plane.
		// Single leaves of a shoot tilt too: a slow wave across the spray turns
		// neighbours to and from the sun, the drawn veins and rims add relief.
		vec3 tilt=vec3(0.);
		if(!conifer && !bare){
			float near_leaf=1.-smoothstep(2.6,4.6,mip);
			vec2 at=tap*vec2(1.93,1.71)+bud.xy;
			tilt.x=textureLod(noise_tex,at,0.).r-.5;
			tilt.y=textureLod(noise_tex,at.yx+.37,0.).r-.5;
			tilt*=1.9*near_leaf;
			relief*=3.4;
			// The upper leaf hides part of the one below it.
			c*=1.+near_leaf*clamp((light-.13)*2.3,-.24,.2)+.34*(tilt.x+tilt.y)*.3;
		}
		NORMAL=normalize(NORMAL+(bud-.5)*.91+tilt+vec3(clamp(relief,vec2(-.55),vec2(.55))*ridge,.0)*.882);
		// Deep inside the crown little light arrives, the outer shell is bright.
		float depth_=conifer||bare?exposure:.3+.86*smoothstep(.12,.95,COLOR.r);
		ALBEDO=c*depth_;
		canopy_leaf=bare?.0:conifer?.46:1.-.71*season_mix.z;
		canopy=(bare||conifer)?.0:.071*(.4+.6*COLOR.r);
		// A second scatter of skylight between the leaves. Screen-space
		// occlusion otherwise treats a stack of thin leaves as a solid
		// object. The bounce follows the sun below the horizon at dusk.
		float daylight=(1.-night)*smoothstep(-.074,.167,daylight_sun.y);
		float lift=(conifer?.161:.083)*(.71+.683*(1.-COLOR.r));
		vec3 bounce=mix(vec3(.789,.857,1.034),vec3(1.018,.963,.819),daylight_sun.w);
		float scatter=daylight*lift*(1.-.317*weather_state.y)*(bare?.51:1.-.74*frost);
		EMISSION=c*bounce*scatter;
		ROUGHNESS=mix(.921,.799,smoothstep(.025,.462,light))-.163*surface_state.x;
		ROUGHNESS=mix(ROUGHNESS,.861,frost);
		SPECULAR=.0;
		RADIANCE=vec4(.0,.0,.0,1.);
		float through=thin*(.644+.843*COLOR.r)*(bare?.082:1.-.91*frost);
		BACKLIGHT=(conifer||bare?vec3(.867,.791,.453):vec3(1.5,1.62,.42))*through;
		AO=conifer||bare?.521+.479*COLOR.r:.29+.71*COLOR.r;
		AO_LIGHT_AFFECT=conifer||bare?.121:.26;
	}
}

// A twig mixes leaves at many angles. A soft diffuse lobe gives the
// front of the cluster its shape. Light transmitted through the thinner
// outer leaves is strongest when looking towards the light source.
void light(){
	// Sunlight which has already crossed one or two layers of thin leaves.
	float lit=LIGHT_IS_DIRECTIONAL?mix(ATTENUATION,1.,canopy):ATTENUATION;
	float nl=dot(NORMAL,LIGHT);
	float forward=max(.0,-dot(VIEW,LIGHT));
	forward*=forward;
	// Leaves of one shoot face every way. Their mean response to the sun is
	// well below that of a flat card turned towards it.
	float wrap=max(.0,nl*.873+.127)*(.713+.287*(1.-canopy_leaf));
	float transmit=max(.0,.153-nl)*(.414+(canopy_leaf>.5?1.55:.857)*forward*forward);
	vec3 sun=LIGHT_COLOR*(lit/PI);
	DIFFUSE_LIGHT+=sun*(wrap+BACKLIGHT*transmit);
	// A broken, low-energy catchlight on the illuminated side of wet leaves.
	// Keep it bounded when the reflected sky is bright at grazing angles.
	float facet=max(.0,dot(reflect(-LIGHT,NORMAL),VIEW));
	facet*=facet;
	facet*=facet;
	facet*=facet;
	float film=clamp((.88-ROUGHNESS)*3.66,.0,1.);
	float glint=mix(.0013,.0176,film)*facet*max(.0,nl)+canopy_leaf*step(.5,canopy_leaf)*.052*facet*max(.0,nl);
	SPECULAR_LIGHT+=sun*(glint*SPECULAR_AMOUNT);
}
