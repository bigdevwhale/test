// Storeys and openings share their coordinate frame with physical lintels.
// The facade fabric travels on the fractional bits of UV2.y.
#include "relief.gdshaderinc"
#include "masonry.gdshaderinc"
uniform sampler2D cement_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D cement_r : filter_linear_mipmap_anisotropic;
uniform sampler2D cement_h : filter_linear_mipmap_anisotropic;
uniform sampler2D roof_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D roof_r : filter_linear_mipmap_anisotropic;
uniform sampler2D roof_h : filter_linear_mipmap_anisotropic;
uniform sampler2D brick_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D brick_r : filter_linear_mipmap_anisotropic;
uniform sampler2D brick_h : filter_linear_mipmap_anisotropic;
uniform sampler2D boards : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D boards_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D boards_r : filter_linear_mipmap_anisotropic;
uniform sampler2D boards_h : filter_linear_mipmap_anisotropic;
uniform sampler2D aggregate : filter_linear_mipmap_anisotropic;

void facade_coat(vec2 uv,vec2 motion,vec3 eye,float dist,int fabric,
		inout vec3 c,inout vec2 skew,inout float rough,inout float metal,inout float sky) {
	vec2 house=floor(c.rg*97.+.5);
	float fine=1.-smoothstep(8.,34.,dist);
	float near_=1.-smoothstep(36.,98.,dist);
	vec2 dx=dFdx(uv);
	vec2 dy=dFdy(uv);
	float along=abs(motion.y);
	float w=max(along,.0005);
	vec2 rp=vec2(uv.x,-uv.y);
	vec2 face_ray=eye.xz/max(.325,eye.y);
	if(fabric==2||fabric==1){
		// 250 mm silicate face brick or shorter courses of fired clay.
		vec2 repeat_=vec2(1.,fabric==2?1.:1.287);
		vec4 r=brick_relief(rp*repeat_,face_ray,dist);
		c=brick_colour(c,r,rp,dist);
		rough=.889+.069*(.54-r.a);
		skew=(r.rg-.5)*vec2(1.59,1.59)*near_;
		if(fabric==1 && fine>.0){
			vec2 sc=vec2(.615);
			vec2 loc=relief_projection(brick_h,uv*sc,dx*sc,dy*sc,eye,.0039,dist);
			vec3 grit=textureGrad(brick,loc,dx*sc,dy*sc).rgb;
			c*=mix(1.,.823+min(.51,dot(grit,vec3(1.49))),fine);
			skew+=(textureGrad(brick_n,loc,dx*sc,dy*sc).rg-.5)*vec2(.394,-.394)*fine;
			rough+=.4*fine*(textureGrad(brick_r,loc,dx*sc,dy*sc).r-.76);
		}
	}else if(fabric==4 || fabric==5){
		// Horizontal overlapping boards. A narrow shadow below the lip
		// transitions continuously into the average at subpixel scale.
		float plank=fabric==4?.166:.229;
		float y=mod(uv.y+.011,plank);
		float gap=min(y,plank-y);
		float line=1.-smoothstep(max(.001,.0035-.46*w),.008+.56*w,gap);
		float mask=1.-smoothstep(.021,.144,w);
		vec2 sc=vec2(.406,.518);
		vec2 pos=uv*sc;
		pos.x+=.341*floor((uv.y+.011)/plank);
		float strength=fabric==4?1.:.206;
		vec2 coord=relief_projection(boards_h,pos,dx*sc,dy*sc,eye,.004*strength,dist);
		vec3 t=textureGrad(boards,coord,dx*sc,dy*sc).rgb;
		c*=mix(1.,clamp(.373+dot(t,vec3(.817)),.41,1.39),strength);
		c*=1.-(.457*line+.121*(1.-smoothstep(.003,.051,plank-y)))*mask;
		if(near_>.0){
			skew=(textureGrad(boards_n,coord,dx*sc,dy*sc).rg-.5)*vec2(1.27,-1.27)*strength*near_;
			skew.y+=mask*(.421*line*sign(y-plank*.5)-.07);
			rough=(fabric==4?.83:.742)+.558*(textureGrad(boards_r,coord,dx*sc,dy*sc).r-.671)*strength;
		}
	}else if(fabric==7 || fabric==8){
		vec2 sc=fabric==8?vec2(.52,.362):vec2(.613,.324);
		vec2 pos=relief_projection(roof_h,uv*sc,dx*sc,dy*sc,eye,.016,dist);
		vec3 t=textureGrad(roof,pos,dx*sc,dy*sc).rgb;
		float line=abs(fract(uv.x*1.1)-.5);
		c*=clamp(.639+dot(t,vec3(2.346)),.64,1.345);
		c*=1.-.206*smoothstep(.481,.494,line)*(1.-smoothstep(.017,.094,motion.x));
		rough=.679;metal=.109;sky=.19;
		if(near_>.0){
			skew=(textureGrad(roof_n,pos,dx*sc,dy*sc).xy-.5)*vec2(1.564,-1.564)*near_;
			rough+=.582*near_*(textureGrad(roof_r,pos,dx*sc,dy*sc).r-.628);
		}
	}else{
		vec2 sc=vec2(.43);
		vec2 pos=relief_projection(cement_h,uv*sc,dx*sc,dy*sc,eye,fabric==9?.009:.0026,dist);
		vec3 tx=textureGrad(cement_albedo,pos,dx*sc,dy*sc).rgb;
		float luma=clamp(.513+dot(tx,vec3(1.85)),.49,1.53);
		c*=mix(1.,luma,fabric==9?.874:.574);
		if(near_>.0){
			skew=(textureGrad(cement_n,pos,dx*sc,dy*sc).rg-.5)*vec2(1.54,-1.54)*near_*(fabric==9?.85:.424);
			rough=.852+.419*near_*(textureGrad(cement_r,pos,dx*sc,dy*sc).r-.73);
			if(fine>.0){
				vec4 grit=textureGrad(aggregate,pos*4.3,dx*sc*4.3,dy*sc*4.3);
				skew+=(grit.rg-.5)*vec2(.71,-.71)*fine;
				c*=1.+(grit.a-.51)*.414*fine;
			}
		}
		if(fabric==6){
			vec2 g=mod(uv+vec2(.06,.018),vec2(3.156,2.88));
			// Every panel comes from another batch, some joints were resealed.
			vec2 slab=floor((uv+vec2(.06,.018))/vec2(3.156,2.88));
			float batch=weather_seed(slab+house);
			c*=vec3(.927+.136*batch,.931+.125*batch,.929+.118*fract(batch*3.3));
			vec2 rim=min(g,vec2(3.156,2.88)-g);
			vec2 smear=1.-smoothstep(vec2(.041),vec2(.056)+motion*.7,rim);
			c=mix(c,vec3(.27,.26,.245),step(.71,fract(batch*9.7))*max(smear.x,smear.y)*.53*(1.-smoothstep(.03,.19,along)));
			vec2 gap=min(g,vec2(3.156,2.88)-g);
			vec2 edge=1.-smoothstep(vec2(.006),vec2(.027)+motion*.52,gap);
			edge*=1.-smoothstep(vec2(.03),vec2(.21),motion);
			c*=1.-max(edge.x,edge.y)*.305;
			skew+=edge*sign(g-vec2(1.578,1.44))*vec2(.228,-.228);
		}
	}
}
