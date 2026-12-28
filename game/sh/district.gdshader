shader_type spatial;
#include "ground.gdshaderinc"
// UV holds wall coordinates in metres. UV2 carries the spacing between
// windows and the material class. No per-house texture files are needed.
uniform sampler2D brick : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cement_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roof : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rooms : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
global uniform float night;
#include "district_finish.gdshaderinc"
#include "neighbourhood.gdshaderinc"
const float RECESS=.118;
varying vec3 world_p;
varying vec3 wall_n;

float rand(vec2 v){
	vec3 p=fract(v.xyx*vec3(.1031,.103,.0973));
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
void vertex(){
	world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	wall_n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	int kind=int(floor(UV2.y+.002));
	int weave=int(round((UV2.y-float(kind))*16.));
	float pitch=UV2.x;
	vec3 tint=pow(clamp(COLOR.rgb,vec3(.0),vec3(1.)),vec3(2.2));
	float dist=length(VERTEX);
	vec2 deriv=fwidth(UV);
	vec3 c=tint;
	vec3 emit=vec3(0.);
	float spec=.111;
	float visible_sky=.092;
	float rough=.9;
	float metal=0.;
	vec3 ray=mat3(INV_VIEW_MATRIX)*VIEW;
	vec3 right=abs(wall_n.y)>.999 ? vec3(1.,.0,.0) : normalize(vec3(wall_n.z,.0,-wall_n.x));
	vec3 up=cross(wall_n,right);
	vec3 eye=vec3(dot(ray,right),dot(ray,wall_n),dot(ray,up));
	vec2 skew=vec2(.0);
	if(kind==6)weave=8;
	if(kind==5)weave=9;
	if(weave==0)weave=kind==4?7:(kind==2?1:2);
	if(dist<229.){
		facade_coat(UV,deriv,eye,dist,weave,c,skew,rough,metal,visible_sky);
		if(kind<=4 && abs(wall_n.y)<.5){
			// Slow tone of the render and rain threads under sills and eaves.
			vec2 wall=vec2(dot(world_p.xz,right.xz),UV.y);
			float tone=textureLod(noise_tex,vec2(wall.x*.047+wall.y*.019,wall.y*.063),4.3).r;
			float thread=texture(noise_tex,vec2(wall.x*.271,wall.y*.0171)).r;
			float soot=smoothstep(.5,.78,thread)*smoothstep(.44,.61,tone);
			c*=(.873+.254*tone)*mix(vec3(1.),vec3(.71,.67,.607),soot*.31);
		}
		c=mix(c,tint,smoothstep(129.,222.,dist));
	}
	if(kind<=4){
		if(pitch>.4){
			float storey=kind==1?2.88:(kind==2?2.98:(kind==3?3.54:3.48));
			vec2 stride=vec2(pitch,storey);
			vec2 center=stride*.5+vec2(0.,.129);
			vec2 coord=mod(UV,stride)-center;
			vec2 half_size=vec2(min(.796,pitch*.344),.774);
			if(kind==2)half_size=vec2(.647,.767);
			if(kind==3)half_size=vec2(min(.993,pitch*.39),.997);
			if(kind==4)half_size=vec2(min(1.444,pitch*.37),.526);
			vec2 corner=abs(coord)-half_size;
			float pixel=clamp(.44*max(deriv.x,deriv.y),.004,.321);
			float edge=max(corner.x,corner.y);
			// Contact shadow around the opening. The sill throws a short band
			// of shade on the wall and sheds dirty water at both of its ends.
			float shade=1.-smoothstep(.014,.271,max(corner.x,abs(coord.y+.154)-half_size.y));
			c*=1.-.26*shade;
			float under=-coord.y-half_size.y-.072;
			if(under>-.02 && wall_n.y<.5){
				float board=1.-smoothstep(-pixel,.015+pixel,corner.x-.083);
				float high=clamp(daylight_sun.y,.0,1.);
				c*=1.-board*(1.-smoothstep(.03,.07+.13*high,under))*(.24+.2*daylight_sun.w);
				float pane_id=rand(floor(UV/stride)+floor(world_p.xz-UV.x*right.xz)*.37);
				vec2 ends=abs(coord.x+vec2(-1.,1.)*(half_size.x+.049));
				vec2 tear=1.-smoothstep(vec2(.012),vec2(.062)+pixel,ends+.04*under);
				vec2 reach_=.21+.55*fract(pane_id*vec2(13.7,31.1));
				tear*=(1.-smoothstep(reach_*.3,reach_,vec2(under)))*step(.3,fract(pane_id*vec2(7.7,19.3)));
				c*=1.-.29*max(tear.x,tear.y)*smoothstep(-.02,.03,under);
			}
			float outer=1.-smoothstep(.058-pixel,.058+pixel,edge);
			float sill=1.-smoothstep(.026-pixel,.026+pixel,max(corner.x-.083,abs(coord.y+half_size.y+.041)-.031));
			float detect=1.-smoothstep(.11,.43,pixel);
			c=mix(c,vec3(.776,.739,.692),max(outer,sill)*detect*.96);
			skew*=1.-outer;
			if(edge<pixel){
				vec2 along=vec2(wall_n.z,-wall_n.x);
				float incidence=clamp(dot(NORMAL,VIEW),0.,1.);
				vec2 xy=vec2(dot(ray.xz,along),ray.y);
				// Frame and glass sit half a brick behind the face of the wall.
				vec2 lean=xy/max(incidence,.21);
				vec2 deep=coord-lean*RECESS;
				vec2 over=abs(deep)-half_size;
				float rim=max(over.x,over.y);
				vec2 uv=clamp(deep/(2.*half_size)+.5,0.,1.);
				vec2 warp=clamp(uv-xy*.041/max(.27,incidence),0.,1.);
				warp.y=1.-warp.y;
				vec2 cell=world_p.xz-coord.x*along+floor(UV.y/storey)*vec2(11.,57.);
				float id=rand(floor(cell*2.+.05));
				vec2 sheet=vec2(mod(floor(id*9.),3.),floor(id*3.));
				float mood=fract(id*57.31);
				if(mood>.5)warp.x=1.-warp.x;
				vec3 room=textureGrad(rooms,(sheet+.062+warp*.876)/3.,
					dFdx(UV)*.175,dFdy(UV)*.175).rgb;
				float pale=dot(room,vec3(.299,.587,.114));
				room=mix(room,pale*mix(vec3(1.1,.98,.83),vec3(.86,1.,1.13),mood),.62*fract(id*23.7))*(.69+.66*mood);
				float fresnel=pow(1.-incidence,2.);
				vec3 reflection=neighbourhood(world_p,reflect(-ray,normalize(wall_n+right*(mood-.5)*.061+up*(fract(id*23.7)-.5)*.047)),dist,min(.133,pixel));
				float divisions=kind==2?2.:3.;
				float muntin=abs(fract(uv.x*divisions+.5)-.5)*half_size.x*2./divisions;
				if(kind==4||kind==3||id>.643)muntin=min(muntin,abs(uv.y-.688)*half_size.y*2.);
				float clear=1.-smoothstep(-.037-pixel,-.037+pixel,rim);
				clear*=mix(smoothstep(.016-pixel,.025+pixel,muntin),.953,smoothstep(.045,.15,pixel));
				float horizon=smoothstep(-pixel,pixel,rim)*detect;
				// The lintel shades the top of the frame, the sun adds a hard edge.
				float recess=(.6+.4*smoothstep(-.01,.24,-over.y*step(0.,deep.y)+step(deep.y,0.)))
					*(.76+.24*smoothstep(.0,.13,-over.x));
				float front=dot(daylight_sun.xyz,wall_n);
				vec2 cast_=abs(deep+vec2(dot(daylight_sun.xz,along),daylight_sun.y)/max(front,.12)*RECESS)-half_size;
				recess*=1.-.41*smoothstep(-.012-pixel,.012+pixel,max(cast_.x,cast_.y))*smoothstep(.0,.15,front)*daylight_sun.w;
				// Plastered jambs, a dark soffit and the pale board of the sill.
				vec2 travel=over/max(abs(lean)*RECESS,vec2(.001));
				float back=1.-clamp(max(travel.x,travel.y),0.,1.);
				vec3 reveal=over.x>over.y?tint*.62:(deep.y>0.?tint*.34:vec3(.49,.475,.45));
				reveal*=1.-.37*back;
				c*=mix(1.,recess,detect);
				c=mix(c,reveal,horizon);
				clear*=1.-horizon;
				vec3 glass=room*(.351+id*.214)*recess;
				c=mix(c,glass,clear);
				rough=mix(rough,.179,clear);
				spec+=.102*clear;
				visible_sky*=1.-.83*clear;
				float glow=smoothstep(fract(id*33.3),fract(id*33.3)+.135,night*.67);
				emit=mix(vec3(1.,.537,.231),vec3(.87,.914,1.),smoothstep(.67,.971,id))
					*glow*clear*recess*(.156+room*2.7);
				emit+=reflection*clear*recess*(.137+.586*fresnel*fresnel);
			}
			c*=.914+.086*smoothstep(0.,.511,UV.y);
		}
	}
	if(dist<129.){
		float h=max(0.,world_p.y-hgt(world_p.xz));
		float damp=1.-smoothstep(.0,.967,h);
		float grass=1.-smoothstep(.23,4.2,h);
		float fade=1.-smoothstep(67.,129.,dist);
		vec3 cover=shelter(world_p.xz+wall_n.xz*1.52);
		AO=1.-(.37*damp+.33*cover.g*grass+.086*grass)*fade;
		AO_LIGHT_AFFECT=.187;
		c*=mix(vec3(1.),vec3(.794,.758,.714),damp*fade);
	}
	float rain=surface_state.x*(.133+.812*smoothstep(.0,.617,wall_n.y));
	c*=1.-rain*.217;
	rough=mix(rough,.273,rain*.824);
	float ice=frost_on(wall_n.y,texture(noise_tex,world_p.xz*.386).r);
	c=mix(c,vec3(.784,.823,.866),ice);
	rough=mix(rough,.78,ice);
	metal*=1.-ice;
	NORMAL=normalize(mat3(VIEW_MATRIX)*(wall_n+(right*skew.x-up*skew.y)*(1.-.72*ice)));
	ALBEDO=clamp(c,vec3(.0),vec3(.998));
	EMISSION=emit;
	ROUGHNESS=clamp(rough,.08,.986);
	METALLIC=metal;
	SPECULAR=spec;
	RADIANCE=vec4(.0,.0,.0,1.-visible_sky);
}
