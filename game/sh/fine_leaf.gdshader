shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "ground.gdshaderinc"
global uniform vec4 daylight_sun;
global uniform float night;
#include "broadleaf.gdshaderinc"
// Single modelled leaves of the few trees next to the camera, see
// nature/fine_leaves.gd. Every leaf is folded along its rib, bent and lit on its own.
uniform vec3 base_colour=vec3(.05,.10,.02);
uniform float species=3.;
uniform float thin=.48;
// 0 smooth edge, 1 maple lobes, 2 leaflets of a rowan.
uniform int outline=0;
instance uniform vec4 stand=vec4(1.,0.,1.,.5);   // cos*w, sin*w, height scale, hue of the tree
instance uniform float shown=1.;
// Middle height and half sizes of the crown, before the scale of the tree.
instance uniform vec3 dome=vec3(8.,3.,5.);
varying float thick;
varying flat float own;
varying flat float shoot;
varying flat float sky;
varying float sky_;
varying flat vec3 tone;
varying vec3 blade_n;
varying float blade_;
varying vec3 crown;
varying float near_twig;
varying flat float wood;
varying vec3 along;

vec3 unfold(vec2 e){
	vec3 n=vec3(e.x,1.-abs(e.x)-abs(e.y),e.y);
	if(n.y<0.)n.xz=(1.-abs(n.zx))*vec2(n.x<0.?-1.:1.,n.z<0.?-1.:1.);
	return normalize(n);
}
void vertex(){
	own=COLOR.r;
	near_twig=COLOR.g;
	wood=COLOR.b;
	sky=INSTANCE_CUSTOM.x;
	sky_=sky;
	shoot=fract(INSTANCE_CUSTOM.x*91.7+INSTANCE_CUSTOM.y*37.3);
	mat3 turn=mat3(vec3(stand.x,0.,-stand.y),vec3(0.,stand.z,0.),vec3(stand.y,0.,stand.x));
	crown=normalize((VIEW_MATRIX*vec4(turn*unfold(INSTANCE_CUSTOM.zw),0.)).xyz);
	vec3 o=NODE_POSITION_WORLD;
	float power=surface_state.w;
	float g=textureLod(noise_tex,o.xz*.004-TIME*.012,.0).r;
	float ph=o.x*.21+o.z*.17;
	vec3 anchor=vec3(sin(TIME*.9+ph),.0,cos(TIME*.75+ph*1.3));
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float phase=dot(p,vec3(.69,.304,.323));
	float burst=sin(TIME*1.873+phase*.47);
	float sweep=sin(TIME*2.351+phase+burst*(.876+power*.712));
	vec3 move=turn*(anchor*.16*g*INSTANCE_CUSTOM.y);
	move+=vec3(-.9,.25,-.3)*.030*near_twig*(.4*power+.45*sweep+.3*burst);
	// Each leaf trembles on its stalk.
	float shiver=sin(TIME*(5.+4.*own)+own*41.+phase*3.);
	move+=vec3(.35,.9,-.4)*shiver*.0065*(1.-wood)*UV.y;
	p+=move*(.297+1.55*power);
	// Back into the twig without a full matrix inverse: its axes are at right angles.
	mat3 m=mat3(MODEL_MATRIX);
	VERTEX+=transpose(m)*move*(.297+1.55*power)/vec3(dot(m[0],m[0]),dot(m[1],m[1]),dot(m[2],m[2]));
	// Metres of foliage between this leaf and the sun, through a rounded crown.
	float w=length(stand.xy);
	vec3 half_=vec3(dome.y*w,dome.z*stand.z,dome.y*w);
	vec3 a=(p-o-vec3(0.,dome.x*stand.z,0.))/half_;
	vec3 b=daylight_sun.xyz/half_;
	float aa=dot(b,b),ab=dot(a,b),cc=dot(a,a)-1.;
	float root=ab*ab-aa*cc;
	thick=root>0.?max(0.,(-ab+sqrt(root))/aa):0.;
	along=normalize(MODEL_NORMAL_MATRIX*TANGENT);
	// One colour for the whole leaf, so it is not worked out for every pixel.
	vec3 c=base_colour;
	c=deciduous_color(c,species,stand.w,fract(shoot*3.1+own*.6),sky);
	float grey=dot(c,vec3(.213,.715,.072));
	c=mix(c,vec3(grey),mix(.21,.09,season_mix.z));
	// Old, young and shaded leaves differ from their neighbours.
	c*=mix(vec3(.70,.80,.86),vec3(1.30,1.20,.92),own);
	c*=mix(vec3(.86,.90,1.),vec3(1.10,1.06,.90),shoot);
	c*=mix(vec3(.819,.871,.871),vec3(1.103,1.063,.969),stand.w);
	tone=c;
	if(shown<.01)VERTEX=vec3(0.,-900.,0.);
}
// Five pointed lobes of a maple around the end of the stalk. x is the distance
// inside the outline, y the distance to the nearest main vein.
vec2 lobes(vec2 q){
	vec2 c=vec2(q.x*.566,q.y-.30);
	float r=length(c);
	float inside=.25-r;
	float vein=9.;
	for(int k=-2;k<=2;k++){
		float at=float(k)*1.02;
		vec2 d=vec2(sin(at),cos(at));
		float l=dot(c,d);
		float w=abs(dot(c,vec2(d.y,-d.x)));
		float len_=k==0?.69:abs(k)==1?.60:.36;
		// Shoulders of the lobe carry one more tooth on each side.
		float wide=max((len_-l)*.40,min(.135,(len_*.80-l)*1.25+.03));
		wide=min(wide,(len_-l)*1.1);
		if(l>0.){inside=max(inside,min(wide-w,len_-l));vein=min(vein,w);}
	}
	return vec2(inside,vein);
}
void fragment(){
	float i=fract(ign(FRAGCOORD.xy)+foliage_phase);
	if(i<1.-shown)discard;
	if(VERTEX.z>-.588 && i>smoothstep(.062,.588,-VERTEX.z))discard;
	vec2 q=vec2(UV.x*2.-1.,UV.y);
	bool blade=wood<.5;
	vec2 palm=vec2(1.);
	if(blade && outline==1){palm=lobes(q);if(palm.x<0.)discard;}
	if(blade && outline==0){
		// Rounded base, drawn-out tip and a finely toothed rim.
		float half_=.96*pow(sin(PI*pow(clamp(q.y,.0005,.9995),.62)),.8);
		half_-=.055*fract(q.y*13.-abs(q.x))*step(.12,q.y);
		if(abs(q.x)>half_)discard;
	}
	float pair=0.;
	if(blade && outline==2){
		float row=q.y*6.6-abs(q.x)*.62;
		pair=abs(fract(row)-.5)*2.;
		float gap=.86-.50*pow(abs(q.x),2.4);
		if(abs(q.x)>.06 && (pair>gap || q.y<.12))discard;
	}
	// A thin blade passes light on: seen from below it glows with the light that
	// falls on its upper side. So the normal follows the sky, not the camera.
	vec3 facing_=FRONT_FACING?NORMAL:-NORMAL;
	bool under=dot(facing_,crown*.6+VIEW_MATRIX[1].xyz)<0.;
	vec3 n=under?-facing_:facing_;
	float fine=1.-smoothstep(.05,.22,fwidth(q.x));
	vec3 c=tone;
	float rib=0.,vein=0.;
	if(blade){
		rib=1.-smoothstep(.018,.075,outline==1?palm.y*3.:abs(q.x));
		float slant=outline==1?q.y*7.-abs(q.x)*4.:q.y*6.5-pow(abs(q.x),1.3)*2.1;
		float wave=fract(slant)-.5;
		vein=(1.-smoothstep(.03,.13,abs(wave)))*step(outline==2?2.:0.,1.);
		// The blade bulges between the side veins.
		n=normalize(n+along*sin(wave*6.2832)*.11*fine*step(float(outline),1.5));
		c*=1.+fine*(.20*rib+.05*vein);
		c*=1.-.20*(outline==1?1.-smoothstep(0.,.07,palm.x):smoothstep(.55,1.,abs(q.x)));
		c*=.80+.30*smoothstep(0.,.55,q.y);
	}else c=mix(vec3(.052,.036,.020),vec3(.075,.085,.028),near_twig);
	// The lower face is paler and matt.
	if(under && blade)c=mix(c,vec3(dot(c,vec3(.3,.6,.1)))*vec3(.86,1.18,.50),.18)*1.06;
	c*=1.-surface_state.x*.147;
	blade_n=n;
	blade_=blade?1.:0.;
	NORMAL=normalize(n*.62+crown*.72+VIEW_MATRIX[1].xyz*.26);
	float depth_=.36+.88*smoothstep(.12,.95,sky);
	depth_*=mix(.74,1.10,near_twig);
	ALBEDO=c*depth_;
	float daylight=(1.-night)*smoothstep(-.074,.167,daylight_sun.y);
	vec3 bounce=mix(vec3(.789,.857,1.034),vec3(1.018,.963,.819),daylight_sun.w);
	EMISSION=c*bounce*daylight*.30*(.71+.683*(1.-sky))*(1.-.317*weather_state.y);
	ROUGHNESS=(under?.75:.46)-.14*surface_state.x;
	SPECULAR=.0;
	RADIANCE=vec4(0.,0.,0.,1.);
	BACKLIGHT=blade?vec3(1.5,1.62,.42)*thin*(.5+.95*sky)*(1.-.55*fine*max(rib,vein*.6)):vec3(0.);
	// The shadow map holds coarse cards of the same crown, they would blacken all
	// of it. Look the shadow up outside the crown and thin the light by the
	// depth of the foliage instead, see light().
	LIGHT_VERTEX=VERTEX+(VIEW_MATRIX*vec4(daylight_sun.xyz,0.)).xyz*(thick+.7);
	AO=(.29+.71*sky)*mix(.6,1.,near_twig);
	AO_LIGHT_AFFECT=.30;
}
void light(){
	// Beer's law: the share of leaves the sun still reaches through the gaps
	// falls with depth. Each leaf is either in such a fleck or in soft shade.
	float share=exp(-.17*max(0.,thick-.3));
	float fleck=smoothstep(-.10,.10,share-(.62*own+.38*shoot)*.96);
	float open_=LIGHT_IS_DIRECTIONAL?mix(.26+.12*share,1.25,fleck):1.;
	float nl=dot(NORMAL,LIGHT);
	float forward=max(.0,-dot(VIEW,LIGHT));
	forward*=forward;
	float wrap=max(.0,nl*.90+.10)*.78;
	float transmit=max(.0,.153-nl)*(.45+1.55*forward*forward);
	vec3 sun=LIGHT_COLOR*((LIGHT_IS_DIRECTIONAL?mix(ATTENUATION*open_,1.,.34*(.4+.6*sky_)):ATTENUATION)/PI);
	vec3 soft=wrap+BACKLIGHT*transmit;
	// The blade itself: lit on the side we see, or glowing with the sun behind it.
	float to_sun=dot(blade_n,LIGHT);
	float face=abs(to_sun);
	vec3 crisp=to_sun*dot(blade_n,VIEW)>0.?vec3(face*.92):face*vec3(1.02,1.18,.30)*(.62+.75*forward);
	DIFFUSE_LIGHT+=sun*mix(soft,crisp,.68*blade_);
	// Waxy upper side: a small soft highlight that travels from leaf to leaf.
	vec3 h=normalize(LIGHT+VIEW);
	float nh=max(.0,dot(NORMAL,h));
	float k=1.-smoothstep(.4,.8,ROUGHNESS);
	SPECULAR_LIGHT+=sun*k*.026*pow(nh,18.)*step(0.,nl);
}
